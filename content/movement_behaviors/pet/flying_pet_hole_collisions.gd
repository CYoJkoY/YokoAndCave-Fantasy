extends Node

func _enter_tree() -> void:
    get_tree().connect("node_added", self, "_on_node_added")
    _add_existing_holes(Utils.get_scene_node()._gpe_container)


func _exit_tree() -> void:
    get_tree().disconnect("node_added", self, "_on_node_added")


func _add_existing_holes(node: Node) -> void:
    _on_node_added(node)
    for child in node.get_children():
        _add_existing_holes(child)


func _on_node_added(node: Node) -> void:
    if node is Hole:
        get_parent().add_collision_exception_with(node as PhysicsBody2D)
