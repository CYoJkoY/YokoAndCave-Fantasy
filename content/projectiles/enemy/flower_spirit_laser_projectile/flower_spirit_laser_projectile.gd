extends Projectile

const LASER_SHADER := preload("res://mods-unpacked/YokoAndCave-Fantasy/content/projectiles/enemy/flower_spirit_laser_projectile/flower_spirit_laser_beam.gdshader")
const SPARK_TEXTURE := preload("res://mods-unpacked/YokoAndCave-Fantasy/content/projectiles/enemy/flower_spirit_laser_projectile/assets/flower_laser_spark.png")

const FIRE_SPEED := 2.0
const HOLD_DURATION := 0.32
const HITBOX_UNIT_W := 100.0
const SPARK_COUNT := 8

var _beam_length: float
var _charge_end: float
var _fade_start: float
var _fade_duration: float
var _time_phase: float = 0.0

var _beam_mat: ShaderMaterial
var _charge_mat: ShaderMaterial
var _static_mat: ShaderMaterial

var _sparks: Array = []
var _spark_phases: Array = []
var _spark_angles: Array = []
var _spark_speeds: Array = []
var _spark_y_offsets: Array = []

onready var _charge_line: Sprite = $LaserVisuals/ChargeLine
onready var _beam_body: Sprite = $LaserVisuals/BeamBody
onready var _end_cap: Sprite = $LaserVisuals/EndCap
onready var _charge_ring_outer: Sprite = $LaserVisuals/ChargeRingOuter
onready var _charge_ring_inner: Sprite = $LaserVisuals/ChargeRingInner
onready var _burst_ring: Sprite = $LaserVisuals/BurstRing
onready var _muzzle_bloom: Sprite = $LaserVisuals/MuzzleBloom
onready var _sparks_root: Node2D = $LaserVisuals/Sparks


func _ready() -> void:
    var fire: Animation = _animation_player.get_animation("fire")
    _charge_end = fire.track_get_key_time(0, 0)
    _fade_start = _charge_end + HOLD_DURATION
    _fade_duration = fire.length - _fade_start
    _init_materials()
    _init_sparks()


func _init_materials() -> void:
    _beam_mat = ShaderMaterial.new()
    _beam_mat.shader = LASER_SHADER
    _beam_mat.set_shader_param("scroll_speed", 6.5)
    _beam_mat.set_shader_param("pulse_amp", 0.28)

    _charge_mat = ShaderMaterial.new()
    _charge_mat.shader = LASER_SHADER
    _charge_mat.set_shader_param("scroll_speed", 1.8)
    _charge_mat.set_shader_param("pulse_amp", 0.14)

    _static_mat = ShaderMaterial.new()
    _static_mat.shader = LASER_SHADER

    _beam_body.material = _beam_mat
    _charge_line.material = _charge_mat
    _end_cap.material = _static_mat
    _charge_ring_outer.material = _static_mat
    _charge_ring_inner.material = _static_mat
    _burst_ring.material = _static_mat
    _muzzle_bloom.material = _static_mat


func _init_sparks() -> void:
    for i in range(SPARK_COUNT):
        var s := Sprite.new()
        s.texture = SPARK_TEXTURE
        s.material = _static_mat
        _sparks_root.add_child(s)
        _sparks.append(s)
        _spark_phases.append(float(i) / float(SPARK_COUNT))
        _spark_angles.append(float(i) * TAU / float(SPARK_COUNT) + 0.35)
        _spark_speeds.append(0.85 + fmod(float(i) * 0.37, 0.55))
        _spark_y_offsets.append(sin(float(i) * 2.3) * 14.0)


func set_range(_min_range: int, max_range: int) -> void:
    _beam_length = max(HITBOX_UNIT_W, float(max_range))
    _hitbox.scale.x = 1.0 + float(max_range) / HITBOX_UNIT_W
    _end_cap.position.x = _beam_length
    _beam_body.scale.x = _beam_length / _beam_body.texture.get_width()
    _charge_line.scale.x = (_beam_length + 96.0) / _charge_line.texture.get_width()
    _beam_mat.set_shader_param("tile_repeat_x", max(1.0, _beam_body.scale.x))
    _charge_mat.set_shader_param("tile_repeat_x", max(1.0, _charge_line.scale.x))


func shoot() -> void:
    _hitbox.active = true
    _hitbox.disable()
    _hitbox.scale.y = 1.0
    _sync_shader_colors()
    _set_charging(true)
    _sparks_root.show()
    _animation_player.play("fire")
    _animation_time_factor = _get_time_factor()
    _animation_player.playback_speed = FIRE_SPEED * _animation_time_factor
    _update_visuals_for_time(0.0)


func _get_time_factor() -> float:
    return _get_enemy_time_factor()


func _physics_process(_delta: float) -> void:
    if _animation_player.is_playing():
        _update_visuals_for_time(_animation_player.current_animation_position)


func _set_charging(charging: bool) -> void:
    _charge_line.visible = charging
    _charge_ring_outer.visible = charging
    _charge_ring_inner.visible = charging
    _beam_body.visible = not charging
    _end_cap.visible = not charging
    _burst_ring.hide()


func _update_visuals_for_time(t: float) -> void:
    _time_phase = t / FIRE_SPEED
    if t < _charge_end:
        _charge_mat.set_shader_param("time_phase", _time_phase)
        _update_charge_phase(t)
        return

    if _charge_line.visible:
        _set_charging(false)
        for spark in _sparks:
            spark.rotation = 0.0
    _beam_mat.set_shader_param("time_phase", _time_phase)
    if t < _fade_start:
        _update_discharge_phase(t)
    else:
        _update_dissipate_phase(t)


func _update_beam(height: float, opacity: float, flash: float) -> void:
    _beam_body.scale.y = height
    _end_cap.scale.y = height
    _beam_body.modulate.a = opacity
    _end_cap.modulate.a = opacity
    _beam_mat.set_shader_param("flash_boost", flash)
    _static_mat.set_shader_param("flash_boost", flash)


func _update_charge_phase(t: float) -> void:
    var p: float = clamp(t / _charge_end, 0.0, 1.0)
    var ease_in: float = p * p
    var ease_out: float = 1.0 - (1.0 - p) * (1.0 - p)

    var pulse_rate: float = lerp(10.0, 34.0, ease_in)
    var pulse: float = 0.84 + 0.16 * sin(_time_phase * pulse_rate)
    var line_scale_y: float = lerp(0.88, 0.24, ease_out) * (1.0 + 0.10 * (1.0 - p) * sin(_time_phase * 14.0))
    _charge_line.scale.y = line_scale_y
    _charge_line.modulate = Color(1.0, 1.0, 1.0, clamp(lerp(0.28, 0.92, ease_out) * pulse, 0.0, 1.0))
    _charge_mat.set_shader_param("flash_boost", smoothstep(0.75, 1.0, p) * 0.45)

    var outer_s: float = lerp(1.18, 0.28, ease_out)
    _charge_ring_outer.scale = Vector2(outer_s, outer_s)
    _charge_ring_outer.rotation = _time_phase * 2.6 + ease_in * 1.8
    _charge_ring_outer.modulate = Color(1.0, 1.0, 1.0, clamp(lerp(0.22, 0.92, p) * pulse, 0.0, 1.0))

    var inner_s: float = lerp(0.82, 0.16, p)
    _charge_ring_inner.scale = Vector2(inner_s, inner_s)
    _charge_ring_inner.rotation = -_time_phase * 3.8 - ease_in * 2.2
    _charge_ring_inner.modulate = Color(1.0, 1.0, 1.0, clamp(smoothstep(0.15, 0.85, p) * 0.88, 0.0, 1.0))

    var bloom_s: float = lerp(0.20, 0.66, ease_out) * (0.94 + 0.06 * sin(_time_phase * 22.0))
    _muzzle_bloom.scale = Vector2(bloom_s, bloom_s)
    _muzzle_bloom.rotation = _time_phase * 1.9
    _muzzle_bloom.modulate = Color(1.0, 1.0, 1.0, clamp(lerp(0.35, 1.0, p), 0.0, 1.0))
    _static_mat.set_shader_param("flash_boost", smoothstep(0.72, 1.0, p) * 0.40)

    for i in range(SPARK_COUNT):
        var s: Sprite = _sparks[i]
        var sp: float = fmod(float(_spark_phases[i]) + _time_phase * 1.45 * float(_spark_speeds[i]), 1.0)
        var inv: float = 1.0 - sp
        var radius: float = lerp(10.0, 74.0, inv * inv)
        var ang: float = float(_spark_angles[i]) + _time_phase * 1.2
        s.position = Vector2(cos(ang), sin(ang)) * radius
        s.rotation = ang
        var fade: float = sin(sp * PI)
        var ss: float = lerp(0.25, 0.85, fade)
        s.scale = Vector2(ss * 1.15, ss * 0.72)
        s.modulate = Color(1.0, 1.0, 1.0, fade * lerp(0.35, 0.95, p))


func _update_discharge_phase(t: float) -> void:
    var dt: float = t - _charge_end
    var open_p: float = clamp(dt / 0.055, 0.0, 1.0)
    var overshoot: float = sin(open_p * PI) * 0.24
    var vib: float = sin(_time_phase * 82.0) * 0.065
    var beam_sy: float = clamp(lerp(0.24, 0.94, open_p) + overshoot + vib, 0.1, 1.35)
    var flash: float = clamp(1.0 - dt / 0.11, 0.0, 1.0) * 0.88

    _update_beam(beam_sy, 1.0, flash)
    var bloom_s: float = lerp(1.24, 0.96, clamp(dt / 0.14, 0.0, 1.0)) + sin(_time_phase * 70.0) * 0.06
    _muzzle_bloom.scale = Vector2(bloom_s, bloom_s)
    _muzzle_bloom.rotation = _time_phase * 6.8
    _muzzle_bloom.modulate = Color(1.0, 1.0, 1.0, 1.0)

    var ring_p: float = clamp(dt / 0.24, 0.0, 1.0)
    if ring_p < 1.0:
        var ring_ease: float = 1.0 - pow(1.0 - ring_p, 2.5)
        _burst_ring.visible = true
        var rs: float = lerp(0.30, 1.65, ring_ease)
        _burst_ring.scale = Vector2(rs, rs)
        _burst_ring.rotation = _time_phase * 3.0
        _burst_ring.modulate = Color(1.0, 1.0, 1.0, clamp((1.0 - ring_p) * 0.95, 0.0, 1.0))
    else:
        _burst_ring.visible = false

    _update_streaks(dt, 1.0)


func _update_dissipate_phase(t: float) -> void:
    var dp: float = clamp((t - _fade_start) / _fade_duration, 0.0, 1.0)
    var remain: float = pow(1.0 - dp, 1.6)
    _burst_ring.hide()
    var width_scale: float = max(0.001, remain)
    _hitbox.scale.y = width_scale
    _update_beam(width_scale * 0.92, min(1.0, remain * 1.35), 0.0)
    var bloom_s: float = max(0.001, remain * 0.94)
    _muzzle_bloom.scale = Vector2(bloom_s, bloom_s)
    _muzzle_bloom.rotation = _time_phase * 5.2
    _muzzle_bloom.modulate = Color(1.0, 1.0, 1.0, remain)
    _update_streaks(t - _charge_end, remain)


func _update_streaks(dt: float, remain: float) -> void:
    if remain <= 0.05:
        _sparks_root.hide()
        return

    var streak_span: float = min(_beam_length, 920.0)
    for i in range(SPARK_COUNT):
        var s: Sprite = _sparks[i]
        var sp: float = fmod(_spark_phases[i] + dt * 5.8 * _spark_speeds[i], 1.0)
        var fade: float = sin(sp * PI)
        var y: float = _spark_y_offsets[i]
        if dt < HOLD_DURATION:
            y *= 0.7 + 0.3 * sin(_time_phase * 30.0 + i)
            s.scale = Vector2(1.45, 0.52) * (0.65 + 0.35 * fade)
            s.modulate.a = fade * 0.95
        else:
            s.scale = Vector2(1.2, 0.45) * remain
            s.modulate.a = fade * remain
        s.position = Vector2(sp * streak_span, y)


func _sync_shader_colors() -> void:
    var base: ShaderMaterial = Utils.projectile_outline_shadermat
    var source: ShaderMaterial = _sprite.material if _sprite.material else base
    var hue = source.get_shader_param("hue")
    var color_a: Color
    var color_b: Color
    if hue != null:
        var tint := Vector3.RIGHT.rotated(Vector3.ONE.normalized(), TAU * float(hue))
        color_a = Color(tint.x, tint.y, tint.z)
        color_b = Color.white
    else:
        color_a = source.get_shader_param("color_A")
        color_b = source.get_shader_param("color_B")

    var opacity: float = source.get_shader_param("alpha")
    var desaturation: float = source.get_shader_param("desaturation")
    for mat in [_beam_mat, _charge_mat, _static_mat]:
        mat.set_shader_param("color_A", color_a)
        mat.set_shader_param("color_B", color_b)
        mat.set_shader_param("alpha", opacity)
        mat.set_shader_param("desaturation", desaturation)

    var highlight: bool = ProgressData.settings.projectile_highlighting
    _beam_mat.set_shader_param("highlight", highlight)
    _charge_mat.set_shader_param("highlight", highlight)
    if not highlight:
        return

    var outline: ShaderMaterial = base if hue != null else source
    for key in ["width", "outline_color_0", "outline_color_1", "outline_color_2", "outline_color_3"]:
        var value = outline.get_shader_param(key)
        if key == "outline_color_0" and value.a <= 0.0:
            value = Color.black
        _beam_mat.set_shader_param(key, value)
        _charge_mat.set_shader_param(key, value)
