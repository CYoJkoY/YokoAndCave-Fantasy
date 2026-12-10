extends "res://ui/menus/shop/inventory.gd"

const FANTASY_SHOP_SERVICE = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/shop_service.gd")
const FANTASY_INVENTORY_VISUALS = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/ui/gradient/visuals.gd")
const FANTASY_UNIQUE_RULES = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/unique_weapon_service.gd")

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func get_elements_with_count(elements: Array) -> Array:
    var element_index = {}
    var element_list = []
    for element in elements:
        if !_fantasy_can_stack(element):
            element_list.append([element, 1])
        else:
            var key: String = Utils.fa_get_item_stack_key(element)
            var index = element_index.get(key)
            if index != null:
                element_list[index][1] += 1
            else:
                element_index[key] = element_list.size()
                element_list.append([element, 1])
    return element_list

func add_element(element: ItemParentData, check_for_duplicates: bool = false, sort_inventory: bool = true, _display_banned: float = 0, animated_entrance = false) -> void:
    if check_for_duplicates and _fantasy_can_stack(element):
        var key: String = Utils.fa_get_item_stack_key(element)
        for child in get_children():
            if child.item != null and _fantasy_can_stack(child.item) \
            and Utils.fa_get_item_stack_key(child.item) == key:
                child.add_to_number()
                return

    _spawn_element(element, _display_banned, animated_entrance)

    if sort_inventory: emit_signal("need_to_sort_inventory")

func _fantasy_can_stack(element: ItemParentData) -> bool:
    return element.my_id_hash != Keys.item_hungry_hungry_dinosaur_hash and ItemService.get_flavor(element) == ItemFlavor.PLAIN

func _spawn_element(element: Resource, _display_banned: float = 0, animated_entrance = false) -> InventoryElement:
    var instance: InventoryElement = ._spawn_element(element, _display_banned, animated_entrance)
    if FANTASY_UNIQUE_RULES.is_unique(element):
        FANTASY_INVENTORY_VISUALS.apply(instance, true)
    FANTASY_SHOP_SERVICE._fantasy_apply_bless_mark(instance)
    return instance
