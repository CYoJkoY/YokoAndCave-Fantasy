extends "res://mods-unpacked/YokoAndCave-Fantasy/content/specials/enemy/slow_field.gd"

const MELT_DURATION: float = 0.5

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func reset() -> void:
    .reset()
    set_process(false)

func drop(pos: Vector2, duration: float) -> void:
    .drop(pos, duration)
    material.set_shader_param("melt", 0.0)
    material.set_shader_param("age", 0.0)
    set_process(true)

func _process(_delta: float) -> void:
    var left: float = duration_timer.time_left
    var elapsed: float = duration_timer.wait_time - left
    material.set_shader_param("melt", max(0.0, 1.0 - left / MELT_DURATION))
    material.set_shader_param("age", elapsed)
