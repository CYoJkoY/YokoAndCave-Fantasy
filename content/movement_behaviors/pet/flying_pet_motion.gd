extends Reference

const MIN_RADIUS: float = 90.0
const ARRIVE_DISTANCE: float = 40.0
const TURN_LIMIT: float = 2.4
const CATCH_UP_MAX_FACTOR: float = 2.5
const TIME_MIN: float = 2.5
const TIME_MAX: float = 4.5

var target: Vector2 = Vector2.ZERO
var _angle: float = 0.0
var _timer: float = 0.0


func reset(position: Vector2) -> void:
    target = position
    _angle = rand_range(-PI, PI)
    _timer = 0.0


func get_velocity(pet: Node2D, delta: float, radius: float, padding: float, speed: float) -> Vector2:
    var anchor: Vector2 = _get_anchor(pet)
    var distance: float = pet.global_position.distance_to(anchor)
    var speed_factor: float = 1.0
    if distance > radius:
        target = clamp_position(anchor + (pet.global_position - anchor).normalized() * radius, padding)
        _timer = 0.0
        speed_factor = clamp(distance / radius, 1.0, CATCH_UP_MAX_FACTOR)
    else:
        _timer -= delta
        if _timer <= 0.0 or pet.global_position.distance_squared_to(target) < ARRIVE_DISTANCE * ARRIVE_DISTANCE:
            pick_target(pet, radius, padding)
    return pet.global_position.direction_to(target) * (speed * speed_factor)


func pick_target(pet: Node2D, radius: float, padding: float) -> void:
    _angle += rand_range(-TURN_LIMIT, TURN_LIMIT)
    var offset: Vector2 = Vector2(cos(_angle), sin(_angle)) * rand_range(min(MIN_RADIUS, radius), radius)
    target = clamp_position(_get_anchor(pet) + offset, padding)
    _timer = rand_range(TIME_MIN, TIME_MAX)


func _get_anchor(pet: Node2D) -> Vector2:
    if pet.player_index >= 0 and pet.player_index < pet.players_ref.size():
        var owner: Player = pet.players_ref[pet.player_index]
        if is_instance_valid(owner):
            return owner.global_position
    return (ZoneService.current_zone_min_position + ZoneService.current_zone_max_position) * 0.5


static func clamp_position(position: Vector2, padding: float) -> Vector2:
    return Vector2(
        clamp(position.x, ZoneService.current_zone_min_position.x + padding, ZoneService.current_zone_max_position.x - padding),
        clamp(position.y, ZoneService.current_zone_min_position.y + padding, ZoneService.current_zone_max_position.y - padding)
    )


static func move_within_zone(pet: Node2D, velocity: Vector2, delta: float, padding: float) -> Vector2:
    var next_position: Vector2 = pet.global_position + velocity * delta
    var clamped_position: Vector2 = clamp_position(next_position, padding)
    if clamped_position.x != next_position.x:
        velocity.x = 0.0
    if clamped_position.y != next_position.y:
        velocity.y = 0.0
    pet.global_position = clamped_position
    return velocity


static func place_shadow(shadow: Sprite, position: Vector2, size: Vector2, alpha: float) -> void:
    shadow.global_transform = Transform2D(Vector2(size.x, 0.0), Vector2(0.0, size.y), position)
    shadow.modulate.a = alpha
