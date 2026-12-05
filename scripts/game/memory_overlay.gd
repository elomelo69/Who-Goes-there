class_name MemoryOverlay
extends Control

## A short interactive memory: the present room dissolves into the same room as
## it was, a document is read, and looking closer yields a fact the player can
## use in the present. No 3D scene is built; the transition is a painted plate
## crossfade with its own sound and narration.

signal closed
signal clue_found(memory_id: String, flag: String)

const SETTLE_SECONDS := 1.15

var _memory_id: String = ""
var _data: Dictionary = {}
var _present: TextureRect
var _past: TextureRect
var _title: Label
var _body: Label
var _clue: Label
var _look: Button
var _close: Button
var _revealed: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.fill(self)
	_build()
	if not _data.is_empty():
		_refresh()
	_animate_in()


func configure(memory_id: String, data: Dictionary) -> void:
	_memory_id = memory_id
	_data = data.duplicate(true)
	if is_inside_tree():
		_refresh()


func _build() -> void:
	add_child(UIKit.dim_background(Color(0.004, 0.005, 0.006, 0.94)))
	var margin := UIKit.margin(150, 60, 150, 44)
	UIKit.fill(margin)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	_title = UITheme.label("", 30, UITheme.BONE_BRIGHT, UITheme.serif())
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_close = UITheme.button("", 44)
	_close.custom_minimum_size = Vector2(140, 44)
	_close.pressed.connect(_on_close)
	header.add_child(_close)

	root.add_child(UITheme.hairline(UITheme.CRIMSON_DIM, 1))

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(0, 360)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(frame)
	var stack := Control.new()
	stack.custom_minimum_size = Vector2(0, 340)
	frame.add_child(stack)
	_present = TextureRect.new()
	_present.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_present.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UIKit.fill(_present)
	stack.add_child(_present)
	_past = TextureRect.new()
	_past.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_past.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_past.modulate.a = 0.0
	UIKit.fill(_past)
	stack.add_child(_past)

	_body = UITheme.label("", 17, UITheme.BONE_BRIGHT)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_body)

	_clue = UITheme.label("", 17, UITheme.CRIMSON_GLOW)
	_clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_clue.visible = false
	root.add_child(_clue)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 14)
	root.add_child(actions)
	_look = UITheme.button("", 46)
	_look.custom_minimum_size = Vector2(230, 46)
	_look.pressed.connect(reveal_clue)
	actions.add_child(_look)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(spacer)


func _refresh() -> void:
	_title.text = Loc.t(str(_data.get("title_key", "memory.title"))).to_upper()
	_body.text = Loc.t(str(_data.get("body_key", "memory.body")))
	_clue.text = Loc.t(str(_data.get("clue_key", "memory.clue")))
	_look.text = Loc.t("memory.look_closer").to_upper()
	_close.text = Loc.t("memory.close").to_upper()
	var present_path := str(_data.get("present", ""))
	var past_path := str(_data.get("past", ""))
	if ResourceLoader.exists(present_path):
		_present.texture = load(present_path)
	if ResourceLoader.exists(past_path):
		_past.texture = load(past_path)
	_look.visible = not _revealed
	_clue.visible = _revealed


func _animate_in() -> void:
	if _past == null:
		return
	_past.modulate.a = 0.0
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(0.35)
	tween.tween_property(_past, "modulate:a", 1.0, SETTLE_SECONDS)
	tween.tween_callback(func() -> void:
		if not Narrator.has_line(str(_data.get("narration", ""))):
			return
		Narrator.say(str(_data.get("narration", "")), 22)
	)


func reveal_clue() -> void:
	if _revealed:
		return
	_revealed = true
	_clue.visible = true
	_look.visible = false
	var flag := str(_data.get("grants_flag", ""))
	if not flag.is_empty():
		GameState.set_flag(flag, true)
	Audio.play_sfx("res://assets/audio/sfx/lock_click.wav", -18.0, 0.0, false)
	clue_found.emit(_memory_id, flag)


func is_revealed() -> bool:
	return _revealed


func memory_id() -> String:
	return _memory_id


func _on_close() -> void:
	closed.emit()
	queue_free()
