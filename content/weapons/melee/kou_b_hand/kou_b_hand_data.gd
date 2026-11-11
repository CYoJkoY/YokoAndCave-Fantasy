extends "res://items/global/weapon_data.gd"

const SHOOTING_BEHAVIOR = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/weapons/melee/kou_b_hand/kou_b_hand_shooting_behavior.gd")


func get_weapon_stats_text(player_index: int, hide_if_non_unlock_in_codex: bool = false) -> String:
    if _is_locked_in_codex() and hide_if_non_unlock_in_codex:
        return ""
    var current_stats: WeaponStats = get_current_stats(player_index)
    var compared_stats: WeaponStats = stats_compare_to.get_current_stats(player_index) if stats_compare_to != null else stats
    var duration: float = SHOOTING_BEHAVIOR.get_animation_duration(current_stats, player_index) + current_stats.cooldown / 60.0
    # Upgrade previews compare both full attack cycles with the same player bonuses.
    var compared_duration: float = SHOOTING_BEHAVIOR.get_animation_duration(compared_stats, player_index if stats_compare_to != null else -1, stats_compare_to != null) + compared_stats.cooldown / 60.0
    var step: float = 0.001 if duration < 0.2 else 0.01
    var cooldown_text: String = current_stats.get_signed_col_a(-duration, -compared_duration) + str(stepify(duration, step)) + "s" + current_stats.col_b
    var label: String = current_stats.get_col_a() + tr("COOLDOWN") + current_stats.col_b
    var original_line: String = Text.text("STAT_FORMATTED", [label, current_stats.get_cooldown_text(compared_stats, player_index)])
    var replacement_line: String = Text.text("STAT_FORMATTED", [label, cooldown_text])
    var text: String = current_stats.get_text(compared_stats, player_index, effects).replace(original_line, replacement_line)
    if stats_compare_to != null:
        var scaling_text: String = WeaponService.get_scaling_stats_icon_text(current_stats.scaling_stats)
        var compared_scaling_text: String = WeaponService.get_scaling_stats_icon_text(current_stats.scaling_stats, compared_stats.scaling_stats)
        text = text.replace(scaling_text, compared_scaling_text)
    return text
