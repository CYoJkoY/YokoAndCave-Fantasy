extends Pet

const TARGET_REFRESH_INTERVAL: float = 0.1
const MOVEMENT_REFRESH_INTERVAL: float = 0.2

export(String) var damage_tracking_id = ""
var _damage_tracking_id_hash: int = Keys.empty_hash
export(bool) var has_shoot_anim = false

onready var _target_behavior_shape: Node = $"TargetBehavior/Range/CollisionShape2D"
onready var _muzzle: Position2D = $"Muzzle"

var _base_weapon_stats: RangedWeaponStats = RangedWeaponStats.new()
var _current_weapon_stats: RangedWeaponStats = RangedWeaponStats.new()

var _targets_in_range: Array = []
var _current_target: Array = []

var _cooldown: float = 0.0
var _is_shooting: bool = false
var _next_proj_rotation = 0
var _target_refresh_left: float = 0.0
var _movement_refresh_left: float = 0.0

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func init(zone_min_pos: Vector2, zone_max_pos: Vector2, p_players_ref: Array = [], entity_spawner_ref = null) -> void:
    .init(zone_min_pos, zone_max_pos, p_players_ref, entity_spawner_ref)
    _damage_tracking_id_hash = Keys.generate_hash(damage_tracking_id)

func update_data(effect: PetEffect) -> void:
    .update_data(effect)
    _base_weapon_stats = effect.weapon_stats

    reload_data()

    _cooldown = _current_weapon_stats.cooldown
    _movement_refresh_left = 0.0

func should_data_be_reload() -> bool:
    return true

func reload_data():
    var args := WeaponServiceInitStatsArgs.new()
    _current_weapon_stats = WeaponService.init_ranged_pet_stats(_base_weapon_stats, player_index, false, args)
    _current_weapon_stats.burning_data.from = self
    _target_behavior_shape.shape.radius = Utils.ncl_get_range_with_detection(_base_weapon_stats.max_range)
    
func set_current_stats(stats: Array) -> void:
    _current_weapon_stats = stats[0]
    _current_weapon_stats.burning_data.from = self
    _target_behavior_shape.shape.radius = Utils.ncl_get_range_with_detection(_base_weapon_stats.max_range)

func get_stats() -> Array:
    return [_current_weapon_stats]

func _physics_process(delta) -> void:
    if dead: return

    _movement_refresh_left -= delta
    if _movement_refresh_left <= 0.0 or !is_instance_valid(current_target) or current_target.dead:
        _current_target_behavior.update_target()
        _movement_refresh_left = MOVEMENT_REFRESH_INTERVAL

    var attack_was_ready: bool = _cooldown <= 0.0
    _cooldown -= Utils.physics_one(delta)
    if _cooldown > 0.0 or _is_shooting: return

    _target_refresh_left -= delta
    if !attack_was_ready or _target_refresh_left <= 0.0:
        _refresh_current_target()

    if !should_shoot(_cooldown, _current_target): return
    
    if has_shoot_anim: _animation_player.play("shoot")
    else: shoot()

func should_shoot(cooldown: float, current_target: Array) -> bool:
    return (cooldown <= 0 and
        !_is_shooting and
        (
            current_target.size() > 0
            and is_instance_valid(current_target[0])
            and Utils.is_between(current_target[1], _current_weapon_stats.min_range, _current_weapon_stats.max_range)
        )
    )

func _refresh_current_target() -> void:
    _current_target = Utils.get_nearest(_targets_in_range, _muzzle.global_position, _current_weapon_stats.min_range)
    _target_refresh_left = TARGET_REFRESH_INTERVAL

func shoot() -> void:
    var weapon_point: Vector2 = _muzzle.global_position
    if _current_target.size() == 0 or !is_instance_valid(_current_target[0]):
        _is_shooting = false
        return

    _is_shooting = true

    var target_dir = (_current_target[0].global_position - global_position).angle()
    var accuracy: float = _current_weapon_stats.accuracy
    var accuracy_factor = rand_range(-1 + accuracy, 1 - accuracy)
    _next_proj_rotation = target_dir + accuracy_factor
    
    _spawn_projectile(weapon_point)

    if has_shoot_anim: return

    _cooldown = _current_weapon_stats.cooldown
    _is_shooting = false

# ══════════════════════════════════════════ Method ══════════════════════════════════════════ #
func _spawn_projectile(position: Vector2) -> void:
    for _i in range(_current_weapon_stats.nb_projectiles):
        var spread: float = _current_weapon_stats.projectile_spread
        var proj_rotation: float = rand_range(_next_proj_rotation - spread, _next_proj_rotation + spread)

        var args := WeaponServiceSpawnProjectileArgs.new()
        args.knockback_direction = Vector2(cos(proj_rotation), sin(proj_rotation))
        args.from_player_index = player_index
        args.damage_tracking_key_hash = _damage_tracking_id_hash
        
        WeaponService.spawn_projectile(position, _current_weapon_stats, proj_rotation, self , args)

func _on_AnimationPlayer_animation_finished(anim_name: String) -> void:
    if anim_name == "shoot" and !dead:
        _cooldown = _current_weapon_stats.cooldown
        _is_shooting = false
        _animation_player.play("idle")

func _on_TargetTriggerZone_body_entered(body):
    if Utils.fa_should_ignore_tree(player_index, body): return
    if !_targets_in_range.has(body):
        _targets_in_range.push_back(body)
    _target_refresh_left = 0.0
    if !body.is_connected("died", self, "on_target_died"):
        var _error = body.connect("died", self, "on_target_died")

func _on_TargetTriggerZone_body_exited(body):
    _remove_target(body)

func on_target_died(target: Node2D, _args: Entity.DieArgs) -> void:
    _remove_target(target)

func _remove_target(target: Node2D) -> void:
    _disconnect_target(target)
    _targets_in_range.erase(target)
    if _current_target.size() > 0 and _current_target[0] == target:
        _current_target.clear()
    _target_refresh_left = 0.0

func _disconnect_target(target: Node2D) -> void:
    if is_instance_valid(target) and target.is_connected("died", self, "on_target_died"):
        target.disconnect("died", self, "on_target_died")

func _exit_tree() -> void:
    for target in _targets_in_range:
        _disconnect_target(target)
    _targets_in_range.clear()
    _current_target.clear()
    _target_refresh_left = 0.0
