extends Node2D

const BASE_OFFSET_Y: float = -88.0
const FLOAT_AMPLITUDE: float = 1.5

var _age: float = 0.0
var _pop: float = 0.0
var _head: Dictionary

onready var _ring_root: Node2D = $RingRoot
onready var _ring_quad: ColorRect = $RingRoot/RingQuad
onready var _count_label: Label = $RingRoot/CountLabel
onready var _ring_mat: ShaderMaterial = _ring_quad.material as ShaderMaterial


func _ready() -> void:
	position = Vector2(0.0, BASE_OFFSET_Y)
	visible = false
	set_process(false)


func sync_stacks(stacks: Array, max_stacks: int, picked_up: bool) -> void:
	var count: int = stacks.size()
	visible = count > 0
	set_process(visible)
	if !visible:
		_head = {}
		if _pop > 0.0:
			_set_pop(0.0)
		return

	_head = stacks[0]
	if picked_up:
		_set_pop(1.0)
	var is_max: bool = count == max_stacks
	_count_label.visible = count > 1
	if _count_label.visible:
		_count_label.text = str(count - 1)
		_count_label.modulate = Color.white if is_max else Color(0.90, 0.98, 1.0, 0.96)
	_ring_mat.set_shader_param("has_number", float(count > 1))
	_ring_mat.set_shader_param("is_draining", float(count == 1))
	_ring_mat.set_shader_param("is_max", float(is_max))
	_update_progress()


func _process(delta: float) -> void:
	_age += delta
	position.y = BASE_OFFSET_Y + sin(_age * 2.4) * FLOAT_AMPLITUDE
	if _pop > 0.0:
		_set_pop(max(0.0, _pop - delta * 5.2))
	_update_progress()


func _set_pop(amount: float) -> void:
	_pop = amount
	_ring_root.scale = Vector2.ONE * (1.0 + sin(_pop * PI) * 0.24)
	_ring_mat.set_shader_param("pop_amount", _pop)


func _update_progress() -> void:
	_ring_mat.set_shader_param("progress", _head.remaining / max(0.001, _head.duration))
