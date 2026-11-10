extends "res://ui/menus/shop/shop_item.gd"

const FANTASY_SHOP_VISUALS = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/ui/gradient/visuals.gd")
const FANTASY_UNIQUE_RULES = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/unique_weapon_service.gd")

func _set_panel_lock_style() -> void:
    var panel: Control = _item_description.icon_panel if RunData.is_coop_run else _panel
    FANTASY_SHOP_VISUALS.clear(panel)
    ._set_panel_lock_style()
    if FANTASY_UNIQUE_RULES.is_unique(item_data):
        FANTASY_SHOP_VISUALS.apply(panel, RunData.is_coop_run)

func set_shop_item(p_item_data: ItemParentData, p_wave_value: int = RunData.current_wave) -> void:
    .set_shop_item(p_item_data, p_wave_value)
    var spent: ItemData = RunData.fa_get_wig_recharge_target(p_item_data, player_index)
    if spent != null:
        _button.set_additional_icon(spent.icon)
