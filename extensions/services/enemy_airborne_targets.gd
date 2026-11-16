extends Reference

const META_KEY: String = "fantasy_airborne_targets"

var _frame: int = -1
var _targets: Array = []


func bind(spawner: Node) -> void:
    # First spawns and pooled respawns both emit this after list insertion.
    spawner.connect("enemy_respawned", self, "_invalidate")
    spawner.connect("enemy_charmed", self, "_invalidate")


func _invalidate(_enemy: Node) -> void:
    _frame = -1


func targets(spawner: Node) -> Array:
    var frame: int = Engine.get_physics_frames()
    if _frame != frame:
        # Replace, never clear: damage callbacks can invalidate the cache while
        # another source is iterating its snapshot. Preserve spawner hit order.
        # Death and hurtbox eligibility are still checked live by each source.
        _targets = spawner.get_all_enemies(false).duplicate()
        _frame = frame
    return _targets
