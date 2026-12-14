extends "res://mods-unpacked/Yoko-NewContentLoader/NewContent.gd"

const BASE_CHANCE_DROP_SOUL: float = 0.007
const EARLY_SOUL_BONUS_WAVES: int = 10
const EARLY_SOUL_CHANCE_PER_WAVE: float = 0.0015
const MAX_LUCK_BONUS: float = 1.5

export(Array, Resource) var jobs = []
export(Resource) var soul_data
# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func add_custom_resources() -> void:
    .add_custom_resources()
    _ncl_update_data.baner_illu = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/title_screen/content_set/fantasy_content_banner.png")
    for job in jobs: job._generate_hashes()
    add_if_not_null(ItemService.jobs, jobs)
    ItemService._fantasy_rebuild_jobs_by_stage()

func remove_custom_resources() -> void:
    .remove_custom_resources()
    erase_if_not_null(ItemService.jobs, jobs)
    ItemService._fantasy_rebuild_jobs_by_stage()

func roll_soul_drop() -> ConsumableData:
    var stat_holy: float = Utils.average_all_player_stats(Utils.stat_fantasy_holy_hash)
    var extra_chance_drop_soul: float = Utils.sum_all_player_stats(Utils.fantasy_base_chance_drop_soul_hash) / 100.0
    if stat_holy > 0:
        extra_chance_drop_soul += max(0, EARLY_SOUL_BONUS_WAVES + 1 - RunData.current_wave) * EARLY_SOUL_CHANCE_PER_WAVE
    var luck: float = Utils.average_all_player_stats(Keys.stat_luck_hash)
    var chance_drop_soul_luck_bonus: float = min(MAX_LUCK_BONUS, 1 + luck / (200.0 if luck > 0 else 100.0))
    var chance_drop_soul_holy_bonus: float = 1.0 + 0.5 * stat_holy / (stat_holy + 60.0) if stat_holy > 0 else 0.0
    var chance_drop_soul: float = max(0.0, BASE_CHANCE_DROP_SOUL * chance_drop_soul_luck_bonus * chance_drop_soul_holy_bonus) + extra_chance_drop_soul
    if Utils.get_chance_success(clamp(chance_drop_soul, 0.0, 1.0)): return soul_data

    return null
