extends VBoxContainer

signal decided(job)

const CARD = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/jobs/job_card.tscn")
const OPTION = preload("res://mods-unpacked/YokoAndCave-Fantasy/extensions/jobs/job_option.tscn")
const SMALL_TITLE = preload("res://resources/fonts/actual/base/font_35_outline.tres")

onready var _body: HBoxContainer = $Body
onready var _options: VBoxContainer = $Body/Options
onready var _skip: Button = $Skip

var focus_emulator: FocusEmulator
var _player_index: int
var _last_button: Button
var _decided: bool = false

func setup(player_index: int, jobs: Array, compact: bool) -> void:
    _player_index = player_index
    $Header/Player.visible = RunData.is_coop_run
    _options.visible = RunData.is_coop_run
    var buttons: Array
    if RunData.is_coop_run:
        rect_min_size = Vector2(910, 500 if compact else 678)
        $Header/Player.text = tr("COOP_PLAYER").format([player_index + 1])
        $Header/Player.modulate = CoopService.get_player_color(player_index)
        $Header/Title.add_font_override("font", SMALL_TITLE)
        buttons = _build_coop_list(jobs)
    else:
        rect_min_size = Vector2(1760, 880)
        buttons = _build_cards(jobs)

    for i in buttons.size():
        buttons[i].connect("pressed", self, "_decide", [jobs[i]])
    _skip.connect("pressed", self, "_decide", [null])
    _setup_focus(buttons)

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
        option.get_node("Icon").texture = job.get_icon()
        option.get_node("Name").text = job.get_name_text()
        option.get_node("Stripe").color = job.get_way_color()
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
        $Header/Title.hide()
        $Check.show()
    emit_signal("decided", job)
