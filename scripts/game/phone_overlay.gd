extends Control
## The protagonist's phone. Messages reveal sequentially in a terminal font,
## with reply/call choices loaded from data/narrative/phone.json.

signal closed(exit_node: String)
signal node_requested(node_id: String)

var _stage: Dictionary = {}
var _stages: Dictionary = {}
var _contact: Label
var _time_label: Label
var _signal_label: Label
var _messages: VBoxContainer
var _choices: VBoxContainer
var _scroll: ScrollContainer
var _hint: Label
var _exit_node: String = ""
var _closed: bool = false
var _revealing: bool = false
var _reveal_tweens: Array[Tween] = []
var _message_rows: Array[Control] = []


func configure(stage: Dictionary) -> void:
	_stage = stage.duplicate(true)
	_stages = {}
	_exit_node = str(stage.get("exit_node", ""))


func _ready() -> void:
	theme = UITheme.theme()
	modulate.a = 0.0
	_build()
	_populate_stage()
	_apply_on_open()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.22)
	_animate_messages()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.004, 0.006, 0.008, 0.80)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.fill(dim)
	add_child(dim)
	dim.gui_input.connect(_on_background_input)

	var centre := CenterContainer.new()
	UIKit.fill(centre)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(500, 690)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _phone_style())
	centre.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	panel.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root.add_child(header)

	var header_info := VBoxContainer.new()
	header_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_info.add_theme_constant_override("separation", 0)
	header.add_child(header_info)

	_contact = UITheme.label(Loc.t("phone.contact").to_upper(), 16, UITheme.CRIMSON, UITheme.terminal())
	header_info.add_child(_contact)

	_signal_label = UITheme.label(Loc.t("phone.signal"), 10, UITheme.MUTED_DIM, UITheme.terminal())
	header_info.add_child(_signal_label)

	_time_label = UITheme.label(str(_stage.get("time", "3:17 AM")), 13, UITheme.MUTED, UITheme.terminal())
	_time_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	header.add_child(_time_label)

	root.add_child(UITheme.hairline(Color(0.72, 0.20, 0.23, 0.30), 1))

	var header_label := UITheme.label(Loc.t("phone.header"), 10, UITheme.MUTED_DIM)
	root.add_child(header_label)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)

	_messages = VBoxContainer.new()
	_messages.add_theme_constant_override("separation", 12)
	_messages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_messages)

	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 4)
	root.add_child(_choices)

	_hint = UITheme.label(Loc.t("phone.hint"), 10, UITheme.MUTED_DIM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_hint)

	var close := UITheme.button(Loc.t("phone.close").to_upper(), 44)
	close.pressed.connect(_close)
	root.add_child(close)

	add_child(UIKit.crt())


func _phone_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.020, 0.024, 0.027, 0.98)
	style.border_color = Color(0.72, 0.20, 0.23, 0.45)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.content_margin_left = 26
	style.content_margin_right = 26
	style.content_margin_top = 22
	style.content_margin_bottom = 20
	return style


# ---------------------------------------------------------------------------
# Content
# ---------------------------------------------------------------------------

func _populate_stage() -> void:
	for child in _messages.get_children():
		child.queue_free()
	for child in _choices.get_children():
		child.queue_free()
	for tween in _reveal_tweens:
		if tween and tween.is_valid():
			tween.kill()
	_message_rows.clear()
	_reveal_tweens.clear()

	var messages: Variant = _stage.get("messages", [])
	if typeof(messages) == TYPE_ARRAY:
		for entry: Variant in messages:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var data: Dictionary = entry
			var mine := str(data.get("from", "them")) == "you"
			var row := _message_row(str(data.get("text", "")), mine)
			row.modulate.a = 0.0
			_messages.add_child(row)
			_message_rows.append(row)


func _message_row(text: String, mine: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(2, 0)
	bar.color = UITheme.CRIMSON if not mine else UITheme.MUTED_DIM
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)

	var label := UITheme.label(text, 16, UITheme.BONE if not mine else UITheme.MUTED, UITheme.terminal())
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_constant_override("line_spacing", 6)
	row.add_child(label)

	return row


func _animate_messages() -> void:
	if _message_rows.is_empty():
		_revealing = false
		_build_choices()
		return
	_revealing = true
	_hint.visible = true
	for i in _message_rows.size():
		var row := _message_rows[i]
		var tween := create_tween()
		_reveal_tweens.append(tween)
		tween.tween_interval(0.35 + (0.35 if i > 0 else 0.0))
		tween.tween_property(row, "modulate:a", 1.0, 0.30)
		await tween.finished
		Audio.play_sfx("res://assets/audio/ui/type.wav", -26.0, 0.1, true)
		_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
	_revealing = false
	_hint.visible = false
	_build_choices()


func _skip_reveal() -> void:
	if not _revealing:
		return
	for tween in _reveal_tweens:
		if tween and tween.is_valid():
			tween.kill()
	for row in _message_rows:
		row.modulate.a = 1.0
	_revealing = false
	_hint.visible = false
	_build_choices()


func _build_choices() -> void:
	for child in _choices.get_children():
		child.queue_free()
	var choices: Variant = _stage.get("choices", [])
	if typeof(choices) != TYPE_ARRAY:
		return
	for entry: Variant in choices:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var choice: Dictionary = entry
		var button := UITheme.button(str(choice.get("text", "…")).to_upper(), 44)
		button.add_theme_font_size_override("font_size", 14)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_choices.add_child(button)
		button.pressed.connect(_on_choice.bind(choice))
	if _choices.get_child_count() > 0:
		var first := _choices.get_child(0) as Button
		if first:
			first.call_deferred("grab_focus")


func _apply_on_open() -> void:
	var effects: Variant = _stage.get("effects_on_open", [])
	if typeof(effects) == TYPE_ARRAY:
		Narrative.apply_effects(effects)


# ---------------------------------------------------------------------------
# Interaction
# ---------------------------------------------------------------------------

func _on_choice(choice: Dictionary) -> void:
	Audio.play_ui_preset("page")
	var effects: Variant = choice.get("effects", [])
	if typeof(effects) == TYPE_ARRAY:
		Narrative.apply_effects(effects)
	if choice.has("sanity"):
		GameState.change_sanity(float(choice["sanity"]))
	if choice.has("stage"):
		var next_stage := str(choice["stage"])
		var stages: Dictionary = _stages
		if stages.has(next_stage):
			_stage = (stages[next_stage] as Dictionary).duplicate(true)
			_exit_node = str(_stage.get("exit_node", ""))
			_populate_stage()
			_animate_messages()
		return
	if choice.has("node"):
		_finish(str(choice["node"]))
		return
	_finish("")


func attach_stages(stages: Dictionary) -> void:
	_stages = stages


func _close() -> void:
	_finish(_exit_node)


func _finish(node_id: String) -> void:
	if _closed:
		return
	_closed = true
	Audio.play_ui_preset("back")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.16)
	await tween.finished
	if not node_id.is_empty():
		node_requested.emit(node_id)
	else:
		closed.emit("")
	queue_free()


func _on_background_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_skip_reveal()
		accept_event()
