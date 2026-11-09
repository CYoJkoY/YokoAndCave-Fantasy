extends Reference

const BINDING = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/ui/gradient/gradient_binding.gd")

static func clear(control: Control) -> void:
    var binding: Node = control.get_node_or_null("FantasyGradient")
    if binding != null: binding.clear()

static func apply(control: Control, soft_background: bool = false, color_start: Color = Color("ad5aff"), color_end: Color = Color("ff3b3b")) -> void:
    var binding: Node = control.get_node_or_null("FantasyGradient")
    if binding == null:
        binding = BINDING.new()
        binding.name = "FantasyGradient"
        control.add_child(binding)
    binding.apply(soft_background, color_start, color_end)
