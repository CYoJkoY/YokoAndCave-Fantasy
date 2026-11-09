extends PlayerEffectBehavior

export(String) var item_id
export(Resource) var config

func should_add_on_spawn() -> bool:
    return RunData.get_nb_item(Keys.generate_hash(item_id), _player_index) > 0

func _ready() -> void:
    # Player item application finishes after behavior creation.
    call_deferred("_activate_forms")

func _activate_forms() -> void:
    if _parent.dead or _parent.cleaning_up: return
    var floating_text = Utils.get_scene_node().get_node("FloatingTextManager")
    var offset: Vector2 = Vector2(0, -80)
    for form in config.forms:
        if !Utils.get_chance_success(config.chance): continue
        _parent.fa_add_wave_bonuses(form.bonuses)
        floating_text.display(form.name_key, _parent.global_position + offset, form.color)
        offset.y -= 30
    _parent.update_player_stats()
