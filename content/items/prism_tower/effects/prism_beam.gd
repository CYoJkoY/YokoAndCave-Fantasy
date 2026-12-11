extends Node2D

const LIGHT_SPEED: float = 6909.09
const BEAM_TEXTURE_WIDTH: float = 256.0

onready var _afterglow: Sprite = $Afterglow
onready var _shaft: Sprite = $Shaft
onready var _muzzle: Sprite = $Muzzle
onready var _impact: Node2D = $Impact
onready var _impact_glow: Sprite = $Impact/Glow
onready var _impact_flare: Sprite = $Impact/Flare
onready var _sparks: CPUParticles2D = $Impact/Sparks
onready var _timer: Timer = $Timer

var _duration: float = 0.26
var _delay: float = 0.0
var _elapsed: float = 0.0
var _arrival_time: float = 0.032
var _with_flash: bool = true
var _impact_triggered: bool = false
var _line_color: Color = Color(1.0, 0.94, 0.68, 1.0)
var _glow_color: Color = Color(0.65, 0.85, 1.0, 0.45)
var _base_scale_y: float = 0.55
var _impact_scale: float = 1.0
var _flare_base_rot: float = 0.0
var _impact_callback_owner: Node = null
var _impact_callback_method: String = ""
var _impact_callback_args: Array = []

func _ready() -> void:
    reset()

func reset() -> void:
    hide()
    set_process(false)
    set_as_toplevel(true)
    position = Vector2.ZERO
    rotation = 0.0
    scale = Vector2.ONE
    modulate = Color.white
    _elapsed = 0.0
    _delay = 0.0
    _impact_triggered = false
    _impact_callback_owner = null
    _impact_callback_method = ""
    _impact_callback_args = []
    _shaft.visible = false
    _afterglow.visible = false
    _muzzle.visible = false
    _impact.visible = false
    _sparks.emitting = false

func set_impact_callback(owner_node: Node, method_name: String, args: Array = []) -> void:
    _impact_callback_owner = owner_node
    _impact_callback_method = method_name
    _impact_callback_args = args

func show_beam(
    from_pos: Vector2,
    to_pos: Vector2,
    width: float,
    line_color: Color,
    glow_color: Color,
    duration: float,
    with_flash: bool,
    prism_mix: float = 1.0,
    delay: float = 0.0
) -> void:
    _duration = max(0.14, duration)
    _delay = max(0.0, delay)
    _elapsed = 0.0
    _with_flash = with_flash
    _impact_triggered = false
    _impact_callback_owner = null
    _impact_callback_method = ""
    _impact_callback_args = []
    _line_color = line_color
    _glow_color = glow_color
    modulate.a = 1.0

    var delta_vec: Vector2 = to_pos - from_pos
    var length: float = max(8.0, delta_vec.length())
    global_position = from_pos
    rotation = delta_vec.angle()

    _arrival_time = clamp(length / LIGHT_SPEED, 0.0198, 0.0572)
    _base_scale_y = clamp(width / 13.0, 0.24, 1.85)
    _impact_scale = clamp(width / 8.0, 0.45, 2.2)
    _flare_base_rot = rand_range(0.0, TAU)

    var scale_x: float = length / BEAM_TEXTURE_WIDTH
    _shaft.position = Vector2(length * 0.5, 0.0)
    _shaft.scale = Vector2(scale_x, _base_scale_y)
    _afterglow.position = Vector2(length * 0.5, 0.0)
    _afterglow.scale = Vector2(scale_x, _base_scale_y * 1.50)

    _muzzle.position = Vector2.ZERO
    _muzzle.rotation = rand_range(-0.4, 0.4)
    _muzzle.scale = Vector2(0.46, 0.34) * _impact_scale

    _impact.position = Vector2(length, 0.0)
    _impact.rotation = -rotation
    _impact_glow.scale = Vector2.ONE * (0.48 * _impact_scale)
    _impact_flare.scale = Vector2.ONE * (0.52 * _impact_scale)
    _impact_flare.rotation = _flare_base_rot
    _sparks.scale_amount = 0.28 * min(1.5, _impact_scale)
    _sparks.color = Color(line_color.r, line_color.g, line_color.b, 0.95)
    _sparks.emitting = false

    var mat: ShaderMaterial = _shaft.material
    mat.set_shader_param("beam_length", length)
    mat.set_shader_param("travel_time", _arrival_time)
    mat.set_shader_param("prism_mix", prism_mix)
    mat.set_shader_param("beam_tint", line_color)
    mat.set_shader_param("phase", 0.0)
    mat.set_shader_param("fade", 0.0)

    _shaft.visible = _delay <= 0.0
    _afterglow.visible = _delay <= 0.0
    _muzzle.visible = _delay <= 0.0
    _impact.visible = false

    _timer.wait_time = _delay + _duration + 0.06
    _timer.start()
    show()
    set_process(true)
    if _delay <= 0.0:
        _update_visuals(0.0)

func _process(delta: float) -> void:
    _elapsed += delta
    if _elapsed < _delay:
        return
    var local_time: float = _elapsed - _delay
    if local_time >= _duration:
        _trigger_impact()
        _shaft.visible = false
        _afterglow.visible = false
        _muzzle.visible = false
        _impact_glow.modulate.a = 0.0
        _impact_flare.modulate.a = 0.0
        return
    _update_visuals(local_time)

func _update_visuals(t: float) -> void:
    var proj_opacity: float = ProgressData.settings.projectile_opacity
    var exp_opacity: float = ProgressData.settings.explosion_opacity
    var progress: float = clamp(t / _duration, 0.0, 1.0)

    var rise: float = smoothstep(0.0, 0.022, t)
    var fade: float = pow(1.0 - smoothstep(0.05, _duration, t), 1.25)
    var env: float = rise * fade

    _shaft.visible = true
    _afterglow.visible = true
    _muzzle.visible = true

    var mat: ShaderMaterial = _shaft.material
    mat.set_shader_param("phase", t)
    mat.set_shader_param("fade", env)
    _shaft.scale.y = _base_scale_y * (0.78 + 0.34 * env)
    _shaft.modulate = Color(1.0, 1.0, 1.0, proj_opacity)

    var afterglow_alpha: float = smoothstep(_arrival_time * 0.5, _arrival_time + 0.04, t) * pow(1.0 - progress, 1.65)
    _afterglow.modulate = Color(_glow_color.r, _glow_color.g, _glow_color.b, afterglow_alpha * 0.34 * proj_opacity)

    var muzzle_env: float = smoothstep(0.0, 0.014, t) * pow(1.0 - progress, 2.2)
    _muzzle.modulate = Color(
        lerp(_line_color.r, 1.0, 0.55),
        lerp(_line_color.g, 1.0, 0.55),
        lerp(_line_color.b, 1.0, 0.55),
        muzzle_env * 0.92 * exp_opacity
    )
    _muzzle.scale = Vector2(0.46, 0.34) * _impact_scale * (0.85 + (1.0 - muzzle_env) * 0.35)

    if t >= _arrival_time:
        _trigger_impact()

        if _with_flash:
            _impact.visible = true
            var impact_t: float = t - _arrival_time
            var impact_dur: float = max(0.08, _duration - _arrival_time)
            var imp_prog: float = clamp(impact_t / impact_dur, 0.0, 1.0)
            var imp_env: float = smoothstep(0.0, 0.015, impact_t) * pow(1.0 - imp_prog, 1.6)

            _impact_glow.modulate = Color(_line_color.r, _line_color.g, _line_color.b, imp_env * 0.58 * exp_opacity)
            _impact_glow.scale = Vector2.ONE * (0.44 + imp_prog * 0.42) * _impact_scale
            _impact_flare.modulate = Color(
                lerp(_line_color.r, 1.0, 0.65),
                lerp(_line_color.g, 1.0, 0.65),
                lerp(_line_color.b, 1.0, 0.65),
                imp_env * 0.95 * exp_opacity
            )
            _impact_flare.scale = Vector2.ONE * (0.42 + imp_prog * 0.36) * _impact_scale
            _impact_flare.rotation = _flare_base_rot + impact_t * 2.2
            _sparks.modulate.a = exp_opacity

func _trigger_impact() -> void:
    if _impact_triggered:
        return
    _impact_triggered = true
    if _with_flash:
        _sparks.restart()
        _sparks.emitting = true
    if _impact_callback_method != "" and is_instance_valid(_impact_callback_owner) and _impact_callback_owner.has_method(_impact_callback_method):
        _impact_callback_owner.callv(_impact_callback_method, _impact_callback_args)
    _impact_callback_owner = null
    _impact_callback_method = ""
    _impact_callback_args = []

func _on_Timer_timeout() -> void:
    var main = Utils.get_scene_node()
    if is_instance_valid(main):
        main.add_node_to_pool(self, get_meta("pool_id"))
    reset()
