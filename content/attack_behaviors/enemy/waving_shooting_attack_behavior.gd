extends ShootingAttackBehavior

const FANTASY_SHOOTING_CONTEXT = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/shooting_context_service.gd")

export(PackedScene) var prediction_line_scene = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/specials/enemy/prediction_line/prediction_line.tscn")
var prediction_line_pool_id: int = Keys.empty_hash
export(float) var prediction_line_time = 3.0
export(float) var prediction_line_precision = 0.1
export(float) var prediction_line_duration = 1.0
export(Color) var prediction_line_color = Color.red
export(float) var prediction_line_width = 30.0
export(float) var wave_range = 100.0
export(float) var wave_speed = 1.0
export(int) var bullets_per_frame = 2

var _shoot_token: int = 0

onready var main: Main = Utils.get_scene_node()

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func _ready() -> void:
    if prediction_line_scene: prediction_line_pool_id = Keys.generate_hash(prediction_line_scene.resource_path)

func reset() -> void:
    fa_interrupt_attack()

func fa_interrupt_attack() -> void:
    _shoot_token += 1
    .reset()
    _recovery_cooldown = 0

func physics_process(delta: float) -> void:
    if _current_initial_cooldown > 0:
        _current_initial_cooldown = _current_initial_cooldown - Utils.physics_one(delta)
        return

    _current_cd = _current_cd - Utils.physics_one(delta)

    if !_parent.is_playing_shoot_animation() and _current_cd <= 0 and Utils.is_between(_parent.global_position.distance_to(_parent.current_target.global_position), min_range, max_range):
        _parent._animation_player.playback_speed = attack_anim_speed
        _parent._animation_player.play(_parent.shoot_animation_name)
        emit_signal("shot")

func shoot() -> void:
    _shoot_token += 1
    if !FANTASY_SHOOTING_CONTEXT.has_live_context(self, main): return

    var target_pos = _parent.current_target.global_position
    var base_randomization = rand_range(-base_direction_randomization, base_direction_randomization)

    if base_direction_constant_spread:
        if alternate_between_base_direction_spread:
            if _last_base_direction_spread < 0: base_randomization = base_direction_randomization
            else: base_randomization = - base_direction_randomization
        else: base_randomization = Utils.get_rand_element([-base_direction_randomization, base_direction_randomization])
        _last_base_direction_spread = base_randomization

    if shoot_in_unit_direction: target_pos = _parent.global_position + _parent.get_movement()

    var base_pos = 0.0

    if constant_spread_rand_base_pos > 0.0: base_pos = rand_range(0.0, constant_spread_rand_base_pos)

    var rand_rot = rand_range(-random_rotation, random_rotation)
    _current_cd = cooldown
    _fantasy_distribute_shots(target_pos, base_randomization, base_pos, rand_rot, _shoot_token)

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func _fantasy_distribute_shots(target_pos: Vector2, base_randomization: float, base_pos: float, rand_rot: float, token: int) -> void:
    var speed: int = 0
    var bullets_this_frame = 0

    for i in range(number_projectiles):
        if token != _shoot_token or !FANTASY_SHOOTING_CONTEXT.has_live_context(self, main): return

        var pos: Vector2 = get_projectile_spawn_pos(target_pos, i, base_pos)
        var base_rot = (target_pos - _parent.global_position).angle() + base_randomization
        var rot = rand_range(base_rot - projectile_spread, base_rot + projectile_spread)
        
        speed = projectile_speed
        if speed_change_after_each_projectile != 0: speed += speed_change_after_each_projectile * i

        if random_direction: rot = rand_range(-PI, PI)

        if constant_spread and number_projectiles > 1:
            var chunk = (2 * projectile_spread) / (number_projectiles - 1)
            var start = base_rot - projectile_spread
            rot = start + (i * chunk)

        if shoot_away_from_unit:
            var away_pos = pos
            if rand_rot != 0.0: away_pos = get_new_target_pos(away_pos, rand_rot)
            rot = (away_pos - _parent.global_position).angle()

        if shoot_towards_unit:
            var towards_pos = _parent.global_position
            if rand_rot != 0.0: towards_pos = get_new_target_pos(towards_pos, rand_rot)
            rot = (towards_pos - pos).angle()

        if shoot_from_proj_pos_towards_player:
            var player_pos = _parent.current_target.global_position
            if rand_rot != 0.0: player_pos = get_new_target_pos(player_pos, rand_rot)
            rot = (player_pos - pos).angle()

        var spd_with_random = int(rand_range(speed - projectile_speed_randomization, speed + projectile_speed_randomization))
        var projectile = spawn_projectile(rot, pos, spd_with_random)
        projectile.set_wave_motion(wave_range, wave_speed)
        _fantasy_spawn_prediction_line(pos, projectile.velocity)

        bullets_this_frame += 1

        if bullets_this_frame < bullets_per_frame: continue

        var tree := get_tree()
        yield(tree, "idle_frame")
        if tree.paused:
            yield(tree.create_timer(0.0, false), "timeout")
        bullets_this_frame = 0

    if token == _shoot_token and FANTASY_SHOOTING_CONTEXT.has_live_context(self, main): _shots_taken += 1

func _fantasy_spawn_prediction_line(pos: Vector2, velocity: Vector2) -> void:
    var prediction_line: Node = main.get_node_from_pool(prediction_line_pool_id, main._effects)
    if !is_instance_valid(prediction_line):
        prediction_line = prediction_line_scene.instance()
        main.add_effect(prediction_line)
        var _error: int = prediction_line.connect("duration_timeout", self , "fa_on_DurationTimer_timeout", [prediction_line])

    prediction_line.already_recycle = false
    prediction_line.points = fa_get_prediction_points(pos, velocity, prediction_line_time, prediction_line_precision)
    prediction_line.default_color = prediction_line_color
    prediction_line.width = prediction_line_width

    prediction_line.draw_prediction(prediction_line_duration)

# ══════════════════════════════════════════ Method ══════════════════════════════════════════ #
func fa_on_DurationTimer_timeout(prediction_line: Line2D) -> void:
    if prediction_line.already_recycle: return

    prediction_line.already_recycle = true
    main.add_node_to_pool(prediction_line, prediction_line_pool_id)

func fa_get_prediction_points(start_pos: Vector2, velocity: Vector2, time: float, precision: float) -> PoolVector2Array:
    var points: PoolVector2Array = PoolVector2Array()
    var forward: Vector2 = velocity.normalized()
    var perpendicular: Vector2 = forward.rotated(PI / 2.0)
    
    var t: float = 0.0
    while t <= time:
        var linear_pos: Vector2 = start_pos + velocity * t
        var wave_offset: Vector2 = perpendicular * wave_range * sin(wave_speed * TAU * t)

        points.append(linear_pos + wave_offset)
        t += precision
        
    return points
