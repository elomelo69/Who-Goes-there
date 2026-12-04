extends Control
## CCTV monitor. One feed at a time, a timestamp that is not always right, and
## the option to log an anomaly. The director is suppressed while this is open.

signal closed
signal anomaly_logged

var _feed: TextureRect
var _camera_label: Label
var _note: Label
var _time: Label
var _log_button: Button
var _camera_row: HBoxContainer
var _closed: bool = false
var _static: ColorRect


func _ready() -> void:
	theme = UITheme.theme()
	modulate.a = 0.0
	_build()
	_refresh()
	CCTVSystem.camera_changed.connect(_on_camera_changed)
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.003, 0.005, 0.006, 0.94)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.fill(dim)
	add_child(dim)

	var margin := UIKit.margin(150, 64, 150, 64)
	UIKit.fill(margin)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	root.add_child(header)
	var title := UITheme.label(Loc.t("cctv.title"), 30, UITheme.BONE_BRIGHT, UITheme.serif())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_time = UITheme.label(GameState.clock, 20, UITheme.CRIMSON, UITheme.terminal())
	header.add_child(_time)
	var close := UITheme.button(Loc.t("cctv.close"), 44)
	close.custom_minimum_size = Vector2(140, 44)
	close.pressed.connect(_close)
	header.add_child(close)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _frame_style())
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(frame)
	var feed_stack := Control.new()
	feed_stack.custom_minimum_size = Vector2(0, 440)
	feed_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(feed_stack)

	_feed = TextureRect.new()
	_feed.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_feed.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.fill(_feed)
	feed_stack.add_child(_feed)

	_static = ColorRect.new()
	_static.color = Color(0.22, 0.26, 0.23, 0.05)
	_static.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.fill(_static)
	feed_stack.add_child(_static)

	var scan := ColorRect.new()
	scan.color = Color(0.55, 0.65, 0.58, 0.035)
	scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.fill(scan)
	feed_stack.add_child(scan)

	_camera_label = UITheme.label("", 12, Color(0.75, 0.83, 0.76), UITheme.terminal())
	_camera_label.position = Vector2(24, 18)
	feed_stack.add_child(_camera_label)

	_note = UITheme.label("", 15, Color(0.92, 0.88, 0.74))
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.position = Vector2(24, 0)
	_note.anchor_top = 1.0
	_note.anchor_bottom = 1.0
	_note.anchor_right = 1.0
	_note.offset_left = 24
	_note.offset_right = -24
	_note.offset_top = -90
	_note.offset_bottom = -20
	feed_stack.add_child(_note)

	_camera_row = HBoxContainer.new()
	_camera_row.add_theme_constant_override("separation", 8)
	root.add_child(_camera_row)
	for camera: Dictionary in CCTVSystem.cameras():
		var id := str(camera.get("id", ""))
		var button := UITheme.button(Loc.resolve(camera.get("name", ""), id), 40)
		button.add_theme_font_size_override("font_size", 12)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_camera_pressed.bind(id))
		_camera_row.add_child(button)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 18)
	root.add_child(footer)
	var hint := UITheme.label(Loc.t("cctv.hint"), 11, UITheme.MUTED)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hint)
	_log_button = UITheme.button(Loc.t("cctv.log"), 44)
	_log_button.custom_minimum_size = Vector2(230, 44)
	_log_button.pressed.connect(_on_log_pressed)
	footer.add_child(_log_button)
	add_child(UIKit.crt())


func _refresh() -> void:
	var camera := CCTVSystem.current()
	if camera.is_empty():
		return
	var path := str(camera.get("feed", ""))
	_feed.texture = load(path) if ResourceLoader.exists(path) else null
	_camera_label.text = Loc.resolve(camera.get("name", ""), "").to_upper()
	_time.text = GameState.clock
	var note := CCTVSystem.anomaly_note(CCTVSystem.current_id())
	_note.text = note
	_log_button.visible = not note.is_empty()
	_log_button.disabled = CCTVSystem.logged_camera(CCTVSystem.current_id())
	_update_camera_buttons()


func _update_camera_buttons() -> void:
	var cameras := CCTVSystem.cameras()
	for i in _camera_row.get_child_count():
		if i >= cameras.size():
			break
		var button: Button = _camera_row.get_child(i)
		var id := str(cameras[i].get("id", ""))
		button.disabled = id == CCTVSystem.current_id()


func _on_camera_changed(_camera: Dictionary) -> void:
	Audio.play_sfx("res://assets/audio/sfx/camera_switch.wav", -18.0, 0.0, false)
	_refresh()


func _on_camera_pressed(camera_id: String) -> void:
	CCTVSystem.select(camera_id)


func _on_log_pressed() -> void:
	var note := CCTVSystem.anomaly_note(CCTVSystem.current_id())
	if CCTVSystem.log_anomaly(CCTVSystem.current_id(), note):
		ShiftTasks.complete("log_anomaly")
		Audio.play_sfx("res://assets/audio/sfx/task_chime.wav", -16.0, 0.0, false)
		anomaly_logged.emit()
		_refresh()


func _frame_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.01, 0.016, 0.014, 1.0)
	style.border_color = Color(0.38, 0.46, 0.39, 0.45)
	style.set_border_width_all(2)
	style.set_content_margin_all(10)
	return style


func _close() -> void:
	if _closed:
		return
	_closed = true
	Audio.play_ui_preset("back")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.16)
	await tween.finished
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
