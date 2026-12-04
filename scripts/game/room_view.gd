class_name RoomView
extends Control

## Renders one room from data/rooms/rooms.json: background plate, weather
## overlay and interactive hotspots. No room-specific code lives here, so new
## chapters only add data.

signal action_requested(action: Dictionary)
signal hover_label(label_text: String, active: bool)
signal background_pressed

var room_id: String = ""

var _bg: TextureRect
var _material: ShaderMaterial
var _rain: ColorRect
var _hotspot_layer: Control
var _hotspots: Array[Hotspot] = []
var _room_data: Dictionary = {}
var _hotspots_visible: bool = true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = UIKit.background("")
	_material = _bg.material as ShaderMaterial
	add_child(_bg)

	_rain = UIKit.rain_overlay(0.55)
	_rain.modulate.a = 0.0
	add_child(_rain)

	_hotspot_layer = Control.new()
	_hotspot_layer.name = "Hotspots"
	_hotspot_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.fill(_hotspot_layer)
	add_child(_hotspot_layer)

	gui_input.connect(_on_gui_input)
	if Settings.applied.is_connected(_on_settings_applied) == false:
		Settings.applied.connect(_on_settings_applied)


func show_room(room: String, data: Dictionary) -> void:
	room_id = room
	_room_data = data
	var path := str(data.get("background", ""))
	if ResourceLoader.exists(path):
		_bg.texture = load(path)
	else:
		push_error("RoomView: missing background '%s' for room '%s'" % [path, room])
	var weather := str(data.get("weather", ""))
	_rain.modulate.a = 1.0 if weather == "rain" else 0.0
	_rebuild_hotspots()
	set_sanity(GameState.sanity_ratio())
	_material.set_shader_parameter("breathing", 0.0 if bool(Settings.get_value("reduce_motion")) else 0.35)


func _rebuild_hotspots() -> void:
	for hotspot in _hotspots:
		hotspot.queue_free()
	_hotspots.clear()
	var raw: Variant = _room_data.get("hotspots", [])
	if typeof(raw) != TYPE_ARRAY:
		return
	for entry: Variant in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var data: Dictionary = entry
		var rect: Array = data.get("rect", [0.0, 0.0, 0.1, 0.1])
		if rect.size() < 4:
			continue
		var hotspot := Hotspot.new()
		hotspot.name = "Hotspot_" + str(data.get("id", "unnamed"))
		hotspot.anchor_left = float(rect[0])
		hotspot.anchor_top = float(rect[1])
		hotspot.anchor_right = float(rect[0]) + float(rect[2])
		hotspot.anchor_bottom = float(rect[1]) + float(rect[3])
		hotspot.offset_left = 0.0
		hotspot.offset_top = 0.0
		hotspot.offset_right = 0.0
		hotspot.offset_bottom = 0.0
		hotspot.set_reveal(_hotspots_visible)
		_hotspot_layer.add_child(hotspot)
		hotspot.configure(data, Loc.t(str(data.get("label_key", "hotspot.unknown"))))
		hotspot.activated.connect(_on_hotspot_activated)
		hotspot.hover_state.connect(_on_hotspot_hover)
		_hotspots.append(hotspot)


func refresh_labels() -> void:
	var raw: Variant = _room_data.get("hotspots", [])
	if typeof(raw) != TYPE_ARRAY:
		return
	for i in _hotspots.size():
		if i >= (raw as Array).size():
			break
		var data: Variant = (raw as Array)[i]
		if typeof(data) == TYPE_DICTIONARY:
			_hotspots[i].set_label(Loc.t(str((data as Dictionary).get("label_key", "hotspot.unknown"))))


func set_sanity(ratio: float) -> void:
	if _material:
		_material.set_shader_parameter("sanity", clampf(ratio, 0.0, 1.0))
		_material.set_shader_parameter("grain_amount", 0.028 + (1.0 - ratio) * 0.03)
		_material.set_shader_parameter("vignette_strength", 0.5 + (1.0 - ratio) * 0.35)


func set_hotspot_visibility(on: bool) -> void:
	_hotspots_visible = on
	for hotspot in _hotspots:
		hotspot.set_reveal(on)


func _on_settings_applied() -> void:
	if _material:
		_material.set_shader_parameter("breathing", 0.0 if bool(Settings.get_value("reduce_motion")) else 0.35)
	set_hotspot_visibility(bool(Settings.get_value("show_hotspots")))


func _on_hotspot_activated(hotspot_id: String) -> void:
	var raw: Variant = _room_data.get("hotspots", [])
	if typeof(raw) != TYPE_ARRAY:
		return
	for entry: Variant in raw:
		if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("id", "")) == hotspot_id:
			action_requested.emit((entry as Dictionary).get("action", {}))
			return
	push_warning("RoomView: hotspot '%s' has no data" % hotspot_id)


func _on_hotspot_hover(_id: String, text: String, active: bool) -> void:
	hover_label.emit(text, active)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
			background_pressed.emit()
			accept_event()
	elif event.is_action_pressed("ui_accept"):
		background_pressed.emit()
		accept_event()
