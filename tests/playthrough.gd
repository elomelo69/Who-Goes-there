extends Node
## Lok Kotha playthrough harness.
##
## Runs headless: validates the actual folk_01 story graph, deterministic
## ending paths, hotspot destinations, resource references and ritual. It does
## not depend on obsolete data/narrative or data/rooms paths.

const CHAPTERS := "res://data/lokkotha/chapters.json"
const COLLECTION := "res://data/lokkotha/collection.json"
const ROOMS := "res://data/lokkotha/stories/folk_01/rooms.json"
const STORY := "res://data/lokkotha/stories/folk_01/story.json"
const ITEMS := "res://data/lokkotha/items.json"
const SIGNS := "res://data/lokkotha/stories/folk_01/signs.json"
const REPORT_PATH := "res://artifacts/qa/playthrough.json"

const MAX_STEPS := 80
var _failures: Array[String] = []
var _report: Dictionary = {}


func _ready() -> void:
	await get_tree().process_frame
	await _run()
	print("\nPLAYTHROUGH SUMMARY: %d failures" % _failures.size())
	for failure: String in _failures:
		print("FAILED: " + failure)
	_write_report()
	await get_tree().process_frame
	Narrator.shutdown()
	FolkDirector.shutdown()
	Audio.shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(1 if not _failures.is_empty() else 0)


func _fail(message: String) -> void:
	_failures.append(message)
	push_error("playthrough: " + message)


func _check(name: String, ok: bool, detail: String = "") -> void:
	if not ok:
		_fail(name + (" :: " + detail if not detail.is_empty() else ""))


func _run() -> void:
	_test_graph_reachability()
	_test_deterministic_endings()
	_test_hotspots_and_resources()
	_test_signs()
	_test_audio()
	_report["ok"] = _failures.is_empty()
	_report["failures"] = _failures.duplicate()


func _fresh() -> void:
	GameState.reset_new_game()
	GameState.run_seed = 90210
	GameState.autosave_enabled = false
	Loc.set_story_language("en")
	Narrative.start_chapter("folk_01")


func _run_to_ending(max_steps: int = MAX_STEPS) -> String:
	for _i in max_steps:
		var view := Narrative.get_view()
		if bool(view.get("is_ending", false)):
			Narrative.advance()
			return str(GameState.pending_ending.get("id", ""))
		if not Narrative.advance():
			return ""
	return ""


func _choice_index(needle: String) -> int:
	var choices: Array = Narrative.get_view().get("choices", [])
	for choice: Variant in choices:
		if typeof(choice) == TYPE_DICTIONARY and needle.to_lower() in str((choice as Dictionary).get("text", "")).to_lower():
			return int((choice as Dictionary).get("index", -1))
	return -1


func _choice_enabled(needle: String) -> bool:
	var choices: Array = Narrative.get_view().get("choices", [])
	for choice: Variant in choices:
		if typeof(choice) == TYPE_DICTIONARY and needle.to_lower() in str((choice as Dictionary).get("text", "")).to_lower():
			return bool((choice as Dictionary).get("enabled", false))
	return false


func _test_graph_reachability() -> void:
	var story: Variant = DataLoader.read_json(STORY)
	_check("story loads", typeof(story) == TYPE_DICTIONARY)
	if typeof(story) != TYPE_DICTIONARY:
		return
	var nodes: Dictionary = (story as Dictionary).get("nodes", {})
	_check("story has 28 nodes", nodes.size() == 28, str(nodes.size()))

	var start := "shk_open"
	var start_room := "shak_angin"
	var reachable_nodes: Dictionary = {}
	var reachable_rooms: Dictionary = {}
	var node_queue: Array[String] = [start]
	var room_queue: Array[String] = [start_room]
	reachable_nodes[start] = true
	reachable_rooms[start_room] = true

	var rooms_data: Variant = DataLoader.read_json(ROOMS)
	var room_map: Dictionary = {}
	if typeof(rooms_data) == TYPE_DICTIONARY:
		room_map = (rooms_data as Dictionary).get("rooms", {})

	while not node_queue.is_empty() or not room_queue.is_empty():
		while not node_queue.is_empty():
			var node_id: String = node_queue.pop_front()
			var node: Variant = nodes.get(node_id, {})
			if typeof(node) != TYPE_DICTIONARY:
				continue
			var node_dict: Dictionary = node
			var room := str(node_dict.get("room", ""))
			if not room.is_empty() and room_map.has(room) and not reachable_rooms.has(room):
				reachable_rooms[room] = true
				room_queue.append(room)
			var next := str(node_dict.get("next", ""))
			if not next.is_empty() and nodes.has(next) and not reachable_nodes.has(next):
				reachable_nodes[next] = true
				node_queue.append(next)
			for choice: Variant in node_dict.get("choices", []):
				if typeof(choice) != TYPE_DICTIONARY:
					continue
				var target := str((choice as Dictionary).get("next", ""))
				if not target.is_empty() and nodes.has(target) and not reachable_nodes.has(target):
					reachable_nodes[target] = true
					node_queue.append(target)
		while not room_queue.is_empty():
			var room_id: String = room_queue.pop_front()
			if not room_map.has(room_id):
				continue
			var room_data: Dictionary = room_map[room_id]
			for hotspot: Variant in room_data.get("hotspots", []):
				if typeof(hotspot) != TYPE_DICTIONARY:
					continue
				var h: Dictionary = hotspot
				var action: Dictionary = h.get("action", {})
				var node_target := str(action.get("node", ""))
				if node_target.is_empty() and str(action.get("type", "")) == "signs" and nodes.has("shk_signs"):
					node_target = "shk_signs"
				if not node_target.is_empty() and nodes.has(node_target) and not reachable_nodes.has(node_target):
					reachable_nodes[node_target] = true
					node_queue.append(node_target)
			for exit_entry: Variant in room_data.get("exits", []):
				if typeof(exit_entry) != TYPE_DICTIONARY:
					continue
				var target_room := str((exit_entry as Dictionary).get("room", ""))
				if not target_room.is_empty() and room_map.has(target_room) and not reachable_rooms.has(target_room):
					reachable_rooms[target_room] = true
					room_queue.append(target_room)

	var reachable := reachable_nodes

	var unreachable: Array[String] = []
	for node_id: String in nodes:
		if not reachable.has(node_id):
			unreachable.append(node_id)
	_check("all story nodes reachable", unreachable.is_empty(), str(unreachable))

	var endings: Array[String] = Narrative.ending_ids("folk_01")
	_check("three endings declared", endings.size() == 3, str(endings.size()))
	var reached_endings: Array[String] = []
	for node_id: String in nodes:
		var node: Dictionary = nodes[node_id]
		var ending: Variant = node.get("ending", {})
		if typeof(ending) == TYPE_DICTIONARY and not (ending as Dictionary).is_empty():
			var eid := str((ending as Dictionary).get("id", ""))
			if reachable.has(node_id) and not reached_endings.has(eid):
				reached_endings.append(eid)
	_check("all endings reachable", reached_endings.size() == endings.size(), str(reached_endings))


func _test_deterministic_endings() -> void:
	# Exposure ending.
	_fresh()
	Narrative.enter_node("shk_hearth")
	Narrative.enter_node("shk_vessels")
	Narrative.enter_node("shk_mirror")
	Narrative.enter_node("shk_turmeric")
	GameState.set_flag("shk_signs_done", true)
	GameState.set_flag("shk_listened", true)
	GameState.set_flag("shk_memory_photo", true)
	Narrative.enter_node("shk_tree")
	Narrative.advance()
	var rescue := _choice_index("Call Bhadra")
	_check("rescue choice available", rescue >= 0)
	Narrative.choose(rescue)
	_check("Bhadra found", GameState.has_flag("shk_wife_found"))
	Narrative.enter_node("shk_wife")
	_check("test unlocked with full evidence", _choice_enabled("Burn the turmeric"))
	var burn := _choice_index("Burn the turmeric")
	Narrative.choose(burn)
	var ending := _run_to_ending()
	_check("exposure ending", ending == "shk_exposed", ending)
	_check("test flag", GameState.has_flag("shk_test_done"))
	_check("ending recorded", GameState.endings.has("shk_exposed"))

	# Wrong ending.
	_fresh()
	Narrative.enter_node("shk_wife")
	var accuse := _choice_index("Cry out")
	_check("accusation choice available", accuse >= 0)
	Narrative.choose(accuse)
	ending = _run_to_ending()
	_check("wrong ending", ending == "shk_wrong", ending)

	# Bargain ending.
	_fresh()
	Narrative.enter_node("shk_tree")
	Narrative.advance()
	var ask := _choice_index("ask what it wants")
	_check("bargain approach available", ask >= 0)
	Narrative.choose(ask)
	Narrative.advance()
	var accept := _choice_index("Let it keep the house")
	_check("bargain choice available", accept >= 0)
	Narrative.choose(accept)
	ending = _run_to_ending()
	_check("bargain ending", ending == "shk_bargain", ending)

	# Locked test cannot fire.
	_fresh()
	Narrative.enter_node("shk_wife")
	_check("rite disabled without evidence", not _choice_enabled("Burn the turmeric"))
	_check("locked choice cannot fire", not Narrative.choose(_choice_index("Burn the turmeric")))


func _test_hotspots_and_resources() -> void:
	var rooms: Variant = DataLoader.read_json(ROOMS)
	_check("rooms load", typeof(rooms) == TYPE_DICTIONARY)
	if typeof(rooms) != TYPE_DICTIONARY:
		return
	var room_map: Dictionary = (rooms as Dictionary).get("rooms", {})
	_check("four rooms", room_map.size() == 4, str(room_map.size()))
	for room_id: String in room_map:
		var room: Dictionary = room_map[room_id]
		_check("room %s background exists" % room_id, FileAccess.file_exists(str(room.get("background", ""))))
		_check("room %s ambience exists" % room_id, FileAccess.file_exists(str(room.get("ambience", ""))))
		for hotspot: Variant in room.get("hotspots", []):
			if typeof(hotspot) != TYPE_DICTIONARY:
				continue
			var h: Dictionary = hotspot
			var action: Dictionary = h.get("action", {})
			var action_type := str(action.get("type", ""))
			if action_type in ["inspect", "signs"]:
				var node_id := str(action.get("node", ""))
				if not node_id.is_empty():
					_check("hotspot %s node exists" % str(h.get("id", "")), Narrative.has_story_node(node_id) if false else _story_has_node(node_id))
			elif action_type == "go":
				_check("hotspot %s room exists" % str(h.get("id", "")), room_map.has(str(action.get("room", ""))))
		for exit_entry: Variant in room.get("exits", []):
			if typeof(exit_entry) == TYPE_DICTIONARY:
				_check("exit room exists", room_map.has(str((exit_entry as Dictionary).get("room", ""))))

	var scenes := _collect("res://scenes", ".tscn")
	_check("scene count", scenes.size() >= 7, str(scenes.size()))
	for path: String in scenes:
		var packed: Resource = load(path)
		_check("scene loads: " + path.get_file(), packed is PackedScene)
	var scripts := _collect("res://scripts", ".gd")
	for path: String in scripts:
		var res: Resource = load(path)
		_check("script compiles: " + path.get_file(), res is GDScript)


func _story_has_node(node_id: String) -> bool:
	var story: Variant = DataLoader.read_json(STORY)
	if typeof(story) != TYPE_DICTIONARY:
		return false
	var nodes: Dictionary = (story as Dictionary).get("nodes", {})
	return nodes.has(node_id)


func _test_signs() -> void:
	var data: Variant = DataLoader.read_json(SIGNS)
	_check("signs data loads", typeof(data) == TYPE_DICTIONARY)
	if typeof(data) != TYPE_DICTIONARY:
		return
	_check("three correct signs", ((data as Dictionary).get("correct", []) as Array).size() == 3)
	GameState.reset_new_game()
	var overlay := SignsOverlay.new()
	overlay.configure(data)
	add_child(overlay)
	await get_tree().process_frame
	overlay.call("_toggle", "feet")
	overlay.call("_toggle", "work")
	overlay.call("_toggle", "bangle")
	overlay.call("_on_confirm")
	_check("ritual solved", overlay.is_solved())
	_check("ritual sets flag", GameState.has_flag("shk_signs_done"))
	overlay.queue_free()
	await get_tree().process_frame


func _collect(root: String, extension: String) -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(root)
	if dir == null:
		return out
	dir.list_dir_begin()
	var name := dir.get_next()
	while not name.is_empty():
		if name.begins_with("."):
			name = dir.get_next()
			continue
		var path := root.path_join(name)
		if dir.current_is_dir():
			out.append_array(_collect(path, extension))
		elif name.ends_with(extension):
			out.append(path)
		name = dir.get_next()
	dir.list_dir_end()
	return out


func _test_audio() -> void:
	var dir := DirAccess.open("res://assets/audio/narration/bn")
	var count := 0
	if dir != null:
		dir.list_dir_begin()
		var name := dir.get_next()
		while not name.is_empty():
			if not dir.current_is_dir() and name.ends_with(".wav"):
				count += 1
			name = dir.get_next()
		dir.list_dir_end()
	_check("29 Bengali narration clips", count == 29, str(count))
	_check("preview sample exists", FileAccess.file_exists("res://assets/audio/narration/bn/shk_n_open.wav"))
	var nar := get_node_or_null("/root/Narrator")
	if nar != null and nar.has_method("preview_available"):
		_check("narrator preview available in Bengali", bool(nar.call("preview_available", "bn")))
	if nar != null and nar.has_method("play_preview"):
		var played := bool(nar.call("play_preview", "bn"))
		_check("narrator preview plays", played)
		if nar.has_method("stop_preview"):
			nar.call("stop_preview")




func _write_report() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://artifacts/qa"))
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_report, "  "))
		file.close()
