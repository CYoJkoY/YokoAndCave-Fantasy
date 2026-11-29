extends "res://items/consumables/consumable.gd"

const FANTASY_SOUL_VFX_SCENE: PackedScene = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/consumables/soul/soul_drop_vfx.tscn")
const FANTASY_SOUL_PICKUP_BURST_SCENE: PackedScene = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/consumables/soul/soul_pickup_burst.tscn")
const FANTASY_PROJECTILE_VISUAL_UTILS = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/utils/projectile_visual_utils.gd")

const FANTASY_OVERFLOW_INITIAL_SPEED: float = 640.0
const FANTASY_OVERFLOW_EXTRA_ACCEL: float = 26.0
const FANTASY_OVERFLOW_PICKUP_DIST_SQ: float = 24.0 * 24.0

var _fantasy_soul_vfx: Node2D = null
var _fantasy_overflow_flying: bool = false


func reset() -> void:
	_fantasy_overflow_flying = false
	if _fantasy_soul_vfx != null:
		_fantasy_soul_vfx.deactivate()
	.reset()


func drop(pos: Vector2, p_rotation: float, p_push_back_destiation: Vector2) -> void:
	.drop(pos, p_rotation, p_push_back_destiation)
	if !_fantasy_is_soul():
		return

	var main: Node = Utils.get_scene_node()
	if main.fa_field_souls_at_limit():
		attracted_by = main.fa_find_overflow_soul_target(pos, consumable_data)
		if attracted_by != null:
			push_back = false
			idle_time_after_pushed_back = 0.0
			_current_speed = FANTASY_OVERFLOW_INITIAL_SPEED
			_fantasy_overflow_flying = true
			set_deferred("monitorable", true)

	if not _fantasy_overflow_flying:
		main.fa_register_field_soul(self)

	if _fantasy_soul_vfx == null:
		_fantasy_soul_vfx = FANTASY_SOUL_VFX_SCENE.instance()
		add_child(_fantasy_soul_vfx)
		move_child(_fantasy_soul_vfx, 0)
	_fantasy_soul_vfx.activate(sprite, _fantasy_overflow_flying)


func _fantasy_is_soul() -> bool:
	return consumable_data != null and consumable_data.my_id_hash == Utils.consumable_fantasy_soul_hash


func fa_is_overflow_soul() -> bool:
	return _fantasy_overflow_flying


func pickup(player_index: int) -> void:
	if already_picked_up or !_fantasy_is_soul():
		.pickup(player_index)
		return

	var pos: Vector2 = sprite.global_position
	.pickup(player_index)
	var main: Node = Utils.get_scene_node()
	var burst: Node2D = FANTASY_PROJECTILE_VISUAL_UTILS.get_pooled_effect(FANTASY_SOUL_PICKUP_BURST_SCENE, main)
	burst.play(pos, main, FANTASY_SOUL_PICKUP_BURST_SCENE.get_instance_id())


func _physics_process(delta: float) -> void:
	if not _fantasy_overflow_flying or already_picked_up:
		return

	if not is_instance_valid(attracted_by) or attracted_by.dead:
		var main: Node = Utils.get_scene_node()
		attracted_by = main.fa_find_overflow_soul_target(global_position, consumable_data)
		if attracted_by == null:
			_fantasy_overflow_flying = false
			main.fa_register_field_soul(self)
			_current_speed = INITIAL_ATTRACT_SPEED
		else:
			_current_speed = max(_current_speed, FANTASY_OVERFLOW_INITIAL_SPEED)
			set_physics_process(true)
		return

	_current_speed += FANTASY_OVERFLOW_EXTRA_ACCEL * delta * 60.0
	if global_position.distance_squared_to(attracted_by.global_position) <= FANTASY_OVERFLOW_PICKUP_DIST_SQ:
		pickup(attracted_by.player_index)
