extends MyMenuButton

const JobData = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/jobs/job_data.gd")

onready var _stripe: Panel = $Stripe
onready var _icon: TextureRect = $IconSlot/Disc/Icon
onready var _ring: TextureRect = $IconSlot/Ring
onready var _name: Label = $Info/Name
onready var _way: Label = $Info/Way

var _accent: Color

func _ready() -> void:
    connect("focus_entered", self, "_set_highlighted", [true])
    connect("focus_exited", self, "_set_highlighted", [false])

func setup(job: JobData) -> void:
    _accent = job.get_way_color()
    _icon.texture = job.get_icon()
    _name.text = job.get_name_text()
    _way.text = job.get_way_text()
    _set_highlighted(false)

func _set_highlighted(active: bool) -> void:
    _stripe.self_modulate = _accent.lightened(0.20) if active else _accent.darkened(0.45)
    _stripe.margin_right = 18.0 if active else 15.0
    _ring.modulate = _accent.lightened(0.18) if active else _accent.darkened(0.45)
    _icon.modulate = Color.white if active else Color(0.84, 0.84, 0.88, 1.0)
    _name.modulate = Color.white if active else Color(0.78, 0.78, 0.82, 1.0)
    _way.modulate = _accent.lightened(0.18) if active else _accent.darkened(0.20)
