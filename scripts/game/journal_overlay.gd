extends Control
## Journal. Lists clues and observations gathered during the night.

signal closed()

var _entries: Array = []
var _list: VBoxContainer
var _empty: Label
var _title: Label
var _close_button: Button
var _closed: bool = false


func configure(entries: Array) -> void:
	_entries = entries.duplicate(true)


func _ready() -> void:
	theme = UITheme.theme()
	modulate.a = 0.0
	_build()
	_populate()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.2)


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.004, 0.006, 0.008, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.fill(dim)
	add_child(dim)

	var margin := UIKit.margin(96, 64, 96, 64)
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
	header.add_theme_constant_override("separation", 20)
	root.add_child(header)

	_title = UITheme.label("", 34, UITheme.BONE_BRIGHT, UITheme.serif())
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)

	_close_button = UITheme.button("", 44)
	_close_button.custom_minimum_size = Vector2(150, 44)
	_close_button.pressed.connect(_close)
	header.add_child(_close_button)

	root.add_child(UITheme.hairline(Color(0.72, 0.20, 0.23, 0.30), 1))

	var caption := UITheme.label("", 10, UITheme.MUTED_DIM)
	root.add_child(caption)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 22)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)

	_empty = UITheme.label("", 16, UITheme.MUTED)
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(_empty)

	_title.text = Loc.t("journal.title").to_upper()
	_close_button.text = Loc.t("journal.close").to_upper()
	caption.text = Loc.t("journal.entries")
	_empty.text = Loc.t("journal.empty")

	add_child(UIKit.crt())


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.024, 0.029, 0.034, 0.97)
	style.border_color = Color(0.55, 0.52, 0.47, 0.22)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 24
	style.content_margin_bottom = 22
	return style


func _populate() -> void:
	for child in _list.get_children():
		if child != _empty:
			child.queue_free()
	if _entries.is_empty():
		_empty.visible = true
		return
	_empty.visible = false
	for entry: Variant in _entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var data: Dictionary = entry
		var block := VBoxContainer.new()
		block.add_theme_constant_override("separation", 6)
		_list.add_child(block)

		var heading := UITheme.label(str(data.get("title", "")).to_upper(), 20, UITheme.CRIMSON_GLOW, UITheme.serif())
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(heading)

		var body := UITheme.label(str(data.get("body", "")), 16, UITheme.BONE)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_constant_override("line_spacing", 5)
		block.add_child(body)

		block.add_child(UITheme.hairline(Color(0.3, 0.28, 0.26, 0.25), 1))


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
