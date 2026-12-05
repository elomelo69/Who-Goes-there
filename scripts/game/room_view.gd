class_name RoomView
extends Control

## Renders one room. Single-plate rooms use the older background path; the
## caretaker rooms declare back/mid/fore layers and are composed behind a fixed
## camera with a very small pointer parallax. Environmental light and flicker
## are applied here, and an entity presence can be shown without changing the
## hotspot data.

signal action_requested(action: Dictionary)
signal hover_label(label_text: String, active: bool)
signal background_pressed
signal entity_clicked(node_id: String)

const ENTITY_PRESENCE := preload("res://scripts/game/entity_presence.gd")
const ANOMALY_LAYER := preload("res://scripts/game/room_anomaly.gd")
const VARIANT_FIGURE := preload("res://scripts/game/variant_figure.gd")
const FLASHLIGHT_SHADER := "res://assets/shaders/flashlight.gdshader"
const ROOM_LIGHT_SHADER := "res://assets/shaders/room_light.gdshader"
## Hotspots that actually emit light. The key pool is placed on one of these so
## the bright part of the room is where a lamp or a monitor really is.
const LIGHT_SOURCES := ["light", "bulb", "lamp", "floor_light", "monitors", "panel", "gauge", "console"]

var room_id: String = ""

var _bg: TextureRect
var _mid: TextureRect
var _fore: TextureRect
var _material: ShaderMaterial
var _rain: ColorRect
var _fog: ColorRect
var _light: ColorRect
var _hotspot_layer: Control
var _entity_layer: Control
var _hotspots: Array[Hotspot] = []
var _room_data: Dictionary = {}
var _hotspots_visible: bool = true
var _layers: bool = false
var _parallax_target: Vector2 = Vector2.ZERO
var _parallax_current: Vector2 = Vector2.ZERO
var _environment: Dictionary = {}
var _flicker_time: float = 0.0
var _entity: EntityPresence
var _dust: CPUParticles2D
var _anomaly: RoomAnomalyLayer
var _variant_layer: Control
var _variant_figure: VariantFigure
var _variant_tint: ColorRect
var _flashlight: ColorRect
var _flashlight_material: ShaderMaterial
var _flashlight_on: bool = false
var _headless: bool = false
var _light_material: ShaderMaterial
var _key_anchor: Vector2 = Vector2(0.5, 0.26)
var _key_radius: float = 0.44
var _window_anchor: Vector2 = Vector2(0.22, 0.34)
var _has_window: bool = false
var _exposure: float = 1.0
var _exposure_target: float = 1.0
var _flicker_amount: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_headless = DisplayServer.get_name() == "headless"
	_bg = UIKit.background("")
	_material = _bg.material as ShaderMaterial
	add_child(_bg)

	_mid = _make_layer("Midground")
	_fore = _make_layer("Foreground")

	_anomaly = ANOMALY_LAYER.new()
	_anomaly.name = "Anomalies"
	_anomaly.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.fill(_anomaly)
	add_child(_anomaly)

	_variant_tint = ColorRect.new()
	_variant_tint.name = "VariantTint"
	_variant_tint.color = Color(0, 0, 0, 0)
	_variant_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.fill(_variant_tint)
	add_child(_variant_tint)

	_variant_layer = Control.new()
	_variant_layer.name = "VariantLayer"
	_variant_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.fill(_variant_layer)
	add_child(_variant_layer)

	_rain = UIKit.rain_overlay(0.55)
	_rain.modulate.a = 0.0
	add_child(_rain)

	_fog = UIKit.fog(0.12)
	_fog.modulate.a = 0.0
	add_child(_fog)

	_dust = CPUParticles2D.new()
	_dust.name = "DustMotes"
	_dust.texture = load("res://assets/textures/ui/dust_mote.png")
	_dust.amount = 28
	_dust.lifetime = 11.0
	_dust.preprocess = 6.0
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(760, 420)
	_dust.position = Vector2(800, 450)
	_dust.direction = Vector2(0.1, -1.0)
	_dust.spread = 55.0
	_dust.gravity = Vector2(0, -2.5)
	_dust.initial_velocity_min = 2.0
	_dust.initial_velocity_max = 8.0
	_dust.scale_amount_min = 0.25
	_dust.scale_amount_max = 0.85
	_dust.color = Color(0.92, 0.88, 0.78, 0.22)
	_dust.emitting = false
	add_child(_dust)

	_light = ColorRect.new()
	_light.name = "EnvironmentalLight"
	_light.color = Color(1, 1, 1, 1)
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.fill(_light)
	if ResourceLoader.exists(ROOM_LIGHT_SHADER):
		# The shader declares blend_mul itself; a CanvasItem only carries one
		# material, so the multiply blend has to live in render_mode.
		_light_material = ShaderMaterial.new()
		_light_material.shader = load(ROOM_LIGHT_SHADER)
		_light.material = _light_material
		_light_material.set_shader_parameter("ambient", 0.55)
		_light_material.set_shader_parameter("light", 1.0)
		_light_material.set_shader_parameter("key_pos", _key_anchor)
		_light_material.set_shader_parameter("key_strength", 0.52)
		_light_material.set_shader_parameter("key_color", Color(1.0, 0.74, 0.46))
	else:
		_light.color = Color(0.5, 0.5, 0.5, 1.0)
	add_child(_light)

	_flashlight = ColorRect.new()
	_flashlight.name = "Flashlight"
	_flashlight.color = Color(1, 1, 1, 1)
	_flashlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flashlight.visible = false
	UIKit.fill(_flashlight)
	if ResourceLoader.exists(FLASHLIGHT_SHADER):
		_flashlight_material = ShaderMaterial.new()
		_flashlight_material.shader = load(FLASHLIGHT_SHADER)
		_flashlight.material = _flashlight_material
	add_child(_flashlight)

	_entity_layer = Control.new()
	_entity_layer.name = "EntityLayer"
	_entity_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.fill(_entity_layer)
	add_child(_entity_layer)

	_hotspot_layer = Control.new()
	_hotspot_layer.name = "Hotspots"
	_hotspot_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.fill(_hotspot_layer)
	add_child(_hotspot_layer)

	gui_input.connect(_on_gui_input)
	if Settings.applied.is_connected(_on_settings_applied) == false:
		Settings.applied.connect(_on_settings_applied)
	if EnvironmentController.room_changed.is_connected(_on_environment_changed) == false:
		EnvironmentController.room_changed.connect(_on_environment_changed)


func _make_layer(layer_name: String) -> TextureRect:
	var node := TextureRect.new()
	node.name = layer_name
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.fill(node)
	node.visible = false
	add_child(node)
	return node


func show_room(room: String, data: Dictionary) -> void:
	room_id = room
	_room_data = data
	var path := str(data.get("background", ""))
	var layers: Variant = data.get("layers", {})
	_layers = typeof(layers) == TYPE_DICTIONARY and not (layers as Dictionary).is_empty()
	if _dust:
		_dust.emitting = _layers and not bool(Settings.get_value("reduce_motion"))
	var back_path := path
	if _layers:
		back_path = str((layers as Dictionary).get("back", path))
	if ResourceLoader.exists(back_path):
		_bg.texture = load(back_path)
	else:
		push_error("RoomView: missing background '%s' for room '%s'" % [back_path, room])
	if _layers:
		_mid.texture = _texture_or_null(str((layers as Dictionary).get("mid", "")))
		_fore.texture = _texture_or_null(str((layers as Dictionary).get("fore", "")))
		_mid.visible = _mid.texture != null
		_fore.visible = _fore.texture != null
	else:
		_mid.visible = false
		_fore.visible = false
	hide_entity()
	var weather := str(data.get("weather", ""))
	_rain.modulate.a = 1.0 if weather == "rain" else 0.0
	_fog.modulate.a = clampf(float(data.get("fog", 0.0)), 0.0, 1.0) if not _layers else 0.09
	_rebuild_hotspots()
	_place_lights()
	# The eye arrives dark-adjusted from the corridor, not from a bright room.
	_exposure = 0.86
	set_sanity(GameState.sanity_ratio())
	if EnvironmentController:
		apply_environment(EnvironmentController.room_state(room))
	_material.set_shader_parameter("breathing", 0.0 if bool(Settings.get_value("reduce_motion")) else 0.3)
	_parallax_target = Vector2.ZERO
	_parallax_current = Vector2.ZERO


## Apply an authored room variant (figure, glow, fog/tint). Hotspots are never
## moved by this system: a player can always find the authored interaction.
func apply_variant(variant: Dictionary) -> void:
	if _variant_figure != null and is_instance_valid(_variant_figure):
		_variant_figure.queue_free()
		_variant_figure = null
	var fog := clampf(float(variant.get("fog", _fog.modulate.a)), 0.0, 1.0)
	if _fog and not _layers:
		_fog.modulate.a = fog
	var tint := Color(str(variant.get("tint", "#000000")))
	_variant_tint.color = Color(tint.r, tint.g, tint.b, clampf(float(variant.get("tint_alpha", 0.0)), 0.0, 0.35))
	if not variant.has("figure") and not variant.has("glow"):
		return
	_variant_figure = VARIANT_FIGURE.new()
	_variant_figure.name = "VariantFigure"
	_variant_figure.configure(variant)
	UIKit.fill(_variant_figure)
	_variant_layer.add_child(_variant_figure)


func apply_tension(config: Dictionary) -> void:
	if config.is_empty():
		return
	_flicker_amount = clampf(float(config.get("flicker", _flicker_amount)), 0.0, 1.0)
	var tint := Color(str(config.get("tint", "#000000")))
	var base_alpha := clampf(float(config.get("tint_alpha", 0.0)), 0.0, 0.30)
	if _variant_tint:
		_variant_tint.color = Color(tint.r, tint.g, tint.b, maxf(_variant_tint.color.a, base_alpha))


func clear_variant() -> void:
	if _variant_figure != null and is_instance_valid(_variant_figure):
		_variant_figure.queue_free()
		_variant_figure = null
	if _variant_tint:
		_variant_tint.color = Color(0, 0, 0, 0)


func _texture_or_null(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path)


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
		_material.set_shader_parameter("grain_amount", 0.024 + (1.0 - ratio) * 0.025)
		_material.set_shader_parameter("vignette_strength", 0.30 + (1.0 - ratio) * 0.26)


func set_hotspot_visibility(on: bool) -> void:
	_hotspots_visible = on
	for hotspot in _hotspots:
		hotspot.set_reveal(on)


# ---------------------------------------------------------------------------
# Layered camera and environment
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _layers and not _headless and not bool(Settings.get_value("reduce_motion")):
		var viewport_size := get_viewport_rect().size
		if viewport_size.x > 1.0 and viewport_size.y > 1.0:
			var mouse := get_viewport().get_mouse_position() / viewport_size
			var target := Vector2((mouse.x - 0.5) * 2.0, (mouse.y - 0.5) * 2.0)
			_parallax_target = target.limit_length(1.0)
		_parallax_current = _parallax_current.lerp(_parallax_target, clampf(delta * 2.2, 0.0, 1.0))
		_shift(_bg, -_parallax_current * 4.0)
		_shift(_mid, -_parallax_current * 11.0)
		_shift(_fore, -_parallax_current * 22.0)
	if _flashlight_on and _flashlight_material:
		var vp := get_viewport_rect().size
		if vp.x > 1.0 and vp.y > 1.0:
			var pointer := get_viewport().get_mouse_position() / vp
			_flashlight_material.set_shader_parameter("center", Vector2(clampf(pointer.x, 0.0, 1.0), clampf(pointer.y, 0.0, 1.0)))
	_flicker_time += delta
	# Gradual darkness adaptation: the eye adjusts over a couple of seconds, so a
	# deliberately dark room becomes navigable without ever becoming bright.
	_exposure = move_toward(_exposure, _exposure_target, delta * 0.34)
	if _light_material:
		_light_material.set_shader_parameter("exposure", _exposure)
		if bool(Settings.get_value("reduce_flashing")):
			if _flicker_amount > 0.0 and _light_material.get_shader_parameter("flicker") != 0.0:
				_light_material.set_shader_parameter("flicker", 0.0)
		else:
			var amount := clampf(_flicker_amount, 0.0, 1.0)
			if amount > 0.0:
				# Two out-of-phase sine terms give an unsteady ballast without the
				# strobe that a square wave would produce.
				var wobble := 0.55 + 0.45 * sin(_flicker_time * 2.3) * sin(_flicker_time * 7.1)
				_light_material.set_shader_parameter("flicker", amount * wobble)
			elif _light_material.get_shader_parameter("flicker") != 0.0:
				_light_material.set_shader_parameter("flicker", 0.0)


func _shift(rect: TextureRect, delta: Vector2) -> void:
	if rect == null:
		return
	rect.offset_left = delta.x
	rect.offset_right = delta.x
	rect.offset_top = delta.y
	rect.offset_bottom = delta.y


func apply_environment(state: Dictionary) -> void:
	_environment = state.duplicate(true)
	var light := clampf(float(state.get("light", 1.0)), 0.0, 1.0)
	var window_open := clampf(float(state.get("window", 0.0)), 0.0, 1.0)
	var damp := clampf(float(state.get("damp", 0.0)), 0.0, 1.0)
	var emergency := clampf(float(state.get("emergency", 0.0)), 0.0, 1.0)
	# The plate itself is only gently graded. Shaping the darkness is the light
	# pass's job; darkening the texture as well was what crushed the room to
	# black in the previous build.
	var tint := Color(0.90 - damp * 0.10, 0.94 - damp * 0.04, 0.99, 1.0)
	var brightness := 0.82 + light * 0.18 + window_open * 0.05
	var base_tint := tint
	if emergency > 0.5:
		base_tint = Color(0.98, 0.72, 0.66)
	_bg.modulate = Color(base_tint.r * brightness, base_tint.g * brightness, base_tint.b * brightness, 1.0)
	_mid.modulate = _bg.modulate
	_fore.modulate = Color(base_tint.r * 0.94, base_tint.g * 0.95, base_tint.b * 0.97, 1.0)
	if _anomaly:
		_anomaly.configure(state, _room_data)
	if _rain:
		var rain_level := clampf(float(_room_data.get("rain", 0.0)) if _room_data.has("rain") else (1.0 if str(_room_data.get("weather", "")) == "rain" else 0.0), 0.0, 1.0)
		_rain.modulate.a = rain_level * (1.0 - window_open * 0.75)
	_flicker_amount = clampf(float(state.get("flicker", 0.0)), 0.0, 1.0)
	var ambient := 0.40 + light * 0.44
	if emergency > 0.5:
		ambient = 0.34
	# Dark rooms adapt the eye towards a slightly higher exposure; bright rooms
	# settle back so the practical still reads as the brightest thing.
	_exposure_target = 1.0 + (1.0 - light) * 0.30
	if _light_material:
		_light_material.set_shader_parameter("light", light)
		_light_material.set_shader_parameter("ambient", ambient)
		_light_material.set_shader_parameter("emergency", 1.0 if emergency > 0.5 else 0.0)
		_light_material.set_shader_parameter("key_pos", _key_anchor)
		_light_material.set_shader_parameter("moon", _moon_level() + window_open * 0.28)
		_light_material.set_shader_parameter("moon_pos", _window_anchor)
	if _light and _light_material == null:
		_light.color = Color(0.45, 0.45, 0.46, 1.0)


func _moon_level() -> float:
	if not _has_window:
		return 0.0
	if str(_room_data.get("weather", "")) == "rain":
		return 0.55
	return 0.30


## Place the key light on a real fixture in the room, and the moon on a real
## window, so the light pool and any shaft agree with the painted props.
func _place_lights() -> void:
	_key_anchor = Vector2(0.5, 0.24)
	_window_anchor = Vector2(0.22, 0.34)
	_has_window = false
	_key_radius = 0.44
	var raw: Variant = _room_data.get("hotspots", [])
	if typeof(raw) != TYPE_ARRAY:
		return
	for entry: Variant in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var hotspot: Dictionary = entry
		var ident := str(hotspot.get("id", ""))
		var rect: Variant = hotspot.get("rect", [])
		if typeof(rect) != TYPE_ARRAY or (rect as Array).size() < 4:
			continue
		var centre := Vector2(
			float((rect as Array)[0]) + float((rect as Array)[2]) * 0.5,
			float((rect as Array)[1]) + float((rect as Array)[3]) * 0.5
		)
		if ident == "window" or ident.ends_with("_window"):
			_has_window = true
			_window_anchor = centre
		elif ident in LIGHT_SOURCES:
			_key_anchor = centre
			_key_radius = clampf(maxf(float((rect as Array)[2]), float((rect as Array)[3])) * 0.9, 0.24, 0.70)


func set_flashlight(on: bool) -> void:
	_flashlight_on = on
	if _flashlight == null:
		return
	_flashlight.visible = on
	if _flashlight_material:
		_flashlight_material.set_shader_parameter("darkness", 0.0 if bool(Settings.get_value("reduce_flashing")) else 0.82)
		_flashlight_material.set_shader_parameter("radius", 0.24)
	if not on:
		return
	var tween := create_tween()
	_flashlight.modulate.a = 0.0
	tween.tween_property(_flashlight, "modulate:a", 1.0, 0.28)


func is_flashlight_on() -> bool:
	return _flashlight_on


func _on_environment_changed(changed_room: String, state: Dictionary) -> void:
	if changed_room == room_id:
		apply_environment(state)


# ---------------------------------------------------------------------------
# Entity
# ---------------------------------------------------------------------------

func show_entity(display_name: String, node_id: String) -> void:
	hide_entity()
	if node_id.is_empty():
		return
	var anchor := Vector2(0.56, 0.34)
	var scale_value := 1.0
	var raw: Variant = _room_data.get("entity_anchor", [])
	if typeof(raw) == TYPE_ARRAY and (raw as Array).size() >= 3:
		anchor = Vector2(float((raw as Array)[0]), float((raw as Array)[1]))
		scale_value = float((raw as Array)[2])
	_entity = ENTITY_PRESENCE.new()
	_entity.name = "EntityPresence"
	_entity.configure(display_name, node_id, anchor, scale_value, EntityController.behavior())
	UIKit.fill(_entity)
	_entity.activated.connect(_on_entity_activated)
	_entity.hover_state.connect(_on_hotspot_hover_raw)
	_entity_layer.add_child(_entity)


func hide_entity() -> void:
	if _entity and is_instance_valid(_entity):
		_entity.queue_free()
	_entity = null


func has_entity() -> bool:
	return _entity != null and is_instance_valid(_entity)


func _on_entity_activated(node_id: String) -> void:
	hide_entity()
	entity_clicked.emit(node_id)


func _on_hotspot_hover_raw(text: String, active: bool) -> void:
	hover_label.emit(text, active)


# ---------------------------------------------------------------------------
# Input and hotspots
# ---------------------------------------------------------------------------

func _on_settings_applied() -> void:
	if _material:
		_material.set_shader_parameter("breathing", 0.0 if bool(Settings.get_value("reduce_motion")) else 0.3)
	if _dust:
		_dust.emitting = _layers and not bool(Settings.get_value("reduce_motion"))
	set_hotspot_visibility(bool(Settings.get_value("show_hotspots")))
	if bool(Settings.get_value("reduce_motion")):
		_parallax_target = Vector2.ZERO
		_parallax_current = Vector2.ZERO
		_shift(_bg, Vector2.ZERO)
		_shift(_mid, Vector2.ZERO)
		_shift(_fore, Vector2.ZERO)
	if bool(Settings.get_value("reduce_flashing")) and _light_material:
		_light_material.set_shader_parameter("flicker", 0.0)


func _on_hotspot_activated(hotspot_id: String) -> void:
	var raw: Variant = _room_data.get("hotspots", [])
	if typeof(raw) != TYPE_ARRAY:
		return
	for entry: Variant in raw:
		if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("id", "")) == hotspot_id:
			var action: Dictionary = (entry as Dictionary).get("action", {}).duplicate(true)
			action["hotspot_id"] = hotspot_id
			action_requested.emit(action)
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
