extends ColorRect

signal finished

const PLAYER_PANEL = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/jobs/job_player_panel.tscn")
const JobService = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/job_service.gd")

onready var _players: GridContainer = $Center/Players
var _remaining: int = 0

func open(choices: Dictionary) -> void:
    _remaining = choices.size()
    for player_index in choices:
        var panel = PLAYER_PANEL.instance()
        _players.add_child(panel)
        panel.connect("decided", self, "_on_decided", [player_index])
        if RunData.is_coop_run:
            panel.focus_emulator = _add_focus_emulator(panel, player_index)
        panel.setup(player_index, choices[player_index], choices.size() > 2)
    restore_focus()

func restore_focus() -> void:
    for panel in _players.get_children():
        panel.restore_focus()

func _add_focus_emulator(panel: Control, player_index: int) -> FocusEmulator:
    var base = FocusEmulatorBaseData.new()
    base.path = NodePath("../" + str(get_path_to(panel)))
    base.apply_player_color = true
    base.contain_horizontal_focus = true
    base.contain_vertical_focus = true
    var emulator = FocusEmulator.new()
    emulator.focus_base_data = [base]
    emulator.player_index = player_index
    add_child(emulator)
    return emulator

func _on_decided(job, player_index: int) -> void:
    if job != null:
        JobService.select_job(job, player_index)

    _remaining -= 1
    if _remaining == 0:
        call_deferred("emit_signal", "finished")
