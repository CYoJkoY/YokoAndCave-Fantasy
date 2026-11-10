extends Effect

export(float) var interval
export(int) var materials
export(float, 0.0, 1.0) var fruit_chance
export(float) var fruit_chance_scaling
export(float, 0.0, 1.0) var materials_chance
export(float) var materials_chance_scaling
export(int) var bonus_materials
export(float) var bonus_materials_scaling

static func get_id() -> String:
    return "fantasy_autumn_fruit"

func get_text(player_index: int, colored: bool = true) -> String:
    var signs: Array = [Sign.NEUTRAL, Sign.POSITIVE, Sign.POSITIVE, Sign.POSITIVE, Sign.POSITIVE, Sign.NEUTRAL, Sign.NEUTRAL, Sign.NEUTRAL]
    var args: Array = get_args(player_index)
    for scaling in [fruit_chance_scaling, bonus_materials_scaling, materials_chance_scaling]:
        args.append(Utils.get_scaling_stat_icon_text(Keys.stat_luck_hash, scaling) if colored else "+" + str(round(scaling * 100.0)) + "% " + tr("STAT_LUCK"))
    return Text.text(text_key, args, signs if colored else [])

func get_args(player_index: int) -> Array:
    var luck: float = 0.0
    if player_index >= 0 and player_index != RunData.DUMMY_PLAYER_INDEX:
        luck = Utils.get_stat(Keys.stat_luck_hash, player_index)
    return [
        str(interval), str(materials),
        str(stepify(get_bonus_chance(fruit_chance, fruit_chance_scaling, luck) * 100.0, 0.1)),
        str(get_bonus_materials(luck)),
        str(stepify(get_bonus_chance(materials_chance, materials_chance_scaling, luck) * 100.0, 0.1)),
    ]

func get_bonus_chance(base_chance: float, scaling: float, luck: float) -> float:
    return clamp(base_chance + luck * scaling / 100.0, 0.0, 1.0)

func get_bonus_materials(luck: float) -> int:
    return int(max(0, floor(bonus_materials + luck * bonus_materials_scaling)))

func serialize() -> Dictionary:
    var serialized: Dictionary = .serialize()
    serialized.interval = interval
    serialized.materials = materials
    serialized.fruit_chance = fruit_chance
    serialized.fruit_chance_scaling = fruit_chance_scaling
    serialized.materials_chance = materials_chance
    serialized.materials_chance_scaling = materials_chance_scaling
    serialized.bonus_materials = bonus_materials
    serialized.bonus_materials_scaling = bonus_materials_scaling
    return serialized

func deserialize_and_merge(serialized: Dictionary) -> void:
    .deserialize_and_merge(serialized)
    interval = serialized.interval
    materials = int(serialized.materials)
    fruit_chance = serialized.fruit_chance
    fruit_chance_scaling = serialized.fruit_chance_scaling
    materials_chance = serialized.materials_chance
    materials_chance_scaling = serialized.materials_chance_scaling
    bonus_materials = int(serialized.bonus_materials)
    bonus_materials_scaling = serialized.bonus_materials_scaling
