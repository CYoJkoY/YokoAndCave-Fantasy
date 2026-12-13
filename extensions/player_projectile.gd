extends "res://projectiles/player_projectile.gd"

func bounce(thing_hit: Node) -> void:
    var owner_index: int = _get_player_index()
    if !Utils.fa_has_tree_immunity(owner_index):
        .bounce(thing_hit)
        return

    var target: Enemy = Utils.fa_get_random_enemy(owner_index, thing_hit._entity_spawner_ref.enemies, _hitbox.ignored_objects)
    var direction: float = (target.global_position - global_position).angle() if target != null else rand_range(-PI, PI)
    _bounce -= 1
    velocity = Vector2.RIGHT.rotated(direction) * velocity.length()
    rotation = velocity.angle()
    _max_range = INFINITE_RANGE
    _set_time_until_max_range()
    set_knockback_vector(Vector2.ZERO, 0.0, 0.0)
    if _hitbox.damage > 0:
        _hitbox.damage = max(1, _hitbox.damage - (_hitbox.damage * _weapon_stats.bounce_dmg_reduction))
