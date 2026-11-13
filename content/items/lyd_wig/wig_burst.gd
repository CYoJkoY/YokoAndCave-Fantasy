extends Node2D

const AURA_SHADER: Shader = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/lyd_wig/wig_aura.gdshader")
const FLAME_TEXTURE: Texture = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/lyd_wig/wig_flame.webp")
const BURST_SHADER: Shader = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/lyd_wig/wig_pressure.gdshader")
const TRANSFORM_SOUND: AudioStream = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/lyd_wig/wig_transform.wav")
const DURATION: float = 1.65
const GROUND_DURATION: float = 0.96

var _age: float = 0.0
var _aura: Sprite
var _burst: Polygon2D
var _aura_material: ShaderMaterial
var _burst_material: ShaderMaterial
var _ground: Polygon2D
var _ground_material: ShaderMaterial
var _embers: Array = []


func _ready() -> void:
    # Filled flame planes stay behind the wearer; no contour strokes or fog.
    show_behind_parent = true
    _aura_material = ShaderMaterial.new()
    _aura_material.shader = AURA_SHADER
    _aura = Sprite.new()
    _aura.texture = FLAME_TEXTURE
    _aura.material = _aura_material
    add_child(_aura)
    _burst_material = ShaderMaterial.new()
    _burst_material.shader = BURST_SHADER
    _burst = Polygon2D.new()
    _burst.polygon = PoolVector2Array([
        Vector2(-184, -160), Vector2(184, -160), Vector2(184, 84), Vector2(-184, 84)
    ])
    _burst.material = _burst_material
    add_child(_burst)
    for i in range(12):
        var ember := Polygon2D.new()
        ember.polygon = PoolVector2Array([Vector2(-4, 4), Vector2(2, -16), Vector2(5, -2), Vector2(1, 8)])
        ember.color = Color(1.0, 0.94, 0.65) if i % 3 == 0 else Color(1.0, 0.76, 0.18)
        ember.antialiased = true
        add_child(ember)
        _embers.append(ember)


func play(opacity: float, ground_parent: Node2D, radius: float) -> void:
    _age = 0.0
    SoundManager.play(TRANSFORM_SOUND, -6.0, 0.0, true)
    modulate.a = opacity
    if not is_instance_valid(_ground):
        _ground_material = ShaderMaterial.new()
        _ground_material.shader = BURST_SHADER
        _ground_material.set_shader_param("ground_wave", true)
        _ground = Polygon2D.new()
        _ground.material = _ground_material
        # The TileMap draws before all entity/item containers at the same z-index.
        ground_parent.add_child(_ground)
    var extent: float = radius + 24.0
    _ground.polygon = PoolVector2Array([
        Vector2(-extent, -extent), Vector2(extent, -extent),
        Vector2(extent, extent), Vector2(-extent, extent)
    ])
    _ground.global_transform = Transform2D(0.0, global_position)
    _ground.modulate.a = opacity
    _ground_material.set_shader_param("wave_radius", radius)
    _update_aura()


func cancel() -> void:
    hide()
    _clear_ground()
    queue_free()


func _exit_tree() -> void:
    _clear_ground()


func _clear_ground() -> void:
    if is_instance_valid(_ground):
        _ground.hide()
        _ground.queue_free()
    _ground = null


func _process(delta: float) -> void:
    _age += delta
    if _age >= DURATION:
        queue_free()
        return
    _update_aura()


func _update_aura() -> void:
    var release: float = smoothstep(0.82, 1.57, _age)
    var rise: float = smoothstep(0.0, 0.055, _age)
    _aura_material.set_shader_param("phase", _age)
    _aura_material.set_shader_param("strength", rise)
    _aura_material.set_shader_param("release", release)
    var launch: float = smoothstep(0.025, 0.13, _age)
    var recoil: float = sin(max(0.0, _age - 0.13) * 24.0) * exp(-max(0.0, _age - 0.13) * 6.0)
    var surge: float = exp(-pow((_age - 0.15) / 0.065, 2.0)) * 0.20
    surge += exp(-pow((_age - 0.43) / 0.075, 2.0)) * 0.11
    surge += exp(-pow((_age - 0.70) / 0.08, 2.0)) * 0.07
    var breath: float = sin(_age * 15.0) * sin(_age * 5.0) * 0.04 * rise
    _aura.scale = Vector2((0.88 + 0.12 * launch - recoil * 0.10 - breath - surge * 0.25) * (1.0 - release * 0.24),
        (0.34 + 0.56 * launch + recoil * 0.075 + breath + surge) * (1.0 - release * 0.10))
    # Keep the feet anchored during the initial squash and overshoot.
    _aura.position.y = -112.0 * _aura.scale.y - release * 38.0
    _burst.visible = _age < 0.15
    if _burst.visible:
        _burst_material.set_shader_param("phase", _age)
    if is_instance_valid(_ground):
        _ground.visible = _age < GROUND_DURATION
        if _ground.visible:
            _ground_material.set_shader_param("phase", _age)
    # Fixed trajectories animate filled fragments without touching gameplay RNG.
    for i in range(_embers.size()):
        var ember: Polygon2D = _embers[i]
        var ember_launch: float = 0.045 + float(i % 6) * 0.035
        var elapsed: float = _age - ember_launch
        if elapsed >= 0.68:
            elapsed -= 0.68
        ember.visible = elapsed >= 0.0 and elapsed < 0.68
        if not ember.visible: continue
        var t: float = clamp(elapsed / 0.68, 0.0, 1.0)
        var side: float = -1.0 if i % 2 == 0 else 1.0
        ember.position = Vector2(side * (30.0 + sin(t * PI * 0.70) * 65.0 + sin(float(i) * 2.1) * 13.0),
            -8.0 - (t * 0.42 + t * t * 0.58) * (220.0 + float(i % 3) * 14.0))
        ember.rotation = side * (0.25 - t * 0.65)
        var size: float = (0.50 + float(i % 3) * 0.22) * (1.0 - smoothstep(0.58, 1.0, t))
        ember.scale = Vector2(size, size * (0.75 + t * 0.85))
        ember.modulate.a = rise * smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.65, 1.0, t))
