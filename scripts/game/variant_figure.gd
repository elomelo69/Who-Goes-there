class_name VariantFigure
extends Control

## A non-interactive painted silhouette or glow used by the room-variant system.
## It is deliberately quiet: no outline, no cursor, no hotspot. It exists so a
## room can visibly change between visits without moving the authored hotspots.

var _variant: Dictionary = {}
var _time: float = 0.0


func configure(variant: Dictionary) -> void:
	_variant = variant.duplicate(true)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if bool(Settings.get_value("reduce_motion")):
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var size_px := get_viewport_rect().size
	if size_px.x < 2.0 or size_px.y < 2.0:
		return
	var figure: Variant = _variant.get("figure", {})
	if typeof(figure) == TYPE_DICTIONARY and not (figure as Dictionary).is_empty():
		_draw_figure(figure, size_px)
	var glow: Variant = _variant.get("glow", {})
	if typeof(glow) == TYPE_DICTIONARY and not (glow as Dictionary).is_empty():
		_draw_glow(glow, size_px)


func _draw_figure(data: Dictionary, size_px: Vector2) -> void:
	var x := float(data.get("x", 0.5)) * size_px.x
	var y := float(data.get("y", 0.4)) * size_px.y
	var w := maxf(8.0, float(data.get("w", 0.05)) * size_px.x)
	var h := maxf(12.0, float(data.get("h", 0.22)) * size_px.y)
	var alpha := clampf(float(data.get("alpha", 0.34)), 0.0, 1.0)
	var sway := sin(_time * 0.7) * w * 0.05
	var head := Color(0.03, 0.025, 0.022, alpha)
	var body := Color(0.035, 0.028, 0.024, alpha * 0.92)
	# Long sari-shaped body, narrow head, no face: a shape the eye completes.
	var points := PackedVector2Array([
		Vector2(x - w * 0.34 + sway, y + h * 0.08),
		Vector2(x - w * 0.18 + sway, y - h * 0.02),
		Vector2(x + w * 0.18 + sway, y - h * 0.02),
		Vector2(x + w * 0.34 + sway, y + h * 0.08),
		Vector2(x + w * 0.50 + sway, y + h),
		Vector2(x - w * 0.50 + sway, y + h),
	])
	draw_colored_polygon(points, body)
	draw_circle(Vector2(x + sway, y - h * 0.08), w * 0.20, head)
	# A single pinprick highlight, as if the figure caught the lantern.
	draw_circle(Vector2(x + sway - w * 0.05, y - h * 0.10), maxf(1.0, w * 0.025),
		Color(0.82, 0.66, 0.46, alpha * 0.55))


func _draw_glow(data: Dictionary, size_px: Vector2) -> void:
	var rect := Rect2(
		float(data.get("x", 0.5)) * size_px.x,
		float(data.get("y", 0.5)) * size_px.y,
		float(data.get("w", 0.2)) * size_px.x,
		float(data.get("h", 0.2)) * size_px.y
	)
	var centre := rect.position + rect.size * 0.5
	var alpha := clampf(float(data.get("alpha", 0.16)), 0.0, 1.0)
	var color := Color(str(data.get("color", "#c9c3a8")))
	for ring in range(4, 0, -1):
		var radius := maxf(rect.size.x, rect.size.y) * (0.16 + 0.10 * ring)
		draw_circle(centre, radius, Color(color.r, color.g, color.b, alpha / (ring + 1)))
