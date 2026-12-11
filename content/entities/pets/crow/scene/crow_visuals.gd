extends Node2D

const FEATHER_TEXTURE: Texture = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/projectiles/pet/crow_projectile/corw_projectile.webp")
const BASE_SCALE: float = 0.8
const LEFT_WING_BASE_POS: Vector2 = Vector2(-6.0, -10.0)
const RIGHT_WING_BASE_POS: Vector2 = Vector2(-4.0, -7.0)
const TURN_DURATION: float = 0.11
const FLICK_DURATION: float = 0.19
const MAX_FEATHERS: int = 10
const SHADOW_SEGMENTS: int = 20

onready var _offset: Node2D = $Offset
onready var _left_wing_pivot: Node2D = $Offset/Body/LeftWingPivot
onready var _right_wing_pivot: Node2D = $Offset/Body/RightWingPivot

var _time: float = 0.0
var _wing_phase: float = 0.0
var _flap_rate: float = 13.5
var _glide_blend: float = 0.0
var _perch_blend: float = 0.0
var _flare_blend: float = 0.0

var _facing: float = 1.0
var _visual_facing: float = 1.0
var _turn_target: float = 1.0
var _turn_time: float = 0.0
var _turning: bool = false

var _prev_velocity: Vector2 = Vector2.ZERO
var _inertia: Vector2 = Vector2.ZERO
var _inertia_vel: Vector2 = Vector2.ZERO
var _recoil_offset: Vector2 = Vector2.ZERO

var _attack_windup: float = 0.0
var _flick_age: float = 1.0

var _head_tilt: float = 0.0
var _hop_squash: float = 0.0
var _altitude: float = 34.0
var _hop_height: float = 0.0
var _dead_visual: bool = false

var _feathers: Array = []
var _feather_half_size: Vector2 = Vector2.ZERO

var _shadow_unit_points: PoolVector2Array = PoolVector2Array()


func _ready() -> void:
    _wing_phase = rand_range(0.0, TAU)
    _time = rand_range(0.0, TAU)
    _feather_half_size = FEATHER_TEXTURE.get_size() * 0.5
    _build_shadow_unit_points()


func _build_shadow_unit_points() -> void:
    _shadow_unit_points = PoolVector2Array()
    for i in range(SHADOW_SEGMENTS):
        var angle: float = (float(i) / float(SHADOW_SEGMENTS)) * TAU
        _shadow_unit_points.append(Vector2(cos(angle), sin(angle)))


func reset(initial_altitude: float = 34.0) -> void:
    _dead_visual = false
    _time = rand_range(0.0, TAU)
    _wing_phase = rand_range(0.0, TAU)
    _flap_rate = 13.5
    _glide_blend = 0.0
    _perch_blend = 0.0
    _flare_blend = 0.0
    _facing = 1.0 if randf() < 0.5 else -1.0
    _visual_facing = _facing
    _turn_target = _facing
    _turn_time = 0.0
    _turning = false
    _prev_velocity = Vector2.ZERO
    _inertia = Vector2.ZERO
    _inertia_vel = Vector2.ZERO
    _recoil_offset = Vector2.ZERO
    _attack_windup = 0.0
    _flick_age = 1.0
    _head_tilt = 0.0
    _hop_squash = 0.0
    _altitude = initial_altitude
    _hop_height = 0.0
    _feathers.clear()
    _offset.modulate = Color.white
    _offset.rotation = 0.0
    _offset.position = Vector2(0.0, -initial_altitude)
    _offset.scale = Vector2(_visual_facing * BASE_SCALE, BASE_SCALE)
    _left_wing_pivot.position = LEFT_WING_BASE_POS
    _right_wing_pivot.position = RIGHT_WING_BASE_POS
    _left_wing_pivot.rotation = 0.0
    _right_wing_pivot.rotation = 0.0
    _left_wing_pivot.scale = Vector2.ONE
    _right_wing_pivot.scale = Vector2.ONE
    update()


func on_death() -> void:
    _dead_visual = true
    _feathers.clear()
    update()


func get_launch_position(aim_dir: Vector2) -> Vector2:
    return _offset.global_position + aim_dir.normalized() * 14.0 + Vector2(0.0, 2.0)


func trigger_attack_flick(aim_dir: Vector2) -> void:
    var flick_dir: Vector2 = aim_dir.normalized() if aim_dir.length_squared() > 0.001 else Vector2(_visual_facing, 0.0)
    _flick_age = 0.0
    _attack_windup = 0.0
    _glide_blend = min(_glide_blend, 0.15)
    _recoil_offset = -flick_dir * 7.5
    var feather_count: int = 1 + (1 if randf() < 0.45 else 0)
    _spawn_feather_burst(_offset.global_position + flick_dir * 4.0, flick_dir, feather_count, 1.0, 1.22)


func trigger_takeoff_burst() -> void:
    _glide_blend = 0.0
    _hop_squash = -0.18
    _wing_phase = 0.15
    _spawn_feather_burst(_offset.global_position + Vector2(0.0, 6.0), Vector2(0.0, -1.0), 2, 0.75)


func trigger_hop_squash(amount: float) -> void:
    _hop_squash = amount


func spawn_stray_feather(velocity: Vector2) -> void:
    var dir: Vector2 = -velocity.normalized() if velocity.length_squared() > 100.0 else Vector2(-_visual_facing, -0.3).normalized()
    _spawn_feather_burst(_offset.global_position + Vector2(0.0, 4.0), dir, 1, 0.55)


func animate(
    delta: float,
    velocity: Vector2,
    altitude: float,
    gliding: bool,
    perched: bool,
    flaring: bool,
    desired_facing: float,
    attack_windup: float,
    head_tilt_target: float,
    hop_height: float,
    hop_wing_lift: float,
    flap_urgency: float
) -> void:
    if _dead_visual:
        return

    _time += delta
    _altitude = altitude
    _hop_height = hop_height
    _attack_windup = clamp(attack_windup, 0.0, 1.0)
    _flick_age = min(1.0, _flick_age + delta)

    if abs(desired_facing) > 0.1:
        _facing = 1.0 if desired_facing > 0.0 else -1.0

    if not _turning and _visual_facing != _facing:
        _turning = true
        _turn_target = _facing
        _turn_time = 0.0
    elif _turning and _turn_target != _facing and _turn_time < TURN_DURATION * 0.5:
        _turn_target = _facing

    var turn_shape: float = 0.0
    if _turning:
        _turn_time = min(TURN_DURATION, _turn_time + delta)
        var t_turn: float = _turn_time / TURN_DURATION
        turn_shape = sin(t_turn * PI)
        if t_turn >= 0.5:
            _visual_facing = _turn_target
        if t_turn >= 1.0:
            _turning = false

    _update_inertia(delta, velocity)
    _recoil_offset = _recoil_offset.linear_interpolate(Vector2.ZERO, min(1.0, delta * 15.0))
    _hop_squash = lerp(_hop_squash, 0.0, min(1.0, delta * 13.0))
    _head_tilt = lerp(_head_tilt, head_tilt_target, min(1.0, delta * 18.0))

    var target_perch: float = 1.0 if perched else 0.0
    var target_glide: float = 1.0 if (gliding and not perched and not flaring and _attack_windup <= 0.02 and _flick_age > 0.14) else 0.0
    var target_flare: float = 1.0 if (flaring and not perched) else 0.0
    _perch_blend = lerp(_perch_blend, target_perch, min(1.0, delta * 11.0))
    _glide_blend = lerp(_glide_blend, target_glide, min(1.0, delta * 8.0))
    _flare_blend = lerp(_flare_blend, target_flare, min(1.0, delta * 12.0))

    var speed_ratio: float = clamp(velocity.length() / 320.0, 0.0, 1.35)
    var target_flap_rate: float = lerp(12.2, 17.5, clamp(flap_urgency + speed_ratio * 0.35, 0.0, 1.0))
    if flaring:
        target_flap_rate = 21.0
    _flap_rate = lerp(_flap_rate, target_flap_rate, min(1.0, delta * 8.0))
    var active_flap_weight: float = (1.0 - _glide_blend) * (1.0 - _perch_blend)
    _wing_phase = fposmod(_wing_phase + delta * _flap_rate * lerp(0.25, 1.0, active_flap_weight), TAU)

    var flick_t: float = clamp(_flick_age / FLICK_DURATION, 0.0, 1.0)
    var flick_snap: float = sin(min(1.0, flick_t * 2.4) * PI) * pow(1.0 - flick_t, 1.35) if _flick_age < FLICK_DURATION else 0.0

    var wing_bob: float = -sin(_wing_phase - 0.55) * 4.6 * active_flap_weight
    var glide_bob: float = sin(_time * 2.6) * 2.2 * _glide_blend * (1.0 - _perch_blend)
    var perch_breath: float = sin(_time * 3.4) * 0.65 * _perch_blend

    var body_pos: Vector2 = Vector2(
        _inertia.x * 0.35 + _recoil_offset.x,
        -altitude - hop_height + wing_bob + glide_bob + perch_breath + _inertia.y * 0.25 + _recoil_offset.y
    )
    _offset.position = body_pos

    var speed_x_norm: float = clamp(velocity.x / 300.0, -1.0, 1.0)
    var speed_y_norm: float = clamp(velocity.y / 300.0, -1.0, 1.0)
    var air_weight: float = 1.0 - _perch_blend
    var forward_pitch: float = speed_x_norm * 0.16 * air_weight
    var climb_pitch: float = _visual_facing * clamp(speed_y_norm * 0.14, -0.16, 0.16) * air_weight
    var flare_pitch: float = -_visual_facing * 0.24 * _flare_blend
    var wing_nod: float = _visual_facing * cos(_wing_phase - 0.4) * 0.055 * active_flap_weight
    var windup_pitch: float = -_visual_facing * 0.16 * _attack_windup
    var flick_pitch: float = _visual_facing * 0.22 * flick_snap
    var bank_inertia: float = clamp(-_inertia.x * 0.012, -0.14, 0.14) * air_weight
    var hop_pitch: float = -_visual_facing * clamp(hop_height * 0.008, 0.0, 0.14) * _perch_blend

    var target_rot: float = forward_pitch + climb_pitch + flare_pitch + wing_nod \
        + windup_pitch + flick_pitch + bank_inertia + hop_pitch + _head_tilt
    _offset.rotation = lerp_angle(_offset.rotation, target_rot, min(1.0, delta * 18.0))

    var turn_width: float = 1.0 - turn_shape * 0.38
    var breath_x: float = sin(_wing_phase - 0.4) * 0.032 * active_flap_weight + sin(_time * 3.4) * 0.018 * _perch_blend
    var stretch_x: float = (1.0 + breath_x + _hop_squash * 0.85 - _attack_windup * 0.07 + flick_snap * 0.11) * turn_width
    var stretch_y: float = 1.0 - breath_x * 0.85 - _hop_squash + _attack_windup * 0.08 - flick_snap * 0.09 + turn_shape * 0.05
    _offset.scale = Vector2(_visual_facing * BASE_SCALE * stretch_x, BASE_SCALE * stretch_y)

    var bank_roll: float = clamp((-_inertia.x * _visual_facing) * 0.03, -0.35, 0.35)
    _apply_wing_pose(
        _right_wing_pivot, RIGHT_WING_BASE_POS, _wing_phase,
        false, bank_roll, flick_snap, hop_wing_lift
    )
    _apply_wing_pose(
        _left_wing_pivot, LEFT_WING_BASE_POS, fposmod(_wing_phase + 0.34, TAU),
        true, bank_roll, flick_snap, hop_wing_lift
    )

    _update_vfx(delta)
    update()


func _apply_wing_pose(
    pivot: Node2D,
    base_pos: Vector2,
    phase: float,
    is_far_wing: bool,
    bank_roll: float,
    flick_snap: float,
    hop_wing_lift: float
) -> void:
    var cycle: float = fposmod(phase, TAU) / TAU
    var flap_lift: float
    var flap_span: float
    var flap_rot: float
    if cycle < 0.42:
        var u: float = cycle / 0.42
        var ease_u: float = 0.5 - 0.5 * cos(u * PI)
        flap_lift = lerp(1.02, -0.82, ease_u)
        flap_span = 1.0 + sin(u * PI) * 0.08
        flap_rot = lerp(-0.18, 0.24, ease_u)
    else:
        var u: float = (cycle - 0.42) / 0.58
        var ease_u: float = 0.5 - 0.5 * cos(u * PI)
        flap_lift = lerp(-0.82, 1.02, ease_u)
        flap_span = 1.0 - sin(u * PI) * 0.11
        flap_rot = lerp(0.24, -0.18, ease_u)

    if _flare_blend > 0.01:
        flap_lift = lerp(flap_lift, 0.55 + sin(phase) * 0.52, _flare_blend)
        flap_rot = lerp(flap_rot, -0.26 + cos(phase) * 0.18, _flare_blend)

    var quiver: float = sin(_time * 10.5 + (1.2 if is_far_wing else 0.0)) * 0.035
    var glide_lift: float = (0.86 if is_far_wing else 0.64) + quiver + (-bank_roll if is_far_wing else bank_roll) * 0.22
    var glide_span: float = (0.96 if is_far_wing else 1.07)
    var glide_rot: float = (0.04 if is_far_wing else -0.15) + (bank_roll * 0.14 if is_far_wing else -bank_roll * 0.16)

    var lift: float = lerp(flap_lift, glide_lift, _glide_blend)
    var span: float = lerp(flap_span, glide_span, _glide_blend)
    var rot: float = lerp(flap_rot, glide_rot, _glide_blend)
    var pos_offset: Vector2 = Vector2.ZERO

    if _perch_blend > 0.001:
        var fold_lift: float = lerp(0.36 if is_far_wing else 0.42, 0.88, hop_wing_lift)
        var fold_span: float = lerp(0.56 if is_far_wing else 0.64, 0.94, hop_wing_lift)
        var fold_rot: float = lerp(0.46 if is_far_wing else 0.40, -0.10, hop_wing_lift)
        var fold_offset: Vector2 = Vector2(-2.0 if is_far_wing else -3.5, 5.5 if is_far_wing else 6.5) * (1.0 - hop_wing_lift * 0.75)
        lift = lerp(lift, fold_lift, _perch_blend)
        span = lerp(span, fold_span, _perch_blend)
        rot = lerp(rot, fold_rot, _perch_blend)
        pos_offset = fold_offset * _perch_blend

    if _attack_windup > 0.001:
        lift = lerp(lift, 1.08, _attack_windup * 0.85)
        span = lerp(span, 1.12, _attack_windup * 0.85)
        rot = lerp(rot, -0.28, _attack_windup * 0.85)

    if flick_snap > 0.001:
        var snap_weight: float = clamp(flick_snap * 1.15, 0.0, 1.0)
        lift = lerp(lift, -0.94 if not is_far_wing else -0.78, snap_weight)
        span = lerp(span, 1.15, snap_weight)
        rot = lerp(rot, 0.34 if not is_far_wing else 0.22, snap_weight)

    var depth_scale: float = 0.93 if is_far_wing else 1.0
    pivot.position = base_pos + pos_offset
    pivot.rotation = rot
    pivot.scale = Vector2(span * depth_scale, _safe_wing_scale_y(lift) * depth_scale)


func _safe_wing_scale_y(value: float) -> float:
    if abs(value) < 0.14:
        return 0.14 if value >= 0.0 else -0.14
    return value


func _update_inertia(delta: float, velocity: Vector2) -> void:
    var safe_delta: float = max(delta, 0.001)
    var accel: Vector2 = (velocity - _prev_velocity) / safe_delta
    _prev_velocity = velocity
    var target: Vector2 = (-accel * 0.011).limit_length(11.0)
    _inertia_vel += ((target - _inertia) * 140.0 - _inertia_vel * 16.0) * delta
    _inertia = (_inertia + _inertia_vel * delta).limit_length(13.0)


func _spawn_feather_burst(world_pos: Vector2, dir: Vector2, count: int, speed_scale: float, size_scale: float = 1.0) -> void:
    var base_angle: float = dir.angle()
    for _i in range(count):
        if _feathers.size() >= MAX_FEATHERS:
            _feathers.pop_front()
        var spread: float = rand_range(-1.1, 1.1)
        var spd: float = rand_range(42.0, 96.0) * speed_scale
        var vel: Vector2 = Vector2.RIGHT.rotated(base_angle + spread) * spd + Vector2(0.0, rand_range(-18.0, 10.0))
        _feathers.append({
            "pos": world_pos + Vector2(rand_range(-6.0, 6.0), rand_range(-5.0, 5.0)),
            "vel": vel,
            "age": 0.0,
            "life": rand_range(0.48, 0.82),
            "rot": rand_range(-PI, PI),
            "spin": rand_range(-3.2, 3.2),
            "sway_phase": rand_range(0.0, TAU),
            "sway_amp": rand_range(18.0, 34.0),
            "scale": rand_range(0.20, 0.25) * size_scale,
        })


func _update_vfx(delta: float) -> void:
    for i in range(_feathers.size() - 1, -1, -1):
        var f: Dictionary = _feathers[i]
        f.age += delta
        if f.age >= f.life:
            _feathers.remove(i)
            continue
        f.vel *= pow(0.06, delta)
        var flutter: float = sin(f.age * 11.5 + f.sway_phase)
        f.pos += (f.vel + Vector2(flutter * f.sway_amp, 22.0)) * delta
        f.rot += (f.spin * 0.45 + flutter * 2.2) * delta


func _draw() -> void:
    if _dead_visual:
        return

    _draw_ground_shadow()
    _draw_feathers()


func _draw_ground_shadow() -> void:
    var total_height: float = max(0.0, _altitude + _hop_height)
    var height_ratio: float = clamp(total_height / 66.0, 0.0, 1.0)
    var rx: float = lerp(24.0, 13.5, height_ratio)
    var ry: float = lerp(8.5, 4.8, height_ratio)
    var alpha: float = lerp(0.32, 0.13, height_ratio)
    var center: Vector2 = Vector2(0.0, 5.0)

    draw_set_transform(center, 0.0, Vector2(rx * 1.18, ry * 1.18))
    draw_colored_polygon(_shadow_unit_points, Color(0.04, 0.05, 0.07, alpha * 0.45))
    draw_set_transform(center, 0.0, Vector2(rx * 0.86, ry * 0.84))
    draw_colored_polygon(_shadow_unit_points, Color(0.03, 0.04, 0.06, alpha * 0.85))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_feathers() -> void:
    if _feathers.empty():
        return
    for f in _feathers:
        var t: float = clamp(f.age / f.life, 0.0, 1.0)
        var alpha: float = sin(min(1.0, t * 5.0) * PI * 0.5) * pow(1.0 - t, 1.25)
        if alpha <= 0.02:
            continue
        var local_pos: Vector2 = to_local(f.pos)
        var s: float = f.scale
        var flutter_y: float = lerp(0.68, 1.0, 0.5 + 0.5 * cos(f.age * 9.5 + f.sway_phase))
        draw_set_transform(local_pos, f.rot, Vector2(s, s * flutter_y))
        draw_texture(FEATHER_TEXTURE, -_feather_half_size, Color(1.0, 1.0, 1.0, alpha * 0.85))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
