extends "res://ui/menus/shop/item_description.gd"

const FANTASY_DESCRIPTION_VISUALS = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/ui/gradient/visuals.gd")
const FANTASY_UNIQUE_RULES = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/unique_weapon_service.gd")
const FANTASY_JOB_DATA = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/jobs/job_data.gd")

func set_item(item_data: ItemParentData, player_index: int, item_count: int = 1) -> void:
    FANTASY_DESCRIPTION_VISUALS.clear(_name)
    FANTASY_DESCRIPTION_VISUALS.clear(icon_panel)
    if item_data is FANTASY_JOB_DATA:
        _fantasy_set_job(item_data, player_index)
        return
    if item is FANTASY_JOB_DATA: _category.modulate = Color.white
    .set_item(item_data, player_index, item_count)
    if silhouette_locked_items and item_data._is_silhouette_in_codex(): return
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
    if item is FANTASY_JOB_DATA: _category.modulate = Color.white
    .set_custom_data(name, icon)

func _fantasy_set_job(job: FANTASY_JOB_DATA, player_index: int) -> void:
    _player_index = player_index
    _update_scroll_mode(job)
    .set_custom_data(job.get_name_text(), job.get_icon())
    item = job
    _icon.modulate = Color.white
    _icon.material = null
    _icon_item_set.hide()
    icon_panel.set_count(1)
    icon_panel._update_stylebox(false, job.tier, false, false)
    _category.text = job.get_way_text()
    _category.modulate = job.get_way_color()
    _category.show()
    get_player_stats(-1).hide()
    get_player_stats(1).hide()
    _generate_description_effects(player_index, job.effects, true, true, job.mutation_removed_effects)
    for effect in job.effects:
        if effect._custom_args_added:
            effect._remove_custom_args()
            effect._custom_args_added = false
    get_effects().show()
    get_scroll_container().scroll_vertical = 0
