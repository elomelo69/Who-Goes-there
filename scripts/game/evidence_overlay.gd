extends Control
## Evidence board. Collected entries are listed by source and can be linked to
## related evidence; nothing is inferred for the player.

signal closed

var _entries: Array = []
var _selected: int = -1
var _list: VBoxContainer
var _title: Label
var _body: Label
var _source: Label
var _links: VBoxContainer
var _closed: bool = false


func configure(entries: Array) -> void:
	_entries = entries.duplicate(true)


func _ready() -> void:
	theme = UITheme.theme()
	modulate.a = 0.0
	_build()
	if not _entries.is_empty():
		_select(0)
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.004, 0.006, 0.008, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.fill(dim)
	add_child(dim)

	var margin := UIKit.margin(120, 70, 120, 70)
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
	root.add_child(header)
	var heading := UITheme.label(Loc.t("evidence.title"), 34, UITheme.BONE_BRIGHT, UITheme.serif())
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var close := UITheme.button(Loc.t("evidence.close"), 44)
	close.custom_minimum_size = Vector2(140, 44)
	close.pressed.connect(_close)
	header.add_child(close)
	root.add_child(UITheme.label(Loc.t("evidence.caption") % _entries.size(), 10, UITheme.MUTED_DIM))
	root.add_child(UITheme.hairline(Color(0.72, 0.20, 0.23, 0.3), 1))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 34)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(columns)

	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(330, 0)
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(left_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.add_child(_list)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 12)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	_source = UITheme.label("", 10, UITheme.CRIMSON)
	right.add_child(_source)
	_title = UITheme.label("", 26, UITheme.BONE_BRIGHT, UITheme.serif())
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_title)
	_body = UITheme.label("", 16, UITheme.BONE)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_constant_override("line_spacing", 6)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_body)
	right.add_child(UITheme.hairline(Color(0.3, 0.28, 0.26, 0.3), 1))
	_links = VBoxContainer.new()
	_links.add_theme_constant_override("separation", 6)
	right.add_child(_links)
	add_child(UIKit.crt())

	if _entries.is_empty():
		_title.text = Loc.t("evidence.empty")
		_body.text = Loc.t("evidence.empty_hint")
		return
	for index in _entries.size():
		var entry: Dictionary = _entries[index]
		var button := UITheme.button(Loc.resolve(entry.get("title", ""), "?"), 42)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_select.bind(index))
		_list.add_child(button)


func _select(index: int) -> void:
	if index < 0 or index >= _entries.size():
		return
	_selected = index
	var entry: Dictionary = _entries[index]
	_title.text = Loc.resolve(entry.get("title", ""), "").to_upper()
	_body.text = Loc.resolve(entry.get("body", ""), "")
	_source.text = Loc.t("evidence.source") + " · " + str(entry.get("source", "")).to_upper()
	for child in _links.get_children():
		child.queue_free()
	var related: Array = entry.get("links", [])
	if related.is_empty():
		return
	_links.add_child(UITheme.label(Loc.t("evidence.links"), 10, UITheme.MUTED_DIM))
	for linked: Variant in related:
		var linked_id := str(linked)
		var target := EvidenceManager.get_entry(linked_id)
		if target.is_empty():
			continue
		var collected := EvidenceManager.has(linked_id)
		var label := Loc.resolve(target.get("title", ""), linked_id)
		var button := UITheme.button(("→ " if collected else "· ") + label, 36)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = not collected
		if collected:
			for i in _entries.size():
				if str((_entries[i] as Dictionary).get("id", "")) == linked_id:
					button.pressed.connect(_select.bind(i))
					break
		_links.add_child(button)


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
