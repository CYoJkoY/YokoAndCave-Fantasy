extends PanelContainer

const JobData = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/jobs/job_data.gd")

onready var _job_description = $"%JobDescription"
onready var _panel: StyleBoxFlat = get_stylebox("panel").duplicate()

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func _ready() -> void:
    add_stylebox_override("panel", _panel)

func set_job(job_data: JobData, player_index: int) -> void:
    show()
    _job_description.set_item(job_data, player_index)
    _panel.border_color = job_data.get_way_color().darkened(0.32)
