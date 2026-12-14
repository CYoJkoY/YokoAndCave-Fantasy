extends PanelContainer

const JobData = preload("res://mods-unpacked/YokoAndCave-Fantasy/content/jobs/job_data.gd")

export(StyleBox) var coop_desc_style

onready var button: Button = $Padding/Body/Choose
onready var _frame: NinePatchRect = $Frame
onready var _description: ItemDescription = $Padding/Body/DescWell/Description
onready var _tween: Tween = $AnimTween

onready var _panel: StyleBoxFlat = get_stylebox("panel").duplicate()

var _accent: Color
var _icon: TextureRect
var _ring: TextureRect
var _name: Label
var _badge: PanelContainer
var _way: Label
var _divider: TextureRect

func _ready() -> void:
    add_stylebox_override("panel", _panel)
    _description.get_scroll_container().rect_min_size.y = 0
    _description.get_node("HBoxContainer").hide()

    var is_coop: bool = RunData.is_coop_run
    var portrait: VBoxContainer = $Padding/Body/Portrait
    var coop_header: VBoxContainer = $Padding/Body/CoopHeader
    portrait.visible = !is_coop
    coop_header.visible = is_coop
    button.visible = !is_coop

    var medallion: CenterContainer = coop_header.get_node("Row/Medallion") if is_coop else portrait.get_node("Medallion")
    var info: VBoxContainer = coop_header.get_node("Row/Info") if is_coop else portrait
    _icon = medallion.get_node("Disc/Icon")
    _ring = medallion.get_node("Ring")
    _name = info.get_node("Name")
    _badge = info.get_node("WayBadge")
    _way = _badge.get_node("Way")
    _divider = (coop_header if is_coop else portrait).get_node("Divider")

    if is_coop:
        var padding: MarginContainer = $Padding
        var desc_well: PanelContainer = $Padding/Body/DescWell
        padding.add_constant_override("margin_left", 20)
        padding.add_constant_override("margin_right", 20)
        padding.add_constant_override("margin_top", 16)
        padding.add_constant_override("margin_bottom", 16)
        desc_well.add_stylebox_override("panel", coop_desc_style)
        return

    connect("resized", self, "_update_pivot")
    button.connect("focus_entered", self, "_highlight", [true])
    button.connect("focus_exited", self, "_highlight", [false])

func _update_pivot() -> void:
    rect_pivot_offset = rect_size * 0.5

func show_job(job: JobData, player_index: int) -> void:
    if _description.item == job: return
    _accent = job.get_way_color()
    _description.set_item(job, player_index)
    _icon.texture = job.get_icon()
    _name.text = job.get_name_text()
    _way.text = job.get_way_text()
    _way.modulate = _accent.lightened(0.16)
    _badge.self_modulate = _accent
    _divider.modulate = Color(_accent.r, _accent.g, _accent.b, 0.85)
    if !RunData.is_coop_run:
        _style_choose_button()
    _highlight(RunData.is_coop_run, true)

func _style_choose_button() -> void:
    var normal: StyleBoxFlat = button.get_stylebox("normal").duplicate()
    normal.bg_color = Color(0.10, 0.10, 0.115, 0.94)
    normal.border_color = _accent.darkened(0.38)
    var focus: StyleBoxFlat = button.get_stylebox("focus").duplicate()
    focus.bg_color = _accent
    var pressed: StyleBoxFlat = button.get_stylebox("pressed").duplicate()
    pressed.bg_color = _accent.darkened(0.14)
    button.add_stylebox_override("normal", normal)
    button.add_stylebox_override("hover", focus)
    button.add_stylebox_override("focus", focus)
    button.add_stylebox_override("pressed", pressed)

func _highlight(active: bool, instant: bool = false) -> void:
    _description.set_process(active)
    var bg_col := Color("242429") if active else Color("17171a")
    bg_col.a = 0.98 if active else 0.95
    _panel.bg_color = bg_col

    var frame_col := _accent.lightened(0.12) if active else _accent.darkened(0.46)
    var ring_col := frame_col if active else _accent.darkened(0.32)
    if instant:
        _frame.self_modulate = frame_col
        _ring.modulate = ring_col
        return

    _tween.remove_all()
    var target_scale := Vector2(1.022, 1.022) if active else Vector2.ONE
    _tween.interpolate_property(_frame, "self_modulate", _frame.self_modulate, frame_col, 0.14, Tween.TRANS_CUBIC, Tween.EASE_OUT)
    _tween.interpolate_property(_ring, "modulate", _ring.modulate, ring_col, 0.14, Tween.TRANS_CUBIC, Tween.EASE_OUT)
    _tween.interpolate_property(self, "rect_scale", rect_scale, target_scale, 0.14, Tween.TRANS_CUBIC, Tween.EASE_OUT)
    _tween.start()
