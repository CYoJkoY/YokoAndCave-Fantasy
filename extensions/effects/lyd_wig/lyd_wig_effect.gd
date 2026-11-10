extends Effect

const DESCRIPTION = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/effect_description_service.gd")

export(int) var recharge_tier = Tier.LEGENDARY
export(Array, Resource) var wave_bonuses = []
export(int) var uses_spent = 0

static func get_id() -> String:
    return "fantasy_lyd_wig"

func get_text(player_index: int, colored: bool = true) -> String:
    var bonuses: String = DESCRIPTION.get_bonus_text(wave_bonuses, player_index, colored)
    var tier: String = tr(["TIER_I", "TIER_II", "TIER_III", "TIER_IV"][recharge_tier])
    if colored:
        tier = "[color=#%s]%s[/color]" % [ItemService.get_color_from_tier(recharge_tier).to_html(false), tier]
    return Text.text(text_key, [bonuses, tier, str(value - uses_spent), str(value)])

func serialize() -> Dictionary:
    var serialized: Dictionary = .serialize()
    serialized.recharge_tier = recharge_tier
    serialized.uses_spent = uses_spent
    serialized.wave_bonuses = []
    for bonus in wave_bonuses:
        serialized.wave_bonuses.append(bonus.serialize())
    return serialized

func deserialize_and_merge(serialized: Dictionary) -> void:
    .deserialize_and_merge(serialized)
    recharge_tier = int(serialized.recharge_tier)
    uses_spent = int(serialized.uses_spent)
    wave_bonuses = []
    for serialized_bonus in serialized.wave_bonuses:
        var bonus: Effect = Effect.new()
        bonus.deserialize_and_merge(serialized_bonus)
        wave_bonuses.append(bonus)
