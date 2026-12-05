extends Control

## Game controller. Owns the session: room presentation, narrative flow,
## overlays (phone, journal, item inspection, pause), checkpoints and endings.

const ROOMS_PATH := "res://data/rooms/rooms.json"
const ITEMS_PATH := "res://data/items/items.json"
const PHONE_DATA_PATH := "res://data/narrative/phone.json"
const PAUSE_SCENE := preload("res://scenes/game/pause_menu.tscn")
const PHONE_SCENE := preload("res://scenes/game/phone_overlay.tscn")
const JOURNAL_SCENE := preload("res://scenes/game/journal_overlay.tscn")
const ITEM_SCENE := preload("res://scenes/game/item_inspector.tscn")
const TASKS_OVERLAY := preload("res://scripts/game/tasks_overlay.gd")
const CCTV_OVERLAY := preload("res://scripts/game/cctv_overlay.gd")
const EVIDENCE_OVERLAY := preload("res://scripts/game/evidence_overlay.gd")
const PUZZLE_OVERLAY := preload("res://scripts/game/puzzle_overlay.gd")
const SEQUENCE_OVERLAY := preload("res://scripts/game/sequence_overlay.gd")
const MEMORY_OVERLAY := preload("res://scripts/game/memory_overlay.gd")
const LISTEN_OVERLAY := preload("res://scripts/game/listen_overlay.gd")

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
var _phone: Control
var _journal: Control
var _inspector: Control
var _tasks: Control
var _cctv: Control
var _evidence: Control
var _puzzle: Control
var _sequence: Control
var _memory: Control
var _listen: Control
var _presence_flash: ColorRect
var _dark_time: float = 0.0
var _ignore_timer: Timer
var _last_encounter: float = -100.0
var _navigating: bool = false
var _ending_started: bool = false
var _auto_timer: Timer
var _whisper_timer: Timer
var _headless: bool = false
var _flashlight: bool = false
var _subtitle: Label
var _subtitle_rule: ColorRect
var _narration_tools: HBoxContainer


func _ready() -> void:
	theme = UITheme.theme()
	_headless = DisplayServer.get_name() == "headless"
	_load_data()
	_build_fx()
	_connect_signals()
	hud.set_inventory(GameState.inventory, _items)
	Audio.stop_music(0.8)
	Audio.play_ambience("res://assets/audio/ambience/room_drone.wav", 2.0)
	call_deferred("_begin")


func _begin() -> void:
	# Episodes carry their own narration script; loading it here means a save
	# restores the same narrator book.
	if Episodes.has_episode(GameState.chapter_id):
		Narrator.load_episode(GameState.chapter_id)
	if GameState.chapter_id == "folk_01":
		FolkDirector.configure("folk_01")
		FolkDirector.restore(GameState.folk_state)
	if not GameState.narration_state.is_empty():
		Narrator.restore(GameState.narration_state)
	if GameState.node_id.is_empty():
		# Only the archived campaign is reset from an empty inventory. Anthology
		# chapters start with no items on purpose.
		if GameState.inventory.is_empty() and GameState.chapter_id == GameState.START_CHAPTER:
			GameState.reset_new_game()
		var chapter: Dictionary = Narrative.get_chapter(GameState.chapter_id)
		var start_room := str(chapter.get("start_room", GameState.room_id))
		if not _rooms.has(start_room) or not _allowed_room(start_room):
			start_room = GameState.room_id if _rooms.has(GameState.room_id) else "bedroom"
		_display_room(start_room)
		if not _headless:
			var subtitle := ""
			if chapter.has("subtitle_key"):
				subtitle = Loc.t(str(chapter["subtitle_key"]))
			await Router.chapter_card(Narrative.get_chapter_title(GameState.chapter_id), subtitle, 1.7)
		if not is_inside_tree():
			return
		if not Narrative.start_chapter(GameState.chapter_id):
			push_error("GameController: failed to start chapter '%s'" % GameState.chapter_id)
	else:
		_display_room(GameState.room_id)
		if not Narrative.resume_from_state():
			push_error("GameController: failed to resume session")
	hud.set_clock(GameState.clock)
	_restart_whisper_timer()
	if _is_caretaker_chapter():
		_begin_shift()


func _exit_tree() -> void:
	get_tree().paused = false
	Narrator.cancel_for_scene()


# ---------------------------------------------------------------------------
# Setup
# ---------------------------------------------------------------------------

func _load_data() -> void:
	var rooms_data: Variant = DataLoader.read_json(ROOMS_PATH)
	if typeof(rooms_data) == TYPE_DICTIONARY:
		var rooms: Variant = (rooms_data as Dictionary).get("rooms", {})
		if typeof(rooms) == TYPE_DICTIONARY:
			_rooms = rooms
	if _rooms.is_empty():
		push_error("GameController: no rooms loaded")
	var items_data: Variant = DataLoader.read_json(ITEMS_PATH)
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

	_subtitle_rule = ColorRect.new()
	_subtitle_rule.name = "NarrationRule"
	_subtitle_rule.color = Color(0.72, 0.20, 0.23, 0.55)
	_subtitle_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_rule.custom_minimum_size = Vector2(74, 2)
	_subtitle_rule.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitle_rule.offset_left = -37
	_subtitle_rule.offset_right = 37
	# Kept above the dialogue panel, which occupies the bottom band.
	_subtitle_rule.offset_top = -322
	_subtitle_rule.offset_bottom = -320
	_subtitle_rule.visible = false
	add_child(_subtitle_rule)

	_subtitle = Label.new()
	_subtitle.name = "NarrationSubtitle"
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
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

	_presence_flash = ColorRect.new()
	_presence_flash.name = "PresenceEdge"
	_presence_flash.color = Color(0.10, 0.02, 0.015, 0.0)
	_presence_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_presence_flash.custom_minimum_size = Vector2(130, 0)
	_presence_flash.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_presence_flash.offset_right = 130
	add_child(_presence_flash)

	_whisper_timer = Timer.new()
	_whisper_timer.one_shot = true
	add_child(_whisper_timer)
	_whisper_timer.timeout.connect(_on_whisper_timer)


func _connect_signals() -> void:
	EvidenceManager.evidence_collected.connect(_on_evidence_collected)
	Narrative.node_entered.connect(_on_node_entered)
	Narrative.conversation_closed.connect(_close_dialogue)
	Narrative.ending_reached.connect(_on_ending_reached)
	Narrative.checkpoint_requested.connect(_on_checkpoint)
	Narrative.room_change_requested.connect(_on_room_change_requested)
	GameState.sanity_changed.connect(_on_sanity_changed)
	GameState.inventory_changed.connect(_on_inventory_changed)
	GameState.journal_changed.connect(_on_journal_changed)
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
	FolkDirector.event_fired.connect(_on_folk_event)
	FolkDirector.presence_cued.connect(_on_presence_cued)
	FolkDirector.variant_changed.connect(_on_variant_changed)
	FolkDirector.tension_changed.connect(_on_tension_changed)
	FolkDirector.silence_started.connect(_on_folk_silence)
	hud.tasks_pressed.connect(_open_tasks)
	hud.cctv_pressed.connect(_open_cctv)
	hud.evidence_pressed.connect(_open_evidence)
	hud.flashlight_pressed.connect(_toggle_flashlight)
	room_view.entity_clicked.connect(_on_entity_clicked)
	HorrorDirector.encounter_triggered.connect(_on_encounter)
	HorrorDirector.world_event.connect(_on_world_event)
	EntityController.appeared.connect(_on_entity_appeared)
	EntityController.withdrew.connect(_on_entity_withdrew)
	ShiftTasks.task_completed.connect(_on_task_completed)
	CCTVSystem.anomaly_logged.connect(_on_cctv_anomaly)


# ---------------------------------------------------------------------------
# Rooms
# ---------------------------------------------------------------------------

func _display_room(room_id: String) -> void:
	var data: Dictionary = _rooms.get(room_id, {})
	if GameState.visited_rooms.has(room_id):
		EntityController.record("room_revisit")
	if data.is_empty():
		push_error("GameController: unknown room '%s'" % room_id)
		if room_id != "bedroom" and _rooms.has("bedroom"):
			_display_room("bedroom")
		return
	_current_room = room_id
	GameState.mark_room(room_id)
	room_view.clear_variant()
	room_view.show_room(room_id, data)
	var ambience := str(data.get("ambience", ""))
	if not ambience.is_empty():
		Audio.play_ambience(ambience, 2.5)
	var room_name := Loc.t(str(data.get("name_key", "room." + room_id)))
	hud.set_header(Loc.t("game.chapter") + " · " + Narrative.get_chapter_title(GameState.chapter_id), room_name)
	hud.set_exits(_allowed_exits(data.get("exits", [])), _room_titles())
	hud.set_inventory(GameState.inventory, _items)
	hud.set_clock(GameState.clock)
	hud.set_bottom_visible(not dialogue.visible)
	var shift := _is_caretaker_chapter()
	hud.set_shift_visible(shift)
	if shift:
		_flashlight = GameState.flashlight_on
		room_view.set_flashlight(_flashlight)
		hud.set_flashlight_state(_flashlight)
		hud.set_task_progress(ShiftTasks.required_completed_count(), ShiftTasks.required_total())
		var state := EnvironmentController.room_state(room_id)
		room_view.apply_environment(state)
		if EntityController.is_active() and EntityController.active_room() == room_id:
			room_view.show_entity(EntityController.guise_name(), EntityController.active_node())
	_apply_sanity()
	if FolkDirector.is_configured():
		FolkDirector.enter_room(room_id)
		room_view.apply_tension(FolkDirector.tension_config())


func _is_caretaker_chapter() -> bool:
	var chapter := Narrative.get_chapter(GameState.chapter_id)
	return bool(chapter.get("caretaker", false))


## Chapters declare which rooms belong to them. The building is bigger than any
## one shift, and a Chapter 3 caretaker must not wander into Chapter 5's wing.
func _allowed_room(room_id: String) -> bool:
	var chapter := Narrative.get_chapter(GameState.chapter_id)
	var allowed: Variant = chapter.get("rooms", [])
	if typeof(allowed) != TYPE_ARRAY or (allowed as Array).is_empty():
		return true
	return (allowed as Array).has(room_id)


func _allowed_exits(exits: Variant) -> Array:
	var out: Array = []
	if typeof(exits) != TYPE_ARRAY:
		return out
	for entry: Variant in exits:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		if _allowed_room(str((entry as Dictionary).get("room", ""))):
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
	if not _allowed_room(room_id):
		hud.show_ambient(Loc.t("interaction.locked"))
		return
	_navigating = true
	hud.hide_hover()
	Audio.play_sfx("res://assets/audio/sfx/footsteps.wav", -17.0, 0.04, false)
	var tween := create_tween()
	tween.tween_property(_fade_rect, "color:a", 1.0, 0.28)
	await tween.finished
	if _current_room == "bedroom":
		GameState.set_flag("bedroom_left_once", true)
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
	HorrorDirector.set_context("dialogue")
	room_view.hide_entity()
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
		call_deferred("_force_dissolution")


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
	HorrorDirector.set_context("exploration")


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
	var kind := str(action.get("type", ""))
	match kind:
		"inspect":
			var node_id := str(action.get("node", ""))
			FolkDirector.record_inspect(str(action.get("hotspot_id", "")))
			# A physical mechanism in front of the text. If one is authored and
			# not yet solved, the object is worked first; the narrative still
			# follows either way so a puzzle can never bury the story.
			if action.has("puzzle") and not PuzzleEngine.is_solved(str(action["puzzle"])):
				_open_puzzle(str(action["puzzle"]), node_id)
				return
			if action.has("sequence") and not HorrorSequences.completed(str(action["sequence"])):
				_open_sequence(str(action["sequence"]), node_id)
				return
			if Narrative.has_story_node(node_id):
				Narrative.enter_node(node_id)
			else:
				push_error("GameController: hotspot points at missing node '%s'" % node_id)
				Audio.play_ui_preset("error")
		"puzzle":
			_open_puzzle(str(action.get("puzzle", "")), str(action.get("node", "")))
		"sequence":
			_open_sequence(str(action.get("sequence", "")), str(action.get("node", "")))
		"go":
			_navigate(str(action.get("room", "")), str(action.get("set_flag", "")))
		"phone":
			_open_phone()
		"cctv":
			_open_cctv()
		"tasks":
			_open_tasks()
		"evidence":
			_open_evidence()
		"flashlight":
			_toggle_flashlight()
		"light":
			_toggle_room_light()
		"curtain":
			_toggle_curtain()
		"door":
			_toggle_door()
		"mirror":
			_inspect_mirror()
		"panel":
			_toggle_power()
		"call":
			_hallucinated_call()
		"window":
			_toggle_folk_window()
		"lantern":
			_toggle_folk_lantern()
		"memory":
			_open_memory(str(action.get("memory", "")))
		"listen":
			_open_listen()
		"use":
			_use_on_hotspot(action)
		_:
			push_warning("GameController: unknown action '%s'" % kind)


# ---------------------------------------------------------------------------
# Environmental interactions
# ---------------------------------------------------------------------------

func _toggle_flashlight() -> void:
	if not _is_caretaker_chapter():
		return
	_flashlight = not _flashlight
	GameState.flashlight_on = _flashlight
	room_view.set_flashlight(_flashlight)
	hud.set_flashlight_state(_flashlight)
	Audio.play_sfx("res://assets/audio/sfx/switch.wav", -14.0, 0.0, false)
	hud.show_ambient(Loc.t("interaction.flashlight_on" if _flashlight else "interaction.flashlight_off"))


func _toggle_room_light() -> void:
	var light := float(EnvironmentController.get_value(_current_room, "light", 1.0))
	var next := 0.22 if light > 0.5 else 1.0
	EnvironmentController.set_value(_current_room, "light", next)
	EnvironmentController.set_value(_current_room, "emergency", 0.0)
	Audio.play_sfx("res://assets/audio/sfx/switch.wav", -13.0, 0.0, false)
	hud.show_ambient(PsychologicalSystem.distort_ambient(Loc.t("interaction.light_on" if next > 0.5 else "interaction.light_off")))


func _toggle_curtain() -> void:
	var closed := float(EnvironmentController.get_value(_current_room, "curtain", 0.0)) > 0.5
	EnvironmentController.set_value(_current_room, "curtain", 0.0 if closed else 1.0)
	Audio.play_sfx("res://assets/audio/ambience/wind_loop.wav", -20.0, 0.0, false)
	hud.show_ambient(Loc.t("interaction.curtain_open" if closed else "interaction.curtain_close"))


func _toggle_door() -> void:
	var open := float(EnvironmentController.get_value(_current_room, "door_open", 0.0)) > 0.5
	EnvironmentController.set_value(_current_room, "door_open", 0.0 if open else 1.0)
	Audio.play_sfx("res://assets/audio/sfx/door_creak.wav", -12.0, 0.02, false)
	hud.show_ambient(Loc.t("interaction.door_close" if open else "interaction.door_open"))


func _toggle_power() -> void:
	var light := float(EnvironmentController.get_value(_current_room, "light", 1.0))
	var on := light < 0.3
	EnvironmentController.set_value(_current_room, "light", 0.85 if on else 0.08)
	EnvironmentController.set_value(_current_room, "emergency", 0.0 if on else 1.0)
	Audio.play_sfx("res://assets/audio/sfx/switch.wav", -11.0, 0.0, false)
	hud.show_ambient(Loc.t("interaction.power_on" if on else "interaction.power_off"))


func _inspect_mirror() -> void:
	var observation := PsychologicalSystem.false_observation(Loc.t("interaction.mirror_clean"))
	hud.show_ambient(str(observation.get("text", "")))
	Audio.play_sfx("res://assets/audio/sfx/whisper_1.wav", -22.0, 0.05, false)
	if bool(observation.get("hallucinated", false)):
		GameState.set_flag("saw_mirror_double", true)


func _hallucinated_call() -> void:
	var line := PsychologicalSystem.hallucinate("phone")
	Audio.play_sfx("res://assets/audio/sfx/phone_ping.wav", -16.0, 0.0, false)
	hud.show_ambient(str(line.get("text", "")))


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


func _on_room_change_requested(room_id: String) -> void:
	if room_id != _current_room and _rooms.has(room_id):
		_display_room(room_id)


func _on_exit_selected(room_id: String) -> void:
	_navigate(room_id)


func _force_dissolution() -> void:
	var view := Narrative.get_view()
	if bool(view.get("is_ending", false)):
		return
	if Narrative.has_story_node("ending_dissolution"):
		Narrative.enter_node("ending_dissolution")
	else:
		push_warning("GameController: no dissolution ending node found")


func _on_ending_reached(_ending: Dictionary) -> void:
	if _ending_started:
		return
	_ending_started = true
	FolkDirector.finish()
	Audio.stop_ambience(1.2)
	await get_tree().create_timer(0.9).timeout
	Router.goto_ending(1.1)


# ---------------------------------------------------------------------------
# State reactions
# ---------------------------------------------------------------------------

func _on_sanity_changed(_value: float) -> void:
	_apply_sanity()


func _on_clock_changed(value: String) -> void:
	var shown := value
	if _is_caretaker_chapter():
		shown = PsychologicalSystem.fake_clock(value)
	hud.set_clock(shown)


func _on_inventory_changed(_changed_items: Array) -> void:
	hud.set_inventory(GameState.inventory, _items)


func _on_journal_changed(_entries: Array) -> void:
	if _journal and is_instance_valid(_journal):
		_journal.queue_free()
		_journal = null


func _apply_sanity() -> void:
	var ratio := GameState.sanity_ratio()
	room_view.set_sanity(ratio)
	dialogue.set_sanity(ratio)
	if _crt:
		var material := _crt.material as ShaderMaterial
		if material:
			material.set_shader_parameter("sanity", ratio)
			material.set_shader_parameter("scanline_strength", 0.045 + (1.0 - ratio) * 0.05)
			material.set_shader_parameter("grain_strength", 0.03 + (1.0 - ratio) * 0.03)
			material.set_shader_parameter("flicker_strength",
				0.0 if bool(Settings.get_value("reduce_motion")) else 0.012 + (1.0 - ratio) * 0.02)


func _on_settings_applied() -> void:
	_apply_sanity()
	room_view.set_hotspot_visibility(bool(Settings.get_value("show_hotspots")))


func _on_language_changed(_lang: String) -> void:
	hud.refresh_language()
	room_view.refresh_labels()
	dialogue.refresh_language()
	if _rooms.has(_current_room):
		var room_name := Loc.t(str(_rooms[_current_room].get("name_key", "room." + _current_room)))
		hud.set_header(Loc.t("game.chapter") + " · " + Narrative.get_chapter_title(GameState.chapter_id), room_name)
		hud.set_exits(_rooms[_current_room].get("exits", []), _room_titles())
	if _pause and is_instance_valid(_pause):
		_pause.queue_free()
		_pause = null
		get_tree().paused = false


func _on_checkpoint() -> void:
	SaveManager.checkpoint()
	hud.show_toast(Loc.t("sys.autosave"))


func _on_hover_label(text: String, active: bool) -> void:
	if active:
		hud.show_hover(text)
	else:
		hud.hide_hover()


func _begin_shift() -> void:
	if GameState.run_seed == 0 or GameState.director_state.is_empty():
		HorrorDirector.start_shift()
		ShiftTasks.start_shift()
		EntityController.reset()
		EnvironmentController.reset()
		PsychologicalSystem.reset()
	else:
		HorrorDirector.resume_shift()
		if GameState.task_state.is_empty():
			ShiftTasks.start_shift()
	HorrorDirector.set_context("exploration")
	hud.set_task_progress(ShiftTasks.required_completed_count(), ShiftTasks.required_total())


func _on_encounter(encounter: Dictionary) -> void:
	_last_encounter = Time.get_ticks_msec() / 1000.0
	var sfx := str(encounter.get("sfx", ""))
	if not sfx.is_empty():
		Narrative.play_alias(sfx, -8.0)
	var caption := Loc.resolve(encounter.get("caption", ""), "")
	if not caption.is_empty():
		hud.show_ambient(PsychologicalSystem.distort_ambient(caption))
	if _rooms.has(_current_room):
		room_view.apply_environment(EnvironmentController.room_state(_current_room))
	if EntityController.is_active() and EntityController.active_room() == _current_room:
		room_view.show_entity(EntityController.guise_name(), EntityController.active_node())


func _on_entity_appeared(_guise: Dictionary, room_id: String, node_id: String) -> void:
	if room_id != _current_room or node_id.is_empty():
		return
	room_view.show_entity(EntityController.guise_name(), node_id)
	Audio.play_sfx("res://assets/audio/ambience/entity_breath.wav", -15.0, 0.05, false)
	# Looking away from a manifestation is a choice the entity remembers.
	if _ignore_timer == null:
		_ignore_timer = Timer.new()
		_ignore_timer.one_shot = true
		_ignore_timer.wait_time = 9.0
		add_child(_ignore_timer)
		_ignore_timer.timeout.connect(func() -> void:
			if EntityController.is_active():
				EntityController.record("ignored")
		)
	_ignore_timer.start()


func _on_entity_withdrew() -> void:
	room_view.hide_entity()


func _on_entity_clicked(node_id: String) -> void:
	# Looking directly at the thing is the only reliable way to make it leave.
	if _ignore_timer:
		_ignore_timer.stop()
	PsychologicalSystem.anchor(10.0)
	if Narrative.has_story_node(node_id):
		Narrative.enter_node(node_id)


func _on_world_event(_event_id: String, consequence: Dictionary) -> void:
	if consequence.has("cctv"):
		hud.show_toast(Loc.t("cctv.signal_changed"))
	if _rooms.has(_current_room):
		room_view.apply_environment(EnvironmentController.room_state(_current_room))
	if EntityController.is_active() and EntityController.active_room() == _current_room:
		room_view.show_entity(EntityController.guise_name(), EntityController.active_node())


func _on_evidence_collected(_entry: Dictionary) -> void:
	EntityController.record("evidence")


func _on_task_completed(task: Dictionary) -> void:
	EntityController.record("duty")
	var title := Loc.resolve(task.get("title", ""), "")
	hud.show_toast(Loc.t("tasks.completed") % title)
	hud.set_task_progress(ShiftTasks.required_completed_count(), ShiftTasks.required_total())
	Audio.play_sfx("res://assets/audio/sfx/task_chime.wav", -14.0, 0.0, false)
	SaveManager.checkpoint()


func _on_cctv_anomaly(_camera_id: String, note: String) -> void:
	hud.show_toast(Loc.t("cctv.logged"))
	if not note.is_empty():
		hud.show_ambient(note)


func _restart_whisper_timer() -> void:
	if _whisper_timer == null:
		return
	var ratio := GameState.sanity_ratio()
	_whisper_timer.wait_time = randf_range(16.0, 34.0) * (0.45 + ratio * 0.55)
	_whisper_timer.start()


func _on_whisper_timer() -> void:
	var ratio := GameState.sanity_ratio()
	if ratio < 0.75 and not _headless:
		var sounds := ["whisper_1", "whisper_2", "whisper_3"]
		var pick: String = str(sounds[randi() % sounds.size()])
		Audio.play_sfx("res://assets/audio/sfx/%s.wav" % pick, -20.0 + (1.0 - ratio) * 4.0, 0.08, false)
	_restart_whisper_timer()


# ---------------------------------------------------------------------------
# Signature interactions
# ---------------------------------------------------------------------------

func _toggle_folk_window() -> void:
	var open := float(EnvironmentController.get_value(_current_room, "window", 0.0)) > 0.5
	EnvironmentController.set_value(_current_room, "window", 0.0 if open else 1.0)
	Audio.play_sfx("res://assets/audio/ambience/wind_loop.wav", -20.0, 0.0, false)
	hud.show_ambient(Loc.t("interaction.window_close" if open else "interaction.window_open"))
	Narrator.say("shk_n_window", 12)
	if _rooms.has(_current_room):
		room_view.apply_environment(EnvironmentController.room_state(_current_room))


func _toggle_folk_lantern() -> void:
	var light := float(EnvironmentController.get_value(_current_room, "light", 1.0))
	var next := 0.42 if light > 0.5 else 0.95
	EnvironmentController.set_value(_current_room, "light", next)
	EnvironmentController.set_value(_current_room, "lantern", 1.0 if next > 0.5 else 0.0)
	Audio.play_sfx("res://assets/audio/sfx/switch.wav", -15.0, 0.0, false)
	hud.show_ambient(Loc.t("interaction.lantern_on" if next > 0.5 else "interaction.lantern_off"))
	Narrator.say("shk_n_lantern", 12)
	if _rooms.has(_current_room):
		room_view.apply_environment(EnvironmentController.room_state(_current_room))


func _open_memory(memory_id: String) -> void:
	if memory_id.is_empty() or (_memory and is_instance_valid(_memory)):
		return
	var data := FolkDirector.get_memory(memory_id)
	if data.is_empty():
		Audio.play_ui_preset("error")
		return
	_memory = MEMORY_OVERLAY.new()
	_memory.configure(memory_id, data)
	overlay_layer.add_child(_memory)
	UIKit.fill(_memory)
	_memory.clue_found.connect(func(id: String, _flag: String) -> void:
		FolkDirector.notify_memory(id)
		SaveManager.checkpoint()
	)
	_memory.closed.connect(func() -> void:
		_memory = null
	)


func _open_listen() -> void:
	if _listen and is_instance_valid(_listen):
		return
	var data := FolkDirector.listen_data()
	if data.is_empty():
		Audio.play_ui_preset("error")
		return
	_listen = LISTEN_OVERLAY.new()
	_listen.configure(data)
	overlay_layer.add_child(_listen)
	UIKit.fill(_listen)
	_listen.solved_trial.connect(func(_flag: String) -> void:
		FolkDirector.notify_listen()
		SaveManager.checkpoint()
	)
	_listen.closed.connect(func() -> void:
		_listen = null
	)


func _on_folk_event(_rule_id: String, _line_id: String) -> void:
	pass


func _on_folk_silence(_seconds: float) -> void:
	# Deliberate silence: no subtitle, no stinger, no explanation.
	pass


func _on_presence_cued(_cue_id: String, caption: String, side: int) -> void:
	if not caption.is_empty():
		hud.show_ambient(caption)
	if bool(Settings.get_value("reduce_flashing")) or bool(Settings.get_value("reduce_startle")):
		return
	if _presence_flash == null:
		return
	_presence_flash.color.a = 0.0
	if side >= 0:
		_presence_flash.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		_presence_flash.offset_left = -130.0
		_presence_flash.offset_right = 0.0
	else:
		_presence_flash.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		_presence_flash.offset_right = 130.0
	var tween := create_tween()
	tween.tween_property(_presence_flash, "color:a", 0.20 if side != 0 else 0.10, 0.18)
	tween.tween_property(_presence_flash, "color:a", 0.0, 0.8)


func _on_variant_changed(room_id: String, variant: Dictionary) -> void:
	if room_id == _current_room:
		room_view.apply_variant(variant)


func _on_tension_changed(_state: String, config: Dictionary) -> void:
	room_view.apply_tension(config)


# ---------------------------------------------------------------------------
# Overlays
# ---------------------------------------------------------------------------

func _open_phone() -> void:
	if _phone and is_instance_valid(_phone):
		return
	var data: Variant = DataLoader.read_json(PHONE_DATA_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		Audio.play_ui_preset("error")
		return
	var stages: Variant = (data as Dictionary).get("stages", {})
	if typeof(stages) != TYPE_DICTIONARY:
		return
	var stage_id := "repeat" if GameState.has_flag("read_message") else "first"
	var stage: Variant = (stages as Dictionary).get(stage_id, {})
	if typeof(stage) != TYPE_DICTIONARY:
		return
	var stage_map: Dictionary = stages
	_phone = PHONE_SCENE.instantiate()
	_phone.configure(stage)
	_phone.attach_stages(stage_map)
	overlay_layer.add_child(_phone)
	_phone.closed.connect(_on_phone_closed)
	_phone.node_requested.connect(_on_phone_node_requested)
	Audio.play_sfx("res://assets/audio/sfx/phone_vibrate.wav", -12.0, 0.0, false)


func _on_phone_closed(exit_node: String) -> void:
	_phone = null
	if not exit_node.is_empty() and Narrative.has_story_node(exit_node):
		Narrative.enter_node(exit_node)


func _on_phone_node_requested(node_id: String) -> void:
	_phone = null
	if not node_id.is_empty() and Narrative.has_story_node(node_id):
		Narrative.enter_node(node_id)


func _open_journal() -> void:
	if _journal and is_instance_valid(_journal):
		return
	_journal = JOURNAL_SCENE.instantiate()
	_journal.configure(GameState.journal)
	overlay_layer.add_child(_journal)
	HorrorDirector.set_context("task")
	_journal.closed.connect(func() -> void:
		_journal = null
		if not get_tree().paused:
			HorrorDirector.set_context("exploration")
	)


func _open_tasks() -> void:
	if _tasks and is_instance_valid(_tasks):
		return
	_tasks = TASKS_OVERLAY.new()
	_tasks.configure(ShiftTasks.all_tasks(), ShiftTasks.completed())
	overlay_layer.add_child(_tasks)
	# Overlays are built in code, so they arrive without a size. Without this the
	# whole panel lays out against a zero-sized rect in the corner.
	UIKit.fill(_tasks)
	HorrorDirector.set_context("task")
	_tasks.closed.connect(func() -> void:
		_tasks = null
		HorrorDirector.set_context("exploration")
	)


func _open_evidence() -> void:
	if _evidence and is_instance_valid(_evidence):
		return
	_evidence = EVIDENCE_OVERLAY.new()
	_evidence.configure(EvidenceManager.collected_entries())
	overlay_layer.add_child(_evidence)
	UIKit.fill(_evidence)
	HorrorDirector.set_context("task")
	_evidence.closed.connect(func() -> void:
		_evidence = null
		HorrorDirector.set_context("exploration")
	)


## Puzzles and sequences live in the same overlay layer as the phone and the
## board, and both hand the story back when they close.
func _open_puzzle(puzzle_id: String, node_id: String = "") -> void:
	if puzzle_id.is_empty() or not PuzzleEngine.has_puzzle(puzzle_id):
		Audio.play_ui_preset("error")
		return
	if _puzzle and is_instance_valid(_puzzle):
		return
	var entry: Dictionary = PuzzleEngine.get_puzzle(puzzle_id)
	PuzzleEngine.mark_opened(puzzle_id)
	_puzzle = PUZZLE_OVERLAY.new()
	_puzzle.configure(puzzle_id)
	overlay_layer.add_child(_puzzle)
	UIKit.fill(_puzzle)
	HorrorDirector.set_context("task")
	_puzzle.solved.connect(func(id: String, _reward: Dictionary) -> void:
		var title := Loc.resolve(PuzzleEngine.get_puzzle(id).get("title", ""), id)
		hud.show_toast(Loc.t("sys.puzzle_solved") % title)
		Audio.play_sfx("res://assets/audio/sfx/task_chime.wav", -13.0, 0.0, false)
		FolkDirector.notify_puzzle_solved(id)
		if _rooms.has(_current_room):
			room_view.apply_environment(EnvironmentController.room_state(_current_room))
	)
	_puzzle.closed.connect(func() -> void:
		_puzzle = null
		HorrorDirector.set_context("exploration")
		if not node_id.is_empty() and Narrative.has_story_node(node_id):
			Narrative.enter_node(node_id)
	)
	Audio.play_sfx(str(entry.get("sfx", "res://assets/audio/sfx/door_creak.wav")), -20.0, 0.0, false)


func _open_sequence(sequence_id: String, node_id: String = "") -> void:
	if sequence_id.is_empty() or HorrorSequences.get_sequence(sequence_id).is_empty():
		Audio.play_ui_preset("error")
		return
	if _sequence and is_instance_valid(_sequence):
		return
	if not HorrorSequences.start(sequence_id):
		if not node_id.is_empty() and Narrative.has_story_node(node_id):
			Narrative.enter_node(node_id)
		return
	_sequence = SEQUENCE_OVERLAY.new()
	_sequence.configure(sequence_id)
	overlay_layer.add_child(_sequence)
	UIKit.fill(_sequence)
	HorrorDirector.set_context("task")
	EntityController.record("observed")
	_sequence.closed.connect(func() -> void:
		_sequence = null
		HorrorDirector.set_context("exploration")
		if not node_id.is_empty() and Narrative.has_story_node(node_id):
			Narrative.enter_node(node_id)
	)
	Audio.stop_ambience(0.6)


func _open_cctv() -> void:
	if _cctv and is_instance_valid(_cctv):
		return
	EntityController.record("cctv")
	_cctv = CCTV_OVERLAY.new()
	overlay_layer.add_child(_cctv)
	UIKit.fill(_cctv)
	HorrorDirector.set_context("cctv")
	_cctv.closed.connect(func() -> void:
		_cctv = null
		HorrorDirector.set_context("exploration")
	)


func _open_item(item_id: String) -> void:
	var data: Dictionary = _items.get(item_id, {})
	if data.is_empty():
		return
	if bool(data.get("open_phone", false)):
		_open_phone()
		return
	if _inspector and is_instance_valid(_inspector):
		return
	_inspector = ITEM_SCENE.instantiate()
	_inspector.configure(item_id, data)
	overlay_layer.add_child(_inspector)
	_inspector.closed.connect(func() -> void:
		_inspector = null
	)


func _on_narration_started(_line_id: String, text: String, _language: String) -> void:
	GameState.narration_state = Narrator.snapshot()
	if _subtitle == null or not bool(Settings.get_value("subtitles")):
		return
	_subtitle.text = text
	_subtitle.visible = not text.strip_edges().is_empty()
	_subtitle_rule.visible = _subtitle.visible
	if _narration_tools:
		for button: Node in _narration_tools.get_children():
			(button as Button).text = Loc.t(str(button.get_meta("loc_key", ""))).to_upper()
		_narration_tools.visible = _subtitle.visible
	_subtitle.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_subtitle, "modulate:a", 1.0, 0.4)


func _on_narration_finished(_line_id: String) -> void:
	GameState.narration_state = Narrator.snapshot()
	if _subtitle == null:
		return
	var tween := create_tween()
	tween.tween_property(_subtitle, "modulate:a", 0.0, 0.45)
	tween.tween_callback(func() -> void:
		if _subtitle != null:
			_subtitle.visible = false
			_subtitle_rule.visible = false
		if _narration_tools != null:
			_narration_tools.visible = false
	)


func _open_pause() -> void:
	if _pause and is_instance_valid(_pause):
		return
	Narrator.pause()
	if _phone and is_instance_valid(_phone):
		return
	_pause = PAUSE_SCENE.instantiate()
	overlay_layer.add_child(_pause)
	_pause.resumed.connect(_close_pause)
	_pause.save_requested.connect(_on_pause_save)
	_pause.menu_requested.connect(_on_pause_menu)
	_pause.quit_requested.connect(func() -> void: get_tree().quit())
	get_tree().paused = true
	hud.hide_hover()


func _close_pause() -> void:
	if _pause and is_instance_valid(_pause):
		_pause.queue_free()
	_pause = null
	get_tree().paused = false
	Narrator.resume()


func _on_pause_save() -> void:
	if SaveManager.save_game():
		hud.show_toast(Loc.t("sys.saved"))
	else:
		hud.show_toast(Loc.t("sys.save_failed"))


func _on_pause_menu() -> void:
	get_tree().paused = false
	if _pause and is_instance_valid(_pause):
		_pause.queue_free()
	_pause = null
	Audio.stop_all(0.7)
	Router.goto_menu(0.8)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event.is_action_pressed("ui_cancel"):
		_open_pause()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if (event as InputEventKey).keycode == KEY_J:
			_open_journal()
			get_viewport().set_input_as_handled()
		elif (event as InputEventKey).keycode == KEY_F:
			_toggle_flashlight()
			get_viewport().set_input_as_handled()
		elif (event as InputEventKey).keycode == KEY_V:
			Narrator.replay_last()
			get_viewport().set_input_as_handled()
		elif (event as InputEventKey).keycode == KEY_X:
			Narrator.skip()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	GameState.playtime += delta
	if FolkDirector.is_configured() and not _headless:
		FolkDirector.tick(delta)
	if _is_caretaker_chapter() and HorrorDirector.is_active():
		_track_darkness(delta)
		HorrorDirector.simulate(delta)
		EntityController.tick(delta)


## The entity learns how long you spend in the dark. Batched to whole seconds so
## the counter stays small in a save file and does not churn every frame.
func _track_darkness(delta: float) -> void:
	if _flashlight or _is_room_lit():
		_dark_time = 0.0
		return
	_dark_time += delta
	if _dark_time >= 1.0:
		EntityController.record("dark", _dark_time)
		_dark_time = 0.0


func _is_room_lit() -> bool:
	if _rooms.is_empty() or not _rooms.has(_current_room):
		return true
	return float(EnvironmentController.get_value(_current_room, "light", 1.0)) > 0.45
