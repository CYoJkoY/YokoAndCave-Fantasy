extends Node2D

const FEATHER_TEXTURE: Texture = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/nightingale/scene/nightingale_feather.webp")
const HEAL_ORB_TEXTURE: Texture = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/projectiles/pet/nightingale_projectile/nightingale_heal_orb.webp")
const RIGHT_WING_OPEN_TEXTURE: Texture = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/nightingale/scene/nightingale_right_wing.webp")
const RIGHT_WING_BLOCKED_TEXTURE: Texture = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/nightingale/scene/nightingale_right_wing_blocked.webp")
const SHADOW_TEXTURE: Texture = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/consumables/soul/soul_drop_shadow.webp")

const BASE_SCALE: float = 0.44
const LEFT_WING_BASE_POS: Vector2 = Vector2(-2.0, -22.0)
const RIGHT_WING_BASE_POS: Vector2 = Vector2(-2.0, 4.0)
const TAIL_BASE_POS: Vector2 = Vector2(-66.0, 0.0)

const TURN_DURATION: float = 0.095
const SING_DURATION: float = 0.34
const FEATHER_POOL_SIZE: int = 20
const ECHO_POOL_SIZE: int = 4
const MOTE_POOL_SIZE: int = 10

onready var _shadow: Sprite = $Shadow
onready var _offset: Node2D = $Offset
onready var _body: Sprite = $Offset/Body
onready var _left_wing_pivot: Node2D = $Offset/Body/LeftWingPivot
onready var _right_wing_pivot: Node2D = $Offset/Body/RightWingPivot
onready var _right_wing: Sprite = $Offset/Body/RightWingPivot/RightWing
onready var _tail_pivot: Node2D = $Offset/Body/TailPivot
onready var _heal_glow: Sprite = $HealGlow

var _time: float = 0.0
var _wing_phase: float = 0.0
var _flap_rate: float = 16.5
var _glide_blend: float = 0.0
var _perch_blend: float = 0.0
var _flare_blend: float = 0.0
var _prep_blend: float = 0.0
var _dash_blend: float = 0.0

var _facing: float = 1.0
var _visual_facing: float = 1.0
var _turn_target: float = 1.0
var _turn_time: float = 0.0
var _turning: bool = false

var _prev_velocity: Vector2 = Vector2.ZERO
var _inertia: Vector2 = Vector2.ZERO
var _inertia_vel: Vector2 = Vector2.ZERO
var _recoil_offset: Vector2 = Vector2.ZERO

var _sing_age: float = 1.0
var _tail_flick_age: float = 1.0
var _tail_rot: float = 0.0
var _head_tilt: float = 0.0
var _hop_squash: float = 0.0
var _altitude: float = 34.0
var _hop_height: float = 0.0
var _dash_angle_dir: Vector2 = Vector2.RIGHT
var _dead_visual: bool = false
var _visual_opacity: float = 1.0

var _add_material: CanvasItemMaterial = null
var _feather_pool: Array = []
var _active_feathers: Array = []
var _echo_pool: Array = []
var _active_echoes: Array = []
var _mote_pool: Array = []
var _active_motes: Array = []
var _echo_cooldown: float = 0.0


func _ready() -> void:
    _wing_phase = rand_range(0.0, TAU)
    _time = rand_range(0.0, TAU)
    _add_material = CanvasItemMaterial.new()
    _add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

    if is_instance_valid(_shadow):
        _shadow.texture = SHADOW_TEXTURE
        _shadow.modulate = Color(0.04, 0.05, 0.07, 0.22)
    if is_instance_valid(_heal_glow):
        _heal_glow.texture = HEAL_ORB_TEXTURE
        _heal_glow.material = _add_material
        _heal_glow.modulate = Color(0.55, 1.0, 0.72, 0.0)
        _heal_glow.visible = false

    _init_pools()


func _exit_tree() -> void:
    _clear_pools()


func _init_pools() -> void:
    for _i in range(FEATHER_POOL_SIZE):
        var feather := Sprite.new()
        feather.texture = FEATHER_TEXTURE
        feather.set_as_toplevel(true)
        feather.z_index = 4
        feather.visible = false
        add_child(feather)
        _feather_pool.append(feather)

    for _i in range(ECHO_POOL_SIZE):
        var echo := Sprite.new()
        echo.texture = _body.texture
        echo.set_as_toplevel(true)
        echo.z_index = 1
        echo.visible = false
        add_child(echo)
        _echo_pool.append(echo)

    for _i in range(MOTE_POOL_SIZE):
        var mote := Sprite.new()
        mote.texture = HEAL_ORB_TEXTURE
        mote.material = _add_material
        mote.set_as_toplevel(true)
        mote.z_index = 6
        mote.visible = false
        add_child(mote)
        _mote_pool.append(mote)


func _clear_pools() -> void:
    _active_feathers.clear()
    _active_echoes.clear()
    _active_motes.clear()
    for pool in [_feather_pool, _echo_pool, _mote_pool]:
        for node in pool:
            if is_instance_valid(node):
                node.visible = false


func set_visual_opacity(value: float) -> void:
    _visual_opacity = clamp(value, 0.0, 1.0)


func reset(initial_altitude: float = 34.0) -> void:
    _dead_visual = false
    _time = rand_range(0.0, TAU)
    _wing_phase = rand_range(0.0, TAU)
    _flap_rate = 16.5
    _glide_blend = 0.0
    _perch_blend = 0.0
    _flare_blend = 0.0
    _prep_blend = 0.0
    _dash_blend = 0.0
    _facing = 1.0 if randf() < 0.5 else -1.0
    _visual_facing = _facing
    _turn_target = _facing
    _turn_time = 0.0
    _turning = false
    _prev_velocity = Vector2.ZERO
    _inertia = Vector2.ZERO
    _inertia_vel = Vector2.ZERO
    _recoil_offset = Vector2.ZERO
    _sing_age = 1.0
    _tail_flick_age = 1.0
    _tail_rot = 0.0
    _head_tilt = 0.0
    _hop_squash = 0.0
    _altitude = initial_altitude
    _hop_height = 0.0
    _dash_angle_dir = Vector2(_facing, 0.0)
    _echo_cooldown = 0.0
    _clear_pools()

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
    _right_wing.texture = RIGHT_WING_OPEN_TEXTURE
    _tail_pivot.position = TAIL_BASE_POS
    _tail_pivot.rotation = 0.0
    _tail_pivot.scale = Vector2.ONE
    if is_instance_valid(_heal_glow):
        _heal_glow.visible = false
        _heal_glow.modulate.a = 0.0
    _update_shadow()


func on_death() -> void:
    _dead_visual = true
    _clear_pools()
    if is_instance_valid(_shadow):
        _shadow.visible = false
    if is_instance_valid(_heal_glow):
        _heal_glow.visible = false


func get_beak_world_position(aim_dir: Vector2) -> Vector2:
    var dir: Vector2 = aim_dir.normalized() if aim_dir.length_squared() > 0.001 else Vector2(_visual_facing, 0.0)
    return _offset.global_position + dir * 24.0 + Vector2(0.0, -2.0)


func trigger_takeoff_burst() -> void:
    _glide_blend = 0.0
    _hop_squash = -0.18
    _wing_phase = 0.12
    _tail_flick_age = 0.0
    _spawn_feather_burst(_offset.global_position + Vector2(0.0, 6.0), Vector2(0.0, -1.0), 3, 0.72, 0.95)


func trigger_hop_squash(amount: float) -> void:
    _hop_squash = amount


func trigger_tail_flick() -> void:
    _tail_flick_age = 0.0


func trigger_dash_launch(dash_dir: Vector2) -> void:
    var dir: Vector2 = dash_dir.normalized() if dash_dir.length_squared() > 0.001 else Vector2(_visual_facing, 0.0)
    _dash_angle_dir = dir
    _glide_blend = 0.0
    _hop_squash = -0.16
    _echo_cooldown = 0.0
    _spawn_feather_burst(_offset.global_position - dir * 6.0, -dir, 1, 0.95, 1.28)


func trigger_dash_pullup(exit_dir: Vector2) -> void:
    var dir: Vector2 = exit_dir.normalized() if exit_dir.length_squared() > 0.001 else Vector2(_visual_facing, 0.0)
    _wing_phase = 0.2
    _hop_squash = 0.14
    _tail_flick_age = 0.0
    _spawn_feather_burst(_offset.global_position, -dir + Vector2(0.0, 0.35), 1, 0.62, 1.22)


func spawn_stray_feather(velocity: Vector2) -> void:
    var dir: Vector2 = -velocity.normalized() if velocity.length_squared() > 100.0 else Vector2(-_visual_facing, -0.35).normalized()
    _spawn_feather_burst(_offset.global_position + Vector2(0.0, 4.0), dir, 1, 0.45, rand_range(0.88, 1.08))


func spawn_dash_feather(dash_dir: Vector2) -> void:
    var back_dir: Vector2 = -dash_dir.normalized() if dash_dir.length_squared() > 0.001 else Vector2(-_visual_facing, 0.0)
    _spawn_feather_burst(_offset.global_position + back_dir * 8.0, back_dir, 1, 0.72, rand_range(1.18, 1.38))


func spawn_hit_feathers(world_pos: Vector2, dash_dir: Vector2) -> void:
    var dir: Vector2 = dash_dir.normalized() if dash_dir.length_squared() > 0.001 else Vector2(_visual_facing, 0.0)
    _spawn_feather_burst(world_pos + Vector2(0.0, -14.0), dir, 1, 1.08, 1.32)


func trigger_heal_sing(aim_dir: Vector2) -> void:
    var dir: Vector2 = aim_dir.normalized() if aim_dir.length_squared() > 0.001 else Vector2(_visual_facing, 0.0)
    _sing_age = 0.0
    _tail_flick_age = 0.0
    _recoil_offset = -dir * 5.0 + Vector2(0.0, -3.0)
    _spawn_feather_burst(_offset.global_position + Vector2(0.0, 2.0), (-dir + Vector2(0.0, -0.5)).normalized(), 2, 0.52, 0.92)
    var origin: Vector2 = get_beak_world_position(dir)
    for _i in range(3):
        var vel: Vector2 = (dir * rand_range(30.0, 72.0)).rotated(rand_range(-0.9, 0.9)) + Vector2(0.0, rand_range(-34.0, -12.0))
        _spawn_mote(origin, vel, rand_range(0.18, 0.28), rand_range(0.32, 0.48), Color(0.62, 1.0, 0.78, 0.85), false)


func spawn_heal_impact_bloom(world_pos: Vector2) -> void:
    _spawn_mote(world_pos + Vector2(0.0, -6.0), Vector2.ZERO, 0.34, 0.28, Color(0.58, 1.0, 0.76, 0.72), true)
    for _i in range(3):
        var offset := Vector2(rand_range(-14.0, 14.0), rand_range(-8.0, 8.0))
        var vel := Vector2(rand_range(-24.0, 24.0), rand_range(-56.0, -24.0))
        _spawn_mote(world_pos + offset, vel, rand_range(0.16, 0.24), rand_range(0.28, 0.42), Color(0.68, 1.0, 0.82, 0.82), false)


func animate(
    delta: float,
    velocity: Vector2,
    altitude: float,
    gliding: bool,
    perched: bool,
    flaring: bool,
    desired_facing: float,
    swoop_prep: float,
    dashing: bool,
    dash_dir: Vector2,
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
    _sing_age = min(1.0, _sing_age + delta)
    _tail_flick_age = min(1.0, _tail_flick_age + delta)
    if dash_dir.length_squared() > 0.001:
        _dash_angle_dir = dash_dir.normalized()

    if abs(desired_facing) > 0.1:
        _facing = 1.0 if desired_facing > 0.0 else -1.0

    if dashing:
        _turning = false
        _visual_facing = _facing
        _turn_target = _facing
    else:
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
    _recoil_offset = _recoil_offset.linear_interpolate(Vector2.ZERO, min(1.0, delta * 14.0))
    _hop_squash = lerp(_hop_squash, 0.0, min(1.0, delta * 13.0))
    _head_tilt = lerp(_head_tilt, head_tilt_target, min(1.0, delta * 18.0))

    var target_perch: float = 1.0 if perched else 0.0
    var target_dash: float = 1.0 if dashing else 0.0
    var target_prep: float = clamp(swoop_prep, 0.0, 1.0) if not dashing else 0.0
    var target_flare: float = 1.0 if (flaring and not perched and not dashing) else 0.0
    var target_glide: float = 1.0 if (gliding and not perched and not flaring and not dashing and target_prep <= 0.02 and _sing_age > 0.24) else 0.0

    _perch_blend = lerp(_perch_blend, target_perch, min(1.0, delta * 12.0))
    _dash_blend = lerp(_dash_blend, target_dash, min(1.0, delta * 24.0))
    _prep_blend = lerp(_prep_blend, target_prep, min(1.0, delta * 18.0))
    _flare_blend = lerp(_flare_blend, target_flare, min(1.0, delta * 13.0))
    _glide_blend = lerp(_glide_blend, target_glide, min(1.0, delta * 9.0))

    var sing_t: float = clamp(_sing_age / SING_DURATION, 0.0, 1.0)
    var sing_pulse: float = sin(sing_t * PI) * pow(1.0 - sing_t, 0.55) if _sing_age < SING_DURATION else 0.0

    var speed_ratio: float = clamp(velocity.length() / 340.0, 0.0, 1.45)
    var target_flap_rate: float = lerp(15.2, 22.0, clamp(flap_urgency + speed_ratio * 0.35 + sing_pulse * 0.45, 0.0, 1.0))
    if flaring:
        target_flap_rate = 24.0
    _flap_rate = lerp(_flap_rate, target_flap_rate, min(1.0, delta * 10.0))
    var active_flap_weight: float = (1.0 - _glide_blend) * (1.0 - _perch_blend) * (1.0 - _dash_blend)
    _wing_phase = fposmod(_wing_phase + delta * _flap_rate * lerp(0.24, 1.0, active_flap_weight), TAU)

    var wing_bob: float = -sin(_wing_phase - 0.5) * 4.4 * active_flap_weight * (1.0 - _prep_blend * 0.5)
    var glide_bob: float = sin(_time * 3.1) * 2.5 * _glide_blend * (1.0 - _perch_blend) * (1.0 - _dash_blend)
    var perch_breath: float = sin(_time * 4.2) * 0.65 * _perch_blend
    var prep_lift: float = -5.5 * _prep_blend
    var sing_lift: float = -3.2 * sing_pulse

    var body_pos: Vector2 = Vector2(
        _inertia.x * 0.32 * (1.0 - _dash_blend * 0.7) + _recoil_offset.x,
        -altitude - hop_height + wing_bob + glide_bob + perch_breath + prep_lift + sing_lift + _inertia.y * 0.22 * (1.0 - _dash_blend * 0.7) + _recoil_offset.y
    )
    _offset.position = body_pos

    var air_weight: float = (1.0 - _perch_blend) * (1.0 - _dash_blend)
    var speed_x_norm: float = clamp(velocity.x / 320.0, -1.0, 1.0)
    var speed_y_norm: float = clamp(velocity.y / 320.0, -1.0, 1.0)
    var forward_pitch: float = speed_x_norm * 0.15 * air_weight
    var climb_pitch: float = _visual_facing * clamp(speed_y_norm * 0.22, -0.26, 0.26) * air_weight
    var flare_pitch: float = -_visual_facing * 0.28 * _flare_blend
    var wing_nod: float = _visual_facing * cos(_wing_phase - 0.35) * 0.055 * active_flap_weight
    var prep_pitch: float = -_visual_facing * 0.22 * _prep_blend
    var sing_pitch: float = -_visual_facing * 0.16 * sing_pulse
    var bank_inertia: float = clamp(-_inertia.x * 0.011, -0.14, 0.14) * air_weight
    var hop_pitch: float = -_visual_facing * clamp(hop_height * 0.009, 0.0, 0.15) * _perch_blend

    var normal_rot: float = forward_pitch + climb_pitch + flare_pitch + wing_nod \
        + prep_pitch + sing_pitch + bank_inertia + hop_pitch + _head_tilt
    var dash_rot: float = _compute_facing_aligned_angle(_dash_angle_dir)
    var target_rot: float = lerp_angle(normal_rot, dash_rot, _dash_blend)
    var rot_lerp: float = 28.0 if dashing else 18.0
    _offset.rotation = lerp_angle(_offset.rotation, target_rot, min(1.0, delta * rot_lerp))

    var turn_width: float = 1.0 - turn_shape * 0.36
    var breath_x: float = sin(_wing_phase - 0.35) * 0.030 * active_flap_weight + sin(_time * 4.2) * 0.018 * _perch_blend
    var dash_stretch_x: float = 0.17 * _dash_blend - 0.08 * _prep_blend
    var dash_stretch_y: float = -0.14 * _dash_blend + 0.09 * _prep_blend
    var sing_puff: float = 0.07 * sing_pulse
    var stretch_x: float = (1.0 + breath_x + _hop_squash * 0.82 + dash_stretch_x + sing_puff) * turn_width
    var stretch_y: float = 1.0 - breath_x * 0.85 - _hop_squash + dash_stretch_y + sing_puff * 0.85 + turn_shape * 0.04
    _offset.scale = Vector2(_visual_facing * BASE_SCALE * stretch_x, BASE_SCALE * stretch_y)

    var dash_tint := Color(1.18, 1.10, 0.88, 1.0)
    var sing_tint := Color(0.95, 1.14, 1.02, 1.0)
    var tint: Color = Color.white.linear_interpolate(dash_tint, max(_dash_blend, _prep_blend * 0.65))
    tint = tint.linear_interpolate(sing_tint, sing_pulse * 0.6)
    _offset.modulate = tint

    if is_instance_valid(_heal_glow):
        if sing_pulse > 0.02:
            _heal_glow.visible = true
            _heal_glow.position = _offset.position + Vector2(_visual_facing * 10.0, -2.0)
            var glow_scale: float = lerp(0.52, 1.08, sing_t)
            _heal_glow.scale = Vector2(glow_scale, glow_scale)
            _heal_glow.modulate = Color(0.58, 1.0, 0.78, sing_pulse * 0.65 * _visual_opacity)
        else:
            _heal_glow.visible = false

    var bank_roll: float = clamp((-_inertia.x * _visual_facing) * 0.028, -0.35, 0.35)
    _apply_wing_pose(
        _left_wing_pivot, LEFT_WING_BASE_POS, fposmod(_wing_phase + 0.30, TAU),
        true, bank_roll, sing_pulse, hop_wing_lift
    )
    _apply_wing_pose(
        _right_wing_pivot, RIGHT_WING_BASE_POS, _wing_phase,
        false, bank_roll, sing_pulse, hop_wing_lift
    )
    _apply_tail_pose(delta, velocity, sing_pulse, hop_height)

    if dashing:
        _echo_cooldown -= delta
        if _echo_cooldown <= 0.0:
            _echo_cooldown = 0.032
            _spawn_dash_echo()

    _update_shadow()
    _update_feathers(delta)
    _update_echoes(delta)
    _update_motes(delta)


func _compute_facing_aligned_angle(dir: Vector2) -> float:
    if dir.length_squared() <= 0.0001:
        return 0.0
    var raw_angle: float
    if _visual_facing >= 0.0:
        raw_angle = atan2(dir.y, dir.x)
    else:
        raw_angle = atan2(-dir.y, -dir.x)
    return clamp(raw_angle, -1.32, 1.32)


func _apply_wing_pose(
    pivot: Node2D,
    base_pos: Vector2,
    phase: float,
    is_far_wing: bool,
    bank_roll: float,
    sing_pulse: float,
    hop_wing_lift: float
) -> void:
    var cycle: float = fposmod(phase, TAU) / TAU
    var flap_lift: float
    var flap_span: float
    var flap_rot: float
    if cycle < 0.38:
        var u: float = cycle / 0.38
        var ease_u: float = 0.5 - 0.5 * cos(u * PI)
        flap_lift = lerp(1.02, -0.92, ease_u)
        flap_span = 1.0 + sin(u * PI) * 0.09
        flap_rot = lerp(0.18, -0.22, ease_u)
    else:
        var u: float = (cycle - 0.38) / 0.62
        var ease_u: float = 0.5 - 0.5 * cos(u * PI)
        flap_lift = lerp(-0.92, 1.02, ease_u)
        flap_span = 1.0 - sin(u * PI) * 0.10
        flap_rot = lerp(-0.22, 0.18, ease_u)

    if _flare_blend > 0.01:
        var flare_lift: float = 0.62 + sin(phase) * 0.48
        var flare_rot: float = 0.24 - cos(phase) * 0.18
        flap_lift = lerp(flap_lift, flare_lift, _flare_blend)
        flap_rot = lerp(flap_rot, flare_rot, _flare_blend)
        flap_span = lerp(flap_span, 1.10, _flare_blend)

    var quiver: float = sin(_time * 12.0 + (1.3 if is_far_wing else 0.0)) * 0.04
    var glide_lift: float = (0.82 if is_far_wing else -0.58) + quiver + (-bank_roll if is_far_wing else bank_roll) * 0.22
    var glide_span: float = 0.96 if is_far_wing else 1.05
    var glide_rot: float = (-0.16 if is_far_wing else 0.26) + (bank_roll * 0.14 if is_far_wing else -bank_roll * 0.14)

    var lift: float = lerp(flap_lift, glide_lift, _glide_blend)
    var span: float = lerp(flap_span, glide_span, _glide_blend)
    var rot: float = lerp(flap_rot, glide_rot, _glide_blend)
    var pos_offset: Vector2 = Vector2.ZERO

    if _perch_blend > 0.001:
        var fold_lift: float = lerp(0.34 if is_far_wing else -0.40, 0.85 if is_far_wing else -0.78, hop_wing_lift)
        var fold_span: float = lerp(0.60 if is_far_wing else 0.68, 0.96, hop_wing_lift)
        var fold_rot: float = lerp(-0.56 if is_far_wing else 0.54, 0.12 if is_far_wing else -0.14, hop_wing_lift)
        var fold_offset: Vector2 = Vector2(-6.0 if is_far_wing else -4.0, 10.0 if is_far_wing else 2.0) * (1.0 - hop_wing_lift * 0.78)
        lift = lerp(lift, fold_lift, _perch_blend)
        span = lerp(span, fold_span, _perch_blend)
        rot = lerp(rot, fold_rot, _perch_blend)
        pos_offset = fold_offset * _perch_blend

    if _prep_blend > 0.001:
        lift = lerp(lift, 1.06 if is_far_wing else 0.95, _prep_blend * 0.85)
        span = lerp(span, 1.08, _prep_blend * 0.85)
        rot = lerp(rot, 0.24, _prep_blend * 0.85)

    if _dash_blend > 0.001:
        var sweep_lift: float = 0.46 if is_far_wing else -0.48
        var sweep_rot: float = -0.68 if is_far_wing else 0.66
        lift = lerp(lift, sweep_lift, _dash_blend)
        span = lerp(span, 0.92, _dash_blend)
        rot = lerp(rot, sweep_rot, _dash_blend)
        pos_offset = pos_offset.linear_interpolate(Vector2(-10.0, 6.0 if is_far_wing else -2.0), _dash_blend)

    if sing_pulse > 0.01 and _dash_blend < 0.2:
        var flutter: float = sin(_time * 34.0 + (0.6 if is_far_wing else 0.0)) * 0.32 * sing_pulse
        lift = clamp(lift + flutter, -1.08, 1.08)
        span += 0.08 * sing_pulse

    var final_scale_y: float = lift if is_far_wing else -lift

    if not is_far_wing and is_instance_valid(_right_wing):
        var use_blocked: bool = _perch_blend > 0.45 or _dash_blend > 0.45 or _glide_blend > 0.45 or final_scale_y < 0.15
        _right_wing.texture = RIGHT_WING_BLOCKED_TEXTURE if use_blocked else RIGHT_WING_OPEN_TEXTURE

    var depth_scale: float = 0.92 if is_far_wing else 1.0
    pivot.position = base_pos + pos_offset
    pivot.rotation = rot
    pivot.scale = Vector2(span * depth_scale, _safe_wing_scale_y(final_scale_y) * depth_scale)


func _apply_tail_pose(delta: float, velocity: Vector2, sing_pulse: float, hop_height: float) -> void:
    var flick_t: float = clamp(_tail_flick_age / 0.30, 0.0, 1.0)
    var tail_flick: float = sin(flick_t * PI * 2.0) * (1.0 - flick_t) * 0.34 if _tail_flick_age < 0.30 else 0.0
    var wing_counter: float = sin(_wing_phase - 0.8) * 0.09 * (1.0 - _glide_blend) * (1.0 - _perch_blend) * (1.0 - _dash_blend)
    var turn_lag: float = clamp(_inertia.y * 0.026, -0.26, 0.26) * (1.0 - _dash_blend)
    var speed_bob: float = clamp(-velocity.y / 380.0, -0.22, 0.22) * (1.0 - _perch_blend) * (1.0 - _dash_blend)
    var flare_drop: float = -0.34 * _flare_blend
    var perch_wag: float = sin(_time * 2.8) * 0.07 * _perch_blend
    var hop_kick: float = clamp(hop_height * 0.018, 0.0, 0.28) * _perch_blend
    var sing_wag: float = sin(_time * 22.0) * 0.18 * sing_pulse

    var target_tail_rot: float = (wing_counter + turn_lag + speed_bob + flare_drop + perch_wag + hop_kick + tail_flick + sing_wag) * (1.0 - _dash_blend * 0.85)
    _tail_rot = lerp(_tail_rot, target_tail_rot, min(1.0, delta * 18.0))
    _tail_pivot.position = TAIL_BASE_POS
    _tail_pivot.rotation = _tail_rot

    var tail_sx: float = lerp(1.0, 1.14, _dash_blend)
    var tail_sy: float = lerp(1.0, 0.80, _dash_blend) + _flare_blend * 0.18 + sing_pulse * 0.08
    _tail_pivot.scale = Vector2(tail_sx, tail_sy)


func _safe_wing_scale_y(value: float) -> float:
    if abs(value) < 0.15:
        return 0.15 if value >= 0.0 else -0.15
    return value


func _update_inertia(delta: float, velocity: Vector2) -> void:
    var safe_delta: float = max(delta, 0.001)
    var accel: Vector2 = (velocity - _prev_velocity) / safe_delta
    _prev_velocity = velocity
    var target: Vector2 = (-accel * 0.010).limit_length(10.0)
    _inertia_vel += ((target - _inertia) * 150.0 - _inertia_vel * 16.5) * delta
    _inertia = (_inertia + _inertia_vel * delta).limit_length(12.0)


func _update_shadow() -> void:
    if not is_instance_valid(_shadow):
        return
    _shadow.visible = not _dead_visual
    var total_height: float = max(0.0, _altitude + _hop_height)
    var height_ratio: float = clamp(total_height / 70.0, 0.0, 1.0)
    var sx: float = lerp(0.86, 0.48, height_ratio)
    var sy: float = lerp(0.58, 0.34, height_ratio)
    var alpha: float = lerp(0.32, 0.12, height_ratio) * _visual_opacity
    _shadow.position = Vector2(0.0, 6.0)
    _shadow.scale = Vector2(sx, sy)
    _shadow.modulate = Color(0.04, 0.05, 0.07, alpha)


func _acquire_from_pool(pool: Array) -> Sprite:
    for candidate in pool:
        if is_instance_valid(candidate) and not candidate.visible:
            return candidate
    return null


func _spawn_feather_burst(world_pos: Vector2, dir: Vector2, count: int, speed_scale: float, size_scale: float = 1.0) -> void:
    var base_angle: float = dir.angle()
    for _i in range(count):
        var sprite_node: Sprite = _acquire_from_pool(_feather_pool)
        if sprite_node == null:
            if _active_feathers.empty():
                return
            var oldest: Dictionary = _active_feathers.pop_front()
            sprite_node = oldest.node
            if not is_instance_valid(sprite_node):
                continue

        var spread: float = rand_range(-1.15, 1.15)
        var spd: float = rand_range(44.0, 108.0) * speed_scale
        var vel: Vector2 = Vector2.RIGHT.rotated(base_angle + spread) * spd + Vector2(0.0, rand_range(-20.0, 8.0))
        var start_pos: Vector2 = world_pos + Vector2(rand_range(-7.0, 7.0), rand_range(-6.0, 6.0))
        var feather_scale: float = rand_range(0.18, 0.24) * size_scale
        var start_rot: float = rand_range(-PI, PI)

        sprite_node.global_position = start_pos
        sprite_node.rotation = start_rot
        sprite_node.scale = Vector2(feather_scale, feather_scale)
        sprite_node.modulate = Color(1.0, 1.0, 1.0, 0.0)
        sprite_node.visible = true

        _active_feathers.append({
            "node": sprite_node,
            "pos": start_pos,
            "vel": vel,
            "age": 0.0,
            "life": rand_range(0.68, 1.18),
            "base_rot": start_rot,
            "spin": rand_range(-1.8, 1.8),
            "sway_phase": rand_range(0.0, TAU),
            "sway_freq": rand_range(6.8, 10.2),
            "sway_amp": rand_range(22.0, 42.0),
            "tumble_freq": rand_range(6.0, 9.5),
            "gravity": rand_range(22.0, 36.0),
            "scale": feather_scale,
        })


func _update_feathers(delta: float) -> void:
    for i in range(_active_feathers.size() - 1, -1, -1):
        var f: Dictionary = _active_feathers[i]
        var node: Sprite = f.node
        if not is_instance_valid(node):
            _active_feathers.remove(i)
            continue
        f.age += delta
        if f.age >= f.life:
            node.visible = false
            _active_feathers.remove(i)
            continue

        f.vel *= pow(0.045, delta)
        var flutter: float = sin(f.age * f.sway_freq + f.sway_phase)
        f.pos += (f.vel + Vector2(flutter * f.sway_amp, f.gravity)) * delta
        f.base_rot += f.spin * 0.28 * delta

        var t: float = clamp(f.age / f.life, 0.0, 1.0)
        var alpha: float = sin(min(1.0, t * 6.0) * PI * 0.5) * pow(1.0 - t, 1.2) * 0.90 * _visual_opacity
        var tumble_y: float = lerp(0.45, 1.0, 0.5 + 0.5 * cos(f.age * f.tumble_freq + f.sway_phase))

        node.global_position = f.pos
        node.rotation = f.base_rot + flutter * 0.52
        node.scale = Vector2(f.scale, f.scale * tumble_y)
        node.modulate = Color(1.0, 0.98, 0.94, alpha)


func _spawn_dash_echo() -> void:
    var sprite_node: Sprite = _acquire_from_pool(_echo_pool)
    if sprite_node == null:
        return
    var echo_scale: Vector2 = _offset.global_scale * Vector2(0.96, 0.94)
    sprite_node.global_position = _offset.global_position
    sprite_node.global_rotation = _offset.global_rotation
    sprite_node.scale = echo_scale
    sprite_node.modulate = Color(1.18, 0.96, 0.58, 0.34 * _visual_opacity)
    sprite_node.visible = true
    _active_echoes.append({
        "node": sprite_node,
        "age": 0.0,
        "life": 0.13,
        "start_scale": echo_scale,
    })


func _update_echoes(delta: float) -> void:
    for i in range(_active_echoes.size() - 1, -1, -1):
        var e: Dictionary = _active_echoes[i]
        var node: Sprite = e.node
        if not is_instance_valid(node):
            _active_echoes.remove(i)
            continue
        e.age += delta
        if e.age >= e.life:
            node.visible = false
            _active_echoes.remove(i)
            continue
        var t: float = clamp(e.age / e.life, 0.0, 1.0)
        node.scale = e.start_scale * lerp(1.0, 0.80, t)
        node.modulate.a = (1.0 - t) * (1.0 - t) * 0.34 * _visual_opacity


func _spawn_mote(world_pos: Vector2, vel: Vector2, start_scale: float, life: float, color: Color, expand: bool) -> void:
    var sprite_node: Sprite = _acquire_from_pool(_mote_pool)
    if sprite_node == null:
        return
    sprite_node.global_position = world_pos
    sprite_node.scale = Vector2(start_scale, start_scale)
    sprite_node.modulate = Color(color.r, color.g, color.b, color.a * _visual_opacity)
    sprite_node.visible = true
    _active_motes.append({
        "node": sprite_node,
        "pos": world_pos,
        "vel": vel,
        "age": 0.0,
        "life": life,
        "start_scale": start_scale,
        "base_alpha": color.a,
        "expand": expand,
    })


func _update_motes(delta: float) -> void:
    for i in range(_active_motes.size() - 1, -1, -1):
        var m: Dictionary = _active_motes[i]
        var node: Sprite = m.node
        if not is_instance_valid(node):
            _active_motes.remove(i)
            continue
        m.age += delta
        if m.age >= m.life:
            node.visible = false
            _active_motes.remove(i)
            continue
        var t: float = clamp(m.age / m.life, 0.0, 1.0)
        m.pos += m.vel * delta
        m.vel *= pow(0.22, delta)
        node.global_position = m.pos
        var s: float = lerp(m.start_scale, m.start_scale * 2.7, 1.0 - pow(1.0 - t, 2.0)) if m.expand else lerp(m.start_scale, 0.03, t)
        node.scale = Vector2(s, s)
        node.modulate.a = (1.0 - t) * (1.0 - t) * m.base_alpha * _visual_opacity
