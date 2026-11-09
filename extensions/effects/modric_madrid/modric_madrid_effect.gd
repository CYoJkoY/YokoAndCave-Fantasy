extends Effect

const CONFIG = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/modric_madrid/modric_madrid_forms.tres")

static func get_id() -> String:
    return "fantasy_modric_madrid"

func get_text(player_index: int, colored: bool = true) -> String:
    var lines: PoolStringArray = [Text.text(text_key, [str(CONFIG.chance * 100.0)], [] if !colored else [Sign.POSITIVE])]
    for form in CONFIG.forms:
        var title: String = tr(form.name_key)
        if colored:
            title = "[color=#%s]%s[/color]" % [form.color.to_html(false), title]
        lines.append(Text.text("EFFECT_FANTASY_WAVE_FORM", [title, form.get_bonus_text(player_index, colored)]))
    return lines.join("\n")
