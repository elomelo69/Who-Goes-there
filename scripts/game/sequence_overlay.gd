extends Control
## Interactive horror sequence player.
##
## Shows one step at a time. Narration steps ask for a deliberate continue;
## observation steps cannot be passed without actually finding the thing in the
## frame; decision steps resolve into a consequence the overlay then reports.
## The sequel is never a wall of text: at most a paragraph, and every step
## changes what you can do.

signal closed()
signal finished(sequence_id: String, outcome_id: String, consequence: Dictionary)

var _sequence_id: String = ""
var _frame: PanelContainer
var _column: VBoxContainer
var _step_label: Label
var _body: VBoxContainer
var _status: Label
var _observe: ObservePanel
var _closed: bool = false
var _outcome_shown: bool = false


func configure(sequence_id: String) -> void:
	_sequence_id = sequence_id


func _ready() -> void:
	theme = UITheme.theme()
	modulate.a = 0.0
	_build()
	_render_step()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.22)


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.003, 0.005, 0.006, 0.9)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.fill(dim)
	add_child(dim)

	var centre := CenterContainer.new()
	UIKit.fill(centre)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)

	_frame = PanelContainer.new()
	_frame.custom_minimum_size = Vector2(1000, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.018, 0.022, 0.026, 0.985)
	style.border_color = Color(0.55, 0.20, 0.22, 0.28)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.content_margin_left = 34
	style.content_margin_right = 34
	style.content_margin_top = 26
	style.content_margin_bottom = 22
	_frame.add_theme_stylebox_override("panel", style)
	centre.add_child(_frame)

	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 14)
	_frame.add_child(_column)

	var sequence := HorrorSequences.get_sequence(_sequence_id)
	var title := UITheme.label(Loc.resolve(sequence.get("title", ""), _sequence_id).to_upper(), 26, UITheme.BONE_BRIGHT, UITheme.serif())
	_column.add_child(title)

	_step_label = UITheme.label("", 11, UITheme.MUTED_DIM)
	_column.add_child(_step_label)

	_column.add_child(UITheme.hairline(Color(0.72, 0.20, 0.23, 0.34), 1))

	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 14)
	_column.add_child(_body)

	_status = UITheme.label("", 13, UITheme.MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(930, 0)
	_column.add_child(_status)

	add_child(UIKit.crt())


func _clear_body() -> void:
	for child in _body.get_children():
		child.queue_free()
	_observe = null


func _render_step() -> void:
	_clear_body()
	var step := HorrorSequences.current_step()
	if step.is_empty():
		_close()
		return
	var index := HorrorSequences.step_index()
	var total := HorrorSequences.step_count()
	_step_label.text = Loc.t("sequence.step") % [index + 1, total]
	_status.text = ""

	match str(step.get("kind", "")):
		"text":
			_render_text(step)
		"observe":
			_render_observe(step)
		"choice":
			_render_choice(step)
		_:
			_render_text(step)


func _render_text(step: Dictionary) -> void:
	var body := UITheme.label(Loc.resolve(step.get("text", ""), ""), 17, UITheme.BONE)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(930, 0)
	_body.add_child(body)

	var next := UITheme.button(Loc.t("sequence.continue").to_upper(), 44)
	next.custom_minimum_size = Vector2(220, 44)
	next.pressed.connect(_on_continue)
	_body.add_child(next)


func _render_observe(step: Dictionary) -> void:
	var prompt := UITheme.label(Loc.resolve(step.get("prompt", ""), ""), 16, UITheme.BONE)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.custom_minimum_size = Vector2(930, 0)
	_body.add_child(prompt)

	var regions: Array = step.get("regions", []) if typeof(step.get("regions", [])) == TYPE_ARRAY else []
	var required := int(step.get("required", 1))
	_observe = ObservePanel.new()
	_observe.custom_minimum_size = Vector2(930, 360)
	_observe.configure(str(step.get("image", "")), regions, required)
	_observe.completed.connect(_on_observe_completed)
	_observe.wrong_pick.connect(_on_observe_wrong.bind(str(step.get("wrong_text", ""))))
	_body.add_child(_observe)


func _render_choice(step: Dictionary) -> void:
	var prompt := UITheme.label(Loc.resolve(step.get("prompt", ""), ""), 17, UITheme.BONE)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.custom_minimum_size = Vector2(930, 0)
	_body.add_child(prompt)

	var options: Array = step.get("options", []) if typeof(step.get("options", [])) == TYPE_ARRAY else []
	for option: Variant in options:
		if typeof(option) != TYPE_DICTIONARY:
			continue
		var choice: Dictionary = option
		var button := UITheme.button(Loc.resolve(choice.get("text", ""), ""), 46)
		button.custom_minimum_size = Vector2(930, 46)
		button.pressed.connect(_on_choice.bind(str(choice.get("outcome", ""))))
		_body.add_child(button)


func _on_continue() -> void:
	Audio.play_ui_preset("click")
	if not HorrorSequences.advance():
		# Last step was narration with nowhere to go: close without inventing an
		# outcome rather than applying an empty consequence.
		_close()
		return
	_render_step()


func _on_observe_completed(_found: Array) -> void:
	Audio.play_sfx("res://assets/audio/sfx/lock_click.wav", -18.0, 0.0, false)
	_status.text = Loc.t("sequence.found")
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree():
		return
	if not HorrorSequences.advance():
		_close()
		return
	_render_step()


func _on_observe_wrong(_id: String, wrong_text: String) -> void:
	_status.text = Loc.resolve(wrong_text, "") if not wrong_text.is_empty() else Loc.t("puzzle.nothing_there")


func _on_choice(outcome_id: String) -> void:
	var result := HorrorSequences.choose(outcome_id)
	if not bool(result.get("ok", false)):
		Audio.play_ui_preset("error")
		return
	_show_outcome(result.get("consequence", {}))


func _show_outcome(consequence: Dictionary) -> void:
	_outcome_shown = true
	_clear_body()
	_step_label.text = Loc.t("sequence.consequence")
	var text := str(consequence.get("text", ""))
	if not text.is_empty():
		var body := UITheme.label(text, 17, UITheme.BONE_BRIGHT)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(930, 0)
		_body.add_child(body)
	if consequence.has("evidence"):
		var tag := UITheme.label(Loc.t("evidence.contradiction").to_upper() + " · " + Loc.t("evidence.entries").to_upper(), 11, UITheme.CRIMSON)
		_body.add_child(tag)
	var close_button := UITheme.button(Loc.t("sequence.close").to_upper(), 44)
	close_button.custom_minimum_size = Vector2(240, 44)
	close_button.pressed.connect(_close)
	_body.add_child(close_button)
	finished.emit(_sequence_id, "", consequence)


func _close() -> void:
	if _closed:
		return
	_closed = true
	Audio.play_ui_preset("back")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.18)
	await tween.finished
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if HorrorSequences.is_active():
			HorrorSequences.stop()
		_close()
