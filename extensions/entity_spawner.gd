extends "res://global/entity_spawner.gd"

const PROJECTILE_SHADER = preload("res://resources/shaders/hue_shift_shadermat.tres")

# EFFECT: cannot_damage_tree
var plant_enemies: Array = []

# EFFECT: clock_tower_area
const PRISM_TOWER_SCENE_PATH = "res://mods-unpacked/YokoAndCave-Fantasy/content/items/prism_tower/structure/prism_tower.tscn"
const CLOCK_TOWER_PRISM_OFFSETS = [
    Vector2(-1, -181), # ↑
    Vector2(157, -92), # ↗
    Vector2(158, 92), # ↘
    Vector2(1, 183),  # ↓
    Vector2(-157, 95), # ↙
    Vector2(-158, -90), # ↖
]
var _fantasy_clock_tower_prism_counts: Dictionary = {}

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func _ready() -> void:
    var _err: int = connect("enemy_respawned", self , "fa_add_plant_enemy_on_enemy_respawned")

func _on_enemy_died(enemy: Node2D, _args: Entity.DieArgs) -> void:
    ._on_enemy_died(enemy, _args)
    if !_cleaning_up:
        if plant_enemies.has(enemy): plant_enemies.erase(enemy)
        _fantasy_target_enemy_killed(enemy, _args)

func on_enemy_charmed(enemy: Entity) -> void:
    .on_enemy_charmed(enemy)
    if plant_enemies.has(enemy): plant_enemies.erase(enemy)
    _fantasy_charm_enemy_with_detect_ability(enemy)

func spawn_entity_birth(request: SpawnRequest) -> void:
    if request.type == EntityType.STRUCTURE:
        request.position = _fantasy_get_clock_tower_structure_pos(request)
    .spawn_entity_birth(request)

func _on_StructureTimer_timeout() -> void:
    var spawning_base_structures: bool = !_base_structures_spawned
    ._on_StructureTimer_timeout()
    if !spawning_base_structures: return
    # Bypass the birth queue so other turrets cannot delay Capy's three-second drop.
    for player_index in queues_to_spawn_structures.size():
        var queue: Array = queues_to_spawn_structures[player_index]
        for i in range(queue.size() - 1, -1, -1):
            var request: SpawnRequest = queue[i]
            if request.data.get_id() != "fantasy_bear_sacred_capy": continue
            queue.remove(i)
            request.player_index = player_index
            _spawn_entity_from_request(request, request.position)

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func _fantasy_get_clock_tower_structure_pos(request: SpawnRequest) -> Vector2:
    var player_index: int = request.player_index
    var clock_tower_areas: Array = RunData.get_player_effect(Utils.fantasy_clock_tower_area_hash, player_index)
    if clock_tower_areas.empty():
        return request.position

    var clock_tower_area: Array = clock_tower_areas[0]
    var base_range: int = clock_tower_area[0]
    var range_rate: float = clock_tower_area[1] / 100.0
    var radius: float = Utils.fa_get_clock_tower_area_radius(base_range, range_rate, player_index)
    var center_pos: Vector2 = ZoneService.get_map_center()
    if request.scene.resource_path == PRISM_TOWER_SCENE_PATH:
        var slot: int = _fantasy_clock_tower_prism_counts.get(player_index, 0)
        if slot < CLOCK_TOWER_PRISM_OFFSETS.size():
            _fantasy_clock_tower_prism_counts[player_index] = slot + 1
            return center_pos + CLOCK_TOWER_PRISM_OFFSETS[slot] * (radius / 236.0)

    return center_pos + Vector2.RIGHT.rotated(rand_range(0.0, TAU)) * radius

func _fantasy_charm_enemy_with_detect_ability(enemy: Enemy) -> void:
    for attack_behavior in enemy._all_attack_behaviors:
        if !("custom_collision_mask" in attack_behavior): continue

        attack_behavior.custom_collision_mask = Utils.PET_PROJECTILES_BIT
        var new_shader: Resource = PROJECTILE_SHADER.duplicate()
        new_shader.set_shader_param("hue", Utils.CHARM_COLOR.h)
        attack_behavior.custom_sprite_material = new_shader

func _fantasy_target_enemy_killed(enemy: Enemy, args: Entity.DieArgs) -> void:
    var player_index: int = args.killed_by_player_index
    if player_index < 0 or player_index == RunData.DUMMY_PLAYER_INDEX: return

    var effects: Dictionary = RunData.get_player_effects(player_index)
    var enemy_id: int = enemy.enemy_id_hash
    var kill_count_hash: int = Utils.fantasy_target_enemy_killed_hash
    var target_enemy_killed: Dictionary = effects[kill_count_hash]
    target_enemy_killed[enemy_id] = target_enemy_killed.get(enemy_id, 0) + 1

    var effect_items: Array = effects[Utils.fantasy_on_target_enemy_killed_buff_future_target_enemy_hash]
    for effect_item in effect_items:
        var trigger_enemy_id: int = effect_item[0]
        var target_enemy_id: int = effect_item[1]
        var trigger_need_num: int = effect_item[2]
        var future_stat: int = effect_item[3]
        var stat_num: int = effect_item[4]
        var tracking_key: int = effect_item[5]

        if trigger_enemy_id != enemy_id: continue

        var trigger_enemy_killed: int = target_enemy_killed[trigger_enemy_id]
        var if_trigger: bool = trigger_enemy_killed % trigger_need_num == 0

        if !if_trigger: continue
        
        RunData.ncl_add_effect_tracking_value(tracking_key, stat_num, player_index)

        var target_enemy_buffed: Dictionary = effects[Utils.fantasy_buff_future_target_enemy_hash]
        if !target_enemy_buffed.has(target_enemy_id):
            target_enemy_buffed[target_enemy_id] = [0, 0, 0, 0]
            target_enemy_buffed[target_enemy_id][future_stat] = stat_num
        else: target_enemy_buffed[target_enemy_id][future_stat] += stat_num

# ══════════════════════════════════════════ Method ══════════════════════════════════════════ #
func fa_add_plant_enemy_on_enemy_respawned(enemy: Enemy) -> void:
    if !Utils.fa_is_plant_enemy(enemy) or enemy._is_charmed: return

    plant_enemies.append(enemy)
