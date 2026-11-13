extends NullEffect

var kills: int = 0

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
static func get_id() -> String:
    return "fantasy_change_weapon_every_killed_enemies"

func duplicate(subresources := false) -> Resource:
    var duplication = .duplicate(subresources)
    duplication.kills = kills
    return duplication

func serialize() -> Dictionary:
    var serialized: Dictionary = .serialize()
    serialized.kills = kills
    return serialized

func deserialize_and_merge(serialized: Dictionary) -> void:
    .deserialize_and_merge(serialized)
    kills = int(serialized.get("kills", 0))

func record_kill() -> bool:
    kills += 1
    return kills >= value

func get_text(player_index: int, colored: bool = true) -> String:
    var text: String = .get_text(player_index, colored)
    if player_index == RunData.DUMMY_PLAYER_INDEX:
        return text
    var progress: String = tr("FANTASY_WEAPON_UPGRADE_PROGRESS").format([str(kills), str(value)])
    return text + "\n" + ("[color=%s]%s[/color]" % [Utils.SECONDARY_FONT_COLOR_HTML, progress] if colored else progress)

func get_args(_player_index: int) -> Array:
    var str_value: String = "[color=#%s]%s[/color]" % [ProgressData.settings.color_positive, str(value)]
    var weapon_name = Utils.ncl_get_gear_name_from_id(key_hash)

    return [str_value, weapon_name]
