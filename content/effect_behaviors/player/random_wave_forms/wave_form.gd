extends Resource

const DESCRIPTION = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/effect_description_service.gd")

export(String) var name_key
export(Color) var color = Color.white
export(Array, Resource) var bonuses = []

func get_bonus_text(player_index: int, colored: bool) -> String:
    return DESCRIPTION.get_bonus_text(bonuses, player_index, colored)
