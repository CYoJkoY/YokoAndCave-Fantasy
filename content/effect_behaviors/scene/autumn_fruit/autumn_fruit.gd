extends SceneEffectBehavior

const TREE_BEHAVIOR = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/effect_behaviors/neutral/autumn_fruit/autumn_fruit.gd")

var owners: Array = []
var _main

func _ready() -> void:
    for player_index in range(RunData.get_player_count()):
        for item in RunData.get_player_items_ref(player_index):
            for effect in item.effects:
                if effect.get_id() == "fantasy_autumn_fruit":
                    owners.append({"player_index": player_index, "effect": effect})
    if owners.empty(): return
    _main = Utils.get_scene_node()
    _main.fantasy_autumn_fruit = self
    _entity_spawner_ref.connect("neutral_respawned", self, "_on_tree_spawned")
    ItemService.connect("fantasy_consumable_selected", self, "_on_consumable_selected")

func _exit_tree() -> void:
    if _main != null and _main.fantasy_autumn_fruit == self:
        _main.fantasy_autumn_fruit = null

func is_ordinary_tree(unit: Unit) -> bool:
    return unit is Neutral and Utils.ncl_get_validate_node_name(unit.name) == "Tree"

func _on_tree_spawned(neutral: Unit) -> void:
    if !is_ordinary_tree(neutral): return
    var behavior = TREE_BEHAVIOR.new()
    behavior._parent = neutral
    behavior.source = self
    neutral.effect_behaviors.add_child(behavior)

func _on_consumable_selected(unit: Unit, data: ConsumableData) -> void:
    if _main._cleaning_up or data.my_id_hash != Keys.consumable_fruit_hash or !is_ordinary_tree(unit): return
    for owner in owners:
        var luck: float = Utils.get_stat(Keys.stat_luck_hash, owner.player_index)
        if !Utils.get_chance_success(owner.effect.get_bonus_chance(owner.effect.materials_chance, owner.effect.materials_chance_scaling, luck)): continue
        var amount: int = owner.effect.get_bonus_materials(luck)
        if amount > 0: _main.fa_spawn_bonus_materials(amount, unit.global_position)

func on_materials_dropped(pos: Vector2) -> void:
    if _main._cleaning_up: return
    for owner in owners:
        _try_spawn_bonus_fruit(owner, pos)

func spawn_periodic_materials(owner: Dictionary, pos: Vector2) -> void:
    if _main._cleaning_up: return
    _main.fa_spawn_bonus_materials(owner.effect.materials, pos)
    _try_spawn_bonus_fruit(owner, pos)

func _try_spawn_bonus_fruit(owner: Dictionary, pos: Vector2) -> void:
    var luck: float = Utils.get_stat(Keys.stat_luck_hash, owner.player_index)
    if !Utils.get_chance_success(owner.effect.get_bonus_chance(owner.effect.fruit_chance, owner.effect.fruit_chance_scaling, luck)): return
    Utils.ncl_spawn_consumable(Keys.consumable_fruit_hash, 1, pos, 25)
