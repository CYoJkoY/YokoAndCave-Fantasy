extends PlayerProjectile

const DURATION: float = 0.30
const HIT_HALF_WIDTH: float = 12.0
const HIT_FLASH = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/art/a135_flash.webp")

var _age: float = 0.0
var _running: bool = false
var _beam_length: float = 0.0
var _beam_shape: RectangleShape2D = RectangleShape2D.new()
var _impact_points: PoolVector2Array = PoolVector2Array()

onready var _beam: ColorRect = $Beam
onready var _impacts: Node2D = $Impacts


func shoot() -> void:
    .shoot()
    velocity = Vector2.ZERO
    _age = 0.0
    _running = true
    _impact_points.resize(0)
    _hitbox.disable()
    _beam_length = ZoneService.get_current_zone_rect().size.length() + 200.0
    _beam.rect_size.x = _beam_length
    _beam.rect_scale.y = 1.0
    _beam.material.set_shader_param("beam_length", _beam_length)
    _beam.material.set_shader_param("age", 0.001)
    _beam.show()
    _beam.modulate.a = ProgressData.settings.projectile_opacity
    _impacts.modulate.a = ProgressData.settings.projectile_opacity
    _damage_along_beam()
    _impacts.update()


func _set_time_until_max_range() -> void:
    _time_until_max_range = DURATION


func _physics_process(delta: float) -> void:
    if !_running:
        return
    _age += delta
    _beam.material.set_shader_param("age", _age)
    _beam.rect_scale.y = 1.0 + sin(_age * 64.0) * 0.075
    _impacts.update()


func _damage_along_beam() -> void:
    var owner_index: int = _get_player_index()
    var direction: Vector2 = Vector2.RIGHT.rotated(global_rotation)
    _beam_shape.extents = Vector2(_beam_length * 0.5, HIT_HALF_WIDTH)
    var beam_transform := Transform2D(global_rotation, global_position + direction * _beam_length * 0.5)
    for enemy in Utils.get_scene_node()._entity_spawner.get_all_enemies(false):
        if !Utils.fa_can_target_enemy(owner_index, enemy):
            continue
        if enemy._hurtbox.is_disabled():
            continue
        var hit_shape: CollisionShape2D = enemy._hurtbox._collision
        var center: Vector2 = hit_shape.global_position
        if _beam_shape.collide(beam_transform, hit_shape.shape, hit_shape.global_transform):
            enemy.call_deferred("hurt_area_entered_deferred", _hitbox)
            if _impact_points.size() < 32:
                _impact_points.append(to_local(center))


func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void:
    emit_signal("hit_something", thing_hit, damage_dealt)
    RunData.manage_life_steal(_weapon_stats, _get_player_index())
    _hitbox.ignored_objects.append(thing_hit)


func draw_impacts(canvas: Node2D) -> void:
    var fade: float = max(0.0, 1.0 - _age / 0.22)
    var size: Vector2 = Vector2(60, 74) * (0.65 + _age * 4.0)
    for point in _impact_points:
        canvas.draw_texture_rect(HIT_FLASH, Rect2(point - size * 0.5, size), false, Color(1, 1, 1, fade))


func _return_to_pool() -> void:
    _running = false
    _impact_points.resize(0)
    _beam.hide()
    _impacts.update()
    ._return_to_pool()
