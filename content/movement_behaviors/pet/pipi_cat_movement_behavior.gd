extends MovementBehavior

const FLYING_MOTION = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/movement_behaviors/pet/flying_pet_motion.gd")
const HOLE_COLLISIONS = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/movement_behaviors/pet/flying_pet_hole_collisions.gd")


export(bool) var mirror_facing: bool = true
export(float) var zone_padding: float = 30.0
export(float) var facing_threshold: float = 4.0
export(float) var wander_radius: float = 240.0
export(float) var wander_acceleration: float = 260.0

export(float) var hover_height: float = 0.0
export(float) var hover_amplitude: float = 4.2
export(float) var hover_speed: float = 2.4
export(float) var hover_secondary_ratio: float = 0.285714
export(float) var hover_secondary_speed_ratio: float = 2.416667
export(float) var hover_secondary_phase: float = 0.0
export(float) var sway_distance: float = 0.0
export(float) var sway_angle: float = 0.0
export(float) var sway_speed: float = 0.0
export(float) var tilt_max: float = 0.35
export(float) var tilt_speed: float = 6.0
export(float) var shadow_min_scale: float = 0.8
export(float) var shadow_min_alpha: float = 0.65

export(NodePath) var hover_target_path: NodePath = NodePath("Animation/Offset")
export(NodePath) var tilt_target_path: NodePath = NodePath("Animation/Offset")
export(NodePath) var shadow_path: NodePath = NodePath("Animation/Offset/Shadow")

export(float) var charge_speed_factor: float = 0.4
export(float) var blow_speed_factor: float = 0.7
export(float) var cooldown_speed_factor: float = 0.55

export(float) var howl_shake_amplitude: float = 1.6
export(float) var howl_shake_speed: float = 34.0
export(float) var howl_hover_amplitude_factor: float = 1.2
export(float) var howl_hover_speed_factor: float = 1.35
export(float) var cooldown_hover_amplitude_factor: float = 0.6
export(float) var cooldown_hover_speed_factor: float = 0.8

var _velocity: Vector2 = Vector2.ZERO
var _wander = FLYING_MOTION.new()
var _initialized: bool = false

var _motion_time: float = 0.0
var _tilt: float = 0.0

var _hover_target: Node2D = null
var _tilt_target: Node2D = null
var _shadow: Sprite = null
var _shadow_ground_offset: Vector2 = Vector2.ZERO
var _shadow_base_scale: Vector2 = Vector2.ONE
var _hover_rest_position: Vector2 = Vector2.ZERO
var _body_rest_y: float = 0.0


func init(parent: Node) -> Node:
    .init(parent)
    _parent.add_child(HOLE_COLLISIONS.new())

    _hover_target = _parent.get_node(hover_target_path) as Node2D
    _tilt_target = _parent.get_node(tilt_target_path) as Node2D
    assert(_hover_target != null, "PipiCatMovementBehavior needs a hover target node")
    _hover_rest_position = _hover_target.position

    _shadow = _parent.get_node(shadow_path) as Sprite
    _shadow_ground_offset = _shadow.global_position - _parent.global_position
    _shadow_base_scale = _shadow.global_scale.abs()

    _body_rest_y = _hover_target.global_position.y - _parent.global_position.y
    _wander.reset(_parent.global_position)
    _initialized = true
    reset_motion()
    return self


func reset_motion() -> void:
    _velocity = Vector2.ZERO
    _tilt = 0.0
    _motion_time = rand_range(0.0, TAU)
    _hover_target.position = _hover_rest_position
    _tilt_target.rotation = 0.0


func reset_wander() -> void:
    _wander.reset(_parent.global_position)
    reset_motion()


func get_target_position():
    return _wander.target


func _physics_process(delta: float) -> void:
    if not _initialized or _parent.dead or _parent._end_of_wave:
        return

    var desired_velocity: Vector2 = _get_desired_velocity(delta)
    _velocity = _velocity.move_toward(desired_velocity, wander_acceleration * delta)
    _velocity = FLYING_MOTION.move_within_zone(_parent, _velocity, delta, zone_padding)

    if mirror_facing and abs(_velocity.x) >= facing_threshold:
        _parent.update_animation(Vector2(_velocity.x, 0.0))


func _process(delta: float) -> void:
    if not _initialized or _parent.dead or _parent._end_of_wave:
        return

    _motion_time += delta
    _update_hover(delta)


func _get_desired_velocity(delta: float) -> Vector2:
    var cruise_speed: float = max(0.0, _parent.get_move_speed() * _get_speed_factor())
    return _wander.get_velocity(_parent, delta, wander_radius, zone_padding, cruise_speed)


func _get_reference_speed() -> float:
    return max(1.0, _parent.get_move_speed())


func _get_speed_factor() -> float:
    if _parent.is_charging():
        return charge_speed_factor
    if _parent.is_blowing():
        return blow_speed_factor
    if _parent.is_cooling_down():
        return cooldown_speed_factor
    return 1.0


func _update_hover(delta: float) -> void:
    var motion_factor: float = _get_hover_motion_factor()
    var hover_speed_value: float = _get_hover_speed()
    var primary_wave: float = sin(_motion_time * hover_speed_value)
    var secondary_wave: float = sin(_motion_time * hover_speed_value * hover_secondary_speed_ratio + hover_secondary_phase) * hover_secondary_ratio
    var sway: float = sin(_motion_time * sway_speed) * motion_factor
    var jitter: Vector2 = _get_hover_jitter()
    _hover_target.position = _hover_rest_position + Vector2(
        sway * sway_distance + jitter.x,
        -hover_height + (primary_wave + secondary_wave) * hover_amplitude * motion_factor + jitter.y
    )

    var target_tilt: float = _get_tilt_target()
    _tilt = lerp(_tilt, target_tilt, min(1.0, tilt_speed * delta))
    _tilt_target.rotation = _tilt + sway * sway_angle

    _update_shadow()


func _get_hover_motion_factor() -> float:
    if _is_howling():
        return howl_hover_amplitude_factor
    if _parent.is_cooling_down():
        return cooldown_hover_amplitude_factor
    return 1.0


func _get_hover_speed() -> float:
    if _is_howling():
        return hover_speed * howl_hover_speed_factor
    if _parent.is_cooling_down():
        return hover_speed * cooldown_hover_speed_factor
    return hover_speed


func _get_hover_jitter() -> Vector2:
    if not _is_howling():
        return Vector2.ZERO
    return Vector2(
        sin(_motion_time * howl_shake_speed),
        cos(_motion_time * howl_shake_speed * 1.37)
    ) * howl_shake_amplitude


func _is_howling() -> bool:
    return _parent.is_charging() or _parent.is_blowing()


func _update_shadow() -> void:
    var hover: float = _body_rest_y - (_hover_target.global_position.y - _parent.global_position.y)
    var hover_ratio: float = clamp(hover / max(1.0, hover_height + hover_amplitude * 1.2), 0.0, 1.0)
    var shadow_size: Vector2 = _shadow_base_scale * lerp(1.0, shadow_min_scale, hover_ratio)
    FLYING_MOTION.place_shadow(
        _shadow, _parent.global_position + _shadow_ground_offset,
        shadow_size, lerp(1.0, shadow_min_alpha, hover_ratio)
    )


func _get_tilt_target() -> float:
    return clamp(_velocity.x / _get_reference_speed(), -1.0, 1.0) * tilt_max
