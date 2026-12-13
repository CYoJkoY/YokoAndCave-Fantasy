extends "res://entities/units/pet/lootworm/lootworm.gd"

onready var tree_area: Area2D = $"TreeArea2D"

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func _ready() -> void:
    tree_area.collision_mask = Utils.NEUTRAL_BIT + Utils.ENEMIES_BIT
    if Utils.fa_has_tree_immunity(player_index):
        tree_area.collision_mask = Utils.NO_COLLISION_BIT

func _on_TreeArea2D_body_entered(body):
    ._on_TreeArea2D_body_entered(body)
    _fantasy_on_plant_enemy_entered(body)

func _on_TreeArea2D_body_exited(body):
    ._on_TreeArea2D_body_exited(body)
    _fantasy_on_plant_enemy_exited(body)

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func _fantasy_on_plant_enemy_entered(body) -> void:
    if !Utils.fa_is_plant_enemy(body): return

    if body.max_stats.health > _hitbox.damage * tree_damage_ratio: _hitbox.damage = body.max_stats.health / tree_damage_ratio
    if !_closed_trees.has(body): _closed_trees.append(body)

func _fantasy_on_plant_enemy_exited(body) -> void:
    if !Utils.fa_is_plant_enemy(body): return

    if _closed_trees.has(body): _closed_trees.erase(body)
