extends PlayerProjectile

const ORB_TEXTURE: Texture = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/projectiles/pet/nightingale_projectile/nightingale_heal_orb.webp")
const BASE_SPRITE_SCALE: Vector2 = Vector2(0.42, 0.42)
const FADE_OUT_WINDOW: float = 0.08
const TRAIL_POOL_SIZE: int = 5
const TRAIL_EMIT_INTERVAL: float = 0.032
const HOMING_TURN_RATE: float = 7.8

var _active: bool = false
var _age: float = 0.0
var _pulse_phase: float = 0.0
var _heal_target: Node2D = null
var _speed: float = 760.0
var _trail_timer: float = 0.0
var _trail_sprites: Array = []
var _trail_items: Array = []
var _add_material: CanvasItemMaterial = null


func _ready() -> void:
    ._ready()
    _add_material = CanvasItemMaterial.new()
    _add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    for _i in range(TRAIL_POOL_SIZE):
        var mote := Sprite.new()
        mote.texture = ORB_TEXTURE
        mote.material = _add_material
        mote.set_as_toplevel(true)
        mote.z_index = 2
        mote.visible = false
        add_child(mote)
        _trail_sprites.append(mote)


func set_heal_target(target: Node2D, initial_curve_angle: float = 0.0) -> void:
    _heal_target = target
    if abs(initial_curve_angle) > 0.001 and velocity.length_squared() > 1.0:
        velocity = velocity.rotated(initial_curve_angle)
        rotation = velocity.angle()


func shoot() -> void:
    .shoot()
    _active = true
    _age = 0.0
    _pulse_phase = rand_range(0.0, TAU)
    _speed = max(240.0, velocity.length())
    _trail_timer = 0.0
    _clear_trail()
    _sprite.scale = BASE_SPRITE_SCALE * Vector2(0.65, 0.65)
    _sprite.rotation = 0.0
    _time_until_max_range = max(_time_until_max_range, 1.35)


func _physics_process(delta: float) -> void:
    if _active and is_inside_tree() and _hitbox.active:
        _update_homing(delta)

    ._physics_process(delta)

    if not _active or not is_inside_tree() or not _hitbox.active:
        return

    _age += delta

    var pop_t: float = clamp(_age / 0.10, 0.0, 1.0)
    var pop_ease: float = 1.0 - pow(1.0 - pop_t, 3.0)
    var pulse: float = 1.0 + sin(_age * 15.0 + _pulse_phase) * 0.09
    var stretch: float = lerp(1.0, 1.12, clamp(velocity.length() / 900.0, 0.0, 1.0))
    _sprite.scale = Vector2(
        BASE_SPRITE_SCALE.x * lerp(0.65, pulse * stretch, pop_ease),
        BASE_SPRITE_SCALE.y * lerp(0.65, pulse / sqrt(stretch), pop_ease)
    )
    _sprite.rotation = 0.0

    var base_opacity: float = ProgressData.settings.projectile_opacity
    if _time_until_max_range < FADE_OUT_WINDOW:
        var fade: float = clamp(_time_until_max_range / FADE_OUT_WINDOW, 0.0, 1.0)
        _sprite.modulate.a = base_opacity * fade
    else:
        _sprite.modulate.a = base_opacity

    _trail_timer -= delta
    if _trail_timer <= 0.0:
        _trail_timer = TRAIL_EMIT_INTERVAL
        _spawn_trail_mote(base_opacity)

    _update_trail(delta, base_opacity)


func _update_homing(delta: float) -> void:
    if not is_instance_valid(_heal_target) or _heal_target.dead:
        return
    var to_target: Vector2 = _heal_target.global_position - global_position
    var dist: float = to_target.length()
    if dist <= 1.0:
        return
    var desired_angle: float = to_target.angle()
    var current_angle: float = velocity.angle() if velocity.length_squared() > 1.0 else desired_angle
    var turn_boost: float = 1.0 + clamp((220.0 - dist) / 220.0, 0.0, 1.2)
    var angle_diff: float = wrapf(desired_angle - current_angle, -PI, PI)
    var max_step: float = HOMING_TURN_RATE * turn_boost * delta
    var next_angle: float = current_angle + clamp(angle_diff, -max_step, max_step)
    var speed_boost: float = 1.0 + clamp(_age * 0.45, 0.0, 0.42)
    velocity = Vector2.RIGHT.rotated(next_angle) * (_speed * speed_boost)
    rotation = next_angle


func _spawn_trail_mote(base_opacity: float) -> void:
    var sprite_node: Sprite = null
    for candidate in _trail_sprites:
        if is_instance_valid(candidate) and not candidate.visible:
            sprite_node = candidate
            break
    if sprite_node == null:
        return

    var start_scale: float = rand_range(0.18, 0.25)
    var pos: Vector2 = global_position + Vector2(rand_range(-4.0, 4.0), rand_range(-4.0, 4.0))
    sprite_node.global_position = pos
    sprite_node.scale = Vector2(start_scale, start_scale)
    sprite_node.modulate = Color(0.68, 1.0, 0.80, 0.55 * base_opacity)
    sprite_node.visible = true
    _trail_items.append({
        "node": sprite_node,
        "pos": pos,
        "vel": -velocity.normalized() * rand_range(18.0, 42.0) + Vector2(rand_range(-16.0, 16.0), rand_range(-20.0, 8.0)),
        "age": 0.0,
        "life": rand_range(0.16, 0.24),
        "start_scale": start_scale,
    })


func _update_trail(delta: float, base_opacity: float) -> void:
    for i in range(_trail_items.size() - 1, -1, -1):
        var item: Dictionary = _trail_items[i]
        var node: Sprite = item.node
        if not is_instance_valid(node):
            _trail_items.remove(i)
            continue
        item.age += delta
        if item.age >= item.life:
            node.visible = false
            _trail_items.remove(i)
            continue
        var t: float = clamp(item.age / item.life, 0.0, 1.0)
        item.pos += item.vel * delta
        item.vel *= pow(0.18, delta)
        node.global_position = item.pos
        var s: float = lerp(item.start_scale, 0.04, t)
        node.scale = Vector2(s, s)
        node.modulate.a = (1.0 - t) * (1.0 - t) * 0.55 * base_opacity


func _clear_trail() -> void:
    _trail_items.clear()
    for sprite_node in _trail_sprites:
        if is_instance_valid(sprite_node):
            sprite_node.visible = false


func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void:
    emit_signal("hit_something", thing_hit, damage_dealt)
    if is_instance_valid(_hitbox.from) and _hitbox.from.has_method("on_heal_orb_hit") and is_instance_valid(thing_hit):
        _hitbox.from.on_heal_orb_hit(thing_hit.global_position)
    _hitbox.ignored_objects.append(thing_hit)
    stop()


func _return_to_pool() -> void:
    _active = false
    _heal_target = null
    _clear_trail()
    if _sprite != null:
        _sprite.scale = BASE_SPRITE_SCALE
        _sprite.rotation = 0.0
    ._return_to_pool()
