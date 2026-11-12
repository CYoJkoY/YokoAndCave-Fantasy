extends "res://mods-unpacked/YokoAndCave-Fantasy/content/weapons/melee/shared/phased_sweep_weapon.gd"

const TRAIL_FADE: float = 0.20
const IMPACT_DURATION: float = 0.13
const TRAIL_TEXTURE_RADIUS: float = 218.0

onready var _trail: Sprite = $Sweep
onready var _blade_light: Sprite = $Sprite/BladeLight
onready var _tip_light: Sprite = $Sprite/TipLight
onready var _sparks: CPUParticles2D = $Sprite/Sparks
onready var _impact: Sprite = $Impact
onready var _sweep_collision: CollisionShape2D = $Sprite/Hitbox/Collision
onready var _blade_corners: PoolVector2Array = _sweep_collision.shape.points

var blade_reach: float = 0.0
var _charge: float = 0.0
var _clock: float = 0.0
var _trail_fade: float = 0.0
var _impact_time: float = 0.0
var _hit_confirmed: bool = false
var _trail_center: Vector2 = Vector2.ZERO


func _ready() -> void:
    _trail.set_as_toplevel(true)
    _impact.set_as_toplevel(true)
    for corner in _blade_corners:
        blade_reach = max(blade_reach, corner.x)
    _tip_light.position.x = blade_reach
    _sparks.position.x = blade_reach - 5.0
    _trail.material.set_shader_param("half_angle", _shooting_behavior.HALF_ANGLE)
    _trail.material.set_shader_param("blade_radius", TRAIL_TEXTURE_RADIUS / (_trail.texture.get_width() * 0.5))
    set_charge(0.0)


func update_sprite_flipv() -> void:
    if _shooting_behavior.phase != _shooting_behavior.Phase.IDLE:
        return
    .update_sprite_flipv()
    _blade_light.flip_v = sprite.flip_v


func _stop_swing_visuals() -> void:
    _trail.visible = false
    _impact.visible = false
    _blade_light.visible = false
    _tip_light.visible = false
    _sparks.emitting = false
    _sparks.visible = false


func _process(delta: float) -> void:
    _clock += delta
    var opacity: float = ProgressData.settings.explosion_opacity
    if _charge > 0.0:
        _blade_light.material.set_shader_param("age", _clock)
        _blade_light.modulate.a = opacity
        _tip_light.modulate.a = _charge * _charge * opacity * 0.78
        _tip_light.rotation = -sprite.rotation * 0.35
    _sparks.modulate.a = opacity
    if _trail.visible:
        _trail.material.set_shader_param("age", _clock)
    if _trail_fade > 0.0:
        _trail_fade = max(0.0, _trail_fade - delta)
        var fade: float = _trail_fade / TRAIL_FADE
        _trail.material.set_shader_param("fade", fade)
        _trail.modulate.a = fade * opacity * 0.8
        _trail.visible = _trail_fade > 0.0
    elif _shooting_behavior.phase == _shooting_behavior.Phase.SWEEP:
        _trail.global_position = to_global(_trail_center)
        _trail.modulate.a = opacity * 0.8
    if _impact_time > 0.0:
        _impact_time = max(0.0, _impact_time - delta)
        var flash: float = _impact_time / IMPACT_DURATION
        _impact.visible = flash > 0.0
        _impact.modulate.a = flash * flash * opacity
        _impact.scale = Vector2.ONE * (0.24 + (1.0 - flash) * 0.45)


func prepare_swing(side: float, radius: float) -> void:
    _trail_fade = 0.0
    _hit_confirmed = false
    _trail.visible = false
    _trail.scale = Vector2.ONE * radius / TRAIL_TEXTURE_RADIUS
    _trail.material.set_shader_param("side", side)
    _trail.material.set_shader_param("progress", 0.0)
    _trail.material.set_shader_param("fade", 1.0)


func begin_swing(center: Vector2) -> void:
    _trail_center = center
    _trail.global_position = to_global(center)
    _trail.global_rotation = global_rotation
    _trail.visible = true
    _sparks.emitting = true


func update_swing(progress: float) -> void:
    _trail.material.set_shader_param("progress", progress)
    set_charge(0.65 + sin(progress * PI) * 0.35)


func end_swing() -> void:
    _trail_fade = TRAIL_FADE
    _sparks.emitting = false


func set_charge(charge: float) -> void:
    _charge = charge
    _blade_light.visible = charge > 0.0
    _tip_light.visible = charge > 0.0
    _blade_light.material.set_shader_param("charge", charge)
    _tip_light.scale = Vector2.ONE * (0.10 + charge * 0.20)


func update_swept_hitbox(previous_angle: float, angle: float, radius: float) -> void:
    var points: PoolVector2Array = PoolVector2Array()
    for sample in range(5):
        var relative_angle: float = lerp(previous_angle, angle, sample / 4.0) - angle
        for corner in _blade_corners:
            points.append((Vector2(radius, 0) + corner).rotated(relative_angle) - Vector2(radius, 0))
    var hull: PoolVector2Array = Geometry.convex_hull_2d(points)
    hull.resize(hull.size() - 1)
    _sweep_collision.shape.points = hull


func on_weapon_hit_something(thing_hit: Node, damage_dealt: int, hitbox: Hitbox) -> void:
    .on_weapon_hit_something(thing_hit, damage_dealt, hitbox)
    if hitbox != _hitbox or not thing_hit is Enemy or _hit_confirmed \
        or _shooting_behavior.phase != _shooting_behavior.Phase.SWEEP:
        return
    _hit_confirmed = true
    _impact_time = IMPACT_DURATION
    _impact.global_position = thing_hit.global_position
    _impact.global_rotation = global_rotation + PI * 0.25


func _fantasy_projectiles_every_x_melee_shoot() -> void:
    pass


func release_holy_burst() -> void:
    ._fantasy_projectiles_every_x_melee_shoot()


func _fantasy_configure_melee_projectile_stats(proj_stats: RangedWeaponStats) -> void:
    proj_stats.nb_projectiles = 1
    proj_stats.projectile_spread = 0.0
