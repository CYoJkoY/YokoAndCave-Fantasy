extends "res://mods-unpacked/YokoAndCave-Fantasy/content/items/gradient_item_data.gd"

func _get_tracking_text(player_index: int) -> String:
    if player_index == RunData.DUMMY_PLAYER_INDEX:
        return ""
    var tracked_items: Dictionary = RunData.tracked_item_effects[player_index]
    if not tracked_items.has(my_id_hash):
        return ""

    var net_materials: int = tracked_items[my_id_hash]
    var amount: String = Text.get_formatted_number(abs(net_materials), net_materials < 0)
    return "\n[color=#" + Utils.SECONDARY_FONT_COLOR.to_html() + "]" + Text.text(tracking_text, [amount]) + "[/color]"
