extends Node

const DURATION: float = 0.6
const HEIGHT: float = 56.0
const SCALE_GAIN: float = 0.3
const STUN_PARTICLES = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/enemy_stun_particles.gd")
const AIRBORNE_TARGETS = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/enemy_airborne_targets.gd")

enum State { IDLE, AIRBORNE, STUNNED }

var _enemy: Node
var _state: int = State.IDLE
var _stun_duration: float = 0.0
var _player_index: int = 0
var _impact_damage_rate: float = 0.2
var _hit_targets: Dictionary = {}
var _motion_frame: int = -1
var _motion: Dictionary = {}
var _elapsed: float = 0.0
var _start: Vector2
var _end: Vector2
var _base_transform: Transform2D
var _launch_height: float = 0.0
var _height: float = 0.0
var _launch_rotation: float = 0.0
var _control: Node
var _stun_particles: Node2D = null
var _airborne_targets: Reference

func _ready() -> void:
    set_physics_process(false)


func launch(
    enemy: Node,
    direction: Vector2,
    distance: float,
    player_index: int,
    stun_duration: float,
    impact_damage_percent: float = 20.0,
    boss_impact_damage_percent: float = 2.0
) -> void:
    _enemy = enemy
    _control = enemy.fa_get_control()
    if !_control.acquire_motion(self, "airborne"):
        return
    var spawner: Node = enemy._entity_spawner_ref
    if not spawner.has_meta(AIRBORNE_TARGETS.META_KEY):
        var targets = AIRBORNE_TARGETS.new()
        targets.bind(spawner)
        spawner.set_meta(AIRBORNE_TARGETS.META_KEY, targets)
    _airborne_targets = spawner.get_meta(AIRBORNE_TARGETS.META_KEY)
    _impact_damage_rate = (boss_impact_damage_percent if "is_elite" in enemy else impact_damage_percent) / 100.0
    if _state == State.IDLE:
        _base_transform = enemy._animation.transform
    _state = State.AIRBORNE
    if _stun_particles != null:
        _stun_particles.hide()
    _player_index = player_index
    _stun_duration = stun_duration
    _hit_targets.clear()
    _motion_frame = -1
    _launch_height = _height
    _launch_rotation = enemy._animation.rotation - _base_transform.get_rotation()
    _elapsed = 0.0
    _start = enemy.global_position
    var target: Vector2 = _start + direction * distance
    _end = Vector2(clamp(target.x, enemy._min_pos.x, enemy._max_pos.x), clamp(target.y, enemy._min_pos.y, enemy._max_pos.y))
    _control.clear_velocity()
    set_physics_process(true)


func _physics_process(delta: float) -> void:
    if _enemy.dead or _enemy._pending_die:
        return
    var scaled_delta: float = delta * _enemy.get_time_factor()
    if _state == State.STUNNED:
        _elapsed += scaled_delta
        _stun_particles.advance(scaled_delta)
        _control.clear_velocity()
        if _elapsed >= _stun_duration:
            recover()
        return
    var motion: Dictionary = sample_motion(delta)
    _elapsed += scaled_delta
    var t: float = min(_elapsed / DURATION, 1.0)
    var height: float = 4.0 * t * (1.0 - t)
    _enemy.global_position = motion.to
    _height = lerp(_launch_height * (1.0 - t), 1.0, height)
    var pose: Transform2D = _base_transform.scaled(Vector2.ONE * (1.0 + SCALE_GAIN * _height))
    pose = pose.rotated(_launch_rotation * (1.0 - t) + TAU * t)
    pose.origin = _base_transform.origin + Vector2.UP * HEIGHT * _height
    _enemy._animation.transform = pose
    _control.clear_velocity()
    _damage_collisions(motion, delta)
    if _state != State.AIRBORNE or _enemy.dead or _enemy._pending_die:
        return
    if t >= 1.0:
        _land()


func sample_motion(delta: float) -> Dictionary:
    var frame: int = Engine.get_physics_frames()
    if _motion_frame == frame:
        return _motion
    var from: Vector2 = _enemy.global_position
    var to: Vector2 = from
    if _state == State.AIRBORNE:
        var t: float = min((_elapsed + delta * _enemy.get_time_factor()) / DURATION, 1.0)
        to = _start.linear_interpolate(_end, 1.0 - pow(1.0 - t, 2.0))
    _motion = {"from": from, "to": to}
    _motion_frame = frame
    return _motion


func _damage_collisions(motion: Dictionary, delta: float) -> void:
    var source: CollisionShape2D = _enemy._hurtbox._collision
    if source.disabled:
        return
    var source_transform: Transform2D = source.global_transform
    source_transform.origin += motion.from - _enemy.global_position
    var source_motion: Vector2 = motion.to - motion.from
    var source_bounds: Rect2 = _swept_bounds(source.shape, source_transform, source_motion)
    for target in _airborne_targets.targets(_enemy._entity_spawner_ref):
        if target == _enemy or !is_instance_valid(target) or target.dead or target._pending_die:
            continue
        var id: int = target.get_instance_id()
        if _hit_targets.has(id) or target._hurtbox.is_disabled():
            continue
        var target_shape: CollisionShape2D = target._hurtbox._collision
        var target_transform: Transform2D = target_shape.global_transform
        var target_motion: Vector2 = Vector2.ZERO
        var controller: Node = target._fantasy_airborne_controller
        if controller != null:
            var other: Dictionary = controller.sample_motion(delta)
            target_transform.origin += other.from - target.global_position
            target_motion = other.to - other.from
        var target_bounds: Rect2 = _swept_bounds(target_shape.shape, target_transform, target_motion)
        if !source_bounds.intersects(target_bounds, true):
            continue
        if source.shape.collide_with_motion(source_transform, source_motion, target_shape.shape, target_transform, target_motion):
            _hit_targets[id] = true
            var damage: int = max(1, int(round(_enemy.current_stats.health * _impact_damage_rate))) as int
            target.fa_take_airborne_impact(damage, _player_index, _enemy)
            if _state != State.AIRBORNE or _enemy.dead or _enemy._pending_die:
                return


func _swept_bounds(shape: Shape2D, transform: Transform2D, motion: Vector2) -> Rect2:
    var extents: Vector2
    if shape is RectangleShape2D:
        extents = shape.extents
    elif shape is CapsuleShape2D:
        extents = Vector2(shape.radius, shape.height * 0.5 + shape.radius)
    else:
        assert(shape is CircleShape2D, "Unsupported enemy hurtbox shape")
        extents = Vector2.ONE * shape.radius
    var bounds: Rect2 = transform.xform(Rect2(-extents, extents * 2.0))
    return bounds.merge(Rect2(bounds.position + motion, bounds.size))


func _land() -> void:
    _state = State.STUNNED
    _height = 0.0
    _elapsed = 0.0
    _hit_targets.clear()
    _enemy._animation.transform = _base_transform
    _control.acquire_motion(self, "stunned")
    if _stun_duration <= 0.0:
        recover()
    else:
        if _stun_particles == null:
            _stun_particles = STUN_PARTICLES.new()
            _enemy.add_child(_stun_particles)
        _stun_particles.start(_enemy.sprite, _enemy)


func recover() -> void:
    fa_control_cancelled()
    _control.release(self)


func fa_control_cancelled() -> void:
    if _state == State.IDLE:
        return
    _state = State.IDLE
    _height = 0.0
    _hit_targets.clear()
    set_physics_process(false)
    _enemy._animation.transform = _base_transform
    if _stun_particles != null:
        _stun_particles.hide()
