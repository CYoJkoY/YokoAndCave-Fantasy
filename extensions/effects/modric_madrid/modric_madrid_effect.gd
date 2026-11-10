extends Effect

const FORM = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/effects/modric_madrid/modric_madrid_form.gd")

export(Array, Resource) var forms = []

static func get_id() -> String:
    return "fantasy_modric_madrid"

func get_text(player_index: int, colored: bool = true) -> String:
    var lines: PoolStringArray = [Text.text(text_key, [str(value)], [] if !colored else [Sign.POSITIVE])]
    for form in forms:
        var title: String = tr(form.name_key)
        if colored:
            title = "[color=#%s]%s[/color]" % [form.color.to_html(false), title]
        lines.append(Text.text("EFFECT_FANTASY_WAVE_FORM", [title, form.get_bonus_text(player_index, colored)]))
    return lines.join("\n")

func serialize() -> Dictionary:
    var serialized: Dictionary = .serialize()
    serialized.forms = []
    for form in forms:
        serialized.forms.append(form.serialize())
    return serialized

func deserialize_and_merge(serialized: Dictionary) -> void:
    .deserialize_and_merge(serialized)
    forms = []
    for serialized_form in serialized.forms:
        var form = FORM.new()
        form.deserialize_and_merge(serialized_form)
        forms.append(form)
