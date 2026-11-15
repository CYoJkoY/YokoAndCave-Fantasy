extends Node2D

const HITBOX: PackedScene = preload("res://overlap/hitbox.tscn")
const TARGET_INDEX = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/utils/projectile_target_index.gd")
const FLIGHT_DURATION: float = 0.78
const IMPACT_DURATION: float = 0.22

var _source: Node
var _target: Node
var _weapon: Node
var _main: Node
var _hitbox: Area2D
var _age: float = 0.0
var _landed: bool = false
var _start: Vector2
var _destination: Vector2
var _sprite_position: Vector2
var _sprite_rotation: float
var _sprite_scale: Vector2
var _control: Node
var _z_index: int
var _spin: float
var _self_loss_ratio: float
var _impact_radius: float
var _player_index: int


func begin(source: Node, target: Node, weapon: Node, main: Node, effect: Effect) -> bool:
    _control = source.fa_get_control()
    if !_control.acquire_motion(self, "slam"):
        queue_free()
        return false
    _source = source
    _target = target
    _weapon = weapon
    _main = main
    _start = source.global_position
    _destination = target.global_position
    _sprite_position = source.sprite.position
    _sprite_rotation = source.sprite.rotation
    _sprite_scale = source.sprite.scale
    _z_index = source.z_index
    _spin = -1.0 if _destination.x < _start.x else 1.0
    _self_loss_ratio = (effect.boss_loss_percent if source is Boss else effect.self_loss_percent) / 100.0
    _impact_radius = effect.impact_radius
    _player_index = weapon.player_index
    source.z_index = 25
    _hitbox = _create_hitbox(int(max(1, source.max_stats.health)), weapon._hitbox.player_attack_id)
    return true


func _create_hitbox(damage: int, attack_id: int) -> Hitbox:
    var hitbox: Hitbox = HITBOX.instance()
    add_child(hitbox)
    hitbox.collision_layer = 0
    hitbox.collision_mask = 0
    hitbox.disable()
    hitbox.from = _weapon
    hitbox.damage = damage
    hitbox.damage_tracking_key_hash = _weapon._hitbox.damage_tracking_key_hash
    hitbox.player_attack_id = attack_id
    hitbox.connect("hit_something", _weapon, "on_weapon_hit_something", [hitbox])
    hitbox.connect("killed_something", _weapon, "on_killed_something", [hitbox])
    return hitbox


func _physics_process(delta: float) -> void:
    if not is_instance_valid(_main) or _main._cleaning_up:
        _finish()
        return
    _age += delta
    if _landed:
        if _age >= FLIGHT_DURATION + IMPACT_DURATION:
            queue_free()
        update()
        return
    if not is_instance_valid(_source) or _source.dead or _source._pending_die:
        _finish()
        return
    var progress: float = min(_age / FLIGHT_DURATION, 1.0)
    if progress < 0.64 and is_instance_valid(_target) and not _target.dead and not _target._pending_die and not _target.fa_has_forced_motion():
        _destination = _target.global_position
    _destination.x = clamp(_destination.x, _source._min_pos.x, _source._max_pos.x)
    _destination.y = clamp(_destination.y, _source._min_pos.y, _source._max_pos.y)
    var travel: float = smoothstep(0.18, 1.0, progress)
    _source.global_position = _start.linear_interpolate(_destination, travel)
    var arc: float = sin(progress * PI)
    _source.sprite.position = _sprite_position + Vector2(0.0, -arc * 150.0)
    _source.sprite.rotation = _sprite_rotation + _spin * arc * 0.55
    _source.sprite.scale = _sprite_scale * Vector2(1.0 - arc * 0.12, 1.0 + arc * 0.12)
    global_position = _source.global_position
    update()
    if progress >= 1.0:
        _land()


func _land() -> void:
    var thrown: Node = _source
    _restore_source()
    _target = null
    _landed = true
    if is_instance_valid(_weapon) and not _weapon.is_queued_for_deletion() and not _weapon._parent.dead and not _weapon._parent.cleaning_up:
        _apply_self_loss(thrown)
        _apply_impact(thrown)


func _apply_self_loss(thrown: Node) -> void:
    if not is_instance_valid(thrown) or thrown.dead or thrown._pending_die:
        return
    var loss_amount: int = int(floor(thrown.max_stats.health * _self_loss_ratio))
    if loss_amount <= 0:
        return
    var self_loss_hitbox: Hitbox = _create_hitbox(loss_amount, _hitbox.player_attack_id)
    self_loss_hitbox.set_meta("fantasy_kou_b_hand_self_loss", loss_amount)
    var damage_args = TakeDamageArgs.new(_player_index, self_loss_hitbox)
    damage_args.from = _weapon
    damage_args.armor_applied = false
    damage_args.dodgeable = false
    var damage_taken: Array = thrown.take_damage(loss_amount, damage_args)
    if damage_taken[1] > 0:
        self_loss_hitbox.hit_something(thrown, damage_taken[1])


func _apply_impact(thrown: Node) -> void:
    if not is_instance_valid(_weapon) or _weapon._parent.dead or _weapon._parent.cleaning_up:
        return
    var index = TARGET_INDEX.for_scene(_main)
    for enemy in index.candidates(_main, global_position, _impact_radius):
        if not is_instance_valid(_weapon) or _weapon.is_queued_for_deletion():
            break
        if not is_instance_valid(enemy) or enemy == thrown or enemy.dead or enemy._pending_die or enemy._hurtbox.is_disabled():
            continue
        if enemy.global_position.distance_squared_to(global_position) <= _impact_radius * _impact_radius:
            enemy.hurt_area_entered_deferred(_hitbox)


func _restore_source() -> void:
    if not is_instance_valid(_source):
        _source = null
        return
    _source.sprite.position = _sprite_position
    _source.sprite.rotation = _sprite_rotation
    _source.sprite.scale = _sprite_scale
    _source.z_index = _z_index
    if is_instance_valid(_control):
        _control.release(self)
    _source = null


func _finish() -> void:
    _restore_source()
    _target = null
    set_physics_process(false)
    queue_free()


func fa_control_cancelled() -> void:
    _finish()


func _exit_tree() -> void:
    _restore_source()


func _draw() -> void:
    if not _landed:
        var height: float = sin(min(_age / FLIGHT_DURATION, 1.0) * PI)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.38))
        draw_circle(Vector2.ZERO, 18.0 - height * 6.0, Color(0.08, 0.06, 0.10, 0.28 - height * 0.10))
    else:
        var progress: float = clamp((_age - FLIGHT_DURATION) / IMPACT_DURATION, 0.0, 1.0)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
        draw_arc(Vector2.ZERO, lerp(12.0, _impact_radius, progress), 0.0, TAU, 24, Color(1.0, 0.66, 0.77, (1.0 - progress) * 0.8), 3.0 * (1.0 - progress), true)
