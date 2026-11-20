extends "res://entities/units/enemies/attack_behaviors/shooting_attack_behavior.gd"

# ══════════════════════════════════════════ Method ══════════════════════════════════════════ #
func fa_has_live_shooting_context(main: Main) -> bool:
    return is_instance_valid(_parent) and \
    !_parent.dead and \
    !_parent._pending_die and \
    _parent.is_inside_tree() and \
    !_parent.fa_control_blocks_attacks() and \
    is_instance_valid(main) and \
    !main._cleaning_up and \
    is_instance_valid(main._enemy_projectiles)
