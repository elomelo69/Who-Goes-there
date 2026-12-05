class_name UIKit
extends RefCounted

## Small construction helpers shared by every screen. Keeps scene files minimal
## and keeps the visual grammar consistent (letterbox margins, hairlines,
## CRT overlay, fog).

const ROOM_SHADER := "res://assets/shaders/room_fx.gdshader"
const CRT_SHADER := "res://assets/shaders/crt_overlay.gdshader"
const FOG_SHADER := "res://assets/shaders/fog.gdshader"
const RAIN_SHADER := "res://assets/shaders/rain_overlay.gdshader"


static func fill(control: Control) -> Control:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.offset_left = 0
	control.offset_top = 0
	control.offset_right = 0
	control.offset_bottom = 0
	return control


static func margin(left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", left)
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_right", right)
	m.add_theme_constant_override("margin_bottom", bottom)
	return m


static func background(path: String, brightness: float = 1.0) -> TextureRect:
	var rect := TextureRect.new()
	if ResourceLoader.exists(path):
		rect.texture = load(path)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.material = room_material(brightness)
	return rect


static func room_material(brightness: float = 1.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	if ResourceLoader.exists(ROOM_SHADER):
		material.shader = load(ROOM_SHADER)
	material.set_shader_parameter("brightness", brightness)
	material.set_shader_parameter("sanity", 1.0)
	return material


static func rain_overlay(intensity: float = 0.5) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(RAIN_SHADER):
		var material := ShaderMaterial.new()
		material.shader = load(RAIN_SHADER)
		material.set_shader_parameter("intensity", intensity)
		rect.material = material
	rect.color = Color(1, 1, 1, 1)
	return rect


static func fog(density: float = 0.22) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(FOG_SHADER):
		var material := ShaderMaterial.new()
		material.shader = load(FOG_SHADER)
		material.set_shader_parameter("density", density)
		rect.material = material
	rect.color = Color(1, 1, 1, 1)
	return rect


static func crt() -> ColorRect:
	var rect := ColorRect.new()
	rect.name = "CRT"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.color = Color(1, 1, 1, 1)
	if ResourceLoader.exists(CRT_SHADER):
		var material := ShaderMaterial.new()
		material.shader = load(CRT_SHADER)
		material.set_shader_parameter("sanity", 1.0)
		material.set_shader_parameter("scanline_strength", 0.038)
		material.set_shader_parameter("vignette_strength", 0.18)
		material.set_shader_parameter("flicker_strength",
			0.0 if bool(Settings.get_value("reduce_motion")) else 0.012)
		rect.material = material
	return rect


static func add_crt_layer(parent: Node, layer_index: int = 50) -> CanvasLayer:
	var canvas := CanvasLayer.new()
	canvas.name = "FX"
	canvas.layer = layer_index
	parent.add_child(canvas)
	canvas.add_child(crt())
	return canvas


static func hairline_vertical(height: int, color: Color = UITheme.CRIMSON_DIM) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size = Vector2(2, height)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


static func section_label(text: String) -> Label:
	var label := UITheme.label(text, 12, UITheme.MUTED)
	label.add_theme_constant_override("outline_size", 0)
	return label


static func dim_background(color: Color = Color(0.008, 0.010, 0.012, 0.72)) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return rect
