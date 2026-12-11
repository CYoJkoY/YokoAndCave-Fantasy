extends Pet

const A135_EFFECT = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/a135/a135_effect.gd")
const CLOAK_SHADER = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/a135_cloak.shader")
const RIFLE_SOUND = preload("res://weapons/ranged/smg/gun_submachine_auto_shot_03.wav")
const LASER_SOUND = preload("res://weapons/ranged/laser_gun/gun_silenced_sniper1_shot_04v2.wav")
const TARGET_REFRESH_FRAMES: float = 12.0
const AIM_LOCK_FRAMES: float = 6.0
const MOVE_ACCELERATION: float = 650.0
const MOVE_BRAKING: float = 950.0
const LASER_RECOVERY: float = 0.36

var _effect: PetEffect
var _current_weapon_stats: RangedWeaponStats = RangedWeaponStats.new()
var _laser_stats: RangedWeaponStats = RangedWeaponStats.new()
var _damage_tracking_id_hash: int = Keys.empty_hash
var _cooldown: float = 0.0
var _shots_fired: int = 0
var _charging: bool = false
var _charge_left: float = 0.0
var _aim_angle: float = 0.0
var _attack_target: Node2D = null
var _target_refresh: float = 0.0
var _velocity: Vector2 = Vector2.ZERO
var _wander_position: Vector2 = Vector2.ZERO
var _wander_left: float = 0.0
var _strafe_side: float = 1.0
var _strafe_left: float = 0.0
var _strafe_blend: float = 1.0
var _wander_wait: float = 0.0
var _idle_aim: float = 0.0
var _recovery_left: float = 0.0

onready var _visuals: Node2D = $Animation

# ══════════════════════════════════════════ Lifecycle ══════════════════════════════════════════ #
func init(zone_min_pos: Vector2, zone_max_pos: Vector2, p_players_ref: Array = [], entity_spawner_ref = null) -> void:
    .init(zone_min_pos, zone_max_pos, p_players_ref, entity_spawner_ref)
    _damage_tracking_id_hash = Keys.generate_hash("item_fantasy_a135")
    _strafe_side = -1.0 if randf() < 0.5 else 1.0
    _strafe_blend = _strafe_side


func update_data(effect: PetEffect) -> void:
    .update_data(effect)
    _effect = effect
    reload_data()
    _end_of_wave = false
    _charging = false
    _charge_left = 0.0
    _shots_fired = 0
    _attack_target = null
    _target_refresh = 0.0
    _velocity = Vector2.ZERO
    _wander_left = 0.0
    _wander_wait = 0.0
    _recovery_left = 0.0
    _strafe_left = 0.0
    _strafe_blend = _strafe_side
    _idle_aim = _aim_angle
    _cooldown = _current_weapon_stats.cooldown
    _animation_player.stop()
    _visuals.reset()
    _set_outlines()


func should_data_be_reload() -> bool:
    return true


func reload_data() -> void:
    _current_weapon_stats = WeaponService.init_ranged_pet_stats(_effect.weapon_stats, player_index)
    _laser_stats = WeaponService.init_ranged_pet_stats(_effect.laser_weapon_stats, player_index)
    _current_weapon_stats.burning_data.from = self
    _laser_stats.burning_data.from = self


func set_current_stats(new_stats: Array) -> void:
    _current_weapon_stats = new_stats[0].duplicate()
    _laser_stats = new_stats[1].duplicate()
    _current_weapon_stats.burning_data = new_stats[0].burning_data.duplicate()
    _laser_stats.burning_data = new_stats[1].burning_data.duplicate()
    _current_weapon_stats.burning_data.from = self
    _laser_stats.burning_data.from = self


func get_stats() -> Array:
    return [_current_weapon_stats, _laser_stats]


func _set_outlines(alpha: float = 1.0, desaturation: float = 0.0) -> void:
    ._set_outlines(alpha, desaturation)
    if sprite.material == null:
        var material := ShaderMaterial.new()
        material.shader = CLOAK_SHADER
        material.set_shader_param("texture_size", sprite.texture.get_size())
        sprite.material = material
    _visuals.sync_weapon_outline(sprite.material)


func end_of_wave_callback() -> void:
    _charging = false
    _charge_left = 0.0
    _shots_fired = 0
    _attack_target = null
    _recovery_left = 0.0
    _wander_wait = 0.0
    _idle_aim = _aim_angle
    _visuals.settle()
    .end_of_wave_callback()


func die(args: Entity.DieArgs = Utils.default_die_args) -> void:
    _charging = false
    _visuals.hide_weapon()
    .die(args)


func _integrate_forces(state: Physics2DDirectBodyState) -> void:
    state.transform.origin = global_position
    state.linear_velocity = Vector2.ZERO


func update_animation(_movement: Vector2) -> void:
    pass

# ══════════════════════════════════════════ Combat ══════════════════════════════════════════ #
func _physics_process(delta: float) -> void:
    if dead:
        return
    if _end_of_wave:
        _steer_velocity(Vector2.ZERO, delta)
        _advance_position(delta)
        _visuals.animate(delta, _velocity, _aim_angle, 0.0, false, 0, true)
        return

    var ticks: float = Utils.physics_one(delta)
    _cooldown = max(0.0, _cooldown - ticks)
    _target_refresh -= ticks
    if _target_refresh <= 0.0:
        _refresh_target()

    _move_autonomously(delta)
    if _has_target() and (!_charging or _charge_left > AIM_LOCK_FRAMES):
        var target_angle: float = (_target_position(_attack_target) - _visuals.get_muzzle_position()).angle()
        _aim_angle = lerp_angle(_aim_angle, target_angle, min(1.0, delta * 16.0))
    elif !_charging and _velocity.length_squared() > 100.0:
        _aim_angle = lerp_angle(_aim_angle, _velocity.angle(), 1.0 - exp(-delta * 4.0))
    elif !_charging and !_has_target():
        _aim_angle = lerp_angle(_aim_angle, _idle_aim, 1.0 - exp(-delta * 2.5))

    var charge_progress: float = 0.0
    if _charging:
        _charge_left = max(0.0, _charge_left - ticks)
        charge_progress = 1.0 - _charge_left / A135_EFFECT.CHARGE_FRAMES
    _visuals.animate(delta, _velocity, _aim_angle, charge_progress, _charging, _shots_fired, !_has_target())

    if _charging:
        if _charge_left <= 0.0:
            _fire_laser()
    elif _cooldown <= 0.0 and _has_target():
        var offset: Vector2 = _target_position(_attack_target) - _visuals.get_muzzle_position()
        if offset.length_squared() <= pow(_current_weapon_stats.max_range, 2):
            if abs(wrapf(offset.angle() - _aim_angle, -PI, PI)) < 0.16:
                _fire_rifle()


func _fire_rifle() -> void:
    var aim_error: float = max(0.0, 1.0 - _current_weapon_stats.accuracy)
    var direction: float = _aim_angle + rand_range(-aim_error, aim_error)
    _spawn_shot(_current_weapon_stats, direction, true)
    SoundManager2D.play(RIFLE_SOUND, global_position, -13.0, 0.08)
    _visuals.kick(false)
    _cooldown = _current_weapon_stats.cooldown
    _shots_fired += 1
    if _shots_fired == A135_EFFECT.RIFLE_SHOTS:
        _charging = true
        _charge_left = A135_EFFECT.CHARGE_FRAMES


func _fire_laser() -> void:
    _spawn_shot(_laser_stats, _aim_angle, false)
    SoundManager2D.play(LASER_SOUND, global_position, -5.0, 0.04)
    _visuals.kick(true)
    _velocity -= Vector2.RIGHT.rotated(_aim_angle) * 150.0
    _recovery_left = LASER_RECOVERY
    _charging = false
    _shots_fired = 0
    _cooldown = _current_weapon_stats.cooldown


func _spawn_shot(weapon_stats: RangedWeaponStats, direction: float, multiple: bool) -> void:
    var count: int = max(1, weapon_stats.nb_projectiles) if multiple else 1
    var muzzle: Vector2 = _visuals.get_muzzle_position()
    var spread: float = weapon_stats.projectile_spread if multiple else 0.0
    var args := WeaponServiceSpawnProjectileArgs.new()
    args.from_player_index = player_index
    args.damage_tracking_key_hash = _damage_tracking_id_hash
    for _i in range(count):
        var shot_angle: float = direction + rand_range(-spread, spread)
        args.knockback_direction = Vector2.RIGHT.rotated(shot_angle)
        WeaponService.spawn_projectile(muzzle, weapon_stats, shot_angle, self, args)


func _has_target() -> bool:
    return _can_target(_attack_target)


func _can_target(enemy: Node2D) -> bool:
    return is_instance_valid(enemy) and !enemy.dead and !enemy._pending_die \
        and !enemy._prevent_targeting and !enemy._is_charmed and !enemy._hurtbox.is_disabled()


func _target_position(enemy: Node2D) -> Vector2:
    return enemy.aim_shape.global_position if enemy.aim_shape != null else enemy._hurtbox.global_position


func _refresh_target() -> void:
    _target_refresh = TARGET_REFRESH_FRAMES
    var search_squared: float = pow(max(800.0, _current_weapon_stats.max_range + 260.0), 2)
    var muzzle: Vector2 = _visuals.get_muzzle_position()
    var retained = _attack_target if _has_target() else null
    var retained_squared: float = search_squared
    if retained != null:
        retained_squared = muzzle.distance_squared_to(_target_position(retained))
        if retained_squared > search_squared:
            retained = null
    if _charging and retained != null:
        return
    var nearest = retained
    var nearest_squared: float = retained_squared if retained != null else search_squared
    for enemy in _entity_spawner_ref.get_all_enemies(false):
        if !_can_target(enemy):
            continue
        var distance_squared: float = muzzle.distance_squared_to(_target_position(enemy))
        if distance_squared < nearest_squared:
            nearest_squared = distance_squared
            nearest = enemy
    var firing_squared: float = pow(_current_weapon_stats.max_range, 2)
    if retained != null and nearest != retained and nearest_squared >= retained_squared * 0.64:
        if retained_squared <= firing_squared or nearest_squared > firing_squared:
            nearest = retained
    _attack_target = nearest

# ══════════════════════════════════════════ Movement ══════════════════════════════════════════ #
func _move_autonomously(delta: float) -> void:
    _wander_left -= delta
    _strafe_left -= delta
    _recovery_left = max(0.0, _recovery_left - delta)
    if _strafe_left <= 0.0:
        _strafe_left = rand_range(1.1, 2.2)
        _strafe_side *= -1.0
    _strafe_blend = lerp(_strafe_blend, _strafe_side, 1.0 - exp(-delta * 4.5))

    var desired: Vector2 = Vector2.ZERO
    var owner_position: Vector2 = players_ref[player_index].global_position
    if _has_target():
        _wander_wait = 0.0
        var toward_enemy: Vector2 = _target_position(_attack_target) - _visuals.get_muzzle_position()
        var distance: float = toward_enemy.length()
        var direction: Vector2 = toward_enemy.normalized()
        var firing_range: float = _current_weapon_stats.max_range
        # Keep the muzzle inside firing range before committing to lateral movement.
        var preferred: float = min(320.0, firing_range * 0.65)
        desired = direction * clamp((distance - preferred) / min(100.0, preferred), -1.0, 1.0)
        var strafe_weight: float = clamp((firing_range - distance) / (firing_range - preferred), 0.0, 1.0)
        desired += direction.tangent() * _strafe_blend * 0.55 * strafe_weight
    elif _wander_wait > 0.0:
        _wander_wait = max(0.0, _wander_wait - delta)
        if _wander_wait == 0.0:
            _pick_wander_position()
    else:
        var toward_goal: Vector2 = _wander_position - global_position
        if _wander_left <= 0.0 or (toward_goal.length() < 14.0 and _velocity.length() < 38.0):
            _wander_wait = rand_range(0.4, 0.9)
            _idle_aim = _aim_angle + rand_range(-0.28, 0.28)
        else:
            desired = toward_goal.normalized() * 0.55 * smoothstep(0.0, 110.0, toward_goal.length())

    if global_position.distance_squared_to(owner_position) > 620.0 * 620.0:
        _wander_wait = 0.0
        desired = (owner_position - global_position).normalized()
    var recovery: float = 1.0 - _recovery_left / LASER_RECOVERY
    var speed: float = get_move_speed() * (0.08 if _charging else lerp(0.45, 1.0, recovery))
    _steer_velocity(desired.clamped(1.0) * speed, delta)
    _advance_position(delta)


func _steer_velocity(wanted_velocity: Vector2, delta: float) -> void:
    var braking: bool = wanted_velocity.length_squared() < _velocity.length_squared() or _velocity.dot(wanted_velocity) < 0.0
    var response: float = MOVE_BRAKING if braking else MOVE_ACCELERATION
    if _recovery_left > 0.0:
        response *= lerp(0.4, 1.0, 1.0 - _recovery_left / LASER_RECOVERY)
    _velocity = _velocity.move_toward(wanted_velocity, delta * response)


func _advance_position(delta: float) -> void:
    var previous: Vector2 = global_position
    var next_position: Vector2 = previous + _velocity * delta
    global_position = Vector2(clamp(next_position.x, _min_pos.x, _max_pos.x),
        clamp(next_position.y, _min_pos.y, _max_pos.y))
    _velocity = (global_position - previous) / max(delta, 0.001)


func _pick_wander_position() -> void:
    _wander_left = rand_range(3.0, 5.0)
    var offset: Vector2 = Vector2.RIGHT.rotated(rand_range(-PI, PI)) * rand_range(160.0, 440.0)
    var point: Vector2 = players_ref[player_index].global_position + offset
    _wander_position = Vector2(clamp(point.x, _min_pos.x, _max_pos.x), clamp(point.y, _min_pos.y, _max_pos.y))
