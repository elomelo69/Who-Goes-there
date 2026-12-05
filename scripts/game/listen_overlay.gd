class_name ListenOverlay
extends Control

## The listening trial. Three authored cues arrive from the left or right wall;
## the player answers each one. The audio is genuinely panned, but the trial is
## never audio-only: a directional caption is available on request, so a deaf
## or sound-off player can complete it.

signal closed
signal solved_trial(flag: String)

var _data: Dictionary = {}
var _rounds: Array = []
var _index: int = 0
var _title: Label
var _intro: Label
var _progress: Label
var _feedback: Label
var _left: Button
var _right: Button
var _replay: Button
var _help: Button
var _close: Button
var _finished: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.fill(self)
	_build()
	if not _data.is_empty():
		_title.text = Loc.t(str(_data.get("title_key", "listen.title"))).to_upper()
		_intro.text = Loc.t(str(_data.get("intro_key", "listen.intro")))
		_refresh_texts()
	_start_round()


func configure(data: Dictionary) -> void:
	_data = data.duplicate(true)
	_rounds = _data.get("rounds", [])
	if is_inside_tree():
		_title.text = Loc.t(str(_data.get("title_key", "listen.title"))).to_upper()
		_intro.text = Loc.t(str(_data.get("intro_key", "listen.intro")))
		_refresh_texts()
		_start_round()


func _build() -> void:
	var bg := UIKit.background("res://assets/textures/rooms/shak_kitchen.png", 0.30)
	add_child(bg)
	add_child(UIKit.dim_background(Color(0.004, 0.005, 0.006, 0.62)))
	var left_hint := UITheme.label("<", 150, Color(0.72, 0.20, 0.22, 0.20), UITheme.serif())
	left_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	left_hint.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	left_hint.offset_left = 60
	left_hint.offset_right = 200
	left_hint.offset_top = -110
	left_hint.offset_bottom = 110
	add_child(left_hint)
	var right_hint := UITheme.label(">", 150, Color(0.72, 0.20, 0.22, 0.20), UITheme.serif())
	right_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	right_hint.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	right_hint.offset_left = -200
	right_hint.offset_right = -60
	right_hint.offset_top = -110
	right_hint.offset_bottom = 110
	add_child(right_hint)
	var center := CenterContainer.new()
	UIKit.fill(center)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	_title = UITheme.label("", 26, UITheme.BONE_BRIGHT, UITheme.serif())
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_close = UITheme.button("", 44)
	_close.custom_minimum_size = Vector2(120, 44)
	_close.pressed.connect(_on_close)
	header.add_child(_close)

	_intro = UITheme.label("", 16, UITheme.BONE_BRIGHT)
	_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_intro)
	_progress = UITheme.label("", 14, UITheme.BONE_BRIGHT)
	box.add_child(_progress)
	box.add_child(UITheme.hairline(UITheme.CRIMSON_DIM, 1))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_left = UITheme.button("", 52)
	_left.custom_minimum_size = Vector2(0, 52)
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left.pressed.connect(submit.bind(-1))
	row.add_child(_left)
	_right = UITheme.button("", 52)
	_right.custom_minimum_size = Vector2(0, 52)
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.pressed.connect(submit.bind(1))
	row.add_child(_right)

	_feedback = UITheme.label("", 16, UITheme.CRIMSON_GLOW)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_feedback)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 12)
	box.add_child(tools)
	_replay = UITheme.button("", 44)
	_replay.custom_minimum_size = Vector2(190, 44)
	_replay.pressed.connect(_replay_round)
	tools.add_child(_replay)
	_help = UITheme.button("", 44)
	_help.custom_minimum_size = Vector2(230, 44)
	_help.pressed.connect(_show_direction)
	tools.add_child(_help)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(spacer)


func _refresh_texts() -> void:
	_left.text = Loc.t("listen.left").to_upper()
	_right.text = Loc.t("listen.right").to_upper()
	_replay.text = Loc.t("listen.replay").to_upper()
	_help.text = Loc.t("listen.help").to_upper()
	_close.text = Loc.t("listen.close").to_upper()


func _start_round() -> void:
	if _rounds.is_empty() or _finished:
		return
	_refresh_texts()
	_feedback.text = ""
	_progress.text = Loc.t("listen.progress") % [_index + 1, _rounds.size()]
	var round_data: Dictionary = _rounds[_index]
	var cue := str(round_data.get("cue", ""))
	FolkDirector.play_cue(cue, true)


func _replay_round() -> void:
	if _finished or _rounds.is_empty():
		return
	FolkDirector.play_cue(str((_rounds[_index] as Dictionary).get("cue", "")), true)


func _show_direction() -> void:
	if _finished or _rounds.is_empty():
		return
	var answer := int((_rounds[_index] as Dictionary).get("answer", 0))
	var key := "listen.help_left" if answer < 0 else "listen.help_right"
	_feedback.text = Loc.t(key)
	_feedback.add_theme_color_override("font_color", UITheme.MUTED)


## Public so the QA suite can answer deterministically without synthesised input.
func submit(side: int) -> bool:
	if _finished or _rounds.is_empty():
		return false
	var answer := int((_rounds[_index] as Dictionary).get("answer", 0))
	if side != answer:
		_feedback.text = Loc.t("listen.wrong")
		_feedback.add_theme_color_override("font_color", UITheme.CRIMSON_GLOW)
		Audio.play_ui_preset("error")
		return false
	_index += 1
	_feedback.text = Loc.t("listen.correct")
	_feedback.add_theme_color_override("font_color", UITheme.BONE)
	if _index >= _rounds.size():
		_finished = true
		GameState.set_flag(str(_data.get("success_flag", "")), true)
		solved_trial.emit(str(_data.get("success_flag", "")))
		_progress.text = Loc.t("listen.done")
		var tween := create_tween()
		tween.tween_interval(0.45)
		tween.tween_callback(_on_close)
		return true
	_start_round()
	return true


func is_finished() -> bool:
	return _finished


func round_index() -> int:
	return _index


func _on_close() -> void:
	closed.emit()
	queue_free()
