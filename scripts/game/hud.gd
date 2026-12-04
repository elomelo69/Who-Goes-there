class_name GameHUD
extends Control

## Diegetic-feeling HUD: chapter/room, a clock that never moves, carried items,
## room exits and toasts. Kept out of the way while dialogue is on screen.

signal journal_pressed
signal menu_pressed
signal tasks_pressed
signal cctv_pressed
signal evidence_pressed
signal flashlight_pressed
signal exit_selected(room_id: String)
signal item_selected(item_id: String)

var _chapter: Label
var _room: Label
var _clock: Label
var _journal: Button
var _menu: Button
var _shift_box: HBoxContainer
var _tasks_button: Button
var _cctv_button: Button
var _evidence_button: Button
var _flashlight_button: Button
var _bottom: HBoxContainer
var _inventory_label: Label
var _inventory_row: HBoxContainer
var _exits_label: Label
var _exits_row: HBoxContainer
var _hover: Label
var _toast: Label
var _ambient: Label
var _ambient_tween: Tween
var _hover_tween: Tween
var _toast_tween: Tween
var _item_defs: Dictionary = {}
var _exits: Array = []


func _ready() -> void:
	theme = UITheme.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	resized.connect(_apply_responsive)
	_apply_responsive()


func _build() -> void:
	var top_margin := UIKit.margin(50, 24, 50, 0)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_margin.offset_bottom = 110
	top_margin.offset_right = 0
	top_margin.offset_left = 0
	add_child(top_margin)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top)

	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(titles)

	_chapter = UITheme.label("", 10, UITheme.MUTED)
	_chapter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.add_child(_chapter)

	_room = UITheme.label("", 24, UITheme.BONE_BRIGHT, UITheme.serif())
	_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.add_child(_room)

	_clock = UITheme.label("03:13", 20, UITheme.CRIMSON, UITheme.terminal())
	_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_clock)

	_journal = UITheme.button("", 42)
	_journal.custom_minimum_size = Vector2(132, 42)
	_journal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_journal.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_journal.pressed.connect(func() -> void: journal_pressed.emit())
	top.add_child(_journal)

	_shift_box = HBoxContainer.new()
	_shift_box.add_theme_constant_override("separation", 6)
	_shift_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_shift_box.visible = false
	top.add_child(_shift_box)
	_tasks_button = _shift_button("tasks.button", func() -> void: tasks_pressed.emit())
	_cctv_button = _shift_button("cctv.button", func() -> void: cctv_pressed.emit())
	_evidence_button = _shift_button("evidence.button", func() -> void: evidence_pressed.emit())
	_flashlight_button = _shift_button("interaction.flashlight", func() -> void: flashlight_pressed.emit())

	_menu = UITheme.button("", 42)
	_menu.custom_minimum_size = Vector2(104, 42)
	_menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_menu.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.pressed.connect(func() -> void: menu_pressed.emit())
	top.add_child(_menu)

	_hover = UITheme.label("", 12, UITheme.BONE)
	_hover.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hover.modulate.a = 0.0
	_hover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hover.offset_top = 118
	_hover.offset_bottom = 146
	add_child(_hover)

	var bottom_margin := UIKit.margin(50, 0, 50, 24)
	bottom_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_margin.offset_top = -120
	bottom_margin.offset_bottom = 0
	bottom_margin.offset_left = 0
	bottom_margin.offset_right = 0
	add_child(bottom_margin)

	_bottom = HBoxContainer.new()
	_bottom.add_theme_constant_override("separation", 30)
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_margin.add_child(_bottom)

	var inventory_block := VBoxContainer.new()
	inventory_block.add_theme_constant_override("separation", 6)
	inventory_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_child(inventory_block)

	_inventory_label = UITheme.label("", 10, UITheme.MUTED)
	_inventory_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inventory_block.add_child(_inventory_label)

	_inventory_row = HBoxContainer.new()
	_inventory_row.add_theme_constant_override("separation", 6)
	_inventory_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inventory_block.add_child(_inventory_row)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_child(spacer)

	var exits_block := VBoxContainer.new()
	exits_block.add_theme_constant_override("separation", 6)
	exits_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_child(exits_block)

	_exits_label = UITheme.label("", 10, UITheme.MUTED)
	_exits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_exits_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	exits_block.add_child(_exits_label)

	_exits_row = HBoxContainer.new()
	_exits_row.alignment = BoxContainer.ALIGNMENT_END
	_exits_row.add_theme_constant_override("separation", 6)
	_exits_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	exits_block.add_child(_exits_row)

	_ambient = UITheme.label("", 17, Color(0.84, 0.81, 0.73), UITheme.serif())
	_ambient.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ambient.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ambient.modulate.a = 0.0
	_ambient.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ambient.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_ambient.offset_left = -340
	_ambient.offset_right = 340
	_ambient.offset_top = 150
	_ambient.offset_bottom = 260
	add_child(_ambient)

	_toast = UITheme.label("", 12, UITheme.BONE)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_toast.offset_top = -150
	_toast.offset_bottom = -126
	add_child(_toast)


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

func set_header(chapter_text: String, room_text: String) -> void:
	_chapter.text = chapter_text.to_upper()
	_room.text = room_text.to_upper()


func set_clock(value: String) -> void:
	if value.is_empty():
		return
	_clock.text = value


func _shift_button(label_key: String, callback: Callable) -> Button:
	var button := UITheme.button("", 42)
	button.custom_minimum_size = Vector2(104, 42)
	button.add_theme_font_size_override("font_size", 11)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.text = Loc.t(label_key).to_upper()
	button.pressed.connect(callback)
	_shift_box.add_child(button)
	return button


func set_shift_visible(on: bool) -> void:
	_shift_box.visible = on
	_journal.visible = not on
	_flashlight_button.visible = on
	if on:
		_tasks_button.text = Loc.t("tasks.button").to_upper()
		_cctv_button.text = Loc.t("cctv.button").to_upper()
		_evidence_button.text = Loc.t("evidence.button").to_upper()
		_flashlight_button.text = Loc.t("interaction.flashlight").to_upper()


func set_flashlight_state(on: bool) -> void:
	_flashlight_button.text = Loc.t("interaction.flashlight_on_short" if on else "interaction.flashlight").to_upper()
	_flashlight_button.modulate = Color(1.0, 0.92, 0.76, 1.0) if on else Color(1, 1, 1, 1)


func set_task_progress(done: int, total: int) -> void:
	_tasks_button.text = (Loc.t("tasks.button") + " %d/%d" % [done, total]).to_upper()


func set_exits(exits: Array, room_titles: Dictionary) -> void:
	_exits = exits.duplicate(true)
	for child in _exits_row.get_children():
		child.queue_free()
	_exits_label.text = Loc.t("game.exits")
	var has_any := false
	for entry: Dictionary in exits:
		var room_id := str(entry.get("room", ""))
		if room_id.is_empty():
			continue
		has_any = true
		var title := str(room_titles.get(room_id, room_id))
		var label_key := str(entry.get("label_key", ""))
		if not label_key.is_empty():
			title = Loc.t(label_key)
		var button := UITheme.button("→ " + title.to_upper(), 40)
		button.custom_minimum_size = Vector2(0, 40)
		button.add_theme_font_size_override("font_size", 13)
		button.pressed.connect(func() -> void: exit_selected.emit(room_id))
		_exits_row.add_child(button)
	_exits_label.visible = has_any
	_exits_row.visible = has_any


func set_inventory(items: Array, definitions: Dictionary) -> void:
	_item_defs = definitions
	for child in _inventory_row.get_children():
		child.queue_free()
	_inventory_label.text = Loc.t("game.inventory")
	_inventory_label.visible = not items.is_empty()
	for item_id: Variant in items:
		var id := str(item_id)
		var data: Dictionary = definitions.get(id, {})
		var button := Button.new()
		button.custom_minimum_size = Vector2(50, 50)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.tooltip_text = Loc.t(str(data.get("name_key", id)))
		button.add_theme_stylebox_override("normal", UITheme.box(Color(0.04, 0.045, 0.05, 0.75), Color(0.45, 0.42, 0.38, 0.25), 1))
		button.add_theme_stylebox_override("hover", UITheme.box(Color(0.72, 0.20, 0.23, 0.16), UITheme.CRIMSON_DIM, 1))
		button.add_theme_stylebox_override("pressed", UITheme.box(Color(0.72, 0.20, 0.23, 0.24), UITheme.CRIMSON, 1))
		var icon_path := str(data.get("icon", ""))
		if ResourceLoader.exists(icon_path):
			button.icon = load(icon_path)
			button.expand_icon = true
		button.pressed.connect(func() -> void:
			Audio.play_ui_preset("click")
			item_selected.emit(id)
		)
		button.mouse_entered.connect(func() -> void: Audio.play_ui_preset("hover"))
		_inventory_row.add_child(button)


func set_bottom_visible(on: bool) -> void:
	_bottom.visible = on
	if not on:
		hide_hover()


func show_toast(text: String) -> void:
	_toast.text = text.to_upper()
	_toast.modulate.a = 1.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.8)


func show_ambient(text: String) -> void:
	if text.is_empty():
		return
	_ambient.text = text
	_ambient.modulate.a = 0.0
	if _ambient_tween and _ambient_tween.is_valid():
		_ambient_tween.kill()
	_ambient_tween = create_tween()
	_ambient_tween.tween_property(_ambient, "modulate:a", 0.95, 0.6)
	_ambient_tween.tween_interval(3.6)
	_ambient_tween.tween_property(_ambient, "modulate:a", 0.0, 1.2)


func show_hover(text: String) -> void:
	if text.is_empty():
		hide_hover()
		return
	_hover.text = text.to_upper()
	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.tween_property(_hover, "modulate:a", 1.0, 0.16)


func hide_hover() -> void:
	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.tween_property(_hover, "modulate:a", 0.0, 0.24)


func refresh_language() -> void:
	_journal.text = Loc.t("game.journal").to_upper()
	_menu.text = Loc.t("game.menu").to_upper()
	_tasks_button.text = Loc.t("tasks.button").to_upper()
	_cctv_button.text = Loc.t("cctv.button").to_upper()
	_evidence_button.text = Loc.t("evidence.button").to_upper()
	_flashlight_button.text = Loc.t("interaction.flashlight").to_upper()
	_inventory_label.text = Loc.t("game.inventory")
	_exits_label.text = Loc.t("game.exits")
	set_inventory(GameState.inventory, _item_defs)


func _apply_responsive() -> void:
	var compact := size.x < 1000
	_journal.custom_minimum_size = Vector2(104 if compact else 132, 42)
	_menu.custom_minimum_size = Vector2(84 if compact else 104, 42)
	_clock.visible = not compact
