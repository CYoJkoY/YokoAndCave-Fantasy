extends PlayerProjectile

const DURATION: float = 0.30
const IMPACT_DURATION: float = 0.24
const HIT_HALF_WIDTH: float = 12.0
const HIT_FLASH = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/art/a135_flash.webp")
const HIT_HALO = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/art/a135_halo.webp")
const HIT_RING = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/art/a135_ring.webp")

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
    if _impact_points.size() > 0:
        _impacts.update()


func _set_time_until_max_range() -> void:
    _time_until_max_range = DURATION


func _physics_process(delta: float) -> void:
    if !_running:
        return
    _age += delta
    _beam.material.set_shader_param("age", _age)
    _beam.rect_scale.y = 1.0 + exp(-_age * 28.0) * 0.24 + sin(_age * 72.0) * 0.05
    if _impact_points.size() > 0:
        if _age >= IMPACT_DURATION:
            _impact_points.resize(0)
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
        if _beam_shape.collide(beam_transform, hit_shape.shape, hit_shape.global_transform):
            enemy.call_deferred("hurt_area_entered_deferred", _hitbox)
            if _impact_points.size() < 32:
                _impact_points.append(to_local(hit_shape.global_position))


func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void:
    emit_signal("hit_something", thing_hit, damage_dealt)
    RunData.manage_life_steal(_weapon_stats, _get_player_index())
    _hitbox.ignored_objects.append(thing_hit)


func draw_impacts(canvas: Node2D) -> void:
    if _impact_points.size() == 0:
        return
    var progress: float = _age / IMPACT_DURATION
    var fade: float = 1.0 - progress
    var flash_fade: float = pow(fade, 1.25)
    var flash_size: Vector2 = Vector2(72.0, 52.0) * (0.75 + progress * 0.60)
    var halo_size: float = 54.0 + progress * 44.0
    var ring_radius: float = 10.0 + pow(progress, 0.6) * 32.0
    for i in range(_impact_points.size()):
        var point: Vector2 = _impact_points[i]
        var twist: float = float(i % 5) * 0.35 - 0.70
        canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        canvas.draw_texture_rect(HIT_HALO, Rect2(point - Vector2.ONE * halo_size * 0.5, Vector2.ONE * halo_size), false, Color(0.55, 0.95, 1.0, fade * 0.65))
        canvas.draw_set_transform(point, twist, Vector2(0.75, 1.0))
        canvas.draw_texture_rect(HIT_RING, Rect2(-ring_radius, -ring_radius, ring_radius * 2.0, ring_radius * 2.0), false, Color(0.70, 0.97, 1.0, fade * 0.78))
        canvas.draw_set_transform(point, twist * 0.5, Vector2.ONE)
        canvas.draw_texture_rect(HIT_FLASH, Rect2(-flash_size * 0.5, flash_size), false, Color(1.0, 1.0, 1.0, flash_fade))
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _return_to_pool() -> void:
    _running = false
    if _impact_points.size() > 0:
        _impact_points.resize(0)
        _impacts.update()
    _beam.hide()
    ._return_to_pool()
