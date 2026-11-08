extends "res://entities/units/enemies/attack_behaviors/shooting_attack_behavior.gd"

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func reset() -> void:
    # Evolution resets attacks after boost() calculates damage. Reset timing, not stats.
    # Pooled enemies recalculate damage in init_current_stats() after this reset.
    var damage_before_reset: int = projectile_damage
    .reset()
    projectile_damage = damage_before_reset
