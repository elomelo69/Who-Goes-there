class_name Hotspot
extends Control

## A clickable environmental object. Drawn as a faint dot that grows into thin
## crimson corners on hover — discoverable without turning the room into a
## checklist of icons.

signal activated(hotspot_id: String)
signal hover_state(hotspot_id: String, label_text: String, active: bool)

var hotspot_id: String = ""
var label_text: String = ""
var action: Dictionary = {}

var _hovered: bool = false
var _focused: bool = false
var _reveal: bool = true
var _tick: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
		mouse_exited.connect(_on_mouse_exited)
		focus_entered.connect(_on_focus_entered)
		focus_exited.connect(_on_focus_exited)
		gui_input.connect(_on_gui_input)
	set_process(true)


func configure(data: Dictionary, text: String) -> void:
	hotspot_id = str(data.get("id", ""))
	action = data.get("action", {})
	set_label(text)


func set_label(text: String) -> void:
	label_text = text
	tooltip_text = text
	queue_redraw()


func set_reveal(on: bool) -> void:
	_reveal = on
	queue_redraw()


func _process(delta: float) -> void:
	_tick += delta
	if _tick >= 0.08:
		_tick = 0.0
		if is_visible_in_tree():
			queue_redraw()


func _draw() -> void:
	if size.x <= 4.0 or size.y <= 4.0:
		return
	var centre := size * 0.5
	var reveal_alpha := 0.0
	if _reveal:
		reveal_alpha = 0.32 + 0.10 * sin(Time.get_ticks_msec() * 0.0017 + position.x * 0.01)

	if reveal_alpha > 0.0 and not _hovered:
		draw_circle(centre, 2.0, Color(0.80, 0.77, 0.71, reveal_alpha))

	if _hovered or _focused:
		var color := Color(0.78, 0.22, 0.25, 0.95)
		var inset := 3.0
		var length := minf(minf(size.x, size.y) * 0.34, 16.0)
		var left := inset
		var top := inset
		var right := size.x - inset
		var bottom := size.y - inset
		# corner brackets
		draw_line(Vector2(left, top), Vector2(left + length, top), color, 1.4)
		draw_line(Vector2(left, top), Vector2(left, top + length), color, 1.4)
		draw_line(Vector2(right, top), Vector2(right - length, top), color, 1.4)
		draw_line(Vector2(right, top), Vector2(right, top + length), color, 1.4)
		draw_line(Vector2(left, bottom), Vector2(left + length, bottom), color, 1.4)
		draw_line(Vector2(left, bottom), Vector2(left, bottom - length), color, 1.4)
		draw_line(Vector2(right, bottom), Vector2(right - length, bottom), color, 1.4)
		draw_line(Vector2(right, bottom), Vector2(right, bottom - length), color, 1.4)
		draw_circle(centre, 3.2, Color(0.88, 0.30, 0.30, 0.95))


func _on_mouse_entered() -> void:
	_hovered = true
	hover_state.emit(hotspot_id, label_text, true)
	Audio.play_ui("res://assets/audio/ui/hover.wav", -24.0)
	queue_redraw()


func _on_mouse_exited() -> void:
	_hovered = false
	hover_state.emit(hotspot_id, label_text, false)
	queue_redraw()


func _on_focus_entered() -> void:
	_focused = true
	hover_state.emit(hotspot_id, label_text, true)
	queue_redraw()


func _on_focus_exited() -> void:
	_focused = false
	hover_state.emit(hotspot_id, label_text, false)
	queue_redraw()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
			_activate()
			accept_event()
	elif event.is_action_pressed("ui_accept"):
		_activate()
		accept_event()


func _activate() -> void:
	Audio.play_ui_preset("click")
	activated.emit(hotspot_id)
