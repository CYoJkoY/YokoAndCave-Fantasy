extends PlayerEffectBehavior

var effects: Array = []

func should_add_on_spawn() -> bool:
    for item in RunData.get_player_items_ref(_player_index):
        for effect in item.effects:
            if effect.get_id() == "fantasy_modric_madrid":
                effects.append(effect)
    return !effects.empty()

func _ready() -> void:
    # Player item application finishes after behavior creation.
    call_deferred("_activate_forms")

func _activate_forms() -> void:
    if _parent.dead or _parent.cleaning_up: return
    var floating_text = Utils.get_scene_node().get_node("FloatingTextManager")
    var offset: Vector2 = Vector2(0, -80)
    for effect in effects:
        for form in effect.forms:
            if !Utils.get_chance_success(effect.value / 100.0): continue
            _parent.fa_add_wave_bonuses(form.bonuses)
            floating_text.display(form.name_key, _parent.global_position + offset, form.color)
            offset.y -= 30
    _parent.update_player_stats()
