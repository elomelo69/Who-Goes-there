extends Control
## Item inspector. Large icon, item description and — for usable items such as
## the pills — a single, narratively honest action.

signal closed()

var _item_id: String = ""
var _data: Dictionary = {}
var _panel: PanelContainer
var _icon: TextureRect
var _title: Label
var _description: Label
var _use_button: Button
var _close_button: Button
var _combine_row: HBoxContainer
var _combine_status: Label
var _combinations: Array = []
var _closed: bool = false
var _drag_origin: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _items_cache: Dictionary = {}


func configure(item_id: String, data: Dictionary) -> void:
	_item_id = item_id
	_data = data.duplicate(true)


func _ready() -> void:
	theme = UITheme.theme()
	modulate.a = 0.0
	_load_combinations()
	_build()
	_refresh()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.2)


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.004, 0.006, 0.008, 0.84)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.fill(dim)
	add_child(dim)

	var centre := CenterContainer.new()
	UIKit.fill(centre)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(760, 0)
	_panel.add_theme_stylebox_override("panel", _panel_style())
	centre.add_child(_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	_panel.add_child(row)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(210, 210)
	icon_frame.add_theme_stylebox_override("panel", UITheme.box(Color(0.03, 0.035, 0.04, 0.9), Color(0.4, 0.37, 0.33, 0.3), 1))
	row.add_child(icon_frame)

	_icon = TextureRect.new()
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.custom_minimum_size = Vector2(180, 180)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_frame.add_child(_icon)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 12)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	_title = UITheme.label("", 30, UITheme.BONE_BRIGHT, UITheme.serif())
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_title)

	info.add_child(UITheme.hairline(Color(0.72, 0.20, 0.23, 0.28), 1))

	_description = UITheme.label("", 16, UITheme.BONE)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.add_theme_constant_override("line_spacing", 6)
	_description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(_description)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	info.add_child(buttons)

	_use_button = UITheme.button("", 44)
	_use_button.custom_minimum_size = Vector2(140, 44)
	_use_button.pressed.connect(_on_use)
	buttons.add_child(_use_button)

	_close_button = UITheme.button("", 44)
	_close_button.custom_minimum_size = Vector2(180, 44)
	_close_button.pressed.connect(_close)
	buttons.add_child(_close_button)

	_combine_row = HBoxContainer.new()
	_combine_row.add_theme_constant_override("separation", 8)
	info.add_child(_combine_row)

	_combine_status = UITheme.label("", 13, UITheme.MUTED)
	_combine_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_combine_status)

	# Rotatable objects can be dragged to look at their back. It is a small
	# physical affordance, not a fake 3D viewer.
	if bool(_data.get("rotatable", false)):
		_icon.mouse_filter = Control.MOUSE_FILTER_STOP
		_icon.mouse_default_cursor_shape = Control.CURSOR_DRAG
		_icon.gui_input.connect(_on_icon_input)

	add_child(UIKit.crt())


## Combinations are authored in data/items/combinations.json. Comparing two
## objects is an investigation action, not a crafting grid: the result is a new
## piece of evidence and a story flag.
func _load_combinations() -> void:
	var data: Variant = DataLoader.read_json("res://data/items/combinations.json")
	if typeof(data) != TYPE_DICTIONARY:
		return
	var raw: Variant = (data as Dictionary).get("combinations", [])
	if typeof(raw) == TYPE_ARRAY:
		_combinations = raw


func _combine_targets() -> Array[String]:
	var out: Array[String] = []
	for entry: Variant in _combinations:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var pair: Dictionary = entry
		var a := str(pair.get("a", ""))
		var b := str(pair.get("b", ""))
		if a == _item_id and GameState.has_item(b):
			out.append(b)
		elif b == _item_id and GameState.has_item(a):
			out.append(a)
	return out


func _combination_for(other_id: String) -> Dictionary:
	for entry: Variant in _combinations:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var pair: Dictionary = entry
		var a := str(pair.get("a", ""))
		var b := str(pair.get("b", ""))
		if (a == _item_id and b == other_id) or (b == _item_id and a == other_id):
			return pair
	return {}


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.024, 0.029, 0.034, 0.98)
	style.border_color = Color(0.55, 0.52, 0.47, 0.22)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 26
	style.content_margin_bottom = 24
	return style


func _refresh(description_override: String = "") -> void:
	_title.text = Loc.t(str(_data.get("name_key", _item_id))).to_upper()
	_description.text = description_override if not description_override.is_empty() else Loc.t(str(_data.get("desc_key", "")))
	_close_button.text = Loc.t("inspect.close").to_upper()
	var usable := bool(_data.get("usable", false))
	_use_button.visible = usable
	if usable:
		_use_button.text = Loc.t("inspect.use").to_upper()
		if bool(_data.get("use_once", false)) and GameState.has_flag(str(_data.get("use_flag", ""))):
			_use_button.disabled = true

	var icon_path := str(_data.get("icon", ""))
	if ResourceLoader.exists(icon_path):
		_icon.texture = load(icon_path)

	for child in _combine_row.get_children():
		child.queue_free()
	var targets := _combine_targets()
	_combine_row.visible = not targets.is_empty()
	if not targets.is_empty() and _combine_status.text.is_empty():
		_combine_status.text = Loc.t("item.combine_pick")
	for other: String in targets:
		var button := UITheme.button("× " + _item_name(other), 44)
		button.custom_minimum_size = Vector2(0, 44)
		button.pressed.connect(_on_combine.bind(other))
		_combine_row.add_child(button)
	if bool(_data.get("rotatable", false)) and _combine_status.text.is_empty():
		_combine_status.text = Loc.t("inspect.rotate_hint")


func _item_name(item_id: String) -> String:
	if _items_cache.is_empty():
		var data: Variant = DataLoader.read_json("res://data/items/items.json")
		if typeof(data) == TYPE_DICTIONARY:
			var items: Variant = (data as Dictionary).get("items", {})
			if typeof(items) == TYPE_DICTIONARY:
				_items_cache = items
	var entry: Variant = _items_cache.get(item_id, {})
	if typeof(entry) != TYPE_DICTIONARY:
		return item_id.capitalize()
	return Loc.t(str((entry as Dictionary).get("name_key", item_id)))


func _on_use() -> void:
	var flag := str(_data.get("use_flag", ""))
	if bool(_data.get("use_once", false)) and GameState.has_flag(flag):
		Audio.play_ui_preset("error")
		return
	if not flag.is_empty():
		GameState.set_flag(flag, true)
	GameState.change_sanity(float(_data.get("use_sanity", 0.0)))
	Audio.play_ui_preset("page")
	Audio.play_sfx("res://assets/audio/ambience/breathing.wav", -22.0, 0.0, false)
	_refresh(Loc.t(str(_data.get("use_text_key", "inspect.used"))))
	if bool(_data.get("use_once", false)):
		_use_button.disabled = true


func _on_combine(other_id: String) -> void:
	var pair := _combination_for(other_id)
	if pair.is_empty():
		_combine_status.text = Loc.t("item.no_combination")
		Audio.play_ui_preset("error")
		return
	var evidence := str(pair.get("evidence", ""))
	if not evidence.is_empty():
		EvidenceManager.collect(evidence)
	var flag := str(pair.get("flag", ""))
	if not flag.is_empty():
		GameState.set_flag(flag, true)
	GameState.change_sanity(float(pair.get("sanity", 0.0)))
	PsychologicalSystem.add(float(pair.get("psych", 0.0)))
	Audio.play_sfx("res://assets/audio/sfx/lock_click.wav", -16.0, 0.0, false)
	_description.text = Loc.resolve(pair.get("text", ""), Loc.t("item.combined"))
	_combine_status.text = Loc.t("item.combined")
	_title.text = Loc.resolve(pair.get("title", ""), _title.text).to_upper()


func _on_icon_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mouse.pressed
			_drag_origin = mouse.position
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_UP and mouse.pressed:
			_icon.rotation_degrees = clampf(_icon.rotation_degrees + 6.0, -28.0, 28.0)
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse.pressed:
			_icon.rotation_degrees = clampf(_icon.rotation_degrees - 6.0, -28.0, 28.0)
	elif event is InputEventMouseMotion and _dragging:
		var motion := event as InputEventMouseMotion
		var delta := motion.position.x - _drag_origin.x
		_icon.rotation_degrees = clampf(_icon.rotation_degrees + delta * 0.35, -28.0, 28.0)
		_drag_origin = motion.position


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
