extends Node2D

const SOUL_ICON = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/stats/soul/soul_icon.webp")
const SOUL_SHADER = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/ui/soul_indicator/soul_indicator.gdshader")
const STACK_FONT = preload("res://resources/fonts/actual/base/font_26_outline.tres")
const ICON_SIZE: float = 36.0

var _icon: Sprite = null
var _stack_label: Label = null

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #
func _ready() -> void:
    position = Vector2(0.0, -96.0)
    z_index = 100
    _icon = Sprite.new()
    _icon.texture = SOUL_ICON
    _icon.scale = Vector2.ONE * (ICON_SIZE / SOUL_ICON.get_height())
    var icon_material: ShaderMaterial = ShaderMaterial.new()
    icon_material.shader = SOUL_SHADER
    _icon.material = icon_material
    add_child(_icon)

    _stack_label = Label.new()
    _stack_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _stack_label.rect_position = Vector2(-10.0, 3.0)
    _stack_label.rect_size = Vector2(32.0, 24.0)
    _stack_label.align = Label.ALIGN_RIGHT
    var font: DynamicFont = STACK_FONT.duplicate()
    font.size = 18
    _stack_label.add_font_override("font", font)
    add_child(_stack_label)
    hide()

# ══════════════════════════════════════════ Methods ══════════════════════════════════════════ #
func fa_update(stacks: int, remaining: float) -> void:
    visible = stacks > 0
    _stack_label.text = str(stacks)
    _icon.material.set_shader_param("remaining", clamp(remaining, 0.0, 1.0))
