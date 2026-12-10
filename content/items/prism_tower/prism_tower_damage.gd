extends Reference

static func apply(
    target: Unit,
    source: Node,
    damage: int,
    color: Color,
    effect_scale: float,
    tracking_key_hash: int
) -> void:
    if !is_instance_valid(target) or target.dead or target._pending_die:
        return
    if !is_instance_valid(source):
        return

    var hitbox: Hitbox = Hitbox.new()
    hitbox.from = source
    hitbox.damage = int(max(1, damage))
    hitbox.effect_scale = effect_scale
    hitbox.damage_tracking_key_hash = tracking_key_hash
    hitbox.active = true
    hitbox.set_meta("fantasy_damage_color", color)
    target.hurt_area_entered_deferred(hitbox)
    hitbox.free()
