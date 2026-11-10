extends UnitEffectBehavior

var source

func _ready() -> void:
    for owner in source.owners:
        var timer = Timer.new()
        timer.wait_time = owner.effect.interval
        timer.autostart = true
        timer.connect("timeout", self, "_on_timeout", [owner])
        add_child(timer)

func _on_timeout(owner: Dictionary) -> void:
    if _parent.dead or _parent._pending_die or _parent.cleaning_up: return
    source.spawn_periodic_materials(owner, _parent.global_position)
