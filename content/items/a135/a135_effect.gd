extends "res://mods-unpacked/YokoAndCave-Fantasy/extensions/effects/ranged_pet/ranged_pet_effect.gd"

const RIFLE_SHOTS: int = 7
const CHARGE_FRAMES: float = 30.0

export(Resource) var laser_weapon_stats


static func get_id() -> String:
    return "fantasy_a135_pet"


func get_args(player_index: int) -> Array:
    var rifle: RangedWeaponStats = WeaponService.init_ranged_pet_stats(weapon_stats, player_index)
    var laser: RangedWeaponStats = WeaponService.init_ranged_pet_stats(laser_weapon_stats, player_index)
    return [str(stepify(rifle.cooldown / float(Utils.TICKS_PER_SECOND), 0.01)), str(rifle.damage),
        WeaponService.get_scaling_stats_icon_text(rifle.scaling_stats), str(RIFLE_SHOTS),
        str(CHARGE_FRAMES / Utils.TICKS_PER_SECOND), str(laser.damage),
        WeaponService.get_scaling_stats_icon_text(laser.scaling_stats)]


func serialize() -> Dictionary:
    var serialized: Dictionary = .serialize()
    serialized.laser_weapon_stats = laser_weapon_stats.serialize()
    return serialized


func deserialize_and_merge(serialized: Dictionary) -> void:
    .deserialize_and_merge(serialized)
    var laser := RangedWeaponStats.new()
    laser.deserialize_and_merge(serialized.laser_weapon_stats)
    laser_weapon_stats = laser
