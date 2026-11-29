extends Node2D

const FLAME_SHADER: Shader = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/consumables/soul/soul_drop_flame.gdshader")

const BASE_SCALE: float = 0.74
const HOVER_BASE_Y: float = -11.0
const HOVER_AMPLITUDE: float = 5.2
const SPAWN_DURATION: float = 0.36
const RING_DURATION: float = 0.38
const ARC_DURATION: float = 0.22
const TRAIL_MAX_POINTS: int = 16
const TRAIL_MIN_DIST_SQ: float = 9.0
const MOTE_CYCLE: float = 1.55

var _host_sprite: Sprite = null
var _flame_material: ShaderMaterial = null
var _age: float = 0.0
var _flight_age: float = 0.0
var _phase: float = 0.0
var _arc_side: float = 1.0
var _arc_strength: float = 24.0
var _last_sprite_global_pos: Vector2 = Vector2.ZERO

onready var _ground_shadow: Sprite = $GroundShadow
onready var _back_glow: Sprite = $BackGlow
onready var _spawn_ring: Sprite = $SpawnRing
onready var _trail_line: Line2D = $TrailLine
onready var _motes: Array = $Motes.get_children()
onready var _item: Node2D = get_parent()


func _ready() -> void:
	_flame_material = ShaderMaterial.new()
	_flame_material.shader = FLAME_SHADER
	set_process(false)
	visible = false


func activate(host_sprite: Sprite, is_overflow: bool) -> void:
	_host_sprite = host_sprite
	_age = 0.0
	_flight_age = 0.0
	_phase = rand_range(0.0, TAU)
	_arc_side = 1.0 if randf() > 0.5 else -1.0
	_arc_strength = rand_range(18.0, 30.0)

	_flame_material.set_shader_param("phase", _phase)
	_host_sprite.material = _flame_material
	_host_sprite.modulate = Color.white
	_host_sprite.position = Vector2(0.0, 2.0) if not is_overflow else Vector2.ZERO
	_host_sprite.scale = Vector2(0.32, 0.24) if not is_overflow else Vector2.ONE * (BASE_SCALE * 0.92)
	_host_sprite.rotation = 0.0
	_last_sprite_global_pos = _host_sprite.global_position

	_ground_shadow.visible = not is_overflow
	_ground_shadow.position = Vector2(0.0, 18.0)
	_ground_shadow.scale = Vector2(0.72, 0.68)
	_ground_shadow.modulate = Color(1.0, 1.0, 1.0, 0.50)

	_back_glow.visible = true
	_back_glow.position = Vector2(0.0, 2.0)
	_back_glow.scale = Vector2.ONE * 0.62
	_back_glow.modulate = Color(0.55, 0.95, 1.0, 0.72)

	_spawn_ring.visible = true
	_spawn_ring.position = Vector2(0.0, -4.0) if not is_overflow else Vector2.ZERO
	_spawn_ring.scale = Vector2.ONE * 0.20
	_spawn_ring.modulate = Color(0.70, 0.96, 1.0, 0.85)

	_trail_line.clear_points()
	_trail_line.visible = is_overflow
	_trail_line.width = 16.0 if is_overflow else 12.0

	for mote in _motes:
		mote.visible = not is_overflow

	visible = true
	set_process(true)


func deactivate() -> void:
	if _host_sprite == null:
		return
	_host_sprite.material = null
	_host_sprite.position = Vector2.ZERO
	_host_sprite.scale = Vector2.ONE
	_host_sprite.rotation = 0.0
	_host_sprite.modulate = Color.white
	_host_sprite = null
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_age += delta
	var target: Node2D = _item.attracted_by
	var is_flying: bool = is_instance_valid(target)
	if is_flying != _trail_line.visible:
		_trail_line.visible = is_flying
		_trail_line.clear_points()
		_flight_age = 0.0
		_trail_line.width = 16.0 if _item.fa_is_overflow_soul() else 12.0
		for mote in _motes:
			mote.visible = !is_flying
	if is_flying:
		_flight_age += delta
		_update_flying_visual(delta, target)
	else:
		_update_hover_visual()
		_update_motes()

	_update_spawn_ring()


func _update_hover_visual() -> void:
	var sprite_pos: Vector2
	var sprite_scale: Vector2
	var sprite_rot: float

	if _age < SPAWN_DURATION:
		var t: float = clamp(_age / SPAWN_DURATION, 0.0, 1.0)
		var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
		var overshoot: float = sin(t * PI) * 0.14
		sprite_pos = Vector2(0.0, lerp(2.0, HOVER_BASE_Y, ease_t))
		var sx: float = BASE_SCALE * lerp(0.32, 1.0 - overshoot * 0.45, ease_t)
		var sy: float = BASE_SCALE * lerp(0.24, 1.0 + overshoot, ease_t)
		sprite_scale = Vector2(sx, sy)
		sprite_rot = sin(t * PI * 1.5 + _phase) * 0.05 * (1.0 - t)
	else:
		var idle_t: float = _age - SPAWN_DURATION
		var bob: float = sin(idle_t * 2.55 + _phase)
		var sway_x: float = cos(idle_t * 1.45 + _phase * 0.7) * 1.8
		var breath: float = sin(idle_t * 3.15 + _phase + 0.4)
		sprite_pos = Vector2(sway_x, HOVER_BASE_Y + bob * HOVER_AMPLITUDE)
		sprite_scale = Vector2(
			BASE_SCALE * (1.0 - breath * 0.048),
			BASE_SCALE * (1.0 + breath * 0.058)
		)
		sprite_rot = sin(idle_t * 1.9 + _phase) * 0.065

	_host_sprite.position = sprite_pos
	_host_sprite.scale = sprite_scale
	_host_sprite.rotation = sprite_rot
	_last_sprite_global_pos = _host_sprite.global_position

	var height_norm: float = clamp((-sprite_pos.y - 4.0) / 14.0, 0.0, 1.0)
	var shadow_scale: float = lerp(1.04, 0.78, height_norm)
	_ground_shadow.visible = true
	_ground_shadow.position = Vector2(sprite_pos.x * 0.35, 18.0)
	_ground_shadow.scale = Vector2(0.72 * shadow_scale, 0.68 * shadow_scale)
	_ground_shadow.modulate.a = lerp(0.54, 0.30, height_norm)

	var glow_pulse: float = 0.5 + 0.5 * sin(_age * 3.15 + _phase)
	_back_glow.position = sprite_pos + Vector2(0.0, 3.0)
	_back_glow.scale = Vector2.ONE * lerp(0.64, 0.76, glow_pulse)
	_back_glow.modulate = Color(0.55, 0.94, 1.0, lerp(0.40, 0.64, glow_pulse))


func _update_flying_visual(delta: float, attracted_target: Node2D) -> void:
	var arc_offset := Vector2.ZERO
	if _flight_age < ARC_DURATION and _item.fa_is_overflow_soul():
		var to_target: Vector2 = attracted_target.global_position - global_position
		var dist_fade: float = clamp(to_target.length() / 120.0, 0.0, 1.0)
		var dir: Vector2 = to_target.normalized() if to_target.length_squared() > 0.01 else Vector2.RIGHT
		var perp := Vector2(-dir.y, dir.x) * _arc_side
		var t_arc: float = clamp(_flight_age / ARC_DURATION, 0.0, 1.0)
		arc_offset = perp * (sin(t_arc * PI) * _arc_strength * dist_fade) + Vector2(0.0, -sin(t_arc * PI) * 10.0 * dist_fade)

	_host_sprite.position = _host_sprite.position.linear_interpolate(arc_offset, min(1.0, delta * 18.0))
	var current_global: Vector2 = _host_sprite.global_position
	var vel_vec: Vector2 = current_global - _last_sprite_global_pos
	_last_sprite_global_pos = current_global

	var tilt: float = clamp(vel_vec.x * 0.035, -0.35, 0.35)
	_host_sprite.rotation = lerp_angle(_host_sprite.rotation, tilt, min(1.0, delta * 14.0))
	var pulse: float = 1.0 + 0.06 * sin(_age * 10.0)
	_host_sprite.scale = Vector2(BASE_SCALE * 0.96 * pulse, BASE_SCALE * 1.04 * pulse)

	_ground_shadow.visible = false
	_back_glow.position = _host_sprite.position
	_back_glow.scale = Vector2.ONE * (0.78 + 0.08 * sin(_age * 12.0))
	_back_glow.modulate = Color(0.65, 0.98, 1.0, 0.78)

	_trail_line.global_transform = Transform2D.IDENTITY
	var count: int = _trail_line.get_point_count()
	if count > 0 and _trail_line.get_point_position(0).distance_squared_to(current_global) < TRAIL_MIN_DIST_SQ:
		return
	if count == TRAIL_MAX_POINTS:
		_trail_line.remove_point(count - 1)
	_trail_line.add_point(current_global, 0)


func _update_spawn_ring() -> void:
	if _age >= RING_DURATION:
		_spawn_ring.visible = false
		return
	var t: float = clamp(_age / RING_DURATION, 0.0, 1.0)
	var ease_out: float = 1.0 - pow(1.0 - t, 2.6)
	_spawn_ring.visible = true
	_spawn_ring.scale = Vector2.ONE * lerp(0.20, 0.92, ease_out)
	_spawn_ring.modulate.a = (1.0 - t) * 0.78


func _update_motes() -> void:
	var count: int = _motes.size()
	var origin: Vector2 = _host_sprite.position
	for i in range(count):
		var mote: Sprite = _motes[i]
		var phase_offset: float = float(i) / float(count)
		var cycle_t: float = fposmod(_age / MOTE_CYCLE + phase_offset + _phase * 0.15, 1.0)
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		var swirl_x: float = sin(cycle_t * TAU + _phase + float(i) * 1.7) * (6.0 + float(i) * 1.8) + side * (4.0 * cycle_t)
		var rise_y: float = lerp(8.0, -32.0 - float(i % 2) * 8.0, cycle_t)
		mote.position = origin + Vector2(swirl_x, rise_y)
		var alpha: float = sin(cycle_t * PI)
		var scale_val: float = (0.38 + 0.18 * sin(cycle_t * PI)) * (0.85 if i % 2 == 0 else 1.05)
		mote.scale = Vector2.ONE * scale_val
		mote.modulate = Color(0.75, 0.98, 1.0, alpha * 0.85)
