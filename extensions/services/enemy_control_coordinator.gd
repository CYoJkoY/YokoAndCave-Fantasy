extends Node

const ATTACK_INTERRUPT = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/enemy_attack_interrupt.gd")

var _enemy: Node
var _dance_owner: Node = null
var _motion_owner: Node = null
var _motion_kind: String = ""
var _saved: Dictionary = {}
var _nodes: Array = []
var _body_collisions: Array = []
var _pooled_collisions: Array = []
var _projectile_behaviors: Array = []
var _closing: bool = false
var _deferred_state: Dictionary = {}
var _deferred_revision: int = 0


func _ready() -> void:
    _enemy = get_parent()
    set_physics_process(false)


func acquire_motion(owner: Node, kind: String) -> bool:
    assert(kind == "airborne" or kind == "slam" or kind == "stunned")
    if _closing or _enemy.dead or _enemy._pending_die:
        return false
    if _motion_owner != null and _motion_owner != owner:
        return false
    _begin()
    if _motion_owner == null and _dance_owner != null:
        _dance_owner.fa_control_motion_started()
    _motion_owner = owner
    _motion_kind = kind
    _apply_collisions()
    return true


func acquire_dance(owner: Node) -> bool:
    if _closing or _enemy.dead or _enemy._pending_die:
        return false
    assert(_dance_owner == null or _dance_owner == owner)
    _begin()
    _dance_owner = owner
    if _motion_owner == null:
        _apply_collisions()
    return true


func release(owner: Node) -> void:
    if _closing:
        return
    if _motion_owner == owner:
        _motion_owner = null
        _motion_kind = ""
    if _dance_owner == owner:
        _dance_owner = null
    if _saved.empty():
        return
    if _motion_owner == null and _dance_owner == null:
        _restore(!_enemy.dead and !_enemy._pending_die)
    else:
        _apply_collisions()


func has_motion() -> bool:
    return _motion_owner != null


func blocks_attacks() -> bool:
    return !_saved.empty()


func can_dance(owner: Node) -> bool:
    return !_closing and _dance_owner == owner and _motion_owner == null


func _begin() -> void:
    if !_saved.empty():
        return
    var cancelled_jump: bool = ATTACK_INTERRUPT.interrupt(_enemy)
    _saved = {
        "mode": _get_deferred_state(_enemy, "mode"), "layer": _enemy.collision_layer, "mask": _enemy.collision_mask,
        "can_move": _enemy._can_move, "move_locked": _enemy._move_locked,
        "prevent_contact": _enemy._prevent_contact_damage,
        "body_disabled": _get_deferred_state(_enemy._collision, "disabled"),
        "contact_active": _enemy._hitbox.active, "contact_disabled": _get_deferred_state(_enemy._hitbox._collision, "disabled"),
        "hurtbox_disabled": _get_deferred_state(_enemy._hurtbox._collision, "disabled")
    }
    if cancelled_jump:
        _saved.contact_disabled = false
        _saved.body_disabled = false
    _suspend(_enemy)
    _enemy._can_move = false
    _enemy._move_locked = true
    _set_deferred_state(_enemy, "mode", RigidBody2D.MODE_STATIC)
    clear_velocity()
    set_physics_process(true)


func _suspend(node: Node) -> void:
    if node == self or node == _enemy.effect_behaviors or ATTACK_INTERRUPT.uses_script(node, "projectile.gd"):
        return
    if node == _enemy._burning_timer or node == _enemy._flash_timer or node == _enemy._burning_particles:
        return
    var saved: Dictionary = {"node": node, "process": node.is_processing(), "physics": node.is_physics_processing()}
    if ATTACK_INTERRUPT.uses_script(node, "hitbox.gd") and node != _enemy._hitbox:
        saved.contact_active = node.active
        saved.contact_disabled = _get_deferred_state(node._collision, "disabled")
        node.active = false
        _set_deferred_state(node._collision, "disabled", true)
    if node is CollisionShape2D and node.get_parent() is RigidBody2D and node != _enemy._collision:
        saved.body_disabled = _get_deferred_state(node, "disabled")
        _body_collisions.append(saved)
    if ATTACK_INTERRUPT.uses_script(node, "shooting_attack_behavior.gd"):
        saved.number_projectiles = node.number_projectiles
        node.number_projectiles = 0
        if node.has_method("fa_update_active_projectiles"):
            _projectile_behaviors.append(node)
    if node is Timer:
        saved.paused = node.paused
        node.paused = true
    if node is AnimationPlayer:
        saved.animation_active = node.is_active()
        node.set_active(false)
    _nodes.append(saved)
    if saved.process:
        node.set_process(false)
    if saved.physics:
        node.set_physics_process(false)
    for child in node.get_children():
        _suspend(child)


func _physics_process(delta: float) -> void:
    if _enemy.dead or _enemy._pending_die:
        return
    clear_velocity()
    if _projectile_behaviors.empty():
        return
    var scaled_delta: float = delta * _enemy.get_time_factor()
    for behavior in _projectile_behaviors:
        behavior.fa_update_active_projectiles(scaled_delta)


func _apply_collisions() -> void:
    var forced: bool = _motion_owner != null
    var flying: bool = _motion_kind == "airborne" or _motion_kind == "slam"
    var invulnerable: bool = _motion_kind == "slam"
    _enemy.collision_layer = 0 if invulnerable else _saved.layer
    _enemy.collision_mask = 0 if invulnerable else _saved.mask
    _enemy._prevent_contact_damage = forced or _saved.prevent_contact
    _enemy._hitbox.active = false if forced else _saved.contact_active
    _set_deferred_state(_enemy._hitbox._collision, "disabled", forced or _saved.contact_disabled)
    _set_deferred_state(_enemy._hurtbox._collision, "disabled", invulnerable or _saved.hurtbox_disabled)
    _set_deferred_state(_enemy._collision, "disabled", flying or _saved.body_disabled)
    for saved in _body_collisions:
        if is_instance_valid(saved.node):
            _set_deferred_state(saved.node, "disabled", flying or saved.body_disabled)


func clear_velocity() -> void:
    _enemy.knockback_vector = Vector2.ZERO
    _enemy._current_movement = Vector2.ZERO
    _enemy._last_move_input = Vector2.ZERO
    _enemy._last_knockback_value = Vector2.ZERO
    _enemy._integrate_forces_velocity = Vector2.ZERO
    _enemy.linear_velocity = Vector2.ZERO
    _enemy.angular_velocity = 0.0


func cancel_for_pool() -> void:
    if _closing:
        return
    _closing = true
    var owners: Array = [_motion_owner, _dance_owner]
    _motion_owner = null
    _dance_owner = null
    _motion_kind = ""
    for owner in owners:
        if is_instance_valid(owner):
            owner.fa_control_cancelled()
    if !_saved.empty():
        _restore(false)


func respawn() -> void:
    for saved in _pooled_collisions:
        if is_instance_valid(saved.node):
            _restore_collision(saved)
    _pooled_collisions.clear()
    _enemy._hitbox.active = true
    _set_deferred_state(_enemy._collision, "disabled", false)
    _set_deferred_state(_enemy._hitbox._collision, "disabled", false)
    _set_deferred_state(_enemy._hurtbox._collision, "disabled", false)
    _closing = false


func _restore(alive: bool) -> void:
    set_physics_process(false)
    clear_velocity()
    _set_deferred_state(_enemy, "mode", _saved.mode)
    _enemy.collision_layer = _saved.layer
    _enemy.collision_mask = _saved.mask
    for saved in _nodes:
        var node: Node = saved.node
        if !is_instance_valid(node):
            continue
        if alive:
            _restore_collision(saved)
        elif saved.has("contact_active") or saved.has("body_disabled"):
            _pooled_collisions.append(saved)
            if saved.has("contact_active"):
                node.active = false
                _set_deferred_state(node._collision, "disabled", true)
            if saved.has("body_disabled"):
                _set_deferred_state(node, "disabled", true)
        if saved.has("number_projectiles"):
            node.number_projectiles = saved.number_projectiles
        node.set_process(saved.process)
        node.set_physics_process(saved.physics)
        if node is Timer:
            node.paused = saved.paused
        if node is AnimationPlayer:
            node.set_active(saved.animation_active)
    _enemy._can_move = _saved.can_move if alive else false
    _enemy._move_locked = _saved.move_locked
    _enemy._prevent_contact_damage = _saved.prevent_contact
    _enemy._hitbox.active = _saved.contact_active if alive else false
    _set_deferred_state(_enemy._collision, "disabled", _saved.body_disabled if alive else true)
    _set_deferred_state(_enemy._hitbox._collision, "disabled", _saved.contact_disabled if alive else true)
    _set_deferred_state(_enemy._hurtbox._collision, "disabled", _saved.hurtbox_disabled if alive else true)
    _saved.clear()
    _nodes.clear()
    _body_collisions.clear()
    _projectile_behaviors.clear()


func _restore_collision(saved: Dictionary) -> void:
    if saved.has("contact_active"):
        saved.node.active = saved.contact_active
        _set_deferred_state(saved.node._collision, "disabled", saved.contact_disabled)
    if saved.has("body_disabled"):
        _set_deferred_state(saved.node, "disabled", saved.body_disabled)


func _get_deferred_state(node: Node, property: String):
    var id: int = node.get_instance_id()
    if _deferred_state.has(id) and _deferred_state[id].has(property):
        return _deferred_state[id][property][0]
    return node.get(property)


func _set_deferred_state(node: Node, property: String, value) -> void:
    # A new control can start before the previous deferred restore reaches the node.
    # Read the latest requested value until its own write has completed.
    _deferred_revision += 1
    var id: int = node.get_instance_id()
    if !_deferred_state.has(id):
        _deferred_state[id] = {}
    _deferred_state[id][property] = [value, _deferred_revision]
    node.set_deferred(property, value)
    call_deferred("_forget_deferred_state", id, property, _deferred_revision)


func _forget_deferred_state(id: int, property: String, revision: int) -> void:
    if !_deferred_state.has(id) or !_deferred_state[id].has(property):
        return
    if _deferred_state[id][property][1] != revision:
        return
    _deferred_state[id].erase(property)
    if _deferred_state[id].empty():
        _deferred_state.erase(id)


func _exit_tree() -> void:
    cancel_for_pool()
