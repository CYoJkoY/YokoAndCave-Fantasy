extends Node

const GRADIENT = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/ui/gradient/gradient.gdshader")

var target: Control
var original_material: Material
var gradient_material: ShaderMaterial
var active: bool = false

func _ready() -> void:
    target = get_parent()
    gradient_material = ShaderMaterial.new()
    gradient_material.shader = GRADIENT
    target.connect("resized", self, "_update_width")

func apply(soft_background: bool = false, color_start: Color = Color("ad5aff"), color_end: Color = Color("ff3b3b")) -> void:
    if !active:
        original_material = target.material
        active = true
    gradient_material.set_shader_param("soft_background", soft_background)
    gradient_material.set_shader_param("color_start", color_start)
    gradient_material.set_shader_param("color_end", color_end)
    target.material = gradient_material
    _update_width()

func clear() -> void:
    if !active: return
    target.material = original_material
    active = false

func _update_width() -> void:
    gradient_material.set_shader_param("control_size", target.rect_size)
