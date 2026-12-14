extends Pet

const DEFAULT_WEAPON_STATS = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/crow/crow_weapon_stats.tres")

const FANTASY_VISUAL_PARTS_SYNC = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/visual_parts_sync.gd")
const FLICK_SOUNDS = [
    preload("res://entities/units/unit/dodge_sounds/whoosh_swish_small_harsh_02.wav"),
    preload("res://entities/units/unit/dodge_sounds/whoosh_swish_small_harsh_03.wav"),
]

enum FlightState { SOAR, SKIRMISH, LANDING, PERCH }

const TARGET_REFRESH_INTERVAL: float = 0.25
const ZONE_PADDING: float = 36.0
const SOFT_LEASH_RADIUS: float = 540.0
const HARD_LEASH_RADIUS: float = 760.0
const PERCH_MAX_OWNER_DIST: float = 420.0
const SCOUT_MIN_RANGE: float = 580.0
const SCOUT_RANGE_BUFFER: float = 100.0

const ACCEL_NORMAL: float = 680.0
const ACCEL_BRAKE: float = 880.0
const DEFAULT_SPEED: float = 290.0
const MIN_ALTITUDE: float = 24.0
const MAX_ALTITUDE: float = 54.0

export(String) var damage_tracking_id = "item_fantasy_crow"

onready var _visuals: Node2D = $Animation
onready var _parts_offset: Node2D = $Animation/Offset

var _visual_parts_sync = FANTASY_VISUAL_PARTS_SYNC.new()
var _damage_tracking_id_hash: int = Keys.empty_hash
var _base_weapon_stats: RangedWeaponStats = RangedWeaponStats.new()
var _current_weapon_stats: RangedWeaponStats = RangedWeaponStats.new()

var _cooldown: float = 0.0
var _target_refresh_left: float = 0.0
var _attack_target: Node2D = null

var _state: int = FlightState.SOAR
var _velocity: Vector2 = Vector2.ZERO
var _altitude: float = 36.0
var _target_altitude: float = 38.0
var _desired_facing: float = 1.0

var _gliding: bool = false
var _flight_rhythm_left: float = 0.7
var _orbit_dir: float = 1.0
var _orbit_switch_left: float = 2.8
var _wander_goal: Vector2 = Vector2.ZERO
var _wander_left: float = 0.0
var _perch_cooldown: float = 3.2
var _perch_time_left: float = 0.0
var _stray_feather_cd: float = 1.5

var _habit_timer: float = 0.5
var _head_tilt_target: float = 0.0
var _head_tilt_left: float = 0.0

var _hopping: bool = false
var _hop_crouch_left: float = 0.0
var _hop_elapsed: float = 0.0
var _hop_duration: float = 0.24
var _hop_start: Vector2 = Vector2.ZERO
var _hop_end: Vector2 = Vector2.ZERO
var _hop_peak: float = 16.0

var _winding_up: bool = false
var _windup_elapsed: float = 0.0
var _windup_duration: float = 0.05
var _locked_aim_dir: Vector2 = Vector2.RIGHT

func _ready() -> void:
    _visual_parts_sync.setup_from(_parts_offset, sprite)


func init(zone_min_pos: Vector2, zone_max_pos: Vector2, p_players_ref: Array = [], entity_spawner_ref = null) -> void:
    .init(zone_min_pos, zone_max_pos, p_players_ref, entity_spawner_ref)
    _damage_tracking_id_hash = Keys.generate_hash(damage_tracking_id)
    _reset_behavior_state()


func update_data(effect: PetEffect) -> void:
    .update_data(effect)
    _base_weapon_stats = effect.weapon_stats
    reload_data()
    _end_of_wave = false
    _reset_behavior_state()
    _cooldown = rand_range(0.25, 0.85) * _current_weapon_stats.cooldown
    _animation_player.stop()
    _set_outlines()


func respawn() -> void:
    .respawn()
    _end_of_wave = false
    _reset_behavior_state()
    _animation_player.stop()
    _set_outlines()


func should_data_be_reload() -> bool:
    return true


func reload_data() -> void:
    var args := WeaponServiceInitStatsArgs.new()
    _current_weapon_stats = WeaponService.init_ranged_pet_stats(_base_weapon_stats, player_index, false, args)
    _current_weapon_stats.max_range = DEFAULT_WEAPON_STATS.max_range
    _current_weapon_stats.burning_data.from = self


func set_current_stats(new_stats: Array) -> void:
    _current_weapon_stats = new_stats[0]
    _current_weapon_stats.max_range = DEFAULT_WEAPON_STATS.max_range
    _current_weapon_stats.burning_data.from = self


func get_stats() -> Array:
    return [_current_weapon_stats]


func _set_outlines(alpha: float = 1.0, desaturation: float = 0.0) -> void:
    ._set_outlines(alpha, desaturation)
    _visual_parts_sync.sync_from(sprite)


func update_animation(_movement: Vector2) -> void:
    pass


func end_of_wave_callback() -> void:
    _winding_up = false
    _attack_target = null
    if _state != FlightState.PERCH:
        _state = FlightState.LANDING
    _perch_time_left = 999.0
    .end_of_wave_callback()


func die(args: Entity.DieArgs = Utils.default_die_args) -> void:
    _winding_up = false
    _attack_target = null
    _visuals.on_death()
    .die(args)


func _integrate_forces(state: Physics2DDirectBodyState) -> void:
    state.transform.origin = global_position
    state.linear_velocity = Vector2.ZERO


func _reset_behavior_state() -> void:
    _attack_target = null
    _target_refresh_left = 0.0
    _state = FlightState.SOAR
    _velocity = Vector2.RIGHT.rotated(rand_range(-PI, PI)) * (DEFAULT_SPEED * 0.45)
    _altitude = rand_range(30.0, 44.0)
    _target_altitude = _altitude
    _desired_facing = 1.0 if _velocity.x >= 0.0 else -1.0
    _gliding = false
    _flight_rhythm_left = rand_range(0.45, 0.95)
    _orbit_dir = 1.0 if randf() < 0.5 else -1.0
    _orbit_switch_left = rand_range(2.2, 4.2)
    _wander_goal = global_position
    _wander_left = 0.0
    _perch_cooldown = rand_range(4.0, 6.8)
    _perch_time_left = 0.0
    _stray_feather_cd = rand_range(1.2, 2.6)
    _habit_timer = rand_range(0.4, 0.9)
    _head_tilt_target = 0.0
    _head_tilt_left = 0.0
    _hopping = false
    _hop_crouch_left = 0.0
    _hop_elapsed = 0.0
    _winding_up = false
    _windup_elapsed = 0.0
    _visuals.reset(_altitude)


func _physics_process(delta: float) -> void:
    if dead:
        return

    _stray_feather_cd = max(0.0, _stray_feather_cd - delta)

    if _end_of_wave:
        _update_end_of_wave(delta)
        return

    _cooldown = max(0.0, _cooldown - Utils.physics_one(delta))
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
        FlightState.SOAR:
            if has_enemy:
                _enter_skirmish()
                flap_urgency = _update_skirmish(delta, owner_pos, owner_dist)
            else:
                flap_urgency = _update_soar(delta, owner_pos, owner_dist)
        FlightState.SKIRMISH:
            if not has_enemy:
                _state = FlightState.SOAR
                _wander_left = 0.0
                _perch_cooldown = rand_range(2.4, 4.6)
                flap_urgency = _update_soar(delta, owner_pos, owner_dist)
            else:
                flap_urgency = _update_skirmish(delta, owner_pos, owner_dist)
        FlightState.LANDING:
            if has_enemy or owner_dist > PERCH_MAX_OWNER_DIST:
                _take_off(has_enemy)
            else:
                flap_urgency = _update_landing(delta)
        FlightState.PERCH:
            if has_enemy or owner_dist > PERCH_MAX_OWNER_DIST + 40.0 or _perch_time_left <= 0.0:
                _take_off(has_enemy)
            else:
                var hop_state: Vector2 = _update_perch(delta)
                hop_height = hop_state.x
                hop_wing_lift = hop_state.y

    if _winding_up:
        _update_attack_windup(delta)
    elif _cooldown <= 0.0 and has_enemy and (_state == FlightState.SKIRMISH or _state == FlightState.SOAR):
        _try_start_attack()

    _update_head_tilt_decay(delta)
    _update_facing()

    var windup_ratio: float = clamp(_windup_elapsed / max(0.001, _windup_duration), 0.0, 1.0) if _winding_up else 0.0
    _visuals.animate(
        delta,
        _velocity,
        _altitude,
        _gliding,
        _state == FlightState.PERCH,
        _state == FlightState.LANDING,
        _desired_facing,
        windup_ratio,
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
        _head_tilt_target,
        hop_height,
        hop_wing_lift,
        flap_urgency
    )


func _enter_skirmish() -> void:
    _state = FlightState.SKIRMISH
    _head_tilt_target = 0.0
    _head_tilt_left = 0.0
    _orbit_switch_left = rand_range(2.0, 3.8)


func _take_off(has_enemy: bool) -> void:
    _hopping = false
    _hop_crouch_left = 0.0
    _head_tilt_target = 0.0
    _head_tilt_left = 0.0
    _state = FlightState.SKIRMISH if has_enemy else FlightState.SOAR
    _gliding = false
    _flight_rhythm_left = rand_range(0.55, 0.95)
    _target_altitude = rand_range(34.0, 48.0)
    _perch_cooldown = rand_range(4.2, 7.2)
    _wander_left = 0.0
    var boost_dir: Vector2
    if has_enemy and _has_target():
        boost_dir = (_target_position(_attack_target) - global_position).normalized()
    else:
        boost_dir = Vector2(_desired_facing, rand_range(-0.55, 0.55)).normalized()
    _velocity = boost_dir * (_get_flight_speed() * 0.72)
    _visuals.trigger_takeoff_burst()


func _update_soar(delta: float, owner_pos: Vector2, owner_dist: float) -> float:
    _wander_left -= delta
    _perch_cooldown -= delta
    _orbit_switch_left -= delta
    if _orbit_switch_left <= 0.0:
        _orbit_switch_left = rand_range(2.6, 4.8)
        _orbit_dir *= -1.0

    if _perch_cooldown <= 0.0 and owner_dist < PERCH_MAX_OWNER_DIST and not _winding_up:
        _state = FlightState.LANDING
        _gliding = false
        return 0.75

    var speed: float = _get_flight_speed()
    var desired_vel: Vector2
    var speed_mult: float = 0.82

    if owner_dist > SOFT_LEASH_RADIUS:
        var to_owner: Vector2 = (owner_pos - global_position).normalized()
        var curve: Vector2 = to_owner.tangent() * _orbit_dir * 0.28
        var catchup: float = clamp(
            1.0 + (owner_dist - SOFT_LEASH_RADIUS) / max(1.0, HARD_LEASH_RADIUS - SOFT_LEASH_RADIUS) * 0.55,
            1.0, 1.55
        )
        desired_vel = (to_owner + curve).normalized() * (speed * catchup)
        _wander_left = 0.0
    else:
        if _wander_left <= 0.0 or global_position.distance_squared_to(_wander_goal) < 62.0 * 62.0:
            _pick_free_wander_goal(owner_pos)
        var to_goal: Vector2 = _wander_goal - global_position
        var dir: Vector2 = to_goal.normalized() if to_goal.length_squared() > 1.0 else Vector2(_desired_facing, 0.0)
        var arc: Vector2 = dir.tangent() * _orbit_dir * 0.34
        desired_vel = (dir + arc).normalized() * (speed * speed_mult)

    return _step_aerial_motion(delta, desired_vel, speed, false)


func _update_skirmish(delta: float, owner_pos: Vector2, owner_dist: float) -> float:
    _orbit_switch_left -= delta
    if _orbit_switch_left <= 0.0:
        _orbit_switch_left = rand_range(2.0, 3.8)
        _orbit_dir *= -1.0
        _target_altitude = rand_range(MIN_ALTITUDE + 4.0, MAX_ALTITUDE)

    var speed: float = _get_flight_speed()
    var enemy_pos: Vector2 = _target_position(_attack_target)
    var to_enemy: Vector2 = enemy_pos - global_position
    var dist: float = to_enemy.length()
    var dir: Vector2 = to_enemy / max(dist, 0.001)
    var max_range: float = _current_weapon_stats.max_range
    var preferred_range: float = clamp(max_range * 0.68, 120.0, max_range - 32.0)

    var radial_weight: float = clamp((dist - preferred_range) / max(80.0, preferred_range * 0.55), -0.85, 1.0)
    var tangent_weight: float = 0.78 if dist <= max_range * 1.08 else 0.32
    var steer: Vector2 = dir * radial_weight + dir.tangent() * (_orbit_dir * tangent_weight)

    if owner_dist > SOFT_LEASH_RADIUS:
        var tether_strength: float = clamp((owner_dist - SOFT_LEASH_RADIUS) / 220.0, 0.0, 1.3)
        steer += (owner_pos - global_position).normalized() * tether_strength

    var swoop_dip: float = clamp(1.0 - abs(dist - preferred_range) / max_range, 0.0, 1.0)
    _target_altitude = lerp(46.0, 26.0, swoop_dip * 0.7)

    var speed_mult: float = 1.04 if dist > max_range else 0.92
    if _winding_up:
        speed_mult *= 0.62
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
    if turn_delta > 2.4 or speed_demand > 0.28 or _altitude < MIN_ALTITUDE + 2.0:
        if _gliding:
            _gliding = false
            _flight_rhythm_left = rand_range(0.45, 0.85)
    elif _flight_rhythm_left <= 0.0:
        _gliding = not _gliding
        if _gliding:
            _flight_rhythm_left = rand_range(0.55, 1.05) if in_combat else rand_range(0.75, 1.35)
        else:
            _flight_rhythm_left = rand_range(0.45, 0.85)
            _target_altitude = rand_range(MIN_ALTITUDE + 6.0, MAX_ALTITUDE)

    if turn_delta > 3.2 and _stray_feather_cd <= 0.0 and randf() < 0.35:
        _visuals.spawn_stray_feather(_velocity)
        _stray_feather_cd = rand_range(1.6, 3.0)

    var desired_alt: float = _target_altitude - (6.0 if _gliding else 0.0)
    desired_alt = clamp(desired_alt, MIN_ALTITUDE, MAX_ALTITUDE)
    var alt_rate: float = 2.4 if _gliding else 4.2
    _altitude = lerp(_altitude, desired_alt, min(1.0, delta * alt_rate))

    var urgency: float = clamp(turn_delta * 0.16 + max(0.0, speed_demand) * 0.9, 0.0, 1.0)
    if _altitude < _target_altitude - 4.0 and not _gliding:
        urgency = max(urgency, 0.55)
    return urgency


func _update_landing(delta: float) -> float:
    _gliding = false
    _velocity = _velocity.move_toward(Vector2.ZERO, ACCEL_BRAKE * 0.95 * delta)
    _advance_position(delta)
    _altitude = move_toward(_altitude, 0.0, delta * 92.0)
    if _altitude <= 0.5 and _velocity.length() < 42.0:
        _altitude = 0.0
        _velocity = Vector2.ZERO
        _state = FlightState.PERCH
        _perch_time_left = rand_range(1.9, 3.5) if not _end_of_wave else 999.0
        _habit_timer = rand_range(0.28, 0.65)
        _hopping = false
        _hop_crouch_left = 0.0
        _visuals.trigger_hop_squash(0.15)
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
        hop_wing_lift = sin(t * PI) * 0.65
        if t >= 1.0:
            _hopping = false
            global_position = _hop_end
            _visuals.trigger_hop_squash(0.17)
            _habit_timer = rand_range(0.32, 0.85)
        return Vector2(hop_height, hop_wing_lift)

    _habit_timer -= delta
    if _habit_timer <= 0.0:
        var roll: float = randf()
        if roll < 0.46:
            var hop_angle: float = rand_range(-PI, PI)
            var hop_dist: float = rand_range(24.0, 44.0)
            var dest: Vector2 = _clamp_to_zone(global_position + Vector2.RIGHT.rotated(hop_angle) * hop_dist)
            if dest.distance_to(global_position) >= 12.0:
                _hop_start = global_position
                _hop_end = dest
                _hop_duration = rand_range(0.21, 0.27)
                _hop_peak = rand_range(13.0, 19.0)
                _hop_crouch_left = 0.07
                _head_tilt_target = 0.0
                _head_tilt_left = 0.0
                if abs(_hop_end.x - _hop_start.x) > 4.0:
                    _desired_facing = 1.0 if _hop_end.x > _hop_start.x else -1.0
                _visuals.trigger_hop_squash(0.13)
            else:
                _habit_timer = 0.35
        elif roll < 0.80:
            _head_tilt_target = (-1.0 if randf() < 0.5 else 1.0) * rand_range(0.18, 0.27)
            _head_tilt_left = rand_range(0.32, 0.58)
            _habit_timer = _head_tilt_left + rand_range(0.25, 0.60)
        else:
            _desired_facing = -_desired_facing
            _head_tilt_target = _desired_facing * 0.14
            _head_tilt_left = 0.28
            _habit_timer = rand_range(0.35, 0.72)

    return Vector2.ZERO


func _update_head_tilt_decay(delta: float) -> void:
    if _head_tilt_left > 0.0:
        _head_tilt_left -= delta
        if _head_tilt_left <= 0.0:
            _head_tilt_target = 0.0


func _pick_free_wander_goal(owner_pos: Vector2) -> void:
    _wander_left = rand_range(1.8, 3.4)
    var angle: float = (global_position - owner_pos).angle() + _orbit_dir * rand_range(0.75, 1.85)
    var radius: float = rand_range(140.0, 430.0)
    _wander_goal = _clamp_to_zone(owner_pos + Vector2(cos(angle), sin(angle)) * radius)


func _advance_position(delta: float) -> void:
    var prev: Vector2 = global_position
    var raw_next: Vector2 = prev + _velocity * delta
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
    if _winding_up:
        if abs(_locked_aim_dir.x) > 0.12:
            _desired_facing = 1.0 if _locked_aim_dir.x > 0.0 else -1.0
        return
    if _state == FlightState.PERCH:
        return
    if _state == FlightState.SKIRMISH and _has_target() and _cooldown < 10.0:
        var dx: float = _target_position(_attack_target).x - global_position.x
        if abs(dx) > 18.0:
            _desired_facing = 1.0 if dx > 0.0 else -1.0
            return
    if abs(_velocity.x) > 22.0:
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


func _try_start_attack() -> void:
    if not _has_target():
        return
    var target_pos: Vector2 = _target_position(_attack_target)
    var max_range: float = float(_current_weapon_stats.max_range)
    if global_position.distance_squared_to(target_pos) > max_range * max_range:
        return

    var aim_vec: Vector2 = target_pos - _visuals.get_launch_position((target_pos - global_position).normalized())
    _locked_aim_dir = aim_vec.normalized() if aim_vec.length_squared() > 1.0 else Vector2(_desired_facing, 0.0)

    var cooldown_sec: float = float(_current_weapon_stats.cooldown) / 60.0
    if cooldown_sec < 0.14:
        _fire_feather()
        return

    _winding_up = true
    _windup_elapsed = 0.0
    _windup_duration = min(0.055, cooldown_sec * 0.22)
    _gliding = false


func _update_attack_windup(delta: float) -> void:
    _windup_elapsed += delta
    if _has_target():
        var target_pos: Vector2 = _target_position(_attack_target)
        var aim_vec: Vector2 = target_pos - _visuals.get_launch_position(_locked_aim_dir)
        if aim_vec.length_squared() > 1.0:
            _locked_aim_dir = aim_vec.normalized()

    if _windup_elapsed >= _windup_duration:
        _winding_up = false
        _fire_feather()


func _fire_feather() -> void:
    if not _has_target():
        return

    var target_pos: Vector2 = _target_position(_attack_target)
    var launch_pos: Vector2 = _visuals.get_launch_position(_locked_aim_dir)
    var aim_vec: Vector2 = target_pos - launch_pos
    var aim_dir: Vector2 = aim_vec.normalized() if aim_vec.length_squared() > 1.0 else _locked_aim_dir
    var base_angle: float = aim_dir.angle()
    var accuracy_err: float = max(0.0, 1.0 - _current_weapon_stats.accuracy)
    var aimed_angle: float = base_angle + rand_range(-accuracy_err, accuracy_err)

    var count: int = max(1, _current_weapon_stats.nb_projectiles)
    var spread: float = _current_weapon_stats.projectile_spread
    var args := WeaponServiceSpawnProjectileArgs.new()
    args.from_player_index = player_index
    args.damage_tracking_key_hash = _damage_tracking_id_hash

    for _i in range(count):
        var proj_angle: float = aimed_angle
        if count > 1 and spread > 0.0:
            proj_angle = aimed_angle + rand_range(-spread, spread)
        args.knockback_direction = Vector2(cos(proj_angle), sin(proj_angle))
        WeaponService.spawn_projectile(launch_pos, _current_weapon_stats, proj_angle, self, args)

    _visuals.trigger_attack_flick(aim_dir)
    _velocity += (-aim_dir * 72.0) + aim_dir.tangent() * (_orbit_dir * 38.0)

    var sound: AudioStream = FLICK_SOUNDS[randi() % FLICK_SOUNDS.size()]
    SoundManager2D.play(sound, global_position, -20.0, 0.14)

    _cooldown = _current_weapon_stats.cooldown


func _has_target() -> bool:
    return _can_target(_attack_target)


func _can_target(enemy: Node2D) -> bool:
    return Utils.fa_can_target_enemy(player_index, enemy) and not enemy._prevent_targeting and not enemy._hurtbox.is_disabled()


func _target_position(enemy: Node2D) -> Vector2:
    return enemy.aim_shape.global_position if enemy.aim_shape != null else enemy._hurtbox.global_position


func _refresh_target() -> void:
    _target_refresh_left = TARGET_REFRESH_INTERVAL
    if not is_instance_valid(_entity_spawner_ref):
        _attack_target = null
        return

    var max_range: float = float(_current_weapon_stats.max_range)
    var scout_range: float = max(SCOUT_MIN_RANGE, max_range + SCOUT_RANGE_BUFFER)
    var scout_sq: float = scout_range * scout_range
    var owner_pos: Vector2 = _get_owner_position()
    var owner_limit_sq: float = pow(SOFT_LEASH_RADIUS + max_range, 2)

    var retained: Node2D = _attack_target if _has_target() else null
    var retained_sq: float = scout_sq
    if retained != null:
        var rpos: Vector2 = _target_position(retained)
        retained_sq = global_position.distance_squared_to(rpos)
        if retained_sq > scout_sq or owner_pos.distance_squared_to(rpos) > owner_limit_sq:
            retained = null

    var nearest: Node2D = retained
    var nearest_sq: float = retained_sq if retained != null else scout_sq
    for enemy in _entity_spawner_ref.get_all_enemies(false):
        if not _can_target(enemy):
            continue
        var epos: Vector2 = _target_position(enemy)
        if owner_pos.distance_squared_to(epos) > owner_limit_sq:
            continue
        var dsq: float = global_position.distance_squared_to(epos)
        if dsq < nearest_sq:
            nearest_sq = dsq
            nearest = enemy

    var firing_sq: float = max_range * max_range
    if retained != null and nearest != retained and nearest_sq >= retained_sq * 0.72:
        if retained_sq <= firing_sq or nearest_sq > firing_sq:
            nearest = retained

    _attack_target = nearest
