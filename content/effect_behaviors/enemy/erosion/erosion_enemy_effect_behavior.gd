extends EnemyEffectBehavior

const MAX_EROSION_STACKS := 3

class ActiveErosion:
    var marked_for_removal: bool = false
    var player_index: int = -1
    var damage: int = 0
    var current_times: int = 3
    var cd: float = 1.0
    var current_cd: float = 1.0
    var crit_chance: float = 0.0
    var crit_damage: float = 1.5
    var scaling_stats: Array = []
    var source_id: int = Keys.empty_hash
    var weapon_pos: int = -1

var active_erosions: Array = []

onready var erosion_particles: CPUParticles2D = $"ErosionParticles"
onready var erosion_glow: CPUParticles2D = $"ErosionParticles/Glow"
onready var timer: Timer = $"Timer"
onready var damage_hitbox: Hitbox = $"DamageHitbox"

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func should_add_on_spawn() -> bool:
    for player_index in range(RunData.get_player_count()):
        if Utils.fa_has_erosion(player_index): return true

    return false

func on_hurt(hitbox: Hitbox) -> void:
    var from: Node = hitbox.from

    if !is_instance_valid(from) or !("player_index" in from): return

    var from_player_index: int = from.player_index
    if from_player_index < 0 or from_player_index >= RunData.get_player_count(): return

    var item_effects: Array = RunData.get_player_effect(Utils.fantasy_erosion_hash, from_player_index)
    var speed_boost: float = max(0.01, 1.0 + Utils.get_stat(Utils.fantasy_erosion_speed_hash, from_player_index) / 100.0)
    var erosion_crit: float = Utils.get_capped_stat(Keys.stat_crit_chance_hash, from_player_index) / 100.0 \
        if RunData.get_player_effect_bool(Utils.fantasy_erosion_can_crit_hash, from_player_index) else 0.0

    for item_effect in item_effects:
        var base_damage: int = item_effect[0]
        var scaling_stats: Array = item_effect[1]
        var chance: float = item_effect[2] / 100.0
        var times: int = item_effect[3]
        var cd: float = item_effect[4] / 60.0 / speed_boost
        var crit_chance: float = item_effect[5] / 100.0 + erosion_crit
        var crit_damage: float = item_effect[6]
        var source_id: int = item_effect[7]
        fa_try_add_erosion(from_player_index, base_damage, scaling_stats, chance, times, cd, crit_chance, crit_damage, source_id)

    for effect in hitbox.effects:
        if effect.get_id() != "fantasy_erosion": continue

        var base_damage: int = effect.value
        var scaling_stats: Array = effect.scaling_stats
        var chance: float = effect.chance / 100.0
        var times: int = effect.times
        var cd: float = effect.cd / 60.0 / speed_boost
        var crit_chance: float = effect.crit_chance / 100.0 + erosion_crit
        var crit_damage: float = effect.crit_damage
        var source_id: int = effect.source_id_hash
        var weapon_pos: int = from.weapon_pos if from is Weapon else -1
        fa_try_add_erosion(from_player_index, base_damage, scaling_stats, chance, times, cd, crit_chance, crit_damage, source_id, weapon_pos)

# ══════════════════════════════════════════ Method ══════════════════════════════════════════ #
func fa_try_add_erosion(from_player_index: int, base_damage: int, scaling_stats: Array, chance: float, times: int, cd: float, crit_chance: float, crit_damage: float, source_id: int, weapon_pos: int = -1) -> void:
    if !Utils.get_chance_success(chance): return

    var erosion: ActiveErosion = ActiveErosion.new()
    erosion.player_index = from_player_index
    erosion.damage = Utils.ncl_get_dmg_with_scaling_stats(base_damage, scaling_stats, from_player_index)
    erosion.current_times = times
    erosion.cd = cd
    erosion.crit_chance = crit_chance
    erosion.crit_damage = crit_damage
    erosion.scaling_stats = scaling_stats.duplicate(true)
    erosion.source_id = source_id
    erosion.weapon_pos = weapon_pos

    # on_hurt runs before the original hit deals damage.
    call_deferred("fa_apply_erosion", erosion)

func fa_apply_erosion(erosion: ActiveErosion) -> void:
    if _parent.dead or _parent._pending_die: return

    if erosion.current_times > 1 and active_erosions.size() >= MAX_EROSION_STACKS:
        var oldest: ActiveErosion = active_erosions.pop_front()
        erosion.current_cd = oldest.current_cd
        active_erosions.append(erosion)
        return

    fa_on_erosion_cd_timeout(erosion)
    if erosion.marked_for_removal or _parent.dead or _parent._pending_die: return

    erosion.current_cd = erosion.cd
    if not timer.is_stopped():
        erosion.current_cd += timer.wait_time - timer.time_left
    active_erosions.append(erosion)

    if timer.is_stopped():
        erosion_particles.emitting = true
        erosion_glow.emitting = true
        timer.start()

func fa_on_Timer_timeout() -> void:
    for i in range(active_erosions.size() - 1, -1, -1):
        var erosion: ActiveErosion = active_erosions[i]
        erosion.current_cd -= timer.wait_time
        while erosion.current_cd <= 0.00001 and not erosion.marked_for_removal:
            if _parent.dead or _parent._pending_die: return
            erosion.current_cd += erosion.cd
            fa_on_erosion_cd_timeout(erosion)

        if erosion.marked_for_removal: active_erosions.remove(i)

    if active_erosions.empty():
        erosion_particles.emitting = false
        erosion_glow.emitting = false
        timer.stop()

func fa_on_erosion_cd_timeout(erosion: ActiveErosion) -> void:
    damage_hitbox.crit_chance = erosion.crit_chance
    damage_hitbox.crit_damage = erosion.crit_damage
    damage_hitbox.scaling_stats = erosion.scaling_stats
    var damage_args: TakeDamageArgs = TakeDamageArgs.new(erosion.player_index, damage_hitbox)
    damage_args.set_meta("custom_color", Color.white)
    damage_args.set_meta("fantasy_erosion_gradient", true)
    var take_damage_array: Array = _parent.take_damage(erosion.damage, damage_args)
    RunData.add_tracked_value(erosion.player_index, erosion.source_id, take_damage_array[1])
    if erosion.weapon_pos >= 0:
        RunData.add_weapon_dmg_dealt(erosion.weapon_pos, take_damage_array[1], erosion.player_index)
    erosion.current_times -= 1
    erosion.marked_for_removal = erosion.current_times <= 0
