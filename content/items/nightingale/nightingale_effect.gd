extends "res://mods-unpacked/YokoAndCave-Fantasy/extensions/effects/ranged_pet/ranged_pet_effect.gd"

export(Resource) var dash_weapon_stats


static func get_id() -> String:
    return "fantasy_nightingale_pet"


func get_args(player_index: int) -> Array:
    var heal_args := WeaponServiceInitStatsArgs.new()
    var heal_stats: RangedWeaponStats = WeaponService.init_ranged_pet_stats(weapon_stats, player_index, false, heal_args)
    var heal_scaling_text: String = WeaponService.get_scaling_stats_icon_text(heal_stats.scaling_stats)
    var heal_cooldown_text: String = str(stepify(heal_stats.cooldown / float(Utils.TICKS_PER_SECOND), 0.01))

    var dash_args := WeaponServiceInitStatsArgs.new()
    var dash_stats: MeleeWeaponStats = WeaponService.init_melee_pet_stats(dash_weapon_stats, player_index, dash_args)
    var dash_scaling_text: String = WeaponService.get_scaling_stats_icon_text(dash_stats.scaling_stats)
    var dash_cooldown_text: String = str(stepify(dash_stats.cooldown / float(Utils.TICKS_PER_SECOND), 0.01))

    return [
        heal_cooldown_text,
        str(heal_stats.max_range),
        str(heal_stats.damage),
        heal_scaling_text,
        dash_cooldown_text,
        str(dash_stats.damage),
        dash_scaling_text,
    ]


func serialize() -> Dictionary:
    var serialized: Dictionary = .serialize()
    serialized.dash_weapon_stats = dash_weapon_stats.serialize()
    return serialized


func deserialize_and_merge(serialized: Dictionary) -> void:
    .deserialize_and_merge(serialized)
    var dash := MeleeWeaponStats.new()
    dash.deserialize_and_merge(serialized.dash_weapon_stats)
    dash_weapon_stats = dash
