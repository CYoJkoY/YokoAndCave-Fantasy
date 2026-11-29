extends Node2D

const FANTASY_PROJECTILE_VISUAL_UTILS = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/utils/projectile_visual_utils.gd")

const DURATION: float = 0.30

var _age: float = 0.0
var _main: Node = null
var _pool_id: int = -1
var _spark_dirs: Array = []

onready var _ring: Sprite = $Ring
onready var _flash: Sprite = $Flash
onready var _sparks: Array = $Sparks.get_children()


func _ready() -> void:
	set_process(false)
	visible = false


func play(pos: Vector2, main_node: Node, pool_id: int) -> void:
	_main = main_node
	_pool_id = pool_id
	_age = 0.0
	global_position = pos
	_spark_dirs.clear()
	var count: int = _sparks.size()
	for i in range(count):
		var angle: float = (float(i) / count) * TAU + rand_range(-0.35, 0.35)
		_spark_dirs.append(Vector2.RIGHT.rotated(angle) * rand_range(26.0, 44.0) + Vector2(0.0, -14.0))
	visible = true
	_update_visual(0.0)
	set_process(true)


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		FANTASY_PROJECTILE_VISUAL_UTILS.release_effect(self, _main, _pool_id)
		return
	_update_visual(clamp(_age / DURATION, 0.0, 1.0))


func _update_visual(t: float) -> void:
	var ease_out: float = 1.0 - pow(1.0 - t, 2.5)
	_ring.scale = Vector2.ONE * lerp(0.24, 0.88, ease_out)
	_ring.modulate = Color(0.75, 0.98, 1.0, (1.0 - t) * 0.85)

	var flash_t: float = clamp(t / 0.65, 0.0, 1.0)
	_flash.scale = Vector2.ONE * lerp(0.42, 0.95, flash_t)
	_flash.modulate = Color(0.70, 0.98, 1.0, (1.0 - flash_t) * 0.80)

	for i in range(_sparks.size()):
		var spark: Sprite = _sparks[i]
		var dir: Vector2 = _spark_dirs[i]
		spark.position = dir * ease_out
		var s: float = lerp(0.55, 0.12, t)
		spark.scale = Vector2.ONE * s
		spark.modulate = Color(0.80, 0.99, 1.0, (1.0 - t) * 0.95)
