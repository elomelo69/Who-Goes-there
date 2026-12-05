extends Control
## Lok Kotha tale controller.
##
## Owns one folk tale: room presentation, narrative flow, narrator subtitles,
## the ojha's sign ritual, memory/listen overlays, pause, saving and endings.
## There is no apartment state or second playable campaign in this scene.

const PAUSE_SCENE := preload("res://scenes/game/pause_menu.tscn")
const JOURNAL_SCENE := preload("res://scenes/game/journal_overlay.tscn")
const ITEM_SCENE := preload("res://scenes/game/item_inspector.tscn")
const MEMORY_OVERLAY := preload("res://scripts/game/memory_overlay.gd")
const LISTEN_OVERLAY := preload("res://scripts/game/listen_overlay.gd")
const SIGNS_OVERLAY := preload("res://scripts/game/signs_overlay.gd")
const SIGNS_DATA := "res://data/lokkotha/stories/folk_01/signs.json"

@onready var room_view: RoomView = $RoomView
@onready var hud: GameHUD = $Interface/HUD
@onready var dialogue: DialoguePanel = $Interface/Dialogue
@onready var overlay_layer: CanvasLayer = $OverlayLayer
@onready var fx_layer: CanvasLayer = $FX

var _rooms: Dictionary = {}
var _items: Dictionary = {}
var _current_room: String = ""
var _crt: ColorRect
var _fade_rect: ColorRect
var _pause: Control
var _journal: Control
var _inspector: Control
var _memory: Control
var _listen: Control
var _signs: Control
var _left_edge: ColorRect
var _right_edge: ColorRect
var _subtitle: Label
var _subtitle_rule: ColorRect
var _narration_tools: HBoxContainer
var _auto_timer: Timer
var _navigating: bool = false
var _ending_started: bool = false
var _headless: bool = false


func _ready() -> void:
	theme = UITheme.theme()
	_headless = DisplayServer.get_name() == "headless"
	_load_data()
	_build_fx()
	_connect_signals()
	hud.refresh_language()
	hud.set_inventory(GameState.inventory, _items)
	Audio.stop_music(0.8)
	call_deferred("_begin")


func _begin() -> void:
	Narrator.load_episode(GameState.chapter_id)
	FolkDirector.configure(GameState.chapter_id)
	if not GameState.folk_state.is_empty():
		FolkDirector.restore(GameState.folk_state)
	if not GameState.narration_state.is_empty():
		Narrator.restore(GameState.narration_state)
	if GameState.node_id.is_empty():
		if GameState.flags.is_empty():
			GameState.reset_new_game()
		var chapter := Narrative.get_chapter(GameState.chapter_id)
		var start_room := str(chapter.get("start_room", GameState.room_id))
		if not _rooms.has(start_room):
			start_room = GameState.START_ROOM
		_display_room(start_room)
		if not _headless:
			var subtitle := ""
			if chapter.has("subtitle_key"):
				subtitle = Loc.t(str(chapter["subtitle_key"]))
			await Router.chapter_card(Narrative.get_chapter_title(GameState.chapter_id), subtitle, 1.7)
		if not is_inside_tree():
			return
		if not Narrative.start_chapter(GameState.chapter_id):
			push_error("GameController: failed to start tale '%s'" % GameState.chapter_id)
	else:
		_display_room(GameState.room_id)
		if not Narrative.resume_from_state():
			push_error("GameController: failed to resume session")
	hud.set_clock(GameState.clock)
	_apply_sanity()


func _exit_tree() -> void:
	get_tree().paused = false
	Narrator.cancel_for_scene()
	FolkDirector.shutdown()


func _load_data() -> void:
	var chapter := Narrative.get_chapter(GameState.chapter_id)
	var rooms_data: Variant = DataLoader.read_json(str(chapter.get("rooms_file", "")))
	if typeof(rooms_data) != TYPE_DICTIONARY:
		rooms_data = DataLoader.read_json("res://data/lokkotha/stories/folk_01/rooms.json")
	if typeof(rooms_data) == TYPE_DICTIONARY:
		var rooms: Variant = (rooms_data as Dictionary).get("rooms", {})
		if typeof(rooms) == TYPE_DICTIONARY:
			_rooms = rooms
	if _rooms.is_empty():
		push_error("GameController: no rooms loaded")
	var items_data: Variant = DataLoader.read_json("res://data/lokkotha/items.json")
	if typeof(items_data) == TYPE_DICTIONARY:
		var items: Variant = (items_data as Dictionary).get("items", {})
		if typeof(items) == TYPE_DICTIONARY:
			_items = items


func _build_fx() -> void:
	_crt = UIKit.crt()
	fx_layer.add_child(_crt)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "RoomFade"
	_fade_rect.color = Color(0.008, 0.010, 0.012, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.fill(_fade_rect)
	fx_layer.add_child(_fade_rect)

	_left_edge = _presence_edge(true)
	_right_edge = _presence_edge(false)

	_subtitle_rule = ColorRect.new()
	_subtitle_rule.name = "NarrationRule"
	_subtitle_rule.color = Color(0.72, 0.20, 0.23, 0.55)
	_subtitle_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_rule.custom_minimum_size = Vector2(74, 2)
	_subtitle_rule.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitle_rule.offset_left = -37
	_subtitle_rule.offset_right = 37
	_subtitle_rule.offset_top = -322
	_subtitle_rule.offset_bottom = -320
	_subtitle_rule.visible = false
	add_child(_subtitle_rule)

	_subtitle = Label.new()
	_subtitle.name = "NarrationSubtitle"
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle.add_theme_font_override("font", UITheme.serif())
	_subtitle.add_theme_font_size_override("font_size", 19)
	_subtitle.add_theme_color_override("font_color", Color(0.90, 0.87, 0.79))
	_subtitle.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_subtitle.add_theme_constant_override("shadow_offset_x", 1)
	_subtitle.add_theme_constant_override("shadow_offset_y", 2)
	_subtitle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitle.offset_left = -420
	_subtitle.offset_right = 420
	_subtitle.offset_top = -358
	_subtitle.offset_bottom = -276
	_subtitle.visible = false
	add_child(_subtitle)

	_narration_tools = HBoxContainer.new()
	_narration_tools.name = "NarrationTools"
	_narration_tools.add_theme_constant_override("separation", 10)
	_narration_tools.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_narration_tools.offset_left = -190
	_narration_tools.offset_right = 190
	_narration_tools.offset_top = -414
	_narration_tools.offset_bottom = -370
	_narration_tools.visible = false
	add_child(_narration_tools)
	for entry: Array in [["narration.replay", Callable(Narrator, "replay_last")], ["narration.skip", Callable(Narrator, "skip")]]:
		var button := UITheme.button("", 44)
		button.custom_minimum_size = Vector2(170, 44)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(entry[1])
		_narration_tools.add_child(button)
		button.set_meta("loc_key", entry[0])

	_auto_timer = Timer.new()
	_auto_timer.one_shot = true
	add_child(_auto_timer)
	_auto_timer.timeout.connect(_advance)


func _presence_edge(left: bool) -> ColorRect:
	var edge := ColorRect.new()
	edge.name = "PresenceLeft" if left else "PresenceRight"
	edge.color = Color(0.10, 0.02, 0.015, 0.0)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.custom_minimum_size = Vector2(130, 0)
	edge.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE if left else Control.PRESET_RIGHT_WIDE)
	if left:
		edge.offset_right = 130
	else:
		edge.offset_left = -130
	add_child(edge)
	return edge


func _connect_signals() -> void:
	Narrative.node_entered.connect(_on_node_entered)
	Narrative.conversation_closed.connect(_close_dialogue)
	Narrative.ending_reached.connect(_on_ending_reached)
	Narrative.checkpoint_requested.connect(_on_checkpoint)
	Narrative.room_change_requested.connect(_on_room_change_requested)
	GameState.sanity_changed.connect(_on_sanity_changed)
	GameState.inventory_changed.connect(_on_inventory_changed)
	room_view.action_requested.connect(_on_action_requested)
	room_view.hover_label.connect(_on_hover_label)
	room_view.background_pressed.connect(_on_background_pressed)
	hud.journal_pressed.connect(_open_journal)
	hud.menu_pressed.connect(_open_pause)
	hud.exit_selected.connect(_on_exit_selected)
	hud.item_selected.connect(_open_item)
	dialogue.advance_requested.connect(_advance)
	dialogue.choice_selected.connect(_on_choice_selected)
	Settings.applied.connect(_on_settings_applied)
	Loc.language_changed.connect(_on_language_changed)
	GameState.clock_changed.connect(_on_clock_changed)
	Narrator.line_started.connect(_on_narration_started)
	Narrator.line_finished.connect(_on_narration_finished)
	FolkDirector.presence_cued.connect(_on_presence_cued)
	FolkDirector.variant_changed.connect(_on_variant_changed)
	FolkDirector.tension_changed.connect(_on_tension_changed)
	FolkDirector.silence_started.connect(_on_folk_silence)


# ---------------------------------------------------------------------------
# Rooms
# ---------------------------------------------------------------------------

func _display_room(room_id: String) -> void:
	var data: Dictionary = _rooms.get(room_id, {})
	if data.is_empty():
		push_error("GameController: unknown room '%s'" % room_id)
		return
	_current_room = room_id
	GameState.mark_room(room_id)
	room_view.clear_variant()
	room_view.show_room(room_id, data)
	var ambience := str(data.get("ambience", ""))
	if not ambience.is_empty():
		Audio.play_ambience(ambience, 2.5)
	var room_name := Loc.t(str(data.get("name_key", "room." + room_id)))
	hud.set_header(Loc.t("game.tale") + " · " + Narrative.get_chapter_title(GameState.chapter_id), room_name)
	hud.set_exits(_allowed_exits(data.get("exits", [])), _room_titles())
	hud.set_inventory(GameState.inventory, _items)
	hud.set_clock(GameState.clock)
	hud.set_bottom_visible(not dialogue.visible)
	_apply_sanity()
	if FolkDirector.is_configured():
		FolkDirector.enter_room(room_id)
		room_view.apply_tension(FolkDirector.tension_config())


func _allowed_exits(exits: Variant) -> Array:
	var out: Array = []
	if typeof(exits) != TYPE_ARRAY:
		return out
	for entry: Variant in exits:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		if _rooms.has(str((entry as Dictionary).get("room", ""))):
			out.append(entry)
	return out


func _room_titles() -> Dictionary:
	var out: Dictionary = {}
	for room_id: String in _rooms:
		var data: Dictionary = _rooms[room_id]
		out[room_id] = Loc.t(str(data.get("name_key", "room." + room_id)))
	return out


func _enter_room_events(room_id: String) -> void:
	var data: Dictionary = _rooms.get(room_id, {})
	var enter: Variant = data.get("enter", {})
	if typeof(enter) != TYPE_DICTIONARY:
		return
	var enter_data: Dictionary = enter
	var flag_inc := str(enter_data.get("flag_inc", ""))
	if not flag_inc.is_empty():
		GameState.inc_flag(flag_inc, 1)
	var events: Variant = enter_data.get("nodes", [])
	if typeof(events) != TYPE_ARRAY:
		return
	for event: Variant in events:
		if typeof(event) != TYPE_DICTIONARY:
			continue
		var node_id := str((event as Dictionary).get("node", ""))
		if node_id.is_empty() or not Narrative.has_story_node(node_id):
			continue
		var marker := "event_" + node_id
		var once := bool((event as Dictionary).get("once", false))
		if once and GameState.has_flag(marker):
			continue
		if not Narrative.evaluate((event as Dictionary).get("requires", {})):
			continue
		if once:
			GameState.set_flag(marker, true)
		Narrative.enter_node(node_id)
		break


func _navigate(room_id: String, set_flag: String = "") -> void:
	if _navigating or room_id == _current_room or not _rooms.has(room_id):
		return
	_navigating = true
	hud.hide_hover()
	Audio.play_sfx("res://assets/audio/sfx/footsteps.wav", -17.0, 0.04, false)
	var tween := create_tween()
	tween.tween_property(_fade_rect, "color:a", 1.0, 0.28)
	await tween.finished
	if not set_flag.is_empty():
		GameState.set_flag(set_flag, true)
	_display_room(room_id)
	_enter_room_events(room_id)
	await get_tree().create_timer(0.12).timeout
	var tween_in := create_tween()
	tween_in.tween_property(_fade_rect, "color:a", 0.0, 0.42)
	await tween_in.finished
	_navigating = false


# ---------------------------------------------------------------------------
# Narrative
# ---------------------------------------------------------------------------

func _on_node_entered(view: Dictionary) -> void:
	if not is_inside_tree():
		return
	FolkDirector.observe_node(str(view.get("node_id", "")))
	var view_room := str(view.get("room", _current_room))
	if view_room != _current_room and _rooms.has(view_room):
		_display_room(view_room)
	dialogue.set_sanity(GameState.sanity_ratio())
	dialogue.show_view(view)
	hud.set_clock(GameState.clock)
	hud.set_bottom_visible(false)
	hud.hide_hover()
	_apply_sanity()
	if bool(view.get("auto", false)):
		_auto_timer.start(maxf(0.8, float(view.get("auto_delay", 2.4))))
	if GameState.sanity <= 0.0 and not bool(view.get("is_ending", false)):
		GameState.change_sanity(1.0)


func _advance() -> void:
	_auto_timer.stop()
	if dialogue.has_choices():
		return
	if dialogue.is_typing():
		dialogue.skip()
		return
	var moved := Narrative.advance()
	if not moved:
		_close_dialogue()


func _close_dialogue() -> void:
	_auto_timer.stop()
	dialogue.hide_panel()
	hud.set_bottom_visible(true)
	hud.set_inventory(GameState.inventory, _items)


func _on_choice_selected(index: int) -> void:
	_auto_timer.stop()
	if not Narrative.choose(index):
		Audio.play_ui_preset("error")


func _on_background_pressed() -> void:
	if dialogue.visible:
		_advance()


func _on_action_requested(action: Dictionary) -> void:
	if action.is_empty():
		return
	match str(action.get("type", "")):
		"inspect":
			var node_id := str(action.get("node", ""))
			FolkDirector.record_inspect(str(action.get("hotspot_id", "")))
			if Narrative.has_story_node(node_id):
				Narrative.enter_node(node_id)
			else:
				push_error("GameController: hotspot points at missing node '%s'" % node_id)
				Audio.play_ui_preset("error")
		"go":
			_navigate(str(action.get("room", "")), str(action.get("set_flag", "")))
		"window":
			_toggle_window()
		"memory":
			_open_memory(str(action.get("memory", "")))
		"listen":
			_open_listen()
		"signs":
			_open_signs()
		"use":
			_use_on_hotspot(action)
		_:
			push_warning("GameController: unknown action '%s'" % str(action.get("type", "")))


func _use_on_hotspot(action: Dictionary) -> void:
	var item_id := str(action.get("item", ""))
	if not item_id.is_empty() and not GameState.has_item(item_id):
		Audio.play_ui_preset("error")
		hud.show_ambient(Loc.t("interaction.locked"))
		return
	var node_id := str(action.get("node", ""))
	if not node_id.is_empty() and Narrative.has_story_node(node_id):
		Narrative.enter_node(node_id)
		return
	var flag := str(action.get("set_flag", ""))
	if not flag.is_empty():
		GameState.set_flag(flag, true)
	Audio.play_sfx("res://assets/audio/sfx/lock_click.wav", -14.0, 0.0, false)
	hud.show_ambient(Loc.t("interaction.used"))


func _toggle_window() -> void:
	var open := float(EnvironmentController.get_value(_current_room, "window", 0.0)) > 0.5
	EnvironmentController.set_value(_current_room, "window", 0.0 if open else 1.0)
	Audio.play_sfx("res://assets/audio/ambience/wind_loop.wav", -22.0, 0.0, false)
	hud.show_ambient(Loc.t("interaction.window_close" if open else "interaction.window_open"))


func _on_room_change_requested(room_id: String) -> void:
	if room_id != _current_room and _rooms.has(room_id):
		_display_room(room_id)


func _on_exit_selected(room_id: String) -> void:
	_navigate(room_id)


func _on_ending_reached(_ending: Dictionary) -> void:
	if _ending_started:
		return
	_ending_started = true
	FolkDirector.finish()
	SaveManager.persist_profile()
	Narrator.cancel()
	Audio.stop_ambience(1.2)
	await get_tree().create_timer(0.9).timeout
	Router.goto_ending(1.1)


# ---------------------------------------------------------------------------
# State reactions
# ---------------------------------------------------------------------------

func _on_sanity_changed(_value: float) -> void:
	_apply_sanity()


func _apply_sanity() -> void:
	var ratio := GameState.sanity_ratio()
	room_view.set_sanity(ratio)
	dialogue.set_sanity(ratio)


func _on_clock_changed(value: String) -> void:
	hud.set_clock(value)


func _on_inventory_changed(_changed: Array) -> void:
	hud.set_inventory(GameState.inventory, _items)


func _on_settings_applied() -> void:
	room_view.refresh_labels()
	dialogue.refresh_language()
	hud.refresh_language()
	_refresh_narration_tools()


func _on_language_changed(_lang: String) -> void:
	room_view.refresh_labels()
	dialogue.refresh_language()
	hud.refresh_language()
	_refresh_narration_tools()
	if not _current_room.is_empty():
		_display_room(_current_room)


func _refresh_narration_tools() -> void:
	for child in _narration_tools.get_children():
		var key := str(child.get_meta("loc_key", ""))
		if not key.is_empty() and child is Button:
			(child as Button).text = Loc.t(key).to_upper()


func _on_checkpoint() -> void:
	var ok := SaveManager.save_game(SaveManager.AUTO_PATH, true)
	if ok:
		hud.show_toast(Loc.t("sys.autosave"))


func _on_hover_label(text: String, active: bool) -> void:
	if active:
		hud.show_hover(text)
	else:
		hud.hide_hover()


# ---------------------------------------------------------------------------
# Folk systems
# ---------------------------------------------------------------------------

func _clue_count() -> int:
	var count := 0
	for flag_key: String in ["shk_clue_foot", "shk_clue_arm", "shk_clue_mirror"]:
		if GameState.has_flag(flag_key):
			count += 1
	return count


func _open_signs() -> void:
	if GameState.has_flag("shk_signs_done"):
		hud.show_ambient(Loc.t("signs.already"))
		return
	if _clue_count() < 3:
		hud.show_ambient(Loc.t("signs.need_clues") % _clue_count())
		return
	if _signs != null and is_instance_valid(_signs):
		return
	var data: Variant = DataLoader.read_json(SIGNS_DATA)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("GameController: signs data missing")
		return
	_signs = SIGNS_OVERLAY.new()
	_signs.configure(data)
	overlay_layer.add_child(_signs)
	_signs.closed.connect(func() -> void: _signs = null)
	_signs.signs_read.connect(_on_signs_read)


func _on_signs_read() -> void:
	GameState.add_journal(
		"shk_signs",
		Loc.t("journal.shk_signs.title"),
		Loc.t("journal.shk_signs.body")
	)
	Audio.play_sfx("res://assets/audio/sfx/stinger.wav", -18.0, 0.0, false)


func _open_memory(memory_id: String) -> void:
	if memory_id.is_empty() or _memory != null:
		return
	var data := FolkDirector.get_memory(memory_id)
	if data.is_empty():
		push_warning("GameController: unknown memory '%s'" % memory_id)
		return
	_memory = MEMORY_OVERLAY.new()
	_memory.configure(memory_id, data)
	overlay_layer.add_child(_memory)
	_memory.closed.connect(func() -> void:
		_memory = null
		FolkDirector.notify_memory(memory_id)
	)


func _open_listen() -> void:
	if _listen != null:
		return
	var data := FolkDirector.listen_data()
	if data.is_empty():
		return
	_listen = LISTEN_OVERLAY.new()
	_listen.configure(data)
	overlay_layer.add_child(_listen)
	_listen.closed.connect(func() -> void:
		_listen = null
		FolkDirector.notify_listen()
		if GameState.has_flag("shk_listened") and Narrator.has_line("shk_n_listen"):
			Narrator.say("shk_n_listen", 18)
	)


func _on_presence_cued(_cue_id: String, caption: String, side: int) -> void:
	if not caption.is_empty():
		hud.show_ambient(caption)
	var edge := _left_edge if side < 0 else (_right_edge if side > 0 else null)
	if edge == null:
		return
	edge.color.a = 0.22
	var tween := create_tween()
	tween.tween_property(edge, "color:a", 0.0, 1.4)


func _on_variant_changed(room_id: String, variant: Dictionary) -> void:
	if room_id == _current_room:
		room_view.apply_variant(variant)


func _on_tension_changed(_state: String, config: Dictionary) -> void:
	room_view.apply_tension(config)


func _on_folk_silence(_seconds: float) -> void:
	_subtitle.visible = false
	_subtitle_rule.visible = false


# ---------------------------------------------------------------------------
# Narration
# ---------------------------------------------------------------------------

func _on_narration_started(_line_id: String, text: String, _language: String) -> void:
	GameState.narration_state = Narrator.snapshot()
	_subtitle.text = text
	_subtitle.visible = not text.is_empty()
	_subtitle_rule.visible = _subtitle.visible
	_narration_tools.visible = true
	_refresh_narration_tools()


func _on_narration_finished(_line_id: String) -> void:
	GameState.narration_state = Narrator.snapshot()
	var tween := create_tween()
	tween.tween_interval(0.25)
	tween.tween_callback(func() -> void:
		if Narrator.is_playing():
			return
		_subtitle.visible = false
		_subtitle_rule.visible = false
		_narration_tools.visible = false
	)


# ---------------------------------------------------------------------------
# Overlays
# ---------------------------------------------------------------------------

func _open_journal() -> void:
	if _journal != null:
		return
	_journal = JOURNAL_SCENE.instantiate()
	_journal.configure(_journal_entries())
	overlay_layer.add_child(_journal)
	_journal.closed.connect(func() -> void: _journal = null)


func _journal_entries() -> Array:
	var entries: Array = []
	var mapping := [
		["shk_saw_pot", "journal.shk_pot"],
		["shk_clue_foot", "journal.shk_foot"],
		["shk_clue_arm", "journal.shk_arm"],
		["shk_clue_mirror", "journal.shk_mirror"],
		["shk_memory_photo", "journal.shk_photo"],
		["shk_hollow_known", "journal.shk_hollow"],
		["shk_wife_found", "journal.shk_wife"],
		["shk_signs_done", "journal.shk_signs"],
		["shk_listened", "journal.shk_listen"],
	]
	for entry: Array in mapping:
		if GameState.has_flag(str(entry[0])):
			var root_key := str(entry[1])
			entries.append({
				"id": entry[0],
				"title": Loc.t(root_key + ".title"),
				"body": Loc.t(root_key + ".body"),
			})
	return entries


func _open_item(item_id: String) -> void:
	if _inspector != null:
		return
	var data: Dictionary = _items.get(item_id, {})
	if data.is_empty():
		return
	_inspector = ITEM_SCENE.instantiate()
	_inspector.configure(item_id, data)
	overlay_layer.add_child(_inspector)
	_inspector.closed.connect(func() -> void: _inspector = null)


func _open_pause() -> void:
	if _pause != null:
		return
	_pause = PAUSE_SCENE.instantiate()
	overlay_layer.add_child(_pause)
	get_tree().paused = true
	_pause.resumed.connect(_close_pause)
	_pause.save_requested.connect(_on_pause_save)
	_pause.menu_requested.connect(_on_pause_menu)
	_pause.quit_requested.connect(func() -> void: get_tree().quit())


func _close_pause() -> void:
	get_tree().paused = false
	if _pause and is_instance_valid(_pause):
		_pause.queue_free()
	_pause = null


func _on_pause_save() -> void:
	var ok := SaveManager.save_game(SaveManager.SLOT_PATH, false)
	hud.show_toast(Loc.t("pause.saved") if ok else Loc.t("sys.save_failed"))


func _on_pause_menu() -> void:
	var ok := SaveManager.save_game(SaveManager.AUTO_PATH, true)
	if not ok:
		push_warning("GameController: could not autosave before returning to menu")
	get_tree().paused = false
	Narrator.cancel_for_scene()
	Router.goto_menu(0.8)


# ---------------------------------------------------------------------------
# Input / tick
# ---------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _signs or _memory or _listen or _journal or _inspector:
			return
		_open_pause()
	elif event.is_action_pressed("journal"):
		if not dialogue.visible:
			_open_journal()


func _process(delta: float) -> void:
	if _headless:
		return
	if not get_tree().paused:
		GameState.playtime += delta
		FolkDirector.tick(delta)
