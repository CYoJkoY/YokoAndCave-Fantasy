extends Pet

const A135_EFFECT = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/a135/a135_effect.gd")
const CLOAK_SHADER = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/a135/a135_cloak.shader")
const RIFLE_SOUND = preload("res://weapons/ranged/smg/gun_submachine_auto_shot_03.wav")
const LASER_SOUND = preload("res://weapons/ranged/laser_gun/gun_silenced_sniper1_shot_04v2.wav")
const TARGET_REFRESH_FRAMES: float = 12.0
const AIM_LOCK_FRAMES: float = 6.0
const RETURN_DISTANCE: float = 620.0
const RESUME_DISTANCE: float = 520.0
const TARGET_SWITCH_RATIO: float = 0.8
const MOVE_ACCELERATION: float = 650.0

var _effect: PetEffect
var _current_weapon_stats: RangedWeaponStats = RangedWeaponStats.new()
var _laser_stats: RangedWeaponStats = RangedWeaponStats.new()
var _damage_tracking_id_hash: int = Keys.empty_hash
var _cooldown: float = 0.0
var _shots_fired: int = 0
var _aim_angle: float = 0.0
var _attack_target: Node2D = null
var _target_refresh: float = 0.0
var _velocity: Vector2 = Vector2.ZERO
var _returning_to_owner: bool = false
var _aim_point: Vector2
var _wander_position: Vector2 = Vector2.ZERO
var _wander_left: float = 0.0
var _strafe_side: float = 1.0

onready var _visuals: Node2D = $Animation


func init(zone_min_pos: Vector2, zone_max_pos: Vector2, p_players_ref: Array = [], entity_spawner_ref = null) -> void:
    .init(zone_min_pos, zone_max_pos, p_players_ref, entity_spawner_ref)
    _damage_tracking_id_hash = Keys.generate_hash("item_fantasy_a135")
    _strafe_side = -1.0 if randf() < 0.5 else 1.0


func update_data(effect: PetEffect) -> void:
    .update_data(effect)
    _effect = effect
    reload_data()
    _end_of_wave = false
    _shots_fired = 0
    _attack_target = null
    _target_refresh = 0.0
    _velocity = Vector2.ZERO
    _returning_to_owner = false
    _wander_left = 0.0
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
    _shots_fired = 0
    _attack_target = null
    _visuals.settle()
    .end_of_wave_callback()


func die(args: Entity.DieArgs = Utils.default_die_args) -> void:
    _visuals.hide_weapon()
    .die(args)


func _integrate_forces(state: Physics2DDirectBodyState) -> void:
    state.transform.origin = global_position
    state.linear_velocity = Vector2.ZERO


func update_animation(_movement: Vector2) -> void:
    pass


func _physics_process(delta: float) -> void:
    if dead:
        return
    if _end_of_wave:
        _advance_position(Vector2.ZERO, delta)
        _visuals.animate(delta, _velocity, _aim_angle, 0.0, 0, true)
        return

    var ticks: float = Utils.physics_one(delta)
    var charging: bool = _shots_fired == A135_EFFECT.RIFLE_SHOTS
    _cooldown = max(0.0, _cooldown - ticks)
    var has_target: bool = _can_target(_attack_target)
    _target_refresh -= ticks
    if !has_target and _target_refresh <= 0.0:
        _attack_target = _find_target(null)
        has_target = _attack_target != null
        _target_refresh = TARGET_REFRESH_FRAMES
    elif has_target and _target_refresh <= 0.0:
        _target_refresh = TARGET_REFRESH_FRAMES
        if !charging:
            _attack_target = _find_target(_attack_target)
            has_target = _attack_target != null

    var target: Vector2 = _target_position(_attack_target) if has_target else Vector2.ZERO
    _move_autonomously(delta, has_target, target, charging)

    if has_target and (!charging or _cooldown > AIM_LOCK_FRAMES):
        var target_angle: float = (target - _visuals.get_aim_origin()).angle()
        _aim_angle = target_angle if _cooldown <= 0.0 else lerp_angle(_aim_angle, target_angle, min(1.0, delta * 16.0))
        _aim_point = target
    elif !charging and _velocity.length_squared() > 100.0:
        _aim_angle = lerp_angle(_aim_angle, _velocity.angle(), min(1.0, delta * 4.0))

    if _cooldown <= 0.0 and (charging or has_target):
        var muzzle: Vector2 = _visuals.get_muzzle_position()
        var offset: Vector2 = _aim_point - muzzle
        var fire_angle: float = _aim_angle if offset.length_squared() < 64.0 * 64.0 else offset.angle()
        if charging:
            _fire_laser(muzzle, _aim_angle)
        elif offset.length_squared() <= pow(_current_weapon_stats.max_range, 2):
            _fire_rifle(muzzle, fire_angle)

    var charge_progress: float = 1.0 - _cooldown / A135_EFFECT.CHARGE_FRAMES if charging else 0.0
    _visuals.animate(delta, _velocity, _aim_angle, charge_progress, _shots_fired, !has_target)


func _fire_rifle(muzzle: Vector2, angle: float) -> void:
    var aim_error: float = max(0.0, 1.0 - _current_weapon_stats.accuracy)
    var direction: float = angle + rand_range(-aim_error, aim_error)
    _spawn_shot(muzzle, _current_weapon_stats, direction, true)
    SoundManager2D.play(RIFLE_SOUND, global_position, -13.0, 0.08)
    _visuals.kick(false)
    _shots_fired += 1
    _cooldown = A135_EFFECT.CHARGE_FRAMES if _shots_fired == A135_EFFECT.RIFLE_SHOTS else _current_weapon_stats.cooldown


func _fire_laser(muzzle: Vector2, direction: float) -> void:
    _spawn_shot(muzzle, _laser_stats, direction, false)
    SoundManager2D.play(LASER_SOUND, global_position, -5.0, 0.04)
    _visuals.kick(true)
    _strafe_side *= -1.0
    _velocity -= Vector2.RIGHT.rotated(direction) * 150.0
    _shots_fired = 0
    _cooldown = _current_weapon_stats.cooldown


func _spawn_shot(muzzle: Vector2, weapon_stats: RangedWeaponStats, direction: float, multiple: bool) -> void:
    var count: int = max(1, weapon_stats.nb_projectiles) if multiple else 1
    var spread: float = weapon_stats.projectile_spread if multiple else 0.0
    var args := WeaponServiceSpawnProjectileArgs.new()
    args.from_player_index = player_index
    args.damage_tracking_key_hash = _damage_tracking_id_hash
    for _i in range(count):
        var shot_angle: float = direction + rand_range(-spread, spread)
        args.knockback_direction = Vector2.RIGHT.rotated(shot_angle)
        WeaponService.spawn_projectile(muzzle, weapon_stats, shot_angle, self, args)


func _can_target(enemy: Node2D) -> bool:
    return Utils.fa_can_target_enemy(player_index, enemy) and not enemy._prevent_targeting and not enemy._hurtbox.is_disabled()


func _target_position(enemy: Node2D) -> Vector2:
    return enemy.aim_shape.global_position if enemy.aim_shape != null else enemy._hurtbox.global_position


func _find_target(current: Node2D) -> Node2D:
    var origin: Vector2 = _visuals.get_aim_origin()
    var nearest_squared: float = pow(max(800.0, _current_weapon_stats.max_range + 260.0), 2)
    var nearest: Node2D = null
    var current_squared: float = nearest_squared
    if current != null:
        current_squared = origin.distance_squared_to(_target_position(current))
        if current_squared <= nearest_squared:
            nearest = current
            nearest_squared = current_squared
    var firing_squared: float = pow(_current_weapon_stats.max_range, 2)
    for enemy in _entity_spawner_ref.get_all_enemies(false):
        if enemy == current or !_can_target(enemy):
            continue
        var distance_squared: float = origin.distance_squared_to(_target_position(enemy))
        var current_out_of_range: bool = current != null and current_squared > firing_squared
        var candidate_in_range: bool = distance_squared <= firing_squared
        var switch_threshold: float = current_squared * TARGET_SWITCH_RATIO * TARGET_SWITCH_RATIO
        if distance_squared < nearest_squared and (nearest == null or !current_out_of_range or candidate_in_range or distance_squared < switch_threshold):
            nearest_squared = distance_squared
            nearest = enemy
    return nearest


func _move_autonomously(delta: float, has_target: bool, target: Vector2, charging: bool) -> void:
    var desired: Vector2
    var to_owner: Vector2 = players_ref[player_index].global_position - global_position
    var follow_distance: float = RESUME_DISTANCE if _returning_to_owner else RETURN_DISTANCE
    _returning_to_owner = to_owner.length_squared() > follow_distance * follow_distance
    if _returning_to_owner:
        desired = to_owner.normalized()
    elif has_target:
        var offset: Vector2 = target - _visuals.get_aim_origin()
        var direction: Vector2 = offset.normalized()
        var preferred: float = min(320.0, _current_weapon_stats.max_range * 0.65)
        desired = direction * clamp((offset.length() - preferred) / 100.0, -1.0, 1.0)
        desired += direction.tangent() * _strafe_side * 0.55
        desired = desired.clamped(1.0)
    else:
        _wander_left -= delta
        if _wander_left <= 0.0:
            _pick_wander_position()
        desired = ((_wander_position - global_position) / 110.0).clamped(1.0) * 0.55

    var speed: float = get_move_speed() * (0.08 if charging else 1.0)
    _advance_position(desired * speed, delta)


func _advance_position(wanted_velocity: Vector2, delta: float) -> void:
    _velocity = _velocity.move_toward(wanted_velocity, delta * MOVE_ACCELERATION)
    var previous: Vector2 = global_position
    global_position = _clamp_position(previous + _velocity * delta)
    _velocity = (global_position - previous) / max(delta, 0.001)


func _pick_wander_position() -> void:
    _wander_left = rand_range(3.0, 5.0)
    var offset: Vector2 = Vector2.RIGHT.rotated(rand_range(-PI, PI)) * rand_range(160.0, 440.0)
    var point: Vector2 = players_ref[player_index].global_position + offset
    _wander_position = _clamp_position(point)


func _clamp_position(point: Vector2) -> Vector2:
    return Vector2(clamp(point.x, _min_pos.x, _max_pos.x), clamp(point.y, _min_pos.y, _max_pos.y))
