extends "res://singletons/run_data.gd"

const FANTASY_UNIQUE_RUN = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/unique_weapon_service.gd")

signal on_soul_effect(damage_to_add, speed_to_add, player_index)

var fantasy_resumed_from_state_in_shop: bool = false
var _fantasy_blessed_replacement: ItemData = null
var fantasy_pending_job_selections: Array = [[], [], [], []]
# Slot IDs are persisted in player saves.
enum FantasyJobSlot { S1 = 0, S2_FIRST = 1, S2_SECOND = 2, EXTRA_S1 = 3 }
const FANTASY_JOB_UI_LEVEL_BASE: int = -200000

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func init_elites_spawn(base_wave: int = 10, horde_chance: float = 0.4) -> void:
    if check_elite_generation.has(base_wave): return
    .init_elites_spawn(base_wave, horde_chance)

    var schedules: Array = []
    for schedule in concat_all_player_effects(Utils.fantasy_periodic_elites_hash):
        if !schedules.has(schedule): schedules.append(schedule)

    for schedule in schedules:
        var first_wave: int = schedule[0]
        var interval: int = schedule[1]
        # Plan a window only in the native batch containing its last wave.
        var first_end: int = first_wave + interval - 1
        var batch_start: int = first_end if base_wave == 10 else max(first_end, base_wave)
        for end in range(batch_start, base_wave + 10):
            if (end - first_end) % interval != 0: continue
            var free_waves: Array = _get_free_elite_waves(end - interval + 1, end)
            if free_waves.empty(): continue
            var wave: int = Utils.get_rand_element(free_waves)
            var elite_id: int = ItemService.get_random_neutral_elite_id_hash_from_zone(current_zone)
            elites_spawn.append([wave, EliteType.ELITE, elite_id])
    if !schedules.empty(): reorderEliteSpawns()

func add_item(item: ItemData, player_index: int, is_selection: bool = false) -> void:
    var spent: ItemData = fa_get_wig_recharge_target(item, player_index)
    if spent != null:
        fa_convert_wig(spent, Utils.item_fantasy_lyd_wig_hash, player_index)
        return
    if item.my_id_hash in [Utils.item_fantasy_lyd_wig_hash, Utils.item_fantasy_lyd_wig_spent_hash]:
        if fa_get_owned_wig(player_index) != null or fa_get_owned_wig(player_index, true) != null: return
    if item == _fantasy_blessed_replacement:
        _fantasy_blessed_replacement = null
        item = Utils.fa_bless_item(item) as ItemData
    .add_item(item, player_index, is_selection)

func remove_item(item: ItemData, player_index: int, by_id: bool = false, apply_replacement: bool = true) -> void:
    var owned_items: Array = get_player_items_ref(player_index)
    var owned_item: ItemData = item if !by_id and owned_items.has(item) else null
    if owned_item == null:
        for candidate in owned_items:
            var matches: bool = candidate.my_id_hash == item.my_id_hash if by_id else ItemService.is_same_item(candidate, item)
            if matches:
                owned_item = candidate
                break
    if owned_item == null: return

    var previous_replacement: ItemData = _fantasy_blessed_replacement
    _fantasy_blessed_replacement = owned_item.replaced_by if apply_replacement and Utils.fa_is_item_blessed(owned_item) else null
    .remove_item(owned_item, player_index, by_id, apply_replacement)
    _fantasy_blessed_replacement = previous_replacement

func add_weapon(weapon: WeaponData, player_index: int, is_selection: bool = false) -> WeaponData:
    var owned: WeaponData = FANTASY_UNIQUE_RUN.get_owned_unique_weapon(weapon, get_player_weapons_ref(player_index))
    if owned != null: return owned
    var added: WeaponData = .add_weapon(weapon, player_index, is_selection)
    if is_selection:
        for effect in added.effects:
            if effect.get_id() == "fantasy_change_weapon_every_killed_enemies":
                effect.kills = 0
    return added

func on_wave_start(timer: WaveTimer) -> void:
    .on_wave_start(timer)
    var kills_at_wave_start: Dictionary = {}
    for player_data in start_wave_state.players_data:
        for weapon in player_data.weapons:
            for effect in weapon.effects:
                if effect.get_id() == "fantasy_change_weapon_every_killed_enemies":
                    kills_at_wave_start[effect] = effect.kills
    start_wave_state.fantasy_weapon_upgrade_kills = kills_at_wave_start

func reset_to_start_wave_state() -> void:
    var kills_at_wave_start: Dictionary = start_wave_state.fantasy_weapon_upgrade_kills
    for effect in kills_at_wave_start:
        effect.kills = kills_at_wave_start[effect]
    .reset_to_start_wave_state()

func has_weapon_slot_available(shop_weapon: WeaponData, player_index: int) -> bool:
    if FANTASY_UNIQUE_RUN.get_owned_unique_weapon(shop_weapon, get_player_weapons_ref(player_index)) != null:
        return false
    return .has_weapon_slot_available(shop_weapon, player_index)

func ncl_can_replace_weapon(old_weapon: WeaponData, new_weapon: WeaponData, player_index: int) -> bool:
    if !.ncl_can_replace_weapon(old_weapon, new_weapon, player_index):
        return false
    var owned: WeaponData = FANTASY_UNIQUE_RUN.get_owned_unique_weapon(new_weapon, get_player_weapons_ref(player_index))
    return owned == null or owned == old_weapon

func reset(restart: bool = false) -> void:
    .reset(restart)
    fantasy_resumed_from_state_in_shop = false
    _fantasy_blessed_replacement = null
    fantasy_pending_job_selections = [[], [], [], []]

func continue_current_run_in_shop() -> void:
    .continue_current_run_in_shop()
    fantasy_resumed_from_state_in_shop = true

func cancel_resume() -> void:
    .cancel_resume()
    fantasy_resumed_from_state_in_shop = false

func update_item_related_effects(player_index: int) -> void:
    _fantasy_add_weapon_sets(player_index)
    _fantasy_update_specific_set_weapon_bonuses(player_index)
    _fantasy_update_limited_item_bonuses(player_index)
    .update_item_related_effects(player_index)

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func _fantasy_add_weapon_sets(player_index: int) -> void:
    var set_effects: Array = get_player_effect(Utils.fantasy_add_weapon_set_hash, player_index)
    if set_effects.empty(): return

    var weapons: Array = get_player_weapons_ref(player_index)
    var updated_sets: bool = false
    for set_id_hash in set_effects:
        var set_data: SetData = ItemService.get_set(set_id_hash)
        if set_data == null: continue

        for weapon in weapons:
            var has_set: bool = false
            for weapon_set in weapon.sets:
                if weapon_set.my_id_hash == set_id_hash:
                    has_set = true
                    break

            if has_set: continue

            weapon.sets.append(set_data)
            updated_sets = true

    if updated_sets:
        update_sets(player_index)

func _fantasy_update_specific_set_weapon_bonuses(player_index: int) -> void:
    var effects: Dictionary = get_player_effects(player_index)
    var old_specific_set_weapon_bonuses: Dictionary = effects[Utils.fantasy_old_specific_set_weapon_bonuses_hash]

    for stat_hash in old_specific_set_weapon_bonuses:
        assert(stat_hash is int)
        effects[stat_hash] -= old_specific_set_weapon_bonuses[stat_hash]
    
    old_specific_set_weapon_bonuses.clear()

    var weapons: Array = get_player_weapons_ref(player_index)
    var specific_set_weapon_count: Dictionary = {}
    for weapon in weapons: for set in weapon.sets:
        specific_set_weapon_count[set.my_id_hash] = specific_set_weapon_count.get(set.my_id_hash, 0) + 1

    for effect in effects[Utils.fantasy_specific_set_weapon_bonuses_hash]:
        var set_id_hash: int = effect[2]
        var set_count: int = specific_set_weapon_count.get(set_id_hash, 0)
        if set_count == 0: continue

        var stat: int = effect[0]
        var stat_value: int = effect[1]
        var nb_scaled: int = effect[3]
        var bonus: int = stat_value * set_count / nb_scaled
        if bonus == 0: continue

        old_specific_set_weapon_bonuses[stat] = old_specific_set_weapon_bonuses.get(stat, 0) + bonus
        effects[stat] += bonus

func _fantasy_update_limited_item_bonuses(player_index: int) -> void:
    var effects: Dictionary = get_player_effects(player_index)
    var old_limited_unique_item_bonuses: Dictionary = effects[Utils.fantasy_old_limited_item_bonuses_hash]

    for stat_hash in old_limited_unique_item_bonuses:
        assert(stat_hash is int)
        effects[stat_hash] -= old_limited_unique_item_bonuses[stat_hash]

    old_limited_unique_item_bonuses.clear()

    var items: Array = get_player_items_ref(player_index)
    var limited_item_count: int = 0
    for item in items:
        if !(item is ItemData) or item.max_nb == -1: continue

        limited_item_count += 1

    effects[Utils.fantasy_limited_item_hash] = limited_item_count
    for effect in effects[Utils.fantasy_limited_item_bonuses_hash]:
        var stat: int = effect[0]
        var stat_value: int = effect[1]
        var nb_scaled: int = effect[2]
        var bonus: int = stat_value * limited_item_count / nb_scaled
        if bonus == 0: continue

        old_limited_unique_item_bonuses[stat] = old_limited_unique_item_bonuses.get(stat, 0) + bonus
        effects[stat] += bonus

# ══════════════════════════════════════════ Method ══════════════════════════════════════════ #
func fa_get_owned_wig(player_index: int, spent: bool = false) -> ItemData:
    var id: int = Utils.item_fantasy_lyd_wig_spent_hash if spent else Utils.item_fantasy_lyd_wig_hash
    for item in get_player_items_ref(player_index):
        if item.my_id_hash == id: return item
    return null

func fa_get_wig_effect(item: ItemData) -> Effect:
    for effect in item.effects:
        if effect.get_id() == "fantasy_lyd_wig": return effect
    return null

func fa_get_wig_recharge_target(item: ItemParentData, player_index: int) -> ItemData:
    if !(item is ItemData): return null
    var spent: ItemData = fa_get_owned_wig(player_index, true)
    if spent != null and item.tier == fa_get_wig_effect(spent).recharge_tier:
        return spent
    return null

func fa_convert_wig(owned: ItemData, replacement_id: int, player_index: int, uses_spent: int = 0) -> void:
    var template: ItemData = ItemService.get_item_from_id(replacement_id)
    var replacement: ItemData = owned.duplicate()
    replacement.my_id = template.my_id
    replacement.my_id_hash = template.my_id_hash
    replacement.name = template.name
    replacement.icon = template.icon
    replacement.name_gradient = template.name_gradient
    replacement.can_be_looted = template.can_be_looted
    replacement.effects = []
    for effect in owned.effects:
        if effect.get_id() == "fantasy_lyd_wig":
            var new_effect: Effect = effect.duplicate()
            new_effect.text_key = fa_get_wig_effect(template).text_key
            new_effect.uses_spent = uses_spent
            replacement.effects.append(new_effect)
        else:
            replacement.effects.append(effect)
    var items: Array = get_player_items_ref(player_index)
    var item_index: int = items.find(owned)
    assert(item_index != -1)
    # State changes preserve applied effects and must not trigger item-acquisition bonuses.
    items[item_index] = replacement
    if replacement_id != owned.my_id_hash:
        _update_item_caches(owned, player_index)
        _update_item_caches(replacement, player_index)
        update_item_related_effects(player_index)
        LinkedStats.reset_player(player_index)

func fa_replace_item(item: ItemData, replacement: ItemData, player_index: int) -> void:
    var items: Array = get_player_items_ref(player_index)
    var item_index: int = items.find(item)
    assert(item_index != -1)
    assert(item.my_id_hash == replacement.my_id_hash and item.tier == replacement.tier)

    unapply_item_effects(item, player_index)
    items[item_index] = replacement
    apply_item_effects(replacement, player_index)
    update_item_related_effects(player_index)
    LinkedStats.reset_player(player_index)

func fa_add_job(job: UpgradeData, player_index: int) -> void:
    var job_slot: int = fa_get_next_job_slot(job.stage, player_index)
    if job_slot == -1: return

    players_data[player_index].jobs[job_slot] = job
    players_data[player_index].effects[Utils.fantasy_job_count_hash] = players_data[player_index].jobs.size()
    update_item_related_effects(player_index)
    LinkedStats.reset_player(player_index)

func fa_add_fractional_xp(amount: float, player_index: int) -> void:
    var effects: Dictionary = get_player_effects(player_index)
    var total: float = effects[Utils.fantasy_fractional_xp_hash] + amount
    var whole_xp: int = int(total)
    effects[Utils.fantasy_fractional_xp_hash] = total - whole_xp
    add_xp(whole_xp, player_index)

func fa_get_current_job(job_slot: int, player_index: int) -> UpgradeData:
    return players_data[player_index].jobs.get(job_slot, null)

func fa_get_next_job_slot(job_stage: int, player_index: int) -> int:
    var jobs: Dictionary = players_data[player_index].jobs
    match job_stage:
        0:
            if current_wave == 1:
                if !get_player_effect_bool(Utils.fantasy_extra_s1_job_wave_one_hash, player_index): return -1
                return -1 if jobs.has(FantasyJobSlot.EXTRA_S1) else FantasyJobSlot.EXTRA_S1
            return -1 if jobs.has(FantasyJobSlot.S1) else FantasyJobSlot.S1
        1:
            if !jobs.has(FantasyJobSlot.S2_FIRST): return FantasyJobSlot.S2_FIRST
            if !jobs.has(FantasyJobSlot.S2_SECOND): return FantasyJobSlot.S2_SECOND

    return -1

func fa_queue_pending_job_selection(player_index: int, job_stage: int, wave: int) -> int:
    var ui_level: int = fa_make_job_ui_level(job_stage, wave)
    fantasy_pending_job_selections[player_index].append([job_stage, wave, ui_level])
    return ui_level

func fa_pop_pending_job_selection(player_index: int) -> Array:
    if fantasy_pending_job_selections[player_index].empty(): return []

    return fantasy_pending_job_selections[player_index].pop_front()

func fa_has_pending_job_selection(player_index: int) -> bool:
    return !fantasy_pending_job_selections[player_index].empty()

func fa_make_job_ui_level(job_stage: int, wave: int) -> int:
    return FANTASY_JOB_UI_LEVEL_BASE - wave * 10 - job_stage

func fa_is_job_ui_level(level: int) -> bool:
    return level <= FANTASY_JOB_UI_LEVEL_BASE
