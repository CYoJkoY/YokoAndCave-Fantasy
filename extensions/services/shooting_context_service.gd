extends Reference


static func has_live_context(behavior: ShootingAttackBehavior, main: Main) -> bool:
    var parent = behavior._parent
    return is_instance_valid(parent) \
        and not parent.dead \
        and not parent._pending_die \
        and parent.is_inside_tree() \
        and not parent.fa_control_blocks_attacks() \
        and is_instance_valid(main) \
        and not main._cleaning_up \
        and is_instance_valid(main._enemy_projectiles)
