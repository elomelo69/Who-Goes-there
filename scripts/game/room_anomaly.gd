class_name RoomAnomalyLayer
extends Control

## Procedural environmental consequences. Nothing here is a full-screen effect:
## these are small, object-scale changes drawn where the environment data says
## something moved, so the room itself carries the evidence.

var displaced: String = ""
var anchor: Vector2 = Vector2(0.5, 0.6)
var curtain: float = 0.0
var mirror_broken: float = 0.0
var clock_skew: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(true)


func configure(environment: Dictionary, room_data: Dictionary) -> void:
	displaced = str(environment.get("displaced", ""))
	anchor = _anchor_for(displaced, room_data)
	curtain = clampf(float(environment.get("curtain", 0.0)), 0.0, 1.0)
	mirror_broken = 1.0 if displaced.contains("mirror") else 0.0
	clock_skew = 1.0 if displaced.contains("clock") else 0.0
	visible = not displaced.is_empty() or curtain > 0.5 or mirror_broken > 0.0
	queue_redraw()


func _anchor_for(object_id: String, room_data: Dictionary) -> Vector2:
	var hotspots: Variant = room_data.get("hotspots", [])
	if typeof(hotspots) == TYPE_ARRAY:
		for entry: Variant in hotspots:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var hotspot: Dictionary = entry
			if str(hotspot.get("id", "")) != object_id:
				continue
			var rect: Variant = hotspot.get("rect", [])
			if typeof(rect) == TYPE_ARRAY and (rect as Array).size() >= 4:
				return Vector2(
					float((rect as Array)[0]) + float((rect as Array)[2]) * 0.5,
					float((rect as Array)[1]) + float((rect as Array)[3]) * 0.66
				)
	var fallback: Variant = room_data.get("entity_anchor", [])
	if typeof(fallback) == TYPE_ARRAY and (fallback as Array).size() >= 2:
		return Vector2(float((fallback as Array)[0]), float((fallback as Array)[1]))
	return Vector2(0.5, 0.62)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	var base := Vector2(anchor.x * size.x, anchor.y * size.y)
	if curtain > 0.5:
		_draw_curtain()
	if mirror_broken > 0.5:
		_draw_mirror(base)
	if clock_skew > 0.5:
		_draw_clock(base)
	if displaced.is_empty():
		return
	if displaced.contains("window"):
		_draw_window_figure(base)
	elif displaced.contains("photo") or displaced.contains("staff"):
		_draw_photo(base)
	elif displaced.contains("drain"):
		_draw_footprints(base)
	else:
		_draw_chair(base)


func _draw_curtain() -> void:
	var sway := sin(_time * 0.6) * 8.0
	if bool(Settings.get_value("reduce_motion")):
		sway = 0.0
	var width := size.x * 0.16
	var left := size.x - width
	var points := PackedVector2Array()
	points.append(Vector2(left, 0))
	points.append(Vector2(size.x, 0))
	points.append(Vector2(size.x, size.y))
	for i in range(12, -1, -1):
		var t := float(i) / 12.0
		var wave := sin(t * 5.0 + _time * 0.8) * 10.0 * curtain
		points.append(Vector2(left + wave + sway * t, size.y * t))
	draw_colored_polygon(points, Color(0.80, 0.77, 0.68, 0.10))
	for i in 4:
		var x := left + width * (0.2 + 0.2 * i)
		draw_line(Vector2(x, 0), Vector2(x + sway, size.y), Color(0.9, 0.86, 0.76, 0.06), 2.0)


func _draw_mirror(base: Vector2) -> void:
	var radius := 74.0
	draw_circle(base, radius, Color(0.01, 0.012, 0.014, 0.35))
	var crack := Color(0.78, 0.82, 0.82, 0.55)
	draw_line(base + Vector2(-radius, -20), base + Vector2(-14, -6), crack, 1.2)
	draw_line(base + Vector2(-14, -6), base + Vector2(8, 42), crack, 1.2)
	draw_line(base + Vector2(-14, -6), base + Vector2(30, -24), crack, 1.0)
	draw_line(base + Vector2(8, 42), base + Vector2(44, 30), crack, 1.0)
	# a second silhouette in the glass, always one beat behind
	var sway := 0.0 if bool(Settings.get_value("reduce_motion")) else sin(_time * 0.9) * 2.0
	var body := Color(0.02, 0.024, 0.026, 0.55)
	draw_circle(base + Vector2(0, -46 + sway), 15.0, body)
	draw_rect(Rect2(base + Vector2(-17, -30 + sway), Vector2(34, 78)), body)


func _draw_clock(base: Vector2) -> void:
	draw_circle(base, 44.0, Color(0.05, 0.05, 0.05, 0.5))
	draw_arc(base, 44.0, 0.0, TAU, 32, Color(0.72, 0.68, 0.58, 0.5), 1.5)
	var minute_angle := -_time * 0.9
	var hour_angle := -_time * 0.075
	draw_line(base, base + Vector2(cos(minute_angle), sin(minute_angle)) * 34.0, Color(0.8, 0.76, 0.66, 0.7), 2.0)
	draw_line(base, base + Vector2(cos(hour_angle), sin(hour_angle)) * 22.0, Color(0.8, 0.76, 0.66, 0.7), 2.4)


func _draw_chair(base: Vector2) -> void:
	var body := Color(0.015, 0.016, 0.018, 0.92)
	var edge := Color(0.4, 0.42, 0.4, 0.35)
	draw_rect(Rect2(base + Vector2(-38, -6), Vector2(76, 12)), body)
	draw_rect(Rect2(base + Vector2(-30, -92), Vector2(60, 88)), Color(0.02, 0.022, 0.024, 0.7))
	draw_line(base + Vector2(-38, 6), base + Vector2(-46, 78), body, 7.0)
	draw_line(base + Vector2(38, 6), base + Vector2(46, 78), body, 7.0)
	draw_line(base + Vector2(-38, -6), base + Vector2(-38, 6), edge, 1.0)
	draw_line(base + Vector2(38, -6), base + Vector2(38, 6), edge, 1.0)


func _draw_photo(base: Vector2) -> void:
	var tilt := 0.12
	draw_set_transform(base, tilt, Vector2.ONE)
	draw_rect(Rect2(Vector2(-26, -34), Vector2(52, 68)), Color(0.03, 0.03, 0.03, 0.85))
	draw_rect(Rect2(Vector2(-19, -27), Vector2(38, 54)), Color(0.28, 0.26, 0.22, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_window_figure(base: Vector2) -> void:
	var body := Color(0.008, 0.01, 0.012, 0.86)
	draw_rect(Rect2(base + Vector2(-22, -150), Vector2(44, 180)), body)
	draw_circle(base + Vector2(0, -172), 17.0, body)
	draw_line(base + Vector2(-22, -150), base + Vector2(-42, -70), body, 12.0)
	draw_line(base + Vector2(22, -150), base + Vector2(42, -70), body, 12.0)


func _draw_footprints(base: Vector2) -> void:
	var step := Color(0.24, 0.32, 0.34, 0.30)
	for i in 6:
		var t := float(i) / 5.0
		var pos := base + Vector2(-180 + t * 260, 90 - t * 150)
		draw_ellipse_approx(pos, 7.0, 13.0, step, -0.5 + t * 0.4)


func draw_ellipse_approx(centre: Vector2, rx: float, ry: float, color: Color, angle: float) -> void:
	var points := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		var p := Vector2(cos(a) * rx, sin(a) * ry).rotated(angle)
		points.append(centre + p)
	draw_colored_polygon(points, color)
