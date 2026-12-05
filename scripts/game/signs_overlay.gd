class_name SignsOverlay
extends Control
## The ojha's niche: the player sets down the signs that do not belong to a
## living wife. It replaces the removed apartment puzzle engine with one authored
## folk ritual. The clue flags gate entry; the three correct signs open the way.

signal closed
signal signs_read

const REQUIRED := 3

var _data: Dictionary = {}
var _selected: Dictionary = {}
var _buttons: Dictionary = {}
var _title: Label
var _intro: Label
var _feedback: Label
var _confirm: Button
var _close: Button
var _closed: bool = false
var _solved: bool = false


func configure(data: Dictionary) -> void:
	_data = data.duplicate(true)
	if is_inside_tree():
		_refresh()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.fill(self)
	_build()
	_refresh()


func _build() -> void:
	var bg := UIKit.background("res://assets/textures/rooms/shak_kitchen.png", 0.34)
	add_child(bg)
	add_child(UIKit.dim_background(Color(0.004, 0.005, 0.006, 0.64)))
	var margin := UIKit.margin(170, 60, 170, 44)
	UIKit.fill(margin)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	_title = UITheme.label("", 32, UITheme.BONE_BRIGHT, UITheme.serif())
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_close = UITheme.button("", 44)
	_close.custom_minimum_size = Vector2(140, 44)
	_close.pressed.connect(_on_close)
	header.add_child(_close)

	_intro = UITheme.label("", 16, UITheme.BONE)
	_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro.add_theme_constant_override("line_spacing", 6)
	root.add_child(_intro)

	root.add_child(UITheme.hairline(UITheme.CRIMSON_DIM, 1))

	for entry: Variant in _data.get("options", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var option: Dictionary = entry
		var id := str(option.get("id", ""))
		var button := UITheme.button("", 54)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 17)
		button.pressed.connect(_toggle.bind(id))
		root.add_child(button)
		_buttons[id] = button

	var expand := Control.new()
	expand.size_flags_vertical = Control.SIZE_EXPAND_FILL
	expand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(expand)

	_feedback = UITheme.label("", 17, UITheme.CRIMSON_GLOW)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size = Vector2(0, 52)
	root.add_child(_feedback)

	_confirm = UITheme.button("", 50)
	_confirm.custom_minimum_size = Vector2(300, 50)
	_confirm.pressed.connect(_on_confirm)
	root.add_child(_confirm)

	add_child(UIKit.crt())


func _refresh() -> void:
	_title.text = Loc.t(str(_data.get("title_key", "signs.title"))).to_upper()
	_intro.text = Loc.t(str(_data.get("intro_key", "signs.intro")))
	_close.text = Loc.t("signs.close").to_upper()
	_confirm.text = Loc.t("signs.confirm").to_upper()
	_confirm.disabled = _selected.size() != REQUIRED or _solved
	for entry: Variant in _data.get("options", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var option: Dictionary = entry
		var id := str(option.get("id", ""))
		var button: Button = _buttons.get(id)
		if button == null:
			continue
		var mark := "✓" if _selected.has(id) else "·"
		var sigil := str(option.get("sigil", ""))
		button.text = "%s   %s   %s" % [mark, sigil, Loc.t(str(option.get("label_key", "")))]
		button.modulate = Color(1.0, 0.90, 0.76, 1.0) if _selected.has(id) else Color(1, 1, 1, 1)


func _toggle(id: String) -> void:
	if _solved or id.is_empty():
		return
	if _selected.has(id):
		_selected.erase(id)
	elif _selected.size() < REQUIRED:
		_selected[id] = true
	else:
		_feedback.text = Loc.t("signs.limit")
		_feedback.add_theme_color_override("font_color", UITheme.MUTED)
		return
	_feedback.text = ""
	Audio.play_ui_preset("click")
	_refresh()


func _on_confirm() -> void:
	if _solved or _selected.size() != REQUIRED:
		return
	var correct: Array = _data.get("correct", [])
	var ok := true
	for id: String in correct:
		if not _selected.has(id):
			ok = false
			break
	if ok:
		_solved = true
		GameState.set_flag(str(_data.get("success_flag", "")), true)
		GameState.add_journal(
			"shk_signs",
			Loc.t("journal.shk_signs.title"),
			Loc.t("journal.shk_signs.body")
		)
		_feedback.text = Loc.t(str(_data.get("success_key", "signs.success")))
		_feedback.add_theme_color_override("font_color", UITheme.BONE_BRIGHT)
		Audio.play_sfx("res://assets/audio/sfx/lock_click.wav", -14.0, 0.0, false)
		signs_read.emit()
		_refresh()
		var tween := create_tween()
		tween.tween_interval(1.8)
		tween.tween_callback(_on_close)
		return
	GameState.change_sanity(float(_data.get("sanity_fail", -1.0)))
	_selected.clear()
	_feedback.text = Loc.t(str(_data.get("fail_key", "signs.fail")))
	_feedback.add_theme_color_override("font_color", UITheme.CRIMSON_GLOW)
	Audio.play_ui_preset("error")
	_refresh()


func is_solved() -> bool:
	return _solved


func _on_close() -> void:
	if _closed:
		return
	_closed = true
	Audio.play_ui_preset("back")
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_close()
