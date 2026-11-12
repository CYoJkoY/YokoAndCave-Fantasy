extends "res://weapons/melee/melee_weapon.gd"


func get_direction() -> float:
    if _shooting_behavior.phase != _shooting_behavior.Phase.IDLE:
        return _shooting_behavior.attack_angle
    return .get_direction()


func shoot() -> void:
    if _parent.dead or _parent.cleaning_up:
        _shooting_behavior.cancel_attack()
        return
    update_sprite_flipv()
    .shoot()


func _physics_process(delta: float) -> void:
    if _parent.dead or _parent.cleaning_up:
        _shooting_behavior.cancel_attack()
        _stop_swing_visuals()
        set_process(false)
        set_physics_process(false)
        return
    _shooting_behavior.advance(delta)


func enable_hitbox() -> void:
    _hitbox.active = true
    .enable_hitbox()


func disable_hitbox() -> void:
    _hitbox.active = false
    .disable_hitbox()


func _stop_swing_visuals() -> void:
    pass
