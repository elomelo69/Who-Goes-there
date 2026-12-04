extends Control
## Night-shift duty checklist. A quiet clipboard, not a quest log.

signal closed

var _tasks: Array = []
var _completed: Array = []
var _list: VBoxContainer
var _progress: Label
var _closed: bool = false


func configure(tasks: Array, completed: Array) -> void:
	_tasks = tasks.duplicate(true)
	_completed = completed.duplicate()


func _ready() -> void:
	theme = UITheme.theme()
	modulate.a = 0.0
	_build()
	_populate()
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.004, 0.006, 0.008, 0.84)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.fill(dim)
	add_child(dim)

	var margin := UIKit.margin(190, 76, 190, 76)
	UIKit.fill(margin)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	margin.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	panel.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	root.add_child(header)
	var title := UITheme.label(Loc.t("tasks.title"), 34, UITheme.BONE_BRIGHT, UITheme.serif())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := UITheme.button(Loc.t("tasks.close"), 44)
	close.custom_minimum_size = Vector2(140, 44)
	close.pressed.connect(_close)
	header.add_child(close)

	_progress = UITheme.label("", 11, UITheme.MUTED)
	root.add_child(_progress)
	root.add_child(UITheme.hairline(Color(0.72, 0.20, 0.23, 0.3), 1))
	root.add_child(UITheme.label(Loc.t("tasks.caption"), 11, UITheme.MUTED_DIM))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	add_child(UIKit.crt())


func _populate() -> void:
	for child in _list.get_children():
		child.queue_free()
	var required := 0
	var done_required := 0
	for index in _tasks.size():
		var task: Dictionary = _tasks[index]
		var task_id := str(task.get("id", ""))
		var done := _completed.has(task_id)
		if bool(task.get("required", true)):
			required += 1
			if done:
				done_required += 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		_list.add_child(row)

		var mark := UITheme.label("■" if done else "□", 20, UITheme.CRIMSON_GLOW if done else UITheme.MUTED_DIM, UITheme.terminal())
		mark.custom_minimum_size = Vector2(30, 0)
		row.add_child(mark)

		var block := VBoxContainer.new()
		block.add_theme_constant_override("separation", 4)
		block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(block)
		var title_color := UITheme.MUTED if done else UITheme.BONE_BRIGHT
		var heading := UITheme.label(Loc.resolve(task.get("title", ""), task_id), 20, title_color, UITheme.serif())
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(heading)
		var body := UITheme.label(Loc.resolve(task.get("description", ""), ""), 14, UITheme.MUTED)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(body)
		var room_key := "room." + str(task.get("room", ""))
		var where := Loc.t(room_key) if Loc.has_key(room_key) else str(task.get("room", ""))
		var meta := UITheme.label(("COMPLETED" if done else where).to_upper(), 10, UITheme.CRIMSON if done else UITheme.MUTED_DIM)
		block.add_child(meta)
		if index < _tasks.size() - 1:
			_list.add_child(UITheme.hairline(Color(0.3, 0.28, 0.26, 0.22), 1))
	_progress.text = Loc.t("tasks.progress") % [done_required, required]


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.024, 0.029, 0.034, 0.98)
	style.border_color = Color(0.55, 0.52, 0.47, 0.22)
	style.set_border_width_all(1)
	style.set_content_margin_all(28)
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
