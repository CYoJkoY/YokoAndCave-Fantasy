extends Node2D

const BEAM_TEXTURE_WIDTH: float = 256.0
const FIRE_PROGRESS_THRESHOLD: float = 0.84

onready var _conduits: Array = [
    $Conduits/Conduit0,
    $Conduits/Conduit1,
    $Conduits/Conduit2,
    $Conduits/Conduit3,
    $Conduits/Conduit4,
    $Conduits/Conduit5
]
onready var _nexus: Node2D = $Nexus
onready var _nexus_glow: Sprite = $Nexus/Glow
onready var _optical_corona: Sprite = $Nexus/OpticalCorona
onready var _nexus_flare: Sprite = $Nexus/Flare
onready var _focus_motes: CPUParticles2D = $Nexus/FocusMotes
onready var _timer: Timer = $Timer

var _duration: float = 0.28
var _elapsed: float = 0.0
var _source_towers: Array = []
var _source_positions: Array = []
var _lead_tower: Node = null
var _focus_pos: Vector2 = Vector2.ZERO
var _active_count: int = 0
var _nexus_base_scale: float = 1.0
var _climax_triggered: bool = false
var _climax_owner: Node = null
var _climax_method: String = ""
var _climax_args: Array = []

func _ready() -> void:
    reset()

func reset() -> void:
    hide()
    set_process(false)
    set_as_toplevel(true)
    position = Vector2.ZERO
    modulate = Color.white
    _elapsed = 0.0
    _source_towers = []
    _source_positions = []
    _lead_tower = null
    _active_count = 0
    _climax_triggered = false
    _climax_owner = null
    _climax_method = ""
    _climax_args = []
    for conduit in _conduits:
        conduit.visible = false
    _nexus.visible = false
    _focus_motes.emitting = false

func start_relay(
    support_towers: Array,
    lead_tower: Node,
    duration: float,
    climax_owner: Node = null,
    climax_method: String = "",
    climax_args: Array = []
) -> void:
    _duration = max(0.18, duration)
    _elapsed = 0.0
    modulate.a = 1.0
    _lead_tower = lead_tower
    _focus_pos = _get_tower_muzzle(lead_tower, Vector2.ZERO)
    _source_towers = []
    _source_positions = []
    for tower in support_towers:
        if _source_towers.size() >= _conduits.size():
            break
        if is_instance_valid(tower) and !tower.dead:
            _source_towers.push_back(tower)
            _source_positions.push_back(_get_tower_muzzle(tower, _focus_pos))

    _active_count = _source_positions.size()
    _nexus_base_scale = 0.85 + float(_active_count) * 0.09
    _climax_triggered = false
    _climax_owner = climax_owner
    _climax_method = climax_method
    _climax_args = climax_args

    for i in range(_conduits.size()):
        _conduits[i].visible = i < _active_count

    _nexus.position = _focus_pos
    _nexus.visible = true
    _focus_motes.restart()
    _focus_motes.emitting = true

    _update_geometry()
    _update_visuals(0.0)

    _timer.wait_time = _duration + 0.08
    _timer.start()
    show()
    set_process(true)

func _process(delta: float) -> void:
    _elapsed += delta
    if is_instance_valid(_lead_tower) and !_lead_tower.dead:
        _focus_pos = _get_tower_muzzle(_lead_tower, _focus_pos)
    for i in range(_active_count):
        var tower: Node = _source_towers[i]
        if is_instance_valid(tower) and !tower.dead:
            _source_positions[i] = _get_tower_muzzle(tower, _source_positions[i])
    _update_geometry()

    var progress: float = clamp(_elapsed / _duration, 0.0, 1.0)
    if !_climax_triggered and progress >= FIRE_PROGRESS_THRESHOLD:
        _climax_triggered = true
        if _climax_method != "" and is_instance_valid(_climax_owner) and _climax_owner.has_method(_climax_method):
            _climax_owner.callv(_climax_method, _climax_args)
            _climax_owner = null
            _climax_method = ""
            _climax_args = []

    _update_visuals(progress)

func _get_tower_muzzle(tower: Node, fallback: Vector2) -> Vector2:
    if is_instance_valid(tower) and "_muzzle" in tower and is_instance_valid(tower._muzzle):
        return tower._muzzle.global_position
    if is_instance_valid(tower) and tower is Node2D:
        return tower.global_position
    return fallback

func _update_geometry() -> void:
    _nexus.position = _focus_pos
    for i in range(_active_count):
        var conduit: Sprite = _conduits[i]
        var from_pos: Vector2 = _source_positions[i]
        var delta_vec: Vector2 = _focus_pos - from_pos
        var length: float = max(12.0, delta_vec.length())
        conduit.position = (from_pos + _focus_pos) * 0.5
        conduit.rotation = delta_vec.angle()
        conduit.scale = Vector2(length / BEAM_TEXTURE_WIDTH, 0.24 + float(i % 2) * 0.04)
        conduit.material.set_shader_param("beam_length", length)

func _update_visuals(progress: float) -> void:
    var proj_opacity: float = ProgressData.settings.projectile_opacity
    var exp_opacity: float = ProgressData.settings.explosion_opacity

    for i in range(_active_count):
        var conduit: Sprite = _conduits[i]
        var mat: ShaderMaterial = conduit.material
        mat.set_shader_param("phase", _elapsed)
        mat.set_shader_param("progress", progress)
        conduit.modulate = Color(1.0, 1.0, 1.0, proj_opacity)

    var peak_burst: float = exp(-pow((progress - FIRE_PROGRESS_THRESHOLD) / 0.14, 2.0))
    var charge_in: float = smoothstep(0.0, 0.22, progress)
    var fade_out: float = 1.0 - smoothstep(FIRE_PROGRESS_THRESHOLD, 1.0, progress)
    var env: float = charge_in * max(fade_out, peak_burst * 0.65)

    _optical_corona.scale = Vector2.ONE * (1.25 + peak_burst * 0.35) * _nexus_base_scale
    _optical_corona.modulate = Color(1.0, 1.0, 1.0, exp_opacity)
    _optical_corona.material.set_shader_param("phase", _elapsed)
    _optical_corona.material.set_shader_param("progress", progress)

    _nexus_glow.scale = Vector2.ONE * (0.64 + progress * 0.42 + peak_burst * 0.52) * _nexus_base_scale
    _nexus_glow.modulate = Color(1.0, 0.92, 0.62, (0.42 + peak_burst * 0.48) * env * exp_opacity)

    _nexus_flare.scale = Vector2.ONE * (0.42 + peak_burst * 0.90) * _nexus_base_scale
    _nexus_flare.rotation = -progress * 1.6
    _nexus_flare.modulate = Color(1.0, 0.99, 0.92, (0.48 + peak_burst * 0.52) * env * exp_opacity)
    _focus_motes.modulate.a = exp_opacity

func _on_Timer_timeout() -> void:
    var main = Utils.get_scene_node()
    if is_instance_valid(main):
        main.add_node_to_pool(self, get_meta("pool_id"))
    reset()
