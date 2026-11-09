extends Effect

const CONFIG = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/effects/lyd_wig/lyd_wig_config.tres")
const DESCRIPTION = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/effect_description_service.gd")

static func get_id() -> String:
    return "fantasy_lyd_wig"

func get_text(player_index: int, colored: bool = true) -> String:
    var bonuses: String = DESCRIPTION.get_bonus_text(CONFIG.wave_bonuses, player_index, colored)
    var tier: String = tr(["TIER_I", "TIER_II", "TIER_III", "TIER_IV"][CONFIG.recharge_tier])
    if colored:
        tier = "[color=#%s]%s[/color]" % [ItemService.get_color_from_tier(CONFIG.recharge_tier).to_html(false), tier]
    return Text.text(text_key, [bonuses, tier])
