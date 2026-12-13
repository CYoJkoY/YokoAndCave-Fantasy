extends "res://dlcs/dlc_1/dlc_1_data.gd"

const HEALING_STAR_SCENE_PATH: String = "res://mods-unpacked/YokoAndCave-Fantasy/content/entities/pets/healing_star/scene/healing_star.tscn"

func curse_item(item_data: ItemParentData, player_index: int, turn_randomization_off: bool = false, min_modifier: float = 0.0) -> ItemParentData:
    var cursed_item_data: ItemParentData = .curse_item(item_data, player_index, turn_randomization_off, min_modifier)
    if cursed_item_data == item_data:
        return cursed_item_data
    return _fantasy_curse_item(cursed_item_data, turn_randomization_off, min_modifier)

# These effects store a cost, interval, threshold, or damage floor in value.
func _boost_effect_value_positively(effect: Effect, effect_modifier: float, override_effect_good_or_bad_status: bool = false, overriden_sign: int = Sign.POSITIVE, modify_value2: bool = false) -> int:
    if not override_effect_good_or_bad_status and not modify_value2:
        match effect.get_id():
            "fantasy_shop_enter_stat_curse", "fantasy_time_bonus_current_health_damage", "fantasy_damage_clamp":
                override_effect_good_or_bad_status = true
            "fantasy_gain_stat_every_killed_enemies":
                override_effect_good_or_bad_status = effect.stat == "hit_protection"
        if override_effect_good_or_bad_status:
            overriden_sign = Sign.NEGATIVE
    return ._boost_effect_value_positively(effect, effect_modifier, override_effect_good_or_bad_status, overriden_sign, modify_value2)

func _fantasy_curse_item(cursed_item_data: ItemParentData, turn_randomization_off: bool, min_modifier: float) -> ItemParentData:
    if not has_effect_fantasy(cursed_item_data.effects):
        return cursed_item_data

    var new_effects: Array = []
    for effect in cursed_item_data.effects:
        if not is_effect_fantasy(effect):
            new_effects.append(effect)
            continue

        var effect_modifier: float = _get_cursed_item_effect_modifier(turn_randomization_off, min_modifier)
        var new_effect: Effect = effect.duplicate()
        if new_effect is PetEffect:
            new_effect.is_cursed = effect.is_cursed
            if new_effect.scene != null and new_effect.scene.resource_path == HEALING_STAR_SCENE_PATH:
                new_effect.value = 2

        match [new_effect.get_id(), new_effect.custom_key_hash]:
            ["fantasy_akishigure_spatula", _]:
                new_effect.materials = []
                for amount in effect.materials:
                    new_effect.materials.append(int(Utils.ncl_curse_effect_value(amount, effect_modifier, {"step": 1})))
            ["fantasy_pipi_cat", _]:
                new_effect.charge_duration = Utils.ncl_curse_effect_value(
                    new_effect.charge_duration,
                    cursed_item_data.curse_factor,
                    {"is_negative": true}
                )
                new_effect.cooldown_duration = Utils.ncl_curse_effect_value(
                    new_effect.cooldown_duration,
                    cursed_item_data.curse_factor,
                    {"is_negative": true}
                )
                new_effect.blow_radius = Utils.ncl_curse_effect_value(
                    new_effect.blow_radius,
                    cursed_item_data.curse_factor
                )
                new_effect.blow_distance_map_ratio = Utils.ncl_curse_effect_value(
                    new_effect.blow_distance_map_ratio,
                    cursed_item_data.curse_factor
                )
                new_effect.stun_duration = Utils.ncl_curse_effect_value(
                    new_effect.stun_duration,
                    cursed_item_data.curse_factor
                )

            ["fantasy_lyd_wig", _]:
                new_effect.value = 2
                if effect.uses_spent >= effect.value:
                    new_effect.uses_spent = new_effect.value
            ["fantasy_inmo_soul_crystal", _]:
                new_effect.scaling_stats = _boost_scaling_sats(effect.scaling_stats, effect_modifier)
            ["fantasy_modric_madrid", _]:
                new_effect.value = min(new_effect.value, 100)
                new_effect.forms = []
                for form in effect.forms:
                    var new_form = form.duplicate()
                    new_form.bonuses = []
                    for bonus in form.bonuses:
                        var new_bonus: Effect = bonus.duplicate()
                        new_bonus.value = _boost_effect_value_positively(bonus, effect_modifier)
                        new_form.bonuses.append(new_bonus)
                    new_effect.forms.append(new_form)
            ["fantasy_autumn_fruit", _]:
                new_effect.interval = Utils.ncl_curse_effect_value(effect.interval, effect_modifier, {"is_negative": true, "min_num": 0.01})
                new_effect.materials = int(ceil(effect.materials * (1.0 + effect_modifier)))
                new_effect.fruit_chance = Utils.ncl_curse_effect_value(effect.fruit_chance, effect_modifier, {"step": 0.0001, "max_num": 1.0})
                new_effect.materials_chance = Utils.ncl_curse_effect_value(effect.materials_chance, effect_modifier, {"step": 0.0001, "max_num": 1.0})
                new_effect.fruit_chance_scaling = Utils.ncl_curse_effect_value(effect.fruit_chance_scaling, effect_modifier, {"step": 0.0001})
                new_effect.materials_chance_scaling = Utils.ncl_curse_effect_value(effect.materials_chance_scaling, effect_modifier, {"step": 0.0001})
                new_effect.bonus_materials = int(ceil(effect.bonus_materials * (1.0 + effect_modifier)))
                new_effect.bonus_materials_scaling = Utils.ncl_curse_effect_value(effect.bonus_materials_scaling, effect_modifier, {"step": 0.0001})
            ["fantasy_bear_sacred_capy", _]:
                # Native code boosts landing stats; duplicate() omits the runtime curse flag.
                new_effect.is_cursed = effect.is_cursed
                new_effect.healing_stats = _boost_weapon_stats_damage(effect.healing_stats, effect_modifier)
                new_effect.blessing_amount = int(ceil(effect.blessing_amount * (1.0 + _get_cursed_item_effect_modifier(turn_randomization_off, min_modifier))))
            ["fantasy_kou_b_hand", _]:
                new_effect.self_loss_percent = Utils.ncl_curse_effect_value(new_effect.self_loss_percent, cursed_item_data.curse_factor)
                new_effect.boss_loss_percent = Utils.ncl_curse_effect_value(new_effect.boss_loss_percent, cursed_item_data.curse_factor)
            ["fantasy_shop_enter_stat_curse", _]:
                new_effect.value = 0 if new_effect.value == 1 else new_effect.value
                new_effect.chance = Utils.ncl_curse_effect_value(new_effect.chance, effect_modifier, {"step": 1})
                new_effect.curse_num = Utils.ncl_curse_effect_value(new_effect.curse_num, effect_modifier, {"step": 1})
            ["fantasy_melee_pet", _], ["fantasy_ranged_pet", _]:
                new_effect.weapon_stats = _boost_weapon_stats_damage(new_effect.weapon_stats, effect_modifier)
            ["fantasy_a135_pet", _]:
                new_effect.weapon_stats = _boost_weapon_stats_damage(effect.weapon_stats, effect_modifier)
                new_effect.laser_weapon_stats = _boost_weapon_stats_damage(effect.laser_weapon_stats, effect_modifier)
            ["fantasy_nightingale_pet", _]:
                new_effect.weapon_stats = _boost_weapon_stats_damage(effect.weapon_stats, effect_modifier)
                new_effect.dash_weapon_stats = _boost_weapon_stats_damage(effect.dash_weapon_stats, effect_modifier)
            ["fantasy_damage_clamp", _]:
                new_effect.value2 = Utils.ncl_curse_effect_value(new_effect.value2, effect_modifier, {"is_negative": true, "step": 1})
            ["fantasy_longinus", _]:
                new_effect.holy_scaling *= 1.0 + effect_modifier
            ["fantasy_erosion", _]:
                new_effect.scaling_stats = _boost_scaling_sats(effect.scaling_stats, effect_modifier)
                new_effect.chance = Utils.ncl_curse_effect_value(new_effect.chance, effect_modifier)
                new_effect.times = Utils.ncl_curse_effect_value(new_effect.times, effect_modifier)
            ["fantasy_dmg_when_pickup_consumable", _]:
                new_effect.value2 = Utils.ncl_curse_effect_value(new_effect.value2, effect_modifier, {"process_negative": false, "step": 1})
                new_effect.scaling_stats = _boost_scaling_sats(effect.scaling_stats, effect_modifier)
            ["fantasy_periodic_radius_damage", _]:
                new_effect.value2 = Utils.ncl_curse_effect_value(new_effect.value2, effect_modifier, {"process_negative": false, "step": 1})
                new_effect.base_cooldown = Utils.ncl_curse_effect_value(new_effect.base_cooldown, effect_modifier, {"is_negative": true, "step": 1})
                new_effect.scaling_stats = _boost_scaling_sats(effect.scaling_stats, effect_modifier)
                new_effect.chance = Utils.ncl_curse_effect_value(new_effect.chance, effect_modifier)
                new_effect.times = Utils.ncl_curse_effect_value(new_effect.times, effect_modifier)
            ["fantasy_tree_radius_tempstats", _]:
                new_effect.range_rate = Utils.ncl_curse_effect_value(new_effect.range_rate, effect_modifier, {"process_negative": false})
            ["fantasy_projectiles_every_x_melee_shoot", _]:
                new_effect.projectile_stats = _boost_weapon_stats_damage(new_effect.projectile_stats, effect_modifier)
            [_, Utils.fantasy_curse_all_on_reroll_hash]:
                new_effect.text_key += "_CURSED"
                cursed_item_data.replaced_by = ItemService.get_element(ItemService.items, new_effect.key_hash)
            [_, Utils.fantasy_extra_curse_enemy_hash]:
                var extra_effect: Effect = Effect.new()
                extra_effect.key = "number_of_enemies"
                extra_effect.key_hash = Keys.number_of_enemies_hash
                extra_effect.value = new_effect.value
                new_effects.append(extra_effect)
        new_effects.append(new_effect)

    cursed_item_data.effects = new_effects
    return cursed_item_data

func has_effect_fantasy(effects: Array) -> bool:
    for effect in effects:
        if is_effect_fantasy(effect):
            return true
    return false

func is_effect_fantasy(effect: Effect) -> bool:
    return effect.get_id().begins_with("fantasy") or effect.key.begins_with("fantasy") or effect.custom_key.begins_with("fantasy")
