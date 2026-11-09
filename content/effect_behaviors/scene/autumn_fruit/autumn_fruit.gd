extends SceneEffectBehavior

const TREE_BEHAVIOR = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/effect_behaviors/neutral/autumn_fruit/autumn_fruit.gd")
const CONFIG = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/effects/autumn_fruit/autumn_fruit_config.tres")

var _owners: Array = []
var _main

func _ready() -> void:
    for player_index in range(RunData.get_player_count()):
        if RunData.get_nb_item(Utils.item_fantasy_autumn_fruit_hash, player_index) > 0:
            _owners.append(player_index)
    if _owners.empty(): return
    _main = Utils.get_scene_node()
    _main.fantasy_autumn_fruit = self
    _entity_spawner_ref.connect("neutral_respawned", self, "_on_tree_spawned")
    ItemService.connect("fantasy_consumable_selected", self, "_on_consumable_selected")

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
    for player_index in _owners:
        var luck: float = Utils.get_stat(Keys.stat_luck_hash, player_index)
        if !Utils.get_chance_success(CONFIG.get_bonus_chance(luck)): continue
        var amount: int = CONFIG.get_bonus_materials(luck)
        if amount > 0: _main.fa_spawn_bonus_materials(amount, unit.global_position)

func on_materials_dropped(pos: Vector2) -> void:
    if _main._cleaning_up: return
    for player_index in _owners:
        var luck: float = Utils.get_stat(Keys.stat_luck_hash, player_index)
        if Utils.get_chance_success(CONFIG.get_bonus_chance(luck)):
            # Native spawn bypasses selection hooks; bonus fruit never chains.
            var fruit: ConsumableData = ItemService.get_element(ItemService.consumables, Keys.consumable_fruit_hash)
            _main.spawn_consumable(fruit, pos, pos)

func spawn_periodic_materials(pos: Vector2) -> void:
    if _main._cleaning_up: return
    _main.fa_spawn_bonus_materials(CONFIG.materials * _owners.size(), pos)
    on_materials_dropped(pos)
