extends Reference

static func get_bonus_text(bonuses: Array, player_index: int, colored: bool) -> String:
    var parts: PoolStringArray = []
    for bonus in bonuses:
        var text: String = bonus.get_text(player_index, colored)
        if colored and ProgressData.settings.effects_icons_in_description:
            var icon: Texture = bonus.get_icon(player_index)
            var size: float = 18 * ProgressData.settings.font_size
            text = "[img=%sx%s]%s[/img] %s" % [size, size, icon.resource_path, text]
        parts.append(text)
    return parts.join(", ")
