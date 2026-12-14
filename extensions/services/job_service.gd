extends Reference

const JobData = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/jobs/job_data.gd")
const CHOICE_COUNT = 4

enum Slot { S1 = 0, S2_FIRST = 1, S2_SECOND = 2, EXTRA_S1 = 3 }

static func get_stage_for_wave(wave: int) -> int:
    match wave:
        1, 5: return JobData.Stage.S1
        10, 15: return JobData.Stage.S2
    return -1

static func get_next_slot(stage: int, player_index: int) -> int:
    var owned: Dictionary = RunData.players_data[player_index].jobs
    match stage:
        JobData.Stage.S1:
            if RunData.current_wave == 1:
                if !RunData.get_player_effect_bool(Utils.fantasy_extra_s1_job_wave_one_hash, player_index): return -1
                return -1 if owned.has(Slot.EXTRA_S1) else Slot.EXTRA_S1
            return -1 if owned.has(Slot.S1) else Slot.S1
        JobData.Stage.S2:
            if !owned.has(Slot.S2_FIRST): return Slot.S2_FIRST
            if !owned.has(Slot.S2_SECOND): return Slot.S2_SECOND
    return -1

static func get_menu_jobs(stage: int) -> Array:
    var result: Array = []
    for way in JobData.WAYS:
        for job in ItemService.jobs_by_stage[stage]:
            if job.way_id == way: result.append(job)
    return result

static func get_candidates(stage: int, player_index: int) -> Array:
    var owned: Dictionary = RunData.players_data[player_index].jobs
    var excluded_ids: Dictionary = {}
    for job in owned.values():
        excluded_ids[job.my_id] = true

    var way: String = ""
    if stage == JobData.Stage.S2:
        var s1_job: JobData = owned.get(Slot.S1, owned.get(Slot.EXTRA_S1))
        way = s1_job.way_id if s1_job != null else JobData.UNIVERSAL

    var candidates: Array = []
    var same_way: Array = []
    for job in ItemService.jobs_by_stage[stage]:
        if excluded_ids.has(job.my_id): continue
        if way != "" and job.way_id != JobData.UNIVERSAL:
            if job.way_id != way: continue
            same_way.append(job)
        candidates.append(job)
        excluded_ids[job.my_id] = true

    candidates.shuffle()
    if !same_way.empty():
        var first = same_way[randi() % same_way.size()]
        candidates.erase(first)
        candidates.push_front(first)
    if candidates.size() > CHOICE_COUNT:
        candidates.resize(CHOICE_COUNT)
    return candidates

static func select_job(job: JobData, player_index: int) -> void:
    var slot: int = get_next_slot(job.stage, player_index)
    if slot == -1: return

    var selected: JobData = job.create_for_player()
    var player = RunData.players_data[player_index]
    RunData.apply_item_effects(selected, player_index)
    player.jobs[slot] = selected
    player.effects[Utils.fantasy_job_count_hash] = player.jobs.size()
    RunData.update_item_related_effects(player_index)
    LinkedStats.reset_player(player_index)
