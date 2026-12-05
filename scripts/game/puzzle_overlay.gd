extends Control
## The physical interface for puzzles.
##
## One overlay, eight widgets. Each widget is a real control the player operates
## — digits typed on a keypad, breakers thrown, keys fitted into sockets — not a
## dialogue choice dressed up as one. The overlay never reveals the solution:
## it submits an answer, reports a failure in the object's own voice, and offers
## a hint only when the player asks for one.

signal closed()
signal solved(puzzle_id: String, reward: Dictionary)
signal attempted(puzzle_id: String, correct: bool)

const MAX_WIDTH := 1000

var _puzzle_id: String = ""
var _def: Dictionary = {}
var _body: VBoxContainer
var _status: Label
var _hint_label: Label
var _hint_button: Button
var _frame: PanelContainer
var _closed: bool = false
var _done: bool = false
var _solved_hold: float = 0.0

# widget state
var _entry: String = ""
var _entry_label: Label
var _selection: Array = []
var _toggle_buttons: Array = []
var _order: Array = []
var _order_rows: VBoxContainer
var _pairs: Dictionary = {}
var _pair_left: String = ""
var _pair_buttons_left: Dictionary = {}
var _pair_buttons_right: Dictionary = {}
var _placed: Dictionary = {}
var _selected_item: String = ""
var _slot_buttons: Dictionary = {}
var _source_buttons: Dictionary = {}
var _rings: Array = []
var _ring_labels: Array = []
var _observe: ObservePanel
var _observe_progress: Label
var _load_label: Label
var _breaker_buttons: Dictionary = {}


func configure(puzzle_id: String, override: Dictionary = {}) -> void:
	_puzzle_id = puzzle_id
	_def = override.duplicate(true) if not override.is_empty() else PuzzleEngine.get_puzzle(puzzle_id)


func _ready() -> void:
	theme = UITheme.theme()
	modulate.a = 0.0
	_build()
	_build_widget()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.22)
	Audio.play_sfx("res://assets/audio/sfx/door_creak.wav", -26.0, 0.0, false)
	set_process(true)


# ---------------------------------------------------------------------------
# Shell
# ---------------------------------------------------------------------------

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.004, 0.006, 0.008, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.fill(dim)
	add_child(dim)

	var centre := CenterContainer.new()
	UIKit.fill(centre)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)

	_frame = PanelContainer.new()
	_frame.custom_minimum_size = Vector2(MAX_WIDTH, 0)
	_frame.add_theme_stylebox_override("panel", _panel_style())
	centre.add_child(_frame)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_frame.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	column.add_child(header)

	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)

	var title := UITheme.label(Loc.resolve(_def.get("title", ""), _puzzle_id).to_upper(), 28, UITheme.BONE_BRIGHT, UITheme.serif())
	titles.add_child(title)

	var kind := str(_def.get("kind", ""))
	var kind_label := UITheme.label(Loc.t("puzzle.kind." + kind), 11, UITheme.MUTED_DIM)
	titles.add_child(kind_label)

	var close_button := UITheme.button(Loc.t("puzzle.close").to_upper(), 44)
	close_button.custom_minimum_size = Vector2(120, 44)
	close_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_button.pressed.connect(_close)
	header.add_child(close_button)

	column.add_child(UITheme.hairline(Color(0.72, 0.20, 0.23, 0.30), 1))

	var prompt := UITheme.label(Loc.resolve(_def.get("prompt", ""), ""), 15, UITheme.MUTED)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.custom_minimum_size = Vector2(MAX_WIDTH - 60, 0)
	column.add_child(prompt)

	_hint_label = UITheme.label("", 13, Color(0.78, 0.72, 0.60))
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.custom_minimum_size = Vector2(MAX_WIDTH - 60, 0)
	_hint_label.visible = false
	column.add_child(_hint_label)

	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	column.add_child(_body)

	column.add_child(UITheme.hairline(Color(0.4, 0.37, 0.33, 0.22), 1))

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	column.add_child(footer)

	_status = UITheme.label("", 13, UITheme.MUTED)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_child(_status)

	_hint_button = UITheme.button(Loc.t("puzzle.hint").to_upper(), 44)
	_hint_button.custom_minimum_size = Vector2(170, 44)
	_hint_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_button.visible = bool(Settings.get_value("puzzle_hints"))
	_hint_button.pressed.connect(_on_hint)
	footer.add_child(_hint_button)

	add_child(UIKit.crt())
	_status.text = ""


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.020, 0.025, 0.030, 0.985)
	style.border_color = Color(0.55, 0.52, 0.47, 0.20)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 24
	style.content_margin_bottom = 20
	return style


func _build_widget() -> void:
	match str(_def.get("kind", "")):
		"sequence":
			_build_sequence()
		"toggles":
			_build_toggles()
		"order":
			_build_order()
		"pairs":
			_build_pairs()
		"slots":
			_build_slots()
		"dial":
			_build_dial()
		"observe":
			_build_observe()
		"breaker":
			_build_breaker()
		_:
			var unknown := UITheme.label(Loc.t("puzzle.kind.unknown"), 15, UITheme.MUTED)
			_body.add_child(unknown)


# ---------------------------------------------------------------------------
# Widget: numeric / letter sequence (keypad, terminal, telephone)
# ---------------------------------------------------------------------------

func _build_sequence() -> void:
	var generator: Dictionary = _def.get("generator", {}) if typeof(_def.get("generator", {})) == TYPE_DICTIONARY else {}
	var length := maxi(2, int(generator.get("length", 3)))
	_entry = ""

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	_body.add_child(row)

	var display := PanelContainer.new()
	display.custom_minimum_size = Vector2(300, 78)
	display.add_theme_stylebox_override("panel", UITheme.box(Color(0.008, 0.012, 0.010, 0.95), Color(0.35, 0.42, 0.30, 0.45), 1))
	row.add_child(display)

	_entry_label = UITheme.label("", 40, Color(0.62, 0.80, 0.52), UITheme.terminal())
	_entry_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_entry_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	display.add_child(_entry_label)

	var keys := GridContainer.new()
	keys.columns = 3
	keys.add_theme_constant_override("h_separation", 8)
	keys.add_theme_constant_override("v_separation", 8)
	row.add_child(keys)

	for digit in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "CLR", "0", "OK"]:
		var key := UITheme.button(digit, 52)
		key.custom_minimum_size = Vector2(78, 52)
		key.alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.pressed.connect(_on_key.bind(digit))
		keys.add_child(key)

	_refresh_entry(length)
	_body.add_child(UITheme.label(Loc.t("puzzle.keypad_hint"), 12, UITheme.MUTED_DIM))


func _on_key(key: String) -> void:
	if _done:
		return
	var generator: Dictionary = _def.get("generator", {}) if typeof(_def.get("generator", {})) == TYPE_DICTIONARY else {}
	var length := maxi(2, int(generator.get("length", 3)))
	match key:
		"CLR":
			_entry = ""
			Audio.play_ui_preset("back")
		"OK":
			if _entry.length() < length:
				_status.text = Loc.t("puzzle.need_more")
				Audio.play_ui_preset("error")
				return
			_submit(_entry)
			return
		_:
			if _entry.length() >= length:
				_entry = _entry.substr(1)
			_entry += key
			Audio.play_sfx("res://assets/audio/sfx/lock_click.wav", -22.0, 0.0, false)
	_refresh_entry(length)


func _refresh_entry(length: int) -> void:
	var shown := ""
	for i in length:
		shown += (_entry.substr(i, 1) if i < _entry.length() else "_")
		shown += " "
	_entry_label.text = shown.strip_edges()


# ---------------------------------------------------------------------------
# Widget: toggles / pattern
# ---------------------------------------------------------------------------

func _build_toggles() -> void:
	var config: Dictionary = _def.get("config", {}) if typeof(_def.get("config", {})) == TYPE_DICTIONARY else {}
	var count := int(config.get("count", 6))
	var labels: Array = config.get("labels", []) if typeof(config.get("labels", [])) == TYPE_ARRAY else []
	_selection.clear()
	_toggle_buttons.clear()

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_body.add_child(grid)

	for i in count:
		var label := ""
		if i < labels.size() and typeof(labels[i]) == TYPE_DICTIONARY:
			label = Loc.resolve(labels[i], str(i + 1))
		var button := UITheme.button(label if not label.is_empty() else str(i + 1), 64)
		button.custom_minimum_size = Vector2(96, 64)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.set_meta("index", i)
		button.pressed.connect(_on_toggle_pressed.bind(i, button))
		grid.add_child(button)
		_toggle_buttons.append(button)

	var engage := UITheme.button(Loc.t("puzzle.engage").to_upper(), 44)
	engage.custom_minimum_size = Vector2(220, 44)
	engage.pressed.connect(func() -> void: _submit(_selection.duplicate()))
	_body.add_child(engage)
	_body.add_child(UITheme.label(Loc.t("puzzle.toggle_hint"), 12, UITheme.MUTED_DIM))


func _on_toggle_pressed(index: int, button: Button) -> void:
	if _done:
		return
	if _selection.has(index):
		_selection.erase(index)
		button.modulate = Color(1, 1, 1, 1)
	else:
		_selection.append(index)
		button.modulate = Color(1.35, 0.75, 0.75, 1)
	Audio.play_sfx("res://assets/audio/sfx/switch.wav", -24.0, 0.0, false)
	_update_status_progress()


func _update_status_progress() -> void:
	_status.text = Loc.t("puzzle.selected") % _selection.size()


# ---------------------------------------------------------------------------
# Widget: ordering (chronology, photo reconstruction, document matching)
# ---------------------------------------------------------------------------

func _build_order() -> void:
	var config: Dictionary = _def.get("config", {}) if typeof(_def.get("config", {})) == TYPE_DICTIONARY else {}
	var items: Array = config.get("items", []) if typeof(config.get("items", [])) == TYPE_ARRAY else []
	_order.clear()
	for entry: Variant in items:
		if typeof(entry) == TYPE_DICTIONARY:
			_order.append(str((entry as Dictionary).get("id", "")))
	var ids: Array = _order.duplicate()
	_order = PuzzleEngine.presented_order(_puzzle_id, ids, 23)

	_order_rows = VBoxContainer.new()
	_order_rows.add_theme_constant_override("separation", 6)
	_body.add_child(_order_rows)
	_render_order(items)

	var confirm := UITheme.button(Loc.t("puzzle.confirm_order").to_upper(), 44)
	confirm.custom_minimum_size = Vector2(260, 44)
	confirm.pressed.connect(func() -> void: _submit(_order.duplicate()))
	_body.add_child(confirm)


func _render_order(items: Array) -> void:
	for child in _order_rows.get_children():
		child.queue_free()
	for i in _order.size():
		var id := str(_order[i])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_order_rows.add_child(row)

		var index := UITheme.label("%d." % (i + 1), 15, UITheme.MUTED_DIM)
		index.custom_minimum_size = Vector2(34, 0)
		row.add_child(index)

		var text := UITheme.label(_item_text(items, id), 16, UITheme.BONE)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(text)

		var up := UITheme.button("↑", 44)
		up.custom_minimum_size = Vector2(46, 44)
		up.alignment = HORIZONTAL_ALIGNMENT_CENTER
		up.disabled = i == 0
		up.pressed.connect(_move_order.bind(i, -1, items))
		row.add_child(up)

		var down := UITheme.button("↓", 44)
		down.custom_minimum_size = Vector2(46, 44)
		down.alignment = HORIZONTAL_ALIGNMENT_CENTER
		down.disabled = i == _order.size() - 1
		down.pressed.connect(_move_order.bind(i, 1, items))
		row.add_child(down)


func _move_order(index: int, delta: int, items: Array) -> void:
	if _done:
		return
	var target := index + delta
	if target < 0 or target >= _order.size():
		return
	var tmp: Variant = _order[index]
	_order[index] = _order[target]
	_order[target] = tmp
	Audio.play_ui_preset("click")
	_render_order(items)


func _item_text(items: Array, id: String) -> String:
	for entry: Variant in items:
		if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("id", "")) == id:
			return Loc.resolve((entry as Dictionary).get("text", ""), id)
	return id


# ---------------------------------------------------------------------------
# Widget: pairing (document matching)
# ---------------------------------------------------------------------------

func _build_pairs() -> void:
	var config: Dictionary = _def.get("config", {}) if typeof(_def.get("config", {})) == TYPE_DICTIONARY else {}
	var left: Array = config.get("left", []) if typeof(config.get("left", [])) == TYPE_ARRAY else []
	var right: Array = config.get("right", []) if typeof(config.get("right", [])) == TYPE_ARRAY else []
	_pairs.clear()
	_pair_left = ""
	_pair_buttons_left.clear()
	_pair_buttons_right.clear()

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	_body.add_child(columns)

	var left_column := VBoxContainer.new()
	left_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_column.add_theme_constant_override("separation", 8)
	columns.add_child(left_column)

	var right_column := VBoxContainer.new()
	right_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_column.add_theme_constant_override("separation", 8)
	columns.add_child(right_column)

	left_column.add_child(UITheme.label(Loc.t("puzzle.names").to_upper(), 11, UITheme.MUTED_DIM))
	right_column.add_child(UITheme.label(Loc.t("puzzle.records").to_upper(), 11, UITheme.MUTED_DIM))

	for entry: Variant in left:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var id := str((entry as Dictionary).get("id", ""))
		var button := UITheme.button(Loc.resolve((entry as Dictionary).get("text", ""), id), 46)
		button.pressed.connect(_on_left_pick.bind(id))
		left_column.add_child(button)
		_pair_buttons_left[id] = button

	var right_order: Array = []
	for entry: Variant in right:
		if typeof(entry) == TYPE_DICTIONARY:
			right_order.append(str((entry as Dictionary).get("id", "")))
	right_order = PuzzleEngine.presented_order(_puzzle_id, right_order, 31)
	for rid: Variant in right_order:
		var text := str(rid)
		for entry: Variant in right:
			if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("id", "")) == str(rid):
				text = Loc.resolve((entry as Dictionary).get("text", ""), str(rid))
		var button := UITheme.button(text, 46)
		button.pressed.connect(_on_right_pick.bind(str(rid)))
		right_column.add_child(button)
		_pair_buttons_right[str(rid)] = button

	_body.add_child(UITheme.label(Loc.t("puzzle.pair_hint"), 12, UITheme.MUTED_DIM))


func _on_left_pick(id: String) -> void:
	if _done:
		return
	_pair_left = id
	for key: String in _pair_buttons_left:
		var button: Button = _pair_buttons_left[key]
		button.modulate = Color(1.3, 0.85, 0.85, 1) if key == id else Color(1, 1, 1, 1)
	_status.text = Loc.t("puzzle.pair_selected")


func _on_right_pick(id: String) -> void:
	if _done:
		return
	if _pair_left.is_empty():
		_status.text = Loc.t("puzzle.pair_pick_name")
		Audio.play_ui_preset("error")
		return
	_pairs[_pair_left] = id
	var left_button: Button = _pair_buttons_left.get(_pair_left)
	if left_button:
		left_button.modulate = Color(0.7, 0.9, 0.75, 0.85)
	var right_button: Button = _pair_buttons_right.get(id)
	if right_button:
		right_button.modulate = Color(0.7, 0.9, 0.75, 0.75)
	_pair_left = ""
	Audio.play_ui_preset("click")
	if _pairs.size() >= _pair_buttons_left.size():
		_submit(_pairs.duplicate())


# ---------------------------------------------------------------------------
# Widget: slots (fuses, keys, object placement)
# ---------------------------------------------------------------------------

func _build_slots() -> void:
	var config: Dictionary = _def.get("config", {}) if typeof(_def.get("config", {})) == TYPE_DICTIONARY else {}
	var sockets: Array = config.get("sockets", []) if typeof(config.get("sockets", [])) == TYPE_ARRAY else []
	_placed.clear()
	_selected_item = ""
	_slot_buttons.clear()
	_source_buttons.clear()

	var available := _available_items(config)
	var source_row := HBoxContainer.new()
	source_row.add_theme_constant_override("separation", 8)
	_body.add_child(source_row)
	if available.is_empty():
		source_row.add_child(UITheme.label(Loc.t("puzzle.nothing_fits"), 14, UITheme.MUTED))
	else:
		for item_id: String in available:
			var chip := UITheme.button(_label_for(item_id, config), 44)
			chip.custom_minimum_size = Vector2(0, 44)
			chip.pressed.connect(_on_source_pick.bind(item_id, chip))
			source_row.add_child(chip)
			_source_buttons[item_id] = chip

	for entry: Variant in sockets:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var socket: Dictionary = entry
		var socket_id := str(socket.get("id", ""))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_body.add_child(row)

		var socket_label := UITheme.label(Loc.resolve(socket.get("label", ""), socket_id), 15, UITheme.BONE)
		socket_label.custom_minimum_size = Vector2(240, 0)
		row.add_child(socket_label)

		var button := UITheme.button(Loc.t("puzzle.empty"), 44)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_socket_pick.bind(socket_id, config))
		row.add_child(button)
		_slot_buttons[socket_id] = button

	var fit := UITheme.button(Loc.t("puzzle.fit").to_upper(), 44)
	fit.custom_minimum_size = Vector2(220, 44)
	fit.pressed.connect(func() -> void: _submit(_placed.duplicate()))
	_body.add_child(fit)
	_body.add_child(UITheme.label(Loc.t("puzzle.slot_hint"), 12, UITheme.MUTED_DIM))


func _available_items(config: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var sockets: Array = config.get("sockets", []) if typeof(config.get("sockets", [])) == TYPE_ARRAY else []
	var accepts: Array[String] = []
	for entry: Variant in sockets:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var list: Variant = (entry as Dictionary).get("accepts", [])
		if typeof(list) == TYPE_ARRAY:
			for item: Variant in list:
				if not accepts.has(str(item)):
					accepts.append(str(item))
	var sources: Array = config.get("sources", []) if typeof(config.get("sources", [])) == TYPE_ARRAY else []
	for source: Variant in sources:
		match str(source):
			"inventory":
				for item_id: String in GameState.inventory:
					if accepts.has(item_id) and not out.has(item_id):
						out.append(item_id)
			"electrical_spares":
				if ElectricalSystem.spares() > 0:
					for candidate: String in accepts:
						if candidate == "fuse_ceramic" and not out.has(candidate):
							out.append(candidate)
			"scene":
				var listed: Variant = config.get("available", [])
				if typeof(listed) == TYPE_ARRAY:
					for item: Variant in listed:
						if not out.has(str(item)):
							out.append(str(item))
	return out


func _config_dict() -> Dictionary:
	var raw: Variant = _def.get("config", {})
	return raw if typeof(raw) == TYPE_DICTIONARY else {}


func _label_for(item_id: String, config: Dictionary) -> String:
	var labels: Variant = config.get("available_labels", {})
	if typeof(labels) == TYPE_DICTIONARY and (labels as Dictionary).has(item_id):
		return Loc.resolve((labels as Dictionary)[item_id], item_id)
	if PuzzleEngine.item_label(item_id) != item_id.capitalize():
		return PuzzleEngine.item_label(item_id)
	return item_id.capitalize()


func _on_source_pick(item_id: String, _button: Button) -> void:
	if _done:
		return
	_selected_item = item_id
	for key: String in _source_buttons:
		var node: Button = _source_buttons[key]
		node.modulate = Color(1.3, 0.85, 0.85, 1) if key == item_id else Color(1, 1, 1, 1)
	_status.text = Loc.t("puzzle.slot_selected") % _label_for(item_id, _config_dict())


func _on_socket_pick(socket_id: String, config: Dictionary) -> void:
	if _done:
		return
	if _selected_item.is_empty():
		_status.text = Loc.t("puzzle.slot_pick_first")
		Audio.play_ui_preset("error")
		return
	_placed[socket_id] = _selected_item
	var button: Button = _slot_buttons.get(socket_id)
	if button:
		button.text = _label_for(_selected_item, config)
		button.modulate = Color(0.78, 0.9, 0.82, 1)
	Audio.play_sfx("res://assets/audio/sfx/lock_click.wav", -22.0, 0.0, false)
	_selected_item = ""
	for key: String in _source_buttons:
		(_source_buttons[key] as Button).modulate = Color(1, 1, 1, 1)


# ---------------------------------------------------------------------------
# Widget: dial
# ---------------------------------------------------------------------------

func _build_dial() -> void:
	var config: Dictionary = _def.get("config", {}) if typeof(_def.get("config", {})) == TYPE_DICTIONARY else {}
	var count := int(config.get("rings", 3))
	var alphabet: Array = config.get("alphabet", []) if typeof(config.get("alphabet", [])) == TYPE_ARRAY else []
	_rings.clear()
	_ring_labels.clear()

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(row)

	for ring in count:
		var block := VBoxContainer.new()
		block.add_theme_constant_override("separation", 6)
		row.add_child(block)

		var caption := UITheme.label(Loc.t("puzzle.ring") % (ring + 1), 11, UITheme.MUTED_DIM)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		block.add_child(caption)

		var controls := HBoxContainer.new()
		controls.add_theme_constant_override("separation", 6)
		block.add_child(controls)

		var left := UITheme.button("◀", 56)
		left.custom_minimum_size = Vector2(52, 56)
		left.alignment = HORIZONTAL_ALIGNMENT_CENTER
		left.pressed.connect(_on_ring.bind(ring, -1, alphabet))
		controls.add_child(left)

		var face := UITheme.label(str(alphabet[0]) if not alphabet.is_empty() else "?", 34, UITheme.BONE_BRIGHT, UITheme.serif())
		face.custom_minimum_size = Vector2(52, 56)
		face.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		face.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		controls.add_child(face)
		_ring_labels.append(face)

		var right := UITheme.button("▶", 56)
		right.custom_minimum_size = Vector2(52, 56)
		right.alignment = HORIZONTAL_ALIGNMENT_CENTER
		right.pressed.connect(_on_ring.bind(ring, 1, alphabet))
		controls.add_child(right)

		_rings.append(0)

	var set_button := UITheme.button(Loc.t("puzzle.set_dials").to_upper(), 44)
	set_button.custom_minimum_size = Vector2(220, 44)
	set_button.pressed.connect(_on_dials_submit.bind(alphabet))
	_body.add_child(set_button)


func _on_ring(ring: int, delta: int, alphabet: Array) -> void:
	if _done or alphabet.is_empty():
		return
	var value := int(_rings[ring]) + delta
	value = posmod(value, alphabet.size())
	_rings[ring] = value
	(_ring_labels[ring] as Label).text = str(alphabet[value])
	Audio.play_sfx("res://assets/audio/sfx/lock_click.wav", -26.0, 0.0, false)


func _on_dials_submit(alphabet: Array) -> void:
	var answer: Array = []
	for value: Variant in _rings:
		answer.append(str(alphabet[int(value)]))
	_submit(answer)


# ---------------------------------------------------------------------------
# Widget: observe
# ---------------------------------------------------------------------------

func _build_observe() -> void:
	var config: Dictionary = _def.get("config", {}) if typeof(_def.get("config", {})) == TYPE_DICTIONARY else {}
	var regions: Array = config.get("regions", []) if typeof(config.get("regions", [])) == TYPE_ARRAY else []
	var image := str(config.get("image", ""))
	var required := int(config.get("required", 1))

	_observe = ObservePanel.new()
	_observe.custom_minimum_size = Vector2(MAX_WIDTH - 64, 380)
	_observe.configure(image, regions, required)
	_observe.completed.connect(_on_observe_completed)
	_observe.wrong_pick.connect(_on_observe_wrong)
	_body.add_child(_observe)

	_observe_progress = UITheme.label(_observe.progress_text(), 13, UITheme.MUTED)
	_body.add_child(_observe_progress)


func _on_observe_completed(found: Array) -> void:
	if _done:
		return
	_submit(found)


func _on_observe_wrong(_id: String) -> void:
	_status.text = Loc.resolve(_def.get("wrong_text", ""), Loc.t("puzzle.nothing_there"))
	if _observe_progress:
		_observe_progress.text = _observe.progress_text()


# ---------------------------------------------------------------------------
# Widget: breaker panel
# ---------------------------------------------------------------------------

func _build_breaker() -> void:
	_breaker_buttons.clear()
	var config: Dictionary = _def.get("config", {}) if typeof(_def.get("config", {})) == TYPE_DICTIONARY else {}
	var required: Array = config.get("require_on", []) if typeof(config.get("require_on", [])) == TYPE_ARRAY else []

	for circuit: Dictionary in ElectricalSystem.circuits():
		var id := str(circuit.get("id", ""))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_body.add_child(row)

		var name_label := UITheme.label(Loc.resolve(circuit.get("name", ""), id), 14, UITheme.BONE)
		name_label.custom_minimum_size = Vector2(320, 0)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)

		var amps := UITheme.label("%dA" % int(circuit.get("amps", 0)), 13, UITheme.MUTED)
		amps.custom_minimum_size = Vector2(52, 0)
		row.add_child(amps)

		var toggle := UITheme.button("", 44)
		toggle.custom_minimum_size = Vector2(120, 44)
		toggle.alignment = HORIZONTAL_ALIGNMENT_CENTER
		toggle.pressed.connect(_on_breaker.bind(id, toggle))
		row.add_child(toggle)
		_breaker_buttons[id] = toggle

	_load_label = UITheme.label("", 14, UITheme.MUTED)
	_body.add_child(_load_label)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	_body.add_child(buttons)

	var reset := UITheme.button(Loc.t("puzzle.reset_board").to_upper(), 44)
	reset.custom_minimum_size = Vector2(200, 44)
	reset.pressed.connect(_on_breaker_reset)
	buttons.add_child(reset)

	var engage := UITheme.button(Loc.t("puzzle.engage").to_upper(), 44)
	engage.custom_minimum_size = Vector2(200, 44)
	engage.pressed.connect(_on_breaker_submit.bind(required))
	buttons.add_child(engage)

	_body.add_child(UITheme.label(Loc.t("puzzle.breaker_hint"), 12, UITheme.MUTED_DIM))
	_refresh_breaker()


func _on_breaker(id: String, _button: Button) -> void:
	if _done:
		return
	var result := ElectricalSystem.toggle(id)
	if bool(result.get("tripped", false)):
		_status.text = Loc.t("puzzle.tripped") % int(float(result.get("load", 0.0)))
		Audio.play_sfx("res://assets/audio/sfx/switch.wav", -10.0, 0.0, false)
	else:
		Audio.play_sfx("res://assets/audio/sfx/switch.wav", -22.0, 0.0, false)
	_refresh_breaker()


func _on_breaker_reset() -> void:
	if _done:
		return
	ElectricalSystem.reset_board()
	Audio.play_sfx("res://assets/audio/sfx/switch.wav", -12.0, 0.0, false)
	_status.text = Loc.t("puzzle.board_reset")
	_refresh_breaker()


func _on_breaker_submit(required: Array) -> void:
	_submit({"valid": ElectricalSystem.board_matches(required), "load": ElectricalSystem.total_load()})


func _refresh_breaker() -> void:
	for id: String in _breaker_buttons:
		var button: Button = _breaker_buttons[id]
		var on := ElectricalSystem.is_on(id)
		button.text = Loc.t("puzzle.on") if on else Loc.t("puzzle.off")
		button.modulate = Color(0.78, 0.92, 0.80, 1) if on else Color(0.85, 0.72, 0.72, 0.9)
	if _load_label:
		var load := ElectricalSystem.total_load()
		var capacity := ElectricalSystem.capacity()
		_load_label.text = Loc.t("puzzle.load") % [load, capacity]
		_load_label.add_theme_color_override("font_color", UITheme.CRIMSON if load > capacity else UITheme.MUTED)


# ---------------------------------------------------------------------------
# Submission
# ---------------------------------------------------------------------------

func _submit(answer: Variant) -> void:
	if _done:
		return
	if str(_def.get("kind", "")) == "slots":
		var config: Dictionary = _def.get("config", {}) if typeof(_def.get("config", {})) == TYPE_DICTIONARY else {}
		var sources: Array = config.get("sources", []) if typeof(config.get("sources", [])) == TYPE_ARRAY else []
		if sources.has("electrical_spares") and _placed.size() > 0:
			ElectricalSystem.consume_spare()
	var result := PuzzleEngine.submit(_puzzle_id, answer)
	var correct := bool(result.get("solved", false))
	attempted.emit(_puzzle_id, correct)
	if correct:
		_on_success(result)
	else:
		_on_failure(result)


func _on_failure(result: Dictionary) -> void:
	var attempts := int(result.get("attempts", 1))
	_status.text = PuzzleEngine.fail_text(_puzzle_id)
	if _status.text.is_empty():
		_status.text = Loc.t("puzzle.wrong") % attempts
	_status.add_theme_color_override("font_color", UITheme.CRIMSON)
	Audio.play_sfx("res://assets/audio/sfx/door_creak.wav", -16.0, 0.0, false)
	if str(_def.get("kind", "")) == "sequence":
		_entry = ""
		var generator: Dictionary = _def.get("generator", {}) if typeof(_def.get("generator", {})) == TYPE_DICTIONARY else {}
		_refresh_entry(maxi(2, int(generator.get("length", 3))))
	if _hint_button and bool(Settings.get_value("puzzle_hints")) and PuzzleEngine.should_offer_hint(_puzzle_id):
		_hint_button.modulate = Color(1.2, 0.9, 0.9, 1)
	_hint_button.visible = bool(Settings.get_value("puzzle_hints"))


func _on_success(result: Dictionary) -> void:
	_done = true
	_solved_hold = 1.2
	_status.text = Loc.t("puzzle.solved")
	_status.add_theme_color_override("font_color", Color(0.72, 0.88, 0.72))
	Audio.play_sfx("res://assets/audio/sfx/task_chime.wav", -13.0, 0.0, false)
	GameState.change_sanity(1.0)
	PsychologicalSystem.anchor(6.0)
	if _observe_progress and _observe:
		_observe_progress.text = _observe.progress_text()
	solved.emit(_puzzle_id, result.get("reward", {}))


func _on_hint() -> void:
	if _done:
		return
	var text := PuzzleEngine.use_hint(_puzzle_id)
	_hint_label.text = text
	_hint_label.visible = not text.is_empty()
	if str(_def.get("kind", "")) == "observe" and _observe:
		# A hint on an observation reveals one region outright rather than
		# describing it and hoping.
		var target: Variant = PuzzleEngine.target(_puzzle_id)
		if typeof(target) == TYPE_ARRAY:
			for id: Variant in target:
				if not _observe.found().has(str(id)):
					_observe.reveal(str(id))
					break
		_observe_progress.text = _observe.progress_text()
	Audio.play_ui_preset("page")


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _solved_hold > 0.0:
		_solved_hold = maxf(0.0, _solved_hold - delta)
		if _solved_hold <= 0.0:
			_close()


func _close() -> void:
	if _closed:
		return
	_closed = true
	set_process(false)
	Audio.play_ui_preset("back")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.16)
	await tween.finished
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
		return
	if _done:
		return
	if str(_def.get("kind", "")) != "sequence":
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var key_event := event as InputEventKey
		var code := key_event.keycode
		if code >= KEY_0 and code <= KEY_9:
			_on_key(str(code - KEY_0))
			get_viewport().set_input_as_handled()
		elif code == KEY_BACKSPACE:
			_entry = _entry.substr(0, maxi(0, _entry.length() - 1))
			var generator: Dictionary = _def.get("generator", {}) if typeof(_def.get("generator", {})) == TYPE_DICTIONARY else {}
			_refresh_entry(maxi(2, int(generator.get("length", 3))))
			get_viewport().set_input_as_handled()
		elif code == KEY_ENTER or code == KEY_KP_ENTER:
			_on_key("OK")
			get_viewport().set_input_as_handled()
