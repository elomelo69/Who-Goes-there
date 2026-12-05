class_name ObservePanel
extends Control
## A rendered frame you can look at and click into.
##
## Regions are authored in normalised image coordinates, so the panel works at
## any window size and any DPI without the hotspots drifting off the picture.
## Used by the observation puzzles and by the interactive horror sequences.

signal region_clicked(region_id: String, correct: bool)
signal wrong_pick(region_id: String)
signal completed(found: Array)

const RATIO := 16.0 / 9.0

var _regions: Array = []
var _correct_ids: Array = []
var _found: Array = []
var _required: int = 1
var _frame: Control
var _image: TextureRect
var _buttons: Dictionary = {}
var _wrong_seen: Array = []


func configure(image_path: String, regions: Array, required: int) -> void:
	_regions = regions.duplicate(true)
	_required = maxi(1, required)
	_correct_ids.clear()
	for entry: Variant in _regions:
		if typeof(entry) == TYPE_DICTIONARY and bool((entry as Dictionary).get("correct", false)):
			_correct_ids.append(str((entry as Dictionary).get("id", "")))
	_pending_image = image_path


var _pending_image: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build()


func _build() -> void:
	var holder := AspectRatioContainer.new()
	holder.ratio = RATIO
	holder.stretch_mode = AspectRatioContainer.STRETCH_WIDTH_CONTROLS_HEIGHT
	UIKit.fill(holder)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)

	_frame = Control.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_PASS
	holder.add_child(_frame)

	_image = TextureRect.new()
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_SCALE
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.fill(_image)
	_frame.add_child(_image)

	if not _pending_image.is_empty() and ResourceLoader.exists(_pending_image):
		_image.texture = load(_pending_image)

	for entry: Variant in _regions:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var region: Dictionary = entry
		var rect: Variant = region.get("rect", [])
		if typeof(rect) != TYPE_ARRAY or (rect as Array).size() != 4:
			continue
		var id := str(region.get("id", ""))
		var button := Button.new()
		button.name = "Region_" + id
		button.flat = true
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_default_cursor_shape = Control.CURSOR_CROSS
		button.tooltip_text = Loc.resolve(region.get("label", ""), "")
		button.custom_minimum_size = Vector2(44, 44)
		button.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0.001), Color(0, 0, 0, 0)))
		button.add_theme_stylebox_override("hover", _style(Color(0.72, 0.20, 0.23, 0.10), Color(0.90, 0.28, 0.29, 0.55)))
		button.add_theme_stylebox_override("pressed", _style(Color(0.72, 0.20, 0.23, 0.18), Color(0.90, 0.28, 0.29, 0.80)))
		button.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), Color(0.80, 0.77, 0.71, 0.35)))
		var r: Array = rect
		button.anchor_left = clampf(float(r[0]), 0.0, 1.0)
		button.anchor_top = clampf(float(r[1]), 0.0, 1.0)
		button.anchor_right = clampf(float(r[0]) + float(r[2]), 0.0, 1.0)
		button.anchor_bottom = clampf(float(r[1]) + float(r[3]), 0.0, 1.0)
		button.offset_left = 0
		button.offset_top = 0
		button.offset_right = 0
		button.offset_bottom = 0
		button.pressed.connect(_on_region_pressed.bind(id))
		_frame.add_child(button)
		_buttons[id] = button


func _style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	return style


func _on_region_pressed(region_id: String) -> void:
	if _found.has(region_id):
		return
	var correct := _correct_ids.has(region_id)
	if correct:
		_found.append(region_id)
		var button: Button = _buttons.get(region_id)
		if button:
			button.add_theme_stylebox_override("normal", _style(Color(0.72, 0.20, 0.23, 0.22), Color(0.95, 0.35, 0.35, 0.95)))
			button.add_theme_stylebox_override("hover", _style(Color(0.72, 0.20, 0.23, 0.22), Color(0.95, 0.35, 0.35, 0.95)))
		Audio.play_ui_preset("click")
		region_clicked.emit(region_id, true)
		if _found.size() >= _required:
			completed.emit(_found.duplicate())
	else:
		if not _wrong_seen.has(region_id):
			_wrong_seen.append(region_id)
		Audio.play_ui_preset("error")
		region_clicked.emit(region_id, false)
		wrong_pick.emit(region_id)


func found() -> Array:
	return _found.duplicate()


func required_count() -> int:
	return _required


func progress_text() -> String:
	return "%d / %d" % [_found.size(), _required]


## Reveal one correct region without a click (used by the hint button, and by
## QA to prove the panel can always be completed).
func reveal(region_id: String) -> void:
	if _correct_ids.has(region_id):
		_on_region_pressed(region_id)
