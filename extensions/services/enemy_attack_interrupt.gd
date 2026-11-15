extends Reference

static func interrupt(enemy: Node) -> bool:
    var cancelled_jump: bool = false
    var animation: String = enemy._animation_player.current_animation
    var attack_active: bool = animation != "" and animation != "idle" and animation != "RESET"
    for behavior in enemy._all_attack_behaviors:
        if uses_script(behavior, "charging_attack_behavior.gd"):
            var charging: bool = !behavior._unlock_move_timer.is_stopped() or !behavior._recovery_timer.is_stopped()
            if charging or (behavior == enemy._current_attack_behavior and attack_active):
                enemy.bonus_speed = 0
                enemy.mass = behavior._original_mass
                attack_active = true
            behavior.reset()
            behavior._recovery_timer.stop()
        elif uses_script(behavior, "jump_attack_behavior.gd"):
            if behavior._is_jumping or behavior._has_landed:
                cancelled_jump = true
                if behavior._is_jumping:
                    var progress: float = clamp((behavior._jump_timer - behavior.jump_delay) / behavior.jump_duration, 0.0, 1.0)
                    enemy.global_position = behavior._start_position.linear_interpolate(behavior._target_position, progress)
                enemy._collision.set_deferred("disabled", false)
                enemy._prevent_contact_damage = false
                enemy._hitbox.enable()
                attack_active = true
                behavior.reset()
        elif uses_script(behavior, "shooting_attack_behavior.gd"):
            if behavior._recovery_cooldown > 0:
                attack_active = true
            if behavior.has_method("fa_interrupt_attack"):
                behavior.fa_interrupt_attack()
            else:
                behavior.reset()
                behavior._recovery_cooldown = 0
        elif !uses_script(behavior, "spawning_attack_behavior.gd") and !uses_script(behavior, "detect_evolution_attack_behavior.gd"):
            behavior.reset()
    enemy.fa_on_attack_interrupted()
    if attack_active:
        enemy._can_move = true
        enemy._move_locked = false
    enemy._animation_player.play("idle")
    enemy._animation_player.advance(0.0)
    enemy._animation_player.playback_speed = enemy._idle_playback_speed
    return cancelled_jump


static func uses_script(node: Node, filename: String) -> bool:
    var script: Script = node.get_script()
    while script != null:
        if script.resource_path.ends_with("/" + filename):
            return true
        script = script.get_base_script()
    return false
