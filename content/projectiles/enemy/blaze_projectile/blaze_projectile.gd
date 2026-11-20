extends "res://mods-unpacked/YokoAndCave-Fantasy/content/projectiles/enemy/enemy_projectile_limit_time.gd"

var _wave_amplitude := Vector2.ZERO
var _wave_frequency := 0.0
var _wave_phase := 0.0
var _previous_wave_offset := 0.0

func shoot() -> void:
    # Straight and waving shots share the same projectile pool.
    _wave_amplitude = Vector2.ZERO
    _wave_phase = 0.0
    _previous_wave_offset = 0.0
    .shoot()

func set_wave_motion(amplitude: float, frequency: float) -> void:
    _wave_amplitude = velocity.normalized().rotated(PI / 2.0) * amplitude
    _wave_frequency = frequency * TAU

func _physics_process(delta: float) -> void:
    if _wave_amplitude == Vector2.ZERO or !_hitbox.active: return
    _wave_phase += delta * _get_time_factor() * _wave_frequency
    var offset := sin(_wave_phase)
    position += _wave_amplitude * (offset - _previous_wave_offset)
    _previous_wave_offset = offset
