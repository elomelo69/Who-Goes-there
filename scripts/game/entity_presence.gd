class_name EntityPresence
extends Control

## A human silhouette that can stand in a layered room. It is deliberately
## simple and still: the horror comes from posture and context, not a jumpscare.
## Clicking it opens the sighting narration node.

signal activated(node_id: String)
signal hover_state(text: String, active: bool)

var node_id: String = ""
var display_name: String = ""
var anchor: Vector2 = Vector2(0.56, 0.34)
var figure_scale: float = 1.0
var behavior: String = "observing"
var _hovered: bool = false
var _time: float = 0.0
var _breath: AudioStreamPlayer2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)
	focus_entered.connect(_on_enter)
	focus_exited.connect(_on_exit)
	gui_input.connect(_on_input)
	var stream: AudioStream = load("res://assets/audio/ambience/entity_breath.wav")
	if stream:
		_breath = AudioStreamPlayer2D.new()
		_breath.stream = stream
		_breath.bus = "SFX"
		_breath.volume_db = -22.0
		_breath.max_distance = 900.0
		_breath.attenuation = 1.4
		_breath.autoplay = false
		add_child(_breath)
		_sync_breath_position()
		_breath.play()
	# The control is sized after _ready, so repeat the placement once the first
	# layout pass has run and the anchor resolves to a real position.
	_sync_breath_position.call_deferred()
	set_process(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_sync_breath_position()


## The breath follows the figure: both are placed from the same anchor, so the
## positional pan comes from where the silhouette stands rather than from (0,0).
func _sync_breath_position() -> void:
	if _breath == null or not is_instance_valid(_breath):
		return
	_breath.position = Vector2(size.x * anchor.x, size.y * anchor.y)


func configure(name_text: String, target_node: String, at: Vector2, scale_value: float, behavior_id: String = "observing") -> void:
	display_name = name_text
	node_id = target_node
	anchor = at
	figure_scale = clampf(scale_value, 0.55, 1.6)
	behavior = behavior_id
	_apply_behavior()
	_sync_breath_position()
	queue_redraw()


## Behaviour changes posture, distance and the sound of the breath. It never
## changes the click target's fairness: every variant remains a single optional
## sighting that withdraws on its own.
func _apply_behavior() -> void:
	if _breath == null:
		return
	match behavior:
		"stalking", "hunting":
			_breath.volume_db = -17.0
			_breath.pitch_scale = 0.92 if behavior == "stalking" else 1.06
			_breath.max_distance = 1100.0
		"mimicking":
			_breath.volume_db = -24.0
			_breath.pitch_scale = 1.12
		"manifesting":
			_breath.volume_db = -19.0
			_breath.pitch_scale = 0.84
		_:
			_breath.volume_db = -22.0
			_breath.pitch_scale = 1.0


func _process(delta: float) -> void:
	_time += delta
	if _hovered:
		queue_redraw()


func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	var base := Vector2(size.x * anchor.x, size.y * anchor.y)
	var sway := 0.0
	if not bool(Settings.get_value("reduce_motion")):
		sway = sin(_time * 0.55) * 1.6
	var s := figure_scale
	var spread := 1.0
	var lean := 0.0
	var body := Color(0.012, 0.014, 0.016, 0.94)
	var edge := Color(0.42, 0.45, 0.44, 0.22 if not _hovered else 0.6)
	match behavior:
		"stalking":
			s *= 1.08
			lean = 0.06
		"hunting":
			s *= 1.16
			spread = 1.35
			edge = Color(0.62, 0.30, 0.30, 0.30 if not _hovered else 0.7)
		"mimicking":
			lean = -0.05
			edge = Color(0.52, 0.52, 0.48, 0.26 if not _hovered else 0.65)
		"manifesting":
			body = Color(0.006, 0.008, 0.010, 0.86)
			edge = Color(0.72, 0.74, 0.70, 0.34 if not _hovered else 0.8)
	# long coat / torso
	var torso := PackedVector2Array([
		base + Vector2(-20 * s * spread + sway, -70 * s),
		base + Vector2(20 * s * spread + sway, -70 * s),
		base + Vector2(27 * s * spread + sway + 20 * s * lean, 50 * s),
		base + Vector2(12 * s * spread + sway + 20 * s * lean, 132 * s),
		base + Vector2(-12 * s * spread + sway + 20 * s * lean, 132 * s),
		base + Vector2(-27 * s * spread + sway + 20 * s * lean, 50 * s),
	])
	draw_colored_polygon(torso, body)
	# arms: only the hunting posture shows them away from the body
	if behavior == "hunting":
		draw_line(base + Vector2(-24 * s, -64 * s), base + Vector2(-40 * s, 24 * s), body, 9.0 * s)
		draw_line(base + Vector2(24 * s, -64 * s), base + Vector2(40 * s, 24 * s), body, 9.0 * s)
	# legs, slightly apart
	var leg_gap := 5.0 * s
	draw_line(base + Vector2(-10 * s + sway, 126 * s), base + Vector2(-13 * s + sway, 202 * s), body, 9.0 * s)
	draw_line(base + Vector2(10 * s + sway, 126 * s), base + Vector2(14 * s + sway, 202 * s), body, 9.0 * s)
	# head
	var head_centre := base + Vector2(0 + sway * 1.2 + 20 * s * lean, -94 * s)
	draw_circle(head_centre, 17.0 * s, body)
	draw_circle(head_centre + Vector2(0, 2 * s), 17.0 * s, Color(0.02, 0.022, 0.024, 0.55))
	# rim light, cold and thin
	draw_line(base + Vector2(-21 * s + sway, -68 * s), base + Vector2(-28 * s + sway, 52 * s), edge, 1.4)
	draw_arc(head_centre, 17.6 * s, PI * 1.05, PI * 1.9, 18, edge, 1.4)
	# a face that is only a suggestion
	if _hovered:
		draw_circle(head_centre + Vector2(-6 * s, -2 * s), 1.3 * s, Color(0.7, 0.66, 0.58, 0.8))
		draw_circle(head_centre + Vector2(6 * s, -2 * s), 1.3 * s, Color(0.7, 0.66, 0.58, 0.8))
		var label_pos := Vector2(base.x - 90, base.y + 220 * s)
		draw_string(ThemeDB.fallback_font, label_pos, display_name, HORIZONTAL_ALIGNMENT_CENTER, 180, 12, Color(0.82, 0.8, 0.74, 0.9))


func _has_point(point: Vector2) -> bool:
	var centre := Vector2(size.x * anchor.x, size.y * anchor.y + 40 * figure_scale)
	var half := Vector2(44 * figure_scale, 170 * figure_scale)
	return absf(point.x - centre.x) <= half.x and absf(point.y - centre.y) <= half.y


func _on_enter() -> void:
	_hovered = true
	hover_state.emit(display_name, true)
	queue_redraw()


func _on_exit() -> void:
	_hovered = false
	hover_state.emit(display_name, false)
	queue_redraw()


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
			_activate()
			accept_event()
	elif event.is_action_pressed("ui_accept"):
		_activate()
		accept_event()


func _activate() -> void:
	if not node_id.is_empty():
		activated.emit(node_id)
