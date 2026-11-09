extends Effect

const CONFIG = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/effects/autumn_fruit/autumn_fruit_config.tres")

static func get_id() -> String:
    return "fantasy_autumn_fruit"

func get_text(player_index: int, colored: bool = true) -> String:
    var signs: Array = [Sign.NEUTRAL, Sign.POSITIVE, Sign.POSITIVE, Sign.POSITIVE, Sign.NEUTRAL, Sign.NEUTRAL]
    var args: Array = get_args(player_index)
    args.append(Utils.get_scaling_stat_icon_text(Keys.stat_luck_hash, CONFIG.bonus_chance, false) if colored else str(CONFIG.bonus_chance * 100.0) + "% " + tr("STAT_LUCK"))
    args.append(Utils.get_scaling_stat_icon_text(Keys.stat_luck_hash, CONFIG.materials / 100.0, false) if colored else str(CONFIG.materials) + "% " + tr("STAT_LUCK"))
    return Text.text(text_key, args, signs if colored else [])

func get_args(player_index: int) -> Array:
    var luck: float = 0.0
    if player_index >= 0 and player_index != RunData.DUMMY_PLAYER_INDEX:
        luck = Utils.get_stat(Keys.stat_luck_hash, player_index)
    return [str(CONFIG.interval), str(CONFIG.materials), str(stepify(CONFIG.get_bonus_chance(luck) * 100.0, 0.1)), str(CONFIG.get_bonus_materials(luck))]
