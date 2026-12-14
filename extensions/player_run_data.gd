extends "res://singletons/player_run_data.gd"

var jobs: Dictionary = {}
var fantasy_synthesis_pity_data: Dictionary = {}

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func duplicate(): # ! Avoid class problem
    var copy =.duplicate()
    copy.jobs = jobs.duplicate()
    copy.fantasy_synthesis_pity_data = fantasy_synthesis_pity_data.duplicate()

    return copy

func serialize() -> Dictionary:
    var serialized: Dictionary =.serialize()

    var serialized_jobs: Dictionary = {}
    for job_slot in jobs: serialized_jobs[job_slot] = jobs[job_slot].serialize()

    serialized.jobs = serialized_jobs
    serialized.fantasy_synthesis_pity_data = fantasy_synthesis_pity_data.duplicate()

    return serialized

func deserialize(data: Dictionary): # ! Avoid class problem
    .deserialize(data)

    jobs.clear()
    var saved_jobs: Dictionary = data.get("jobs", {})
    for job_slot in saved_jobs:
        var serialized_job = saved_jobs[job_slot]
        if !(serialized_job is Dictionary) or !serialized_job.has("my_id"): continue

        var definition: Resource = ItemService.get_element_safe(ItemService.jobs, serialized_job.my_id)
        if definition == null:
            push_warning("Fantasy could not restore job %s in slot %s" % [serialized_job.my_id, job_slot])
            continue

        var job: Resource = definition.duplicate()
        job.deserialize_and_merge(serialized_job)
        jobs[int(job_slot)] = job

    effects[Utils.fantasy_job_count_hash] = jobs.size()
    fantasy_synthesis_pity_data = data.get("fantasy_synthesis_pity_data", {}).duplicate()

    return self

static func init_stats(all_null_values: bool = false) -> Dictionary:
    if (Utils != null):
        var vanilla_stats =.init_stats(all_null_values)

        var new_stats: Dictionary = {

            Utils.stat_fantasy_holy_hash: 0,
            Utils.stat_fantasy_soul_hash: 0,
            Utils.stat_fantasy_crit_damage_hash: 0,
            Utils.gain_stat_fantasy_crit_damage_hash: 0,
            Utils.stat_fantasy_pet_attack_speed_hash: 0,
            Utils.fantasy_erosion_speed_hash: 0,

        }

        new_stats.merge(vanilla_stats)

        return new_stats
    else: return {}

static func init_effects() -> Dictionary:
    if (Utils != null):
        var mod_stats = init_stats()
        var vanilla_effects =.init_effects()

        var new_effects: Dictionary = {

            Utils.fantasy_akishigure_spatula_hash: [],
            Utils.fantasy_inmo_soul_crystal_hash: [],
            Utils.fantasy_time_bonus_current_health_damage_hash: [],
            Utils.fantasy_shop_enter_stat_curse_hash: [],
            Utils.fantasy_damage_clamp_hash: [],
            Utils.fantasy_damage_reflect_hash: [],
            Utils.fantasy_curse_all_on_reroll_hash: [],
            Utils.fantasy_extra_curse_enemy_hash: [],
            Utils.fantasy_crit_overflow_hash: [],
            Utils.fantasy_random_reload_when_pickup_gold_hash: [],
            Utils.fantasy_erosion_hash: [],
            Utils.fantasy_damage_against_cursed_hash: 0,
            Utils.fantasy_spawn_enemies_per_interval_hash: [],
            Utils.fantasy_curse_per_accuracy_loss_hash: 0,
            Utils.fantasy_projectile_on_enemy_death_hash: [],
            Utils.fantasy_xp_on_consumable_hash: [],
            Utils.fantasy_fractional_xp_hash: 0.0,
            Utils.fantasy_erosion_can_crit_hash: 0,
            Utils.fantasy_periodic_elites_hash: [],
            Utils.fantasy_xp_gain_on_elite_kill_hash: 0,
            Utils.fantasy_extra_s1_job_wave_one_hash: 0,
            Utils.fantasy_job_count_hash: 0,
            Utils.fantasy_normal_elite_crates_hash: 0,
            Utils.fantasy_extra_elites_next_wave_hash: 0,
            Utils.fantasy_extra_curse_item_hash: [],
            Utils.fantasy_soul_bonus_hash: 0,
            Utils.fantasy_gain_stat_every_killed_enemies_hash: [],
            Utils.fantasy_reload_when_shoot_hash: [],
            Utils.fantasy_old_specific_set_weapon_bonuses_hash: {},
            Utils.fantasy_specific_set_weapon_bonuses_hash: [],
            Utils.fantasy_living_cursed_enemy_hash: 0,
            Utils.fantasy_structure_scaling_stats_hash: [],
            Utils.fantasy_turret_can_pursue_target_hash: 0,
            Utils.fantasy_upgrade_specific_tier_weapons_hash: [],
            Utils.fantasy_slow_cursed_enemy_hash: 0,
            Utils.fantasy_extra_enemies_next_waves_hash: [],
            Utils.fantasy_material_loss_on_hit_hash: 0,
            Utils.fantasy_crit_overflow_stat_hash: [],
            Utils.fantasy_limited_item_hash: 0,
            Utils.fantasy_old_limited_item_bonuses_hash: {},
            Utils.fantasy_limited_item_bonuses_hash: [],
            Utils.fantasy_dmg_when_pickup_consumable_hash: [],
            Utils.fantasy_periodic_radius_damage_hash: [],
            Utils.fantasy_base_chance_drop_soul_hash: 0,
            Utils.fantasy_soul_duration_hash: 0,
            Utils.fantasy_tree_radius_tempstats_hash: [],
            Utils.fantasy_cannot_damage_tree_hash: 0,
            Utils.fantasy_bonus_drop_from_target_hash: [],
            Utils.fantasy_extra_enemies_each_wave_by_stat_hash: [],
            Utils.fantasy_on_target_enemy_killed_buff_future_target_enemy_hash: [],
            Utils.fantasy_target_enemy_killed_hash: {},
            Utils.fantasy_buff_future_target_enemy_hash: {},
            Utils.fantasy_scrap_specific_tier_weapons_for_items_hash: [[], [], [], []],
            Utils.fantasy_cursed_kill_healing_hash: [],
            Utils.fantasy_lose_hp_per_second_min_hp_hash: 0,
            Utils.fantasy_lose_hp_per_second_stop_threshold_hash: 0,
            Utils.fantasy_sacrificial_circle_hash: [],
            Utils.fantasy_clock_tower_area_hash: [],
            Utils.fantasy_dance_hash: [],
            Utils.fantasy_shop_enter_synthesis_hash: [],
            Utils.fantasy_lightning_chain_on_hit_hash: [],
            Utils.fantasy_lightning_chain_on_death_hash: [],
            Utils.fantasy_add_stat_when_pickup_consumable_hash: [],
            Utils.fantasy_lightning_chain_can_crit_hash: 0,
            Utils.fantasy_stationary_temp_stats_per_interval_hash: [],
            Utils.fantasy_stationary_percent_stat_per_interval_hash: [],
            Utils.fantasy_cannot_attack_while_stationary_hash: 0,
            Utils.fantasy_add_weapon_set_hash: [],
            Utils.fantasy_gain_item_on_reroll_hash: [],
            Utils.fantasy_guaranteed_set_weapons_in_shop_hash: [],
            Utils.fantasy_weapon_hit_proc_hash: [],
            Utils.fantasy_heal_per_second_hash: 0,

        }

        new_effects.merge(mod_stats)
        new_effects.merge(vanilla_effects)

        return new_effects
    else: return {}
