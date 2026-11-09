extends Node2D

const BEAM_SCENE: PackedScene = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/visual_effects/prismatic_beam/prismatic_beam.tscn")
const EFFECT = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/inmo_soul_crystal/inmo_soul_crystal_effect.gd")
const TINT: Color = Color(0.48, 0.82, 1.0)
const HALF_WIDTH: float = 32.0

var _player: Player

func fire(player: Player, base_damage: int) -> void:
    _player = player
    set_as_toplevel(true)
    global_transform = Transform2D(0.0, player.global_position)
    var enemies: Array = Utils.get_scene_node()._entity_spawner.get_all_enemies(false)
    var target: Enemy = null
    var nearest: float = INF
    var length: float = ZoneService.get_current_zone_rect().size.length()
    for enemy in enemies:
        if not _is_target(enemy): continue
        var distance: float = global_position.distance_squared_to(enemy._hurtbox._collision.global_position)
        if distance < nearest:
            nearest = distance
            target = enemy
    var offset: Vector2 = Vector2.ZERO
    if target != null:
        offset = target._hurtbox._collision.global_position - global_position
    var direction: Vector2 = offset.normalized() if offset.length_squared() > 0.001 else Vector2.RIGHT.rotated(rand_range(0.0, TAU))
    var beam: Node2D = BEAM_SCENE.instance()
    beam.monochrome = true
    beam.follow_emitter = false
    beam.impact_enabled = false
    var _error: int = beam.connect("finished", self, "queue_free")
    add_child(beam)
    beam.fire(self, global_position + direction * length, 0.75, TINT)

    # Test the entire ray against actual hurtbox shapes, without a physics-query hit cap.
    var ray: RectangleShape2D = RectangleShape2D.new()
    ray.extents = Vector2(length * 0.5, HALF_WIDTH)
    var ray_transform := Transform2D(direction.angle(), global_position + direction * length * 0.5)
    var damage: int = Utils.ncl_get_dmg_with_scaling_stats(base_damage,
        [[Utils.stat_fantasy_soul_hash, EFFECT.SOUL_SCALING]], player.player_index)
    var args: TakeDamageArgs = Utils.ncl_create_custom_damage_args(player.player_index, TINT)
    args.from = player
    for enemy in enemies:
        if not _is_target(enemy): continue
        var collision: CollisionShape2D = enemy._hurtbox._collision
        if not ray.collide(ray_transform, collision.shape, collision.global_transform): continue
        var result: Array = enemy.take_damage(damage, args)
        RunData.add_tracked_value(player.player_index, Utils.item_fantasy_inmo_soul_crystal_hash, result[1])

func _is_target(enemy) -> bool:
    return (is_instance_valid(enemy) and not enemy.dead and not enemy._pending_die
        and not enemy.is_queued_for_deletion() and not enemy._hurtbox.is_disabled())

func _process(_delta: float) -> void:
    if _player.dead or _player.cleaning_up:
        queue_free()
