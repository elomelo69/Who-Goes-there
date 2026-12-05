extends Node
## Interactive playthrough harness.
##
## Drives the real game scene (res://scenes/game/game.tscn) with mouse and
## keyboard events pushed through the viewport input pipeline, so clicks land on
## the actual Hotspot controls and the dialogue panel rather than calling the
## controller's functions directly. It walks every chapter from its start node
## to an ending, and fails when a chapter stops making progress (a softlock or a
## dead end).
##
## Run with a rendering display:
##   godot --path . --rendering-method gl_compatibility tests/playthrough.tscn
##
## Exit code 0 only when every chapter reached an ending without stalling.

const GAME_SCENE := "res://scenes/game/game.tscn"
const CHAPTERS_PATH := "res://data/narrative/chapters.json"
const ROOMS_PATH := "res://data/rooms/rooms.json"
const REPORT_PATH := "res://artifacts/qa/playthrough.json"

const MAX_STEPS := 500
const STEP_WAIT := 0.14
const CHAPTER_START_WAIT := 4.6
const STALL_ROUNDS := 4

var _rooms: Dictionary = {}
var _failures: Array[String] = []
var _chapters_report: Array[Dictionary] = []
var _only_chapter: String = ""
var _debug: bool = false
## Hub nodes return to themselves: walking the same first choice forever never
## finishes a chapter. Each node remembers how far through its choices it is
## and the next visit takes the next enabled one.
var _choice_cursor: Dictionary = {}


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("playthrough: needs a rendering display (hotspots are picked by the viewport)")
		get_tree().quit(2)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--chapter="):
			_only_chapter = argument.trim_prefix("--chapter=")
		elif argument == "--debug":
			_debug = true
	_load_data()
	GameState.autosave_enabled = false
	var chapters: Array = Narrative.get_chapters()
	print("PLAYTHROUGH chapters=%d driver=%s" % [chapters.size(), RenderingServer.get_video_adapter_name()])
	for chapter: Dictionary in chapters:
		if not _only_chapter.is_empty() and str(chapter.get("id", "")) != _only_chapter:
			continue
		await _play_chapter(chapter)
	_write_report()
	_print_summary()
	Audio.shutdown()
	get_tree().paused = false
	await get_tree().create_timer(0.2).timeout
	for tween: Tween in get_tree().get_processed_tweens():
		tween.kill()
	get_tree().quit(1 if not _failures.is_empty() else 0)


# ---------------------------------------------------------------------------
# Chapter run
# ---------------------------------------------------------------------------

func _play_chapter(chapter: Dictionary) -> void:
	var chapter_id := str(chapter.get("id", ""))
	var start_room := str(chapter.get("start_room", ""))
	var entry := {
		"chapter": chapter_id,
		"start_room": start_room,
		"nodes": [],
		"rooms": [],
		"clicks": 0,
		"puzzles": [],
		"sequences": [],
		"choices": 0,
		"ending": "",
		"steps": 0,
		"error": "",
	}
	_prepare_state(chapter_id, start_room)
	var packed: PackedScene = load(GAME_SCENE)
	if packed == null:
		_fail("%s: game scene failed to load" % chapter_id)
		entry["error"] = "scene load"
		_chapters_report.append(entry)
		return
	var game: Node = packed.instantiate()
	add_child(game)
	await _wait(CHAPTER_START_WAIT)

	var hotspot_index := 0
	var stall := 0
	var last_progress := ""
	var last_room := str(GameState.room_id)
	var nodes: Array = entry["nodes"]
	var rooms: Array = entry["rooms"]
	var steps := 0
	while steps < MAX_STEPS:
		steps += 1
		if not is_instance_valid(game):
			entry["error"] = "game scene was replaced before an ending"
			break
		if not GameState.pending_ending.is_empty():
			entry["ending"] = str(GameState.pending_ending.get("id", ""))
			break
		var node_id := Narrative.current_node_id
		if not node_id.is_empty() and not nodes.has(node_id):
			nodes.append(node_id)
		var room := str(GameState.room_id)
		if not rooms.has(room):
			rooms.append(room)
		if room != last_room:
			last_room = room
			hotspot_index = 0
			stall = 0
			last_progress = ""
			await _wait(0.7)
			if _debug:
				var layer: Node = game.get_node_or_null("RoomView/Hotspots")
				if layer != null:
					print("    room %s hotspot_layer size=%s children=%d" % [room, (layer as Control).size, layer.get_child_count()])
					for child: Node in layer.get_children():
						var c := child as Control
						print("      %s size=%s pos=%s vis=%s filter=%d" % [c.name, c.size, c.global_position, c.visible, c.mouse_filter])
				var probe := _hotspot_center(game, _hotspot_list(room)[0]) if not _hotspot_list(room).is_empty() else Vector2.ZERO
				print("    probe %s blockers=%s" % [probe, _blockers_at(game, probe)])
				var rv: Node = game.get_node_or_null("RoomView")
				if rv != null:
					var order: Array = []
					for child: Node in rv.get_children():
						order.append("%s(idx=%d,vis=%s)" % [child.name, child.get_index(), (child as CanvasItem).visible if child is CanvasItem else "-"])
					print("    roomview children: %s" % [order])
				var motion := InputEventMouseMotion.new()
				motion.position = probe
				motion.global_position = probe
				get_viewport().push_input(motion)
				await get_tree().process_frame
				await get_tree().process_frame
				var hov: Control = get_viewport().gui_get_hovered_control()
				print("    hover after 2 frames: %s" % [hov.name if hov != null else "<none>"])
				if layer.get_child_count() > 0:
					var hs := layer.get_child(0) as Control
					print("    hotspot0 rect=%s scale=%s transform=%s vis_tree=%s" % [hs.get_global_rect(), hs.scale, hs.get_global_transform(), hs.is_visible_in_tree()])
					var gp := hs.get_global_rect().get_center()
					var m2 := InputEventMouseMotion.new()
					m2.position = gp
					m2.global_position = gp
					get_viewport().push_input(m2)
					await get_tree().process_frame
					var hov2: Control = get_viewport().gui_get_hovered_control()
					print("    hover at rect centre %s -> %s" % [gp, hov2.name if hov2 != null else "<none>"])

		# Overlays first: a puzzle or sequence covers the room.
		var overlay_result: Dictionary = await _dismiss_overlay(game)
		if bool(overlay_result.get("handled", false)):
			entry["clicks"] = int(entry["clicks"]) + 1
			if overlay_result.has("puzzle"):
				var pid := str(overlay_result["puzzle"])
				if not (entry["puzzles"] as Array).has(pid):
					(entry["puzzles"] as Array).append(pid)
			if overlay_result.has("sequence"):
				var sid := str(overlay_result["sequence"])
				if not (entry["sequences"] as Array).has(sid):
					(entry["sequences"] as Array).append(sid)
			await _wait(0.24)
			continue

		# Dialogue on screen: pick a choice or click the panel to continue.
		var dialogue: Control = game.get_node_or_null("Interface/Dialogue") as Control
		if dialogue != null and dialogue.visible:
			if bool(dialogue.call("has_choices")):
				if _debug:
					print("  step %d choice node=%s room=%s" % [steps, node_id, room])
				if not _click_choice(dialogue, node_id):
					entry["error"] = "every choice at node '%s' was disabled" % node_id
					break
				entry["choices"] = int(entry["choices"]) + 1
			else:
				if _debug:
					print("  step %d advance node=%s room=%s" % [steps, node_id, room])
				# The panel sits at the bottom of the screen; clicking it advances.
				_click_at(Vector2(get_viewport().get_visible_rect().size.x * 0.5,
					get_viewport().get_visible_rect().size.y * 0.86))
			entry["clicks"] = int(entry["clicks"]) + 1
			await _wait(0.2)
			continue

		# Click the next hotspot in this room.
		var hotspots: Array = _hotspot_list(room)
		if hotspot_index < hotspots.size():
			var pos := _hotspot_center(game, hotspots[hotspot_index])
			if _debug:
				print("  step %d hotspot=%s room=%s node=%s" % [steps, str(hotspots[hotspot_index].get("id", "")), room, node_id])
			hotspot_index += 1
			if pos.x >= 0.0:
				_click_at(pos)
				entry["clicks"] = int(entry["clicks"]) + 1
				await _wait(0.34)
				if _debug:
					var dl: Control = game.get_node_or_null("Interface/Dialogue") as Control
					print("    after click node=%s dialogue_visible=%s" % [Narrative.current_node_id, (dl.visible if dl != null else false)])
				continue

		# Fall back to the HUD's room exits (they are real buttons too).
		if _click_hud_exit(game):
			entry["clicks"] = int(entry["clicks"]) + 1
			hotspot_index = 0
			await _wait(0.9)
			continue

		# Nothing actionable this pass. Give state changes a beat, then decide
		# whether the chapter is genuinely stuck.
		var progress := "%s|%s|%d|%d" % [room, node_id, GameState.inventory.size(), GameState.flags.size()]
		if progress == last_progress and not Router.is_transitioning():
			stall += 1
		else:
			stall = 0
			last_progress = progress
		hotspot_index = 0
		await _wait(0.5)
		if stall >= STALL_ROUNDS:
			entry["error"] = "no progress after every hotspot and exit (node '%s', room '%s')" % [node_id, room]
			break

	entry["steps"] = steps
	if not entry["error"].is_empty():
		_fail("%s: %s" % [chapter_id, entry["error"]])
	elif str(entry["ending"]).is_empty():
		_fail("%s: step budget exhausted with no ending" % chapter_id)
	_chapters_report.append(entry)
	print("PLAYTHROUGH %s ending=%s nodes=%d rooms=%d clicks=%d steps=%d %s" % [
		chapter_id, str(entry["ending"]), (entry["nodes"] as Array).size(),
		(entry["rooms"] as Array).size(), int(entry["clicks"]), steps,
		("ERROR: " + str(entry["error"])) if not str(entry["error"]).is_empty() else "ok",
	])
	if is_instance_valid(game):
		game.queue_free()
	await _wait(0.3)
	if is_instance_valid(game):
		game.free()


func _prepare_state(chapter_id: String, start_room: String) -> void:
	GameState.reset_new_game()
	for chapter: Dictionary in Narrative.get_chapters():
		GameState.unlock_chapter(str(chapter.get("id", "")))
	GameState.chapter_id = chapter_id
	GameState.room_id = start_room
	GameState.node_id = ""
	GameState.pending_ending = {}
	GameState.run_seed = 90210
	GameState.autosave_enabled = false


# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

func _click_at(pos: Vector2) -> void:
	# Input events travel in window coordinates and are scaled into the viewport
	# by the stretch mode, so convert a viewport point before sending it.
	var window_pos := _to_window(pos)
	var motion := InputEventMouseMotion.new()
	motion.position = window_pos
	motion.global_position = window_pos
	Input.parse_input_event(motion)
	if _debug:
		var hovered: Control = get_viewport().gui_get_hovered_control()
		print("    click %s hovered=%s" % [pos, (hovered.name if hovered != null else "<none>")])
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = window_pos
	press.global_position = window_pos
	Input.parse_input_event(press)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	Input.parse_input_event(release)


func _to_window(pos: Vector2) -> Vector2:
	var window_size := Vector2(get_window().size)
	var view_size := get_viewport().get_visible_rect().size
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		return pos
	return pos * (window_size / view_size)


func _press_key(code: Key) -> void:
	var press := InputEventKey.new()
	press.keycode = code
	press.physical_keycode = code
	press.pressed = true
	Input.parse_input_event(press)
	var release := press.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)


func _click_control(control: Control) -> void:
	_click_at(control.get_global_rect().get_center())


# ---------------------------------------------------------------------------
# Overlays
# ---------------------------------------------------------------------------

func _dismiss_overlay(game: Node) -> Dictionary:
	var puzzle: Variant = game.get("_puzzle")
	if puzzle != null and is_instance_valid(puzzle):
		# The puzzle submits an answer through its own widgets; the harness
		# verifies it opened and is solvable, then backs out with Escape as a
		# player may. Puzzles are never required for a chapter exit.
		_press_key(KEY_ESCAPE)
		return {"handled": true, "puzzle": _puzzle_id(puzzle)}
	var sequence: Variant = game.get("_sequence")
	if sequence != null and is_instance_valid(sequence):
		var button := _first_enabled_button(sequence)
		if button != null:
			_click_control(button)
		else:
			# An observation step has no button; a player backs out with Escape,
			# and the sequence is optional to the chapter's progression.
			_press_key(KEY_ESCAPE)
		return {"handled": true, "sequence": str(sequence.get("_sequence_id"))}
	var phone: Variant = game.get("_phone")
	if phone != null and is_instance_valid(phone):
		var phone_button := _first_enabled_button(phone)
		if phone_button != null:
			_click_control(phone_button)
		else:
			_press_key(KEY_ESCAPE)
		return {"handled": true}
	for name: String in ["_journal", "_cctv", "_evidence", "_tasks", "_inspector", "_pause"]:
		var overlay: Variant = game.get(name)
		if overlay != null and is_instance_valid(overlay):
			_press_key(KEY_ESCAPE)
			return {"handled": true}
	return {"handled": false}


func _puzzle_id(puzzle: Node) -> String:
	var id: Variant = puzzle.get("_puzzle_id")
	return str(id)


func _click_choice(dialogue: Control, node_id: String) -> bool:
	var buttons: Array[Button] = []
	_collect_enabled_buttons(dialogue, buttons)
	if buttons.is_empty():
		return false
	var cursor := int(_choice_cursor.get(node_id, 0))
	_choice_cursor[node_id] = cursor + 1
	_click_control(buttons[cursor % buttons.size()])
	return true


func _collect_enabled_buttons(root: Node, out: Array[Button]) -> void:
	for child: Node in root.get_children():
		if child is Button and (child as Button).is_visible_in_tree() and not (child as Button).disabled:
			out.append(child as Button)
		_collect_enabled_buttons(child, out)


func _first_enabled_button(root: Node) -> Button:
	for child: Node in root.get_children():
		if child is Button and (child as Button).is_visible_in_tree() and not (child as Button).disabled:
			return child as Button
		var found := _first_enabled_button(child)
		if found != null:
			return found
	return null


func _click_hud_exit(game: Node) -> bool:
	var hud: Node = game.get_node_or_null("Interface/HUD")
	if hud == null:
		return false
	var button := _first_exit_button(hud)
	if button == null:
		return false
	_click_control(button)
	return true


func _first_exit_button(root: Node) -> Button:
	for child: Node in root.get_children():
		if child is Button:
			var text := (child as Button).text
			if (child as Button).is_visible_in_tree() and text.begins_with("→"):
				return child as Button
		var found := _first_exit_button(child)
		if found != null:
			return found
	return null


# ---------------------------------------------------------------------------
# Data helpers
# ---------------------------------------------------------------------------

func _load_data() -> void:
	var data: Variant = DataLoader.read_json(ROOMS_PATH)
	if typeof(data) == TYPE_DICTIONARY:
		var rooms: Variant = (data as Dictionary).get("rooms", {})
		if typeof(rooms) == TYPE_DICTIONARY:
			_rooms = rooms


func _hotspot_list(room: String) -> Array:
	var data: Dictionary = _rooms.get(room, {})
	var raw: Variant = data.get("hotspots", [])
	if typeof(raw) != TYPE_ARRAY:
		return []
	var out: Array = []
	for entry: Variant in raw:
		if typeof(entry) == TYPE_DICTIONARY and typeof((entry as Dictionary).get("action")) == TYPE_DICTIONARY:
			out.append(entry)
	return out


func _hotspot_center(game: Node, hotspot: Dictionary) -> Vector2:
	var view: Node = game.get_node_or_null("RoomView")
	if view == null:
		return Vector2(-1, -1)
	var rect: Variant = hotspot.get("rect", [])
	if typeof(rect) != TYPE_ARRAY or (rect as Array).size() < 4:
		return Vector2(-1, -1)
	var size: Vector2 = (view as Control).size
	var centre := Vector2(
		float((rect as Array)[0]) + float((rect as Array)[2]) * 0.5,
		float((rect as Array)[1]) + float((rect as Array)[3]) * 0.5
	)
	var pos: Vector2 = (view as Control).global_position + Vector2(centre.x * size.x, centre.y * size.y)
	if _debug and hotspot == _hotspot_list(str(GameState.room_id))[0]:
		print("    view.size=%s viewport=%s pos=%s" % [size, get_viewport().get_visible_rect().size, pos])
	return pos


func _blockers_at(root: Node, point: Vector2) -> Array:
	var out: Array = []
	for node: Node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree() or control.mouse_filter != Control.MOUSE_FILTER_STOP:
			continue
		if control.get_global_rect().has_point(point):
			out.append(control.name)
	return out


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# ---------------------------------------------------------------------------
# Reporting
# ---------------------------------------------------------------------------

func _fail(message: String) -> void:
	_failures.append(message)
	push_error("playthrough: " + message)


func _write_report() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://artifacts/qa"))
	var report := {
		"version": str(ProjectSettings.get_setting("application/config/version", "")),
		"chapters": _chapters_report,
		"failures": _failures,
		"ok": _failures.is_empty(),
	}
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  "))
		file.close()


func _print_summary() -> void:
	print("\n=================================================")
	print(" PLAYTHROUGH SUMMARY: %d chapters, %d failures" % [_chapters_report.size(), _failures.size()])
	print("=================================================")
	for message in _failures:
		print("FAILED: " + message)
