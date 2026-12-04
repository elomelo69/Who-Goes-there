class_name DialoguePanel
extends Control

## Narrative panel: speaker, typewriter body, choices and continue affordance.
## Shows one node view at a time; the game controller owns the graph walk.

signal advance_requested
signal choice_selected(index: int)

var _panel: PanelContainer
var _speaker: Label
var _body: TypewriterLabel
var _choices: VBoxContainer
var _hint: Label
var _arrow: Label
var _margin: MarginContainer
var _current_view: Dictionary = {}
var _glitch_timer: Timer
var _arrow_tween: Tween
var _sanity_ratio: float = 1.0


func _ready() -> void:
	theme = UITheme.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build()

	_glitch_timer = Timer.new()
	_glitch_timer.one_shot = true
	_glitch_timer.wait_time = randf_range(2.5, 6.0)
	add_child(_glitch_timer)
	_glitch_timer.timeout.connect(_on_glitch)
	_body.typing_finished.connect(_on_typing_finished)

	resized.connect(_apply_responsive)
	_apply_responsive()


func _build() -> void:
	_margin = UIKit.margin(88, 0, 88, 34)
	UIKit.fill(_margin)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_END
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	_margin.add_child(column)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)

	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", _panel_style())
	column.add_child(_panel)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(inner)

	_speaker = UITheme.label("", 12, UITheme.CRIMSON)
	_speaker.visible = false
	_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(_speaker)

	_body = TypewriterLabel.new()
	_body.add_theme_font_override("normal_font", UITheme.mono())
	_body.add_theme_font_size_override("normal_font_size", 21)
	_body.add_theme_font_override("bold_font", UITheme.mono_medium())
	_body.add_theme_color_override("default_color", UITheme.BONE)
	_body.add_theme_constant_override("line_separation", 9)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(_body)

	var rule := UITheme.hairline(Color(0.35, 0.32, 0.29, 0.22), 1)
	inner.add_child(rule)

	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 4)
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(_choices)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(footer)

	_hint = UITheme.label("", 10, UITheme.MUTED_DIM)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(_hint)

	_arrow = UITheme.label("▼", 12, UITheme.CRIMSON)
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(_arrow)

	_panel.gui_input.connect(_on_panel_input)


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.027, 0.033, 0.039, 0.92)
	style.border_color = Color(0.72, 0.20, 0.23, 0.35)
	style.border_width_left = 2
	style.border_width_top = 1
	style.border_width_right = 0
	style.border_width_bottom = 0
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 20
	style.content_margin_bottom = 18
	return style


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

func show_view(view: Dictionary) -> void:
	_current_view = view
	var was_visible := visible
	visible = true

	var speaker_text := str(view.get("speaker", ""))
	_speaker.text = speaker_text
	_speaker.visible = not speaker_text.is_empty()

	var text := str(view.get("text", ""))
	_body.chars_per_second = float(Settings.get_value("text_speed"))
	_body.play_ticks = not bool(Settings.get_value("reduce_motion"))
	_body.show_text(text)

	_build_choices(view.get("choices", []))
	var has_choices := not (view.get("choices", []) as Array).is_empty()
	_hint.visible = not has_choices
	_hint.text = Loc.t("game.continue")
	_arrow.visible = not has_choices

	if not was_visible:
		_animate_in()
	_restart_glitch_timer()
	if _arrow_tween and _arrow_tween.is_valid():
		_arrow_tween.kill()
	_arrow.modulate.a = 0.0


func hide_panel() -> void:
	visible = false
	_current_view = {}
	if _arrow_tween and _arrow_tween.is_valid():
		_arrow_tween.kill()
	for child in _choices.get_children():
		child.queue_free()
	_body.text = ""


func is_typing() -> bool:
	return _body.is_typing()


func has_choices() -> bool:
	return not (_current_view.get("choices", []) as Array).is_empty()


func skip() -> void:
	_body.finish()


func set_sanity(ratio: float) -> void:
	_sanity_ratio = ratio
	var color := UITheme.CRIMSON
	if ratio < 0.35:
		color = UITheme.CRIMSON_GLOW
	_speaker.add_theme_color_override("font_color", color)


func refresh_language() -> void:
	_hint.text = Loc.t("game.continue")
	if not _current_view.is_empty():
		_build_choices(_current_view.get("choices", []))


# ---------------------------------------------------------------------------
# Internals
# ---------------------------------------------------------------------------

func _build_choices(choices: Array) -> void:
	for child in _choices.get_children():
		child.queue_free()
	if choices.is_empty():
		return
	for choice: Variant in choices:
		if typeof(choice) != TYPE_DICTIONARY:
			continue
		var data: Dictionary = choice
		var index := int(data.get("index", 0))
		var enabled := bool(data.get("enabled", true))
		var text := str(data.get("text", "…"))
		if not enabled:
			var hint := str(data.get("requires_text", ""))
			if not hint.is_empty():
				text += "   ·   " + hint
		var button := UITheme.button(text, 44)
		button.disabled = not enabled
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 16)
		_choices.add_child(button)
		if enabled:
			button.pressed.connect(_on_choice_pressed.bind(index))


func _on_choice_pressed(index: int) -> void:
	Audio.play_ui_preset("page")
	choice_selected.emit(index)


func _on_panel_input(event: InputEvent) -> void:
	if has_choices():
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
			_advance()
			accept_event()
	elif event.is_action_pressed("ui_accept"):
		_advance()
		accept_event()


func _advance() -> void:
	if _body.is_typing():
		_body.finish()
		Audio.play_ui_preset("click")
		return
	advance_requested.emit()


func _on_typing_finished() -> void:
	if not visible or not _arrow.visible:
		return
	if _arrow_tween and _arrow_tween.is_valid():
		_arrow_tween.kill()
	_arrow.modulate.a = 1.0
	_arrow_tween = create_tween()
	_arrow_tween.set_loops()
	_arrow_tween.tween_property(_arrow, "modulate:a", 0.25, 0.9)
	_arrow_tween.tween_property(_arrow, "modulate:a", 1.0, 0.9)


func _animate_in() -> void:
	if bool(Settings.get_value("reduce_motion")):
		return
	_panel.modulate.a = 0.0
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_panel, "modulate:a", 1.0, 0.28)


func _apply_responsive() -> void:
	if _margin == null:
		return
	var compact := size.x < 1000
	_margin.add_theme_constant_override("margin_left", 34 if compact else 88)
	_margin.add_theme_constant_override("margin_right", 34 if compact else 88)
	_margin.add_theme_constant_override("margin_bottom", 20 if compact else 34)


func _restart_glitch_timer() -> void:
	_glitch_timer.wait_time = randf_range(2.0, 5.5)
	_glitch_timer.start()


func _on_glitch() -> void:
	if visible and _sanity_ratio < 0.45 and not bool(Settings.get_value("reduce_motion")):
		var offset := Vector2(randf_range(-2.0, 2.0), randf_range(-1.0, 1.0))
		var tween := create_tween()
		tween.tween_property(_body, "position", offset, 0.04)
		tween.tween_property(_body, "position", Vector2.ZERO, 0.12)
		if _sanity_ratio < 0.25 and randf() < 0.4:
			Audio.play_sfx("res://assets/audio/sfx/whisper_2.wav", -22.0, 0.1, false)
	_restart_glitch_timer()
