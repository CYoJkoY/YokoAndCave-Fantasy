extends "res://ui/menus/shop/shop.gd"

const FANTASY_SHOP_SERVICE = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/shop_service.gd")

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func _ready() -> void:
    FANTASY_SHOP_SERVICE._fantasy_on_shop_ready(self)

func _on_element_pressed(element: InventoryElement, player_index: int, popup_focused: bool) -> void:
    if FANTASY_SHOP_SERVICE._fantasy_try_show_item_popup(self, element, player_index, popup_focused):
        _set_popup_block(true)
        return

    ._on_element_pressed(element, player_index, popup_focused)

func fill_shop_items(player_locked_items: Array, player_index: int, just_entered_shop: bool = false) -> void:
    if just_entered_shop and player_index == 0:
        FANTASY_SHOP_SERVICE._fantasy_on_shop_enter(self)
    .fill_shop_items(player_locked_items, player_index, just_entered_shop)
    FANTASY_SHOP_SERVICE._fantasy_on_shop_filled(self, player_index, just_entered_shop)

func set_reroll_button_price(player_index: int) -> void:
    .set_reroll_button_price(player_index)
    FANTASY_SHOP_SERVICE._fantasy_on_shop_reroll_price_set(self, player_index)

func _on_RerollButton_pressed(player_index: int) -> void:
    var should_gain_item: bool = FANTASY_SHOP_SERVICE._fantasy_should_gain_item_on_reroll(self, player_index)
    ._on_RerollButton_pressed(player_index)
    if not should_gain_item:
        return

    FANTASY_SHOP_SERVICE._fantasy_gain_item_on_reroll(
        funcref(self, "_get_gear_container"),
        funcref(self, "set_reroll_button_price"),
        player_index
    )

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func _fantasy_on_popup_bless_pressed(
    item_popup: ItemPopup,
    get_gear_container: FuncRef,
    update_stats: FuncRef,
    player_index: int
) -> void:
    FANTASY_SHOP_SERVICE._fantasy_on_popup_bless_pressed(
        self, item_popup, get_gear_container, update_stats, player_index
    )
    if not item_popup.visible:
        _set_popup_block(false)
