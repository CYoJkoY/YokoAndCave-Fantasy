extends PlayerProjectile

const LASER_HALF_LENGTH: float = 3600.0
const LASER_HALF_WIDTH: float = 32.0
const LASER_DURATION: float = 0.48

var _elapsed: float = 0.0
var _running: bool = false
var _has_target: bool = false
var _hit_enemies: Dictionary = {}

onready var _beam: ColorRect = $Beam


func shoot_ex(p_from: Node, pos: Vector2, p_velocity: Vector2, p_rotation: float,
        p_weapon_stats: WeaponStats, damage_tracking_key: int, effects: Array,
        hitbox_args: Hitbox.HitboxArgs, knockback_direction: Vector2) -> void:
    player_index = p_from.player_index
    var enemies: Array = Utils.get_scene_node()._entity_spawner.get_all_enemies(false)
    var target: Enemy = Utils.fa_get_random_enemy(player_index, enemies, [])
    _has_target = target != null
    if _has_target:
        pos = target.global_position
    p_rotation = rand_range(0.0, TAU)
    p_velocity = Vector2.ZERO
    .shoot_ex(p_from, pos, p_velocity, p_rotation, p_weapon_stats,
        damage_tracking_key, effects, hitbox_args, knockback_direction)


func shoot() -> void:
    .shoot()
    _elapsed = 0.0
    _running = true
    _hit_enemies.clear()
    _piercing = 9999
    _bounce = 0
    _beam.visible = _has_target
    _beam.modulate.a = ProgressData.settings.projectile_opacity
    _beam.material.set_shader_param("age", 0.0)
    _beam.rect_scale.y = 0.08
    _hitbox.disable()


func _set_time_until_max_range() -> void:
    _time_until_max_range = LASER_DURATION


func _physics_process(delta: float) -> void:
    if not _running:
        return
    if not _has_target:
        stop()
        return
    _elapsed += delta
    var attack: float = clamp(_elapsed / 0.045, 0.0, 1.0)
    var release: float = clamp((_elapsed - 0.22) / 0.26, 0.0, 1.0)
    var pulse: float = 1.0 + 0.08 * sin(_elapsed * 52.0) * (1.0 - release)
    _beam.rect_scale.y = sin(attack * PI * 0.5) * (1.0 - release * release) * pulse
    _beam.material.set_shader_param("age", _elapsed)
    _beam.modulate.a = ProgressData.settings.projectile_opacity * (1.0 - release)
    if _elapsed <= 0.34:
        _damage_enemies()


func _damage_enemies() -> void:
    var direction: Vector2 = Vector2.RIGHT.rotated(rotation)
    var origin: Vector2 = global_position
    var half_width: float = LASER_HALF_WIDTH * _beam.rect_scale.y + 28.0
    for enemy in Utils.get_scene_node()._entity_spawner.get_all_enemies(false):
        if not is_instance_valid(enemy):
            continue
        var offset: Vector2 = enemy.global_position - origin
        if abs(offset.cross(direction)) > half_width or abs(offset.dot(direction)) > LASER_HALF_LENGTH:
            continue
        var id: int = enemy.get_instance_id()
        if _hit_enemies.has(id) or _hitbox.ignored_objects.has(enemy) or not Utils.fa_can_target_enemy(player_index, enemy):
            continue
        _hit_enemies[id] = true
        enemy.call_deferred("hurt_area_entered_deferred", _hitbox)


func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void:
    _bounce = 0
    ._on_Hitbox_hit_something(thing_hit, damage_dealt)


func _return_to_pool() -> void:
    _running = false
    _beam.visible = false
    _hit_enemies.clear()
    ._return_to_pool()
