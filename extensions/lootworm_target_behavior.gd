extends "res://entities/units/target_behavior/lootworm_target_behavior.gd"

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func init(parent: Node) -> Node:
    .init(parent)
    if !_entity_spawner.is_connected("enemy_respawned", self, "_fantasy_on_plant_enemy_available"):
        var _error: int = _entity_spawner.connect("enemy_respawned", self, "_fantasy_on_plant_enemy_available")
        _error = _entity_spawner.connect("enemy_charmed", self, "_fantasy_on_enemy_charmed")
    return self

func update_target():
    if Utils.fa_has_tree_immunity(_parent.player_index):
        fa_update_target_gold()
        return
    if _fantasy_update_target_plant_enemy(): return
    .update_target()

func on_gold_spawned():
    if fa_cleanup_previous_plant_enemy_target(): return
    .on_gold_spawned()

func on_neutral_spawned(entity: Entity):
    if Utils.fa_has_tree_immunity(_parent.player_index): return
    if fa_cleanup_previous_plant_enemy_target(): return
    .on_neutral_spawned(entity)

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #    
func _fantasy_update_target_plant_enemy() -> bool:
    _fantasy_clear_current_target()
    var alive_enemies: Array = Utils.fa_collect_enemy_targets(_parent.player_index, _entity_spawner.plant_enemies)
    if alive_enemies.empty(): return false
    _parent.current_target = _get_nearest_target(alive_enemies, _get_targets_of_other_lootworms())
    if _parent.current_target == null: return false
    var _error = _parent.current_target.connect("died", self, "fa_on_dead_plant_enemy")
    emit_signal("target_found", self)
    return true

# ══════════════════════════════════════════ Method ══════════════════════════════════════════ #
func fa_cleanup_previous_plant_enemy_target() -> bool:
    if !Utils.fa_is_plant_enemy(_parent.current_target): return false
    
    _fantasy_clear_current_target()
    return true

func _fantasy_on_plant_enemy_available(enemy: Enemy) -> void:
    if Utils.fa_is_plant_enemy(enemy) and Utils.fa_can_target_enemy(_parent.player_index, enemy):
        _fantasy_clear_current_target()

func _fantasy_on_enemy_charmed(enemy: Enemy) -> void:
    if _parent.current_target == enemy:
        _fantasy_clear_current_target()

func fa_on_dead_plant_enemy(_entity: Entity, _die_args: Entity.DieArgs) -> void:
    _fantasy_clear_current_target()

func fa_update_target_gold() -> void:
    _fantasy_clear_current_target()
    var active_golds: Array = _main._active_golds
    var available_golds: Array = []

    for gold in active_golds:
        if !gold.already_picked_up:
            available_golds.append(gold)

    if !available_golds.empty():
        _parent.current_target = _get_nearest_target(available_golds, _get_targets_of_other_lootworms())

    if _parent.current_target != null:
        if !_parent.current_target.is_connected("picked_up", self , "on_gold_picked_up_by_player"):
            var _error = _parent.current_target.connect("picked_up", self , "on_gold_picked_up_by_player")
        emit_signal("target_found", self )
    else: _parent.current_target = self

func _fantasy_clear_current_target() -> void:
    var target = _parent.current_target
    if is_instance_valid(target):
        if target is Gold and target.is_connected("picked_up", self , "on_gold_picked_up_by_player"):
            target.disconnect("picked_up", self , "on_gold_picked_up_by_player")
        elif target is Neutral and target.is_connected("died", self , "on_dead_tree"):
            target.disconnect("died", self , "on_dead_tree")
        elif target is Enemy and target.is_connected("died", self , "fa_on_dead_plant_enemy"):
            target.disconnect("died", self , "fa_on_dead_plant_enemy")
    _parent.current_target = null
