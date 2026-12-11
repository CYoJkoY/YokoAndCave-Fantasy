extends Reference

const META_KEY: String = "fantasy_airborne_targets"

var _targets: Array = []
var _targets_dirty: bool = true
var _watched_targets: Array = []


func bind(spawner: Node) -> void:
    spawner.connect("enemy_respawned", self, "_invalidate")
    spawner.connect("enemy_charmed", self, "_invalidate")


func _invalidate(_enemy: Node) -> void:
    _targets_dirty = true


func _on_target_died(_target: Node, _args: Entity.DieArgs) -> void:
    _targets_dirty = true


func targets(spawner: Node) -> Array:
    if _targets_dirty:
        for target in _watched_targets:
            if is_instance_valid(target) and target.is_connected("died", self, "_on_target_died"):
                target.disconnect("died", self, "_on_target_died")

        var next_targets: Array = spawner.get_all_enemies(false).duplicate()
        _watched_targets.clear()
        for target in next_targets:
            if !is_instance_valid(target) or !target.has_signal("died"):
                continue
            if !target.is_connected("died", self, "_on_target_died"):
                target.connect("died", self, "_on_target_died")
            _watched_targets.append(target)

        _targets = next_targets
        _targets_dirty = false
    return _targets
