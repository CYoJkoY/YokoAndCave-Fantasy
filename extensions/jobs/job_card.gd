extends PanelContainer

const JobData = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/jobs/job_data.gd")

onready var button: Button = $Padding/Body/Choose
onready var _portrait: VBoxContainer = $Padding/Body/Portrait
onready var _description: ItemDescription = $Padding/Body/Description
onready var _panel: StyleBoxFlat = get_stylebox("panel").duplicate()

var _accent: Color

func _ready() -> void:
    add_stylebox_override("panel", _panel)
    _description.get_scroll_container().rect_min_size.y = 0
    _description.get_node("HBoxContainer").visible = RunData.is_coop_run
    _portrait.visible = !RunData.is_coop_run
    button.visible = !RunData.is_coop_run
    if RunData.is_coop_run: return
    button.connect("focus_entered", self, "_highlight", [true])
    button.connect("focus_exited", self, "_highlight", [false])

func show_job(job: JobData, player_index: int) -> void:
    if _description.item == job: return
    _accent = job.get_way_color()
    _description.set_item(job, player_index)
    _highlight(RunData.is_coop_run)
    if RunData.is_coop_run: return

    _portrait.get_node("Disc/Icon").texture = job.get_icon()
    _portrait.get_node("Name").text = job.get_name_text()
    _portrait.get_node("Way").text = job.get_way_text()
    _portrait.get_node("Way").modulate = _accent
    _portrait.get_node("Rule").color = _accent.darkened(0.45)

func _highlight(active: bool) -> void:
    _panel.border_color = _accent if active else _accent.darkened(0.55)
    _panel.bg_color = Color("29272b") if active else Color("161518")
    _description.set_process(active)
