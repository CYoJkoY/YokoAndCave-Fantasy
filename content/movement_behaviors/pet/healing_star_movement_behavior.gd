extends MovementBehavior

const FLYING_MOTION = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/movement_behaviors/pet/flying_pet_motion.gd")
const HOLE_COLLISIONS = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/movement_behaviors/pet/flying_pet_hole_collisions.gd")


enum State { WANDER, SEEK_CONSUMABLE }

const HOVER_AMPLITUDE: float = 4.2
const HOVER_SPEED: float = 2.4
const HOVER_SECONDARY_RATIO: float = 0.285714
const HOVER_SECONDARY_SPEED_RATIO: float = 2.416667
const TILT_MAX: float = 0.35
const TILT_LERP_SPEED: float = 4.0
const SEEK_TILT_LERP_SPEED: float = 6.0

export(bool) var mirror_facing: bool = false
export(float) var zone_padding: float = 30.0
export(float) var facing_threshold: float = 4.0
export(float) var wander_radius: float = 240.0
export(float) var wander_speed: float = 160.0
export(float) var wander_acceleration: float = 750.0
export(float) var seek_speed: float = 640.0
export(float) var seek_acceleration: float = 1500.0

export(NodePath) var hover_target_path: NodePath = NodePath("Animation")
export(NodePath) var tilt_target_path: NodePath = NodePath("Animation/Offset")

var _velocity: Vector2 = Vector2.ZERO
var _wander = FLYING_MOTION.new()
var _initialized: bool = false

var _state: int = State.WANDER
var _consumable_target = null
var _current_spin_speed: float = 1.0

var _body_sprite: Sprite = null
var _trail_particles: CPUParticles2D = null

var _motion_time: float = 0.0
var _tilt: float = 0.0

var _hover_target: Node2D = null
var _tilt_target: Node2D = null
var _hover_rest_position: Vector2 = Vector2.ZERO


func init(parent: Node) -> Node:
    .init(parent)
    _parent.add_child(HOLE_COLLISIONS.new())

    _hover_target = _parent.get_node(hover_target_path) as Node2D
    _tilt_target = _parent.get_node(tilt_target_path) as Node2D
    assert(_hover_target != null, "HealingStarMovementBehavior needs a hover target node")
    _hover_rest_position = _hover_target.position

    _body_sprite = _parent.get_node("Animation/Offset/Body") as Sprite
    _trail_particles = _parent.get_node("Animation/TrailParticles") as CPUParticles2D

    _wander.reset(_parent.global_position)
    _initialized = true
    reset_motion()
    return self


func reset_state() -> void:
    _state = State.WANDER
    _consumable_target = null
    _current_spin_speed = 1.0
    _body_sprite.rotation = 0.0
    _trail_particles.emitting = false
    reset_wander()


func reset_wander() -> void:
    _wander.reset(_parent.global_position)
    reset_motion()


func reset_motion() -> void:
    _velocity = Vector2.ZERO
    _tilt = 0.0
    _motion_time = rand_range(0.0, TAU)
    _hover_target.position = _hover_rest_position
    _tilt_target.rotation = 0.0


func set_consumable_target(target) -> void:
    _consumable_target = target
    _state = State.SEEK_CONSUMABLE


func clear_consumable_target() -> void:
    _consumable_target = null
    _state = State.WANDER
    _wander.pick_target(_parent, wander_radius, zone_padding)


func get_consumable_target():
    return _consumable_target


func is_seeking() -> bool:
    return _state == State.SEEK_CONSUMABLE


func get_speed_ratio() -> float:
    return clamp(_velocity.length() / max(1.0, seek_speed), 0.0, 1.0)


func get_target_position():
    if is_seeking() and is_instance_valid(_consumable_target):
        return _consumable_target.global_position
    return _wander.target


func _physics_process(delta: float) -> void:
    if not _initialized or _parent.dead or _parent._end_of_wave:
        return

    var desired_velocity: Vector2 = _get_desired_velocity(delta)
    _velocity = _velocity.move_toward(desired_velocity, _get_acceleration() * delta)
    _velocity = FLYING_MOTION.move_within_zone(_parent, _velocity, delta, zone_padding)

    if mirror_facing and abs(_velocity.x) >= facing_threshold:
        _parent.update_animation(Vector2(_velocity.x, 0.0))


func _process(delta: float) -> void:
    if not _initialized or _parent.dead or _parent._end_of_wave:
        return

    _motion_time += delta
    _update_hover(delta)


func _get_desired_velocity(delta: float) -> Vector2:
    if is_seeking():
        if not is_instance_valid(_consumable_target):
            return Vector2.ZERO
        return _parent.global_position.direction_to(_consumable_target.global_position) * seek_speed

    return _wander.get_velocity(_parent, delta, wander_radius, zone_padding, wander_speed)


func _get_acceleration() -> float:
    return seek_acceleration if is_seeking() else wander_acceleration


func _update_hover(delta: float) -> void:
    var vertical_wave: float = sin(_motion_time * HOVER_SPEED) \
        + sin(_motion_time * HOVER_SPEED * HOVER_SECONDARY_SPEED_RATIO) * HOVER_SECONDARY_RATIO
    _hover_target.position = _hover_rest_position + Vector2(0.0, vertical_wave * HOVER_AMPLITUDE)

    var target_tilt: float = _get_tilt_target()
    var tilt_lerp_speed: float = SEEK_TILT_LERP_SPEED if is_seeking() else TILT_LERP_SPEED
    _tilt = lerp(_tilt, target_tilt, min(1.0, tilt_lerp_speed * delta))
    _tilt_target.rotation = _tilt

    _update_extra_visuals(delta)


func _get_tilt_target() -> float:
    if not is_seeking():
        return 0.0
    return clamp(_velocity.x / max(1.0, seek_speed), -1.0, 1.0) * TILT_MAX


func _update_extra_visuals(delta: float) -> void:
    var speed_ratio: float = get_speed_ratio()
    var target_spin_speed: float = 1.0 + speed_ratio * 3.6
    _current_spin_speed = lerp(_current_spin_speed, target_spin_speed, 5.0 * delta)
    _body_sprite.rotation += _current_spin_speed * delta

    var threshold: float = 0.4 if is_seeking() else 0.65
    _trail_particles.emitting = speed_ratio > threshold
