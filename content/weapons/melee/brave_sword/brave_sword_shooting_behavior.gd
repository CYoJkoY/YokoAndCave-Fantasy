extends "res://mods-unpacked/YokoAndCave-Fantasy/content/weapons/melee/shared/phased_sweep_shooting_behavior.gd"

const HALF_ANGLE: float = PI * 0.75

var _radius: float = 0.0
var _side: float = 1.0
var _previous_angle: float = 0.0
var _released: bool = false


func shoot(distance: float) -> void:
    shooting_data = MeleeShootingData.new(_parent.current_stats, _parent.player_index)
    var reach: float = min(_parent.current_stats.max_range, max(MIN_SWEEP_DISTANCE, distance))
    shooting_data.update_atk_duration(reach)
    var duration: float = shooting_data.get_shooting_total_duration()
    var step: float = 1.0 / Engine.iterations_per_second
    _duration = max(step * 2.0, duration * 0.24)
    _sweep_duration = max(step * 6.0, duration * 0.44)
    _recover_duration = max(step * 2.0, duration * 0.32)
    _radius = max(0.0, reach - _parent.blade_reach)
    _side = -1.0 if _parent.sprite.flip_v else 1.0
    _previous_angle = -_side * HALF_ANGLE
    _released = false
    _start_attack()
    _parent.prepare_swing(_side, _radius + _parent.blade_reach)


func _update_pose(t: float) -> void:
    var eased: float = smoothstep(0.0, 1.0, t)
    if phase == Phase.WINDUP:
        var angle: float = -_side * HALF_ANGLE
        _parent.sprite.position = _rest + Vector2.RIGHT.rotated(angle) * _radius * eased
        _parent.sprite.rotation = angle * eased
        _parent.set_charge(eased)
    elif phase == Phase.SWEEP:
        var angle: float = _side * lerp(-HALF_ANGLE, HALF_ANGLE, eased)
        _parent.sprite.position = _rest + Vector2.RIGHT.rotated(angle) * _radius
        _parent.sprite.rotation = angle
        _parent.update_swept_hitbox(_previous_angle, angle, _radius)
        _previous_angle = angle
        _parent.update_swing(eased)
        if not _released and eased >= 0.5:
            _released = true
            _parent.release_holy_burst()
    else:
        var angle: float = _side * HALF_ANGLE
        var settle: float = sin(t * PI) * pow(1.0 - t, 2.0) * 0.30
        _parent.sprite.rotation = angle * (1.0 - eased) + _side * settle
        _parent.sprite.position = _rest + Vector2.RIGHT.rotated(_parent.sprite.rotation) * _radius * (1.0 - eased)
        _parent.set_charge((1.0 - eased) * 0.45)


func _on_sweep_started() -> void:
    SoundManager.play(Utils.get_rand_element(_parent.current_stats.shooting_sounds), _parent.current_stats.sound_db_mod, 0.08)


func _on_sweep_finished() -> void:
    _parent.end_swing()


func cancel_attack() -> void:
    if phase == Phase.SWEEP:
        _parent.end_swing()
    .cancel_attack()
