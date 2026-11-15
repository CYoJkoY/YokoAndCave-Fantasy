extends Node

signal completed

const SHADER = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/pipi_cat/scene/pipi_cat_exit_dissolve.shader")

var running: bool = false
var _sprites: Array = []
var _shadow: Sprite
var _material: ShaderMaterial = null
var _base_materials: Array = []
var _duration: float = 0.9
var _shadow_fade_ratio: float = 0.7
var _shadow_alpha: float = 1.0
var _elapsed: float = 0.0


func _ready() -> void:
    set_process(false)


func setup(sprites: Array, shadow: Sprite) -> void:
    _sprites = sprites
    _shadow = shadow


func start(duration: float, shadow_fade_ratio: float, star_sharpness: float,
        edge_softness: float, edge_width: float, edge_color: Color) -> void:
    if running:
        return
    running = true
    _elapsed = 0.0
    _duration = max(0.05, duration)
    _shadow_fade_ratio = max(0.01, shadow_fade_ratio)
    _shadow_alpha = _shadow.modulate.a
    if _material == null:
        _material = ShaderMaterial.new()
        _material.shader = SHADER
    _material.set_shader_param("star_sharpness", star_sharpness)
    _material.set_shader_param("edge_softness", edge_softness)
    _material.set_shader_param("edge_width", edge_width)
    _material.set_shader_param("edge_color", edge_color)
    _material.set_shader_param("progress", 0.0)
    _base_materials.clear()
    for sprite in _sprites:
        _base_materials.append(sprite.material)
        sprite.material = _material
    set_process(true)


func _process(delta: float) -> void:
    _elapsed += delta
    var ratio: float = clamp(_elapsed / _duration, 0.0, 1.0)
    var eased: float = ratio * ratio * (3.0 - 2.0 * ratio)
    _material.set_shader_param("progress", eased)
    _shadow.modulate.a = _shadow_alpha * (1.0 - clamp(eased / _shadow_fade_ratio, 0.0, 1.0))
    if ratio >= 1.0:
        running = false
        set_process(false)
        for sprite in _sprites:
            sprite.visible = false
        _shadow.visible = false
        emit_signal("completed")


func reset() -> void:
    running = false
    set_process(false)
    _elapsed = 0.0
    for i in range(_base_materials.size()):
        _sprites[i].material = _base_materials[i]
    _base_materials.clear()
    _shadow.visible = true
    _shadow.modulate.a = 1.0
