extends "res://mods-unpacked/YokoAndCave-Fantasy/content/weapons/ranged/shared/orbit_weapon_pose.gd"

const STAR_SCENE: PackedScene = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/weapons/ranged/miracle_star/miracle_star_summon.tscn")


func _ready() -> void:
    disable_target_tracking()
    _hitbox.active = false
    _init_orbit_pose()
    var star = STAR_SCENE.instance()
    star.initialize(self, Utils.get_scene_node())
    add_child(star)


func _physics_process(delta: float) -> void:
    if _parent.dead or _parent.cleaning_up:
        return
    _time += delta
    _update_orbit_position_and_motion(delta)


func should_shoot() -> bool:
    return false


func is_manual_aim() -> bool:
    return false


func get_direction_and_calculate_target() -> float:
    return rotation
