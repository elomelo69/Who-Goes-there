extends Control
## The investigation board.
##
## Three tabs, because there are three different questions to ask:
##   RECORDS     — what the building has written down, and which two records
##                 answer each other.
##   RESIDENTS   — what each resident told you about themselves, read against
##                 the records you have collected, ending in a conclusion.
##   CONCLUSIONS — what you have actually proved, and what it cost.
##
## Nothing here is inferred for the player and no solution is printed: the
## board shows the evidence and the claim, and the player draws the line.

signal closed

var _entries: Array = []
var _selected: int = -1
var _picks: Array[String] = []
var _active_tab: String = "records"
var _resident_id: String = ""

var _content: VBoxContainer
var _tabs: Dictionary = {}
var _list: VBoxContainer
var _title: Label
var _body: Label
var _source: Label
var _links: VBoxContainer
var _message: Label
var _compare_button: Button
var _connect_button: Button
var _closed: bool = false


func configure(entries: Array) -> void:
	_entries = entries.duplicate(true)
	if _resident_id.is_empty():
		var residents := MimicSystem.residents()
		if not residents.is_empty():
			_resident_id = str(residents[0].get("id", ""))


func _ready() -> void:
	theme = UITheme.theme()
	modulate.a = 0.0
	_build()
	_show_tab("records")
	if not _entries.is_empty():
		_select(0)
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


# ---------------------------------------------------------------------------
# Shell
# ---------------------------------------------------------------------------

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.004, 0.006, 0.008, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.fill(dim)
	add_child(dim)

	var margin := UIKit.margin(110, 60, 110, 60)
	UIKit.fill(margin)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	margin.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	panel.add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var heading := UITheme.label(Loc.t("evidence.title").to_upper(), 32, UITheme.BONE_BRIGHT, UITheme.serif())
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var close := UITheme.button(Loc.t("evidence.close"), 44)
	close.custom_minimum_size = Vector2(140, 44)
	close.pressed.connect(_close)
	header.add_child(close)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root.add_child(tab_row)
	for tab_id: String in ["records", "residents", "conclusions"]:
		var button := UITheme.button(Loc.t("evidence." + tab_id).to_upper(), 44)
		button.custom_minimum_size = Vector2(0, 44)
		button.toggle_mode = true
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_show_tab.bind(tab_id))
		tab_row.add_child(button)
		_tabs[tab_id] = button

	root.add_child(UITheme.hairline(Color(0.72, 0.20, 0.23, 0.3), 1))

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 10)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_content)

	add_child(UIKit.crt())


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.024, 0.029, 0.034, 0.98)
	style.border_color = Color(0.55, 0.52, 0.47, 0.22)
	style.set_border_width_all(1)
	style.set_content_margin_all(26)
	return style


func _show_tab(tab_id: String) -> void:
	_active_tab = tab_id
	for key: String in _tabs:
		(_tabs[key] as Button).button_pressed = key == tab_id
	for child in _content.get_children():
		child.queue_free()
	match tab_id:
		"residents":
			_build_residents()
		"conclusions":
			_build_conclusions()
		_:
			_build_records()


# ---------------------------------------------------------------------------
# Records
# ---------------------------------------------------------------------------

func _build_records() -> void:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 30)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(columns)

	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(330, 0)
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(left_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.add_child(_list)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)

	_source = UITheme.label("", 10, UITheme.CRIMSON)
	right.add_child(_source)
	_title = UITheme.label("", 24, UITheme.BONE_BRIGHT, UITheme.serif())
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_title)
	_body = UITheme.label("", 15, UITheme.BONE)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_constant_override("line_spacing", 6)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_body)

	_links = VBoxContainer.new()
	_links.add_theme_constant_override("separation", 6)
	right.add_child(_links)

	right.add_child(UITheme.hairline(Color(0.3, 0.28, 0.26, 0.3), 1))

	_message = UITheme.label(Loc.t("evidence.pick_two"), 12, UITheme.MUTED)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_message)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	right.add_child(actions)

	_compare_button = UITheme.button(Loc.t("item.combine").to_upper(), 44)
	_compare_button.custom_minimum_size = Vector2(170, 44)
	_compare_button.pressed.connect(_on_compare)
	actions.add_child(_compare_button)

	_connect_button = UITheme.button(Loc.t("evidence.connect").to_upper(), 44)
	_connect_button.custom_minimum_size = Vector2(200, 44)
	_connect_button.disabled = true
	_connect_button.pressed.connect(_on_connect)
	actions.add_child(_connect_button)

	if _entries.is_empty():
		_title.text = Loc.t("evidence.empty")
		_body.text = Loc.t("evidence.empty_hint")
		return
	for index in _entries.size():
		var entry: Dictionary = _entries[index]
		var button := UITheme.button(Loc.resolve(entry.get("title", ""), "?"), 44)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_select.bind(index))
		_list.add_child(button)
	_refresh_picks()


func _select(index: int) -> void:
	if index < 0 or index >= _entries.size():
		return
	_selected = index
	var entry: Dictionary = _entries[index]
	_title.text = Loc.resolve(entry.get("title", ""), "").to_upper()
	_body.text = Loc.resolve(entry.get("body", ""), "")
	_source.text = Loc.t("evidence.source").to_upper() + " · " + str(entry.get("source", "")).to_upper()
	for child in _links.get_children():
		child.queue_free()
	var related: Array = entry.get("links", []) if typeof(entry.get("links", [])) == TYPE_ARRAY else []
	if related.is_empty():
		return
	_links.add_child(UITheme.label(Loc.t("evidence.links"), 10, UITheme.MUTED_DIM))
	for linked: Variant in related:
		var linked_id := str(linked)
		var target := EvidenceManager.get_entry(linked_id)
		if target.is_empty():
			continue
		var collected := EvidenceManager.has(linked_id)
		var label := Loc.resolve(target.get("title", ""), linked_id)
		var button := UITheme.button(("→ " if collected else "· ") + label, 44)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = not collected
		if collected:
			for i in _entries.size():
				if str((_entries[i] as Dictionary).get("id", "")) == linked_id:
					button.pressed.connect(_select.bind(i))
					break
		_links.add_child(button)


func _on_compare() -> void:
	if _selected < 0 or _selected >= _entries.size():
		return
	var id := str((_entries[_selected] as Dictionary).get("id", ""))
	if id.is_empty():
		return
	if _picks.has(id):
		_picks.erase(id)
	elif _picks.size() < 2:
		_picks.append(id)
	else:
		_picks[0] = _picks[1]
		_picks[1] = id
	Audio.play_ui_preset("click")
	_refresh_picks()


func _refresh_picks() -> void:
	if _connect_button:
		_connect_button.disabled = _picks.size() < 2
	if _message:
		if _picks.is_empty():
			_message.text = Loc.t("evidence.pick_two")
		else:
			_message.text = Loc.t("evidence.selected") % _picks.size()


func _on_connect() -> void:
	if _picks.size() < 2:
		return
	var result := EvidenceManager.try_connect(_picks[0], _picks[1])
	if result.has("error"):
		var reason := str(result["error"])
		if reason == "no_link":
			_message.text = Loc.t("evidence.no_link")
		elif reason == "done":
			_message.text = Loc.t("evidence.already")
		else:
			_message.text = Loc.t("evidence.pick_two")
		Audio.play_ui_preset("error")
		_picks.clear()
		_refresh_picks.call_deferred()
		return
	var conclusion: Dictionary = result.get("conclusion", {})
	_message.text = Loc.t("evidence.linked") % Loc.resolve(conclusion.get("title", ""), "")
	Audio.play_sfx("res://assets/audio/sfx/task_chime.wav", -15.0, 0.0, false)
	_picks.clear()
	_show_tab("conclusions")


# ---------------------------------------------------------------------------
# Residents
# ---------------------------------------------------------------------------

func _build_residents() -> void:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 30)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(columns)

	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(300, 0)
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(list_scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(list)

	var names := MimicSystem.residents()
	for resident: Dictionary in names:
		var rid := str(resident.get("id", ""))
		var button := UITheme.button(str(resident.get("apartment", "")) + " · " + Loc.resolve(resident.get("name", ""), rid), 44)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_show_resident.bind(rid))
		list.add_child(button)
		if rid == _resident_id:
			button.button_pressed = true

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)

	var resident := MimicSystem.resident(_resident_id)
	if resident.is_empty():
		right.add_child(UITheme.label(Loc.t("evidence.none"), 15, UITheme.MUTED))
		return

	var name_label := UITheme.label(Loc.resolve(resident.get("name", ""), "").to_upper(), 26, UITheme.BONE_BRIGHT, UITheme.serif())
	right.add_child(name_label)

	var meta := UITheme.label(
		str(resident.get("apartment", "")) + " · EXT " + str(resident.get("extension", "")),
		11, UITheme.CRIMSON)
	right.add_child(meta)

	right.add_child(UITheme.label(Loc.t("evidence.claim").to_upper(), 10, UITheme.MUTED_DIM))
	var claim := UITheme.label(MimicSystem.claim(_resident_id), 16, UITheme.BONE)
	claim.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(claim)

	right.add_child(UITheme.hairline(Color(0.3, 0.28, 0.26, 0.3), 1))
	right.add_child(UITheme.label(Loc.t("evidence.entries").to_upper(), 10, UITheme.MUTED_DIM))

	var collected := MimicSystem.collected_evidence(_resident_id)
	var contradictions := MimicSystem.contradictions(_resident_id)
	for id: Variant in MimicSystem.evidence_ids(_resident_id):
		var entry := EvidenceManager.get_entry(str(id))
		if entry.is_empty():
			continue
		var have := EvidenceManager.has(str(id))
		var text := ("→ " if have else "· ") + Loc.resolve(entry.get("title", ""), str(id))
		if have and contradictions.has(str(id)):
			text += "   ·   " + Loc.t("evidence.contradiction").to_upper()
		var row := UITheme.label(text, 14, UITheme.BONE if have else UITheme.MUTED_DIM)
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		right.add_child(row)

	var status := UITheme.label(MimicSystem.status_line(_resident_id), 12, UITheme.MUTED)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(status)

	if not collected.is_empty():
		right.add_child(UITheme.label("", 4, UITheme.MUTED_DIM))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	right.add_child(actions)

	var accuse := UITheme.button(Loc.t("evidence.accuse").to_upper(), 44)
	accuse.custom_minimum_size = Vector2(200, 44)
	accuse.disabled = not MimicSystem.can_conclude(_resident_id)
	accuse.pressed.connect(_on_accuse)
	actions.add_child(accuse)

	if MimicSystem.verdict() == "wrong":
		var revise := UITheme.button(Loc.t("evidence.revise").to_upper(), 44)
		revise.custom_minimum_size = Vector2(260, 44)
		revise.pressed.connect(_on_revise)
		actions.add_child(revise)

	_message = UITheme.label("", 12, UITheme.MUTED)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_message)


func _show_resident(resident_id: String) -> void:
	_resident_id = resident_id
	Audio.play_ui_preset("click")
	_show_tab("residents")


func _on_accuse() -> void:
	var result := MimicSystem.accuse(_resident_id)
	if not bool(result.get("ok", false)):
		if str(result.get("reason", "")) == "insufficient":
			_message.text = Loc.t("evidence.insufficient")
		Audio.play_ui_preset("error")
		return
	var consequence: Dictionary = result.get("consequence", {})
	_message.text = str(consequence.get("text", ""))
	Audio.play_sfx("res://assets/audio/sfx/task_chime.wav", -14.0, 0.0, false)
	if bool(result.get("correct", false)):
		ShiftTasks.complete("identify_resident")
	_show_tab_after(consequence)


func _show_tab_after(consequence: Dictionary) -> void:
	# Stay on the resident so the consequence is readable, but rebuild the pane
	# so the accusation state and the records reflect what just changed.
	await get_tree().create_timer(0.1).timeout
	if not is_inside_tree():
		return
	_show_tab("residents")
	if _message:
		_message.text = str(consequence.get("text", ""))


func _on_revise() -> void:
	if MimicSystem.revise():
		Audio.play_ui_preset("back")
		_show_tab("residents")
		if _message:
			_message.text = Loc.t("evidence.insufficient")


# ---------------------------------------------------------------------------
# Conclusions
# ---------------------------------------------------------------------------

func _build_conclusions() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)

	var all_conclusions := EvidenceManager.conclusions()
	var collected := EvidenceManager.collected_conclusions()
	column.add_child(UITheme.label(
		"%d / %d" % [collected.size(), all_conclusions.size()], 11, UITheme.MUTED_DIM))

	if collected.is_empty():
		column.add_child(UITheme.label(Loc.t("evidence.none"), 15, UITheme.MUTED))
		column.add_child(UITheme.label(Loc.t("evidence.pick_two"), 13, UITheme.MUTED_DIM))
		return

	for conclusion: Dictionary in collected:
		var block := VBoxContainer.new()
		block.add_theme_constant_override("separation", 4)
		column.add_child(block)
		block.add_child(UITheme.label(Loc.resolve(conclusion.get("title", ""), "").to_upper(), 20, UITheme.BONE_BRIGHT, UITheme.serif()))
		var body := UITheme.label(Loc.resolve(conclusion.get("body", ""), ""), 15, UITheme.BONE)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(body)
		if bool(conclusion.get("contradiction", false)):
			block.add_child(UITheme.label(Loc.t("evidence.contradiction").to_upper(), 10, UITheme.CRIMSON))
		block.add_child(UITheme.hairline(Color(0.3, 0.28, 0.26, 0.18), 1))


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func _close() -> void:
	if _closed:
		return
	_closed = true
	Audio.play_ui_preset("back")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.16)
	await tween.finished
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
