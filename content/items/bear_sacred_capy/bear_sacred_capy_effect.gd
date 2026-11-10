extends StructureEffect

const RULES = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/bear_sacred_capy/bear_sacred_capy_rules.gd")

export(Resource) var healing_stats
export(int) var blessing_amount = 1

static func get_id() -> String:
    return "fantasy_bear_sacred_capy"

func _has_player(player_index: int) -> bool:
    return player_index >= 0 and player_index != RunData.DUMMY_PLAYER_INDEX

func get_radius(kind: int, player_index: int) -> float:
    var radius: float = stats.max_range if kind == RULES.Kind.IMPACT else healing_stats.max_range
    if _has_player(player_index):
        radius += Utils.get_stat(Keys.structure_range_hash, player_index)
    return max(WeaponService.MIN_RANGE, radius)

func get_interval(kind: int, player_index: int) -> float:
    if kind == RULES.Kind.IMPACT: return RULES.DROP_DELAY
    var cooldown: int = healing_stats.cooldown if kind == RULES.Kind.HEAL else int(RULES.HOLY_INTERVAL * Utils.TICKS_PER_SECOND)
    if _has_player(player_index):
        cooldown = WeaponService.apply_structure_attack_speed_effects(cooldown, player_index)
    return cooldown / float(Utils.TICKS_PER_SECOND)

func get_impact_stats(player_index: int) -> RangedWeaponStats:
    if !_has_player(player_index): return stats
    # Apply Fantasy's extra structure scaling before native damage calculation.
    var base: WeaponStats = stats.duplicate()
    base.scaling_stats = WeaponService._fantasy_apply_structure_scaling_stat_effects(Utils.convert_to_hash_array(base.scaling_stats), player_index)
    _init_stats_args_structure.effects = effects
    var result: RangedWeaponStats = WeaponService.init_base_stats(base, player_index, _init_stats_args_structure, true)
    result.max_range = get_radius(RULES.Kind.IMPACT, player_index)
    return result

func get_healing_amount(player_index: int) -> int:
    if !_has_player(player_index): return healing_stats.damage
    var amount: float = healing_stats.damage
    for stat in Utils.convert_to_hash_array(healing_stats.scaling_stats):
        amount += max(0.0, Utils.get_stat(stat[0], player_index)) * stat[1]
    return int(max(1.0, floor(amount)))

func get_args(player_index: int) -> Array:
    return _get_args(RULES.Kind.IMPACT, player_index, false)

func get_text(player_index: int, colored: bool = true) -> String:
    var lines: Array = []
    var text_keys: Array = [text_key, "EFFECT_FANTASY_CAPY_HEALING", "EFFECT_FANTASY_CAPY_BLESSING"]
    for kind in [RULES.Kind.IMPACT, RULES.Kind.HEAL, RULES.Kind.HOLY]:
        var signs: Array = [Sign.NEUTRAL, Sign.POSITIVE, Sign.NEUTRAL, Sign.POSITIVE, Sign.NEUTRAL] if kind == RULES.Kind.HOLY and colored else []
        lines.append(Text.text(text_keys[kind], _get_args(kind, player_index, colored), signs))
    return PoolStringArray(lines).join("\n")

func _get_args(kind: int, player_index: int, colored: bool) -> Array:
    var amount: int = blessing_amount
    var scaling: Array = []
    var base_amount: int = blessing_amount
    if kind == RULES.Kind.IMPACT:
        var impact: WeaponStats = get_impact_stats(player_index)
        amount = impact.damage
        base_amount = stats.damage
        scaling = Utils.convert_to_hash_array(impact.scaling_stats)
    elif kind == RULES.Kind.HEAL:
        amount = get_healing_amount(player_index)
        base_amount = healing_stats.damage
        scaling = Utils.convert_to_hash_array(healing_stats.scaling_stats)
    var amount_text: String = _format_value(amount, base_amount, colored) if !scaling.empty() else str(amount)
    if !scaling.empty():
        if colored:
            amount_text += "(" + WeaponService.get_scaling_stats_icon_text(scaling) + ")"
        else:
            var parts: Array = []
            for stat in scaling:
                var percent: String = str(round(stat[1] * 100.0))
                parts.append("%s%s%% %s" % [Text.get_operator(percent), percent, get_scaling_stats_text_tool([stat])])
            amount_text += "(" + PoolStringArray(parts).join(" ") + ")"
    var name_keys: Array = ["EFFECT_FANTASY_CAPY_IMPACT_NAME", "EFFECT_FANTASY_CAPY_HEALING_NAME", "EFFECT_FANTASY_CAPY_BLESSING_NAME"]
    var wave_name: String = tr(name_keys[kind])
    if colored:
        wave_name = "[color=#%s]%s[/color]" % [RULES.COLORS[kind].to_html(false), wave_name]
    var args: Array = [
        _format_value(stepify(get_interval(kind, player_index), 0.01), get_interval(kind, -1), colored, true),
        amount_text,
        _format_value(get_radius(kind, player_index), get_radius(kind, -1), colored),
        tr("STAT_FANTASY_HOLY"),
        wave_name,
    ]
    return args

func _format_value(amount: float, base: float, colored: bool, reverse: bool = false) -> String:
    if !colored: return str(amount)
    return "[color=%s]%s[/color]" % [Utils.ncl_get_signed_col(amount, base, reverse), amount]

func serialize() -> Dictionary:
    var serialized: Dictionary = .serialize()
    serialized.healing_stats = healing_stats.serialize()
    serialized.blessing_amount = blessing_amount
    return serialized

func deserialize_and_merge(serialized: Dictionary) -> void:
    .deserialize_and_merge(serialized)
    healing_stats = RangedWeaponStats.new()
    healing_stats.deserialize_and_merge(serialized.healing_stats)
    blessing_amount = serialized.blessing_amount as int
