extends "res://particles/burning/burning_particles.gd"

var _fantasy_ignore_plants: bool = false

func activate_spread() -> void:
    var ignore_plants: bool = Utils.fa_is_tree_immune_source(burning_data.from)
    if ignore_plants != _fantasy_ignore_plants:
        _fantasy_ignore_plants = ignore_plants
        if !_collision.disabled:
            bodies.clear()
            for body in $SpreadArea.get_overlapping_bodies():
                _on_SpreadArea_body_entered(body)
    .activate_spread()

func _on_SpreadArea_body_entered(body: Node) -> void:
    if _fantasy_ignore_plants and Utils.fa_is_plant_enemy(body):
        return
    ._on_SpreadArea_body_entered(body)
