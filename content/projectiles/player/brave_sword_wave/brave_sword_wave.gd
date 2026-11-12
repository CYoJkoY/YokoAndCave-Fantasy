extends PlayerProjectile

const DURATION: float = 0.40
const ANTICIPATION_DELAY: float = 0.045
const ANTICIPATION_WINDOW := Vector2(0.0352, 0.1462)
const RELEASE_ADVANCE: float = 0.085
const RELEASE_WINDOW := Vector2(0.1672, 0.2142)
const ANIMATION_DURATION: float = DURATION - ANTICIPATION_DELAY + RELEASE_ADVANCE
const EXPANSION_WINDOW := Vector2(0.08, 0.23)
const CLOSING_START: float = 0.68
const DAMAGE_WINDOW := Vector2(0.10, 0.78)
const TRAIL_WINDOW := Vector2(0.18, 0.64)
const HALF_ANGLE: float = PI * 0.5
const ARC_SEGMENTS: int = 24
const TRAIL_INTERVAL: float = 0.025
const TRAIL_DURATION: float = 0.075
const TRAIL_COUNT: int = 3

var _elapsed: float = 0.0
var _running: bool = false
var _launch_velocity: Vector2 = Vector2.ZERO
var _trail_samples: Array = []
var _next_trail_time: float = 0.0

onready var _wave: ColorRect = $Wave
onready var _arc_collision: CollisionPolygon2D = $Hitbox/ArcCollision


func shoot_ex(p_from: Node, _pos: Vector2, p_velocity: Vector2, p_rotation: float,
        p_weapon_stats: WeaponStats, damage_tracking_key: int, effects: Array,
        hitbox_args: Hitbox.HitboxArgs, knockback_direction: Vector2) -> void:
    var pos: Vector2 = p_from.global_position + Vector2.RIGHT.rotated(p_rotation) * 24.0
    .shoot_ex(p_from, pos, p_velocity, p_rotation, p_weapon_stats,
        damage_tracking_key, effects, hitbox_args, knockback_direction)


func shoot() -> void:
    .shoot()
    _elapsed = 0.0
    _running = true
    _launch_velocity = velocity
    _trail_samples.clear()
    for i in range(TRAIL_COUNT):
        _wave.material.set_shader_param("trail_params_%d" % i, Vector2.ZERO)
    _next_trail_time = 0.0
    _piercing = 9999
    _bounce = 0
    _wave.visible = true
    _animate_arc(0.0)


func _set_time_until_max_range() -> void:
    _time_until_max_range = DURATION


func _physics_process(delta: float) -> void:
    if not _running:
        return
    _elapsed += delta
    _animate_arc(min(_elapsed, DURATION))


func _animate_arc(animation_time: float) -> void:
    animation_time -= ANTICIPATION_DELAY * smoothstep(ANTICIPATION_WINDOW.x, ANTICIPATION_WINDOW.y, animation_time)
    animation_time += RELEASE_ADVANCE * smoothstep(RELEASE_WINDOW.x, RELEASE_WINDOW.y, animation_time)
    var progress: float = animation_time / ANIMATION_DURATION
    var closing: float = smoothstep(CLOSING_START, 1.0, progress)
    var expansion: float = smoothstep(EXPANSION_WINDOW.x, EXPANSION_WINDOW.y, progress)
    var half_angle: float = HALF_ANGLE * lerp(0.92 / 1.62, 1.0, expansion) * (1.0 - 0.82 * closing)
    var radius: float = lerp(154.0, 282.0, expansion) - 18.0 * smoothstep(0.23, 0.38, progress) + 8.0 * closing
    var thickness: float = lerp(5.0, 48.0, expansion) * (1.0 - 0.72 * closing)
    radius *= 1.10
    thickness *= 1.10
    var opacity: float = smoothstep(0.0, 0.06, progress) * (1.0 - smoothstep(0.94, 1.0, progress))
    _wave.material.set_shader_param("radius", radius)
    _wave.material.set_shader_param("thickness", thickness)
    _wave.material.set_shader_param("half_angle", half_angle)
    _wave.material.set_shader_param("progress", progress)
    _update_trail(progress, radius, thickness, half_angle)
    _wave.modulate.a = ProgressData.settings.projectile_opacity * opacity
    velocity = _launch_velocity * lerp(0.10, 0.90, expansion)

    var can_damage: bool = progress >= DAMAGE_WINDOW.x and progress < DAMAGE_WINDOW.y
    _hitbox.active = can_damage
    if can_damage:
        _update_arc_collision(radius, thickness, half_angle)
    _arc_collision.set_deferred("disabled", not can_damage)


func _update_arc_collision(radius: float, thickness: float, half_angle: float) -> void:
    var points := PoolVector2Array()
    for i in range(ARC_SEGMENTS + 1):
        var t: float = float(i) / ARC_SEGMENTS
        var angle: float = lerp(-half_angle, half_angle, t)
        points.append(Vector2.RIGHT.rotated(angle) * radius)
    for i in range(ARC_SEGMENTS, -1, -1):
        var t: float = float(i) / ARC_SEGMENTS
        var angle: float = lerp(-half_angle, half_angle, t)
        var width: float = 0.6 + thickness * pow(max(0.0, sin(t * PI)), 0.65)
        points.append(Vector2.RIGHT.rotated(angle) * (radius - width))
    _arc_collision.set_deferred("polygon", points)


func _update_trail(progress: float, radius: float, thickness: float, half_angle: float) -> void:
    while not _trail_samples.empty() and _elapsed - _trail_samples.back().time >= TRAIL_DURATION:
        _trail_samples.pop_back()
        _wave.material.set_shader_param("trail_params_%d" % _trail_samples.size(), Vector2.ZERO)
    if progress >= TRAIL_WINDOW.x and progress < TRAIL_WINDOW.y and _elapsed >= _next_trail_time:
        _trail_samples.push_front({"position": global_position, "time": _elapsed,
            "shape": Vector2(radius, half_angle),
            "thickness": thickness})
        if _trail_samples.size() > TRAIL_COUNT:
            _trail_samples.pop_back()
        _next_trail_time = _elapsed + TRAIL_INTERVAL
    for i in range(_trail_samples.size()):
        var sample: Dictionary = _trail_samples[i]
        var age: float = (_elapsed - sample.time) / TRAIL_DURATION
        var strength: float = smoothstep(0.0, 0.18, age) * (1.0 - smoothstep(0.18, 1.0, age))
        _wave.material.set_shader_param("trail_offset_%d" % i, (global_position - sample.position).rotated(-global_rotation))
        _wave.material.set_shader_param("trail_shape_%d" % i, sample.shape)
        _wave.material.set_shader_param("trail_params_%d" % i, Vector2(sample.thickness, strength))


func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void:
    _bounce = 0
    ._on_Hitbox_hit_something(thing_hit, damage_dealt)


func _return_to_pool() -> void:
    _running = false
    _trail_samples.clear()
    _wave.visible = false
    _arc_collision.set_deferred("disabled", true)
    ._return_to_pool()
