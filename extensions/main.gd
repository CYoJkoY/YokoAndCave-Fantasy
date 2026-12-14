extends "res://main.gd"

const FANTASY_JOBS = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/job_service.gd")
const FANTASY_JOB_SELECTION_PATH = "res://mods-unpacked/YokoAndCave-Fantasy/extensions/jobs/job_selection.tscn"
const FANTASY_LIGHTNING_CHAIN_SERVICE = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/lightning_chain_service.gd")
const FANTASY_ENEMY_SPEED_MODIFIER_SERVICE = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/enemy_speed_modifier_service.gd")
const FANTASY_FOREST_ATMOSPHERE = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/maps/atmosphere/forest_atmosphere.gd")
const FANTASY_TIME_DISTORTION = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/visual_effects/time_distortion/time_distortion.gd")

const FANTASY_END_WAVE_BEFORE_REWARDS: String = "before_wave_rewards"
const FANTASY_END_WAVE_BEFORE_END_RUN_SCENE: String = "before_end_run_scene"
const FANTASY_MAX_FIELD_SOULS: int = 10

var FaTimers: Array = []
var summoned_twins: Array = []
var cursed_enemies: Array = []
var _fantasy_field_soul_count: int = 0
var _fantasy_wave_kills: int = 0
var _fantasy_time_distortion = null
var _fantasy_tree_loot: bool = false
var _fantasy_job_icons: Dictionary = {}
var fantasy_autumn_fruit = null

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func _ready() -> void:
    call("ncl_register_end_wave_hook", FANTASY_END_WAVE_BEFORE_REWARDS, self, "_fantasy_process_job_options", 100)
    call("ncl_register_end_wave_hook", FANTASY_END_WAVE_BEFORE_END_RUN_SCENE, self, "_fantasy_before_end_run_scene", 100)
    _fantasy_connect_effect()
    _fantasy_prepare_jobs()
    _fantasy_start_time_bonus_current_health_damage_timer()
    _fantasy_start_enemy_spawn_timers()
    var silver_watch_hash: int = Keys.generate_hash("item_fantasy_silver_pocket_watch")
    for player_index in range(RunData.get_player_count()):
        if RunData.get_nb_item(silver_watch_hash, player_index) <= 0: continue
        _fantasy_time_distortion = FANTASY_TIME_DISTORTION.new()
        _fantasy_time_distortion.entity_spawner = _entity_spawner
        add_child(_fantasy_time_distortion)
        break
    if ZoneService.get_zone_data(RunData.current_zone).name == "ZONE_FANTASY":
        var atmosphere = FANTASY_FOREST_ATMOSPHERE.new()
        atmosphere.moonlit = RunData.get_background().name == "BG_FORESTLAND_NIGHT"
        atmosphere.entities_container = _entities_container
        atmosphere.players = _players
        _tile_map.add_child(atmosphere)

func on_bonus_gold_changed(value: int) -> void:
    .on_bonus_gold_changed(value)
    if value != 0: _ui_bonus_gold.show()

func _on_EntitySpawner_players_spawned(players: Array) -> void:
    ._on_EntitySpawner_players_spawned(players)
    _fantasy_teleport_if_world_tree_enemy(players)
    # This signal is called before fog wave judgment
    call_deferred("_fantasy_sacrificial_circle", players)
    call_deferred("_fantasy_clock_tower_area", players)

func _on_EntitySpawner_enemy_spawned(enemy) -> void:
    ._on_EntitySpawner_enemy_spawned(enemy)
    _fantasy_twin_connect(enemy)

func _on_EntitySpawner_enemy_respawned(_enemy) -> void:
    ._on_EntitySpawner_enemy_respawned(_enemy)
    call_deferred("_fantasy_finish_enemy_spawn", _enemy)

func _on_enemy_died(enemy, args: Entity.DieArgs) -> void:
    ._on_enemy_died(enemy, args)
    _fantasy_lightning_chain_on_death(enemy)
    _fantasy_change_living_cursed_enemy(enemy, false)
    if !_cleaning_up:
        var killer: int = args.killed_by_player_index
        if !args.cleaning_up and args.enemy_killed_by_player and killer >= 0 and killer < _players.size():
            _fantasy_gain_stat_every_killed_enemies()
            if enemy._outline_colors.has(Utils.CURSE_COLOR):
                _fantasy_cursed_kill_healing(killer)
            if enemy is Boss and enemy.is_elite:
                var bonus: int = RunData.get_player_effect(Utils.fantasy_xp_gain_on_elite_kill_hash, killer)
                if bonus != 0:
                    RunData.add_stat(Keys.xp_gain_hash, bonus, killer)
        _fantasy_projectiles_on_enemy_death(enemy)

func spawn_loot(unit: Unit, entity_type: int, args: Entity.DieArgs) -> void:
    .spawn_loot(unit, entity_type, args)
    if !unit.can_drop_loot or !unit.stats.can_drop_consumables: return

    var soul: ConsumableData = ProgressData.ncl_get_content("YokoAndCave-Fantasy").roll_soul_drop()
    if soul != null:
        fa_spawn_soul_consumable(soul, unit.global_position, unit.global_position)

func on_gold_picked_up(gold: Node, player_index: int) -> void:
    .on_gold_picked_up(gold, player_index)
    if player_index >= 0:
        _fantasy_random_reload_when_pickup_gold(player_index)

func clean_up_room() -> void:
    for timer in FaTimers: timer.stop()
    if _fantasy_time_distortion != null: _fantasy_time_distortion.clear()
    .clean_up_room()
    _fantasy_clear_living_cursed_enemy()

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func fa_field_souls_at_limit() -> bool:
    return _fantasy_field_soul_count >= FANTASY_MAX_FIELD_SOULS

func fa_register_field_soul(soul: Consumable) -> void:
    var _error = soul.connect("tree_exiting", self, "_fantasy_on_field_soul_exiting", [], CONNECT_ONESHOT)
    _fantasy_field_soul_count += 1

func _fantasy_on_field_soul_exiting() -> void:
    _fantasy_field_soul_count -= 1

func fa_find_overflow_soul_target(pos: Vector2, consumable_data: ConsumableData) -> Player:
    var best_player: Player = null
    var best_dist_sq: float = INF
    for player in _players:
        if player.dead or !RunData.can_pick_up_consumable(consumable_data, player.player_index): continue
        var dist_sq: float = pos.distance_squared_to(player.global_position)
        if dist_sq < best_dist_sq:
            best_dist_sq = dist_sq
            best_player = player
    return best_player

func fa_spawn_soul_consumable(consumable_data: ConsumableData, pos: Vector2, push_back_destination: Vector2) -> void:
    if _cleaning_up: return

    var consumable: Consumable = get_node_from_pool(_consumable_pool_id, _consumables_container)
    if consumable == null:
        consumable = consumable_scene.instance()
        _consumables_container.call_deferred("add_child", consumable)
        var _error = consumable.connect("picked_up", self, "on_consumable_picked_up")
        yield(consumable, "ready")

    if _cleaning_up:
        consumable.reset()
        add_node_to_pool(consumable, _consumable_pool_id)
        return

    consumable.already_picked_up = false
    consumable.consumable_data = consumable_data
    consumable.set_texture(consumable_data.icon)

    consumable.drop(pos, 0, push_back_destination)
    _consumables.push_back(consumable)

func spawn_gold(value: float, pos: Vector2, spread: int) -> void:
    var tree_batch: bool = _fantasy_tree_loot
    if tree_batch: _fantasy_tree_loot = false
    if tree_batch:
        # Resolve the native fractional roll before the asynchronous pool spawn.
        value = int(value) + (1 if Utils.get_chance_success(value - int(value)) else 0)
    .spawn_gold(value, pos, spread)
    if tree_batch and value > 0:
        fantasy_autumn_fruit.on_materials_dropped(pos)

func get_gold_value(entity_type: int, args: Entity.DieArgs, base_value: float, unit: Unit = null) -> float:
    var value: float = .get_gold_value(entity_type, args, base_value, unit)
    _fantasy_tree_loot = fantasy_autumn_fruit != null and unit != null and fantasy_autumn_fruit.is_ordinary_tree(unit)
    return value

func fa_spawn_bonus_materials(amount: int, pos: Vector2) -> void:
    # Bonus materials bypass native tree-drop hooks to prevent recursion.
    .spawn_gold(amount, pos, 25)

func _fantasy_process_job_options() -> void:
    if _fantasy_job_icons.empty(): return

    var stage: int = FANTASY_JOBS.get_stage_for_wave(RunData.current_wave)
    var choices: Dictionary = {}
    for player_index in _fantasy_job_icons:
        _fantasy_job_icons[player_index].hide()
        _fantasy_job_icons[player_index].queue_free()
        var jobs: Array = FANTASY_JOBS.get_candidates(stage, player_index)
        if !jobs.empty(): choices[player_index] = jobs
    _fantasy_job_icons.clear()
    if choices.empty(): return

    # Resolve ItemDescription after Mod Loader installs its job renderer.
    var selection = load(FANTASY_JOB_SELECTION_PATH).instance()
    var layer = _pause_menu.get_parent()
    layer.add_child(selection)
    layer.move_child(selection, _pause_menu.get_index())
    var hud_visible: bool = _hud.visible
    _hud.hide()
    _pause_menu.connect("unpaused", selection, "restore_focus")
    selection.open(choices)
    yield(selection, "finished")
    selection.hide()
    selection.queue_free()
    _hud.visible = hud_visible

func _fantasy_before_end_run_scene() -> void:
    MusicManager.fa_clear_override()

func _fantasy_start_time_bonus_current_health_damage_timer() -> void:
    for player_index in range(_players.size()):
        var effect_items: Array = RunData.get_player_effect(Utils.fantasy_time_bonus_current_health_damage_hash, player_index)
        for effect in effect_items:
            var timer: Timer = Timer.new()
            timer.wait_time = effect[1]
            timer.autostart = true
            timer.connect("timeout", self , "fa_time_bonus_current_health_damage", [effect[2] / 100.0, player_index, effect[0]])
            add_child(timer)
            FaTimers.append(timer)

func _fantasy_start_enemy_spawn_timers() -> void:
    for player_index in range(_players.size()):
        var effect_items: Array = RunData.get_player_effect(Utils.fantasy_spawn_enemies_per_interval_hash, player_index)
        for effect in effect_items:
            var enemy_scene: PackedScene = load(effect[2])
            var timer: Timer = Timer.new()
            timer.wait_time = effect[1]
            timer.autostart = true
            timer.connect("timeout", self, "_fantasy_spawn_enemies", [enemy_scene, effect[0], effect[3]])
            add_child(timer)
            FaTimers.append(timer)

func _fantasy_spawn_enemies(enemy_scene: PackedScene, count: int, spawn_edge_of_map: bool) -> void:
    for _i in range(count):
        var pos: Vector2 = _entity_spawner.get_spawn_pos_in_area(Vector2.ZERO, -1, 0, spawn_edge_of_map)
        _entity_spawner.spawn_entity_birth(SpawnRequest.new(EntityType.ENEMY, enemy_scene, pos))

func _fantasy_finish_enemy_spawn(enemy: Enemy) -> void:
    if _cleaning_up or !is_instance_valid(enemy) or enemy.dead: return
    _fantasy_extra_curse_enemy(enemy)
    _fantasy_change_living_cursed_enemy(enemy, true)

func _fantasy_extra_curse_enemy(enemy: Enemy) -> void:
    if enemy._outline_colors.has(Utils.CURSE_COLOR): return

    for player_index in range(enemy.players_ref.size()):
        var effect_items: Array = RunData.get_player_effect(Utils.fantasy_extra_curse_enemy_hash, player_index)
        for effect_item in effect_items:
            var chance: float = effect_item[1] / 100.0
            if !Utils.get_chance_success(chance): continue

            Utils.ncl_curse_enemy(enemy)
            if enemy._outline_colors.has(Utils.CURSE_COLOR):
                RunData.ncl_add_effect_tracking_value(effect_item[0], 1, player_index)
            return

func _fantasy_change_living_cursed_enemy(enemy: Enemy, is_add: bool) -> void:
    if is_add and !enemy._outline_colors.has(Utils.CURSE_COLOR): return
    if !is_add and !cursed_enemies.has(enemy): return

    var num: int = 0
    match is_add:
        true:
            num = 1
            cursed_enemies.append(enemy)
            _fantasy_slow_cursed_enemy(enemy)
        false:
            num = -1
            cursed_enemies.erase(enemy)

    for player_index in range(_players.size()):
        Utils.ncl_quiet_add_stat(Utils.fantasy_living_cursed_enemy_hash, num, player_index)
        LinkedStats.reset_player(player_index)

func _fantasy_clear_living_cursed_enemy() -> void:
    cursed_enemies.clear()
    for player_index in range(_players.size()):
        Utils.ncl_quiet_set_stat(Utils.fantasy_living_cursed_enemy_hash, 0, player_index)
        LinkedStats.reset_player(player_index)

func _fantasy_random_reload_when_pickup_gold(player_index: int) -> void:
    var random_weapon: Weapon = Utils.get_rand_element(_players[player_index].current_weapons)
    var effect_items: Array = RunData.get_player_effect(Utils.fantasy_random_reload_when_pickup_gold_hash, player_index)

    if random_weapon == null: return

    for effect_item in effect_items:
        var chance: float = effect_item[1] / 100.0

        if !Utils.get_chance_success(chance): continue

        var tracking_key_hash: int = effect_item[0]
        RunData.ncl_add_effect_tracking_value(tracking_key_hash, 1, player_index)

        WeaponService.fantasy_reset_weapon_cooldown(random_weapon)

func _fantasy_projectiles_on_enemy_death(enemy: Enemy) -> void:
    for player in _players:
        if player.dead: continue
        var effect_items: Array = RunData.get_player_effect(Utils.fantasy_projectile_on_enemy_death_hash, player.player_index)
        for effect in effect_items:
            if !Utils.get_chance_success(effect.value / 100.0): continue
            var target: Enemy
            if effect.target_highest_health:
                target = Utils.fa_get_highest_health_enemy(player.player_index, _entity_spawner.get_all_enemies(false), enemy)
            else:
                target = Utils.fa_get_random_enemy(player.player_index, _entity_spawner.enemies, [enemy])
            if target == null: continue
            var stats: RangedWeaponStats = WeaponService.init_ranged_stats(effect.weapon_stats, player.player_index, true)
            var direction: float = (target.global_position - enemy.global_position).angle()
            var spawn_args: WeaponServiceSpawnProjectileArgs = WeaponServiceSpawnProjectileArgs.new()
            spawn_args.from_player_index = player.player_index
            var projectile: Node = WeaponService.manage_special_spawn_projectile(enemy, stats, direction, false, _entity_spawner, player, spawn_args)
            if projectile.has_method("fa_set_initial_homing_target"):
                projectile.call_deferred("fa_set_initial_homing_target", target)

func _fantasy_gain_stat_every_killed_enemies() -> void:
    _fantasy_wave_kills += 1
    for player_index in _players.size():
        var effect_items: Array = RunData.get_player_effect(Utils.fantasy_gain_stat_every_killed_enemies_hash, player_index)
        for effect in effect_items:
            var value: int = effect[0]
            var stat: int = effect[1]
            var stat_nb: int = effect[2]
            var is_temp: bool = effect[3]

            if _fantasy_wave_kills % value != 0: continue

            if is_temp: TempStats.add_stat(stat, stat_nb, player_index)
            else: RunData.add_stat(stat, stat_nb, player_index)

            # Update when hit_protection first added
            if stat == Keys.hit_protection_hash:
                _players[player_index]._hit_protection += stat_nb

func _fantasy_cursed_kill_healing(player_index: int) -> void:
    var cursed_kill_healing_effects: Array = RunData.get_player_effect(Utils.fantasy_cursed_kill_healing_hash, player_index)
    for cursed_kill_healing in cursed_kill_healing_effects:
        if cursed_kill_healing[0] <= 0: continue

        RunData.emit_signal("healing_effect", cursed_kill_healing[0], player_index, Keys.empty_hash)
        RunData.ncl_add_effect_tracking_value(cursed_kill_healing[1], cursed_kill_healing[0], player_index)

func _fantasy_lightning_chain_on_death(enemy: Enemy) -> void:
    if enemy == null:
        return

    for player_index in range(_players.size()):
        var effect_items: Array = RunData.get_player_effect(Utils.fantasy_lightning_chain_on_death_hash, player_index)
        for effect_item in effect_items:
            var chance: float = effect_item[0]
            if !Utils.get_chance_success(chance):
                continue

            var params: Dictionary = FANTASY_LIGHTNING_CHAIN_SERVICE.build_params_from_array(effect_item, player_index)
            FANTASY_LIGHTNING_CHAIN_SERVICE.spawn_lightning_chain(
                self,
                enemy,
                player_index,
                params.damage,
                params.chain_targets,
                params.chain_damage_mult,
                params.arc_width,
                params.arc_jaggedness,
                params.arc_color,
                params.arc_glow_color,
                params.arc_duration,
                params.arc_crit_chance,
                params.arc_crit_damage,
                [],
                params.damage_scaling_stats,
                params.arc_scene_path
            )
        
func _fantasy_twin_connect(enemy: Enemy) -> void:
    match [enemy.enemy_id, summoned_twins.has(enemy.pool_id)]:
        ["fantasy_twin_blaze", false]:
            var scene: PackedScene = load("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/enemies/twin_frost/twin_frost.tscn")
            summoned_twins.append(scene.get_instance_id())
            var args: EntitySpawner.SpawnEntityArgs = EntitySpawner.SpawnEntityArgs.new(enemy.global_position, EntityType.BOSS)
            var _new_enemy: Enemy = _entity_spawner.spawn_entity(scene, args)

            var _error_twin_state_connect_1: int = enemy.connect("state_changed", _new_enemy, "fa_change_state")
            var _error_twin_dead_change_state_connect_1: int = enemy.connect("died", _new_enemy, "fa_died_change_state")

            var _error_twin_state_connect_2: int = _new_enemy.connect("state_changed", enemy, "fa_change_state")
            var _error_twin_dead_change_state_connect_2: int = _new_enemy.connect("died", enemy, "fa_died_change_state")

        ["fantasy_twin_frost", false]:
            var scene: PackedScene = load("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/enemies/twin_blaze/twin_blaze.tscn")
            summoned_twins.append(scene.get_instance_id())
            var args: EntitySpawner.SpawnEntityArgs = EntitySpawner.SpawnEntityArgs.new(enemy.global_position, EntityType.BOSS)
            var _new_enemy: Enemy = _entity_spawner.spawn_entity(scene, args)

            var _error_twin_state_connect: int = enemy.connect("state_changed", _new_enemy, "fa_change_state")
            var _error_twin_dead_change_state_connect: int = enemy.connect("died", _new_enemy, "fa_died_change_state")

            var _error_twin_state_connect_2: int = _new_enemy.connect("state_changed", enemy, "fa_change_state")
            var _error_twin_dead_change_state_connect_2: int = _new_enemy.connect("died", enemy, "fa_died_change_state")

func _fantasy_slow_cursed_enemy(enemy: Enemy) -> void:
    for player_index in range(_players.size()):
        var slow_percent: int = RunData.get_player_effect(Utils.fantasy_slow_cursed_enemy_hash, player_index)
        if slow_percent == 0: continue

        FANTASY_ENEMY_SPEED_MODIFIER_SERVICE.set_percent_modifier(enemy, "slow_cursed_enemy_%s" % player_index, slow_percent)

func _fantasy_connect_effect() -> void:
    var _error_on_soul_effect: int = RunData.connect("on_soul_effect", self , "fa_on_soul_effect")

func _fantasy_prepare_jobs() -> void:
    var stage: int = FANTASY_JOBS.get_stage_for_wave(RunData.current_wave)
    if stage == -1 or ItemService.jobs_by_stage[stage].empty(): return

    # Keep the marker outside both vanilla reward lists. Their contents drive end-wave waits.
    for player_index in RunData.get_player_count():
        if FANTASY_JOBS.get_next_slot(stage, player_index) == -1: continue
        var hud = _things_to_process_player_containers[player_index]
        var icon = TextureRect.new()
        icon.name = "FantasyJobPending"
        icon.texture = ItemService.get_icon(Utils.icon_fantasy_job_to_process_hash)
        icon.material = UIService.replace_color_positive
        icon.expand = true
        icon.rect_min_size = Vector2(80, 80) * (UIItemList.COOP_ELEMENT_SCALE if RunData.is_coop_run else 1.0)
        icon.size_flags_horizontal = Control.SIZE_SHRINK_END if hud.horizontal_alignment == UIThingsToProcessPlayerContainer.Alignment.END else 0
        icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        icon.modulate.a = 0.5
        hud.get_node("VBoxContainer").add_child(icon)
        _fantasy_job_icons[player_index] = icon

func _fantasy_teleport_if_world_tree_enemy(players: Array) -> void:
    for group_data in _wave_manager.current_wave_data.groups_data:
        for enemy in group_data.wave_units_data:
            if enemy.unit_scene_name != "world_tree.tscn": continue

            var base_pos: Vector2 = ZoneService.get_rand_pos_in_area(ZoneService.get_rand_pos(), 0, 200)
            var player_count: int = players.size()
            for player_index in range(player_count):
                if player_count > 1:
                    players[player_index].global_position = Vector2(
                        base_pos.x - 100 + (player_index % 2) * 100,
                        base_pos.y + ((player_index / 2) % 2) * 100
                    )
                else:
                    players[player_index].global_position = base_pos

func _fantasy_sacrificial_circle(players: Array) -> void:
    var player_count: int = players.size()
    for player_index in range(player_count):
        var sacrificial_circles: Array = RunData.get_player_effect(Utils.fantasy_sacrificial_circle_hash, player_index)
        if sacrificial_circles.empty(): continue

        for sacrificial_circle in sacrificial_circles:
            var sacrificial_circle_node: Area2D = load("res://mods-unpacked/YokoAndCave-Fantasy/content/specials/player/sacrificial_circle/sacrificial_circle.tscn").instance()
            var center_pos: Vector2 = ZoneService.get_map_center()
            _materials_container.add_child(sacrificial_circle_node.init(self , player_index, center_pos, sacrificial_circle))

func _fantasy_clock_tower_area(players: Array) -> void:
    var player_count: int = players.size()
    for player_index in range(player_count):
        var clock_tower_areas: Array = RunData.get_player_effect(Utils.fantasy_clock_tower_area_hash, player_index)
        if clock_tower_areas.empty(): continue

        for clock_tower_area in clock_tower_areas:
            var base_range: int = clock_tower_area[0]
            var range_rate: float = clock_tower_area[1] / 100.0
            var total_range: float = Utils.fa_get_clock_tower_area_radius(base_range, range_rate, player_index)
            var clock_tower_area_node: Area2D = load("res://mods-unpacked/YokoAndCave-Fantasy/content/specials/player/clock_tower_area/clock_tower_area.tscn").instance()
            var center_pos: Vector2 = ZoneService.get_map_center()
            add_child(clock_tower_area_node.init(self , player_index, center_pos, total_range, base_range, range_rate))
            move_child(clock_tower_area_node, _fire_puddles_container.get_index())

# ══════════════════════════════════════════ Method ══════════════════════════════════════════ #
func fa_time_bonus_current_health_damage(bonus: float, player_index: int, tracking_key_hash: int) -> void:
    var enemies: Array = _entity_spawner.get_all_enemies(false)
    for enemy in enemies:
        var enemy_max_hp: int = enemy.max_stats.health

        var full_dmg_value: int = 0
        if enemy is Boss: full_dmg_value += int(enemy_max_hp * bonus / 10.0)
        else: full_dmg_value += int(enemy_max_hp * bonus)

        var damage_args: TakeDamageArgs = Utils.ncl_create_custom_damage_args(player_index, Color("#FFA500"))
        var take_damage_array: Array = enemy.take_damage(full_dmg_value, damage_args)
        RunData.add_tracked_value(player_index, tracking_key_hash, take_damage_array[1])

func fa_on_soul_effect(damage_to_add: int, speed_to_add: int, player_index: int) -> void:
    _players[player_index].fa_on_soul_effect(damage_to_add, speed_to_add)
