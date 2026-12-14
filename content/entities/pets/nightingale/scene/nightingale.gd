extends Pet

const DEFAULT_WEAPON_STATS = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/nightingale/nightingale_weapon_stats.tres")

const FANTASY_VISUAL_PARTS_SYNC = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/visual_parts_sync.gd")

const SWOOP_SOUNDS = [
    preload("res://weapons/melee_sounds/whoosh_swish_high_fast_01.wav"),
    preload("res://weapons/melee_sounds/whoosh_swish_high_fast_02.wav"),
    preload("res://weapons/melee_sounds/whoosh_swish_high_fast_03.wav"),
]
const HEAL_CAST_SOUNDS = [
    preload("res://entities/units/player/hp_regen_sounds/Potion_Grab_01.ogg"),
    preload("res://entities/units/player/hp_regen_sounds/Potion_Grab_02.ogg"),
]

enum FlightState {
    FLUTTER,
    INTERCEPT,
    SWOOP_PREP,
    SWOOP_DASH,
    SWOOP_RECOVER,
    LANDING,
    PERCH
}

const TARGET_REFRESH_INTERVAL: float = 0.20
const ZONE_PADDING: float = 34.0
const SOFT_LEASH_RADIUS: float = 480.0
const HARD_LEASH_RADIUS: float = 720.0
const PERCH_MAX_OWNER_DIST: float = 400.0
const SCOUT_MIN_RANGE: float = 520.0
const SCOUT_RANGE_BUFFER: float = 200.0

const ACCEL_NORMAL: float = 780.0
const ACCEL_BRAKE: float = 980.0
const DEFAULT_SPEED: float = 320.0
const MIN_ALTITUDE: float = 24.0
const MAX_ALTITUDE: float = 54.0

const DASH_PREP_DURATION: float = 0.115
const DASH_RECOVER_DURATION: float = 0.22
const DASH_EXIT_DISTANCE: float = 155.0
const DASH_MIN_LENGTH: float = 200.0
const DASH_MAX_LENGTH: float = 440.0
const DASH_SPEED_MULT: float = 3.25
const DASH_MIN_SPEED: float = 980.0
const DASH_SWEEP_HALF_WIDTH: float = 28.0
const DASH_FEATHER_INTERVAL: float = 0.105

export(String) var damage_tracking_id = "item_fantasy_nightingale"

onready var _visuals: Node2D = $Animation
onready var _parts_offset: Node2D = $Animation/Offset
onready var _dash_hitbox: Hitbox = $DashHitbox
onready var _dash_hitbox_collision: CollisionShape2D = $DashHitbox/Collision
onready var _target_shape: CircleShape2D = $TargetTriggerZone/CollisionShape2D.shape

var _dash_hitbox_shape: RectangleShape2D = null
var _dash_hitbox_enabled: bool = false
var _visual_parts_sync = FANTASY_VISUAL_PARTS_SYNC.new()
var _damage_tracking_id_hash: int = Keys.empty_hash

var _base_heal_stats: RangedWeaponStats = RangedWeaponStats.new()
var _current_heal_stats: RangedWeaponStats = RangedWeaponStats.new()
var _base_dash_stats: MeleeWeaponStats = MeleeWeaponStats.new()
var _current_dash_stats: MeleeWeaponStats = MeleeWeaponStats.new()

var _cooldown: float = 0.0
var _current_cooldown: float = 0.0

var _target_refresh_left: float = 0.0
var _attack_target: Node2D = null
var _targets_in_range: Array = []

var _state: int = FlightState.FLUTTER
var _velocity: Vector2 = Vector2.ZERO
var _altitude: float = 36.0
var _target_altitude: float = 38.0
var _desired_facing: float = 1.0

var _gliding: bool = false
var _flight_rhythm_left: float = 0.65
var _orbit_dir: float = 1.0
var _orbit_switch_left: float = 2.4
var _wander_goal: Vector2 = Vector2.ZERO
var _wander_left: float = 0.0
var _perch_cooldown: float = 4.2
var _perch_time_left: float = 0.0
var _stray_feather_cd: float = 1.4

var _habit_timer: float = 0.45
var _head_tilt_target: float = 0.0
var _head_tilt_left: float = 0.0

var _hopping: bool = false
var _hop_crouch_left: float = 0.0
var _hop_elapsed: float = 0.0
var _hop_duration: float = 0.22
var _hop_start: Vector2 = Vector2.ZERO
var _hop_end: Vector2 = Vector2.ZERO
var _hop_peak: float = 15.0

var _curve_side: float = 1.0
var _dash_elapsed: float = 0.0
var _dash_duration: float = 0.24
var _dash_prep_elapsed: float = 0.0
var _dash_prep_duration: float = DASH_PREP_DURATION
var _dash_recover_left: float = 0.0
var _dash_start: Vector2 = Vector2.ZERO
var _dash_control: Vector2 = Vector2.ZERO
var _dash_end: Vector2 = Vector2.ZERO
var _dash_target_pos: Vector2 = Vector2.ZERO
var _dash_dir: Vector2 = Vector2.RIGHT
var _dash_feather_left: float = 0.0
var _last_position: Vector2 = Vector2.ZERO


func _ready() -> void:
    _visual_parts_sync.setup_from(_parts_offset, sprite)
    if is_instance_valid(_visuals):
        _visuals.set_visual_opacity(_animation.modulate.a)


func init(zone_min_pos: Vector2, zone_max_pos: Vector2, p_players_ref: Array = [], entity_spawner_ref = null) -> void:
    .init(zone_min_pos, zone_max_pos, p_players_ref, entity_spawner_ref)
    _damage_tracking_id_hash = Keys.generate_hash(damage_tracking_id)
    _dash_hitbox.from = self
    _dash_hitbox.damage_tracking_key_hash = _damage_tracking_id_hash
    _dash_hitbox_collision.shape = _dash_hitbox_collision.shape.duplicate()
    _dash_hitbox_shape = _dash_hitbox_collision.shape as RectangleShape2D
    _dash_hitbox.set_as_toplevel(true)
    _disable_dash_hitbox()
    _reset_behavior_state()


func update_data(effect: PetEffect) -> void:
    .update_data(effect)
    _base_heal_stats = effect.weapon_stats
    _base_dash_stats = effect.dash_weapon_stats
    reload_data()
    _end_of_wave = false
    _disable_dash_hitbox()
    _reset_behavior_state()
    _cooldown = rand_range(0.35, 0.75) * _current_heal_stats.cooldown
    _current_cooldown = rand_range(0.35, 0.75) * _current_dash_stats.cooldown
    _animation_player.stop()
    _set_outlines()


func respawn() -> void:
    .respawn()
    _end_of_wave = false
    _disable_dash_hitbox()
    _reset_behavior_state()
    _animation_player.stop()
    _set_outlines()


func should_data_be_reload() -> bool:
    return true


func reload_data() -> void:
    var heal_args := WeaponServiceInitStatsArgs.new()
    _current_heal_stats = WeaponService.init_ranged_pet_stats(_base_heal_stats, player_index, false, heal_args)
    var dash_args := WeaponServiceInitStatsArgs.new()
    _current_dash_stats = WeaponService.init_melee_pet_stats(_base_dash_stats, player_index, dash_args)
    _apply_current_stats()


func set_current_stats(new_stats: Array) -> void:
    _current_heal_stats = new_stats[0]
    _current_dash_stats = new_stats[1]
    _apply_current_stats()


func _apply_current_stats() -> void:
    _current_heal_stats.max_range = DEFAULT_WEAPON_STATS.max_range
    _current_dash_stats.max_range = _base_dash_stats.max_range
    _current_heal_stats.burning_data.from = self
    _current_dash_stats.burning_data.from = self
    _apply_dash_stats_to_hitbox()
    var radius: float = max(SCOUT_MIN_RANGE, _current_dash_stats.max_range + SCOUT_RANGE_BUFFER)
    if _target_shape.radius != radius:
        _target_shape.radius = radius
        _target_refresh_left = 0.0


func get_stats() -> Array:
    return [_current_heal_stats, _current_dash_stats]


func _set_outlines(alpha: float = 1.0, desaturation: float = 0.0) -> void:
    ._set_outlines(alpha, desaturation)
    _visual_parts_sync.sync_from(sprite)


func _update_transparency(value) -> void:
    ._update_transparency(value)
    if is_instance_valid(_visuals):
        _visuals.set_visual_opacity(value)


func update_animation(_movement: Vector2) -> void:
    pass


func end_of_wave_callback() -> void:
    _disable_dash_hitbox()
    _attack_target = null
    if _state != FlightState.PERCH:
        _state = FlightState.LANDING
    _perch_time_left = 999.0
    .end_of_wave_callback()


func die(args: Entity.DieArgs = Utils.default_die_args) -> void:
    _disable_dash_hitbox()
    _attack_target = null
    if is_instance_valid(_visuals):
        _visuals.on_death()
    .die(args)


func _exit_tree() -> void:
    _disable_dash_hitbox()
    for target in _targets_in_range:
        _disconnect_target(target)
    _targets_in_range.clear()


func _integrate_forces(state: Physics2DDirectBodyState) -> void:
    state.transform.origin = global_position
    state.linear_velocity = Vector2.ZERO


func _reset_behavior_state() -> void:
    _attack_target = null
    _target_refresh_left = 0.0
    _state = FlightState.FLUTTER
    _velocity = Vector2.RIGHT.rotated(rand_range(-PI, PI)) * (DEFAULT_SPEED * 0.5)
    _last_position = global_position
    _altitude = rand_range(32.0, 44.0)
    _target_altitude = _altitude
    _desired_facing = 1.0 if _velocity.x >= 0.0 else -1.0
    _gliding = false
    _flight_rhythm_left = rand_range(0.45, 0.90)
    _orbit_dir = 1.0 if randf() < 0.5 else -1.0
    _orbit_switch_left = rand_range(2.0, 3.8)
    _wander_goal = global_position
    _wander_left = 0.0
    _perch_cooldown = rand_range(4.2, 7.0)
    _perch_time_left = 0.0
    _stray_feather_cd = rand_range(1.1, 2.2)
    _habit_timer = rand_range(0.35, 0.80)
    _head_tilt_target = 0.0
    _head_tilt_left = 0.0
    _hopping = false
    _hop_crouch_left = 0.0
    _hop_elapsed = 0.0
    _curve_side = 1.0 if randf() < 0.5 else -1.0
    _dash_elapsed = 0.0
    _dash_prep_elapsed = 0.0
    _dash_recover_left = 0.0
    _dash_feather_left = 0.0
    _dash_dir = Vector2(_desired_facing, 0.0)
    if is_instance_valid(_visuals):
        _visuals.reset(_altitude)


func _physics_process(delta: float) -> void:
    if dead:
        return

    _last_position = global_position
    _stray_feather_cd = max(0.0, _stray_feather_cd - delta)

    if _end_of_wave:
        _update_end_of_wave(delta)
        return

    var ticks: float = Utils.physics_one(delta)
    _cooldown = max(0.0, _cooldown - ticks)
    _current_cooldown = max(0.0, _current_cooldown - ticks)

    _target_refresh_left -= delta
    if _target_refresh_left <= 0.0 or (_attack_target != null and not _has_target()):
        _refresh_target()

    var has_enemy: bool = _has_target()
    var owner_pos: Vector2 = _get_owner_position()
    var owner_dist: float = global_position.distance_to(owner_pos)

    var flap_urgency: float = 0.0
    var hop_height: float = 0.0
    var hop_wing_lift: float = 0.0

    match _state:
        FlightState.FLUTTER:
            if has_enemy:
                _enter_intercept()
                flap_urgency = _update_intercept(delta, owner_pos, owner_dist)
            else:
                flap_urgency = _update_flutter(delta, owner_pos, owner_dist)
        FlightState.INTERCEPT:
            if not has_enemy:
                _state = FlightState.FLUTTER
                _wander_left = 0.0
                _perch_cooldown = rand_range(2.6, 4.8)
                flap_urgency = _update_flutter(delta, owner_pos, owner_dist)
            else:
                flap_urgency = _update_intercept(delta, owner_pos, owner_dist)
        FlightState.SWOOP_PREP:
            flap_urgency = _update_swoop_prep(delta)
        FlightState.SWOOP_DASH:
            flap_urgency = _update_swoop_dash(delta)
        FlightState.SWOOP_RECOVER:
            flap_urgency = _update_swoop_recover(delta)
        FlightState.LANDING:
            if has_enemy or owner_dist > PERCH_MAX_OWNER_DIST or _needs_to_fly_to_injured_ally():
                _take_off(has_enemy)
            else:
                flap_urgency = _update_landing(delta)
        FlightState.PERCH:
            if has_enemy or owner_dist > PERCH_MAX_OWNER_DIST + 40.0 or _perch_time_left <= 0.0 or _needs_to_fly_to_injured_ally():
                _take_off(has_enemy)
            else:
                var hop_state: Vector2 = _update_perch(delta)
                hop_height = hop_state.x
                hop_wing_lift = hop_state.y

    if _cooldown <= 0.0 and _state != FlightState.SWOOP_PREP and _state != FlightState.SWOOP_DASH:
        _try_cast_heal()

    if _current_cooldown <= 0.0 and has_enemy and (_state == FlightState.INTERCEPT or _state == FlightState.FLUTTER):
        if not _needs_to_fly_to_injured_ally():
            _try_start_swoop_dash()

    _update_head_tilt_decay(delta)
    _update_facing()

    var prep_ratio: float = clamp(_dash_prep_elapsed / max(0.001, _dash_prep_duration), 0.0, 1.0) if _state == FlightState.SWOOP_PREP else 0.0
    var flaring: bool = _state == FlightState.LANDING or _state == FlightState.SWOOP_RECOVER
    _visuals.animate(
        delta,
        _velocity,
        _altitude,
        _gliding,
        _state == FlightState.PERCH,
        flaring,
        _desired_facing,
        prep_ratio,
        _state == FlightState.SWOOP_DASH,
        _dash_dir,
        _head_tilt_target,
        hop_height,
        hop_wing_lift,
        flap_urgency
    )


func _update_end_of_wave(delta: float) -> void:
    var hop_height: float = 0.0
    var hop_wing_lift: float = 0.0
    var flap_urgency: float = 0.0
    if _state == FlightState.PERCH:
        var hop_state: Vector2 = _update_perch(delta)
        hop_height = hop_state.x
        hop_wing_lift = hop_state.y
    else:
        _state = FlightState.LANDING
        flap_urgency = _update_landing(delta)

    _update_head_tilt_decay(delta)
    _visuals.animate(
        delta,
        _velocity,
        _altitude,
        false,
        _state == FlightState.PERCH,
        _state == FlightState.LANDING,
        _desired_facing,
        0.0,
        false,
        _dash_dir,
        _head_tilt_target,
        hop_height,
        hop_wing_lift,
        flap_urgency
    )


func _enter_intercept() -> void:
    _state = FlightState.INTERCEPT
    _head_tilt_target = 0.0
    _head_tilt_left = 0.0
    _orbit_switch_left = rand_range(1.8, 3.4)


func _take_off(has_enemy: bool) -> void:
    _hopping = false
    _hop_crouch_left = 0.0
    _head_tilt_target = 0.0
    _head_tilt_left = 0.0
    _state = FlightState.INTERCEPT if has_enemy else FlightState.FLUTTER
    _gliding = false
    _flight_rhythm_left = rand_range(0.50, 0.85)
    _target_altitude = rand_range(34.0, 48.0)
    _perch_cooldown = rand_range(4.4, 7.4)
    _wander_left = 0.0
    var boost_dir: Vector2
    if has_enemy and _has_target():
        boost_dir = (_target_position(_attack_target) - global_position).normalized()
    else:
        boost_dir = Vector2(_desired_facing, rand_range(-0.6, 0.6)).normalized()
    _velocity = boost_dir * (_get_flight_speed() * 0.78)
    _visuals.trigger_takeoff_burst()


func _update_flutter(delta: float, owner_pos: Vector2, owner_dist: float) -> float:
    _wander_left -= delta
    _perch_cooldown -= delta
    _orbit_switch_left -= delta
    if _orbit_switch_left <= 0.0:
        _orbit_switch_left = rand_range(2.2, 4.2)
        _orbit_dir *= -1.0

    var injured_ally: Player = _find_injured_ally_outside_heal_range()
    if injured_ally != null:
        var to_ally: Vector2 = (injured_ally.global_position - global_position).normalized()
        var arc: Vector2 = to_ally.tangent() * (_orbit_dir * 0.22)
        var speed: float = _get_flight_speed()
        return _step_aerial_motion(delta, (to_ally + arc).normalized() * (speed * 1.18), speed, false)

    if _perch_cooldown <= 0.0 and owner_dist < PERCH_MAX_OWNER_DIST:
        _state = FlightState.LANDING
        _gliding = false
        return 0.8

    var speed: float = _get_flight_speed()
    var desired_vel: Vector2
    if owner_dist > SOFT_LEASH_RADIUS:
        var to_owner: Vector2 = (owner_pos - global_position).normalized()
        var curve: Vector2 = to_owner.tangent() * (_orbit_dir * 0.30)
        var catchup: float = clamp(
            1.0 + (owner_dist - SOFT_LEASH_RADIUS) / max(1.0, HARD_LEASH_RADIUS - SOFT_LEASH_RADIUS) * 0.65,
            1.0, 1.65
        )
        desired_vel = (to_owner + curve).normalized() * (speed * catchup)
        _wander_left = 0.0
    else:
        if _wander_left <= 0.0 or global_position.distance_squared_to(_wander_goal) < 60.0 * 60.0:
            _pick_free_wander_goal(owner_pos)
        var to_goal: Vector2 = _wander_goal - global_position
        var dir: Vector2 = to_goal.normalized() if to_goal.length_squared() > 1.0 else Vector2(_desired_facing, 0.0)
        var arc: Vector2 = dir.tangent() * (_orbit_dir * 0.42)
        desired_vel = (dir + arc).normalized() * (speed * 0.88)

    return _step_aerial_motion(delta, desired_vel, speed, false)


func _update_intercept(delta: float, owner_pos: Vector2, owner_dist: float) -> float:
    _orbit_switch_left -= delta
    if _orbit_switch_left <= 0.0:
        _orbit_switch_left = rand_range(1.7, 3.2)
        _orbit_dir *= -1.0
        _target_altitude = rand_range(MIN_ALTITUDE + 6.0, MAX_ALTITUDE)

    var speed: float = _get_flight_speed()
    var injured_ally: Player = _find_injured_ally_outside_heal_range()
    if injured_ally != null:
        var to_ally: Vector2 = (injured_ally.global_position - global_position).normalized()
        var arc: Vector2 = to_ally.tangent() * (_orbit_dir * 0.24)
        return _step_aerial_motion(delta, (to_ally + arc).normalized() * (speed * 1.22), speed, true)

    var enemy_pos: Vector2 = _target_position(_attack_target)
    var to_enemy: Vector2 = enemy_pos - global_position
    var dist: float = to_enemy.length()
    var dir: Vector2 = to_enemy / max(dist, 0.001)
    var dash_range: float = _current_dash_stats.max_range
    var preferred_range: float = clamp(dash_range * 0.56, 145.0, max(170.0, dash_range - 50.0))

    var radial_weight: float = clamp((dist - preferred_range) / max(80.0, preferred_range * 0.55), -0.90, 1.0)
    var tangent_weight: float = 0.86 if dist <= dash_range * 1.05 else 0.36
    var steer: Vector2 = dir * radial_weight + dir.tangent() * (_orbit_dir * tangent_weight)

    if owner_dist > SOFT_LEASH_RADIUS:
        var tether_strength: float = clamp((owner_dist - SOFT_LEASH_RADIUS) / 210.0, 0.0, 1.35)
        steer += (owner_pos - global_position).normalized() * tether_strength

    var speed_mult: float = 1.08 if dist > dash_range else 0.96
    var desired_vel: Vector2 = steer.normalized() * (speed * speed_mult) if steer.length_squared() > 0.001 else Vector2.ZERO
    return _step_aerial_motion(delta, desired_vel, speed, true)


func _step_aerial_motion(delta: float, desired_vel: Vector2, base_speed: float, in_combat: bool) -> float:
    var prev_vel: Vector2 = _velocity
    var braking: bool = desired_vel.length_squared() < _velocity.length_squared() or _velocity.dot(desired_vel) < 0.0
    var accel: float = ACCEL_BRAKE if braking else ACCEL_NORMAL
    _velocity = _velocity.move_toward(desired_vel, accel * delta)
    _advance_position(delta)

    var turn_delta: float = 0.0
    if prev_vel.length_squared() > 900.0 and _velocity.length_squared() > 900.0:
        turn_delta = abs(wrapf(_velocity.angle() - prev_vel.angle(), -PI, PI)) / max(delta, 0.001)
    var speed_demand: float = (desired_vel.length() - _velocity.length()) / max(base_speed, 1.0)

    _flight_rhythm_left -= delta
    if turn_delta > 2.3 or speed_demand > 0.25 or _altitude < MIN_ALTITUDE + 2.0:
        if _gliding:
            _gliding = false
            _flight_rhythm_left = rand_range(0.38, 0.72)
    elif _flight_rhythm_left <= 0.0:
        _gliding = not _gliding
        if _gliding:
            _flight_rhythm_left = rand_range(0.42, 0.82) if in_combat else rand_range(0.55, 1.05)
        else:
            _flight_rhythm_left = rand_range(0.38, 0.74)
            _target_altitude = rand_range(MIN_ALTITUDE + 8.0, MAX_ALTITUDE)

    if _stray_feather_cd <= 0.0:
        var should_drop: bool = (turn_delta > 2.8 and randf() < 0.45) or (_velocity.length() > base_speed * 0.72 and randf() < 0.03)
        if should_drop:
            _visuals.spawn_stray_feather(_velocity)
            _stray_feather_cd = rand_range(1.25, 2.35)

    var desired_alt: float = _target_altitude - (7.0 if _gliding else 0.0)
    desired_alt = clamp(desired_alt, MIN_ALTITUDE, MAX_ALTITUDE)
    var alt_rate: float = 2.6 if _gliding else 4.8
    _altitude = lerp(_altitude, desired_alt, min(1.0, delta * alt_rate))

    var urgency: float = clamp(turn_delta * 0.16 + max(0.0, speed_demand) * 0.9, 0.0, 1.0)
    if _altitude < _target_altitude - 4.0 and not _gliding:
        urgency = max(urgency, 0.55)
    return urgency


func _try_start_swoop_dash() -> void:
    var target: Node2D = _pick_dash_target()
    if not _can_target(target):
        return

    _attack_target = target
    _dash_target_pos = _target_position(target)
    var to_target: Vector2 = _dash_target_pos - global_position
    _dash_dir = to_target.normalized() if to_target.length_squared() > 1.0 else Vector2(_desired_facing, 0.0)
    if abs(_dash_dir.x) > 0.08:
        _desired_facing = 1.0 if _dash_dir.x > 0.0 else -1.0

    _curve_side = -_curve_side
    _gliding = false
    _state = FlightState.SWOOP_PREP
    _dash_prep_elapsed = 0.0
    var cd_sec: float = float(_current_dash_stats.cooldown) / float(Utils.TICKS_PER_SECOND)
    _dash_prep_duration = clamp(min(DASH_PREP_DURATION, cd_sec * 0.16), 0.055, DASH_PREP_DURATION)


func _update_swoop_prep(delta: float) -> float:
    _dash_prep_elapsed += delta
    if _has_target():
        _dash_target_pos = _target_position(_attack_target)
        var to_target: Vector2 = _dash_target_pos - global_position
        if to_target.length_squared() > 1.0:
            _dash_dir = to_target.normalized()
            if abs(_dash_dir.x) > 0.08:
                _desired_facing = 1.0 if _dash_dir.x > 0.0 else -1.0

    var pullback: Vector2 = -_dash_dir * 125.0 + _dash_dir.tangent() * (_curve_side * 55.0)
    _velocity = _velocity.move_toward(pullback, ACCEL_BRAKE * 1.15 * delta)
    _advance_position(delta)
    _altitude = lerp(_altitude, MAX_ALTITUDE + 4.0, min(1.0, delta * 12.0))

    if _dash_prep_elapsed >= _dash_prep_duration:
        _begin_swoop_dash()
    return 0.95


func _begin_swoop_dash() -> void:
    if _has_target():
        _dash_target_pos = _target_position(_attack_target)

    _dash_start = global_position
    var to_target: Vector2 = _dash_target_pos - _dash_start
    var dist_in: float = to_target.length()
    var dir_in: Vector2 = to_target / max(dist_in, 0.001) if dist_in > 1.0 else Vector2(_desired_facing, 0.0)

    var exit_angle: float = _curve_side * rand_range(0.14, 0.24)
    var dir_out: Vector2 = dir_in.rotated(exit_angle)
    var desired_exit: float = clamp(max(DASH_EXIT_DISTANCE, DASH_MIN_LENGTH - dist_in), 125.0, 195.0)
    var max_exit: float = max(110.0, DASH_MAX_LENGTH - dist_in)
    var dist_out: float = min(desired_exit, max_exit)

    _dash_end = _clamp_to_zone(_dash_target_pos + dir_out * dist_out)
    var actual_out: float = _dash_target_pos.distance_to(_dash_end)
    if actual_out < 55.0:
        _dash_end = _clamp_to_zone(_dash_target_pos + dir_in.rotated(-exit_angle * 1.6) * 135.0)
        actual_out = _dash_target_pos.distance_to(_dash_end)

    var total_span: float = max(120.0, dist_in + actual_out)
    var t_hit: float = clamp(dist_in / total_span, 0.32, 0.68)
    var denom: float = max(0.08, 2.0 * (1.0 - t_hit) * t_hit)
    var control_raw: Vector2 = (_dash_target_pos - (1.0 - t_hit) * (1.0 - t_hit) * _dash_start - t_hit * t_hit * _dash_end) / denom
    _dash_control = _clamp_to_zone(control_raw)

    var dash_speed: float = max(DASH_MIN_SPEED, _get_flight_speed() * DASH_SPEED_MULT)
    _dash_duration = clamp(total_span / dash_speed, 0.16, 0.34)
    _dash_elapsed = 0.0
    _dash_feather_left = 0.055
    _dash_dir = dir_in
    if abs(_dash_dir.x) > 0.08:
        _desired_facing = 1.0 if _dash_dir.x > 0.0 else -1.0

    _state = FlightState.SWOOP_DASH
    _dash_hitbox.ignored_objects.clear()
    _enable_dash_hitbox()
    _position_sweep_hitbox(_dash_start, _dash_start + _dash_dir * 20.0)
    _visuals.trigger_dash_launch(_dash_dir)

    var sound: AudioStream = SWOOP_SOUNDS[randi() % SWOOP_SOUNDS.size()]
    SoundManager2D.play(sound, global_position, -16.0, 0.14)


func _update_swoop_dash(delta: float) -> float:
    _dash_elapsed += delta
    var raw_t: float = clamp(_dash_elapsed / max(0.01, _dash_duration), 0.0, 1.0)
    var eased_t: float = _ease_swoop(raw_t)
    var next_pos: Vector2 = _clamp_to_zone(_bezier2(_dash_start, _dash_control, _dash_end, eased_t))
    var tangent: Vector2 = _bezier2_tangent(_dash_start, _dash_control, _dash_end, eased_t)
    if tangent.length_squared() > 1.0:
        _dash_dir = tangent.normalized()
    if abs(_dash_dir.x) > 0.08:
        _desired_facing = 1.0 if _dash_dir.x > 0.0 else -1.0

    _velocity = (next_pos - global_position) / max(delta, 0.001)
    global_position = next_pos
    _altitude = lerp(42.0, 17.0, sin(raw_t * PI))

    _position_sweep_hitbox(_last_position, global_position)

    _dash_feather_left -= delta
    if _dash_feather_left <= 0.0:
        _dash_feather_left = DASH_FEATHER_INTERVAL
        _visuals.spawn_dash_feather(_dash_dir)

    if raw_t >= 1.0:
        _finish_swoop_dash()
    return 1.0


func _finish_swoop_dash() -> void:
    _disable_dash_hitbox()
    _current_cooldown = _current_dash_stats.cooldown
    _state = FlightState.SWOOP_RECOVER
    _dash_recover_left = DASH_RECOVER_DURATION
    var exit_dir: Vector2 = _dash_dir.normalized() if _dash_dir.length_squared() > 0.01 else Vector2(_desired_facing, 0.0)
    _velocity = exit_dir * (_get_flight_speed() * 1.25)
    _target_altitude = rand_range(38.0, 50.0)
    _visuals.trigger_dash_pullup(exit_dir)


func _update_swoop_recover(delta: float) -> float:
    _dash_recover_left -= delta
    var speed: float = _get_flight_speed()
    var exit_dir: Vector2 = _velocity.normalized() if _velocity.length_squared() > 100.0 else _dash_dir
    var bank_dir: Vector2 = (exit_dir + exit_dir.tangent() * (_curve_side * 0.55)).normalized()
    var desired_vel: Vector2 = bank_dir * (speed * 0.92)
    _velocity = _velocity.move_toward(desired_vel, ACCEL_BRAKE * 1.05 * delta)
    _advance_position(delta)
    _altitude = lerp(_altitude, _target_altitude, min(1.0, delta * 9.5))

    if _dash_recover_left <= 0.0:
        _state = FlightState.INTERCEPT if _has_target() else FlightState.FLUTTER
        _gliding = true
        _flight_rhythm_left = rand_range(0.35, 0.65)
        _wander_left = 0.0
    return 0.78


func _apply_dash_stats_to_hitbox() -> void:
    if not is_instance_valid(_dash_hitbox):
        return
    var hitbox_args: Hitbox.HitboxArgs = Hitbox.HitboxArgs.new().set_from_weapon_stats(_current_dash_stats)
    _dash_hitbox.projectiles_on_hit = []
    _dash_hitbox.effect_scale = _current_dash_stats.effect_scale
    _dash_hitbox.set_damage(_current_dash_stats.damage, hitbox_args)
    _dash_hitbox.speed_percent_modifier = _current_dash_stats.speed_percent_modifier
    _dash_hitbox.from = self
    _dash_hitbox.damage_tracking_key_hash = _damage_tracking_id_hash


func _enable_dash_hitbox() -> void:
    if _dash_hitbox_enabled or not is_instance_valid(_dash_hitbox):
        return
    _dash_hitbox_enabled = true
    _dash_hitbox.active = true
    _dash_hitbox.enable()


func _disable_dash_hitbox() -> void:
    if not _dash_hitbox_enabled or not is_instance_valid(_dash_hitbox):
        return
    _dash_hitbox_enabled = false
    _dash_hitbox.disable()
    _dash_hitbox.active = false
    _dash_hitbox.ignored_objects.clear()


func _position_sweep_hitbox(from_pos: Vector2, to_pos: Vector2) -> void:
    if not is_instance_valid(_dash_hitbox) or _dash_hitbox_shape == null:
        return
    var movement: Vector2 = to_pos - from_pos
    if movement.length_squared() <= 1.0:
        movement = _dash_dir * 14.0
    var seg_len: float = movement.length() + 36.0
    _dash_hitbox.global_position = (from_pos + to_pos) * 0.5
    _dash_hitbox.global_rotation = movement.angle()
    _dash_hitbox_collision.position = Vector2.ZERO
    _dash_hitbox_shape.extents = Vector2(max(24.0, seg_len * 0.5), DASH_SWEEP_HALF_WIDTH)
    _dash_hitbox.set_knockback(movement.normalized(), _current_dash_stats.knockback, _current_dash_stats.knockback_piercing)


func _on_DashHitbox_hit_something(thing_hit: Node, _damage_dealt: int) -> void:
    if not is_instance_valid(thing_hit):
        return
    if not _dash_hitbox.ignored_objects.has(thing_hit):
        _dash_hitbox.ignored_objects.append(thing_hit)
    RunData.manage_life_steal(_current_dash_stats, player_index)
    if is_instance_valid(_visuals):
        _visuals.spawn_hit_feathers(thing_hit.global_position, _dash_dir)


func _try_cast_heal() -> void:
    var target_player: Player = _find_heal_target_in_range()
    if target_player == null:
        return

    var launch_dir: Vector2 = (target_player.global_position - global_position).normalized()
    if launch_dir.length_squared() <= 0.001:
        launch_dir = Vector2(_desired_facing, 0.0)
    if abs(launch_dir.x) > 0.12:
        _desired_facing = 1.0 if launch_dir.x > 0.0 else -1.0

    var launch_pos: Vector2 = _visuals.get_beak_world_position(launch_dir)
    var aim_vec: Vector2 = target_player.global_position - launch_pos
    var base_angle: float = aim_vec.angle() if aim_vec.length_squared() > 1.0 else launch_dir.angle()

    var count: int = max(1, _current_heal_stats.nb_projectiles)
    var spread: float = _current_heal_stats.projectile_spread
    var args := WeaponServiceSpawnProjectileArgs.new()
    args.from_player_index = player_index
    args.damage_tracking_key_hash = _damage_tracking_id_hash

    for i in range(count):
        var proj_angle: float = base_angle
        if count > 1 and spread > 0.0:
            proj_angle = base_angle + rand_range(-spread, spread)
        args.knockback_direction = Vector2(cos(proj_angle), sin(proj_angle))
        var proj = WeaponService.spawn_projectile(launch_pos, _current_heal_stats, proj_angle, self, args)
        var side: float = (1.0 if (i % 2 == 0) else -1.0) * _orbit_dir
        proj.set_heal_target(target_player, side * rand_range(0.18, 0.30))

    _visuals.trigger_heal_sing(launch_dir)
    var sound: AudioStream = HEAL_CAST_SOUNDS[randi() % HEAL_CAST_SOUNDS.size()]
    SoundManager2D.play(sound, global_position, -14.0, 0.16)
    _cooldown = _current_heal_stats.cooldown


func on_heal_orb_hit(world_pos: Vector2) -> void:
    if is_instance_valid(_visuals):
        _visuals.spawn_heal_impact_bloom(world_pos)


func _find_heal_target_in_range() -> Player:
    var max_range: float = _current_heal_stats.max_range
    var max_range_sq: float = max_range * max_range

    var best_injured: Player = null
    var lowest_ratio: float = 2.0

    for p in players_ref:
        if not _can_player_receive_healing(p):
            continue
        if p.current_stats.health >= p.max_stats.health:
            continue
        var dsq: float = global_position.distance_squared_to(p.global_position)
        if dsq > max_range_sq:
            continue
        var ratio: float = float(p.current_stats.health) / max(1.0, float(p.max_stats.health))
        if ratio < lowest_ratio:
            lowest_ratio = ratio
            best_injured = p

    return best_injured


func _find_injured_ally_outside_heal_range() -> Player:
    if _cooldown > 20.0:
        return null
    var max_range: float = _current_heal_stats.max_range
    var comfort_sq: float = pow(max_range * 0.85, 2)
    var best_injured: Player = null
    var lowest_ratio: float = 2.0

    for p in players_ref:
        if not _can_player_receive_healing(p):
            continue
        if p.current_stats.health >= p.max_stats.health:
            continue
        var dsq: float = global_position.distance_squared_to(p.global_position)
        if dsq <= comfort_sq:
            return null
        var ratio: float = float(p.current_stats.health) / max(1.0, float(p.max_stats.health))
        if ratio < lowest_ratio:
            lowest_ratio = ratio
            best_injured = p

    return best_injured


func _needs_to_fly_to_injured_ally() -> bool:
    return _find_injured_ally_outside_heal_range() != null


func _can_player_receive_healing(p: Player) -> bool:
    return is_instance_valid(p) and not p.dead \
        and not RunData.get_player_effect_bool(Keys.no_heal_hash, p.player_index) \
        and RunData.get_player_effect(Keys.torture_hash, p.player_index) <= 0


func _update_landing(delta: float) -> float:
    _gliding = false
    _velocity = _velocity.move_toward(Vector2.ZERO, ACCEL_BRAKE * 0.95 * delta)
    _advance_position(delta)
    _altitude = move_toward(_altitude, 0.0, delta * 95.0)
    if _altitude <= 0.5 and _velocity.length() < 42.0:
        _altitude = 0.0
        _velocity = Vector2.ZERO
        _state = FlightState.PERCH
        _perch_time_left = rand_range(1.8, 3.2) if not _end_of_wave else 999.0
        _habit_timer = rand_range(0.24, 0.58)
        _hopping = false
        _hop_crouch_left = 0.0
        _visuals.trigger_hop_squash(0.14)
        _visuals.trigger_tail_flick()
    return 0.85


func _update_perch(delta: float) -> Vector2:
    _gliding = false
    _altitude = 0.0
    if not _end_of_wave:
        _perch_time_left -= delta

    var hop_height: float = 0.0
    var hop_wing_lift: float = 0.0

    if _hop_crouch_left > 0.0:
        _hop_crouch_left -= delta
        if _hop_crouch_left <= 0.0:
            _hopping = true
            _hop_elapsed = 0.0
            _visuals.trigger_hop_squash(-0.15)
        return Vector2.ZERO

    if _hopping:
        _hop_elapsed += delta
        var t: float = clamp(_hop_elapsed / max(0.01, _hop_duration), 0.0, 1.0)
        global_position = _hop_start.linear_interpolate(_hop_end, t)
        hop_height = sin(t * PI) * _hop_peak
        hop_wing_lift = sin(t * PI) * 0.68
        if t >= 1.0:
            _hopping = false
            global_position = _hop_end
            _visuals.trigger_hop_squash(0.16)
            _visuals.trigger_tail_flick()
            _habit_timer = rand_range(0.28, 0.72)
        return Vector2(hop_height, hop_wing_lift)

    _habit_timer -= delta
    if _habit_timer <= 0.0:
        var roll: float = randf()
        if roll < 0.44:
            var hop_angle: float = rand_range(-PI, PI)
            var hop_dist: float = rand_range(22.0, 42.0)
            var dest: Vector2 = _clamp_to_zone(global_position + Vector2.RIGHT.rotated(hop_angle) * hop_dist)
            if dest.distance_to(global_position) >= 12.0:
                _hop_start = global_position
                _hop_end = dest
                _hop_duration = rand_range(0.19, 0.25)
                _hop_peak = rand_range(12.0, 18.0)
                _hop_crouch_left = 0.06
                _head_tilt_target = 0.0
                _head_tilt_left = 0.0
                if abs(_hop_end.x - _hop_start.x) > 4.0:
                    _desired_facing = 1.0 if _hop_end.x > _hop_start.x else -1.0
                _visuals.trigger_hop_squash(0.13)
            else:
                _habit_timer = 0.30
        elif roll < 0.74:
            _head_tilt_target = (-1.0 if randf() < 0.5 else 1.0) * rand_range(0.16, 0.26)
            _head_tilt_left = rand_range(0.30, 0.54)
            _visuals.trigger_tail_flick()
            _habit_timer = _head_tilt_left + rand_range(0.24, 0.55)
        else:
            _desired_facing = -_desired_facing
            _head_tilt_target = _desired_facing * 0.14
            _head_tilt_left = 0.26
            _visuals.trigger_tail_flick()
            _habit_timer = rand_range(0.32, 0.66)

    return Vector2.ZERO


func _update_head_tilt_decay(delta: float) -> void:
    if _head_tilt_left > 0.0:
        _head_tilt_left -= delta
        if _head_tilt_left <= 0.0:
            _head_tilt_target = 0.0


func _pick_free_wander_goal(owner_pos: Vector2) -> void:
    _wander_left = rand_range(1.6, 3.0)
    var angle: float = (global_position - owner_pos).angle() + _orbit_dir * rand_range(0.75, 1.90)
    var radius: float = rand_range(130.0, 390.0)
    _wander_goal = _clamp_to_zone(owner_pos + Vector2(cos(angle), sin(angle)) * radius)


func _advance_position(delta: float) -> void:
    var raw_next: Vector2 = global_position + _velocity * delta
    var next_pos: Vector2 = _clamp_to_zone(raw_next)
    var hit_x: bool = abs(next_pos.x - raw_next.x) > 0.01
    var hit_y: bool = abs(next_pos.y - raw_next.y) > 0.01
    if hit_x:
        _velocity.x = -_velocity.x * 0.35
    if hit_y:
        _velocity.y = -_velocity.y * 0.35
    if hit_x or hit_y:
        _orbit_dir *= -1.0
    global_position = next_pos


func _clamp_to_zone(point: Vector2) -> Vector2:
    return Vector2(
        clamp(point.x, ZoneService.current_zone_min_position.x + ZONE_PADDING, ZoneService.current_zone_max_position.x - ZONE_PADDING),
        clamp(point.y, ZoneService.current_zone_min_position.y + ZONE_PADDING, ZoneService.current_zone_max_position.y - ZONE_PADDING)
    )


func _update_facing() -> void:
    if _state == FlightState.PERCH or _state == FlightState.SWOOP_DASH or _state == FlightState.SWOOP_PREP:
        return
    if _state == FlightState.INTERCEPT and _has_target() and _current_cooldown < 14.0:
        var dx: float = _target_position(_attack_target).x - global_position.x
        if abs(dx) > 16.0:
            _desired_facing = 1.0 if dx > 0.0 else -1.0
            return
    if abs(_velocity.x) > 20.0:
        _desired_facing = 1.0 if _velocity.x > 0.0 else -1.0


func _get_flight_speed() -> float:
    var speed: float = get_move_speed()
    return speed if speed > 1.0 else DEFAULT_SPEED


func _get_owner_position() -> Vector2:
    if player_index >= 0 and player_index < players_ref.size():
        var owner = players_ref[player_index]
        if is_instance_valid(owner):
            return owner.global_position
    return (ZoneService.current_zone_min_position + ZoneService.current_zone_max_position) * 0.5


func _has_target() -> bool:
    return _can_target(_attack_target)


func _can_target(enemy: Node2D) -> bool:
    return Utils.fa_can_target_enemy(player_index, enemy) and not enemy._prevent_targeting and not enemy._hurtbox.is_disabled()


func _target_position(enemy: Node2D) -> Vector2:
    return enemy.aim_shape.global_position if enemy.aim_shape != null else enemy._hurtbox.global_position


func _refresh_target() -> void:
    _target_refresh_left = TARGET_REFRESH_INTERVAL

    var dash_range: float = _current_dash_stats.max_range
    var scout_sq: float = _target_shape.radius * _target_shape.radius
    var owner_pos: Vector2 = _get_owner_position()
    var owner_limit_sq: float = pow(SOFT_LEASH_RADIUS + dash_range, 2)

    var retained: Node2D = _attack_target if _has_target() else null
    var retained_sq: float = scout_sq
    if retained != null:
        var rpos: Vector2 = _target_position(retained)
        retained_sq = global_position.distance_squared_to(rpos)
        if retained_sq > scout_sq or owner_pos.distance_squared_to(rpos) > owner_limit_sq:
            retained = null

    var nearest: Node2D = retained
    var nearest_sq: float = retained_sq if retained != null else scout_sq
    for enemy in _targets_in_range:
        if not _can_target(enemy):
            continue
        var epos: Vector2 = _target_position(enemy)
        if owner_pos.distance_squared_to(epos) > owner_limit_sq:
            continue
        var dsq: float = global_position.distance_squared_to(epos)
        if dsq < nearest_sq:
            nearest_sq = dsq
            nearest = enemy

    var dash_sq: float = dash_range * dash_range
    if retained != null and nearest != retained and nearest_sq >= retained_sq * 0.72:
        if retained_sq <= dash_sq or nearest_sq > dash_sq:
            nearest = retained

    _attack_target = nearest


func _pick_dash_target() -> Node2D:
    var dash_range: float = _current_dash_stats.max_range
    var dash_sq: float = dash_range * dash_range
    var candidates: Array = []

    for enemy in _targets_in_range:
        if not _can_target(enemy):
            continue
        var epos: Vector2 = _target_position(enemy)
        var dsq: float = global_position.distance_squared_to(epos)
        if dsq <= dash_sq:
            candidates.append([enemy, epos, dsq])

    if candidates.empty():
        return null
    if candidates.size() == 1:
        return candidates[0][0]

    var nearest_pool: Array = []
    for entry in candidates:
        var insert_idx: int = nearest_pool.size()
        for k in range(nearest_pool.size()):
            if entry[2] < nearest_pool[k][2]:
                insert_idx = k
                break
        if insert_idx < 6:
            nearest_pool.insert(insert_idx, entry)
            if nearest_pool.size() > 6:
                nearest_pool.pop_back()

    var best_target: Node2D = null
    var best_score: float = -INF
    for entry in nearest_pool:
        var enemy: Node2D = entry[0]
        var epos: Vector2 = entry[1]
        var dist: float = sqrt(entry[2])
        var dir: Vector2 = (epos - global_position) / max(dist, 1.0)
        var line_len: float = min(DASH_MAX_LENGTH, dist + DASH_EXIT_DISTANCE)
        var aligned_bonus: float = 0.0
        for other in candidates:
            if other[0] == enemy:
                continue
            var other_rel: Vector2 = other[1] - global_position
            var proj: float = other_rel.dot(dir)
            if proj > 20.0 and proj <= line_len:
                var perp: float = abs(other_rel.x * dir.y - other_rel.y * dir.x)
                if perp <= 56.0:
                    aligned_bonus += 130.0
        var score: float = aligned_bonus - dist * 0.75
        if score > best_score:
            best_score = score
            best_target = enemy

    return best_target


func _on_TargetTriggerZone_body_entered(body: Node) -> void:
    if not body is Enemy or _targets_in_range.has(body):
        return
    _targets_in_range.append(body)
    body.connect("died", self, "on_target_died")
    if _attack_target == null:
        _target_refresh_left = 0.0


func _on_TargetTriggerZone_body_exited(body: Node) -> void:
    _remove_target(body)


func on_target_died(target: Node2D, _args: Entity.DieArgs) -> void:
    _remove_target(target)


func _remove_target(target: Node) -> void:
    _disconnect_target(target)
    _targets_in_range.erase(target)
    if _attack_target == target:
        _attack_target = null
        _target_refresh_left = 0.0


func _disconnect_target(target: Node) -> void:
    if is_instance_valid(target) and target.is_connected("died", self, "on_target_died"):
        target.disconnect("died", self, "on_target_died")


static func _bezier2(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
    var u: float = 1.0 - t
    return u * u * p0 + 2.0 * u * t * p1 + t * t * p2


static func _bezier2_tangent(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
    return 2.0 * (1.0 - t) * (p1 - p0) + 2.0 * t * (p2 - p1)


static func _ease_swoop(t: float) -> float:
    var clamped: float = clamp(t, 0.0, 1.0)
    if clamped < 0.35:
        var u: float = clamped / 0.35
        return 0.35 * (u * u * (2.0 - u))
    var v: float = (clamped - 0.35) / 0.65
    return 0.35 + 0.65 * (1.0 - pow(1.0 - v, 2.2))
