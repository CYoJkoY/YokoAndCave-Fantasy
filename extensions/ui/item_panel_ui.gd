extends "res://ui/menus/ingame/item_panel_ui.gd"

const FANTASY_PANEL_VISUALS = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/ui/gradient/visuals.gd")
const FANTASY_UNIQUE_RULES = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/unique_weapon_service.gd")

func _update_stylebox() -> void:
    FANTASY_PANEL_VISUALS.clear(self)
    ._update_stylebox()
    if FANTASY_UNIQUE_RULES.is_unique(item_data):
        FANTASY_PANEL_VISUALS.apply(self)
