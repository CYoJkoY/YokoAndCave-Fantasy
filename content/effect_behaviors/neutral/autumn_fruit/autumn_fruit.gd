extends UnitEffectBehavior

const CONFIG = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/effects/autumn_fruit/autumn_fruit_config.tres")
var source
var _elapsed: float = 0.0

func _process(delta: float) -> void:
    if _parent.dead or _parent.cleaning_up: return
    _elapsed += delta
    if _elapsed < CONFIG.interval: return
    _elapsed -= CONFIG.interval
    source.spawn_periodic_materials(_parent.global_position)
