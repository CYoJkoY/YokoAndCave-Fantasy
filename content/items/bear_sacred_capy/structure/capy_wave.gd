extends Node2D

const RULES = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/bear_sacred_capy/bear_sacred_capy_rules.gd")
const WAVE_SHADER = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/bear_sacred_capy/structure/capy_wave.gdshader")
const WAVE_TEXTURE = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/bear_sacred_capy/vfx/capy_wave.png")
const HITBOX = preload("res://overlap/hitbox.tscn")

var source_effect: Resource
var source_structure: Structure
var kind: int = RULES.Kind.IMPACT
var impact_stats: WeaponStats
var player_index: int = 0
var main
var spawner
var _age: float = 0.0
var _radius: float = 0.0
var _max_radius: float = 0.0
var _amount: int = 0
var _hit: Dictionary = {}
var _distances: Dictionary = {}
var _material: ShaderMaterial
var _hitbox: Hitbox

func _ready() -> void:
    _max_radius = source_effect.get_radius(kind, player_index)
    if kind == RULES.Kind.IMPACT:
        _hitbox = HITBOX.instance()
        add_child(_hitbox)
        _hitbox.from = source_structure
        _hitbox.set_damage(impact_stats.damage, Hitbox.HitboxArgs.new().set_from_weapon_stats(impact_stats))
        _hitbox.set_knockback(Vector2.ZERO, impact_stats.knockback, impact_stats.knockback_piercing)
        _hitbox.effects = source_effect.effects
        _hitbox.effect_scale = impact_stats.effect_scale
        _hitbox.speed_percent_modifier = impact_stats.speed_percent_modifier
        # Burning outlives the wave; retain the owning structure as its source.
        _hitbox.burning_data = impact_stats.burning_data.duplicate()
        _hitbox.burning_data.from = source_structure
        _hitbox.set_meta("fantasy_damage_color", RULES.COLORS[kind])
    else:
        _amount = source_effect.get_healing_amount(player_index) if kind == RULES.Kind.HEAL else source_effect.blessing_amount
    var visual = Sprite.new()
    visual.texture = WAVE_TEXTURE
    var extent: float = _max_radius * 1.10 + 64.0
    visual.scale = Vector2.ONE * extent * 2.0 / WAVE_TEXTURE.get_width()
    _material = ShaderMaterial.new()
    _material.shader = WAVE_SHADER
    _material.set_shader_param("tint", RULES.COLORS[kind])
    _material.set_shader_param("extent", extent)
    _material.set_shader_param("band_width", 48.0 if kind == RULES.Kind.IMPACT else 40.0)
    _material.set_shader_param("opacity", 0.0)
    visual.material = _material
    add_child(visual)

func _physics_process(delta: float) -> void:
    if main._cleaning_up or main._wave_timer.is_stopped():
        queue_free()
        return
    _age += delta
    var previous_radius: float = _radius
    var progress: float = _age / RULES.WAVE_TIME
    var visual_radius: float = _max_radius * (1.0 - exp(-2.4 * progress)) / (1.0 - exp(-2.4))
    _radius = min(_max_radius, visual_radius)
    if previous_radius < _max_radius:
        var targets: Array = spawner.get_all_enemies(false) if kind == RULES.Kind.IMPACT else main._players
        for target in targets:
            if !is_instance_valid(target) or target.dead: continue
            var id: int = target.get_instance_id()
            if _hit.has(id): continue
            var distance: float = global_position.distance_to(target.global_position)
            var previous_edge: float = _distances.get(id, distance) - previous_radius
            var edge: float = distance - _radius
            _distances[id] = distance
            if distance > _max_radius + RULES.WAVE_EDGE: continue
            if abs(edge) > RULES.WAVE_EDGE and previous_edge * edge > 0.0: continue
            _hit[id] = true
            _apply(target)
    var lifetime: float = RULES.WAVE_TIME + RULES.WAVE_FADE_TIME
    var dissolve: float = smoothstep(RULES.WAVE_TIME * 0.48, lifetime, _age)
    var fade: float = smoothstep(0.0, 0.025, _age) * (1.0 - dissolve)
    _material.set_shader_param("radius", visual_radius)
    _material.set_shader_param("progress", min(1.0, progress))
    _material.set_shader_param("dissolve", dissolve)
    _material.set_shader_param("opacity", fade * ProgressData.settings.projectile_opacity)
    if _age >= lifetime: queue_free()

func _apply(target) -> void:
    match kind:
        RULES.Kind.IMPACT:
            _hitbox.knockback_direction = global_position.direction_to(target.global_position)
            target.hurt_area_entered_deferred(_hitbox)
        RULES.Kind.HEAL:
            target.on_healing_effect(_amount)
        RULES.Kind.HOLY:
            RunData.add_stat(Utils.stat_fantasy_holy_hash, _amount, target.player_index)
