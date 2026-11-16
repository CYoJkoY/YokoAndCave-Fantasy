extends "res://ui/menus/pages/menu_item_sets.gd"

const FANTASY_CONTENT_INVENTORY_PATH: String = "res://ui/menus/shop/inventory_container.tscn"

var _fantasy_job_inventories: Array = []

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func _focus(button: UpdateEntryButton) -> void:
    ._focus(button)
    if button._get_update().id != "YokoAndCave-Fantasy":
        for inventory in _fantasy_job_inventories:
            inventory.hide()
            inventory._elements.set_elements([])
        return

    if _fantasy_job_inventories.empty():
        _fantasy_create_job_inventories()

    var content: Resource = ProgressData.ncl_get_content("YokoAndCave-Fantasy")
    var stage_jobs: Array = [[], []]
    for job in content.jobs:
        stage_jobs[job.stage].append(job)
    _fill_inventory(_fantasy_job_inventories[0], "COOP_S1_JOB", stage_jobs[0])
    _fill_inventory(_fantasy_job_inventories[1], "COOP_S2_JOB", stage_jobs[1])

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func _fantasy_create_job_inventories() -> void:
    var inventory_scene: PackedScene = load(FANTASY_CONTENT_INVENTORY_PATH)
    var container: Node = inventory_characters.get_parent()
    for stage in range(2):
        var inventory: InventoryContainer = inventory_scene.instance()
        inventory.name = "FantasyJobs" + str(stage + 1)
        inventory.reserve_column_count = inventory_characters.reserve_column_count
        inventory.auto_resize_by_raws = true
        inventory.display_locked_icon = false
        inventory.set_neighbour_bottom = true
        inventory.get_node("ScrollSizeContainer/ScrollContainer/Elements").element_size = inventory_characters._elements.element_size
        container.add_child(inventory)
        container.move_child(inventory, inventory_characters.get_index() + stage + 1)
        inventory.get_label().add_font_override("font", inventory_characters.get_label().get_font("font"))
        _popup_manager.connect_inventory_container(inventory)
        _fantasy_job_inventories.append(inventory)
