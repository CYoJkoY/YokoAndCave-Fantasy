extends "res://weapons/melee/melee_weapon.gd"


func _fantasy_configure_melee_projectile_stats(proj_stats: RangedWeaponStats) -> void:
    proj_stats.nb_projectiles = 1
    proj_stats.projectile_spread = 0.0
