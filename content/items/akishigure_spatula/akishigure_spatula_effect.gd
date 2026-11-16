extends Effect

export(Array, int) var chances = []
export(Array, int) var materials = []

const RESULT_NAMES: Array = [
    "FANTASY_SPATULA_GREAT_SUCCESS", "FANTASY_SPATULA_SUCCESS",
    "FANTASY_SPATULA_FAILURE", "FANTASY_SPATULA_DISASTER",
]

static func get_id() -> String:
    return "fantasy_akishigure_spatula"

func apply(player_index: int) -> void:
    assert(chances.size() == RESULT_NAMES.size() and materials.size() == chances.size())
    var total: int = 0
    for chance in chances:
        assert(chance >= 0)
        total += int(chance)
    assert(total == 100)
    RunData.get_player_effects(player_index)[custom_key_hash].append([key_hash, chances.duplicate(), materials.duplicate()])

func unapply(player_index: int) -> void:
    RunData.get_player_effects(player_index)[custom_key_hash].erase([key_hash, chances, materials])

static func roll_materials(outcome_chances: Array, outcome_materials: Array) -> int:
    var roll: int = Utils.randi_range(1, 100)
    for i in range(outcome_chances.size()):
        roll -= int(outcome_chances[i])
        if roll <= 0:
            return int(outcome_materials[i])
    return 0

func get_text(player_index: int, colored: bool = true) -> String:
    var args: Array = get_args(player_index)
    if colored:
        var colors: Array = [
            "F5D35E", ProgressData.settings.color_positive,
            "F0A050", ProgressData.settings.color_negative,
        ]
        for i in range(RESULT_NAMES.size()):
            for offset in range(3):
                var arg_index: int = i * 3 + 1 + offset
                args[arg_index] = "[color=#%s]%s[/color]" % [colors[i], args[arg_index]]
    return Text.text(text_key, args)

func get_args(_player_index: int) -> Array:
    var args: Array = [tr(key.to_upper())]
    for i in range(RESULT_NAMES.size()):
        args.append(tr(RESULT_NAMES[i]))
        args.append(Text.get_value(str(int(chances[i])), false, true))
        args.append(Text.get_value(str(int(materials[i])), true, false))
    return args

func serialize() -> Dictionary:
    var serialized: Dictionary = .serialize()
    serialized.chances = chances.duplicate()
    serialized.materials = materials.duplicate()
    return serialized

func deserialize_and_merge(serialized: Dictionary) -> void:
    .deserialize_and_merge(serialized)
    chances = serialized.chances.duplicate()
    materials = serialized.materials.duplicate()
