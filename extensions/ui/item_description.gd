extends "res://ui/menus/shop/item_description.gd"

const FANTASY_DESCRIPTION_VISUALS = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/ui/gradient/visuals.gd")
const FANTASY_UNIQUE_RULES = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/unique_weapon_service.gd")
const FANTASY_JOB_DATA = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/jobs/job_data.gd")

func set_item(item_data: ItemParentData, player_index: int, item_count: int = 1) -> void:
    FANTASY_DESCRIPTION_VISUALS.clear(_name)
    FANTASY_DESCRIPTION_VISUALS.clear(icon_panel)
    .set_item(item_data, player_index, item_count)
    if silhouette_locked_items and item_data._is_silhouette_in_codex(): return
    if item_data is FANTASY_JOB_DATA:
        _category.text = Utils.fa_get_job_category_text(item_data)
    var gradient: Gradient = item_data.get("name_gradient")
    var unique: bool = FANTASY_UNIQUE_RULES.is_unique(item_data)
    if gradient == null and !unique: return
    _name.text = tr(item_data.name)
    _name.modulate = Color.white
    if gradient == null:
        FANTASY_DESCRIPTION_VISUALS.apply(_name)
    else:
        FANTASY_DESCRIPTION_VISUALS.apply(_name, false, gradient.get_color(0), gradient.get_color(1))
    if unique: FANTASY_DESCRIPTION_VISUALS.apply(icon_panel, true)

func set_custom_data(name: String, icon: Resource) -> void:
    FANTASY_DESCRIPTION_VISUALS.clear(_name)
    FANTASY_DESCRIPTION_VISUALS.clear(icon_panel)
    .set_custom_data(name, icon)
