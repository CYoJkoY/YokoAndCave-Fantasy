extends PetEffect

export(float) var stun_duration: float = 1.0
export(float) var charge_duration: float = 2.0
export(float) var cooldown_duration: float = 5.0
export(float) var blow_radius: float = 260.0
export(float) var blow_distance_map_ratio: float = 0.5
export(float) var impact_damage_percent: float = 20.0
export(float) var boss_impact_damage_percent: float = 2.0

export(Array, Array) var stun_scaling_stats: Array = [["stat_elemental_damage", 0.02]]
export(Array, Array) var charge_scaling_stats: Array = [["stat_elemental_damage", 0.06]]
export(Array, Array) var cooldown_scaling_stats: Array = [["stat_elemental_damage", -0.03]]

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func duplicate(subresources: bool = false) -> Resource:
    var duplication = .duplicate(subresources)
    duplication.stun_scaling_stats = Utils.convert_to_hash_array(stun_scaling_stats)
    duplication.charge_scaling_stats = Utils.convert_to_hash_array(charge_scaling_stats)
    duplication.cooldown_scaling_stats = Utils.convert_to_hash_array(cooldown_scaling_stats)
    return duplication

func _generate_hashes() -> void:
    ._generate_hashes()
    stun_scaling_stats = Utils.convert_to_hash_array(stun_scaling_stats)
    charge_scaling_stats = Utils.convert_to_hash_array(charge_scaling_stats)
    cooldown_scaling_stats = Utils.convert_to_hash_array(cooldown_scaling_stats)

static func get_id() -> String:
    return "fantasy_pipi_cat"

func get_args(_player_index: int) -> Array:
    return [
        _get_percent_duration_text(get_charge_duration(_player_index), charge_duration, charge_scaling_stats),
        str(blow_radius),
        str(int(round(blow_distance_map_ratio * 100.0))),
        _get_percent_duration_text(get_cooldown_duration(_player_index), cooldown_duration, cooldown_scaling_stats),
        _get_duration_text(get_stun_duration(_player_index), stun_scaling_stats),
        str(int(round(impact_damage_percent))),
        str(int(round(boss_impact_damage_percent)))
    ]

func serialize() -> Dictionary:
    var serialized: Dictionary = .serialize()
    serialized.charge_duration = charge_duration
    serialized.cooldown_duration = cooldown_duration
    serialized.blow_radius = blow_radius
    serialized.blow_distance_map_ratio = blow_distance_map_ratio
    serialized.impact_damage_percent = impact_damage_percent
    serialized.boss_impact_damage_percent = boss_impact_damage_percent
    serialized.stun_duration = stun_duration
    serialized.stun_scaling_stats = stun_scaling_stats
    serialized.charge_scaling_stats = charge_scaling_stats
    serialized.cooldown_scaling_stats = cooldown_scaling_stats
    return serialized

func deserialize_and_merge(serialized: Dictionary) -> void:
    .deserialize_and_merge(serialized)
    charge_duration = serialized.charge_duration
    cooldown_duration = serialized.cooldown_duration
    blow_radius = serialized.blow_radius
    blow_distance_map_ratio = serialized.blow_distance_map_ratio
    impact_damage_percent = serialized.impact_damage_percent
    boss_impact_damage_percent = serialized.boss_impact_damage_percent
    stun_duration = serialized.stun_duration
    stun_scaling_stats = Utils.convert_to_hash_array(serialized.stun_scaling_stats)
    charge_scaling_stats = Utils.convert_to_hash_array(serialized.charge_scaling_stats)
    cooldown_scaling_stats = Utils.convert_to_hash_array(serialized.cooldown_scaling_stats)

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func get_stun_duration(player_index: int) -> float:
    return max(0.0, stun_duration + Utils.ncl_get_scaling_stats_num(stun_scaling_stats, player_index))

func get_charge_duration(player_index: int) -> float:
    var scaling: float = Utils.ncl_get_scaling_stats_num(charge_scaling_stats, player_index)
    return charge_duration * (1.0 + scaling / 100.0)

func get_cooldown_duration(player_index: int) -> float:
    var scaling: float = Utils.ncl_get_scaling_stats_num(cooldown_scaling_stats, player_index)
    return max(0.1, cooldown_duration * (1.0 + scaling / 100.0))

func _get_duration_text(duration: float, scaling_stats: Array) -> String:
    return "%.1f (%s)" % [duration, WeaponService.get_scaling_stats_icon_text(scaling_stats)]

func _get_percent_duration_text(duration: float, base_duration: float, scaling_stats: Array) -> String:
    var formula: String = "%s × (1" % str(base_duration)
    var icon_size: float = 15 * ProgressData.settings.font_size
    for stat in scaling_stats:
        var icon: Texture = ItemService.get_stat_small_icon(stat[0])
        var operator: String = " + " if stat[1] >= 0.0 else " - "
        formula += "%s%s%% × [img=%sx%s]%s[/img]" % [
            operator, str(abs(stat[1])), icon_size, icon_size, icon.resource_path
        ]
    return "%.1f (%s))" % [duration, formula]
