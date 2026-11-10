extends Structure

const RULES = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/bear_sacred_capy/bear_sacred_capy_rules.gd")
const WAVE = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/bear_sacred_capy/structure/capy_wave.gd")
const SHADOW = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/bear_sacred_capy/vfx/capy_shadow.png")
const HALO = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/bear_sacred_capy/vfx/capy_halo.png")
const STAR = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/items/bear_sacred_capy/vfx/capy_spark.png")
const BIRTH = preload("res://entities/birth/entity_birth.tscn")
const SORT_OFFSET: Vector2 = Vector2(0, 20)
const SETTLE_TIME: float = 1.5

var _effect: StructureEffect
var main
var spawner
var _age: float = 0.0
var _dropping: bool = false
var _landed: bool = false
var _settled: bool = false
var _heal_clock: float = 0.0
var _holy_clock: float = 0.0
var _heal_interval: float = 0.0
var _holy_interval: float = 0.0
var _ground: Node2D
var _waves: Node2D
var _pivot: Node2D
var _shadow: Sprite
var _halo: Sprite
var _birth: EntityBirth
var _dust: CPUParticles2D
var _stars: CPUParticles2D
var _additive: CanvasItemMaterial

func _ready() -> void:
    main = Utils.get_scene_node()
    spawner = main._entity_spawner
    _additive = CanvasItemMaterial.new()
    _additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    _ground = Node2D.new()
    _ground.name = "FantasyCapyGround"
    main._tile_map.add_child(_ground)
    main._tile_map.move_child(_ground, 0)
    _waves = Node2D.new()
    _ground.add_child(_waves)
    _shadow = _sprite(_ground, SHADOW, Vector2(0, -6), Vector2.ONE, Color(0, 0, 0, 0.392157), false)
    _pivot = _animation
    sprite.position = Vector2(0, -sprite.texture.get_height() * 0.5)
    _halo = _sprite(_pivot, HALO, Vector2(-11, -139), Vector2(0.58, 0.58), Color("fff3a6"))
    _dust = _particles(_ground, 22, 0.55, Color("f6d6a0"), 155.0, true)
    _stars = _particles(_pivot, 9, 1.8, Color("ffe8a2"), 18.0, false)
    _stars.position = Vector2(-8, -108)
    _ground.hide()
    hide()
    set_process(false)

func set_data(data: Resource) -> void:
    _effect = data
    .set_data(data)
    _age = 0.0
    _dropping = false
    _landed = false
    _settled = false
    _heal_clock = 0.0
    _holy_clock = 0.0
    _halo.show()
    _pivot.position = SORT_OFFSET + Vector2(0, -760)
    _pivot.rotation = 0.0
    _pivot.scale = Vector2.ONE
    _shadow.scale = Vector2.ONE * 0.45
    _shadow.modulate.a = 0.12
    hide()
    set_process(true)

func free_entity() -> void:
    # Keep the floor visuals owned by this instance while it is outside the tree.
    _ground.get_parent().remove_child(_ground)
    add_child(_ground)
    .free_entity()

func respawn() -> void:
    .respawn()
    remove_child(_ground)
    main._tile_map.add_child(_ground)
    main._tile_map.move_child(_ground, 0)

func reload_data() -> void:
    set_current_stats(_effect.get_impact_stats(player_index))

func set_current_stats(new_stats: RangedWeaponStats) -> void:
    .set_current_stats(new_stats)
    _heal_interval = _effect.get_interval(RULES.Kind.HEAL, player_index)
    _holy_interval = _effect.get_interval(RULES.Kind.HOLY, player_index)

func _begin_drop(player: Player) -> void:
    _dropping = true
    var angle: float = rand_range(0.0, TAU)
    var landing: Vector2 = player.global_position + Vector2(cos(angle), sin(angle)) * _effect.spawn_around_player
    var zone_min: Vector2 = ZoneService.current_zone_min_position + Vector2(90, 110)
    var zone_max: Vector2 = ZoneService.current_zone_max_position - Vector2(90, 70)
    landing.x = clamp(landing.x, zone_min.x, zone_max.x)
    landing.y = clamp(landing.y, zone_min.y, zone_max.y)
    global_position = landing - SORT_OFFSET
    _ground.global_position = landing
    _ground.show()
    show()
    _birth = BIRTH.instance()
    _birth.time_before_spawn = RULES.FALL_TIME * Utils.TICKS_PER_SECOND
    _ground.add_child(_birth)
    _birth.connect("birth_timeout", self, "_on_birth_timeout")
    _birth.start(SpawnRequest.new(EntityType.STRUCTURE, null, landing))
    _birth._color = Color("ffe066")
    _birth._sprite.modulate = _birth._color
    if is_cursed: add_curse_particles()

func die(args: Entity.DieArgs = Utils.default_die_args) -> void:
    set_process(false)
    _ground.hide()
    _halo.hide()
    _dust.emitting = false
    _stars.emitting = false
    for wave in _waves.get_children(): wave.queue_free()
    if is_instance_valid(_birth):
        _birth.queue_free()
        _birth = null
    .die(args)

func _exit_tree() -> void:
    if is_instance_valid(_ground) and _ground.get_parent() != self:
        _ground.queue_free()

func _on_birth_timeout(birth: EntityBirth) -> void:
    birth.queue_free()
    _birth = null

func _sprite(parent: Node, texture: Texture, pos: Vector2, size: Vector2, tint: Color, additive: bool = true) -> Sprite:
    var sprite = Sprite.new()
    sprite.texture = texture
    sprite.position = pos
    sprite.scale = size
    sprite.modulate = tint
    if additive: sprite.material = _additive
    parent.add_child(sprite)
    return sprite

func _particles(parent: Node, amount: int, lifetime: float, tint: Color, speed: float, burst: bool) -> CPUParticles2D:
    var particles = CPUParticles2D.new()
    particles.emitting = false
    particles.amount = amount
    particles.lifetime = lifetime
    particles.one_shot = burst
    particles.explosiveness = 1.0 if burst else 0.0
    particles.texture = STAR
    particles.material = _additive
    particles.direction = Vector2(0, -1)
    particles.spread = 180.0 if burst else 35.0
    particles.gravity = Vector2(0, 85) if burst else Vector2(0, -8)
    particles.initial_velocity = speed
    particles.initial_velocity_random = 0.55
    particles.scale_amount = 0.28 if burst else 0.16
    particles.scale_amount_random = 0.55
    particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
    particles.emission_sphere_radius = 24.0
    var gradient = Gradient.new()
    gradient.colors = PoolColorArray([Color(tint.r, tint.g, tint.b, 0.0), tint, Color(tint.r, tint.g, tint.b, 0.0)])
    gradient.offsets = PoolRealArray([0.0, 0.16, 1.0])
    particles.color_ramp = gradient
    parent.add_child(particles)
    return particles

func _process(delta: float) -> void:
    if dead or _pending_die or main._wave_timer.is_stopped(): return
    if !_dropping:
        if main._wave_timer.wait_time - main._wave_timer.time_left < RULES.DROP_DELAY: return
        var player = main._players[player_index]
        if player.dead:
            set_process(false)
            return
        _begin_drop(player)
    _age += delta
    var opacity: float = ProgressData.settings.projectile_opacity
    _dust.modulate.a = opacity
    _halo.self_modulate.a = opacity
    _stars.modulate.a = opacity
    if !_landed:
        var t: float = min(1.0, _age / RULES.FALL_TIME)
        _pivot.position.y = SORT_OFFSET.y - 760.0 * (1.0 - t * t)
        _pivot.rotation = -0.055 * (1.0 - t)
        _shadow.scale = Vector2.ONE * lerp(0.45, 1.0, t)
        _shadow.modulate.a = lerp(0.12, 0.392157, t)
        if t >= 1.0: _land()
        return
    var settled: float = _age - RULES.FALL_TIME
    if !_settled:
        if settled < SETTLE_TIME:
            _pivot.position.y = SORT_OFFSET.y - abs(sin(settled * 13.0)) * 13.0 * exp(-settled * 5.0)
            _pivot.rotation = sin(settled * 25.0) * 0.14 * exp(-settled * 4.5)
            var compression: float = cos(settled * 21.0) * 0.13 * exp(-settled * 7.0)
            _pivot.scale = Vector2(1.0 + compression, 1.0 - compression)
        else:
            _pivot.position = SORT_OFFSET
            _pivot.rotation = 0.0
            _pivot.scale = Vector2.ONE
            _settled = true
    _halo.position.y = -139.0 + sin(settled * 2.3) * 3.2
    _halo.rotation = sin(settled * 1.4) * 0.07
    _halo.modulate.a = 0.78 + sin(settled * 2.3) * 0.14
    _heal_clock += delta
    _holy_clock += delta
    if _heal_clock >= _heal_interval:
        _heal_clock = fmod(_heal_clock, _heal_interval)
        _emit_wave(RULES.Kind.HEAL)
    if _holy_clock >= _holy_interval:
        _holy_clock = fmod(_holy_clock, _holy_interval)
        _emit_wave(RULES.Kind.HOLY)

func _land() -> void:
    _landed = true
    if is_instance_valid(_birth): _birth.hide()
    _dust.emitting = true
    _stars.emitting = true
    _emit_wave(RULES.Kind.IMPACT)

func _emit_wave(kind: int) -> void:
    var wave = WAVE.new()
    wave.source_effect = _effect
    wave.source_structure = self
    wave.kind = kind
    wave.impact_stats = stats
    wave.player_index = player_index
    wave.main = main
    wave.spawner = spawner
    _waves.add_child(wave)
