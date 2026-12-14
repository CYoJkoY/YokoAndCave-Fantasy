extends PanelContainer

signal decided(job)

const CARD = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/jobs/job_card.tscn")
const OPTION = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/jobs/job_option.tscn")
const COOP_TITLE_FONT = preload("res://resources/fonts/actual/base/font_32_outline.tres")
const COOP_SKIP_FONT = preload("res://resources/fonts/actual/base/font_26_outline.tres")

export(StyleBox) var coop_panel_style

onready var _coop_frame: NinePatchRect = $CoopFrame
onready var _padding: MarginContainer = $Padding
onready var _content: VBoxContainer = $Padding/Content
onready var _player_badge: PanelContainer = $Padding/Content/HeaderWrap/Header/PlayerBadge
onready var _player_label: Label = $Padding/Content/HeaderWrap/Header/PlayerBadge/Player
onready var _title: Label = $Padding/Content/HeaderWrap/Header/Title
onready var _flourish: TextureRect = $Padding/Content/HeaderWrap/Flourish
onready var _body: HBoxContainer = $Padding/Content/Body
onready var _options: VBoxContainer = $Padding/Content/Body/Options
onready var _skip: Button = $Padding/Content/Skip
onready var _ready_overlay: CenterContainer = $Padding/Content/ReadyOverlay

var focus_emulator: FocusEmulator
var _player_index: int
var _last_button: Button
var _decided: bool = false

func setup(player_index: int, jobs: Array, compact: bool) -> void:
    _player_index = player_index
    var buttons: Array
    if RunData.is_coop_run:
        _setup_coop_layout(compact)
        buttons = _build_coop_list(jobs)
    else:
        buttons = _build_cards(jobs)

    for i in buttons.size():
        buttons[i].connect("pressed", self, "_decide", [jobs[i]])
    _skip.connect("pressed", self, "_decide", [null])
    _setup_focus(buttons)

func _setup_coop_layout(compact: bool) -> void:
    _player_badge.show()
    _options.show()
    _coop_frame.show()
    var p_color: Color = CoopService.get_player_color(_player_index)
    rect_min_size = Vector2(920, 506 if compact else 704)
    add_stylebox_override("panel", coop_panel_style)
    _coop_frame.self_modulate = Color(p_color.r, p_color.g, p_color.b, 0.78)

    _padding.add_constant_override("margin_left", 22)
    _padding.add_constant_override("margin_right", 22)
    _padding.add_constant_override("margin_top", 16 if compact else 20)
    _padding.add_constant_override("margin_bottom", 16 if compact else 20)
    _content.add_constant_override("separation", 8 if compact else 12)
    _body.add_constant_override("separation", 14)
    _options.add_constant_override("separation", 8 if compact else 10)

    _player_badge.self_modulate = p_color
    _player_label.text = tr("COOP_PLAYER").format([_player_index + 1])
    _player_label.modulate = p_color.lightened(0.2)

    _title.add_font_override("font", COOP_TITLE_FONT)
    _flourish.rect_min_size.y = 20
    _flourish.modulate = Color(p_color.r, p_color.g, p_color.b, 0.85)

    _skip.rect_min_size = Vector2(186, 42 if compact else 48)
    _skip.add_font_override("font", COOP_SKIP_FONT)

    $Padding/Content/ReadyOverlay/Medallion/Ring.modulate = p_color.lightened(0.15)

func _setup_focus(buttons: Array) -> void:
    var use_mouse: bool = !RunData.is_coop_run or !CoopService.is_player_using_gamepad(_player_index)
    for button in buttons + [_skip]:
        button.connect("focus_entered", self, "_remember_focus", [button])
        button.grab_focus_with_mouse = use_mouse
    if RunData.is_coop_run:
        var last: Button = buttons.back()
        last.focus_neighbour_bottom = last.get_path_to(_skip)
        buttons[0].focus_neighbour_top = buttons[0].get_path_to(_skip)
        _skip.focus_neighbour_top = _skip.get_path_to(last)
        _skip.focus_neighbour_bottom = _skip.get_path_to(buttons[0])
    else:
        for card_button in buttons:
            card_button.focus_neighbour_bottom = card_button.get_path_to(_skip)
    _last_button = buttons[0]

func _build_cards(jobs: Array) -> Array:
    var buttons: Array = []
    for job in jobs:
        var card = CARD.instance()
        _body.add_child(card)
        card.show_job(job, _player_index)
        buttons.append(card.button)
    return buttons

func _build_coop_list(jobs: Array) -> Array:
    var buttons: Array = []
    var preview = CARD.instance()
    _body.add_child(preview)
    for job in jobs:
        var option = OPTION.instance()
        _options.add_child(option)
        option.setup(job)
        option.connect("focus_entered", preview, "show_job", [job, _player_index])
        buttons.append(option)

    return buttons

func _remember_focus(button: Button) -> void:
    _last_button = button
    if !RunData.is_coop_run and button != _skip:
        _skip.focus_neighbour_top = _skip.get_path_to(button)

func restore_focus() -> void:
    if _decided: return
    Utils.focus_player_control(_last_button, _player_index, focus_emulator)

func _decide(job) -> void:
    if _decided or get_tree().paused: return
    _decided = true
    if focus_emulator != null:
        focus_emulator.focused_control = null
        focus_emulator.set_process_input(false)
        _body.hide()
        _skip.hide()
        _title.hide()
        _ready_overlay.show()
        modulate = Color(0.74, 0.74, 0.78, 0.92)
    emit_signal("decided", job)
