extends PlayerProjectile

const BASE_SPRITE_SCALE: Vector2 = Vector2(0.54, 0.54)
const EXTRA_FLIGHT_DISTANCE: float = 50.0
const FADE_OUT_WINDOW: float = 0.06

var _active: bool = false
var _age: float = 0.0
var _flutter_phase: float = 0.0


func shoot() -> void:
    .shoot()
    _active = true
    _age = 0.0
    _flutter_phase = rand_range(0.0, TAU)
    _sprite.scale = BASE_SPRITE_SCALE * Vector2(1.24, 0.78)
    _sprite.rotation = 0.0


func _set_time_until_max_range() -> void:
    ._set_time_until_max_range()
    _time_until_max_range += EXTRA_FLIGHT_DISTANCE / _weapon_stats.projectile_speed


func _physics_process(delta: float) -> void:
    if not _active or not is_inside_tree() or not _hitbox.active:
        return

    _age += delta

    var pop_t: float = clamp(_age / 0.07, 0.0, 1.0)
    var pop_ease: float = 1.0 - pow(1.0 - pop_t, 2.0)
    _sprite.scale = Vector2(
        lerp(BASE_SPRITE_SCALE.x * 1.24, BASE_SPRITE_SCALE.x, pop_ease),
        lerp(BASE_SPRITE_SCALE.y * 0.78, BASE_SPRITE_SCALE.y, pop_ease)
    )

    var flutter_amp: float = lerp(0.055, 0.022, clamp(_age / 0.28, 0.0, 1.0))
    _sprite.rotation = sin(_age * 36.0 + _flutter_phase) * flutter_amp

    var base_opacity: float = ProgressData.settings.projectile_opacity
    if _time_until_max_range < FADE_OUT_WINDOW:
        var fade: float = clamp(_time_until_max_range / FADE_OUT_WINDOW, 0.0, 1.0)
        _sprite.modulate.a = base_opacity * fade
    else:
        _sprite.modulate.a = base_opacity


func _return_to_pool() -> void:
    _active = false
    if _sprite != null:
        _sprite.scale = BASE_SPRITE_SCALE
        _sprite.rotation = 0.0
    ._return_to_pool()
