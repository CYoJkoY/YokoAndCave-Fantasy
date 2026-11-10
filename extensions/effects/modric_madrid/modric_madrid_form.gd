extends Resource

const DESCRIPTION = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/effect_description_service.gd")

export(String) var name_key
export(Color) var color = Color.white
export(Array, Resource) var bonuses = []

func get_bonus_text(player_index: int, colored: bool) -> String:
    return DESCRIPTION.get_bonus_text(bonuses, player_index, colored)

func serialize() -> Dictionary:
    var serialized: Dictionary = {"name_key": name_key, "color": color.to_html(), "bonuses": []}
    for bonus in bonuses:
        serialized.bonuses.append(bonus.serialize())
    return serialized

func deserialize_and_merge(serialized: Dictionary) -> void:
    name_key = serialized.name_key
    color = Color(serialized.color)
    bonuses = []
    for serialized_bonus in serialized.bonuses:
        var bonus: Effect = Effect.new()
        bonus.deserialize_and_merge(serialized_bonus)
        bonuses.append(bonus)
