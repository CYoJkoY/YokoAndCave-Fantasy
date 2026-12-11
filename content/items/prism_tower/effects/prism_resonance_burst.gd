extends Node2D

const DURATION: float = 0.4301

onready var _core_glow: Sprite = $CoreGlow
onready var _shockwave: Sprite = $Shockwave
onready var _flare: Sprite = $Flare
onready var _motes: CPUParticles2D = $PrismMotes
onready var _timer: Timer = $Timer

var _duration: float = DURATION
var _elapsed: float = 0.0
var _radius: float = 95.0
var _flare_base_rot: float = 0.0

func _ready() -> void:
    reset()

func reset() -> void:
    hide()
    set_process(false)
    set_as_toplevel(true)
    position = Vector2.ZERO
    modulate = Color.white
    _elapsed = 0.0
    _core_glow.visible = false
    _shockwave.visible = false
    _flare.visible = false
    _motes.emitting = false

func start_burst(pos: Vector2, radius: float) -> void:
    global_position = pos
    modulate.a = 1.0
    _radius = max(36.0, radius)
    _elapsed = 0.0
    _flare_base_rot = rand_range(0.0, TAU)

    var wave_scale: float = (_radius * 2.55) / 128.0
    _shockwave.scale = Vector2.ONE * wave_scale
    _shockwave.material.set_shader_param("progress", 0.0)
    _shockwave.material.set_shader_param("seed", rand_range(0.0, TAU))
    _shockwave.visible = true

    _core_glow.visible = true
    _flare.rotation = _flare_base_rot
    _flare.visible = true

    _motes.emission_sphere_radius = max(12.0, _radius * 0.25)
    _motes.modulate.a = ProgressData.settings.explosion_opacity
    _motes.restart()
    _motes.emitting = true

    _timer.wait_time = _duration + 0.08
    _timer.start()
    show()
    set_process(true)
    _update_visuals(0.0)

func _process(delta: float) -> void:
    _elapsed += delta
    var progress: float = clamp(_elapsed / _duration, 0.0, 1.0)
    _update_visuals(progress)

func _update_visuals(progress: float) -> void:
    var exp_opacity: float = ProgressData.settings.explosion_opacity
    var open: float = 1.0 - pow(1.0 - progress, 2.8)
    var fade: float = pow(1.0 - progress, 1.45)

    _shockwave.visible = progress < 1.0
    _shockwave.modulate = Color(1.0, 1.0, 1.0, exp_opacity)
    _shockwave.material.set_shader_param("progress", progress)

    _core_glow.visible = fade > 0.01
    _core_glow.scale = Vector2.ONE * ((_radius * 2.15) / 128.0) * (0.58 + open * 0.62)
    _core_glow.modulate = Color(1.0, 0.94, 0.72, fade * 0.64 * exp_opacity)

    var flare_env: float = pow(1.0 - progress, 1.9)
    _flare.visible = flare_env > 0.01
    _flare.scale = Vector2.ONE * ((_radius * 2.25) / 128.0) * (0.68 + open * 0.60)
    _flare.rotation = _flare_base_rot - progress * 1.4
    _flare.modulate = Color(1.0, 0.98, 0.92, flare_env * 0.95 * exp_opacity)

func _on_Timer_timeout() -> void:
    var main = Utils.get_scene_node()
    if is_instance_valid(main):
        main.add_node_to_pool(self, get_meta("pool_id"))
    reset()
