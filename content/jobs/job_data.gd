extends ItemParentData

enum Stage {S1, S2}

const UNIVERSAL = "job_fantasy_universal"
const WAYS = {
    "job_fantasy_elemental": {"label": "JOB_ELEMENTAL", "color": "78DFFF"},
    "job_fantasy_engineering": {"label": "JOB_ENGINEERING", "color": "FFA854"},
    "job_fantasy_luck": {"label": "JOB_LUCK", "color": "A5E875"},
    "job_fantasy_melee": {"label": "JOB_MELEE", "color": "FF7970"},
    "job_fantasy_ranged": {"label": "JOB_RANGED", "color": "73ABFF"},
    "job_fantasy_holy": {"label": "JOB_HOLY", "color": "FFE078"},
    "job_fantasy_curse": {"label": "JOB_CURSE", "color": "D695FF"},
    UNIVERSAL: {"label": "JOB_UNIVERSAL", "color": "E6DCC9"},
}

export(Stage) var stage = Stage.S1
export(String) var way_id = ""
export(String) var required_item_set = ""

func get_way_color() -> Color:
    return Color(WAYS[way_id].color)

func get_way_text() -> String:
    return TranslationServer.translate(WAYS[way_id].label).format(["I" if stage == Stage.S1 else "II"])

func create_for_player() -> Resource:
    var selected = .duplicate()
    selected.effects = []
    for effect in effects:
        var copy: Effect = effect.duplicate()
        copy.custom_args = effect.custom_args.duplicate()
        selected.effects.append(copy)
    return selected
