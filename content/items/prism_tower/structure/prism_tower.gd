extends "res://entities/structures/turret/turret.gd"

const FANTASY_CHAIN_TARGET_SERVICE = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/chain_target_service.gd")
const PRISM_TOWER_DAMAGE = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/prism_tower/prism_tower_damage.gd")

const BEAM_SCENE_PATH = "res://mods-unpacked/YokoAndCave-Fantasy/content/items/prism_tower/effects/prism_beam.tscn"
const RESONANCE_FOCUS_SCENE_PATH = "res://mods-unpacked/YokoAndCave-Fantasy/content/items/prism_tower/effects/prism_resonance_focus.tscn"
const RESONANCE_BURST_SCENE_PATH = "res://mods-unpacked/YokoAndCave-Fantasy/content/items/prism_tower/effects/prism_resonance_burst.tscn"

var MAIN_BEAM_COLOR: Color = Color("#fff2b8")
var MAIN_GLOW_COLOR: Color = Color(0.58, 0.88, 1.0, 0.48)
var SCATTER_COLORS: Array = [
    Color("#ff5470"),
    Color("#ffda58"),
    Color("#45f2c4"),
    Color("#54b4ff"),
    Color("#ba6eff"),
    Color("#ff66de"),
    Color("#6af26e")
]
const SCATTER_DAMAGE_MULTS = [0.55, 0.45, 0.35, 0.30, 0.25, 0.22, 0.20]
const SCATTER_BASE_TARGETS = 3
const SCATTER_MAX_TARGETS = 7
const SCATTER_RANGE_RATE = 0.75
const SCATTER_RANGE_FLAT_BONUS = 180.0
const SCATTER_VISUAL_DELAY = 0.03872
const MAIN_BEAM_DURATION = 0.3146
const SCATTER_BEAM_DURATION = 0.2662

const MAIN_DAMAGE_EFFECT_SCALE = 0.40
const SCATTER_DAMAGE_EFFECT_SCALE = 0.24
const RESONANCE_NOVA_EFFECT_SCALE = 0.42

const RESONANCE_MIN_TOWERS = 3
const RESONANCE_CHARGE_REQUIRED = 6
const RESONANCE_BASE_MULT = 2.20
const RESONANCE_EXTRA_MULT = 0.50
const RESONANCE_RADIUS = 125.0
const RESONANCE_EXTRA_RADIUS_MULT = 0.20
const RESONANCE_CHARGE_META = "fantasy_prism_tower_resonance_charge"
const RESONANCE_RELAY_DURATION = 0.3542
const RESONANCE_SUPER_BEAM_DURATION = 0.4554

const VISUAL_FLOAT_PERIOD = 2.75
const VISUAL_FLOAT_AMPLITUDE = 5.5
const SHOOT_ANTICIPATION_DURATION = 0.121
const RECOIL_KICK_DURATION = 0.2662
const ATTACK_PULSE_DURATION = 0.3872
const RESONANCE_PULSE_DURATION = 0.5313

var _beam_pool_id: int = Keys.empty_hash
var _resonance_focus_pool_id: int = Keys.empty_hash
var _resonance_burst_pool_id: int = Keys.empty_hash

onready var _crystal_shimmer: Sprite = $Animation/Sprite/CrystalShimmer
onready var _muzzle_flare: Sprite = $Animation/Muzzle/MuzzleFlare
onready var _shadow: Sprite = $Animation/Shadow

var _visual_time: float = 0.0
var _phase_offset: float = 0.0
var _anticipation_time: float = SHOOT_ANTICIPATION_DURATION
var _recoil_time: float = RECOIL_KICK_DURATION
var _recoil_dir: Vector2 = Vector2.ZERO
var _recoil_distance: float = 0.0
var _attack_pulse_left: float = 0.0
var _resonance_pulse_left: float = 0.0
var _lead_charge_left: float = 0.0
var _lead_charge_duration: float = RESONANCE_RELAY_DURATION
var _resonance_ratio_smooth: float = 0.0
var _tower_count_refresh_left: float = 0.0
var _cached_prism_tower_count: int = 0
var _base_sprite_position: Vector2 = Vector2.ZERO
var _base_muzzle_position: Vector2 = Vector2(0, -21)
var _base_shadow_scale: Vector2 = Vector2(0.58, 0.52)
var _scatter_targets_scaling_stats: Array = [["stat_fantasy_holy", 0.1]]

func _ready() -> void:
    _scatter_targets_scaling_stats = Utils.convert_to_hash_array(_scatter_targets_scaling_stats)
    _beam_pool_id = Keys.generate_hash(BEAM_SCENE_PATH)
    _resonance_focus_pool_id = Keys.generate_hash(RESONANCE_FOCUS_SCENE_PATH)
    _resonance_burst_pool_id = Keys.generate_hash(RESONANCE_BURST_SCENE_PATH)
    _phase_offset = rand_range(0.0, TAU)
    _setup_prism_body_visuals()
    _reset_prism_body_visuals()

func _physics_process(delta: float) -> void:
    _update_prism_body_visuals(delta)

func die(args: Entity.DieArgs = Utils.default_die_args) -> void:
    _muzzle_flare.visible = false
    _shadow.visible = false
    .die(args)

func respawn() -> void:
    .respawn()
    _reset_prism_body_visuals()

func _start_shoot_anticipation() -> void:
    _anticipation_time = 0.0

func shoot() -> void:
    _nb_shots_taken += 1
    if _current_target.size() == 0 or !is_instance_valid(_current_target[0]):
        _is_shooting = false
        _cooldown = _get_next_cooldown()
        return

    var target: Unit = _current_target[0]
    if target.dead:
        _is_shooting = false
        _cooldown = _get_next_cooldown()
        return

    SoundManager2D.play(Utils.get_rand_element(stats.shooting_sounds), global_position, stats.sound_db_mod, 0.2)
    var primary_pos: Vector2 = target.global_position
    var shot_dir: Vector2 = (primary_pos - _muzzle.global_position).normalized()
    _trigger_attack_pulse(shot_dir, 4.8)

    var damage: int = _get_prism_damage()
    _apply_prism_damage(target, damage, MAIN_BEAM_COLOR, MAIN_DAMAGE_EFFECT_SCALE)
    _spawn_beam(_muzzle.global_position, primary_pos, 8.8, MAIN_BEAM_COLOR, MAIN_GLOW_COLOR, MAIN_BEAM_DURATION, true, 1.0, 0.0)
    _scatter_from(target, primary_pos, damage)
    _try_charge_resonance(target, primary_pos, damage)

    if reset_shooting_speed_on_shoot:
        set_shooting_speed()
        reset_shooting_speed_on_shoot = false

func trigger_resonance_pulse() -> void:
    _resonance_pulse_left = RESONANCE_PULSE_DURATION
    _attack_pulse_left = max(_attack_pulse_left, ATTACK_PULSE_DURATION * 0.85)

func trigger_resonance_lead_charge(duration: float) -> void:
    _lead_charge_duration = max(0.14, duration)
    _lead_charge_left = _lead_charge_duration
    _resonance_pulse_left = max(_resonance_pulse_left, RESONANCE_PULSE_DURATION)

func _get_prism_damage() -> int:
    return int(max(1, stats.damage))

func _apply_prism_damage(target: Unit, damage: int, color: Color, effect_scale: float) -> void:
    PRISM_TOWER_DAMAGE.apply(target, self, damage, color, effect_scale, _damage_tracking_key_hash)

func _scatter_from(primary_target: Node, origin_pos: Vector2, base_damage: int) -> void:
    var target_count: int = FANTASY_CHAIN_TARGET_SERVICE.get_scaled_target_count(
        SCATTER_BASE_TARGETS,
        _scatter_targets_scaling_stats,
        player_index,
        SCATTER_MAX_TARGETS
    )
    target_count = int(min(target_count, SCATTER_DAMAGE_MULTS.size()))
    var targets: Array = _get_nearby_targets(origin_pos, [primary_target], _get_scatter_radius(), target_count)
    for i in range(targets.size()):
        var enemy: Node = targets[i]
        var color: Color = SCATTER_COLORS[i % SCATTER_COLORS.size()]
        var damage: int = int(max(1, int(round(base_damage * SCATTER_DAMAGE_MULTS[i]))))
        _apply_prism_damage(enemy, damage, color, SCATTER_DAMAGE_EFFECT_SCALE)
        _spawn_beam(
            origin_pos,
            enemy.global_position,
            4.6,
            color,
            Color(color.r, color.g, color.b, 0.38),
            SCATTER_BEAM_DURATION,
            true,
            0.34,
            SCATTER_VISUAL_DELAY
        )

func _try_charge_resonance(primary_target: Node, primary_pos: Vector2, base_damage: int) -> void:
    var towers: Array = _get_player_prism_towers()
    var tower_count: int = towers.size()
    if tower_count < RESONANCE_MIN_TOWERS:
        return

    var charge: int = _get_resonance_charge() + 1
    if charge < RESONANCE_CHARGE_REQUIRED:
        _set_resonance_charge(charge)
        return

    _set_resonance_charge(0)
    _start_resonance_relay(primary_target, primary_pos, base_damage, towers)

func _start_resonance_relay(primary_target: Node, primary_pos: Vector2, base_damage: int, towers: Array) -> void:
    var tower_count: int = towers.size()
    var extra_count: int = int(max(0, tower_count - RESONANCE_MIN_TOWERS))
    var damage_mult: float = RESONANCE_BASE_MULT + float(extra_count) * RESONANCE_EXTRA_MULT
    var radius: float = RESONANCE_RADIUS * (1.0 + float(extra_count) * RESONANCE_EXTRA_RADIUS_MULT)
    var damage: int = int(max(1, int(round(base_damage * damage_mult))))

    var support_towers: Array = []
    for tower in towers:
        if tower != self:
            tower.trigger_resonance_pulse()
            support_towers.push_back(tower)

    trigger_resonance_lead_charge(RESONANCE_RELAY_DURATION)

    var focus: Node = _get_or_create_effect(_resonance_focus_pool_id, RESONANCE_FOCUS_SCENE_PATH)
    if focus == null:
        _fire_resonance_super_beam(primary_target, primary_pos, damage, radius, extra_count)
        return

    focus.start_relay(
        support_towers,
        self,
        RESONANCE_RELAY_DURATION,
        self,
        "_fire_resonance_super_beam",
        [primary_target, primary_pos, damage, radius, extra_count]
    )

func _fire_resonance_super_beam(
    primary_target: Node,
    fallback_pos: Vector2,
    damage: int,
    radius: float,
    extra_count: int
) -> void:
    if dead:
        return

    var actual_target: Node = _get_resonance_primary_target(primary_target, fallback_pos, radius)
    var impact_pos: Vector2 = fallback_pos
    if is_instance_valid(actual_target):
        impact_pos = actual_target.global_position
    else:
        return

    SoundManager2D.play(Utils.get_rand_element(stats.shooting_sounds), global_position, stats.sound_db_mod + 2, 0.12)
    var shot_dir: Vector2 = (impact_pos - _muzzle.global_position).normalized()
    _trigger_attack_pulse(shot_dir, 8.0)
    _resonance_pulse_left = RESONANCE_PULSE_DURATION

    var beam: Node = _spawn_beam(
        _muzzle.global_position,
        impact_pos,
        17.5,
        Color("#fff7cc"),
        Color(0.68, 0.88, 1.0, 0.62),
        RESONANCE_SUPER_BEAM_DURATION,
        true,
        1.0,
        0.0
    )
    if beam != null:
        beam.set_impact_callback(self, "_on_resonance_super_beam_impact", [impact_pos, actual_target, damage, radius])
    else:
        _on_resonance_super_beam_impact(impact_pos, actual_target, damage, radius)

func _on_resonance_super_beam_impact(
    impact_pos: Vector2,
    primary_target: Node,
    damage: int,
    radius: float
) -> void:
    if dead:
        return

    if _is_valid_enemy(primary_target):
        impact_pos = primary_target.global_position

    _spawn_resonance_burst(impact_pos, radius)
    _apply_resonance_nova_damage(impact_pos, primary_target, damage, radius)

func _apply_resonance_nova_damage(center: Vector2, primary_target: Node, damage: int, radius: float) -> void:
    var hit_ids: Dictionary = {}
    if _is_valid_enemy(primary_target):
        hit_ids[primary_target.get_instance_id()] = true
        _apply_prism_damage(primary_target, damage, Color("#fff2a8"), RESONANCE_NOVA_EFFECT_SCALE)

    var main: Main = Utils.get_scene_node()
    if main == null or main._entity_spawner == null:
        return

    var enemies: Array = main._entity_spawner.get_all_enemies(false)
    for enemy in enemies:
        if !_is_valid_enemy(enemy):
            continue
        var enemy_id: int = enemy.get_instance_id()
        if hit_ids.has(enemy_id):
            continue
        if enemy.global_position.distance_to(center) > radius:
            continue
        hit_ids[enemy_id] = true
        _apply_prism_damage(enemy, damage, Color("#fff2a8"), RESONANCE_NOVA_EFFECT_SCALE)

func _get_resonance_primary_target(primary_target: Node, fallback_pos: Vector2, radius: float) -> Node:
    if _is_valid_enemy(primary_target):
        return primary_target

    var targets: Array = _get_nearby_targets(fallback_pos, [], radius, 1)
    if !targets.empty():
        return targets[0]

    var near_self: Array = _get_nearby_targets(global_position, [], stats.max_range + 120.0, 1)
    if !near_self.empty():
        return near_self[0]
    return null

func _get_scatter_radius() -> float:
    return max(1.0, stats.max_range * SCATTER_RANGE_RATE + SCATTER_RANGE_FLAT_BONUS)

func _get_nearby_targets(center: Vector2, excluded: Array, radius: float, max_count: int) -> Array:
    var main: Main = Utils.get_scene_node()
    return FANTASY_CHAIN_TARGET_SERVICE.collect_nearby_enemies(main, player_index, center, excluded, radius, max_count)

func _is_valid_enemy(node: Node) -> bool:
    return Utils.fa_can_target_enemy(player_index, node)

func _get_player_prism_towers() -> Array:
    var result: Array = []
    var main: Main = Utils.get_scene_node()
    if main == null or main._entity_spawner == null:
        return result

    for structure in main._entity_spawner.structures:
        if _is_player_prism_tower(structure):
            result.push_back(structure)
    return result

func _get_prism_tower_count() -> int:
    var main: Main = Utils.get_scene_node()
    if main == null or main._entity_spawner == null:
        return 0

    var count: int = 0
    for structure in main._entity_spawner.structures:
        if _is_player_prism_tower(structure):
            count += 1
    return count

func _is_player_prism_tower(structure) -> bool:
    return is_instance_valid(structure) and !structure.dead and structure.player_index == player_index and structure.has_method("_is_prism_tower")

func _spawn_beam(
    from_pos: Vector2,
    to_pos: Vector2,
    width: float,
    line_color: Color,
    glow_color: Color,
    duration: float,
    with_flash: bool,
    prism_mix: float = 1.0,
    delay: float = 0.0
) -> Node:
    var beam: Node = _get_or_create_effect(_beam_pool_id, BEAM_SCENE_PATH)
    if beam == null:
        return null

    beam.show_beam(from_pos, to_pos, width, line_color, glow_color, duration, with_flash, prism_mix, delay)
    return beam

func _spawn_resonance_burst(pos: Vector2, radius: float = 95.0) -> void:
    var burst: Node = _get_or_create_effect(_resonance_burst_pool_id, RESONANCE_BURST_SCENE_PATH)
    if burst == null:
        return

    burst.start_burst(pos, radius)

func _get_or_create_effect(pool_id: int, scene_path: String) -> Node:
    var main: Main = Utils.get_scene_node()
    if main == null:
        return null

    var effect: Node = main.get_node_from_pool(pool_id, main._effects)
    if !is_instance_valid(effect):
        effect = load(scene_path).instance()
        main.add_effect(effect)
        effect.set_meta("pool_id", pool_id)
    return effect

func _is_prism_tower() -> bool:
    return true

func _get_resonance_charge() -> int:
    var main: Main = Utils.get_scene_node()
    if main == null:
        return 0

    var charges: Dictionary = {}
    if main.has_meta(RESONANCE_CHARGE_META):
        charges = main.get_meta(RESONANCE_CHARGE_META)
    return int(charges.get(player_index, 0))

func _set_resonance_charge(charge: int) -> void:
    var main: Main = Utils.get_scene_node()
    if main == null:
        return

    var charges: Dictionary = {}
    if main.has_meta(RESONANCE_CHARGE_META):
        charges = main.get_meta(RESONANCE_CHARGE_META)
    charges[player_index] = charge
    main.set_meta(RESONANCE_CHARGE_META, charges)

func _setup_prism_body_visuals() -> void:
    _base_sprite_position = sprite.position
    _base_muzzle_position = _muzzle.position
    _base_shadow_scale = _shadow.scale

func _reset_prism_body_visuals() -> void:
    _anticipation_time = SHOOT_ANTICIPATION_DURATION
    _recoil_time = RECOIL_KICK_DURATION
    _recoil_dir = Vector2.ZERO
    _recoil_distance = 0.0
    _attack_pulse_left = 0.0
    _resonance_pulse_left = 0.0
    _lead_charge_left = 0.0
    _resonance_ratio_smooth = 0.0
    _tower_count_refresh_left = 0.0
    _cached_prism_tower_count = 0
    sprite.position = _base_sprite_position
    sprite.scale = Vector2.ONE
    sprite.rotation = 0.0
    _muzzle.position = _base_muzzle_position
    _shadow.scale = _base_shadow_scale
    _muzzle_flare.modulate.a = 0.0
    _shadow.visible = true

func _trigger_attack_pulse(shot_dir: Vector2, kick_distance: float = 4.8) -> void:
    _anticipation_time = SHOOT_ANTICIPATION_DURATION
    _recoil_time = 0.0
    _recoil_dir = -shot_dir if shot_dir.length_squared() > 0.001 else Vector2(0, -1)
    _recoil_distance = kick_distance
    _attack_pulse_left = ATTACK_PULSE_DURATION

func _update_prism_body_visuals(delta: float) -> void:
    if dead:
        return

    _visual_time += delta
    _anticipation_time = min(SHOOT_ANTICIPATION_DURATION, _anticipation_time + delta)
    _recoil_time = min(RECOIL_KICK_DURATION, _recoil_time + delta)
    _attack_pulse_left = max(0.0, _attack_pulse_left - delta)
    _resonance_pulse_left = max(0.0, _resonance_pulse_left - delta)
    _lead_charge_left = max(0.0, _lead_charge_left - delta)

    var attack_pulse: float = _attack_pulse_left / ATTACK_PULSE_DURATION
    var resonance_pulse: float = _resonance_pulse_left / RESONANCE_PULSE_DURATION
    var anticipation_charge: float = 0.0
    if _anticipation_time < SHOOT_ANTICIPATION_DURATION:
        anticipation_charge = sin((_anticipation_time / SHOOT_ANTICIPATION_DURATION) * PI * 0.5)
    var lead_charge: float = 0.0
    if _lead_charge_left > 0.0:
        lead_charge = sin((1.0 - _lead_charge_left / _lead_charge_duration) * PI * 0.5)

    _tower_count_refresh_left -= delta
    if _tower_count_refresh_left <= 0.0:
        _cached_prism_tower_count = _get_prism_tower_count()
        _tower_count_refresh_left = 1.0

    var has_resonance: float = 1.0 if _cached_prism_tower_count >= RESONANCE_MIN_TOWERS else 0.0
    var target_ratio: float = 0.0
    if has_resonance > 0.5:
        target_ratio = clamp(float(_get_resonance_charge()) / float(RESONANCE_CHARGE_REQUIRED), 0.0, 1.0)
        target_ratio = max(target_ratio, max(resonance_pulse, lead_charge))

    var blend: float = 1.0 - exp(-delta * 10.0)
    _resonance_ratio_smooth = lerp(_resonance_ratio_smooth, target_ratio, blend)

    var float_phase: float = (_visual_time * TAU / VISUAL_FLOAT_PERIOD) + _phase_offset
    var bob: float = sin(float_phase)
    var offset: Vector2 = Vector2(0.0, bob * VISUAL_FLOAT_AMPLITUDE)

    sprite.position = _base_sprite_position + offset
    sprite.scale = Vector2.ONE
    sprite.rotation = 0.0
    _muzzle.position = _base_muzzle_position + offset

    var exp_opacity: float = ProgressData.settings.explosion_opacity
    var proj_opacity: float = ProgressData.settings.projectile_opacity

    var shimmer_mat: ShaderMaterial = _crystal_shimmer.material
    shimmer_mat.set_shader_param("phase", _visual_time + _phase_offset)
    shimmer_mat.set_shader_param("energy", anticipation_charge * 0.55 + attack_pulse * 1.25 + resonance_pulse * 0.95 + lead_charge * 1.35)
    shimmer_mat.set_shader_param("cast_phase", lerp(1.35, -0.25, attack_pulse))
    shimmer_mat.set_shader_param("resonance", _resonance_ratio_smooth)
    _crystal_shimmer.modulate.a = proj_opacity

    var flare_strength: float = max(anticipation_charge * 0.52, max(pow(attack_pulse, 1.5), max(pow(resonance_pulse, 1.4), lead_charge * 0.90)))
    _muzzle_flare.visible = flare_strength > 0.02
    if _muzzle_flare.visible:
        _muzzle_flare.modulate = Color(
            1.0,
            lerp(0.95, 0.99, max(resonance_pulse, lead_charge)),
            lerp(0.86, 0.98, max(attack_pulse, anticipation_charge)),
            clamp(flare_strength * 0.94 * exp_opacity, 0.0, 1.0)
        )
        var charge_tighten: float = 0.36 + (1.0 - anticipation_charge) * 0.22 if anticipation_charge > attack_pulse else 0.48 + (1.0 - flare_strength) * 0.36
        _muzzle_flare.scale = Vector2.ONE * (charge_tighten + (resonance_pulse + lead_charge) * 0.28)
        _muzzle_flare.rotation = _visual_time * 1.85
