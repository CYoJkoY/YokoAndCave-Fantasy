extends Node

const MYMODNAME_MOD_DIR: String = "YokoAndCave-Fantasy/"
const MYMODNAME_LOG: String = "YokoAndCave-Fantasy"

var dir: String = ""
var ext_dir: String = ""

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func _init() -> void:
    dir = ModLoaderMod.get_unpacked_dir() + MYMODNAME_MOD_DIR
    ext_dir = dir + "extensions/"
    # Add Extensions
    install_script_extensions()

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func install_script_extensions() -> void:
    var extensions: Array = [

        "main.gd",
        "consumable.gd",
        # EFFECTS: gain_stat_every_killed_enemies[ 1/3 ], cursed_kill_healing, xp_gain_on_elite_kill
        "sprite_destructible.gd",
        # SYSTEMS: Job[ 1/6 ]
        # STATS: Soul[ 1/3 ]
        # VISUALS: Silver Pocket Watch time distortion
        # ENEMIES: World Tree
        #          Slime
        # EFFECTS: extra_curse_enemy
        # ITEMS: Autumn Fruit native material-drop hooks
        #          gain_stat_for_every_stat[ living_cursed_enemy ]
        #          slow_cursed_enemy,
        #          time_bonus_current_health_damage
        #          random_reload_when_picked_up_gold
        #          projectile_on_enemy_death

        "ui/item_description.gd",
        "ui/item_panel_ui.gd",
        "ui/shop_item.gd",
        "ui/synergy_container.gd",
        # SYSTEMS: Unique weapons

        "services/item_service.gd",
        # SYSTEMS: Job[ 2/6 ]
        # ITEMS: Erosion Items
        # STATS: Holy[ 1/2 ]
        # EFFECTS: gain_stat_for_limited_item
        # ITEMS: Wig shared limit; consumable selection notification

        "enemy.gd",
        # CONTROL: shared dance, airborne and slam ownership
        # WEAPONS: Kou B Hand fixed self-loss
        # STATS: Holy[ 2/2 ]
        # EFFECTS: on_target_enemy_killed_buff_future_target_enemy[ 1/2 ]
        #          cannot_damage_tree (plant targeting, hits and burning)

        "player_run_data.gd",
        # SYSTEMS: Job[ 3/6 ]
        # EFFECTS' NAMES

        "services/utils.gd",
        # HASHES
        # EFFECTS: cannot_damage_tree (ownership and target checks)

        "floating_text_manager.gd",
        # VISUALS: hitbox damage colors

        "music_manager.gd",
        # SYSTEMS: one-shot job theme override

        "shop.gd",
        "coop_shop.gd",
        # SYSTEMS: Blessing Ritual[ 1/2 ]
        # EFFECTS: shop_enter_stat_curse[ 1/2 ],
        #          curse_all_on_reroll,
        #          upgrade_specific_tier_weapons[ 1/2 ]
        #          scrap_specific_tier_weapons_for_items
        #          shop_enter_synthesis

        "inventory.gd",
        # SYSTEMS: Blessing Ritual[ 2/2 ]

        "player.gd",
        # EFFECTS: cannot_damage_tree (incoming plant damage)
        # STATS: Soul[ 2/3 ]
        # CONSUMABLES: Attract Soul
        # EFFECTS: damage_clamp,
        # ITEMS: Wig lethal-hit rescue; shared wave bonuses
        #          Akishigure Spatula fruit material lottery
        #          damage_reflect,
        #          material_loss_on_hit
        #          dmg_when_pickup_consumable
        #          add_stat_when_pickup_consumable
        #          xp_on_consumable
        #          lose_hp_per_second_min_hp
        #          lose_hp_per_second_stop_threshold
        #          heal_per_second

        "services/weapon_service.gd",
        # STATS: Crit Damage, %Pet Attack Speed
        # EFFECTS: crit_overflow
        #          structure_scaling_stats
        #          cannot_damage_tree (fire puddle ownership)

        "player_projectile.gd",
        "burning_particles.gd",
        # EFFECTS: cannot_damage_tree (bounce and burn spread)

        "weapon_data.gd",
        # EFFECTS: per-weapon cumulative growth ownership

        "wave_manager.gd",
        # EFFECTS: extra_elites_next_wave
        #          extra_enemies_each_wave_by_stat

        "entity_service.gd",
        # ITEMS: Prism Tower turret ordering

        "entity_spawner.gd",
        # ENEMIES: Plant Enemies[ 1/3 ]
        #          Enemies with detect ability
        # EFFECTS: on_target_enemy_killed_buff_future_target_enemy[ 2/2 ]
        # ITEMS: Sacred Capy delayed landing

        "ui/entity_description.gd",
        # UI: reusable localized pet stat descriptions

        "melee_weapon.gd",
        # EFFECTS: gain_stat_every_killed_enemies[ 2/3 ]
        #          reload_when_shoot[ 1/2 ]
        #          change_weapon_every_killed_enemies[ 1/2]
        #          cannot_damage_tree (melee targeting)
        #          reload_when_critically_hit[ 1/2 ]
        #          lightning_chain_on_hit[ 1/2 ]
        #          weapon_hit_proc[ 1/2 ]

        "ranged_weapon.gd",
        # EFFECTS: gain_stat_every_killed_enemies[ 3/3 ]
        #          reload_when_shoot[ 2/2 ]
        #          change_weapon_every_killed_enemies[ 2/2]
        #          cannot_damage_tree (ranged targeting)
        #          reload_when_critically_hit[ 2/2 ]
        #          lightning_chain_on_hit[ 2/2 ]
        #          weapon_hit_proc[ 2/2 ]

        "run_data.gd",
        # SYSTEMS: Job[ 4/6 ]
        # STATS: Soul[ 3/3 ]
        # EFFECTS: specific_set_weapon_bonuses
        #          shop_enter_stat_curse[ 2/2 ]
        #          upgrade_specific_tier_weapons[ 2/2 ]
        #          limited_item_bonuses

        "turret.gd",
        # EFFECTS: cannot_damage_tree (turret targeting)
        # EFFECTS: turret_can_pursue_target[ 1/3 ]

        "garden.gd",
        # EFFECTS: turret_can_pursue_target[ 2/3 ]

        "wandering_bot.gd",
        # EFFECTS: turret_can_pursue_target[ 3/3 ]

        "ui/ingame_main_menu.gd",
        # SYSTEMS: Job[ 5/6 ]

        "ui/menus.gd",
        # UI: Fantasy music tracks

        "ui/menu_confirm.gd",
        "ui/menu_restart.gd",
        "ui/menu_end_run.gd",
        "ui/menu_codex.gd",
        # UI: pause menu coop focus

        "ui/menu_item_sets.gd",
        # UI: registered Fantasy jobs in content pack details

        "ui/upgrades_ui_player_container.gd",
        # SYSTEMS: Job[ skip job selection ]

        "ui/upgrades_ui.gd",
        # SYSTEMS: Job[ skip job selection ]

        "ui/end_run.gd",
        # SYSTEMS: Job[ 6/6 ]

        "linked_stats.gd",
        # EFFECTS: crit_overflow_stat

        "neutral.gd",
        # EFFECTS: cannot_damage_tree (tree hits and burning)

        "lootworm_target_behavior.gd",
        # ENEMIES: Plant Enemies[ 2/3 ]
        # EFFECTS: cannot_damage_tree (lootworm targeting)

        "lootworm.gd",
        # EFFECTS: cannot_damage_tree (tree detection)
        # ENEMIES: Plant Enemies[ 3/3 ]

    ]

    for path in extensions:
        var extension_path: String = ext_dir + path
        ModLoaderMod.install_script_extension(extension_path)
