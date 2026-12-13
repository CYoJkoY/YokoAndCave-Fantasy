extends Node2D

const A135_EFFECT = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/a135/a135_effect.gd")
const CLOAK_SHADER = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/a135_cloak.shader")
const ECHO_SHADER = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/a135_echo.shader")
const FLASH = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/art/a135_flash.webp")
const HALO = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/art/a135_halo.webp")
const RING = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/art/a135_ring.webp")
const CHARGE_DOT = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/art/a135_charge_dot.webp")
const CHARGE_STREAMS = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/art/a135_charge_streams.webp")
const MUZZLE_BURST = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/art/a135_muzzle_burst.webp")
const TRACER = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/art/a135_tracer.webp")
const MAX_SPARKS: int = 32
const ECHO_COUNT: int = 3
const ECHO_DURATION: float = 0.40
const ECHO_INTERVAL: float = 0.14
const ECHO_POSE_PARAMETERS = ["phase", "hover_phase", "hover_strength", "drift", "charge", "blink"]

var _phase: float = rand_range(0.0, TAU)
var _hover_phase: float = rand_range(0.0, TAU)
var _recoil_age: float = 1.0
var _previous_velocity: Vector2 = Vector2.ZERO
var _inertia: Vector2 = Vector2.ZERO
var _inertia_velocity: Vector2 = Vector2.ZERO
var _cloth_drift: float = 0.0
var _body_facing: float = 1.0
var _turn_target: float = 1.0
var _turn_time: float = 0.0
var _turning: bool = false
var _idle_blend: float = 0.0
var _ready_pose: float = 0.0
var _flash_left: float = 0.0
var _laser_flash: bool = false
var _sniper_blend: float = 0.0
var _charge: float = 0.0
var _shots: int = 0
var _facing: float = 1.0
var _blink_left: float = 0.0
var _blink_delay: float = rand_range(1.8, 4.0)
var _sparks: Array = []
var _echoes: Array = []
var _echo_cursor: int = 0
var _echo_left: float = 0.0
var _last_echo_position: Vector2 = Vector2.ZERO
var _motion_strength: float = 0.0
var _float_strength: float = 1.0
var _previous_ground_position: Vector2 = Vector2.ZERO
var _motion_origin_set: bool = false

onready var _body: Sprite = $Sprite
onready var _rig: Node2D = $WeaponRig
onready var _rifle: Sprite = $WeaponRig/Rifle
onready var _sniper: Sprite = $WeaponRig/Sniper
onready var _weapon_glow: Sprite = $WeaponRig/Glow
onready var _muzzle: Position2D = $WeaponRig/Muzzle
onready var _shadow: Sprite = $Shadow
onready var _energy: Node2D = $WeaponRig/Energy

# 鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲 Animation 鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲鈺愨晲 #
func _ready() -> void:
    CHARGE_DOT.flags = CHARGE_DOT.flags | Texture.FLAG_FILTER
    var echo_root := Node2D.new()
    echo_root.name = "MotionEchoes"
    add_child(echo_root)
    move_child(echo_root, 0)
    for _i in range(ECHO_COUNT):
        var echo_material := ShaderMaterial.new()
        echo_material.shader = ECHO_SHADER
        var echo := Sprite.new()
        echo.texture = _body.texture
        echo.material = echo_material
        echo.hide()
        echo_root.add_child(echo)
        _echoes.append({"sprite": echo, "transform": Transform2D(), "life": 0.0, "strength": 0.0})


func sync_weapon_outline(source: ShaderMaterial) -> void:
    for part in [_rifle, _sniper]:
        part.material = source.duplicate()
        part.material.set_shader_param("cloak_motion", 0.0)
        part.material.set_shader_param("texture_size", part.texture.get_size())


func get_aim_origin() -> Vector2:
    return _rig.global_position


func get_muzzle_position() -> Vector2:
    return _muzzle.global_position


func hide_weapon() -> void:
    _rig.hide()
    _shots = 0
    _sparks.clear()
    _clear_motion()
    update()


func reset() -> void:
    settle()
    _rig.show()
    _recoil_age = 1.0
    _body_facing = _facing
    _turn_target = _facing
    _turn_time = 0.0
    _turning = false
    _idle_blend = 0.0
    _ready_pose = 0.0
    _sniper_blend = 0.0
    _reset_inertia()
    _float_strength = 1.0
    _body.modulate = Color.white
    _body.self_modulate = Color.white
    _body.scale = Vector2(_body_facing * 0.9, 0.9)
    _body.rotation = 0.0
    _rifle.modulate.a = 1.0
    _sniper.modulate.a = 0.0


func settle() -> void:
    _charge = 0.0
    _shots = 0
    _flash_left = 0.0
    _sparks.clear()
    _clear_motion()
    _energy.update()
    update()


func animate(delta: float, velocity: Vector2, aim: float, charge: float, shots: int, relaxed: bool = false) -> void:
    var charging: bool = shots == A135_EFFECT.RIFLE_SHOTS
    var redraw_body: bool = shots != _shots or !_sparks.empty()
    var redraw_energy: bool = charging or _shots == A135_EFFECT.RIFLE_SHOTS or _flash_left > 0.0
    _phase += delta
    _charge = charge
    _shots = shots
    _recoil_age += delta
    var recoil_duration: float = 0.46 if _laser_flash else 0.20
    var recoil_progress: float = clamp(_recoil_age / recoil_duration, 0.0, 1.0)
    var recoil: float = cos(recoil_progress * PI * 1.5) * pow(1.0 - recoil_progress, 2.0)
    _flash_left = max(0.0, _flash_left - delta)
    var sniper_hold: bool = charging or (_laser_flash and _recoil_age < 0.28)
    _sniper_blend = move_toward(_sniper_blend, 1.0 if sniper_hold else 0.0, delta * 8.0)
    var weapon_blend: float = smoothstep(0.0, 1.0, _sniper_blend)
    _ready_pose = lerp(_ready_pose, smoothstep(0.0, 0.65, charge) if charging else 0.0, 1.0 - exp(-delta * 14.0))
    var idle_target: float = 1.0 if relaxed and velocity.length() < 45.0 and !charging else 0.0
    _idle_blend = lerp(_idle_blend, idle_target, 1.0 - exp(-delta * 4.0))
    _update_inertia(delta, velocity)
    _blink_delay -= delta
    _blink_left = max(0.0, _blink_left - delta)
    if _blink_delay <= 0.0 and !charging:
        _blink_delay = rand_range(2.2, 4.8)
        _blink_left = 0.12

    if abs(cos(aim)) > 0.20:
        _facing = 1.0 if cos(aim) > 0.0 else -1.0
    if !_turning and _body_facing != _facing:
        _turning = true
        _turn_target = _facing
        _turn_time = 0.0
    var turn_shape: float = 0.0
    if _turning:
        _turn_time = min(0.18, _turn_time + delta)
        var turn_progress: float = _turn_time / 0.18
        turn_shape = sin(turn_progress * PI)
        if turn_progress >= 0.5:
            _body_facing = _turn_target
        if turn_progress >= 1.0:
            _turning = false
    var motion: float = clamp(velocity.x / 300.0, -1.0, 1.0)
    var vertical_motion: float = clamp(velocity.y / 300.0, -1.0, 1.0)
    _hover_phase += delta * (lerp(2.6, 3.2, _motion_strength) + sin(_phase * 0.65) * 0.12 * _idle_blend)
    _float_strength = lerp(_float_strength, 0.24 if charging else 1.0, 1.0 - exp(-delta * 9.0))
    var lift: float = sin(_hover_phase) * _float_strength
    var rise: float = cos(_hover_phase) * _float_strength
    var bob: float = -lift * lerp(11.0, 16.0, _motion_strength)
    var sway: float = sin(_hover_phase * 0.5) * 2.0 * _float_strength
    position = Vector2(sway, -61.0 + bob + recoil * (6.0 if _laser_flash else 4.0)) + _inertia * 0.50
    position.y += _ready_pose * 3.2
    var breath: float = rise * 0.022
    var turn_width: float = 1.0 - turn_shape * 0.32
    _body.scale = Vector2(_body_facing * (0.90 + breath + recoil * 0.075) * turn_width,
        0.90 - breath * 0.65 - recoil * 0.09 + vertical_motion * 0.024 + turn_shape * 0.032)
    var tilt: float = motion * 0.13 - _inertia.x * 0.035 + sin(_hover_phase - 0.35) * 0.028 * _float_strength
    tilt += sin(_phase * 1.1) * 0.04 * _idle_blend + _turn_target * turn_shape * 0.045
    _body.rotation = lerp_angle(_body.rotation, tilt - recoil * _body_facing * (0.22 if _laser_flash else 0.16), 1.0 - exp(-delta * 12.0))
    var cloth_target: float = clamp(-motion * _body_facing + _inertia.x * _body_facing * 0.12, -1.4, 1.4)
    _cloth_drift = lerp(_cloth_drift, cloth_target, 1.0 - exp(-delta * 6.0))
    if _body.material != null and _body.material.shader == CLOAK_SHADER:
        _body.material.set_shader_param("phase", _phase)
        _body.material.set_shader_param("drift", _cloth_drift)
        _body.material.set_shader_param("charge", charge)
        _body.material.set_shader_param("hover_phase", _hover_phase)
        _body.material.set_shader_param("hover_strength", _float_strength)
        _body.material.set_shader_param("blink", sin(_blink_left / 0.12 * PI))

    _shadow.position = Vector2(-position.x - motion * 3.0, -position.y + 1.0)
    var height_lift: float = clamp((-61.0 - position.y) / 16.0, -1.0, 1.0)
    _shadow.scale = Vector2.ONE * 0.75 * (1.0 - height_lift * 0.25)
    _shadow.material.set_shader_param("blur_radius", lerp(0.25, 2.8, (height_lift + 1.0) * 0.5))
    _rig.rotation = aim - _facing * recoil * (0.12 if _laser_flash else 0.085) + _idle_blend * sin(_phase * 1.1 + 0.5) * 0.055
    var gun_lag: float = sin(_hover_phase - 0.45) * 2.8 * _float_strength
    _rig.position = Vector2(_facing * (12.0 - rise * 0.6), 16.0 + gun_lag) + _inertia * 0.60
    _rig.position.y -= _ready_pose * 3.5
    var shoulder_in: float = sin(weapon_blend * PI) * 5.0 + _ready_pose * 2.5
    _rig.position -= Vector2.RIGHT.rotated(aim) * (shoulder_in + recoil * (21.0 if _laser_flash else 7.5))
    _rifle.flip_v = _facing < 0.0
    _sniper.flip_v = _facing < 0.0
    _weapon_glow.flip_v = _facing < 0.0
    _rifle.offset.y = -28.0 if _facing > 0.0 else -52.0
    _sniper.offset.y = -40.0 if _facing > 0.0 else -56.0
    _weapon_glow.offset.y = _rifle.offset.y
    _rifle.modulate.a = 1.0 - weapon_blend
    _sniper.modulate.a = weapon_blend
    _weapon_glow.modulate = Color(0.6, 0.95, 1.0, 0.10 + charge * 0.40 + recoil * 0.25)
    _muzzle.position.x = lerp(45.5, 92.95, weapon_blend)
    _energy.position = _muzzle.position
    if redraw_energy:
        _energy.update()
    _update_motion(delta, charging)

    for i in range(_sparks.size() - 1, -1, -1):
        var spark: Dictionary = _sparks[i]
        spark.life -= delta
        if spark.life <= 0.0:
            _sparks.remove(i)
        else:
            spark.position += spark.velocity * delta
            spark.velocity.y += delta * 160.0
    if redraw_body:
        update()


func _update_inertia(delta: float, velocity: Vector2) -> void:
    var acceleration: Vector2 = ((velocity - _previous_velocity) / max(delta, 0.001)).clamped(1800.0)
    _previous_velocity = velocity
    var target: Vector2 = -acceleration / 950.0 * 3.2 - velocity / 300.0 * 1.2
    var offset: Vector2 = _inertia - target
    var decay: float = exp(-8.0 * delta)
    var oscillation: float = sin(12.0 * delta) / 12.0
    var cosine: float = cos(12.0 * delta)
    _inertia = target + decay * (offset * cosine + (_inertia_velocity + offset * 8.0) * oscillation)
    _inertia_velocity = decay * (_inertia_velocity * cosine - (_inertia_velocity * 8.0 + offset * 208.0) * oscillation)


func _clear_motion() -> void:
    for echo in _echoes:
        echo.life = 0.0
        echo.sprite.hide()
    _echo_cursor = 0
    _echo_left = 0.0
    _motion_strength = 0.0
    _motion_origin_set = false


func _reset_inertia() -> void:
    _previous_velocity = Vector2.ZERO
    _inertia = Vector2.ZERO
    _inertia_velocity = Vector2.ZERO
    _cloth_drift = 0.0


func _update_motion(delta: float, charging: bool) -> void:
    var ground_position: Vector2 = get_parent().global_position
    if !_motion_origin_set:
        _previous_ground_position = ground_position
        _last_echo_position = ground_position
        _motion_origin_set = true
    var distance: float = ground_position.distance_to(_previous_ground_position)
    _previous_ground_position = ground_position
    if distance > 180.0:
        _clear_motion()
        _reset_inertia()
        return
    var speed: float = distance / max(delta, 0.001)
    _motion_strength = lerp(_motion_strength, clamp(speed / 300.0, 0.0, 1.0), min(1.0, delta * 8.0))
    _echo_left -= delta
    for echo in _echoes:
        if echo.life <= 0.0:
            continue
        echo.life = max(0.0, echo.life - delta)
        echo.sprite.global_transform = echo.transform
        var remaining: float = echo.life / ECHO_DURATION
        var fade_in: float = smoothstep(0.0, 0.035, ECHO_DURATION - echo.life)
        echo.sprite.modulate.a = smoothstep(0.0, 1.0, remaining) * fade_in * echo.strength
        echo.sprite.visible = echo.life > 0.0
    if speed < 55.0 or charging:
        return
    if _echo_left <= 0.0 and ground_position.distance_squared_to(_last_echo_position) >= 16.0 * 16.0:
        var echo: Dictionary = _echoes[_echo_cursor]
        echo.transform = _body.global_transform
        var has_cloth_pose: bool = _body.material != null and _body.material.shader == CLOAK_SHADER
        echo.sprite.material.set_shader_param("cloak_motion", 1.0 if has_cloth_pose else 0.0)
        if has_cloth_pose:
            for parameter in ECHO_POSE_PARAMETERS:
                echo.sprite.material.set_shader_param(parameter, _body.material.get_shader_param(parameter))
        else:
            echo.sprite.material.set_shader_param("charge", 0.0)
            echo.sprite.material.set_shader_param("blink", 0.0)
        echo.life = ECHO_DURATION
        echo.strength = 0.36 + _motion_strength * 0.16
        echo.sprite.global_transform = echo.transform
        echo.sprite.modulate.a = 0.0
        echo.sprite.show()
        _echo_cursor = (_echo_cursor + 1) % ECHO_COUNT
        _echo_left = ECHO_INTERVAL
        _last_echo_position = ground_position


func kick(laser: bool) -> void:
    _laser_flash = laser
    _recoil_age = 0.0
    _flash_left = _flash_duration()
    var origin: Vector2 = _muzzle.global_position
    var direction: Vector2 = Vector2.RIGHT.rotated(_rig.global_rotation)
    var spark_count: int = 5 if laser else 2
    for i in range(spark_count):
        if _sparks.size() >= MAX_SPARKS:
            _sparks.pop_front()
        var spread: float = rand_range(-0.55, 0.55) if laser else rand_range(-1.1, 1.1)
        var speed: float = rand_range(170.0, 360.0) if laser else rand_range(125.0, 280.0)
        var life: float = (0.20 + rand_range(0.0, 0.12)) if laser else (0.18 + i * 0.02)
        _sparks.append({"position": origin, "velocity": direction.rotated(spread) * speed,
            "life": life, "total": life, "laser": laser})
    _energy.update()
    update()


func _flash_duration() -> float:
    return 0.26 if _laser_flash else 0.075


func _draw() -> void:
    for i in range(A135_EFFECT.RIFLE_SHOTS):
        var angle: float = -PI * 0.90 + i * 0.15
        var point: Vector2 = Vector2(cos(angle) * 51.0, sin(angle) * 51.0 + 7.0)
        var lit: bool = i < _shots
        var size: float = 12.0 if lit else 8.0
        var tint: Color = Color(1, 1, 1, 0.95) if lit else Color(0.50, 0.75, 0.80, 0.32)
        draw_texture_rect(CHARGE_DOT, Rect2(point - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, tint)
    for spark in _sparks:
        var point: Vector2 = to_local(spark.position)
        var fade: float = spark.life / spark.total
        var is_laser: bool = spark.laser
        var streak_w: float = (22.0 if is_laser else 13.0) * (0.45 + fade * 0.55)
        var streak_h: float = (7.0 if is_laser else 4.5) * (0.50 + fade * 0.50)
        draw_set_transform(point, spark.velocity.angle(), Vector2.ONE)
        draw_texture_rect(TRACER, Rect2(-streak_w * 0.65, -streak_h * 0.5, streak_w, streak_h), false, Color(0.75, 0.99, 1.0, fade * 0.92))
    if !_sparks.empty():
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_energy(canvas: Node2D) -> void:
    if _shots == A135_EFFECT.RIFLE_SHOTS:
        _draw_charge(canvas)
    if _flash_left > 0.0:
        _draw_flash(canvas)


func _draw_charge(canvas: Node2D) -> void:
    var charge_ease: float = smoothstep(0.0, 1.0, _charge)
    var lock_in: float = smoothstep(0.72, 1.0, _charge)

    var halo_size: float = lerp(44.0, 80.0, charge_ease)
    canvas.draw_texture_rect(HALO, Rect2(-halo_size * 0.5, -halo_size * 0.5, halo_size, halo_size), false, Color(0.70, 0.97, 1.0, 0.18 + charge_ease * 0.52))

    for k in range(2):
        var start_t: float = 0.0 if k == 0 else 0.24
        var end_t: float = 0.86 if k == 0 else 1.0
        if _charge < start_t or _charge > end_t:
            continue
        var t: float = (_charge - start_t) / (end_t - start_t)
        var pull: float = smoothstep(0.0, 1.0, t)
        var stream_size: float = lerp(132.0, 22.0, pull)
        var rot: float = float(k) * 1.65 + pull * 0.38
        var fade_in: float = smoothstep(0.0, 0.26, t)
        var fade_out: float = 1.0 - smoothstep(0.74, 1.0, t)
        var alpha: float = fade_in * fade_out * (0.55 + charge_ease * 0.38)
        canvas.draw_set_transform(Vector2.ZERO, rot, Vector2.ONE)
        canvas.draw_texture_rect(CHARGE_STREAMS, Rect2(-stream_size * 0.5, -stream_size * 0.5, stream_size, stream_size), false, Color(0.85, 0.99, 1.0, alpha))

    var ring_r: float = lerp(36.0, 10.0, charge_ease)
    canvas.draw_set_transform(Vector2.ZERO, -charge_ease * 0.65, Vector2.ONE)
    canvas.draw_texture_rect(RING, Rect2(-ring_r, -ring_r, ring_r * 2.0, ring_r * 2.0), false, Color(0.80, 0.99, 1.0, 0.24 + charge_ease * 0.52))
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    var core_w: float = lerp(14.0, 42.0, charge_ease) + lock_in * 14.0
    var core_h: float = lerp(12.0, 28.0, charge_ease) + lock_in * 9.0
    canvas.draw_texture_rect(FLASH, Rect2(-core_w * 0.5, -core_h * 0.5, core_w, core_h), false, Color(1.0, 1.0, 1.0, 0.22 + charge_ease * 0.72))


func _draw_flash(canvas: Node2D) -> void:
    var fade: float = _flash_left / _flash_duration()
    var progress: float = 1.0 - fade
    if _laser_flash:
        var blast_fade: float = pow(fade, 1.25)
        var bloom_size: float = lerp(68.0, 112.0, progress)
        canvas.draw_texture_rect(HALO, Rect2(-bloom_size * 0.36, -bloom_size * 0.5, bloom_size, bloom_size), false, Color(0.60, 0.96, 1.0, blast_fade * 0.75))
        var burst_w: float = lerp(164.0, 108.0, progress)
        var burst_h: float = lerp(122.0, 62.0, progress)
        canvas.draw_texture_rect(MUZZLE_BURST, Rect2(-burst_w * 0.271, -burst_h * 0.5, burst_w, burst_h), false, Color(1.0, 1.0, 1.0, blast_fade))
        var disc_r: float = 12.0 + pow(progress, 0.58) * 52.0
        canvas.draw_set_transform(Vector2(6.0 + progress * 12.0, 0.0), 0.0, Vector2(0.30, 1.12))
        canvas.draw_texture_rect(RING, Rect2(-disc_r, -disc_r, disc_r * 2.0, disc_r * 2.0), false, Color(0.84, 0.99, 1.0, fade * 0.82))
        canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    else:
        var size := Vector2(56, 36)
        canvas.draw_texture_rect(FLASH, Rect2(-size * 0.5, size), false, Color(1, 1, 1, fade * 0.88))
