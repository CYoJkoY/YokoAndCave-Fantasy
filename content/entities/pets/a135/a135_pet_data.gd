extends "res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/fantasy_pet_data.gd"

const A135_EFFECT = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/a135/a135_effect.gd")


func get_fantasy_behaviour_args() -> Array:
    return [str(A135_EFFECT.RIFLE_SHOTS), str(A135_EFFECT.CHARGE_FRAMES / Utils.TICKS_PER_SECOND)]
