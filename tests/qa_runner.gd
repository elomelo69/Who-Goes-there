extends Node
## Lok Kotha QA. Run:
##   godot --headless --path . tests/qa.tscn
##
## Exit 0 only when the content graph, localization, assets, save envelope and
## all three endings of শাকচুন্নি hold together. This suite never touches the
## player's real saves.

const CHAPTERS := "res://data/lokkotha/chapters.json"
const COLLECTION := "res://data/lokkotha/collection.json"
const ROOMS := "res://data/lokkotha/stories/folk_01/rooms.json"
const STORY := "res://data/lokkotha/stories/folk_01/story.json"
const ITEMS := "res://data/lokkotha/items.json"
const SIGNS := "res://data/lokkotha/stories/folk_01/signs.json"
const EN_LOCALE := "res://data/lokkotha/localization/en.json"
const BN_LOCALE := "res://data/lokkotha/localization/bn.json"
const QA_SAVE := "user://lok_kotha/saves/qa_slot.json"

var _checks: int = 0
var _failures: int = 0
var _suite: String = ""
var _en: Dictionary = {}
var _bn: Dictionary = {}


func _ready() -> void:
	await get_tree().process_frame
	await _run()
	print("\nQA SUMMARY: %d checks, %d failures" % [_checks, _failures])
	await get_tree().process_frame
	Audio.shutdown()
	Narrator.shutdown()
	FolkDirector.shutdown()
	await get_tree().create_timer(0.5).timeout
	await get_tree().process_frame
	get_tree().quit(0 if _failures == 0 else 1)


func _begin(suite: String) -> void:
	_suite = suite
	print("\n── %s ──" % suite)


func _check(name: String, ok: bool, detail: String = "") -> bool:
	_checks += 1
	if not ok:
		_failures += 1
	print(("  PASS  " if ok else "  FAIL  ") + name + ("" if ok else "  ::  " + detail))
	return ok


func _eq(name: String, actual: Variant, expected: Variant) -> bool:
	return _check(name, actual == expected, "expected %s, got %s" % [str(expected), str(actual)])


func _run() -> void:
	_test_project()
	_test_localization()
	_test_content()
	_test_state_and_save()
	_test_signs_ritual()
	_test_playthroughs()
	_test_scenes_and_resources()
	_test_audio_and_narration()
	_cleanup()


# ---------------------------------------------------------------------------
# Project
# ---------------------------------------------------------------------------

func _test_project() -> void:
	_begin("project")
	var cfg := ConfigFile.new()
	_check("project.godot parses", cfg.load("res://project.godot") == OK)
	_eq("title", str(cfg.get_value("application", "config/name", "")), "লোককথা · LOK KOTHA")
	_eq("version", str(cfg.get_value("application", "config/version", "")), "1.0.0")
	_eq("main scene", str(cfg.get_value("application", "run/main_scene", "")), "res://scenes/boot/boot.tscn")
	var autoloads := ["Loc", "Settings", "Audio", "GameState", "Narrative", "EnvironmentController", "SaveManager", "Router", "Narrator", "FolkDirector", "Episodes"]
	for name: String in autoloads:
		_check("autoload %s" % name, get_node_or_null("/root/" + name) != null)
	for removed: String in ["HorrorDirector", "EntityController", "PsychologicalSystem", "ShiftTasks", "EvidenceManager", "CCTVSystem", "PuzzleEngine"]:
		_check("apartment autoload %s removed" % removed, get_node_or_null("/root/" + removed) == null)
	_check("journal input exists", InputMap.has_action("journal"))


# ---------------------------------------------------------------------------
# Localization
# ---------------------------------------------------------------------------

func _test_localization() -> void:
	_begin("localization")
	var en: Variant = DataLoader.read_json(EN_LOCALE)
	var bn: Variant = DataLoader.read_json(BN_LOCALE)
	_check("English table loads", typeof(en) == TYPE_DICTIONARY)
	_check("Bengali table loads", typeof(bn) == TYPE_DICTIONARY)
	if typeof(en) != TYPE_DICTIONARY or typeof(bn) != TYPE_DICTIONARY:
		return
	_en = en
	_bn = bn
	var missing: Array[String] = []
	var empty: Array[String] = []
	for key: String in _en:
		if not _bn.has(key):
			missing.append(key)
		elif str(_bn[key]).strip_edges().is_empty():
			empty.append(key)
	_check("Bengali covers every key", missing.is_empty(), str(missing.slice(0, 8)))
	_check("Bengali values are filled", empty.is_empty(), str(empty.slice(0, 8)))
	var extra: Array[String] = []
	for key: String in _bn:
		if not _en.has(key):
			extra.append(key)
	_check("no orphan Bengali keys", extra.is_empty(), str(extra.slice(0, 8)))
	_check("interface copy is Lok Kotha", str(_en.get("app.tagline", "")) == "The story may end. The fear remains.")
	_check("no discontinued title in live copy", not JSON.stringify(_en).contains("WHO GOES"))

	var key_regex := RegEx.new()
	key_regex.compile("Loc[.]t[(]\"([a-z0-9_.]+)\"[)]")
	var missing_keys: Array[String] = []
	for path: String in _collect("res://scripts", ".gd"):
		for found in key_regex.search_all(FileAccess.get_file_as_string(path)):
			var key := found.get_string(1)
			if not _en.has(key):
				missing_keys.append(key)
	_check("literal UI keys resolve", missing_keys.is_empty(), str(missing_keys.slice(0, 10)))

	Loc.set_language("bn")
	_check("Bengali interface resolves", Loc.t("menu.begin") == "গল্প শুরু করো")
	Loc.set_language("en")
	Loc.set_story_language("bn")
	_check("story language is independent", Loc.t("menu.begin") == "BEGIN THE TALE" and Loc.resolve({"en": "x", "bn": "বাংলা"}) == "বাংলা")
	Loc.set_story_language("en")


# ---------------------------------------------------------------------------
# Content
# ---------------------------------------------------------------------------

func _test_content() -> void:
	_begin("content")
	var chapters_data: Variant = DataLoader.read_json(CHAPTERS)
	var collection_data: Variant = DataLoader.read_json(COLLECTION)
	var rooms_data: Variant = DataLoader.read_json(ROOMS)
	var story_data: Variant = DataLoader.read_json(STORY)
	var items_data: Variant = DataLoader.read_json(ITEMS)
	var signs_data: Variant = DataLoader.read_json(SIGNS)
	for pair: Array in [["chapters", chapters_data], ["collection", collection_data], ["rooms", rooms_data], ["story", story_data], ["items", items_data], ["signs", signs_data]]:
		_check("%s JSON loads" % pair[0], typeof(pair[1]) == TYPE_DICTIONARY)
	if typeof(chapters_data) != TYPE_DICTIONARY or typeof(rooms_data) != TYPE_DICTIONARY or typeof(story_data) != TYPE_DICTIONARY:
		return

	var chapters: Array = (chapters_data as Dictionary).get("chapters", [])
	_eq("one playable tale", chapters.size(), 1)
	var chapter: Dictionary = chapters[0]
	_eq("tale id", str(chapter.get("id", "")), "folk_01")
	_check("story file exists", FileAccess.file_exists(str(chapter.get("file", ""))))
	_check("rooms file exists", FileAccess.file_exists(str(chapter.get("rooms_file", ""))))

	var collection_episodes: Array = (collection_data as Dictionary).get("episodes", [])
	_eq("eight collection entries", collection_episodes.size(), 8)
	var playable := 0
	for episode: Dictionary in collection_episodes:
		if str(episode.get("status", "")) == "playable":
			playable += 1
			_eq("playable entry is folk_01", str(episode.get("id", "")), "folk_01")
	_check("exactly one playable entry", playable == 1)
	_check("playable tale title", str(_en.get(str((collection_episodes[0] as Dictionary).get("title_key", "")), "")).begins_with("শাকচুন্নি"))

	var rooms: Dictionary = (rooms_data as Dictionary).get("rooms", {})
	_eq("four folk rooms", rooms.size(), 4)
	var story_nodes: Dictionary = (story_data as Dictionary).get("nodes", {})
	_check("story has 28 nodes", story_nodes.size() == 28, str(story_nodes.size()))
	var missing_nodes: Array[String] = []
	var broken_next: Array[String] = []
	var bad_rooms: Array[String] = []
	var bidi_missing: Array[String] = []
	for node_id: String in story_nodes:
		var node: Dictionary = story_nodes[node_id]
		if node.has("type") and not str(node["type"]) in ["narration", "choice", "ending", "dialogue", "auto"]:
			broken_next.append("%s bad type" % node_id)
		if not node.has("text"):
			bidi_missing.append(node_id + " text")
		elif typeof(node["text"]) == TYPE_DICTIONARY:
			var text: Dictionary = node["text"]
			if str(text.get("bn", "")).strip_edges().is_empty() or str(text.get("en", "")).strip_edges().is_empty():
				bidi_missing.append(node_id + " translation")
		if node.has("next") and not str(node["next"]).is_empty() and not story_nodes.has(str(node["next"])):
			broken_next.append("%s next=%s" % [node_id, str(node["next"])])
		if node.has("room") and not rooms.has(str(node["room"])):
			bad_rooms.append("%s room=%s" % [node_id, str(node["room"])])
		for choice: Variant in node.get("choices", []):
			if typeof(choice) != TYPE_DICTIONARY:
				broken_next.append(node_id + " malformed choice")
				continue
			var target := str((choice as Dictionary).get("next", ""))
			if not target.is_empty() and not story_nodes.has(target):
				broken_next.append("%s choice->%s" % [node_id, target])
			var label: Variant = (choice as Dictionary).get("text", {})
			if typeof(label) == TYPE_DICTIONARY and (str((label as Dictionary).get("bn", "")).is_empty() or str((label as Dictionary).get("en", "")).is_empty()):
				bidi_missing.append(node_id + " choice")
		var ending: Variant = node.get("ending", {})
		if typeof(ending) == TYPE_DICTIONARY and not (ending as Dictionary).is_empty():
			for key: String in ["title", "epilogue"]:
				var value: Variant = (ending as Dictionary).get(key, {})
				if typeof(value) == TYPE_DICTIONARY and (str((value as Dictionary).get("bn", "")).is_empty() or str((value as Dictionary).get("en", "")).is_empty()):
					bidi_missing.append(node_id + " ending." + key)
	_check("all story links resolve", broken_next.is_empty(), str(broken_next.slice(0, 8)))
	_check("all node rooms exist", bad_rooms.is_empty(), str(bad_rooms.slice(0, 8)))
	_check("story prose is fully bilingual", bidi_missing.is_empty(), str(bidi_missing.slice(0, 8)))
	_eq("three endings", Narrative.ending_ids("folk_01").size(), 3)

	var missing_hotspots: Array[String] = []
	for room_id: String in rooms:
		var room: Dictionary = rooms[room_id]
		_check("room %s name key" % room_id, _en.has(str(room.get("name_key", ""))))
		_check("room %s plate exists" % room_id, FileAccess.file_exists(str(room.get("background", ""))))
		_check("room %s ambience exists" % room_id, FileAccess.file_exists(str(room.get("ambience", ""))))
		for hotspot: Variant in room.get("hotspots", []):
			if typeof(hotspot) != TYPE_DICTIONARY:
				continue
			var h: Dictionary = hotspot
			_check("hotspot %s label" % str(h.get("id", "")), _en.has(str(h.get("label_key", ""))))
			var action: Dictionary = h.get("action", {})
			if str(action.get("type", "")) in ["inspect", "signs"]:
				var node_id := str(action.get("node", ""))
				if not node_id.is_empty() and not story_nodes.has(node_id):
					missing_hotspots.append(node_id)
			if str(action.get("type", "")) == "go" and not rooms.has(str(action.get("room", ""))):
				missing_hotspots.append(str(action.get("room", "")))
		for exit_entry: Variant in room.get("exits", []):
			if typeof(exit_entry) == TYPE_DICTIONARY and not rooms.has(str((exit_entry as Dictionary).get("room", ""))):
				missing_hotspots.append(str((exit_entry as Dictionary).get("room", "")))
	_check("all hotspot destinations resolve", missing_hotspots.is_empty(), str(missing_hotspots))


# ---------------------------------------------------------------------------
# State and save
# ---------------------------------------------------------------------------

func _test_state_and_save() -> void:
	_begin("state_and_save")
	GameState.reset_new_game()
	_eq("start chapter", GameState.chapter_id, "folk_01")
	_eq("start room", GameState.room_id, "shak_angin")
	_eq("start clock", GameState.clock, "19:20")
	_check("no inherited phone", not GameState.has_item("phone"))
	_check("add turmeric", GameState.add_item("turmeric"))
	GameState.set_flag("shk_clue_foot", true)
	GameState.sanity = 72.0
	GameState.node_id = "shk_mirror"
	EnvironmentController.reset()
	EnvironmentController.set_value("shak_ghar", "window_open", true)
	_check("environment state stores", bool(EnvironmentController.get_value("shak_ghar", "window_open", false)))
	_eq("save writes", SaveManager.save_game(QA_SAVE, false), true)
	var envelope: Variant = DataLoader.read_json(QA_SAVE)
	_check("save is a Lok Kotha envelope", typeof(envelope) == TYPE_DICTIONARY and str((envelope as Dictionary).get("game", "")) == "lok_kotha")
	_eq("save schema", int((envelope as Dictionary).get("schema", 0)), 3)
	GameState.reset_new_game()
	_check("load succeeds", SaveManager.load_game(QA_SAVE))
	_check("flag restored", GameState.has_flag("shk_clue_foot"))
	_check("item restored", GameState.has_item("turmeric"))
	_check("sanity restored", is_equal_approx(GameState.sanity, 72.0))
	_eq("node restored", GameState.node_id, "shk_mirror")
	_check("environment restored", bool(EnvironmentController.get_value("shak_ghar", "window_open", false)))
	_check("save path is new namespace", QA_SAVE.begins_with("user://lok_kotha/"))

	var text := FileAccess.get_file_as_string(QA_SAVE)
	var file := FileAccess.open(QA_SAVE, FileAccess.WRITE)
	file.store_string(text.replace("\"checksum\":", "\"not_checksum\":"))
	file.close()
	_check("tampered save rejected", not SaveManager.load_game(QA_SAVE))

	var foreign := {
		"game": "who_goes_there",
		"version": 1,
		"payload": "{}",
		"checksum": "{}".sha256_text(),
	}
	var foreign_file := FileAccess.open(QA_SAVE, FileAccess.WRITE)
	foreign_file.store_string(JSON.stringify(foreign))
	foreign_file.close()
	_check("foreign save rejected", not SaveManager.load_game(QA_SAVE))
	SaveManager.delete_slot(QA_SAVE)


# ---------------------------------------------------------------------------
# Signs ritual
# ---------------------------------------------------------------------------

func _test_signs_ritual() -> void:
	_begin("signs_ritual")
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


# ---------------------------------------------------------------------------
# Playthroughs
# ---------------------------------------------------------------------------

func _fresh() -> void:
	GameState.reset_new_game()
	GameState.pending_ending = {}
	Loc.set_story_language("en")
	_check("tale starts", Narrative.start_chapter("folk_01"))


func _run_to_ending(max_steps: int = 40) -> String:
	for i in max_steps:
		var view := Narrative.get_view()
		if bool(view.get("is_ending", false)):
			Narrative.advance()
			return str(GameState.pending_ending.get("id", ""))
		if not Narrative.advance():
			return ""
	return ""


func _test_playthroughs() -> void:
	_begin("playthroughs")

	# Exposure: all three clues, turmeric, the niche, the hollow, then the test.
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
	_eq("test unlocked only with full evidence", _choice_enabled("Burn the turmeric"), true)
	var burn := _choice_index("Burn the turmeric")
	Narrative.choose(burn)
	var ending := _run_to_ending()
	_eq("exposure ending", ending, "shk_exposed")
	_check("test flag", GameState.has_flag("shk_test_done"))
	_check("ending recorded", GameState.endings.has("shk_exposed"))

	# Wrong: accuse the wife before the rite.
	_fresh()
	Narrative.enter_node("shk_wife")
	var accuse := _choice_index("Cry out")
	_check("accusation choice available", accuse >= 0)
	Narrative.choose(accuse)
	ending = _run_to_ending()
	_eq("wrong ending", ending, "shk_wrong")

	# Bargain: ask the voice in the hollow what it wants.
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
	_eq("bargain ending", ending, "shk_bargain")

	# Locked test is not silently choosable.
	_fresh()
	Narrative.enter_node("shk_wife")
	_eq("rite is disabled without evidence", _choice_enabled("Burn the turmeric"), false)
	_check("locked choice cannot fire", not Narrative.choose(_choice_index("Burn the turmeric")))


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


# ---------------------------------------------------------------------------
# Scenes and resources
# ---------------------------------------------------------------------------

func _test_scenes_and_resources() -> void:
	_begin("scenes_and_resources")
	var scenes := _collect("res://scenes", ".tscn")
	_check("scene count", scenes.size() >= 7, str(scenes.size()))
	for path: String in scenes:
		var packed: Resource = load(path)
		_check("scene loads: " + path.get_file(), packed is PackedScene)
		if packed is PackedScene:
			var node := (packed as PackedScene).instantiate()
			_check("scene instantiates: " + path.get_file(), node != null)
			if node:
				node.free()
	var scripts := _collect("res://scripts", ".gd")
	for path: String in scripts:
		var res: Resource = load(path)
		_check("script compiles: " + path.get_file(), res is GDScript)

	var regex := RegEx.new()
	regex.compile("res://[A-Za-z0-9_./\\-]+\\.(png|wav|ttf|tscn|gdshader|gd|tres|json|svg)")
	var missing: Array[String] = []
	for path: String in scripts:
		for found in regex.search_all(FileAccess.get_file_as_string(path)):
			var ref := found.get_string()
			if not FileAccess.file_exists(ref):
				missing.append(ref)
	_check("all script resource references exist", missing.is_empty(), str(missing.slice(0, 10)))


# ---------------------------------------------------------------------------
# Audio and narration
# ---------------------------------------------------------------------------

func _test_audio_and_narration() -> void:
	_begin("audio_and_narration")
	for bus: String in Audio.BUSES:
		_check("audio bus %s" % bus, AudioServer.get_bus_index(bus) != -1)
	var narration: Variant = DataLoader.read_json("res://data/lokkotha/stories/folk_01/narration.json")
	_check("narration script loads", typeof(narration) == TYPE_DICTIONARY)
	var lines: Dictionary = (narration as Dictionary).get("lines", {}) if typeof(narration) == TYPE_DICTIONARY else {}
	_check("narration has 29 lines", lines.size() == 29, str(lines.size()))
	var missing_line := ""
	for line_id: String in lines:
		var text: Variant = (lines[line_id] as Dictionary).get("text", {})
		if typeof(text) != TYPE_DICTIONARY or str((text as Dictionary).get("bn", "")).is_empty() or str((text as Dictionary).get("en", "")).is_empty():
			missing_line = line_id
			break
	_check("every narrator line is bilingual", missing_line.is_empty(), missing_line)
	Narrator.load_episode("folk_01")
	_eq("narrator loads the tale", Narrator.line_count(), 29)
	_check("Bengali narration voice is available", Narrator.has_voice("bn"))
	_check("Bengali narration covers all lines", Narrator.voice_coverage("bn").get("voiced", 0) == 29)

	var presence: Variant = DataLoader.read_json("res://data/lokkotha/stories/folk_01/presence.json")
	_check("presence data loads", typeof(presence) == TYPE_DICTIONARY)
	var memories: Variant = DataLoader.read_json("res://data/lokkotha/stories/folk_01/memories.json")
	_check("memory data loads", typeof(memories) == TYPE_DICTIONARY)
	var listen: Variant = DataLoader.read_json("res://data/lokkotha/stories/folk_01/listen.json")
	_check("listen trial loads", typeof(listen) == TYPE_DICTIONARY)
	if typeof(listen) == TYPE_DICTIONARY:
		_check("listen has three rounds", ((listen as Dictionary).get("rounds", []) as Array).size() == 3)


func _cleanup() -> void:
	GameState.pending_ending = {}
	GameState.reset_new_game()
	SaveManager.delete_slot(QA_SAVE)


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
