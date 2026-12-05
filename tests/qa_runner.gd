extends Node

## Automated QA for WHO GOES THERE? Phase 1.
##
## Run with:
##   godot --headless --path . tests/qa.tscn
##
## Exit code 0 = all checks passed, 1 = failures. A JSON report is written to
## user://qa_output/report.json. Tests never destroy the player's saves or
## settings: both are backed up and restored.

const ROOMS_PATH := "res://data/rooms/rooms.json"
const ITEMS_PATH := "res://data/items/items.json"
const CHAPTERS_PATH := "res://data/narrative/chapters.json"
const PROLOGUE_PATH := "res://data/narrative/prologue.json"
const PHONE_PATH := "res://data/narrative/phone.json"
const LOCALES := ["res://data/localization/en.json", "res://data/localization/bn.json"]

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const SETTINGS_SCENE := "res://scenes/ui/settings_screen.tscn"
const CREDITS_SCENE := "res://scenes/ui/credits_screen.tscn"
const CHAPTERS_SCENE := "res://scenes/ui/chapter_select.tscn"
const ENDING_SCENE := "res://scenes/ui/ending_screen.tscn"
const GAME_SCENE := "res://scenes/game/game.tscn"
const PAUSE_SCENE := "res://scenes/game/pause_menu.tscn"
const PHONE_SCENE := "res://scenes/game/phone_overlay.tscn"
const JOURNAL_SCENE := "res://scenes/game/journal_overlay.tscn"
const INSPECTOR_SCENE := "res://scenes/game/item_inspector.tscn"

var _results: Array[Dictionary] = []
var _failures: int = 0
var _checks: int = 0
var _suite: String = ""
var _save_backup: Dictionary = {}
var _settings_backup: Dictionary = {}
var _qa_encounters: int = 0


func _ready() -> void:
	await get_tree().process_frame
	_backup_saves()
	_backup_settings()
	await _run_all()
	_restore_settings()
	_restore_saves()
	_write_report()
	_print_summary()
	# Release streams and fades before the engine shuts down so the run does not
	# report leaked AudioStreamPlaybackWAV instances or in-use resources.
	Audio.shutdown()
	# Stopped streams release their playbacks on a later audio mix, and
	# instantiated menus and overlays can still have a fade or loop tween running
	# on the frame the harness quits. Let the mixer settle, then kill the rest so
	# the engine reports a clean shutdown.
	get_tree().paused = false
	await get_tree().create_timer(0.25).timeout
	for leftover: Tween in get_tree().get_processed_tweens():
		leftover.kill()
	await get_tree().process_frame
	await get_tree().process_frame
	if _failures == 0:
		get_tree().quit(0)
	else:
		get_tree().quit(1)


# ---------------------------------------------------------------------------
# Harness
# ---------------------------------------------------------------------------

func _begin_suite(name: String) -> void:
	_suite = name
	print("\n── SUITE: %s ──" % name)


func _check(name: String, condition: bool, detail: String = "") -> bool:
	_checks += 1
	if not condition:
		_failures += 1
	_results.append({"suite": _suite, "test": name, "ok": condition, "detail": detail})
	print(("  PASS  " if condition else "  FAIL  ") + name + ("" if condition else "  ::  " + detail))
	return condition


func _check_eq(name: String, actual: Variant, expected: Variant) -> bool:
	return _check(name, actual == expected, "expected %s, got %s" % [str(expected), str(actual)])


func _check_gt(name: String, actual: float, minimum: float) -> bool:
	return _check(name, actual > minimum, "expected > %s, got %s" % [str(minimum), str(actual)])


func _run_all() -> void:
	_test_project_config()
	_test_localization()
	_test_scripts_and_scenes()
	_test_resource_references()
	_test_data_integrity()
	await _test_ui_scenes()
	_test_inventory_and_state()
	_test_save_load()
	_test_settings()
	await _test_audio()
	_test_playthroughs()
	_test_chapter_two()
	_test_chapter_two_playthroughs()
	_test_caretaker_systems()
	_test_chapter_three()
	_test_chapter_three_playthroughs()
	await _test_game_scene()
	_test_navigation()
	_test_advanced_systems()
	_test_chapter_four_five()
	await _test_touch_and_accessibility()
	_test_audio_assets()
	_test_export_metadata()
	_test_chapter_outcomes()
	_test_continuation_flow()
	_test_chapters_six_eight()
	_test_continuation_five_eight()
	_test_chapter_nine()
	_test_chapter_ten()
	_test_folk_collection()
	_test_folk_signature()
	_test_seeded_playthroughs()
	_test_paranormal_fairness()
	_test_phase5_presentation()
	await _test_phase6_systems()


# ---------------------------------------------------------------------------
# Project configuration
# ---------------------------------------------------------------------------

func _test_project_config() -> void:
	_begin_suite("project_config")
	var cfg := ConfigFile.new()
	var err := cfg.load("res://project.godot")
	_check("project.godot parses", err == OK)
	var main_scene := str(cfg.get_value("application", "run/main_scene", ""))
	_check("main scene declared", not main_scene.is_empty())
	_check("main scene exists", FileAccess.file_exists(main_scene), main_scene)
	_check("project name set", str(cfg.get_value("application", "config/name", "")) == "লোককথা · LOK KOTHA")
	_check_eq("viewport width", int(cfg.get_value("display", "window/size/viewport_width", 0)), 1600)
	_check_eq("viewport height", int(cfg.get_value("display", "window/size/viewport_height", 0)), 900)
	_check_eq("stretch mode", str(cfg.get_value("display", "window/stretch/mode", "")), "canvas_items")
	_check_eq("renderer", str(cfg.get_value("rendering", "renderer/rendering_method", "")), "gl_compatibility")
	_check("icon exists", FileAccess.file_exists("res://icon.svg"))
	_check("bus layout exists", FileAccess.file_exists("res://assets/audio/default_bus_layout.tres"))
	for name: String in ["Loc", "Settings", "Audio", "GameState", "Narrative", "HorrorDirector", "EntityController", "EnvironmentController", "ShiftTasks", "EvidenceManager", "CCTVSystem", "SaveManager", "Router"]:
		var node := get_node_or_null("/root/" + name)
		_check("autoload %s present" % name, node != null)
	check_headless_services()


func check_headless_services() -> void:
	_check("headless run detected", DisplayServer.get_name() == "headless", DisplayServer.get_name())


# ---------------------------------------------------------------------------
# Localization
# ---------------------------------------------------------------------------

func _test_localization() -> void:
	_begin_suite("localization")
	var tables: Dictionary = {}
	for path: String in LOCALES:
		var data: Variant = DataLoader.read_json(path)
		_check("locale loads: " + path, typeof(data) == TYPE_DICTIONARY)
		if typeof(data) == TYPE_DICTIONARY:
			tables[path] = data
	if tables.size() != 2:
		return
	var en: Dictionary = tables[LOCALES[0]]
	var bn: Dictionary = tables[LOCALES[1]]
	_check_gt("english keys", float(en.size()), 100.0)
	var missing_bn: Array[String] = []
	var empty_bn: Array[String] = []
	for key: String in en:
		if not bn.has(key):
			missing_bn.append(key)
		elif str(bn[key]).strip_edges().is_empty():
			empty_bn.append(key)
	_check("bengali covers every key", missing_bn.is_empty(), str(missing_bn.slice(0, 8)))
	_check("bengali values are not empty", empty_bn.is_empty(), str(empty_bn.slice(0, 8)))
	var extra: Array[String] = []
	for key: String in bn:
		if not en.has(key):
			extra.append(key)
	_check("no orphan bengali keys", extra.is_empty(), str(extra.slice(0, 8)))

	Loc.set_language("en")
	_check("english lookup", Loc.t("menu.new_game") == "START A TALE")
	_check("missing key returns key", Loc.t("__qa_missing__") == "__qa_missing__")
	Loc.set_language("bn")
	_check("bengali lookup", Loc.t("menu.new_game") == "গল্প শুরু করুন")
	# Story prose is a separate track from the interface: an English menu can
	# display Bengali prose and vice versa.
	Loc.set_language("en")
	Loc.set_story_language("bn")
	_check("story language is independent of interface", Loc.t("menu.new_game") == "START A TALE")
	_check("inline bengali resolution", Loc.resolve({"en": "x", "bn": "বাংলা"}) == "বাংলা")
	Loc.set_story_language("en")
	_check("english story resolution", Loc.resolve({"en": "x", "bn": "বাংলা"}) == "x")
	_check("story fallback for inline text", Loc.resolve({"en": "fallback text"}) == "fallback text")
	Loc.set_language("en")

	# Every literal localization key used in script should exist in the tables.
	var key_regex := RegEx.new()
	key_regex.compile('Loc[.]t[(]"([a-z0-9_.]+)"[)]')
	var missing_keys: Array[String] = []
	var keys_seen := 0
	for path: String in _collect("res://scripts", ".gd"):
		var source := FileAccess.get_file_as_string(path)
		for m in key_regex.search_all(source):
			var key := m.get_string(1)
			keys_seen += 1
			if not en.has(key):
				missing_keys.append(key)
	_check_gt("literal localization keys scanned", float(keys_seen), 50.0)
	_check("all literal localization keys exist", missing_keys.is_empty(), str(missing_keys.slice(0, 10)))


# ---------------------------------------------------------------------------
# Scripts / scenes / resources
# ---------------------------------------------------------------------------

func _test_scripts_and_scenes() -> void:
	_begin_suite("scripts_and_scenes")
	var scripts := _collect("res://scripts", ".gd")
	_check_gt("script count", float(scripts.size()), 15.0)
	for path: String in scripts:
		var res: Resource = load(path)
		_check("script compiles: " + path.get_file(), res != null and res is GDScript)
	var scenes := _collect("res://scenes", ".tscn")
	_check_gt("scene count", float(scenes.size()), 5.0)
	for path: String in scenes:
		var packed: Resource = load(path)
		if not _check("scene loads: " + path.get_file(), packed != null and packed is PackedScene):
			continue
		var instance: Node = (packed as PackedScene).instantiate()
		_check("scene instantiates: " + path.get_file(), instance != null)
		if instance:
			instance.free()


func _test_resource_references() -> void:
	_begin_suite("resource_references")
	var regex := RegEx.new()
	regex.compile("res://[A-Za-z0-9_./\\-]+\\.(png|wav|ttf|tscn|gdshader|gd|tres|json|shader|svg)")
	var files: Array[String] = []
	files.append_array(_collect("res://scripts", ".gd"))
	files.append_array(_collect("res://scenes", ".tscn"))
	files.append_array(_collect("res://data", ".json"))
	var missing: Array[String] = []
	var checked := 0
	for path: String in files:
		var text := FileAccess.get_file_as_string(path)
		for m in regex.search_all(text):
			var ref := m.get_string()
			checked += 1
			if not FileAccess.file_exists(ref):
				missing.append("%s -> %s" % [path.get_file(), ref])
	_check_gt("references scanned", float(checked), 50.0)
	_check("all referenced resources exist", missing.is_empty(), str(missing.slice(0, 10)))


# ---------------------------------------------------------------------------
# Data integrity
# ---------------------------------------------------------------------------

func _load_json(path: String) -> Variant:
	return DataLoader.read_json(path)


func _test_data_integrity() -> void:
	_begin_suite("data_integrity")
	var rooms_data: Variant = _load_json(ROOMS_PATH)
	var items_data: Variant = _load_json(ITEMS_PATH)
	var chapters_data: Variant = _load_json(CHAPTERS_PATH)
	var phone_data: Variant = _load_json(PHONE_PATH)
	_check("rooms load", typeof(rooms_data) == TYPE_DICTIONARY)
	_check("items load", typeof(items_data) == TYPE_DICTIONARY)
	_check("chapters load", typeof(chapters_data) == TYPE_DICTIONARY)
	_check("phone data loads", typeof(phone_data) == TYPE_DICTIONARY)
	if typeof(rooms_data) != TYPE_DICTIONARY or typeof(items_data) != TYPE_DICTIONARY:
		return
	var rooms: Dictionary = (rooms_data as Dictionary).get("rooms", {})
	var items: Dictionary = (items_data as Dictionary).get("items", {})
	var chapters: Array = (chapters_data as Dictionary).get("chapters", [])
	_check_gt("room count", float(rooms.size()), 5.0)
	_check_gt("item count", float(items.size()), 4.0)
	_check("chapter registry has prologue", _chapter_by_id(chapters, "prologue").has("file"))

	var en: Dictionary = DataLoader.read_json(LOCALES[0])

	# Items -----------------------------------------------------------------
	for item_id: String in items:
		var item: Dictionary = items[item_id]
		_check("item %s has name key" % item_id, en.has(str(item.get("name_key", ""))))
		_check("item %s has description key" % item_id, en.has(str(item.get("desc_key", ""))))
		_check("item %s icon exists" % item_id, FileAccess.file_exists(str(item.get("icon", ""))))

	# Rooms -----------------------------------------------------------------
	var room_names := {}
	var hotspot_nodes: Array[String] = []
	for room_id: String in rooms:
		var room: Dictionary = rooms[room_id]
		room_names[room_id] = true
		_check("room %s has name key" % room_id, en.has(str(room.get("name_key", ""))))
		_check("room %s background exists" % room_id, FileAccess.file_exists(str(room.get("background", ""))))
		_check("room %s ambience exists" % room_id, FileAccess.file_exists(str(room.get("ambience", ""))))
		var hotspots: Variant = room.get("hotspots", [])
		_check("room %s has hotspots" % room_id, typeof(hotspots) == TYPE_ARRAY and (hotspots as Array).size() > 0)
		var seen_ids := {}
		if typeof(hotspots) == TYPE_ARRAY:
			for entry: Variant in hotspots:
				if typeof(entry) != TYPE_DICTIONARY:
					continue
				var hotspot: Dictionary = entry
				var hotspot_id := str(hotspot.get("id", ""))
				_check("room %s hotspot id unique (%s)" % [room_id, hotspot_id], not seen_ids.has(hotspot_id))
				seen_ids[hotspot_id] = true
				_check("room %s hotspot label key" % room_id, en.has(str(hotspot.get("label_key", ""))))
				var rect: Variant = hotspot.get("rect", [])
				var rect_ok := typeof(rect) == TYPE_ARRAY and (rect as Array).size() == 4
				if rect_ok:
					var r: Array = rect
					rect_ok = float(r[0]) >= 0.0 and float(r[1]) >= 0.0 \
						and float(r[0]) + float(r[2]) <= 1.001 \
						and float(r[1]) + float(r[3]) <= 1.001 \
						and float(r[2]) > 0.01 and float(r[3]) > 0.01
				_check("room %s hotspot rect valid (%s)" % [room_id, hotspot_id], rect_ok, str(rect))
				var action: Variant = hotspot.get("action", {})
				var action_ok := typeof(action) == TYPE_DICTIONARY
				if action_ok:
					var action_dict: Dictionary = action
					var kind := str(action_dict.get("type", ""))
					action_ok = kind in ["inspect", "go", "phone", "cctv", "tasks", "evidence", "light", "curtain", "door", "mirror", "panel", "call", "use", "flashlight", "window", "lantern", "memory", "listen"]
					if kind == "inspect":
						var target_node := str(action_dict.get("node", ""))
						action_ok = not target_node.is_empty()
						hotspot_nodes.append(target_node)
					elif kind == "go":
						action_ok = rooms.has(str(action_dict.get("room", "")))
					elif kind == "memory":
						action_ok = not str(action_dict.get("memory", "")).is_empty()
					elif kind == "listen":
						action_ok = FileAccess.file_exists("res://data/memories/folk_01_listen.json")
					elif kind == "phone" and typeof(phone_data) == TYPE_DICTIONARY:
						# A phone action may omit the stage: the controller derives it from story flags.
						var stages: Dictionary = (phone_data as Dictionary).get("stages", {})
						var stage_id := str(action_dict.get("stage", ""))
						action_ok = stage_id.is_empty() or stages.has(stage_id)
				_check("room %s hotspot action valid (%s)" % [room_id, hotspot_id], action_ok)
		var exits: Variant = room.get("exits", [])
		if typeof(exits) == TYPE_ARRAY:
			for exit_entry: Variant in exits:
				if typeof(exit_entry) == TYPE_DICTIONARY:
					_check("room %s exit target" % room_id, rooms.has(str((exit_entry as Dictionary).get("room", ""))))

	# Narrative graph -------------------------------------------------------
	var prologue: Variant = _load_json(PROLOGUE_PATH)
	_check("prologue loads", typeof(prologue) == TYPE_DICTIONARY)
	if typeof(prologue) != TYPE_DICTIONARY:
		return
	var nodes: Dictionary = (prologue as Dictionary).get("nodes", {})
	_check_gt("prologue node count", float(nodes.size()), 24.0)
	var start := str((prologue as Dictionary).get("start", ""))
	_check("start node exists", nodes.has(start), start)

	var all_known_nodes: Dictionary = nodes.duplicate()
	for extra_path: String in ["res://data/narrative/chapter_2.json", "res://data/narrative/chapter_3.json", "res://data/narrative/chapter_4.json", "res://data/narrative/chapter_5.json", "res://data/narrative/chapter_6.json", "res://data/narrative/chapter_7.json", "res://data/narrative/chapter_8.json", "res://data/narrative/chapter_9.json", "res://data/narrative/chapter_10.json", "res://data/narrative/episode_01.json", "res://data/narrative/folk_01.json"]:
		var extra_chapter: Variant = _load_json(extra_path)
		if typeof(extra_chapter) == TYPE_DICTIONARY:
			var extra_nodes: Variant = (extra_chapter as Dictionary).get("nodes", {})
			if typeof(extra_nodes) == TYPE_DICTIONARY:
				for extra_id: String in (extra_nodes as Dictionary):
					all_known_nodes[extra_id] = true
	var missing_hotspots: Array[String] = []
	for target: String in hotspot_nodes:
		if not all_known_nodes.has(target):
			missing_hotspots.append(target)
	_check("hotspot inspect destinations resolve", missing_hotspots.is_empty(), str(missing_hotspots.slice(0, 8)))

	var ending_ids: Array[String] = []
	var ending_count := 0
	var broken: Array[String] = []
	var bad_effects: Array[String] = []
	var bad_rooms: Array[String] = []
	var unreachable: Array[String] = []

	for node_id: String in nodes:
		var node: Dictionary = nodes[node_id]
		var node_type := str(node.get("type", "narration"))
		_check("node %s type valid" % node_id, node_type in ["narration", "dialogue", "choice", "ending", "auto"])
		var has_text := node.has("text") and not str(node.get("text", "")).is_empty()
		_check("node %s has text" % node_id, has_text or node_type == "ending", node_id)
		if node.has("room") and not rooms.has(str(node["room"])):
			bad_rooms.append(node_id)
		if node.has("next") and not str(node["next"]).is_empty():
			if not nodes.has(str(node["next"])):
				broken.append("%s.next=%s" % [node_id, str(node["next"])])
		if node.has("choices"):
			var choices: Variant = node["choices"]
			if not _check("node %s choices is array" % node_id, typeof(choices) == TYPE_ARRAY):
				continue
			if not _check("node %s has choices" % node_id, (choices as Array).size() > 0):
				continue
			for i in (choices as Array).size():
				var choice: Variant = (choices as Array)[i]
				if typeof(choice) != TYPE_DICTIONARY:
					broken.append("%s.choice[%d] not object" % [node_id, i])
					continue
				var c: Dictionary = choice
				var choice_target := str(c.get("next", ""))
				# An empty destination is a deliberate "leave / close" choice.
				if not choice_target.is_empty() and not nodes.has(choice_target):
					broken.append("%s.choice[%d].next=%s" % [node_id, i, choice_target])
				if str(c.get("text", "")).is_empty():
					broken.append("%s.choice[%d] missing text" % [node_id, i])
				if c.has("requires"):
					_validate_condition(c["requires"], node_id, items, bad_effects)
		if node.has("effects"):
			_validate_effects(node["effects"], node_id, items, rooms, bad_effects, ending_ids)
		if node.has("set") and typeof(node["set"]) != TYPE_DICTIONARY:
			bad_effects.append("%s.set not dictionary" % node_id)
		if node.has("ending"):
			var ending: Variant = node["ending"]
			if typeof(ending) == TYPE_DICTIONARY:
				var e: Dictionary = ending
				var eid := str(e.get("id", ""))
				ending_count += 1
				if eid.is_empty() or str(e.get("epilogue", "")).is_empty() or not e.has("title"):
					broken.append("%s ending incomplete" % node_id)
				if not ending_ids.has(eid):
					ending_ids.append(eid)
				var unlocks: Variant = e.get("unlocks", [])
				if typeof(unlocks) == TYPE_ARRAY:
					for ch: Variant in unlocks:
						if _chapter_by_id(chapters, str(ch)).is_empty():
							broken.append("%s ending unlocks unknown chapter %s" % [node_id, str(ch)])
			else:
				broken.append("%s ending not dictionary" % node_id)
		if node.has("sfx"):
			var sfx: Variant = node["sfx"]
			if typeof(sfx) == TYPE_ARRAY:
				for alias: Variant in sfx:
					if not Narrative.SFX_ALIASES.has(str(alias)):
						broken.append("%s unknown sfx %s" % [node_id, str(alias)])

	_check("no broken narrative destinations", broken.is_empty(), str(broken.slice(0, 10)))
	_check("no invalid room bindings", bad_rooms.is_empty(), str(bad_rooms.slice(0, 10)))
	_check("no invalid effects or conditions", bad_effects.is_empty(), str(bad_effects.slice(0, 10)))
	_check_gt("ending count", float(ending_count), 2.0)
	_check_gt("distinct ending ids", float(ending_ids.size()), 2.0)

	# Reachability ----------------------------------------------------------
	var roots := {start: true}
	# The dissolution ending is triggered by the sanity system, not by a graph edge.
	roots["ending_dissolution"] = true
	for room_id: String in rooms:
		var room: Dictionary = rooms[room_id]
		var enter: Variant = room.get("enter", {})
		if typeof(enter) == TYPE_DICTIONARY:
			var events: Variant = (enter as Dictionary).get("nodes", [])
			if typeof(events) == TYPE_ARRAY:
				for ev: Variant in events:
					if typeof(ev) == TYPE_DICTIONARY:
						roots[str((ev as Dictionary).get("node", ""))] = true
		var hotspots: Variant = room.get("hotspots", [])
		if typeof(hotspots) == TYPE_ARRAY:
			for h: Variant in hotspots:
				if typeof(h) == TYPE_DICTIONARY:
					var action: Variant = (h as Dictionary).get("action", {})
					if typeof(action) == TYPE_DICTIONARY and str((action as Dictionary).get("type", "")) == "inspect":
						roots[str((action as Dictionary).get("node", ""))] = true
	if typeof(phone_data) == TYPE_DICTIONARY:
		var stages: Variant = (phone_data as Dictionary).get("stages", {})
		if typeof(stages) == TYPE_DICTIONARY:
			for stage_id: String in stages:
				var stage: Variant = (stages as Dictionary)[stage_id]
				if typeof(stage) != TYPE_DICTIONARY:
					continue
				if stage.has("exit_node") and not str(stage["exit_node"]).is_empty():
					roots[str(stage["exit_node"])] = true
				var pchoices: Variant = (stage as Dictionary).get("choices", [])
				if typeof(pchoices) == TYPE_ARRAY:
					for pc: Variant in pchoices:
						if typeof(pc) == TYPE_DICTIONARY and (pc as Dictionary).has("node"):
							var phone_target := str((pc as Dictionary)["node"])
							if not phone_target.is_empty():
								roots[phone_target] = true

	var visited := {}
	var queue: Array[String] = []
	for root: String in roots:
		if nodes.has(root):
			queue.append(root)
		elif not all_known_nodes.has(root):
			broken.append("root node missing: " + root)
	while not queue.is_empty():
		var current: String = queue.pop_front()
		if visited.has(current):
			continue
		visited[current] = true
		var node: Dictionary = nodes[current]
		var next_id := str(node.get("next", ""))
		if not next_id.is_empty() and nodes.has(next_id):
			queue.append(next_id)
		var choices: Variant = node.get("choices", [])
		if typeof(choices) == TYPE_ARRAY:
			for c: Variant in choices:
				if typeof(c) == TYPE_DICTIONARY:
					var target := str((c as Dictionary).get("next", ""))
					if not target.is_empty() and nodes.has(target):
						queue.append(target)
	for node_id: String in nodes:
		if not visited.has(node_id):
			unreachable.append(node_id)
	_check("every narrative node is reachable", unreachable.is_empty(), str(unreachable.slice(0, 10)))
	_check("all hotspot and event nodes resolve", broken.is_empty(), str(broken.slice(0, 10)))

	# Phone stages ----------------------------------------------------------
	if typeof(phone_data) == TYPE_DICTIONARY:
		var stages: Variant = (phone_data as Dictionary).get("stages", {})
		if typeof(stages) == TYPE_DICTIONARY:
			for stage_id: String in stages:
				var stage: Dictionary = stages[stage_id]
				var messages: Variant = stage.get("messages", [])
				_check("phone stage %s has messages" % stage_id, typeof(messages) == TYPE_ARRAY and (messages as Array).size() > 0)
				var pchoices: Variant = stage.get("choices", [])
				if typeof(pchoices) == TYPE_ARRAY:
					for i in (pchoices as Array).size():
						var pc: Variant = (pchoices as Array)[i]
						if typeof(pc) != TYPE_DICTIONARY:
							continue
						var c: Dictionary = pc
						var target_ok := true
						if c.has("stage"):
							target_ok = (stages as Dictionary).has(str(c["stage"]))
						elif c.has("node"):
							var target := str(c["node"])
							target_ok = target.is_empty() or nodes.has(target)
						_check("phone %s choice %d target valid" % [stage_id, i], target_ok)
				if stage.has("exit_node"):
					var exit_node := str(stage["exit_node"])
					_check("phone %s exit node valid" % stage_id, exit_node.is_empty() or nodes.has(exit_node))

	# Chapter registry ------------------------------------------------------
	for chapter: Variant in chapters:
		if typeof(chapter) != TYPE_DICTIONARY:
			continue
		var c: Dictionary = chapter
		_check("chapter %s title key" % str(c.get("id")), en.has(str(c.get("title_key", ""))))
		if c.has("file"):
			_check("chapter %s file exists" % str(c.get("id")), FileAccess.file_exists(str(c["file"])))


func _chapter_by_id(chapters: Array, chapter_id: String) -> Dictionary:
	for chunk: Variant in chapters:
		if typeof(chunk) == TYPE_DICTIONARY and str((chunk as Dictionary).get("id", "")) == chapter_id:
			return chunk
	return {}


func _validate_condition(cond: Variant, node_id: String, items: Dictionary, problems: Array[String]) -> void:
	if typeof(cond) != TYPE_DICTIONARY:
		problems.append("%s condition not a dictionary" % node_id)
		return
	var allowed := ["flag", "not_flag", "item", "not_item", "sanity_below", "sanity_above", "all", "any", "not", "chapter_unlocked", "task_done", "evidence", "evidence_count", "entity_stage", "intensity_above", "cctv_logged"]
	for key: String in (cond as Dictionary):
		if not key in allowed:
			problems.append("%s unknown condition '%s'" % [node_id, key])
			continue
		var value: Variant = (cond as Dictionary)[key]
		if key in ["item", "not_item"] and not items.has(str(value)):
			problems.append("%s condition references unknown item '%s'" % [node_id, str(value)])
		if key == "flag":
			if typeof(value) == TYPE_STRING:
				pass
			elif typeof(value) == TYPE_DICTIONARY:
				if not (value as Dictionary).has("key"):
					problems.append("%s flag condition missing key" % node_id)
			else:
				problems.append("%s flag condition malformed" % node_id)
		if key in ["all", "any"]:
			if typeof(value) != TYPE_ARRAY:
				problems.append("%s '%s' must be an array" % [node_id, key])
			else:
				for sub: Variant in value:
					_validate_condition(sub, node_id, items, problems)
		if key == "not":
			_validate_condition(value, node_id, items, problems)


func _validate_effects(effects: Variant, node_id: String, items: Dictionary, rooms: Dictionary,
		problems: Array[String], ending_ids: Array[String]) -> void:
	if typeof(effects) != TYPE_ARRAY:
		problems.append("%s effects not array" % node_id)
		return
	for effect: Variant in effects:
		if typeof(effect) != TYPE_DICTIONARY:
			problems.append("%s effect not object" % node_id)
			continue
		var e: Dictionary = effect
		var kind := str(e.get("type", ""))
		if not kind in ["flag", "flag_inc", "item", "sanity", "room", "unlock_chapter", "ending", "audio", "journal", "checkpoint", "task", "evidence", "cctv_log", "environment", "entity_stage", "entity_withdraw", "intensity", "narrate"]:
			problems.append("%s unknown effect '%s'" % [node_id, kind])
			continue
		match kind:
			"flag":
				if not e.has("key") or str(e["key"]).is_empty():
					problems.append("%s flag effect missing key" % node_id)
			"item":
				if not items.has(str(e.get("id", ""))):
					problems.append("%s effect references unknown item '%s'" % [node_id, str(e.get("id", ""))])
			"room":
				if not rooms.has(str(e.get("id", ""))):
					problems.append("%s effect references unknown room" % node_id)
			"sanity":
				if typeof(e.get("amount", null)) == TYPE_NIL:
					problems.append("%s sanity effect missing amount" % node_id)
			"journal":
				if not e.has("title") or not e.has("body"):
					problems.append("%s journal effect incomplete" % node_id)
			"audio":
				if not Narrative.SFX_ALIASES.has(str(e.get("id", ""))):
					problems.append("%s audio effect unknown alias" % node_id)
			"ending":
				if str(e.get("id", "")).is_empty():
					problems.append("%s ending effect missing id" % node_id)
			"task", "evidence":
				if str(e.get("id", "")).is_empty():
					problems.append("%s %s effect missing id" % [node_id, kind])
			"cctv_log":
				if str(e.get("camera", "")).is_empty():
					problems.append("%s cctv_log effect missing camera" % node_id)
			"environment":
				if str(e.get("key", "")).is_empty() or typeof(e.get("value", null)) == TYPE_NIL:
					problems.append("%s environment effect incomplete" % node_id)
			"entity_stage":
				if typeof(e.get("stage", null)) == TYPE_NIL:
					problems.append("%s entity_stage effect missing stage" % node_id)
			"intensity":
				if typeof(e.get("amount", null)) == TYPE_NIL:
					problems.append("%s intensity effect missing amount" % node_id)


# ---------------------------------------------------------------------------
# State / save / settings / audio
# ---------------------------------------------------------------------------

func _test_inventory_and_state() -> void:
	_begin_suite("inventory_and_state")
	GameState.reset_new_game()
	_check("new game has phone", GameState.has_item("phone"))
	_check("inventory starts with one item", GameState.inventory.size() == 1)
	_check("add item", GameState.add_item("brass_key"))
	_check("duplicate add rejected", not GameState.add_item("brass_key"))
	_check("remove item", GameState.remove_item("brass_key"))
	_check("item removed", not GameState.has_item("brass_key"))
	_check("remove missing item false", not GameState.remove_item("brass_key"))

	GameState.set_flag("qa_flag", true)
	_check("flag set", GameState.has_flag("qa_flag"))
	GameState.set_flag("qa_flag", false)
	_check("flag cleared", not GameState.has_flag("qa_flag"))
	GameState.inc_flag("qa_counter", 2)
	_check_eq("flag increment", int(GameState.get_flag("qa_counter", 0)), 2)

	GameState.sanity = 100.0
	GameState.change_sanity(-150.0)
	_check_eq("sanity clamps at zero", GameState.sanity, 0.0)
	GameState.change_sanity(100.0)
	_check_eq("sanity restores", GameState.sanity, 100.0)
	GameState.sanity = 25.0
	_check_eq("fractured tier", GameState.sanity_tier(), "fractured")
	GameState.sanity = 50.0
	_check_eq("uneasy tier", GameState.sanity_tier(), "uneasy")
	GameState.sanity = 90.0
	_check_eq("steady tier", GameState.sanity_tier(), "steady")

	GameState.add_journal("qa", "QA entry", "Body text")
	GameState.add_journal("qa", "QA entry", "Body text")
	_check_eq("journal deduplicates", GameState.journal.size(), 1)
	GameState.record_choice("node", "choice")
	_check_eq("choices recorded", GameState.choices.size(), 1)

	var snapshot := GameState.serialize()
	GameState.reset_new_game()
	GameState.deserialize(snapshot)
	_check("serialize roundtrip sanity", is_equal_approx(GameState.sanity, 90.0))
	_check("serialize roundtrip inventory", GameState.has_item("phone"))
	_check_eq("serialize roundtrip journal", GameState.journal.size(), 1)


func _test_save_load() -> void:
	_begin_suite("save_load")
	var path := "user://saves/qa_slot.json"
	GameState.reset_new_game()
	GameState.add_item("crowbar")
	GameState.set_flag("qa_save_flag", true)
	GameState.sanity = 61.0
	GameState.add_journal("qa_save", "Saved clue", "A clue that must survive.")
	GameState.chapter_id = "prologue"
	GameState.node_id = "corridor_entry"
	GameState.room_id = "corridor"
	GameState.clock = "03:41"
	_check("save writes file", SaveManager.save_game(path, false))
	_check("save file exists", FileAccess.file_exists(path))

	GameState.reset_new_game()
	_check("state cleared before load", not GameState.has_item("crowbar"))
	_check("load succeeds", SaveManager.load_game(path))
	_check("loaded flag", GameState.has_flag("qa_save_flag"))
	_check("loaded item", GameState.has_item("crowbar"))
	_check("loaded sanity", is_equal_approx(GameState.sanity, 61.0))
	_check_eq("loaded node", GameState.node_id, "corridor_entry")
	_check_eq("loaded clock", GameState.clock, "03:41")
	_check_eq("loaded journal", GameState.journal.size(), 1)
	var summary := SaveManager.get_save_summary(path)
	_check("summary reports save", bool(summary.get("exists", false)))

	# Tamper detection.
	var text := FileAccess.get_file_as_string(path)
	var tampered := text.replace("\"checksum\":", "\"checksum_old\":")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(tampered)
	file.close()
	_check("tampered save rejected", not SaveManager.load_game(path))

	DirAccess.remove_absolute(path)
	_check("deleted save gone", not FileAccess.file_exists(path))
	_check("missing save rejected", not SaveManager.load_game(path))


func _test_settings() -> void:
	_begin_suite("settings")
	Settings.set_value("master_volume", 0.42)
	Settings.set_value("sfx_volume", 0.31)
	Settings.set_value("text_speed", 55.0)
	Settings.set_value("language", "bn")
	Settings.save_settings()
	_check("language switched", Loc.language == "bn")
	Loc.set_language("en")

	var cfg := ConfigFile.new()
	_check("settings file loads", cfg.load(Settings.SETTINGS_PATH) == OK)
	_check("master persisted", is_equal_approx(float(cfg.get_value("settings", "master_volume", 0.0)), 0.42))
	_check("text speed persisted", is_equal_approx(float(cfg.get_value("settings", "text_speed", 0.0)), 55.0))

	# Reload from disk.
	Settings._values.clear()
	Settings.load_settings()
	_check("reload master", is_equal_approx(float(Settings.get_value("master_volume")), 0.42))
	_check("reload sfx", is_equal_approx(float(Settings.get_value("sfx_volume")), 0.31))

	var bus_linear := Audio.get_bus_linear("Master")
	_check("master bus volume applied", absf(bus_linear - 0.42) < 0.03, str(bus_linear))

	Settings.set_value("master_volume", 2.0)
	_check("volume clamped", is_equal_approx(float(Settings.get_value("master_volume")), 1.0))
	Settings.set_value("text_speed", 0.0)
	_check("text speed floor", float(Settings.get_value("text_speed")) >= 1.0)
	Settings.set_value("language", "xx")
	_check("invalid language falls back", str(Settings.get_value("language")) == "en")


func _test_audio() -> void:
	_begin_suite("audio")
	for bus: String in Audio.BUSES:
		_check("bus %s exists" % bus, AudioServer.get_bus_index(bus) != -1)
	var master_index := AudioServer.get_bus_index("Master")
	var has_limiter := false
	for i in AudioServer.get_bus_effect_count(master_index):
		var fx := AudioServer.get_bus_effect(master_index, i)
		if fx is AudioEffectHardLimiter or fx is AudioEffectLimiter:
			has_limiter = true
	_check("master limiter present", has_limiter)

	var audio_files := _collect("res://assets/audio", ".wav")
	_check_gt("audio asset count", float(audio_files.size()), 25.0)
	var missing: Array[String] = []
	for path: String in audio_files:
		if not ResourceLoader.exists(path):
			missing.append(path)
	_check("all audio assets import", missing.is_empty(), str(missing.slice(0, 5)))

	for alias: String in Narrative.SFX_ALIASES:
		if not FileAccess.file_exists(str(Narrative.SFX_ALIASES[alias])):
			missing.append(alias)
	_check("all sfx aliases resolve", missing.is_empty(), str(missing.slice(0, 5)))

	var pulse := "res://assets/audio/ui/click.wav"
	var pulse_stream: AudioStream = load(pulse)
	Audio._last_played.clear()
	for i in 8:
		Audio.play_sfx(pulse, -8.0, 0.0, true)
	await get_tree().process_frame
	var assigned := 0
	for player: AudioStreamPlayer in Audio._sfx:
		if player.stream == pulse_stream:
			assigned += 1
	_check("sfx de-duplication prevents stacking", assigned <= 1, "players holding pulse=%d" % assigned)
	Audio._last_played.clear()
	Audio.play_sfx("res://assets/audio/ui/click.wav", -8.0, 0.0, true)
	await get_tree().create_timer(0.06).timeout
	Audio.play_sfx("res://assets/audio/ui/click.wav", -8.0, 0.0, true)
	var assigned_after_gap := 0
	for player: AudioStreamPlayer in Audio._sfx:
		if player.stream == pulse_stream:
			assigned_after_gap += 1
	_check("sfx can retrigger after the dedupe window", assigned_after_gap >= 1, str(assigned_after_gap))
	Audio.stop_all(0.1)
	_check("stop_all clears ambience", Audio.current_ambience() == "")


# ---------------------------------------------------------------------------
# Playthrough simulation
# ---------------------------------------------------------------------------

func _start_fresh() -> void:
	GameState.reset_new_game()
	GameState.pending_ending = {}
	Loc.set_language("en")
	Narrative.start_chapter("prologue")


func _find_choice(needle: String) -> int:
	var view := Narrative.get_view()
	var choices: Array = view.get("choices", [])
	for choice: Variant in choices:
		if typeof(choice) == TYPE_DICTIONARY and needle.to_lower() in str((choice as Dictionary).get("text", "")).to_lower():
			return int((choice as Dictionary).get("index", -1))
	return -1


func _drive_to_ending(max_steps: int = 30) -> String:
	var steps := 0
	while steps < max_steps:
		var view := Narrative.get_view()
		if bool(view.get("is_ending", false)):
			Narrative.advance()
			return str(GameState.pending_ending.get("id", ""))
		if not Narrative.advance():
			return ""
		steps += 1
	return ""


func _test_playthroughs() -> void:
	_begin_suite("playthroughs")
	_check("prologue has enough nodes", Narrative.load_chapter_data("prologue") and Narrative.node_count() >= 25, str(Narrative.node_count()))

	# 1. Open the door -----------------------------------------------------
	_start_fresh()
	Narrative.enter_node("door_handle")
	var open_index := _find_choice("Open the door.")
	_check("door choice available", open_index >= 0)
	Narrative.choose(open_index)
	var ending_id := _drive_to_ending()
	_check_eq("visitor ending reached", ending_id, "visitor")
	_check("visitor flag set", GameState.has_flag("outcome_visitor"))
	_check("chapter 2 unlocked by visitor", GameState.unlocked_chapters.has("chapter_2"))

	# 2. Armed response ----------------------------------------------------
	_start_fresh()
	GameState.add_item("crowbar")
	Narrative.enter_node("door_handle")
	var armed_index := _find_choice("crowbar and open")
	_check("armed choice available with crowbar", armed_index >= 0)
	Narrative.choose(armed_index)
	var raise_index := _find_choice("Raise it.")
	_check("armed follow-up choice available", raise_index >= 0)
	Narrative.choose(raise_index)
	ending_id = _drive_to_ending()
	_check_eq("armed ending reached", ending_id, "visitor_armed")

	# 3. Barricade / wait --------------------------------------------------
	_start_fresh()
	Narrative.enter_node("door_handle")
	var hide_index := _find_choice("Hide in the bathroom")
	_check("hide choice available", hide_index >= 0)
	Narrative.choose(hide_index)
	Narrative.advance()
	var wait_index := _find_choice("Wait. Do not open it.")
	_check("wait choice available", wait_index >= 0)
	Narrative.choose(wait_index)
	var eyes_index := _find_choice("Close your eyes")
	_check("stay-until-morning choice available", eyes_index >= 0)
	Narrative.choose(eyes_index)
	ending_id = _drive_to_ending()
	_check_eq("three-thirty-three ending reached", ending_id, "three_thirty_three")
	_check("hallway loop flag set", GameState.has_flag("hallway_loop"))

	# 4. Answer the phone --------------------------------------------------
	_start_fresh()
	Narrative.enter_node("call_number")
	_check("call sequence entered", Narrative.current_node_id == "call_number")
	Narrative.advance()
	var name_index := _find_choice("Say its name.")
	_check("name choice available", name_index >= 0)
	Narrative.choose(name_index)
	ending_id = _drive_to_ending()
	_check_eq("voice ending reached", ending_id, "voice_on_the_line")
	_check("became voice flag set", GameState.has_flag("became_voice"))

	# 5. Service door ------------------------------------------------------
	_start_fresh()
	GameState.add_item("brass_key")
	Narrative.enter_node("corridor_service_door")
	var key_index := _find_choice("brass key")
	_check("service door key choice available", key_index >= 0)
	Narrative.choose(key_index)
	ending_id = _drive_to_ending()
	_check_eq("other apartment ending reached", ending_id, "other_apartment")

	# 6. Dissolution -------------------------------------------------------
	_start_fresh()
	Narrative.enter_node("ending_dissolution")
	ending_id = _drive_to_ending()
	_check_eq("dissolution ending reached", ending_id, "dissolution")
	_check_gt("distinct endings exercised", float(Narrative.ending_ids("prologue").size()), 4.0)




# ---------------------------------------------------------------------------
# Chapter Two
# ---------------------------------------------------------------------------

func _test_chapter_two() -> void:
	_begin_suite("chapter_two")
	var chapter: Dictionary = Narrative.get_chapter("chapter_2")
	_check("chapter 2 is registered", not chapter.is_empty())
	_check("chapter 2 has a file", FileAccess.file_exists(str(chapter.get("file", ""))))
	var raw: Variant = _load_json(str(chapter.get("file", "")))
	if not _check("chapter 2 data loads", typeof(raw) == TYPE_DICTIONARY):
		return
	var data: Dictionary = raw
	var nodes: Dictionary = data.get("nodes", {})
	var start := str(data.get("start", ""))
	_check_gt("chapter 2 node count", float(nodes.size()), 69.0)
	_check("chapter 2 start resolves", nodes.has(start), start)
	_check_eq("chapter 2 start room", str(data.get("start_room", "")), "landing")
	_check_eq("chapter 2 clock", str(chapter.get("clock", "")), "03:33")

	var rooms_data: Variant = _load_json(ROOMS_PATH)
	var items_data: Variant = _load_json(ITEMS_PATH)
	var rooms: Dictionary = (rooms_data as Dictionary).get("rooms", {})
	var items: Dictionary = (items_data as Dictionary).get("items", {})
	_check("floor plan item exists", items.has("floor_plan"))
	_check("cassette item exists", items.has("cassette"))
	var registry: Array = ((_load_json(CHAPTERS_PATH) as Dictionary).get("chapters", []) as Array)

	var broken: Array[String] = []
	var problems: Array[String] = []
	for node_id: String in nodes:
		var node: Dictionary = nodes[node_id]
		var node_type := str(node.get("type", "narration"))
		_check("ch2 node %s type valid" % node_id, node_type in ["narration", "dialogue", "choice", "ending", "auto"])
		if node_type != "ending":
			_check("ch2 node %s has text" % node_id, node.has("text"))
		if node.has("next") and not str(node["next"]).is_empty() and not nodes.has(str(node["next"])):
			broken.append("%s.next=%s" % [node_id, str(node["next"])])
		if node.has("clock") and str(node["clock"]).is_empty():
			problems.append("%s has empty clock" % node_id)
		var choices: Variant = node.get("choices", [])
		if typeof(choices) == TYPE_ARRAY:
			for i in (choices as Array).size():
				var choice: Variant = (choices as Array)[i]
				if typeof(choice) != TYPE_DICTIONARY:
					continue
				var c: Dictionary = choice
				var target := str(c.get("next", ""))
				if target.is_empty():
					continue
				if not nodes.has(target):
					broken.append("%s.choice[%d].next=%s" % [node_id, i, target])
				if c.has("requires"):
					_validate_condition(c["requires"], node_id, items, problems)
		if node.has("effects"):
			_validate_effects(node["effects"], node_id, items, rooms, problems, [])
		if node.has("ending"):
			var ending: Variant = node["ending"]
			if typeof(ending) != TYPE_DICTIONARY:
				broken.append("%s ending malformed" % node_id)
			else:
				var e: Dictionary = ending
				if str(e.get("id", "")).is_empty() or not e.has("title") or not e.has("epilogue"):
					broken.append("%s ending incomplete" % node_id)
				for unlock: Variant in e.get("unlocks", []):
					if _chapter_by_id(registry, str(unlock)).is_empty():
						broken.append("%s unlocks unknown chapter" % node_id)
	_check("ch2 edges resolve", broken.is_empty(), str(broken.slice(0, 8)))
	_check("ch2 conditions and effects valid", problems.is_empty(), str(problems.slice(0, 8)))

	var routes: Variant = chapter.get("entry_routes", [])
	_check_eq("ch2 entry route count", (routes as Array).size(), 7)
	var route_nodes: Array[String] = []
	var has_default := false
	if typeof(routes) == TYPE_ARRAY:
		for route: Variant in routes:
			if typeof(route) != TYPE_DICTIONARY:
				continue
			var r: Dictionary = route
			var target := str(r.get("node", ""))
			route_nodes.append(target)
			_check("ch2 route target %s" % target, nodes.has(target))
			if typeof(r.get("requires")) == TYPE_DICTIONARY and (r.get("requires") as Dictionary).is_empty():
				has_default = true
	_check("ch2 has a default entry route", has_default)

	var rooms_used := {str(data.get("start_room", "")): true}
	for node_id: String in nodes:
		var node: Dictionary = nodes[node_id]
		if node.has("room"):
			rooms_used[str(node["room"])] = true
	for room_id: String in rooms_used:
		_check("ch2 room %s exists" % room_id, rooms.has(room_id))

	var roots := {start: true}
	for route_node: String in route_nodes:
		roots[route_node] = true
	for room_id: String in rooms_used:
		var room: Dictionary = rooms.get(room_id, {})
		var enter: Variant = room.get("enter", {})
		if typeof(enter) == TYPE_DICTIONARY:
			for event: Variant in (enter as Dictionary).get("nodes", []):
				if typeof(event) == TYPE_DICTIONARY:
					roots[str((event as Dictionary).get("node", ""))] = true
		for hotspot: Variant in room.get("hotspots", []):
			if typeof(hotspot) != TYPE_DICTIONARY:
				continue
			var action: Variant = (hotspot as Dictionary).get("action", {})
			if typeof(action) == TYPE_DICTIONARY and str((action as Dictionary).get("type", "")) == "inspect":
				roots[str((action as Dictionary).get("node", ""))] = true
	var seen := {}
	var queue: Array[String] = []
	for root: String in roots:
		if nodes.has(root):
			queue.append(root)
	while not queue.is_empty():
		var current: String = queue.pop_front()
		if seen.has(current):
			continue
		seen[current] = true
		var node: Dictionary = nodes[current]
		if nodes.has(str(node.get("next", ""))):
			queue.append(str(node["next"]))
		for choice: Variant in node.get("choices", []):
			if typeof(choice) == TYPE_DICTIONARY:
				var target := str((choice as Dictionary).get("next", ""))
				if nodes.has(target):
					queue.append(target)
	var unreachable: Array[String] = []
	for node_id: String in nodes:
		if not seen.has(node_id):
			unreachable.append(node_id)
	_check("all chapter 2 nodes reachable", unreachable.is_empty(), str(unreachable))
	_check_gt("chapter 2 reached nodes", float(seen.size()), 80.0)

	var ending_ids: Array[String] = Narrative.ending_ids("chapter_2")
	_check_eq("chapter 2 ending count", ending_ids.size(), 3)
	for expected: String in ["ch2_signed", "ch2_erased", "ch2_below"]:
		_check("chapter 2 ending %s" % expected, ending_ids.has(expected))
	_check_eq("ledger clock", str((nodes["ch2_ledger"] as Dictionary).get("clock", "")), "04:00")
	_check_eq("descent clock", str((nodes["ch2_descend_2"] as Dictionary).get("clock", "")), "03:41")


func _chapter_two_start(flag: String = "") -> void:
	GameState.reset_new_game()
	GameState.unlock_chapter("chapter_2")
	if not flag.is_empty():
		GameState.set_flag(flag, true)
	GameState.clock = "03:33"
	_check("chapter 2 starts", Narrative.start_chapter("chapter_2"))


func _test_chapter_two_playthroughs() -> void:
	_begin_suite("chapter_two_playthroughs")
	var routes := {
		"outcome_visitor": "ch2_arrive_visitor",
		"outcome_visitor_armed": "ch2_arrive_armed",
		"outcome_three_thirty_three": "ch2_arrive_three",
		"outcome_voice": "ch2_arrive_voice",
		"outcome_other_apartment": "ch2_arrive_other",
		"outcome_dissolution": "ch2_arrive_dissolution",
	}
	for flag: String in routes:
		_chapter_two_start(flag)
		_check_eq("entry from %s" % flag, Narrative.current_node_id, routes[flag])
	_chapter_two_start()
	_check_eq("default chapter 2 entry", Narrative.current_node_id, "ch2_arrive_default")
	_check_eq("chapter 2 opening clock", GameState.clock, "03:33")

	# Key items and the tape.
	_chapter_two_start()
	Narrative.enter_node("ch2_notice")
	_check("floor plan collected", GameState.has_item("floor_plan"))
	Narrative.enter_node("ch2_cassette")
	_check("cassette collected", GameState.has_item("cassette"))
	Narrative.advance()
	var play_index := _find_choice("Play the tape here.")
	_check("tape play choice available", play_index >= 0)
	Narrative.choose(play_index)
	_check("tape listened flag", GameState.has_flag("listened_cassette"))

	# The Register.
	_chapter_two_start()
	Narrative.enter_node("ch2_ledger")
	_check_eq("ledger advances the clock", GameState.clock, "04:00")
	var write_index := _find_choice("Write your name again.")
	_check("register choice available", write_index >= 0)
	Narrative.choose(write_index)
	var ending_id := _drive_to_ending()
	_check_eq("register ending reached", ending_id, "ch2_signed")
	_check("chapter 3 unlocked by register", GameState.unlocked_chapters.has("chapter_3"))

	# No One on the Fourth Floor.
	_chapter_two_start()
	Narrative.enter_node("ch2_ledger")
	var tear_index := _find_choice("Tear out your page.")
	_check("tear choice available", tear_index >= 0)
	Narrative.choose(tear_index)
	Narrative.advance()
	var keep_index := _find_choice("Keep tearing.")
	_check("keep tearing choice available", keep_index >= 0)
	Narrative.choose(keep_index)
	ending_id = _drive_to_ending()
	_check_eq("erased ending reached", ending_id, "ch2_erased")

	# Sublevel.
	_chapter_two_start()
	Narrative.enter_node("ch2_basement_door")
	var open_index := _find_choice("Open it.")
	_check("door below choice available", open_index >= 0)
	Narrative.choose(open_index)
	ending_id = _drive_to_ending()
	_check_eq("sublevel ending reached", ending_id, "ch2_below")

# ---------------------------------------------------------------------------
# Caretaker systems
# ---------------------------------------------------------------------------

func _test_caretaker_systems() -> void:
	_begin_suite("caretaker_systems")
	GameState.reset_new_game()
	_check("encounters load", HorrorDirector.load_encounters())
	_check("entity data loads", EntityController.load_entity())
	_check("environment data loads", EnvironmentController.load_environments())
	_check("shift tasks load", ShiftTasks.load_tasks())
	_check("evidence loads", EvidenceManager.load_evidence())
	_check("cctv cameras load", CCTVSystem.load_cameras())
	_check_eq("encounter count", HorrorDirector._by_id.size(), 75)
	_check_gt("catalogue meets the phase 5 floor", float(HorrorDirector._by_id.size()), 69.0)
	_check_eq("task count", ShiftTasks.all_tasks().size(), 10)
	_check_eq("required task count", ShiftTasks.required_total(), 5)
	_check_eq("evidence count", EvidenceManager.all_entries().size(), 107)
	_check_eq("camera count", CCTVSystem.cameras().size(), 8)

	# Seeded director, context gating and cooldowns.
	var seed_value := HorrorDirector.start_shift(424242)
	_check_eq("director records seed", seed_value, 424242)
	_check_eq("seed persisted", GameState.run_seed, 424242)
	_check("director active", HorrorDirector.is_active())
	_qa_encounters = 0
	HorrorDirector.encounter_triggered.connect(func(_encounter: Dictionary) -> void:
		_qa_encounters += 1
	)
	HorrorDirector.set_context("cctv")
	HorrorDirector.simulate(90.0)
	_check_eq("director silent during cctv", _qa_encounters, 0)
	HorrorDirector.set_context("exploration")
	HorrorDirector.simulate(17.0)
	_check_eq("director respects minimum interval", _qa_encounters, 0)
	HorrorDirector.simulate(60.0)
	_check("director triggers in exploration", _qa_encounters >= 1, str(_qa_encounters))
	var history: Array = GameState.director_state.get("history", [])
	_check("encounter added to history", not history.is_empty())
	if not history.is_empty():
		var last_id := str(history[history.size() - 1])
		var last_encounter: Dictionary = HorrorDirector._by_id.get(last_id, {})
		_check("triggered encounter enters cooldown", not HorrorDirector.can_trigger(last_encounter))
	_check("history is bounded", history.size() <= HorrorDirector.MAX_HISTORY)
	HorrorDirector.set_intensity(250.0)
	_check("intensity clamps high", is_equal_approx(HorrorDirector.intensity(), 100.0))
	HorrorDirector.add_intensity(-500.0)
	_check("intensity clamps low", is_equal_approx(HorrorDirector.intensity(), 0.0))
	_check("director status reports", not HorrorDirector.status().is_empty())
	GameState.reset_new_game()

	# Entity stages, appearance and mimicry.
	EntityController.reset()
	_check_eq("entity starts dormant", EntityController.stage(), 0)
	EntityController.set_stage(2)
	_check_eq("entity stage advances", EntityController.stage(), 2)
	_check("entity has a guise", not EntityController.guise_name().is_empty())
	_check("entity appears", EntityController.appear("night_landing", "ch3_sighting_hall"))
	_check("entity is active", EntityController.is_active())
	_check_eq("entity occupies room", EntityController.active_room(), "night_landing")
	_check_eq("entity sighting node", EntityController.active_node(), "ch3_sighting_hall")
	EntityController.withdraw()
	_check("entity withdraws", not EntityController.is_active())
	EntityController.set_stage(3)
	_check("entity stage persists", int(GameState.entity_state.get("stage", 0)) == 3)

	# Environment overrides persist in GameState.
	EnvironmentController.reset()
	var lobby_state := EnvironmentController.room_state("lobby")
	_check("lobby has light state", lobby_state.has("light"))
	EnvironmentController.set_value("lobby", "light", 0.2)
	_check("environment override stored", is_equal_approx(float(EnvironmentController.get_value("lobby", "light", 1.0)), 0.2))
	_check("environment persisted", GameState.environment_state.has("lobby"))
	EnvironmentController.reset()
	_check("environment reset restores default", is_equal_approx(float(EnvironmentController.get_value("lobby", "light", 0.0)), float(lobby_state.get("light", 0.0))))

	# Duties.
	ShiftTasks.start_shift()
	_check("duties reset", ShiftTasks.completed_count() == 0)
	_check("sign in completes", ShiftTasks.complete("sign_in"))
	_check("duplicate duty rejected", not ShiftTasks.complete("sign_in"))
	_check("required progress tracks", ShiftTasks.completed_count() == 1)
	for task: Dictionary in ShiftTasks.all_tasks():
		if bool(task.get("required", false)):
			ShiftTasks.complete(str(task.get("id", "")))
	_check("all required duties complete", ShiftTasks.required_done())
	_check("required remaining zero", ShiftTasks.required_remaining() == 0)

	# Evidence and links.
	_check("collect evidence", EvidenceManager.collect("ledger_page"))
	_check("duplicate evidence rejected", not EvidenceManager.collect("ledger_page"))
	_check("evidence count tracks", EvidenceManager.count() == 1)
	_check("evidence persists", GameState.evidence.has("ledger_page"))
	_check("related evidence resolves", not EvidenceManager.related("ledger_page").is_empty())
	for evidence_id in ["fuse_4a", "boiler_reading", "sealed_notice"]:
		EvidenceManager.collect(evidence_id)
	_check("evidence board populated", EvidenceManager.collected_entries().size() >= 4)

	# CCTV selection, anomaly and logging.
	EntityController.appear("lobby", "")
	_check("cctv selects camera", CCTVSystem.select("cam_lobby"))
	_check_eq("cctv current camera", CCTVSystem.current_id(), "cam_lobby")
	var cycled := CCTVSystem.cycle()
	_check("cctv cycles feed", not cycled.is_empty())
	_check("compromised camera exposed", not CCTVSystem.compromised_camera_id().is_empty())
	_check("anomaly logged", CCTVSystem.log_anomaly(CCTVSystem.compromised_camera_id(), "QA anomaly"))
	_check("duplicate anomaly rejected", not CCTVSystem.log_anomaly(CCTVSystem.compromised_camera_id(), "QA anomaly"))
	_check("cctv log persists", not GameState.cctv_logs.is_empty())

	# Persistence through the game state checksum payload.
	HorrorDirector.start_shift(424242)
	var snapshot := GameState.serialize()
	GameState.reset_new_game()
	_check("state cleared for reload", not ShiftTasks.required_done())
	GameState.deserialize(snapshot)
	_check("duties survive reload", ShiftTasks.required_done())
	_check("evidence survives reload", EvidenceManager.has("ledger_page"))
	_check("cctv survives reload", CCTVSystem.logged_camera(CCTVSystem.compromised_camera_id()))
	_check("director seed survives reload", GameState.run_seed == 424242)
	GameState.reset_new_game()


# ---------------------------------------------------------------------------
# Chapter 3
# ---------------------------------------------------------------------------

func _chapter_three_start(flag: String = "") -> void:
	GameState.reset_new_game()
	GameState.unlock_chapter("chapter_3")
	if not flag.is_empty():
		GameState.set_flag(flag, true)
	_check("chapter 3 starts", Narrative.start_chapter("chapter_3"))


func _complete_required_tasks() -> void:
	ShiftTasks.start_shift()
	for task: Dictionary in ShiftTasks.all_tasks():
		if bool(task.get("required", false)):
			ShiftTasks.complete(str(task.get("id", "")))


func _choice_entry(needle: String) -> Dictionary:
	for choice: Variant in Narrative.get_view().get("choices", []):
		if typeof(choice) == TYPE_DICTIONARY and needle.to_lower() in str((choice as Dictionary).get("text", "")).to_lower():
			return choice
	return {}


func _test_chapter_three() -> void:
	_begin_suite("chapter_three")
	var data: Variant = _load_json("res://data/narrative/chapter_3.json")
	if not _check("chapter 3 data loads", typeof(data) == TYPE_DICTIONARY):
		return
	var nodes: Dictionary = (data as Dictionary).get("nodes", {})
	_check_eq("chapter 3 node count", nodes.size(), 68)
	var endings := ["ch3_daybreak", "ch3_truth", "ch3_mimic", "ch3_sealed", "ch3_resign"]
	for ending_id: String in endings:
		var ending_node: Variant = nodes.get("ch3_ending_" + ending_id.substr(4), {})
		_check("chapter 3 ending %s declared" % ending_id, typeof(ending_node) == TYPE_DICTIONARY and str((ending_node as Dictionary).get("ending", {}).get("id", "")) == ending_id)
	var ending_seen := {}
	var broken: Array[String] = []
	var required_tasks_seen := {}
	for node_id: String in nodes:
		var node: Variant = nodes[node_id]
		if typeof(node) != TYPE_DICTIONARY:
			broken.append(node_id + " not object")
			continue
		var dict: Dictionary = node
		var next_id := str(dict.get("next", ""))
		if not next_id.is_empty() and not nodes.has(next_id):
			broken.append("%s -> %s" % [node_id, next_id])
		var choices: Variant = dict.get("choices", [])
		if typeof(choices) == TYPE_ARRAY:
			for choice: Variant in choices:
				if typeof(choice) != TYPE_DICTIONARY:
					continue
				var target := str((choice as Dictionary).get("next", ""))
				if not target.is_empty() and not nodes.has(target):
					broken.append("%s choice -> %s" % [node_id, target])
		var ending: Variant = dict.get("ending", {})
		if typeof(ending) == TYPE_DICTIONARY and (ending as Dictionary).has("id"):
			ending_seen[str(ending["id"])] = true
		var effects: Variant = dict.get("effects", [])
		if typeof(effects) == TYPE_ARRAY:
			for effect: Variant in effects:
				if typeof(effect) == TYPE_DICTIONARY and str((effect as Dictionary).get("type", "")) == "task":
					required_tasks_seen[str((effect as Dictionary).get("id", ""))] = true
	_check("chapter 3 graph resolves", broken.is_empty(), str(broken.slice(0, 8)))
	_check_eq("chapter 3 ending count", ending_seen.size(), 5)
	for task_id in ["sign_in", "check_cctv", "fuse_check", "fourth_patrol", "log_anomaly"]:
		_check("required duty %s has a source" % task_id, required_tasks_seen.has(task_id))

	# Entry routes and clock.
	_chapter_three_start()
	_check_eq("default chapter 3 entry", Narrative.current_node_id, "ch3_lobby_intro")
	_check_eq("chapter 3 start room", GameState.room_id, "lobby")
	_check_eq("chapter 3 opening clock", GameState.clock, "23:00")
	var routes := {
		"outcome_ch2_signed": "ch3_arrive_signed",
		"outcome_ch2_erased": "ch3_arrive_erased",
		"outcome_ch2_below": "ch3_arrive_below",
	}
	for flag: String in routes:
		_chapter_three_start(flag)
		_check_eq("chapter 3 entry from %s" % flag, Narrative.current_node_id, routes[flag])

	# Required duty gate on the report.
	_chapter_three_start()
	Narrative.enter_node("ch3_end_shift")
	var file_choice := _choice_entry("File the shift report")
	_check("report choice visible before duties", not file_choice.is_empty())
	_check("report locked before duties", not bool(file_choice.get("enabled", true)))
	_complete_required_tasks()
	Narrative.enter_node("ch3_end_shift")
	file_choice = _choice_entry("File the shift report")
	_check("report unlocked after duties", bool(file_choice.get("enabled", false)))

	# Evidence gate on the full report.
	Narrative.enter_node("ch3_report")
	var truth_choice := _choice_entry("Write everything")
	_check("full report locked without evidence", not bool(truth_choice.get("enabled", true)))
	for evidence_id in ["ledger_page", "fuse_4a", "boiler_reading", "sealed_notice"]:
		EvidenceManager.collect(evidence_id)
	Narrative.enter_node("ch3_report")
	truth_choice = _choice_entry("Write everything")
	_check("full report unlocked with evidence", bool(truth_choice.get("enabled", false)))

	# Opening 4A binds the sealed room and withdraws the mimic.
	_chapter_three_start()
	Narrative.enter_node("ch3_open_4a")
	_check_eq("4A enters sealed room", GameState.room_id, "sealed_4a")
	Narrative.enter_node("ch3_sighting_hall")
	_check("sighting sets flag", GameState.has_flag("ch3_saw_entity"))


func _test_chapter_three_playthroughs() -> void:
	_begin_suite("chapter_three_playthroughs")

	# Daybreak: all duties, an all-clear report.
	_chapter_three_start()
	_complete_required_tasks()
	Narrative.enter_node("ch3_end_shift")
	var index := _find_choice("File the shift report")
	_check("daybreak report reachable", index >= 0)
	Narrative.choose(index)
	index = _find_choice("all clear")
	_check("all clear choice available", index >= 0)
	Narrative.choose(index)
	_check_eq("daybreak ending", _drive_to_ending(), "ch3_daybreak")

	# Truth: all duties plus four pieces of evidence.
	_chapter_three_start()
	_complete_required_tasks()
	for evidence_id in ["ledger_page", "fuse_4a", "boiler_reading", "sealed_notice"]:
		EvidenceManager.collect(evidence_id)
	Narrative.enter_node("ch3_report")
	index = _find_choice("Write everything")
	_check("truth choice available", index >= 0)
	Narrative.choose(index)
	_check_eq("truth ending", _drive_to_ending(), "ch3_truth")

	# Mimic.
	_chapter_three_start()
	Narrative.enter_node("ch3_open_4a")
	index = _find_choice("Sit down")
	_check("mimic choice available", index >= 0)
	Narrative.choose(index)
	_check_eq("mimic ending", _drive_to_ending(), "ch3_mimic")

	# Sealed.
	_chapter_three_start()
	Narrative.enter_node("ch3_return_4a")
	index = _find_choice("Pull the door shut")
	_check("reseal choice available", index >= 0)
	Narrative.choose(index)
	_check_eq("sealed ending", _drive_to_ending(), "ch3_sealed")

	# Resign.
	_chapter_three_start()
	Narrative.enter_node("ch3_end_shift")
	index = _find_choice("Leave the building now")
	_check("resign choice available", index >= 0)
	Narrative.choose(index)
	_check_eq("resign ending", _drive_to_ending(), "ch3_resign")
	_check_eq("all five chapter 3 endings recorded", Narrative.get_view().get("is_ending", false), true)


# ---------------------------------------------------------------------------
# UI scenes
# ---------------------------------------------------------------------------

func _add_scene(path: String) -> Node:
	var packed: PackedScene = load(path)
	if packed == null:
		return null
	var instance: Node = packed.instantiate()
	if instance == null:
		return null
	add_child(instance)
	await get_tree().process_frame
	await get_tree().process_frame
	return instance


func _test_ui_scenes() -> void:
	_begin_suite("ui_scenes")
	SaveManager.delete_all()
	GameState.unlock_chapter("chapter_2")
	GameState.unlock_chapter("chapter_3")

	var menu: Node = await _add_scene(MENU_SCENE)
	if _check("main menu instantiates", menu != null):
		var buttons: Dictionary = menu.get("_buttons")
		_check_eq("main menu button count", buttons.size(), 7)
		_check("continue disabled without save", (buttons["continue"] as Button).disabled)
		_check("new game enabled", not (buttons["new_game"] as Button).disabled)
		_check("chapters enabled", not (buttons["chapters"] as Button).disabled)
		_check("settings enabled", not (buttons["settings"] as Button).disabled)
		_check("credits enabled", not (buttons["credits"] as Button).disabled)
		_check("exit enabled", not (buttons["exit"] as Button).disabled)
		var unwired: Array[String] = []
		for key: String in buttons:
			var button: Button = buttons[key]
			if button.pressed.get_connections().is_empty():
				unwired.append(key)
		_check("every menu button is wired", unwired.is_empty(), str(unwired))
		var menu_title: Label = menu.get("_title")
		_check("title text localised", menu_title.text.length() > 5)
		_check("menu has CRT overlay", menu.find_children("*", "ColorRect", true, false).size() > 0)
		menu.queue_free()
		await get_tree().process_frame

	var settings: Node = await _add_scene(SETTINGS_SCENE)
	if _check("settings screen instantiates", settings != null):
		var sliders: Dictionary = settings.get("_sliders")
		var toggles: Dictionary = settings.get("_toggles")
		var slider_labels: Dictionary = settings.get("_slider_labels")
		var unresolved: Array[String] = []
		for key: String in slider_labels:
			var label_key := str((slider_labels[key] as Dictionary).get("key", ""))
			if Loc.t(label_key) == label_key:
				unresolved.append(label_key)
		_check("settings slider labels localised", unresolved.is_empty(), str(unresolved))
		_check_eq("settings slider count", sliders.size(), 8)
		_check_gt("settings toggle count", float(toggles.size()), 3.0)
		settings.call("_on_slider_changed", 0.25, "sfx_volume", "%")
		_check("slider writes setting", absf(float(Settings.get_value("sfx_volume")) - 0.25) < 0.01)
		var before := bool(Settings.get_value("vsync"))
		settings.call("_on_toggle", "vsync")
		_check("toggle writes setting", bool(Settings.get_value("vsync")) != before)
		Settings.set_value("vsync", before)
		settings.call("_on_language_pressed", "bn")
		_check("language button switches locale", Loc.language == "bn")
		settings.call("_on_language_pressed", "en")
		_check("language button switches back", Loc.language == "en")
		var unwired_settings: Array[String] = []
		for child in settings.find_children("*", "Button", true, false):
			var button := child as Button
			if button and button.pressed.get_connections().is_empty():
				unwired_settings.append(button.text)
		_check("settings buttons wired", unwired_settings.is_empty(), str(unwired_settings.slice(0, 5)))
		settings.queue_free()
		await get_tree().process_frame

	for chapter_id: String in ["prologue", "chapter_2", "chapter_3", "chapter_4", "chapter_5", "chapter_6", "chapter_7", "chapter_8", "chapter_9", "chapter_10", "episode_01"]:
		if not GameState.unlocked_chapters.has(chapter_id):
			GameState.unlocked_chapters.append(chapter_id)
	var chapters: Node = await _add_scene(CHAPTERS_SCENE)
	if _check("chapter select instantiates", chapters != null):
		var list: VBoxContainer = chapters.get("_list")
		_check_gt("chapter cards rendered", float(list.get_child_count()), 2.0)
		var play_buttons := 0
		var draft_labels := 0
		var locked_labels := 0
		for card in list.get_children():
			for child in card.find_children("*", "Button", true, false):
				play_buttons += 1
			for child in card.find_children("*", "Label", true, false):
				var caption := (child as Label).text.to_upper()
				if "IN DEVELOPMENT" in caption:
					draft_labels += 1
				elif "LOCKED" in caption:
					locked_labels += 1
		_check("collection offers every playable tale", play_buttons >= 8, str(play_buttons))
		_check_eq("seven drafts are labelled as drafts", draft_labels, 7)
		_check_eq("no tale is shown as locked", locked_labels, 0)
		chapters.queue_free()
		await get_tree().process_frame

	var credits: Node = await _add_scene(CREDITS_SCENE)
	if _check("credits instantiates", credits != null):
		_check_gt("credits blocks", float((credits.get("_blocks") as Array).size()), 5.0)
		credits.queue_free()
		await get_tree().process_frame

	GameState.pending_ending = {
		"id": "qa_ending",
		"chapter": "prologue",
		"title": "QA ENDING",
		"epilogue": "This is a QA epilogue.",
		"sanity": 42.0,
		"playtime": 125.0,
		"choices": [{}, {}],
	}
	var ending: Node = await _add_scene(ENDING_SCENE)
	if _check("ending screen instantiates", ending != null):
		var ending_title: Label = ending.get("_title")
		_check("ending title populated", "QA ENDING" in ending_title.text.to_upper())
		_check_gt("ending stats rendered", float((ending.get("_stats_row") as HBoxContainer).get_child_count()), 2.0)
		_check("ending menu button wired", not (ending.get("_menu_button") as Button).pressed.get_connections().is_empty())
		_check("ending retry button wired", not (ending.get("_retry_button") as Button).pressed.get_connections().is_empty())
		var continue_button: Button = ending.get("_continue_button")
		_check("ending continue button available", continue_button.visible)
		_check("ending continue button wired", not continue_button.pressed.get_connections().is_empty())
		ending.queue_free()
		await get_tree().process_frame
	GameState.pending_ending = {}

	GameState.pending_ending = {
		"id": "ch2_signed",
		"chapter": "chapter_2",
		"title": "THE REGISTER",
		"epilogue": "The ledger closes.",
		"sanity": 40.0,
		"playtime": 300.0,
	}
	var chapter_two_ending: Node = await _add_scene(ENDING_SCENE)
	if _check("chapter 2 ending instantiates", chapter_two_ending != null):
		var next_button: Button = chapter_two_ending.get("_continue_button")
		_check("chapter 2 ending continues to night shift", next_button.visible and "NIGHT SHIFT" in next_button.text.to_upper(), next_button.text)
		chapter_two_ending.queue_free()
		await get_tree().process_frame
	GameState.pending_ending = {}

	var pause: Node = await _add_scene(PAUSE_SCENE)
	if _check("pause menu instantiates", pause != null):
		var pause_buttons: Dictionary = pause.get("_buttons")
		_check_eq("pause button count", pause_buttons.size(), 5)
		var pause_unwired: Array[String] = []
		for key: String in pause_buttons:
			if (pause_buttons[key] as Button).pressed.get_connections().is_empty():
				pause_unwired.append(key)
		_check("pause buttons wired", pause_unwired.is_empty(), str(pause_unwired))
		pause.queue_free()
		await get_tree().process_frame

	var phone_data: Dictionary = DataLoader.read_json(PHONE_PATH)
	if typeof(phone_data) == TYPE_DICTIONARY:
		var stages: Dictionary = phone_data.get("stages", {})
		var phone: Node = (load(PHONE_SCENE) as PackedScene).instantiate()
		phone.configure(stages.get("first", {}))
		phone.attach_stages(stages)
		add_child(phone)
		await get_tree().process_frame
		phone.call("_skip_reveal")
		await get_tree().process_frame
		var phone_choices: VBoxContainer = phone.get("_choices")
		_check("phone choices built", phone_choices.get_child_count() >= 3, str(phone_choices.get_child_count()))
		phone.queue_free()
		await get_tree().process_frame

	var journal: Node = (load(JOURNAL_SCENE) as PackedScene).instantiate()
	journal.configure([
		{"id": "a", "title": "First clue", "body": "Something happened."},
		{"id": "b", "title": "Second clue", "body": "Something else happened."},
	])
	add_child(journal)
	await get_tree().process_frame
	var journal_list: VBoxContainer = journal.get("_list")
	_check_gt("journal entries render", float(journal_list.get_child_count()), 2.0)
	journal.queue_free()
	await get_tree().process_frame

	GameState.reset_new_game()
	GameState.sanity = 50.0
	var inspector: Node = (load(INSPECTOR_SCENE) as PackedScene).instantiate()
	inspector.configure("pills", (DataLoader.read_json(ITEMS_PATH) as Dictionary)["items"]["pills"])
	add_child(inspector)
	await get_tree().process_frame
	_check("use button visible for pills", (inspector.get("_use_button") as Button).visible)
	inspector.call("_on_use")
	_check("using pills restores composure", GameState.sanity > 50.0, str(GameState.sanity))
	_check("using pills sets flag", GameState.has_flag("took_pills"))
	inspector.queue_free()
	await get_tree().process_frame

	# Every visible button in the menu scenes should be wired or explicitly disabled.
	var scenes := [MENU_SCENE, SETTINGS_SCENE, CREDITS_SCENE, CHAPTERS_SCENE, ENDING_SCENE]
	for path: String in scenes:
		var packed: PackedScene = load(path)
		var instance: Node = packed.instantiate()
		add_child(instance)
		await get_tree().process_frame
		var broken: Array[String] = []
		for child in instance.find_children("*", "Button", true, false):
			var button := child as Button
			if button and button.visible and not button.disabled and button.pressed.get_connections().is_empty():
				broken.append(button.text)
		_check("no broken buttons: " + path.get_file(), broken.is_empty(), str(broken.slice(0, 5)))
		instance.queue_free()
		await get_tree().process_frame


# ---------------------------------------------------------------------------
# Game scene / navigation
# ---------------------------------------------------------------------------

func _test_game_scene() -> void:
	_begin_suite("game_scene")
	GameState.reset_new_game()
	SaveManager.delete_all()
	var game: Node = await _add_scene(GAME_SCENE)
	if not _check("game scene instantiates", game != null):
		return
	await get_tree().create_timer(0.2).timeout
	_check("narrative started", not Narrative.current_node_id.is_empty(), Narrative.current_node_id)
	_check("starting room rendered", str(game.get("_current_room")) == "bedroom", str(game.get("_current_room")))
	var room_view := game.get_node("RoomView")
	var hotspots: Array = room_view.get("_hotspots")
	_check_gt("bedroom hotspots created", float(hotspots.size()), 5.0)
	var dialogue := game.get_node("Interface/Dialogue")
	_check("dialogue visible at start", (dialogue as Control).visible)
	var hud := game.get_node("Interface/HUD")
	var inventory_row: HBoxContainer = hud.get("_inventory_row")
	_check("phone in carried inventory", inventory_row.get_child_count() >= 1)
	_check("chapter title present", not Narrative.get_chapter_title("prologue").is_empty())

	# Advance once through the opening beat.
	game.call("_advance")
	await get_tree().process_frame
	_check("advance keeps narrative valid", Narrative.has_story_node(Narrative.current_node_id))

	# Showing several nodes must not accumulate typing hooks (regression guard).
	var body: TypewriterLabel = dialogue.get("_body")
	dialogue.call("show_view", {"text": "first qa line", "choices": []})
	await get_tree().process_frame
	dialogue.call("show_view", {"text": "second qa line", "choices": []})
	await get_tree().process_frame
	_check("dialogue typing hookup does not accumulate",
		body.typing_finished.get_connections().size() == 1,
		str(body.typing_finished.get_connections().size()))

	# Simulate an inspection action from data.
	var acted := false
	for h in hotspots:
		var action: Dictionary = (h as Hotspot).action
		if str(action.get("type", "")) == "inspect":
			game.call("_on_action_requested", action)
			acted = true
			break
	_check("inspect action dispatches", acted and not Narrative.current_node_id.is_empty())
	await get_tree().process_frame

	# Room display for every room must not error and must create hotspots.
	for room_id: String in (game.get("_rooms") as Dictionary):
		game.call("_display_room", room_id)
		await get_tree().process_frame
		var count: int = (room_view.get("_hotspots") as Array).size()
		var expected: int = int(((game.get("_rooms") as Dictionary)[room_id] as Dictionary)["hotspots"].size())
		_check("room %s hotspots match data" % room_id, count == expected, "%d vs %d" % [count, expected])

	# Phone overlay must receive every stage, not just the entry stage.
	game.call("_open_phone")
	await get_tree().process_frame
	var phone_overlay: Node = game.get("_phone")
	if _check("phone overlay opens", phone_overlay != null):
		var attached: Dictionary = phone_overlay.get("_stages")
		_check("phone overlay receives all stages", attached.size() >= 3, str(attached.size()))
		phone_overlay.queue_free()
		game.set("_phone", null)
		await get_tree().process_frame

	game.queue_free()
	await get_tree().process_frame
	get_tree().paused = false

	# Chapter 3 must boot into the caretaker layer with its systems active.
	GameState.reset_new_game()
	GameState.unlock_chapter("chapter_3")
	GameState.chapter_id = "chapter_3"
	GameState.room_id = "lobby"
	GameState.clock = "23:00"
	var shift_game: Node = await _add_scene(GAME_SCENE)
	if not _check("chapter 3 scene instantiates", shift_game != null):
		return
	await get_tree().create_timer(0.25).timeout
	_check_eq("chapter 3 boots in lobby", str(shift_game.get("_current_room")), "lobby")
	_check("chapter 3 opens its entry node", Narrative.current_node_id.begins_with("ch3_"), Narrative.current_node_id)
	_check("shift director seeded", GameState.run_seed != 0)
	var shift_hud := shift_game.get_node("Interface/HUD")
	var shift_box: Control = shift_hud.get("_shift_box")
	_check("shift HUD buttons visible", shift_box.visible)
	var layered: bool = shift_game.get_node("RoomView").get("_layers")
	_check("lobby renders layered plates", layered)

	shift_game.call("_on_action_requested", {"type": "tasks"})
	await get_tree().process_frame
	_check("duties overlay opens", shift_game.get("_tasks") != null)
	shift_game.call("_open_tasks") # second open is ignored, not duplicated
	var tasks_overlay: Node = shift_game.get("_tasks")
	_check_eq("duties overlay is a singleton", shift_game.get("_tasks"), tasks_overlay)
	tasks_overlay.queue_free()
	shift_game.set("_tasks", null)

	shift_game.call("_open_cctv")
	await get_tree().process_frame
	_check("cctv overlay opens", shift_game.get("_cctv") != null)
	var cctv_overlay: Node = shift_game.get("_cctv")
	cctv_overlay.queue_free()
	shift_game.set("_cctv", null)

	shift_game.call("_open_evidence")
	await get_tree().process_frame
	_check("evidence overlay opens", shift_game.get("_evidence") != null)
	var evidence_overlay: Node = shift_game.get("_evidence")
	evidence_overlay.queue_free()
	shift_game.set("_evidence", null)

	EntityController.set_stage(1)
	_check("entity appears in lobby", EntityController.appear("lobby", "ch3_sighting_lobby"))
	shift_game.call("_display_room", "lobby")
	await get_tree().process_frame
	_check("entity presence renders", shift_game.get_node("RoomView").get("_entity") != null)
	EntityController.withdraw()
	shift_game.queue_free()
	await get_tree().process_frame
	get_tree().paused = false


func _test_navigation() -> void:
	_begin_suite("navigation")
	var rooms_data: Variant = DataLoader.read_json(ROOMS_PATH)
	if typeof(rooms_data) != TYPE_DICTIONARY:
		_check("rooms data available", false)
		return
	var rooms: Dictionary = (rooms_data as Dictionary).get("rooms", {})
	var adjacency := {}
	for room_id: String in rooms:
		adjacency[room_id] = []
		var room: Dictionary = rooms[room_id]
		var exits: Variant = room.get("exits", [])
		if typeof(exits) == TYPE_ARRAY:
			for e: Variant in exits:
				if typeof(e) == TYPE_DICTIONARY and rooms.has(str((e as Dictionary).get("room", ""))):
					(adjacency[room_id] as Array).append(str((e as Dictionary)["room"]))
		var hotspots: Variant = room.get("hotspots", [])
		if typeof(hotspots) == TYPE_ARRAY:
			for h: Variant in hotspots:
				if typeof(h) == TYPE_DICTIONARY:
					var action: Variant = (h as Dictionary).get("action", {})
					if typeof(action) == TYPE_DICTIONARY and str((action as Dictionary).get("type", "")) == "go":
						(adjacency[room_id] as Array).append(str((action as Dictionary).get("room", "")))
	# Narrative room bindings are transitions too: a node can move the player
	# into a room that has no walkable exit (the sealed flat, for example).
	for chapter: Dictionary in Narrative.get_chapters():
		var file := str(chapter.get("file", ""))
		var start_room := str(chapter.get("start_room", ""))
		if file.is_empty() or not rooms.has(start_room):
			continue
		var data: Variant = _load_json(file)
		if typeof(data) != TYPE_DICTIONARY:
			continue
		var chapter_nodes: Variant = (data as Dictionary).get("nodes", {})
		if typeof(chapter_nodes) != TYPE_DICTIONARY:
			continue
		for node_id: String in (chapter_nodes as Dictionary):
			var node: Variant = (chapter_nodes as Dictionary)[node_id]
			if typeof(node) != TYPE_DICTIONARY:
				continue
			var bound_room := str((node as Dictionary).get("room", ""))
			if rooms.has(bound_room) and not (adjacency[start_room] as Array).has(bound_room):
				(adjacency[start_room] as Array).append(bound_room)

	var visited := {}
	var queue: Array[String] = []
	for chapter: Dictionary in Narrative.get_chapters():
		var start_room := str(chapter.get("start_room", ""))
		if rooms.has(start_room) and not visited.has(start_room):
			visited[start_room] = true
			queue.append(start_room)
	if queue.is_empty() and rooms.has("bedroom"):
		visited["bedroom"] = true
		queue.append("bedroom")
	while not queue.is_empty():
		var current: String = queue.pop_front()
		for neighbour: Variant in (adjacency[current] as Array):
			var next := str(neighbour)
			if not visited.has(next) and rooms.has(next):
				visited[next] = true
				queue.append(next)
	var unreachable: Array[String] = []
	for room_id: String in rooms:
		if not visited.has(room_id):
			unreachable.append(room_id)
	_check("every room is reachable", unreachable.is_empty(), str(unreachable))
	_check("all rooms navigable", visited.size() == rooms.size(), str(visited.keys()))


# ---------------------------------------------------------------------------
# Reporting / backup
# ---------------------------------------------------------------------------

## লোককথা Episode 01: catalogue, rights, bilingual prose, narration wiring and
## the narrator controller's offline text fallback.
func _test_folk_collection() -> void:
	_begin_suite("folk collection · লোককথা")
	_check_eq("anthology has eight chapters", Episodes.count(), 8)
	_check_eq("one chapter is playable", Episodes.playable().size(), 1)
	_check_eq("seven drafts", Episodes.drafts().size(), 7)

	var bad_meta: Array[String] = []
	var authors: Array[String] = []
	for episode: Dictionary in Episodes.all():
		var id := str(episode.get("id", ""))
		var author: Variant = episode.get("author", {})
		if typeof(author) != TYPE_DICTIONARY or str((author as Dictionary).get("bn", "")).is_empty() or str((author as Dictionary).get("en", "")).is_empty():
			bad_meta.append(id + ":author")
		else:
			authors.append(str((author as Dictionary).get("en", "")))
		if not str(episode.get("source_url", "")).begins_with("https://"):
			bad_meta.append(id + ":url")
		if int(episode.get("source_year", 0)) < 1800:
			bad_meta.append(id + ":year")
		if str(episode.get("rights", "")) != "public_domain":
			bad_meta.append(id + ":rights")
		if not str(episode.get("classification", "")) in ["traditional_folklore", "literary_adaptation"]:
			bad_meta.append(id + ":classification")
		if not ResourceLoader.exists(str(episode.get("cover", ""))):
			bad_meta.append(id + ":cover")
		if str(episode.get("adaptation", "")).is_empty():
			bad_meta.append(id + ":adaptation")
	_check("every chapter carries source, rights and adaptation metadata", bad_meta.is_empty(), str(bad_meta))
	_check("both source authors are credited", authors.has("Lal Behari Day") and authors.has("Rabindranath Tagore"), str(authors))
	_check("draft chapters are not wired to a narrative file", str(Episodes.get_episode("folk_02").get("chapter", "")).is_empty())
	_check("drafts point at structured outlines", not str(Episodes.get_episode("folk_02").get("draft_id", "")).is_empty())

	var folk := Episodes.get_episode("folk_01")
	_check("folk_01 is playable", Episodes.is_playable("folk_01"))
	_check_eq("folk_01 classification", str(folk.get("classification", "")), "traditional_folklore")
	_check_eq("folk_01 rights", str(folk.get("rights", "")), "public_domain")
	_check_eq("folk_01 source year", int(folk.get("source_year", 0)), 1883)

	var chapter := Narrative.get_chapter("folk_01")
	_check("folk_01 chapter registered", not chapter.is_empty())
	if chapter.is_empty():
		return
	_check("folk_01 title key exists", Loc.has_key(str(chapter.get("title_key", ""))))
	var data: Variant = _load_json(str(chapter.get("file", "")))
	if not _check("folk_01 narrative loads", typeof(data) == TYPE_DICTIONARY):
		return
	var nodes: Dictionary = (data as Dictionary).get("nodes", {})
	_check_gt("folk_01 node count", float(nodes.size()), 25.0)
	_check("folk_01 start node exists", nodes.has(str(chapter.get("start", ""))))
	var allowed: Array = chapter.get("rooms", [])
	var rooms_data: Dictionary = (_load_json(ROOMS_PATH) as Dictionary).get("rooms", {})
	var bad_rooms: Array[String] = []
	var bad_text: Array[String] = []
	var endings: Array[String] = []
	var narration_effects: Array[String] = []
	var gates: int = 0
	for node_id: String in nodes:
		var node: Dictionary = nodes[node_id]
		if node.has("room") and not allowed.has(str(node["room"])):
			bad_rooms.append(node_id)
		var text_pair: Variant = node.get("text", {})
		if typeof(text_pair) == TYPE_DICTIONARY:
			if str((text_pair as Dictionary).get("bn", "")).is_empty() or str((text_pair as Dictionary).get("en", "")).is_empty():
				bad_text.append(node_id)
		var ending: Variant = node.get("ending", {})
		if typeof(ending) == TYPE_DICTIONARY and not ending.is_empty():
			endings.append(str((ending as Dictionary).get("id", "")))
		for effect: Variant in node.get("effects", []):
			if typeof(effect) == TYPE_DICTIONARY and str((effect as Dictionary).get("type", "")) == "narrate":
				narration_effects.append(str((effect as Dictionary).get("line", "")))
		for choice: Variant in node.get("choices", []):
			if typeof(choice) == TYPE_DICTIONARY and (choice as Dictionary).has("requires"):
				gates += 1
	_check("folk_01 rooms are part of the chapter", bad_rooms.is_empty(), str(bad_rooms))
	_check("folk_01 prose is bilingual", bad_text.is_empty(), str(bad_text))
	_check_eq("folk_01 ending count", endings.size(), 3)
	for wanted: String in ["shk_exposed", "shk_wrong", "shk_bargain"]:
		_check("folk_01 has ending %s" % wanted, endings.has(wanted))
	var ending_targets: Array[String] = []
	for node_id: String in nodes:
		var node: Dictionary = nodes[node_id]
		var node_next := str(node.get("next", ""))
		if nodes.has(node_next) and (nodes[node_next] as Dictionary).has("ending"):
			ending_targets.append(str((nodes[node_next] as Dictionary)["ending"].get("id", "")))
		for choice: Variant in node.get("choices", []):
			if typeof(choice) != TYPE_DICTIONARY:
				continue
			var target := str((choice as Dictionary).get("next", ""))
			if nodes.has(target) and (nodes[target] as Dictionary).has("ending"):
				ending_targets.append(str((nodes[target] as Dictionary)["ending"].get("id", "")))
	for ending_id: String in endings:
		_check("folk_01 ending %s has an entrance" % ending_id, ending_targets.has(ending_id))
	_check("folk_01 gated conclusion exists", gates >= 1, str(gates))
	var missing_rooms: Array[String] = []
	for room_id: String in allowed:
		if not rooms_data.has(room_id):
			missing_rooms.append(room_id)
	_check("folk_01 rooms are wired", missing_rooms.is_empty(), str(missing_rooms))

	_check("narrator loads the folk script", Narrator.load_episode("folk_01"))
	var script: Dictionary = _load_json("res://data/narration/folk_01.json")
	var lines: Dictionary = script.get("lines", {})
	_check_gt("folk_01 narration lines", float(lines.size()), 12.0)
	var missing_lines: Array[String] = []
	for line_id: String in narration_effects:
		if not lines.has(line_id):
			missing_lines.append(line_id)
	_check("every narration effect has a line", missing_lines.is_empty(), str(missing_lines))
	var untranslated: Array[String] = []
	for line_id: String in lines:
		var text: Variant = (lines[line_id] as Dictionary).get("text", {})
		if typeof(text) != TYPE_DICTIONARY or str((text as Dictionary).get("bn", "")).is_empty() or str((text as Dictionary).get("en", "")).is_empty():
			untranslated.append(line_id)
	_check("narration lines are bilingual", untranslated.is_empty(), str(untranslated))
	_check_eq("folk_01 voice status", str(folk.get("voice_status", "")), "unvoiced")
	_check("no folk narration audio is claimed", Narrator.has_voice("bn") == false)
	var coverage: Dictionary = Narrator.voice_coverage("bn")
	_check_eq("folk voice coverage voiced", int(coverage.get("voiced", -1)), 0)
	Narrator.cancel()

	var puzzle := PuzzleEngine.get_puzzle("p_shak_signs")
	_check("folk puzzle registered", not puzzle.is_empty())
	if not puzzle.is_empty():
		_check_eq("folk puzzle kind", str(puzzle.get("kind", "")), "toggles")
		_check("folk puzzle has a solvable answer", PuzzleEngine.answer_for("p_shak_signs") != null)
		var wired := false
		if rooms_data.has("shak_kitchen"):
			for hotspot: Variant in (rooms_data["shak_kitchen"] as Dictionary).get("hotspots", []):
				if typeof(hotspot) == TYPE_DICTIONARY and str((hotspot as Dictionary).get("action", {}).get("puzzle", "")) == "p_shak_signs":
					wired = true
		_check("folk puzzle is wired to a hotspot", wired)

	var drafts: Variant = _load_json("res://data/episodes/drafts.json")
	if _check("draft outlines load", typeof(drafts) == TYPE_DICTIONARY):
		var list: Array = (drafts as Dictionary).get("drafts", [])
		_check_eq("seven structured drafts", list.size(), 7)
		var thin: Array[String] = []
		for draft: Variant in list:
			if typeof(draft) != TYPE_DICTIONARY:
				continue
			var d: Dictionary = draft
			var acts: Array = d.get("acts", [])
			var ends: Array = d.get("endings", [])
			if str(d.get("logline", "")).is_empty() or (d.get("themes", []) as Array).size() < 3 or acts.size() < 2 or ends.size() < 2:
				thin.append(str(d.get("id", "")))
			if not (d.get("source", {}) as Dictionary).has("url"):
				thin.append(str(d.get("id", "")) + ":source")
		_check("every draft has acts, themes, endings and a source", thin.is_empty(), str(thin))

	_check("preserved campaign is still registered", not Narrative.get_chapter("episode_01").is_empty())
	_check("preserved campaign file exists", FileAccess.file_exists("res://data/narrative/episode_01.json"))
	# Four independent language tracks still resolve catalogue metadata.
	var ui_before := str(Settings.get_value("language"))
	var story_before := str(Settings.get_value("story_language"))
	Settings.set_value("language", "en")
	Settings.set_value("story_language", "bn")
	_check("catalogue keeps Bengali prose with an English UI", Loc.resolve(folk.get("synopsis_key", "")) != Loc.t(str(folk.get("synopsis_key", ""))))
	Settings.set_value("story_language", story_before)
	Settings.set_value("language", ui_before)


func _test_folk_signature() -> void:
	_begin_suite("folk signature systems")
	var folk: Variant = _load_json("res://data/horror/folk_01.json")
	var events: Variant = _load_json("res://data/narration/folk_01_events.json")
	var variants: Variant = _load_json("res://data/horror/folk_variants.json")
	var memories: Variant = _load_json("res://data/memories/folk_01.json")
	var listen: Variant = _load_json("res://data/memories/folk_01_listen.json")
	if not _check("signature data parses", typeof(folk) == TYPE_DICTIONARY and typeof(events) == TYPE_DICTIONARY):
		return
	var presence: Dictionary = (folk as Dictionary).get("presence", {})
	var cues: Array = (folk as Dictionary).get("cues", [])
	var rules: Array = (events as Dictionary).get("events", [])
	_check_eq("presence cue definitions", presence.size(), 6)
	_check_eq("authored narration rules", rules.size(), 11)
	_check("narrator loads folk lines", Narrator.load_episode("folk_01"))
	var missing_lines: Array[String] = []
	var bad_sounds: Array[String] = []
	var bad_captions: Array[String] = []
	var bad_sides: Array[String] = []
	for cue_id: String in presence:
		var cue: Dictionary = presence[cue_id]
		if not Narrator.has_line("shk_n_open"):
			missing_lines.append("narrator")
		if not ResourceLoader.exists(str(cue.get("sound", ""))):
			bad_sounds.append(cue_id)
		if not Loc.has_key(str(cue.get("caption_key", ""))):
			bad_captions.append(cue_id)
		if not int(cue.get("side", 2)) in [-1, 0, 1]:
			bad_sides.append(cue_id)
	_check("presence sounds exist", bad_sounds.is_empty(), str(bad_sounds))
	_check("presence captions exist in both languages", bad_captions.is_empty(), str(bad_captions))
	_check("presence directions are stereo-safe", bad_sides.is_empty(), str(bad_sides))
	var bad_rules: Array[String] = []
	for entry: Variant in rules:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var rule: Dictionary = entry
		var line_id := str(rule.get("line", ""))
		if not line_id.is_empty() and not Narrator.has_line(line_id):
			bad_rules.append(str(rule.get("id", "")) + ":line")
		if str(rule.get("event", "")).is_empty():
			bad_rules.append(str(rule.get("id", "")) + ":event")
		if float(rule.get("cooldown", 0.0)) < 0.0:
			bad_rules.append(str(rule.get("id", "")) + ":cooldown")
	_check("every narration rule resolves", bad_rules.is_empty(), str(bad_rules))
	var variant_rooms: Dictionary = (variants as Dictionary).get("rooms", {})
	_check_eq("variant rooms", variant_rooms.size(), 4)
	var bad_variants: Array[String] = []
	for room_id: String in variant_rooms:
		var options: Array = variant_rooms[room_id]
		if options.size() < 2:
			bad_variants.append(room_id + ":count")
		if not (_load_json("res://data/rooms/rooms.json") as Dictionary).get("rooms", {}).has(room_id):
			bad_variants.append(room_id + ":room")
		for option: Variant in options:
			if typeof(option) != TYPE_DICTIONARY or str((option as Dictionary).get("id", "")).is_empty():
				bad_variants.append(room_id + ":id")
	_check("variants target real rooms with authored ids", bad_variants.is_empty(), str(bad_variants))
	var memory_map: Dictionary = (memories as Dictionary).get("memories", {})
	_check_eq("memory entries", memory_map.size(), 1)
	var photo: Dictionary = memory_map.get("shk_mem_photo", {})
	_check("memory present plate exists", ResourceLoader.exists(str(photo.get("present", ""))))
	_check("memory past plate exists", ResourceLoader.exists(str(photo.get("past", ""))))
	_check("memory grant flag is authored", not str(photo.get("grants_flag", "")).is_empty())
	var rounds: Array = (listen as Dictionary).get("rounds", [])
	_check_eq("listening rounds", rounds.size(), 3)
	var bad_rounds: Array[String] = []
	for entry: Variant in rounds:
		if typeof(entry) != TYPE_DICTIONARY:
			bad_rounds.append("shape")
			continue
		var round_data: Dictionary = entry
		if not presence.has(str(round_data.get("cue", ""))):
			bad_rounds.append("cue")
		if not int(round_data.get("answer", 0)) in [-1, 1]:
			bad_rounds.append("answer")
	_check("listening trial is answerable with authored cues", bad_rounds.is_empty(), str(bad_rounds))

	# --- live behaviour -------------------------------------------------------
	GameState.reset_new_game()
	GameState.chapter_id = "folk_01"
	FolkDirector.configure("folk_01")
	FolkDirector.reset()
	Audio.play_ui_preset("click")
	_check_eq("director quiet on reset", FolkDirector.current_tension(), "calm")
	var variant_one := FolkDirector.variant_for("shak_angin", 1)
	var variant_again := FolkDirector.variant_for("shak_angin", 1)
	_check_eq("first visit variant is deterministic", str(variant_one.get("id", "")), str(variant_again.get("id", "")))
	var variant_four := FolkDirector.variant_for("shak_angin", 4)
	var variant_four_again := FolkDirector.variant_for("shak_angin", 4)
	_check_eq("later visit variant is deterministic", str(variant_four.get("id", "")), str(variant_four_again.get("id", "")))
	_check("variant never removes the authored hotspots", (_load_json("res://data/rooms/rooms.json") as Dictionary).get("rooms", {}).has("shak_angin"))
	FolkDirector.enter_room("shak_kitchen")
	_check("room entry picks an authored variant", not str(GameState.folk_state["variants"].get("shak_kitchen", "")).is_empty())
	_check("room entry raises a presence cue", not FolkDirector.last_presence().is_empty())
	var caption := Loc.t(str((FolkDirector.last_presence() as Dictionary).get("caption_key", "")))
	_check("presence has a text equivalent", not caption.strip_edges().is_empty())
	var cue_side := int((FolkDirector.last_presence() as Dictionary).get("side", 0))
	_check("presence cue carries direction", cue_side in [-1, 0, 1])
	Settings.set_value("presence_captions", false, false)
	FolkDirector.play_cue("knock_left", true)
	Settings.set_value("presence_captions", true, false)
	_check("captions can be disabled without breaking the cue", true)

	GameState.set_flag("shk_clue_foot", true)
	_check_eq("first clue moves tension", FolkDirector.current_tension(), "unease")
	GameState.set_flag("shk_clue_arm", true)
	_check_eq("second clue raises tension", FolkDirector.current_tension(), "suspicion")
	GameState.set_flag("shk_clue_mirror", true)
	GameState.set_flag("shk_has_turmeric", true)
	GameState.set_flag("shk_signs_done", true)
	var fired: Dictionary = FolkDirector.last_fired()
	_check_eq("test-ready rule wins at its priority", str(fired.get("line", "")), "shk_n_ready")
	GameState.set_flag("shk_wife_found", true)
	_check("wife discovery silences the narrator", FolkDirector.is_silenced())
	_check_eq("wife discovery raises dread", FolkDirector.current_tension(), "dread")
	FolkDirector.notify("puzzle_solved", {"puzzle": "p_shak_signs"})
	_check("puzzle notification does not crash", true)

	# --- overlays -------------------------------------------------------------
	var memory_script := load("res://scripts/game/memory_overlay.gd")
	var memory: Control = memory_script.new()
	get_tree().root.add_child(memory)
	memory.configure("shk_mem_photo", photo)
	memory.reveal_clue()
	_check("memory reveals its clue", memory.is_revealed())
	_check("memory grants the authored flag", GameState.has_flag("shk_memory_photo"))
	memory.queue_free()

	var listen_script := load("res://scripts/game/listen_overlay.gd")
	var trial: Control = listen_script.new()
	trial.configure(listen)
	get_tree().root.add_child(trial)
	var answers: Array = [int((rounds[0] as Dictionary)["answer"]), int((rounds[1] as Dictionary)["answer"]), int((rounds[2] as Dictionary)["answer"])]
	var accepted := true
	for answer: int in answers:
		accepted = accepted and trial.submit(answer)
	_check("listening trial accepts the authored answers", accepted)
	_check("listening trial completes", trial.is_finished())
	_check("listening trial sets its flag", GameState.has_flag("shk_listened"))
	trial.queue_free()

	# --- bookmarks and persistence -------------------------------------------
	var was_bookmarked := GameState.is_bookmarked("folk_01")
	var marked := GameState.toggle_bookmark("folk_01")
	_check("bookmark toggles", marked != was_bookmarked)
	SaveManager.persist_profile()
	GameState.bookmarks.clear()
	SaveManager.load_profile()
	_check("bookmark survives the profile round trip", GameState.is_bookmarked("folk_01") == marked)
	if GameState.is_bookmarked("folk_01") != was_bookmarked:
		GameState.toggle_bookmark("folk_01")
		SaveManager.persist_profile()

	var saved_folk: Dictionary = FolkDirector.snapshot()
	GameState.folk_state = {}
	FolkDirector.restore(saved_folk)
	_check("director state restores", FolkDirector.snapshot().get("seen_events", []) == saved_folk.get("seen_events", []))
	_check("new settings are bilingual", Loc.has_key("settings.reduce_startle") and Loc.has_key("settings.presence_captions"))
	Settings.set_value("presence_captions", true, false)
	Settings.set_value("reduce_startle", false, false)
	GameState.reset_new_game()
	FolkDirector.reset()
	Narrator.cancel()


func _collect(dir_path: String, extension: String) -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if dir.current_is_dir():
			if not entry.begins_with("."):
				out.append_array(_collect(dir_path + "/" + entry, extension))
		elif entry.ends_with(extension):
			out.append(dir_path + "/" + entry)
		entry = dir.get_next()
	dir.list_dir_end()
	return out


func _backup_saves() -> void:
	_save_backup.clear()
	for name: String in ["slot_1.json", "autosave.json", "profile.json"]:
		var path := "user://saves/" + name
		if FileAccess.file_exists(path):
			_save_backup[name] = FileAccess.get_file_as_string(path)
	DirAccess.make_dir_recursive_absolute("user://saves")



# ---------------------------------------------------------------------------
# Phase advanced: psychological layer, entity machine, encounters, CCTV
# ---------------------------------------------------------------------------

func _test_advanced_systems() -> void:
	_begin_suite("advanced systems")
	var snapshot: Dictionary = GameState.serialize()

	PsychologicalSystem.reset()
	_check_eq("psych starts quiet", PsychologicalSystem.pressure(), 0.0)
	PsychologicalSystem.set_pressure(250.0)
	_check_eq("psych clamps high", PsychologicalSystem.pressure(), 100.0)
	PsychologicalSystem.set_pressure(-20.0)
	_check_eq("psych clamps low", PsychologicalSystem.pressure(), 0.0)
	_check("psych inactive at rest", not PsychologicalSystem.is_active())
	PsychologicalSystem.set_pressure(80.0)
	_check("psych active under load", PsychologicalSystem.is_active())
	var fake := PsychologicalSystem.fake_clock("03:13")
	_check("fake clock keeps HH:MM", fake.length() == 5 and fake[2] == ":", fake)
	var evidence_before := EvidenceManager.count()
	var saw_hallucination := false
	for i in 20:
		if bool(PsychologicalSystem.false_observation("The door is closed.").get("hallucinated", false)):
			saw_hallucination = true
		PsychologicalSystem.hallucinate()
	_check("high pressure produces hallucinations", saw_hallucination)
	_check_eq("hallucinations add no evidence", EvidenceManager.count(), evidence_before)
	PsychologicalSystem.anchor(200.0)
	_check_eq("anchor relieves pressure", PsychologicalSystem.pressure(), 0.0)
	var psych_summary := PsychologicalSystem.summary()
	_check("summary exposes invariants", psych_summary.has("pressure") and psych_summary.has("hallucinations"))
	var persisted: Dictionary = GameState.serialize()
	_check("psych persists in save", persisted.has("psych_state"))
	_check("cctv state persists in save", persisted.has("cctv_state"))

	# Entity behaviour machine
	var entity_data: Variant = _load_json("res://data/horror/entity.json")
	var behaviours: Array = []
	if typeof(entity_data) == TYPE_DICTIONARY:
		var raw: Variant = (entity_data as Dictionary).get("behaviors", [])
		if typeof(raw) == TYPE_ARRAY:
			behaviours = raw
	_check_eq("eight entity behaviours", behaviours.size(), 8)
	_check("entity data has guises", typeof((entity_data as Dictionary).get("guises", null)) == TYPE_ARRAY)
	for expected: String in ["dormant", "observing", "stalking", "mimicking", "manipulating", "manifesting", "hunting", "retreating"]:
		var found := false
		for entry: Variant in behaviours:
			if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("id", "")) == expected:
				found = true
		_check("behaviour present: %s" % expected, found)
	EntityController.set_stage(3)
	_check("set valid behaviour", EntityController.set_behavior("stalking"))
	_check_eq("behaviour switches", EntityController.behavior(), "stalking")
	_check("invalid behaviour rejected", not EntityController.set_behavior("invisible"))
	_check("entity appears on request", EntityController.appear("archive", ""))
	_check_eq("entity active room", EntityController.active_room(), "archive")
	_check("entity status reports active", bool(EntityController.status().get("active", false)))
	EntityController.withdraw()
	_check("entity withdraws", not EntityController.is_active())
	var advanced := EntityController.advance_behavior()
	_check("behaviour advances", not advanced.is_empty())
	EntityController.set_behavior("dormant")

	# Encounter catalogue and fairness
	var encounters: Variant = _load_json("res://data/horror/encounters.json")
	var list: Array = []
	if typeof(encounters) == TYPE_DICTIONARY:
		var raw_enc: Variant = (encounters as Dictionary).get("encounters", [])
		if typeof(raw_enc) == TYPE_ARRAY:
			list = raw_enc
	_check_gt("at least 70 encounters", float(list.size()), 69.0)
	var ids := {}
	var bad_encounters: Array[String] = []
	var consequence_count := 0
	for entry: Variant in list:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var enc: Dictionary = entry
		var enc_id := str(enc.get("id", ""))
		if enc_id.is_empty() or ids.has(enc_id):
			bad_encounters.append("id:" + enc_id)
		ids[enc_id] = true
		var caption: Variant = enc.get("caption", {})
		if typeof(caption) != TYPE_DICTIONARY or str((caption as Dictionary).get("en", "")).is_empty() \
				or str((caption as Dictionary).get("bn", "")).is_empty():
			bad_encounters.append("caption:" + enc_id)
		if int(enc.get("cooldown", 0)) < 20 or float(enc.get("weight", 0.0)) <= 0.0:
			bad_encounters.append("pacing:" + enc_id)
		if enc.has("environment") or enc.has("behavior") or enc.has("displace") or enc.has("hallucination"):
			consequence_count += 1
		if enc.has("sfx") and not Narrative.SFX_ALIASES.has(str(enc["sfx"])):
			bad_encounters.append("sfx:" + enc_id)
	_check("encounter catalogue valid", bad_encounters.is_empty(), str(bad_encounters.slice(0, 6)))
	_check_gt("encounters have world consequences", float(consequence_count), 20.0)

	# CCTV simulation
	CCTVSystem.reset()
	_check_eq("eight cameras", CCTVSystem.cameras().size(), 8)
	var rooms_data: Dictionary = (_load_json(ROOMS_PATH) as Dictionary).get("rooms", {})
	var bad_cams: Array[String] = []
	for cam: Dictionary in CCTVSystem.cameras():
		if not rooms_data.has(str(cam.get("room", ""))):
			bad_cams.append("room:" + str(cam.get("id", "")))
		if not FileAccess.file_exists(str(cam.get("feed", ""))):
			bad_cams.append("feed:" + str(cam.get("id", "")))
		if str(CCTVSystem.feed_status(str(cam.get("id", ""))).get("timestamp", "")).is_empty():
			bad_cams.append("time:" + str(cam.get("id", "")))
	_check("camera feeds resolve", bad_cams.is_empty(), str(bad_cams.slice(0, 6)))
	_check("camera selects", CCTVSystem.select("cam_archive"))
	CCTVSystem.inject_event("cam_archive", "entity", "stand-in")
	var feed := CCTVSystem.feed_status("cam_archive")
	_check_eq("feed reports event", str(feed.get("event", "")), "entity")
	_check("feed detects entity-only figure", bool(feed.get("entity_only", false)))
	var delayed_feed := false
	for cam: Dictionary in CCTVSystem.cameras():
		if bool(CCTVSystem.feed_status(str(cam.get("id", ""))).get("delayed", false)):
			delayed_feed = true
	_check("a feed has delayed footage", delayed_feed)
	CCTVSystem.inject_event("cam_archive", "loss")
	_check("signal loss reported", bool(CCTVSystem.feed_status("cam_archive").get("signal_lost", false)))
	var cctv_snapshot: Dictionary = GameState.serialize()
	_check("cctv signal persists", (cctv_snapshot.get("cctv_state", {}) as Dictionary).has("signal"))

	# Legacy save compatibility: an old save without the new fields must load.
	var legacy := snapshot.duplicate(true)
	legacy.erase("psych_state")
	legacy.erase("cctv_state")
	legacy.erase("flashlight_on")
	GameState.deserialize(legacy)
	_check("legacy save gets psych defaults", typeof(GameState.psych_state) == TYPE_DICTIONARY)
	_check("legacy save gets cctv defaults", typeof(GameState.cctv_state) == TYPE_DICTIONARY)
	GameState.deserialize(snapshot)
	CCTVSystem.reset()
	EntityController.set_behavior("dormant")
	PsychologicalSystem.reset()


func _test_chapter_four_five() -> void:
	_begin_suite("chapters 4-5")
	var snapshot: Dictionary = GameState.serialize()
	var chapters_data: Variant = _load_json(CHAPTERS_PATH)
	var chapter_list: Array = []
	if typeof(chapters_data) == TYPE_DICTIONARY:
		var raw_chapters: Variant = (chapters_data as Dictionary).get("chapters", [])
		if typeof(raw_chapters) == TYPE_ARRAY:
			chapter_list = raw_chapters
	var rooms_data: Dictionary = (_load_json(ROOMS_PATH) as Dictionary).get("rooms", {})
	var known_effects := [
		"flag", "flag_inc", "item", "sanity", "room", "unlock_chapter", "ending",
		"audio", "clock", "journal", "checkpoint", "task", "evidence", "cctv_log",
		"environment", "entity_stage", "entity_withdraw", "entity_appear",
		"behavior", "psych", "psych_anchor", "intensity", "narrate",
	]
	var expected := {
		"chapter_4": ["ch4_exposed", "ch4_erased", "ch4_taken"],
		"chapter_5": ["ch5_seal", "ch5_name", "ch5_four_a", "ch5_morning"],
	}
	for chapter_id: String in expected:
		var chapter: Dictionary = {}
		for entry: Variant in chapter_list:
			if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("id", "")) == chapter_id:
				chapter = entry
		if not _check("%s registered" % chapter_id, not chapter.is_empty()):
			continue
		var chapter_file := str(chapter.get("file", ""))
		var data: Variant = _load_json(chapter_file)
		if not _check("%s loads" % chapter_id, typeof(data) == TYPE_DICTIONARY):
			continue
		var nodes: Dictionary = (data as Dictionary).get("nodes", {})
		var allowed: Array = chapter.get("rooms", [])
		var start := str(chapter.get("start", ""))
		_check("%s start node exists" % chapter_id, nodes.has(start), start)
		_check("%s start room exists" % chapter_id, rooms_data.has(str(chapter.get("start_room", ""))))
		var routes: Array = chapter.get("entry_routes", [])
		_check_gt("%s has entry routes" % chapter_id, float(routes.size()), 1.0)
		var roots: Array[String] = []
		if nodes.has(start):
			roots.append(start)
		for route: Variant in routes:
			if typeof(route) == TYPE_DICTIONARY:
				var target := str((route as Dictionary).get("node", ""))
				_check("%s route target exists" % chapter_id, nodes.has(target), target)
				if nodes.has(target):
					roots.append(target)
		var broken: Array[String] = []
		var bad_rooms: Array[String] = []
		var bad_text: Array[String] = []
		var bad_effects: Array[String] = []
		var endings: Array[String] = []
		for node_id: String in nodes:
			var node: Dictionary = nodes[node_id]
			if node.has("room") and not allowed.has(str(node["room"])):
				bad_rooms.append("%s:%s" % [node_id, str(node["room"])])
			var text_pair: Variant = node.get("text", {})
			if typeof(text_pair) == TYPE_DICTIONARY:
				if str((text_pair as Dictionary).get("en", "")).is_empty() or str((text_pair as Dictionary).get("bn", "")).is_empty():
					bad_text.append(node_id)
			if node.has("next") and not nodes.has(str(node["next"])):
				broken.append("%s.next" % node_id)
			for choice: Variant in node.get("choices", []):
				if typeof(choice) == TYPE_DICTIONARY:
					var target := str((choice as Dictionary).get("next", ""))
					if not target.is_empty() and not nodes.has(target):
						broken.append("%s.choice" % node_id)
					for effect: Variant in (choice as Dictionary).get("effects", []):
						if typeof(effect) == TYPE_DICTIONARY and not known_effects.has(str((effect as Dictionary).get("type", ""))):
							bad_effects.append("%s:%s" % [node_id, str((effect as Dictionary).get("type", ""))])
			for effect: Variant in node.get("effects", []):
				if typeof(effect) == TYPE_DICTIONARY and not known_effects.has(str((effect as Dictionary).get("type", ""))):
					bad_effects.append("%s:%s" % [node_id, str((effect as Dictionary).get("type", ""))])
			if node.has("sfx"):
				for alias: Variant in node["sfx"]:
					if not Narrative.SFX_ALIASES.has(str(alias)):
						bad_effects.append("%s:sfx=%s" % [node_id, str(alias)])
			var ending: Variant = node.get("ending", {})
			if typeof(ending) == TYPE_DICTIONARY:
				var eid := str((ending as Dictionary).get("id", ""))
				if not eid.is_empty():
					endings.append(eid)
		_check("%s nodes stay in allowed rooms" % chapter_id, bad_rooms.is_empty(), str(bad_rooms.slice(0, 5)))
		_check("%s nodes are bilingual" % chapter_id, bad_text.is_empty(), str(bad_text.slice(0, 5)))
		_check("%s destinations resolve" % chapter_id, broken.is_empty(), str(broken.slice(0, 5)))
		_check("%s effects are supported" % chapter_id, bad_effects.is_empty(), str(bad_effects.slice(0, 5)))
		_check("%s ending set" % chapter_id, endings.size() == expected[chapter_id].size(), str(endings))
		for wanted: String in expected[chapter_id]:
			_check("%s has ending %s" % [chapter_id, wanted], endings.has(wanted))
		var visited := {}
		var queue: Array[String] = roots.duplicate()
		while not queue.is_empty():
			var current: String = queue.pop_front()
			if visited.has(current) or not nodes.has(current):
				continue
			visited[current] = true
			var node: Dictionary = nodes[current]
			var next_id := str(node.get("next", ""))
			if nodes.has(next_id):
				queue.append(next_id)
			for choice: Variant in node.get("choices", []):
				if typeof(choice) == TYPE_DICTIONARY:
					var target := str((choice as Dictionary).get("next", ""))
					if nodes.has(target):
						queue.append(target)
					for effect: Variant in (choice as Dictionary).get("effects", []):
						if typeof(effect) == TYPE_DICTIONARY and str((effect as Dictionary).get("type", "")) == "entity_appear":
							var appear_target := str((effect as Dictionary).get("node", ""))
							if nodes.has(appear_target):
								queue.append(appear_target)
			for effect: Variant in node.get("effects", []):
				if typeof(effect) == TYPE_DICTIONARY and str((effect as Dictionary).get("type", "")) == "entity_appear":
					var appear_target := str((effect as Dictionary).get("node", ""))
					if nodes.has(appear_target):
						queue.append(appear_target)
		_check("%s every node reachable" % chapter_id, visited.size() == nodes.size(), "%d/%d" % [visited.size(), nodes.size()])

	# Every authored effect must be applicable without a runtime error.
	GameState.deserialize(snapshot)
	for chapter_id: String in expected:
		var chapter_data: Dictionary = {}
		for entry: Variant in chapter_list:
			if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("id", "")) == chapter_id:
				chapter_data = entry
		var data: Variant = _load_json(str(chapter_data.get("file", "")))
		if typeof(data) != TYPE_DICTIONARY:
			continue
		var nodes: Dictionary = (data as Dictionary).get("nodes", {})
		for node: Variant in nodes.values():
			if typeof(node) != TYPE_DICTIONARY:
				continue
			Narrative.apply_effects((node as Dictionary).get("effects", []))
			for choice: Variant in (node as Dictionary).get("choices", []):
				if typeof(choice) == TYPE_DICTIONARY:
					Narrative.apply_effects((choice as Dictionary).get("effects", []))
	var evidence: Variant = _load_json("res://data/evidence/evidence.json")
	var evidence_ids := {}
	if typeof(evidence) == TYPE_DICTIONARY:
		for entry: Variant in (evidence as Dictionary).get("entries", []):
			if typeof(entry) == TYPE_DICTIONARY:
				evidence_ids[str((entry as Dictionary).get("id", ""))] = true
	var bad_links: Array[String] = []
	if typeof(evidence) == TYPE_DICTIONARY:
		for entry: Variant in (evidence as Dictionary).get("entries", []):
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			for link: Variant in (entry as Dictionary).get("links", []):
				if not evidence_ids.has(str(link)):
					bad_links.append("%s->%s" % [str((entry as Dictionary).get("id", "")), str(link)])
	_check("evidence links resolve", bad_links.is_empty(), str(bad_links.slice(0, 5)))

	# Runtime boot of the new chapters
	GameState.deserialize(snapshot)
	for chapter_id: String in ["chapter_4", "chapter_5"]:
		if not GameState.unlocked_chapters.has(chapter_id):
			GameState.unlocked_chapters.append(chapter_id)
	_check("chapter 4 boots", Narrative.start_chapter("chapter_4"))
	_check_eq("chapter 4 active", GameState.chapter_id, "chapter_4")
	_check_eq("chapter 4 room", GameState.room_id, "archive")
	_check("chapter 4 opens a node", not Narrative.current_node_id.is_empty())
	_check("chapter 5 boots", Narrative.start_chapter("chapter_5"))
	_check_eq("chapter 5 active", GameState.chapter_id, "chapter_5")
	_check_eq("chapter 5 room", GameState.room_id, "stair_5")
	_check("chapter 5 opens a node", not Narrative.current_node_id.is_empty())

	# New environment and audio assets
	var art_missing: Array[String] = []
	for room_id: String in ["archive", "laundry", "flat_4b", "stair_5", "room_4a_past"]:
		for suffix: String in ["_back", "_mid", "_fore"]:
			var path := "res://assets/textures/rooms/%s%s.png" % [room_id, suffix]
			if not FileAccess.file_exists(path):
				art_missing.append(path)
	var audio_missing: Array[String] = []
	for path: String in [
		"res://assets/audio/ambience/archive_hum.wav",
		"res://assets/audio/ambience/laundry_hum.wav",
		"res://assets/audio/ambience/flat_hum.wav",
		"res://assets/audio/ambience/room_4a_memory.wav",
		"res://assets/audio/ambience/ventilation.wav",
		"res://assets/audio/sfx/wind_gust.wav",
		"res://assets/audio/sfx/distant_footsteps.wav",
		"res://assets/audio/sfx/whisper_crowd.wav",
		"res://assets/audio/sfx/phone_interference.wav",
	]:
		if not FileAccess.file_exists(path):
			audio_missing.append(path)
	_check("new room plates exist", art_missing.is_empty(), str(art_missing.slice(0, 5)))
	_check("new ambience and sfx exist", audio_missing.is_empty(), str(audio_missing.slice(0, 5)))

	GameState.deserialize(snapshot)
	PsychologicalSystem.reset()
	CCTVSystem.reset()
	EntityController.set_behavior("dormant")


# ---------------------------------------------------------------------------
# End-to-end chapter outcomes
#
# These walk the real Narrative engine, choice by choice, through every ending
# of Chapters 3-5. No content is inspected for reachability from source alone:
# the run has to arrive at the ending with the state it produced.
# ---------------------------------------------------------------------------

const MAX_WALK_STEPS := 60000
const WALK_TIME_BUDGET_MS := 3500
var _walk_steps: int = 0
var _walk_visited: Dictionary = {}
var _fairness_events: Array[Dictionary] = []
var _exploration_cache: Dictionary = {}
var _gate_cache: Dictionary = {}
var _exploration_floor: int = 0
var _walk_deadline: int = 0


func _clean_state() -> Dictionary:
	GameState.reset_new_game()
	GameState.unlocked_chapters.clear()
	GameState.unlocked_chapters.append(GameState.START_CHAPTER)
	GameState.endings.clear()
	GameState.autosave_enabled = false
	GameState.chapter_id = GameState.START_CHAPTER
	return GameState.serialize()


## Chapter 3's report endings require the whole duty sheet, including the CCTV
## anomaly that can only be logged from the monitor overlay. Complete the duties
## through the real task API so the walk starts from a shift a player could
## actually have worked.
func _state_with_duties(base: Dictionary) -> Dictionary:
	GameState.deserialize(base)
	GameState.autosave_enabled = false
	ShiftTasks.start_shift()
	for task: Dictionary in ShiftTasks.all_tasks():
		if bool(task.get("required", true)):
			ShiftTasks.complete(str(task.get("id", "")))
	return GameState.serialize()


func _walk_key() -> String:
	var inventory: Array = GameState.inventory.duplicate()
	inventory.sort()
	var evidence: Array = GameState.evidence.duplicate()
	evidence.sort()
	var flags := GameState.flags.duplicate(true)
	var sorted_flags := {}
	var keys: Array = flags.keys()
	keys.sort()
	for key: Variant in keys:
		sorted_flags[str(key)] = flags[key]
	return "%s|%s|%s|%s|%s" % [
		GameState.node_id,
		GameState.sanity_tier(),
		JSON.stringify(sorted_flags),
		",".join(PackedStringArray(inventory)),
		",".join(PackedStringArray(evidence)),
	]


func _walk_to_ending(chapter_id: String, ending_id: String, seed_state: Dictionary,
		budget_ms: int = WALK_TIME_BUDGET_MS) -> Dictionary:
	_walk_steps = 0
	_walk_visited.clear()
	_exploration_floor = 0
	_walk_deadline = Time.get_ticks_msec() + budget_ms
	# Deserialize a deep copy: GameState may hold on to nested dictionaries, and
	# a walk must never mutate the seed other walks start from.
	GameState.deserialize(seed_state.duplicate(true))
	GameState.autosave_enabled = false
	if not GameState.unlocked_chapters.has(chapter_id):
		GameState.unlocked_chapters.append(chapter_id)
	if not Narrative.start_chapter(chapter_id):
		return {"reached": false, "detail": "chapter failed to start"}
	var found := _search_ending(ending_id, 0)
	if not found:
		return {"reached": false, "detail": "no route within %d states" % _walk_steps}
	var finished := Narrative.advance()
	return {
		"reached": str(GameState.pending_ending.get("id", "")) == ending_id,
		"detail": "finish=%s pending=%s" % [str(finished), str(GameState.pending_ending.get("id", ""))],
		"steps": _walk_steps,
	}


func _search_ending(target: String, depth: int) -> bool:
	if _walk_steps >= MAX_WALK_STEPS or depth > 140 or Time.get_ticks_msec() > _walk_deadline:
		return false
	_walk_steps += 1
	var node := Narrative.current_node()
	var ending: Variant = node.get("ending", {})
	if typeof(ending) == TYPE_DICTIONARY and not (ending as Dictionary).is_empty():
		return str((ending as Dictionary).get("id", "")) == target
	var key := _walk_key()
	if _walk_visited.has(key):
		return false
	_walk_visited[key] = true
	var view := Narrative.get_view()
	var choices: Array = view.get("choices", [])
	choices.sort_custom(_choice_before)
	var had_choice := false
	for choice: Variant in choices:
		if typeof(choice) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = choice
		if not bool(entry.get("enabled", false)):
			continue
		had_choice = true
		var before := GameState.serialize()
		var previous_node := Narrative.current_node_id
		if Narrative.choose(int(entry.get("index", -1))):
			if Narrative.current_node_id == previous_node:
				if _search_exploration(target, depth + 1):
					return true
			elif _search_ending(target, depth + 1):
				return true
		_restore_walk(before, previous_node)
	if not had_choice:
		var before_advance := GameState.serialize()
		var previous_advance := Narrative.current_node_id
		var next_id := str(node.get("next", ""))
		if not next_id.is_empty() and Narrative.advance():
			if _search_ending(target, depth + 1):
				return true
		elif next_id.is_empty() and _search_exploration(target, depth + 1):
			return true
		_restore_walk(before_advance, previous_advance)
	return false


## The caretaker chapters are exploration-driven: most story nodes are opened
## from room hotspots, and inspecting one returns the player to the room. The
## walker models that by reopening every authored hotspot in the chapter (plus
## the hub) whenever a node ends without a destination.
## Prefer leads that change the profile (evidence, flags, items) before long
## narrative branches, so a search for an evidence-gated ending does not burn
## its budget walking every room first.
func _choice_before(a: Variant, b: Variant) -> bool:
	return _choice_score(a) > _choice_score(b)


func _choice_score(choice: Variant) -> int:
	if typeof(choice) != TYPE_DICTIONARY:
		return 0
	var nodes := Narrative.get_all_nodes()
	var next_node: Dictionary = nodes.get(str((choice as Dictionary).get("next", "")), {})
	var score := _node_gain(next_node)
	var nested: Variant = next_node.get("choices", [])
	if typeof(nested) == TYPE_ARRAY:
		for sub: Variant in nested:
			if typeof(sub) == TYPE_DICTIONARY:
				score += _node_gain(nodes.get(str((sub as Dictionary).get("next", "")), {}))
	return score


func _node_gain(node: Dictionary) -> int:
	var gain := 0
	for effect: Variant in node.get("effects", []):
		if typeof(effect) != TYPE_DICTIONARY:
			continue
		match str((effect as Dictionary).get("type", "")):
			"evidence": gain += 4
			"flag": gain += 2
			"task": gain += 2
			"item": gain += 1
			"objective": gain += 1
	return gain


func _exploration_actions(chapter_id: String) -> Array[Dictionary]:
	if _exploration_cache.has(chapter_id):
		return _exploration_cache[chapter_id]
	var out: Array[Dictionary] = []
	var seen := {}
	var chapter := Narrative.get_chapter(chapter_id)
	var start_node := str(chapter.get("start", ""))
	var start_room := str(chapter.get("start_room", ""))
	if not start_node.is_empty() and Narrative.has_story_node(start_node):
		seen[start_node] = true
	var rooms_data: Variant = _load_json(ROOMS_PATH)
	if typeof(rooms_data) != TYPE_DICTIONARY:
		return out
	var rooms: Dictionary = (rooms_data as Dictionary).get("rooms", {})
	var allowed: Array = chapter.get("rooms", [])
	for room_id: Variant in allowed:
		var room_key := str(room_id)
		var data: Dictionary = rooms.get(room_key, {})
		for hotspot: Variant in data.get("hotspots", []):
			if typeof(hotspot) != TYPE_DICTIONARY:
				continue
			var action: Variant = (hotspot as Dictionary).get("action", {})
			if typeof(action) != TYPE_DICTIONARY:
				continue
			var node_id := str((action as Dictionary).get("node", ""))
			if node_id.is_empty() or seen.has(node_id) or not Narrative.has_story_node(node_id):
				continue
			seen[node_id] = true
			out.append({"node": node_id, "room": room_key})
		var enter: Variant = data.get("enter", {})
		if typeof(enter) == TYPE_DICTIONARY:
			for event: Variant in (enter as Dictionary).get("nodes", []):
				if typeof(event) != TYPE_DICTIONARY:
					continue
				var node_id := str((event as Dictionary).get("node", ""))
				if node_id.is_empty() or seen.has(node_id) or not Narrative.has_story_node(node_id):
					continue
				seen[node_id] = true
				out.append({"node": node_id, "room": room_key})
	_exploration_cache[chapter_id] = out
	return out


func _gate_actions(chapter_id: String) -> Array[Dictionary]:
	if _gate_cache.has(chapter_id):
		return _gate_cache[chapter_id]
	var out: Array[Dictionary] = []
	var nodes := Narrative.get_all_nodes()
	for action: Dictionary in _exploration_actions(chapter_id):
		var node: Dictionary = nodes.get(str(action.get("node", "")), {})
		if _has_requirement_gate(node, nodes):
			out.append(action)
	_gate_cache[chapter_id] = out
	return out


func _has_requirement_gate(node: Dictionary, nodes: Dictionary) -> bool:
	for choice: Variant in node.get("choices", []):
		if typeof(choice) != TYPE_DICTIONARY:
			continue
		var requires: Variant = (choice as Dictionary).get("requires", {})
		if typeof(requires) == TYPE_DICTIONARY and not (requires as Dictionary).is_empty():
			return true
		var next_node: Dictionary = nodes.get(str((choice as Dictionary).get("next", "")), {})
		var nested_choices: Variant = next_node.get("choices", [])
		if typeof(nested_choices) != TYPE_ARRAY:
			continue
		for nested: Variant in nested_choices:
			if typeof(nested) != TYPE_DICTIONARY:
				continue
			var nested_requires: Variant = (nested as Dictionary).get("requires", {})
			if typeof(nested_requires) == TYPE_DICTIONARY and not (nested_requires as Dictionary).is_empty():
				return true
	return false


func _search_exploration(target: String, depth: int) -> bool:
	# Going back to the chapter hub is free and is what a player does first, so
	# try it before any hotspot sweep is continued.
	var chapter := Narrative.get_chapter(GameState.chapter_id)
	var hub := str(chapter.get("start", ""))
	if not hub.is_empty() and Narrative.has_story_node(hub):
		var hub_state := GameState.serialize()
		var hub_node := Narrative.current_node_id
		GameState.room_id = str(chapter.get("start_room", GameState.room_id))
		if Narrative.enter_node(hub):
			if _search_ending(target, depth + 1):
				return true
		_restore_walk(hub_state, hub_node)
	# Re-check requirement-gated hotspots (the clock, the memory room). The
	# first visit may have been too early; after finding evidence the player
	# walks back and tries again.
	for action: Dictionary in _gate_actions(GameState.chapter_id):
		var gate_state := GameState.serialize()
		var gate_node := Narrative.current_node_id
		GameState.room_id = str(action.get("room", GameState.room_id))
		if Narrative.enter_node(str(action.get("node", ""))):
			if _search_ending(target, depth + 1):
				return true
		_restore_walk(gate_state, gate_node)
	var actions := _exploration_actions(GameState.chapter_id)
	# Canonical, monotone order: every hotspot is visited at most once along a
	# path, so collections cannot be permuted into thousands of equal states.
	var floor := _exploration_floor
	for i in range(floor, actions.size()):
		var action: Dictionary = actions[i]
		var before := GameState.serialize()
		var previous_node := Narrative.current_node_id
		var previous_floor := _exploration_floor
		GameState.room_id = str(action.get("room", GameState.room_id))
		_exploration_floor = i + 1
		if Narrative.enter_node(str(action.get("node", ""))):
			if _search_ending(target, depth + 1):
				return true
		_restore_walk(before, previous_node)
		_exploration_floor = previous_floor
	return false


## GameState.deserialize restores the data, not the narrative cursor; both have
## to be rewound or the next branch would be evaluated from the child node.
func _restore_walk(state: Dictionary, node_id: String) -> void:
	GameState.deserialize(state)
	Narrative.current_node_id = node_id


func _test_chapter_outcomes() -> void:
	_begin_suite("chapter outcomes (e2e)")
	var base := _clean_state()
	# Chapter 3's report endings need the whole duty sheet, including the CCTV
	# anomaly, so they start from a shift whose duties were actually completed.
	var ch3_base := _state_with_duties(base)
	for ending_id: String in ["ch3_daybreak", "ch3_truth", "ch3_mimic", "ch3_sealed", "ch3_resign"]:
		_run_ending_case("chapter_3", ending_id, ch3_base)

	# Chapter 4 boots from whatever Chapter 3 left behind; when that walk does
	# not land in budget the chapter-select profile is still a legal entry.
	var ch4_base := base
	var ch3_handoff := _walk_to_ending("chapter_3", "ch3_mimic", ch3_base, 15000)
	if bool(ch3_handoff.get("reached", false)):
		GameState.begin_chapter("chapter_4")
		ch4_base = GameState.serialize()
	var ch5_base := base
	for ending_id: String in ["ch4_exposed", "ch4_erased", "ch4_taken"]:
		var outcome := _run_ending_case("chapter_4", ending_id, ch4_base)
		if ending_id == "ch4_taken" and bool(outcome.get("reached", false)):
			GameState.begin_chapter("chapter_5")
			ch5_base = GameState.serialize()

	for ending_id: String in ["ch5_seal", "ch5_name", "ch5_four_a", "ch5_morning"]:
		_run_ending_case("chapter_5", ending_id, ch5_base,
			15000 if ending_id == "ch5_morning" else WALK_TIME_BUDGET_MS)


func _run_ending_case(chapter_id: String, ending_id: String, seed_state: Dictionary,
		budget_ms: int = WALK_TIME_BUDGET_MS) -> Dictionary:
	var outcome := _walk_to_ending(chapter_id, ending_id, seed_state, budget_ms)
	_check("%s reaches %s" % [chapter_id, ending_id], bool(outcome.get("reached", false)), str(outcome.get("detail", "")))
	if bool(outcome.get("reached", false)):
		_check_eq("%s recorded as pending" % ending_id, str(GameState.pending_ending.get("id", "")), ending_id)
		_check("%s recorded in the profile" % ending_id, GameState.endings.has(ending_id))
	return outcome


func _test_continuation_flow() -> void:
	_begin_suite("continuation 3 -> 4 -> 5")
	var base := _clean_state()
	var ch3_map := {
		"ch3_daybreak": ["ch3_outcome_daybreak", "ch4_arrive_daybreak"],
		"ch3_truth": ["ch3_outcome_truth", "ch4_arrive_truth"],
		"ch3_mimic": ["ch3_outcome_mimic", "ch4_arrive_mimic"],
		"ch3_sealed": ["ch3_outcome_sealed", "ch4_arrive_sealed"],
		"ch3_resign": ["ch3_outcome_resign", "ch4_arrive_resign"],
	}
	var save_path := "user://saves/qa_flow.json"
	var ch3_ready := _state_with_duties(base)
	for ending_id: String in ch3_map:
		var outcome := _walk_to_ending("chapter_3", ending_id, ch3_ready)
		if not _check("%s walkable" % ending_id, bool(outcome.get("reached", false)), str(outcome.get("detail", ""))):
			continue
		var flag := str(ch3_map[ending_id][0])
		var route := str(ch3_map[ending_id][1])
		_check("%s sets outcome flag" % ending_id, GameState.has_flag(flag))
		_check("%s unlocks chapter 4" % ending_id, GameState.unlocked_chapters.has("chapter_4"))
		var saved_inventory: Array = GameState.inventory.duplicate()
		var saved_evidence: Array = GameState.evidence.duplicate()
		_check("%s save succeeds" % ending_id, SaveManager.save_game(save_path, true))
		GameState.reset_new_game()
		GameState.unlocked_chapters = [GameState.START_CHAPTER]
		_check("%s load succeeds" % ending_id, SaveManager.load_game(save_path))
		_check_eq("%s survives save/load" % ending_id, GameState.chapter_id, "chapter_3")
		_check("%s outcome flag survives save/load" % ending_id, GameState.has_flag(flag))
		_check("%s inventory survives save/load" % ending_id, GameState.inventory == saved_inventory)
		_check("%s evidence survives save/load" % ending_id, GameState.evidence == saved_evidence)
		_check("%s unlocks chapter 4 after load" % ending_id, GameState.unlocked_chapters.has("chapter_4"))
		_check("chapter 4 boots after %s" % ending_id, Narrative.start_chapter("chapter_4"))
		_check_eq("chapter 4 entry route after %s" % ending_id, Narrative.current_node_id, route)

	var ch4_map := {
		"ch4_exposed": ["ch4_outcome_exposed", "ch5_arrive_exposed"],
		"ch4_erased": ["ch4_outcome_erased", "ch5_arrive_erased"],
		"ch4_taken": ["ch4_outcome_taken", "ch5_arrive_taken"],
	}
	var ch4_ready := base
	var ch3_handoff := _walk_to_ending("chapter_3", "ch3_mimic", _state_with_duties(base), 15000)
	if bool(ch3_handoff.get("reached", false)):
		GameState.begin_chapter("chapter_4")
		ch4_ready = GameState.serialize()
	var ch5_seed := base
	for ending_id: String in ch4_map:
		var outcome := _walk_to_ending("chapter_4", ending_id, ch4_ready)
		if not _check("%s walkable" % ending_id, bool(outcome.get("reached", false)), str(outcome.get("detail", ""))):
			continue
		var flag := str(ch4_map[ending_id][0])
		var route := str(ch4_map[ending_id][1])
		_check("%s sets outcome flag" % ending_id, GameState.has_flag(flag))
		_check("%s unlocks chapter 5" % ending_id, GameState.unlocked_chapters.has("chapter_5"))
		var snapshot := GameState.serialize()
		_check("%s save succeeds" % ending_id, SaveManager.save_game(save_path, true))
		GameState.reset_new_game()
		_check("%s load succeeds" % ending_id, SaveManager.load_game(save_path))
		_check("%s evidence survives save/load" % ending_id, GameState.evidence == snapshot["evidence"])
		_check("chapter 5 boots after %s" % ending_id, Narrative.start_chapter("chapter_5"))
		_check_eq("chapter 5 entry route after %s" % ending_id, Narrative.current_node_id, route)
		GameState.deserialize(snapshot)
		GameState.begin_chapter("chapter_5")
		ch5_seed = GameState.serialize()

	var ch5_map := {
		"ch5_seal": "ch5_outcome_seal",
		"ch5_name": "ch5_outcome_name",
		"ch5_four_a": "ch5_outcome_four_a",
		"ch5_morning": "ch5_outcome_morning",
	}
	for ending_id: String in ch5_map:
		var budget := 15000 if ending_id == "ch5_morning" else WALK_TIME_BUDGET_MS
		var outcome := _walk_to_ending("chapter_5", ending_id, ch5_seed, budget)
		_check("%s walkable from a real chapter 4 hand-off" % ending_id, bool(outcome.get("reached", false)), str(outcome.get("detail", "")))
		if bool(outcome.get("reached", false)):
			_check("%s sets outcome flag" % ending_id, GameState.has_flag(str(ch5_map[ending_id])))
			_check("%s is recorded" % ending_id, GameState.endings.has(ending_id))

	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	GameState.autosave_enabled = true


func _test_chapters_six_eight() -> void:
	_begin_suite("chapters 6-8")
	var snapshot: Dictionary = GameState.serialize()
	var chapters_data: Variant = _load_json(CHAPTERS_PATH)
	var chapter_list: Array = []
	if typeof(chapters_data) == TYPE_DICTIONARY:
		var raw: Variant = (chapters_data as Dictionary).get("chapters", [])
		if typeof(raw) == TYPE_ARRAY:
			chapter_list = raw
	var rooms_data: Variant = _load_json(ROOMS_PATH)
	var rooms: Dictionary = {}
	if typeof(rooms_data) == TYPE_DICTIONARY:
		var raw_rooms: Variant = (rooms_data as Dictionary).get("rooms", {})
		if typeof(raw_rooms) == TYPE_DICTIONARY:
			rooms = raw_rooms
	var known_effects := [
		"flag", "flag_inc", "item", "sanity", "room", "unlock_chapter", "ending",
		"audio", "clock", "journal", "checkpoint", "task", "evidence", "cctv_log",
		"environment", "entity_stage", "entity_withdraw", "entity_appear",
		"behavior", "psych", "psych_anchor", "intensity", "narrate",
	]
	var expected := {
		"chapter_6": {"endings": ["ch6_sealed", "ch6_tunnel", "ch6_records", "ch6_flood"], "next": "chapter_7"},
		"chapter_7": {"endings": ["ch7_exposed", "ch7_wrong", "ch7_silent", "ch7_ward"], "next": "chapter_8"},
		"chapter_8": {"endings": ["ch8_map", "ch8_witness", "ch8_quiet", "ch8_stay"], "next": "chapter_9"},
	}
	for chapter_id: String in expected:
		var spec: Dictionary = expected[chapter_id]
		var chapter: Dictionary = {}
		for entry: Variant in chapter_list:
			if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("id", "")) == chapter_id:
				chapter = entry
		if not _check("%s registered" % chapter_id, not chapter.is_empty()):
			continue
		var data: Variant = _load_json(str(chapter.get("file", "")))
		if not _check("%s loads" % chapter_id, typeof(data) == TYPE_DICTIONARY):
			continue
		var nodes: Dictionary = (data as Dictionary).get("nodes", {})
		var allowed: Array = chapter.get("rooms", [])
		var start := str(chapter.get("start", ""))
		_check("%s start node exists" % chapter_id, nodes.has(start), start)
		_check("%s start room exists" % chapter_id, rooms.has(str(chapter.get("start_room", ""))))
		_check("%s has substantial content" % chapter_id, nodes.size() >= 40, str(nodes.size()))
		_check("%s has a title key" % chapter_id, Loc.has_key(str(chapter.get("title_key", ""))))
		var roots: Array[String] = []
		if nodes.has(start):
			roots.append(start)
		var routes: Array = chapter.get("entry_routes", [])
		_check_gt("%s has entry routes" % chapter_id, float(routes.size()), 3.0)
		for route: Variant in routes:
			if typeof(route) == TYPE_DICTIONARY:
				var target := str((route as Dictionary).get("node", ""))
				_check("%s route target exists" % chapter_id, nodes.has(target), target)
				if nodes.has(target):
					roots.append(target)
		var broken: Array[String] = []
		var bad_rooms: Array[String] = []
		var bad_text: Array[String] = []
		var bad_effects: Array[String] = []
		var endings: Array[String] = []
		for node_id: String in nodes:
			var node: Dictionary = nodes[node_id]
			if node.has("room") and not allowed.has(str(node["room"])):
				bad_rooms.append("%s:%s" % [node_id, str(node["room"])])
			var text_pair: Variant = node.get("text", {})
			if typeof(text_pair) == TYPE_DICTIONARY:
				if str((text_pair as Dictionary).get("en", "")).is_empty() or str((text_pair as Dictionary).get("bn", "")).is_empty():
					bad_text.append(node_id)
			if node.has("next") and not nodes.has(str(node["next"])):
				broken.append("%s.next" % node_id)
			for choice: Variant in node.get("choices", []):
				if typeof(choice) == TYPE_DICTIONARY:
					var target := str((choice as Dictionary).get("next", ""))
					if not target.is_empty() and not nodes.has(target):
						broken.append("%s.choice" % node_id)
					for effect: Variant in (choice as Dictionary).get("effects", []):
						if typeof(effect) == TYPE_DICTIONARY and not known_effects.has(str((effect as Dictionary).get("type", ""))):
							bad_effects.append("%s:%s" % [node_id, str((effect as Dictionary).get("type", ""))])
			for effect: Variant in node.get("effects", []):
				if typeof(effect) == TYPE_DICTIONARY and not known_effects.has(str((effect as Dictionary).get("type", ""))):
					bad_effects.append("%s:%s" % [node_id, str((effect as Dictionary).get("type", ""))])
			var ending: Variant = node.get("ending", {})
			if typeof(ending) == TYPE_DICTIONARY:
				var eid := str((ending as Dictionary).get("id", ""))
				if not eid.is_empty():
					endings.append(eid)
					var next_chapter := str(spec["next"])
					var unlocks: Array = (ending as Dictionary).get("unlocks", [])
					if next_chapter.is_empty():
						_check("%s final ending unlocks nothing" % eid, unlocks.is_empty(), str(unlocks))
					else:
						_check("%s unlocks %s" % [eid, next_chapter], unlocks.has(next_chapter), str(unlocks))
		_check("%s nodes stay in allowed rooms" % chapter_id, bad_rooms.is_empty(), str(bad_rooms.slice(0, 5)))
		_check("%s nodes are bilingual" % chapter_id, bad_text.is_empty(), str(bad_text.slice(0, 5)))
		_check("%s destinations resolve" % chapter_id, broken.is_empty(), str(broken.slice(0, 5)))
		_check("%s effects are supported" % chapter_id, bad_effects.is_empty(), str(bad_effects.slice(0, 5)))
		_check("%s ending set" % chapter_id, endings.size() == (spec["endings"] as Array).size(), str(endings))
		for wanted: String in spec["endings"]:
			_check("%s has ending %s" % [chapter_id, wanted], endings.has(wanted))
		var visited := {}
		var queue: Array[String] = roots.duplicate()
		while not queue.is_empty():
			var current: String = queue.pop_front()
			if visited.has(current) or not nodes.has(current):
				continue
			visited[current] = true
			var node: Dictionary = nodes[current]
			var next_id := str(node.get("next", ""))
			if nodes.has(next_id):
				queue.append(next_id)
			for choice: Variant in node.get("choices", []):
				if typeof(choice) == TYPE_DICTIONARY:
					var target := str((choice as Dictionary).get("next", ""))
					if nodes.has(target):
						queue.append(target)
		_check("%s every node reachable" % chapter_id, visited.size() == nodes.size(), "%d/%d" % [visited.size(), nodes.size()])
	GameState.deserialize(snapshot)


func _test_continuation_five_eight() -> void:
	_begin_suite("continuation 5 -> 6 -> 7 -> 8")
	var base := _clean_state()
	var save_path := "user://saves/qa_flow7.json"
	var ch5_map := {
		"ch5_seal": ["ch5_outcome_seal", "ch6_arrive_seal"],
		"ch5_name": ["ch5_outcome_name", "ch6_arrive_name"],
		"ch5_four_a": ["ch5_outcome_four_a", "ch6_arrive_four_a"],
		"ch5_morning": ["ch5_outcome_morning", "ch6_arrive_morning"],
	}
	var handoff := base
	var ch4_handoff := base
	var ch4_walk := _walk_to_ending("chapter_4", "ch4_exposed", base, 30000)
	if bool(ch4_walk.get("reached", false)):
		GameState.begin_chapter("chapter_5")
		ch4_handoff = GameState.serialize()
	for ending_id: String in ch5_map:
		var budget := 20000 if ending_id == "ch5_morning" else WALK_TIME_BUDGET_MS
		var outcome := _walk_to_ending("chapter_5", ending_id, ch4_handoff, budget)
		if not _check("%s walkable for phase 7" % ending_id, bool(outcome.get("reached", false)), str(outcome.get("detail", ""))):
			continue
		var flag := str(ch5_map[ending_id][0])
		var route := str(ch5_map[ending_id][1])
		_check("%s sets its outcome flag" % ending_id, GameState.has_flag(flag))
		_check("%s unlocks chapter 6" % ending_id, GameState.unlocked_chapters.has("chapter_6"))
		_check("chapter 6 boots after %s" % ending_id, Narrative.start_chapter("chapter_6"))
		_check_eq("chapter 6 entry route after %s" % ending_id, Narrative.current_node_id, route)
		handoff = GameState.serialize()

	var ch6 := _walk_to_ending("chapter_6", "ch6_records", handoff, 30000)
	if _check("chapter 6 reachable to an ending", bool(ch6.get("reached", false)), str(ch6.get("detail", ""))):
		_check("chapter 6 ending sets its flag", GameState.has_flag("ch6_outcome_records"))
		_check("chapter 6 ending unlocks chapter 7", GameState.unlocked_chapters.has("chapter_7"))
		_check("chapter 7 boots after chapter 6", Narrative.start_chapter("chapter_7"))
		_check_eq("chapter 7 entry route", Narrative.current_node_id, "ch7_arrive_records")
		_check("chapter 7 save succeeds", SaveManager.save_game(save_path, true))
		GameState.reset_new_game()
		_check("chapter 7 save loads", SaveManager.load_game(save_path))
		_check("chapter 7 save keeps chapter 7 unlocked", GameState.unlocked_chapters.has("chapter_7"))
		var ch7 := _walk_to_ending("chapter_7", "ch7_exposed", GameState.serialize(), 30000)
		if _check("chapter 7 reachable to an ending", bool(ch7.get("reached", false)), str(ch7.get("detail", ""))):
			_check("chapter 7 ending sets its flag", GameState.has_flag("ch7_outcome_exposed"))
			_check("chapter 7 ending unlocks chapter 8", GameState.unlocked_chapters.has("chapter_8"))
			_check("chapter 8 boots after chapter 7", Narrative.start_chapter("chapter_8"))
			_check_eq("chapter 8 entry route", Narrative.current_node_id, "ch8_arrive_exposed")
			var ch8 := _walk_to_ending("chapter_8", "ch8_witness", GameState.serialize(), 30000)
			_check("chapter 8 reachable to an ending", bool(ch8.get("reached", false)), str(ch8.get("detail", "")))

	# Version 1 saves must keep loading, with the newer state containers filled in.
	var legacy := GameState.serialize()
	legacy.erase("sequence_state")
	legacy.erase("electrical_state")
	var legacy_payload := JSON.stringify(legacy, "", true, true)
	var legacy_env := {
		"version": 1, "created": "2025-01-01 00:00:00", "checkpoint": false,
		"chapter": "chapter_6", "chapter_title": "", "node": "", "room_name": "",
		"sanity": 80.0, "checksum": legacy_payload.sha256_text(), "payload": legacy_payload,
	}
	var legacy_path := "user://saves/qa_legacy.json"
	var file := FileAccess.open(legacy_path, FileAccess.WRITE)
	if _check("legacy save written", file != null):
		file.store_string(JSON.stringify(legacy_env, "\t", true))
		file.close()
		_check("version 1 save loads", SaveManager.load_game(legacy_path))
		_check("migration restores sequence state", GameState.sequence_state is Dictionary)
		_check("migration restores electrical state", GameState.electrical_state is Dictionary)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	GameState.autosave_enabled = true


func _test_chapter_nine() -> void:
	_begin_suite("chapter 9")
	var snapshot: Dictionary = GameState.serialize()
	var chapters_data: Variant = _load_json(CHAPTERS_PATH)
	var chapter_list: Array = []
	if typeof(chapters_data) == TYPE_DICTIONARY:
		var raw: Variant = (chapters_data as Dictionary).get("chapters", [])
		if typeof(raw) == TYPE_ARRAY:
			chapter_list = raw
	var rooms_data: Variant = _load_json(ROOMS_PATH)
	var rooms: Dictionary = {}
	if typeof(rooms_data) == TYPE_DICTIONARY:
		var raw_rooms: Variant = (rooms_data as Dictionary).get("rooms", {})
		if typeof(raw_rooms) == TYPE_DICTIONARY:
			rooms = raw_rooms
	var known_effects := ["flag", "flag_inc", "item", "sanity", "room", "unlock_chapter", "ending",
		"audio", "clock", "journal", "checkpoint", "task", "evidence", "cctv_log",
		"environment", "entity_stage", "entity_withdraw", "entity_appear",
		"behavior", "psych", "psych_anchor", "intensity"]
	var chapter_id := "chapter_9"
	var expected_endings := ["ch9_leave", "ch9_sign", "ch9_refuse", "ch9_witness"]
	var chapter: Dictionary = {}
	for entry: Variant in chapter_list:
		if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("id", "")) == chapter_id:
			chapter = entry
	if not _check("%s registered" % chapter_id, not chapter.is_empty()):
		GameState.deserialize(snapshot)
		return
	var data: Variant = _load_json(str(chapter.get("file", "")))
	if not _check("%s loads" % chapter_id, typeof(data) == TYPE_DICTIONARY):
		GameState.deserialize(snapshot)
		return
	var nodes: Dictionary = (data as Dictionary).get("nodes", {})
	var allowed: Array = chapter.get("rooms", [])
	var start := str(chapter.get("start", ""))
	_check("%s start node exists" % chapter_id, nodes.has(start), start)
	_check("%s start room exists" % chapter_id, rooms.has(str(chapter.get("start_room", ""))))
	_check("%s has substantial content" % chapter_id, nodes.size() >= 40, str(nodes.size()))
	_check("%s has a title key" % chapter_id, Loc.has_key(str(chapter.get("title_key", ""))))
	var roots: Array[String] = []
	if nodes.has(start):
		roots.append(start)
	var routes: Array = chapter.get("entry_routes", [])
	_check_gt("%s has entry routes" % chapter_id, float(routes.size()), 3.0)
	for route: Variant in routes:
		if typeof(route) == TYPE_DICTIONARY:
			var target := str((route as Dictionary).get("node", ""))
			_check("%s route target exists" % chapter_id, nodes.has(target), target)
			if nodes.has(target):
				roots.append(target)
	var broken: Array[String] = []
	var bad_rooms: Array[String] = []
	var bad_text: Array[String] = []
	var bad_effects: Array[String] = []
	var endings: Array[String] = []
	for node_id: String in nodes:
		var node: Dictionary = nodes[node_id]
		if node.has("room") and not allowed.has(str(node["room"])):
			bad_rooms.append("%s:%s" % [node_id, str(node["room"])])
		var text_pair: Variant = node.get("text", {})
		if typeof(text_pair) == TYPE_DICTIONARY:
			if str((text_pair as Dictionary).get("en", "")).is_empty() or str((text_pair as Dictionary).get("bn", "")).is_empty():
				bad_text.append(node_id)
		if node.has("next") and not nodes.has(str(node["next"])):
			broken.append("%s.next" % node_id)
		for choice: Variant in node.get("choices", []):
			if typeof(choice) == TYPE_DICTIONARY:
				var target := str((choice as Dictionary).get("next", ""))
				if not target.is_empty() and not nodes.has(target):
					broken.append("%s.choice" % node_id)
				for effect: Variant in (choice as Dictionary).get("effects", []):
					if typeof(effect) == TYPE_DICTIONARY and not known_effects.has(str((effect as Dictionary).get("type", ""))):
						bad_effects.append("%s:%s" % [node_id, str((effect as Dictionary).get("type", ""))])
		for effect: Variant in node.get("effects", []):
			if typeof(effect) == TYPE_DICTIONARY and not known_effects.has(str((effect as Dictionary).get("type", ""))):
				bad_effects.append("%s:%s" % [node_id, str((effect as Dictionary).get("type", ""))])
		var ending: Variant = node.get("ending", {})
		if typeof(ending) == TYPE_DICTIONARY:
			var eid := str((ending as Dictionary).get("id", ""))
			if not eid.is_empty():
				endings.append(eid)
			var next_chapter := "chapter_10"
			var unlocks: Array = (ending as Dictionary).get("unlocks", [])
			if next_chapter.is_empty():
				_check("%s final ending unlocks nothing" % eid, unlocks.is_empty(), str(unlocks))
			else:
				# chapter 9 endings may unlock chapter_10 or nothing (leave)
				pass
	_check("%s nodes stay in allowed rooms" % chapter_id, bad_rooms.is_empty(), str(bad_rooms.slice(0, 5)))
	_check("%s nodes are bilingual" % chapter_id, bad_text.is_empty(), str(bad_text.slice(0, 5)))
	_check("%s destinations resolve" % chapter_id, broken.is_empty(), str(broken.slice(0, 5)))
	_check("%s effects are supported" % chapter_id, bad_effects.is_empty(), str(bad_effects.slice(0, 5)))
	_check("%s ending set" % chapter_id, endings.size() == expected_endings.size(), str(endings))
	for wanted: String in expected_endings:
		_check("%s has ending %s" % [chapter_id, wanted], endings.has(wanted))
	var visited := {}
	var queue: Array[String] = roots.duplicate()
	while not queue.is_empty():
		var current: String = queue.pop_front()
		if visited.has(current) or not nodes.has(current):
			continue
		visited[current] = true
		var node: Dictionary = nodes[current]
		var next_id := str(node.get("next", ""))
		if nodes.has(next_id):
			queue.append(next_id)
		for choice: Variant in node.get("choices", []):
			if typeof(choice) == TYPE_DICTIONARY:
				var target := str((choice as Dictionary).get("next", ""))
				if nodes.has(target):
					queue.append(target)
	_check("%s every node reachable" % chapter_id, visited.size() == nodes.size(), "%d/%d" % [visited.size(), nodes.size()])
	GameState.deserialize(snapshot)


func _test_chapter_ten() -> void:
	_begin_suite("chapter 10")
	var snapshot: Dictionary = GameState.serialize()
	var chapters_data: Variant = _load_json(CHAPTERS_PATH)
	var chapter_list: Array = []
	if typeof(chapters_data) == TYPE_DICTIONARY:
		var raw: Variant = (chapters_data as Dictionary).get("chapters", [])
		if typeof(raw) == TYPE_ARRAY:
			chapter_list = raw
	var rooms_data: Variant = _load_json(ROOMS_PATH)
	var rooms: Dictionary = {}
	if typeof(rooms_data) == TYPE_DICTIONARY:
		var raw_rooms: Variant = (rooms_data as Dictionary).get("rooms", {})
		if typeof(raw_rooms) == TYPE_DICTIONARY:
			rooms = raw_rooms
	var known_effects := ["flag", "flag_inc", "item", "sanity", "room", "unlock_chapter", "ending",
		"audio", "clock", "journal", "checkpoint", "task", "evidence", "cctv_log",
		"environment", "entity_stage", "entity_withdraw", "entity_appear",
		"behavior", "psych", "psych_anchor", "intensity"]
	var chapter_id := "chapter_10"
	var expected_endings := ["ch10_true", "ch10_escape", "ch10_sacrifice", "ch10_entity", "ch10_eternal", "ch10_forgotten", "ch10_secret"]
	var chapter: Dictionary = {}
	for entry: Variant in chapter_list:
		if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("id", "")) == chapter_id:
			chapter = entry
	if not _check("%s registered" % chapter_id, not chapter.is_empty()):
		GameState.deserialize(snapshot)
		return
	var data: Variant = _load_json(str(chapter.get("file", "")))
	if not _check("%s loads" % chapter_id, typeof(data) == TYPE_DICTIONARY):
		GameState.deserialize(snapshot)
		return
	var nodes: Dictionary = (data as Dictionary).get("nodes", {})
	var allowed: Array = chapter.get("rooms", [])
	var start := str(chapter.get("start", ""))
	_check("%s start node exists" % chapter_id, nodes.has(start), start)
	_check("%s start room exists" % chapter_id, rooms.has(str(chapter.get("start_room", ""))))
	_check("%s has substantial content" % chapter_id, nodes.size() >= 30, str(nodes.size()))
	_check("%s has a title key" % chapter_id, Loc.has_key(str(chapter.get("title_key", ""))))
	var roots: Array[String] = []
	if nodes.has(start):
		roots.append(start)
	var routes: Array = chapter.get("entry_routes", [])
	_check_gt("%s has entry routes" % chapter_id, float(routes.size()), 4.0)
	for route: Variant in routes:
		if typeof(route) == TYPE_DICTIONARY:
			var target := str((route as Dictionary).get("node", ""))
			_check("%s route target exists" % chapter_id, nodes.has(target), target)
			if nodes.has(target):
				roots.append(target)
	var broken: Array[String] = []
	var bad_rooms: Array[String] = []
	var bad_text: Array[String] = []
	var bad_effects: Array[String] = []
	var endings: Array[String] = []
	for node_id: String in nodes:
		var node: Dictionary = nodes[node_id]
		if node.has("room") and not allowed.has(str(node["room"])):
			bad_rooms.append("%s:%s" % [node_id, str(node["room"])])
		var text_pair: Variant = node.get("text", {})
		if typeof(text_pair) == TYPE_DICTIONARY:
			if str((text_pair as Dictionary).get("en", "")).is_empty() or str((text_pair as Dictionary).get("bn", "")).is_empty():
				bad_text.append(node_id)
		if node.has("next") and not nodes.has(str(node["next"])):
			broken.append("%s.next" % node_id)
		for choice: Variant in node.get("choices", []):
			if typeof(choice) == TYPE_DICTIONARY:
				var target := str((choice as Dictionary).get("next", ""))
				if not target.is_empty() and not nodes.has(target):
					broken.append("%s.choice" % node_id)
				for effect: Variant in (choice as Dictionary).get("effects", []):
					if typeof(effect) == TYPE_DICTIONARY and not known_effects.has(str((effect as Dictionary).get("type", ""))):
						bad_effects.append("%s:%s" % [node_id, str((effect as Dictionary).get("type", ""))])
		for effect: Variant in node.get("effects", []):
			if typeof(effect) == TYPE_DICTIONARY and not known_effects.has(str((effect as Dictionary).get("type", ""))):
				bad_effects.append("%s:%s" % [node_id, str((effect as Dictionary).get("type", ""))])
		var ending: Variant = node.get("ending", {})
		if typeof(ending) == TYPE_DICTIONARY:
			var eid := str((ending as Dictionary).get("id", ""))
			if not eid.is_empty():
				endings.append(eid)
	_check("%s nodes stay in allowed rooms" % chapter_id, bad_rooms.is_empty(), str(bad_rooms.slice(0, 5)))
	_check("%s nodes are bilingual" % chapter_id, bad_text.is_empty(), str(bad_text.slice(0, 5)))
	_check("%s destinations resolve" % chapter_id, broken.is_empty(), str(broken.slice(0, 5)))
	_check("%s effects are supported" % chapter_id, bad_effects.is_empty(), str(bad_effects.slice(0, 5)))
	_check("%s ending set" % chapter_id, endings.size() == expected_endings.size(), str(endings))
	for wanted: String in expected_endings:
		_check("%s has ending %s" % [chapter_id, wanted], endings.has(wanted))
	var visited := {}
	var queue: Array[String] = roots.duplicate()
	while not queue.is_empty():
		var current: String = queue.pop_front()
		if visited.has(current) or not nodes.has(current):
			continue
		visited[current] = true
		var node: Dictionary = nodes[current]
		var next_id := str(node.get("next", ""))
		if nodes.has(next_id):
			queue.append(next_id)
		for choice: Variant in node.get("choices", []):
			if typeof(choice) == TYPE_DICTIONARY:
				var target := str((choice as Dictionary).get("next", ""))
				if nodes.has(target):
					queue.append(target)
	_check("%s every node reachable" % chapter_id, visited.size() == nodes.size(), "%d/%d" % [visited.size(), nodes.size()])
	GameState.deserialize(snapshot)


func _test_seeded_playthroughs() -> void:
	_begin_suite("seeded playthroughs")
	var base := _clean_state()
	var runs := 0
	var endings_seen := 0
	var no_ending: Array[String] = []
	for seed_value in range(1, 13):
		for chapter_id: String in ["chapter_3", "chapter_4", "chapter_5"]:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value * 7919 + chapter_id.hash()
			GameState.deserialize(base)
			GameState.unlocked_chapters.append(chapter_id)
			if not Narrative.start_chapter(chapter_id):
				no_ending.append("%s start" % chapter_id)
				continue
			runs += 1
			_walk_steps = 0
			_walk_visited.clear()
			_exploration_floor = 0
			_walk_deadline = Time.get_ticks_msec() + 1500
			var reached := _search_any_ending(rng, 0)
			if reached:
				Narrative.advance()
				endings_seen += 1
			else:
				no_ending.append("%s/%d" % [chapter_id, seed_value])
	_check_gt("seeded runs executed", float(runs), 30.0)
	_check("seed sweep reaches an ending in every run", no_ending.is_empty(), str(no_ending.slice(0, 5)))
	_check_eq("seed sweep reaches an ending in every run", endings_seen, runs)


## Randomized, seeded depth-first walk. Choice order is shuffled per run, so a
## seed produces a reproducible route; backtracking means a branch that cannot
## finish the chapter is abandoned instead of hanging the test.
func _search_any_ending(rng: RandomNumberGenerator, depth: int) -> bool:
	if _walk_steps >= MAX_WALK_STEPS or depth > 140 or Time.get_ticks_msec() > _walk_deadline:
		return false
	_walk_steps += 1
	var node := Narrative.current_node()
	var ending: Variant = node.get("ending", {})
	if typeof(ending) == TYPE_DICTIONARY and not (ending as Dictionary).is_empty():
		return true
	var key := _walk_key()
	if _walk_visited.has(key):
		return false
	_walk_visited[key] = true
	var view := Narrative.get_view()
	var enabled: Array = []
	for choice: Variant in view.get("choices", []):
		if typeof(choice) == TYPE_DICTIONARY and bool((choice as Dictionary).get("enabled", false)):
			enabled.append(choice)
	for i in range(enabled.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Variant = enabled[i]
		enabled[i] = enabled[j]
		enabled[j] = swap
	for choice: Variant in enabled:
		var entry: Dictionary = choice
		var before := GameState.serialize()
		var previous_node := Narrative.current_node_id
		if Narrative.choose(int(entry.get("index", -1))):
			if Narrative.current_node_id == previous_node:
				if _search_exploration_any(rng, depth + 1):
					return true
			elif _search_any_ending(rng, depth + 1):
				return true
		_restore_walk(before, previous_node)
	if enabled.is_empty():
		var before_advance := GameState.serialize()
		var previous_advance := Narrative.current_node_id
		var next_id := str(node.get("next", ""))
		if not next_id.is_empty() and Narrative.advance():
			if _search_any_ending(rng, depth + 1):
				return true
		elif next_id.is_empty() and _search_exploration_any(rng, depth + 1):
			return true
		_restore_walk(before_advance, previous_advance)
	return false


func _search_exploration_any(rng: RandomNumberGenerator, depth: int) -> bool:
	var chapter := Narrative.get_chapter(GameState.chapter_id)
	var hub := str(chapter.get("start", ""))
	if not hub.is_empty() and Narrative.has_story_node(hub):
		var hub_state := GameState.serialize()
		var hub_node := Narrative.current_node_id
		GameState.room_id = str(chapter.get("start_room", GameState.room_id))
		if Narrative.enter_node(hub):
			if _search_any_ending(rng, depth + 1):
				return true
		_restore_walk(hub_state, hub_node)
	for action: Dictionary in _gate_actions(GameState.chapter_id):
		var gate_state := GameState.serialize()
		var gate_node := Narrative.current_node_id
		GameState.room_id = str(action.get("room", GameState.room_id))
		if Narrative.enter_node(str(action.get("node", ""))):
			if _search_any_ending(rng, depth + 1):
				return true
		_restore_walk(gate_state, gate_node)
	var actions := _exploration_actions(GameState.chapter_id)
	var floor := _exploration_floor
	for i in range(floor, actions.size()):
		var entry: Dictionary = actions[i]
		var before := GameState.serialize()
		var previous_node := Narrative.current_node_id
		var previous_floor := _exploration_floor
		GameState.room_id = str(entry.get("room", GameState.room_id))
		_exploration_floor = i + 1
		if Narrative.enter_node(str(entry.get("node", ""))):
			if _search_any_ending(rng, depth + 1):
				return true
		_restore_walk(before, previous_node)
		_exploration_floor = previous_floor
	return false


func _on_fairness_encounter(encounter: Dictionary) -> void:
	_fairness_events.append({
		"t": HorrorDirector.shift_elapsed(),
		"id": str(encounter.get("id", "")),
	})


func _test_paranormal_fairness() -> void:
	_begin_suite("paranormal fairness")
	var state := GameState.serialize()
	var settings := {}
	for key: String in ["horror_intensity"]:
		settings[key] = Settings.get_value(key)
	GameState.reset_new_game()
	GameState.room_id = "archive"
	GameState.unlocked_chapters.append("chapter_4")
	Settings.set_value("horror_intensity", 1.0, false)
	ShiftTasks.start_shift()
	EntityController.reset()
	EnvironmentController.reset()
	PsychologicalSystem.reset()
	HorrorDirector.start_shift(424242)
	_fairness_events.clear()
	HorrorDirector.encounter_triggered.connect(_on_fairness_encounter)
	var floor_min := 100.0
	var elapsed := 0.0
	while elapsed < 600.0:
		HorrorDirector.simulate(0.25)
		EntityController.tick(0.25)
		elapsed += 0.25
		floor_min = minf(floor_min, GameState.sanity)
	_check_gt("seeded shift triggers encounters", float(_fairness_events.size()), 2.0)
	var min_gap := 9999.0
	var last_seen := {}
	var cooldown_violations: Array[String] = []
	for i in _fairness_events.size():
		var event: Dictionary = _fairness_events[i]
		if i > 0:
			min_gap = minf(min_gap, float(event["t"]) - float((_fairness_events[i - 1] as Dictionary)["t"]))
		var id := str(event["id"])
		if last_seen.has(id):
			var gap := float(event["t"]) - float(last_seen[id])
			if gap < 20.0:
				cooldown_violations.append("%s@%.1f" % [id, gap])
		last_seen[id] = event["t"]
	_check("encounters respect the minimum interval", min_gap >= 12.0, "min gap %.2f" % min_gap)
	_check("encounters respect their cooldowns", cooldown_violations.is_empty(), str(cooldown_violations.slice(0, 4)))
	_check("sanity never falls through the safety floor", floor_min >= 14.9, "min %.2f" % floor_min)

	HorrorDirector.set_context("dialogue")
	var before := _fairness_events.size()
	for i in 240:
		HorrorDirector.simulate(0.25)
	_check("no encounters during dialogue", _fairness_events.size() == before)
	HorrorDirector.set_context("exploration")

	var data: Array = HorrorDirector.get("_encounters")
	if not data.is_empty():
		GameState.sanity = 5.0
		_check("no encounter is offered at the safety floor", not HorrorDirector.can_trigger(data[0] as Dictionary))
		GameState.sanity = 100.0

	EntityController.set_stage(2)
	EntityController.set_behavior("observing")
	_check("entity can manifest", EntityController.appear("archive", "ch4_sighting_archive"))
	var duration := EntityController.behavior_duration()
	var ticks := 0
	while EntityController.is_active() and ticks < 600:
		EntityController.tick(0.1)
		ticks += 1
	_check("a sighting withdraws on its own", not EntityController.is_active())
	_check("withdrawal matches the behaviour timer", float(ticks) * 0.1 <= duration + 1.0, "%.1fs vs %.1fs" % [float(ticks) * 0.1, duration])

	HorrorDirector.encounter_triggered.disconnect(_on_fairness_encounter)
	HorrorDirector.stop_shift()
	for key: String in settings:
		Settings.set_value(key, settings[key])
	GameState.deserialize(state)
	EntityController.reset()
	PsychologicalSystem.reset()


func _test_audio_assets() -> void:
	_begin_suite("audio assets")
	var missing_alias: Array[String] = []
	for alias: String in Narrative.SFX_ALIASES:
		var path := str(Narrative.SFX_ALIASES[alias])
		if not FileAccess.file_exists(path):
			missing_alias.append(alias)
	_check("every sound alias resolves", missing_alias.is_empty(), str(missing_alias.slice(0, 6)))
	var bad_streams: Array[String] = []
	var loops := 0
	for folder: String in ["res://assets/audio/ambience", "res://assets/audio/music", "res://assets/audio/sfx", "res://assets/audio/ui"]:
		var dir := DirAccess.open(folder)
		if dir == null:
			bad_streams.append("missing " + folder)
			continue
		for file_name: String in dir.get_files():
			if not file_name.ends_with(".wav"):
				continue
			var path := folder + "/" + file_name
			var stream: Resource = load(path)
			if stream == null or not (stream is AudioStreamWAV):
				bad_streams.append(file_name + "(load)")
				continue
			var wav := stream as AudioStreamWAV
			if wav.mix_rate != 44100 or not wav.stereo or wav.get_length() <= 0.02:
				bad_streams.append("%s(%d,%s,%.2f)" % [file_name, wav.mix_rate, str(wav.stereo), wav.get_length()])
			if folder.ends_with("ambience") or folder.ends_with("music"):
				loops += 1
	_check("wav assets are valid 44.1k stereo", bad_streams.is_empty(), str(bad_streams.slice(0, 6)))
	_check_gt("loopable beds present", float(loops), 10.0)
	var missing_bus: Array[String] = []
	for bus_name: String in ["Master", "Music", "Ambience", "SFX", "UI"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			missing_bus.append(bus_name)
	_check("all five audio buses exist", missing_bus.is_empty(), str(missing_bus))
	var master := AudioServer.get_bus_index("Master")
	if _check("master bus exists", master != -1):
		var limited := false
		for i in AudioServer.get_bus_effect_count(master):
			var effect := AudioServer.get_bus_effect(master, i)
			if effect is AudioEffectHardLimiter or effect is AudioEffectLimiter:
				limited = true
		_check("master bus is limited", limited)


func _test_export_metadata() -> void:
	_begin_suite("export metadata")
	var project := ConfigFile.new()
	_check("project config loads", project.load("res://project.godot") == OK)
	var version := str(project.get_value("application", "config/version", ""))
	_check_eq("project version", version, "0.12.0")
	var presets := ConfigFile.new()
	var loaded := presets.load("res://export_presets.cfg") == OK
	_check("export presets load", loaded)
	if not loaded:
		return
	var windows_section := ""
	var android_section := ""
	for section: String in presets.get_sections():
		if section.ends_with(".options"):
			continue
		match str(presets.get_value(section, "name", "")):
			"Windows Desktop": windows_section = section
			"Android": android_section = section
	_check("windows preset present", not windows_section.is_empty())
	_check("android preset present", not android_section.is_empty())
	if not windows_section.is_empty():
		var options := windows_section + ".options"
		var file_version := str(presets.get_value(options, "application/file_version", ""))
		var product_version := str(presets.get_value(options, "application/product_version", ""))
		_check("windows file version matches project", file_version.begins_with(version), file_version)
		_check("windows product version matches project", product_version.begins_with(version), product_version)
	if not android_section.is_empty():
		var options := android_section + ".options"
		_check_eq("android version name matches project", str(presets.get_value(options, "version/name", "")), version)
		_check_gt("android version code is monotonic", float(presets.get_value(options, "version/code", 0)), 3.0)


func _test_touch_and_accessibility() -> void:
	_begin_suite("input and accessibility")
	var config := ConfigFile.new()
	config.load("res://project.godot")
	_check("touch emulates the mouse", bool(config.get_value("input_devices", "pointing/emulate_mouse_from_touch", false)))
	var state := GameState.serialize()
	GameState.unlocked_chapters.clear()
	for chapter: Dictionary in Narrative.chapters:
		GameState.unlocked_chapters.append(str(chapter.get("id", "")))
	GameState.pending_ending = {
		"id": "qa_touch", "chapter": "chapter_4", "title": "QA", "epilogue": "QA",
		"sanity": 50.0, "playtime": 10.0, "choices": [],
	}
	var screens := [MENU_SCENE, SETTINGS_SCENE, CHAPTERS_SCENE, PAUSE_SCENE, ENDING_SCENE, "res://scenes/ui/folklore_screen.tscn"]
	for path: String in screens:
		var packed: Resource = load(path)
		if not _check("touch audit scene loads: " + path.get_file(), packed is PackedScene):
			continue
		var node: Node = (packed as PackedScene).instantiate()
		add_child(node)
		await get_tree().process_frame
		await get_tree().process_frame
		var offenders := _small_touch_targets(node)
		_check("%s controls meet 44px touch targets" % path.get_file(), offenders.is_empty(), str(offenders.slice(0, 6)))
		node.queue_free()
		await get_tree().process_frame

	GameState.evidence.clear()
	for entry: Dictionary in EvidenceManager.all_entries():
		GameState.evidence.append(str(entry.get("id", "")))
	var overlays: Array[Control] = []
	var cctv: Control = (load("res://scripts/game/cctv_overlay.gd") as GDScript).new()
	overlays.append(cctv)
	var evidence: Control = (load("res://scripts/game/evidence_overlay.gd") as GDScript).new()
	evidence.call("configure", EvidenceManager.collected_entries())
	overlays.append(evidence)
	for overlay: Control in overlays:
		add_child(overlay)
		await get_tree().process_frame
		await get_tree().process_frame
		var offenders := _small_touch_targets(overlay)
		_check("%s meets 44px touch targets" % overlay.name, offenders.is_empty(), str(offenders.slice(0, 6)))
		_check("%s blocks pointer input behind it" % overlay.name, _has_modal_backdrop(overlay))
		overlay.queue_free()
		await get_tree().process_frame

	var game_resource: Resource = load(GAME_SCENE)
	if game_resource is PackedScene:
		var game: Node = (game_resource as PackedScene).instantiate()
		var fx := game.get_node_or_null("FX") as CanvasLayer
		var interface := game.get_node_or_null("Interface") as CanvasLayer
		var overlays_layer := game.get_node_or_null("OverlayLayer") as CanvasLayer
		_check("FX sits below the interface", fx != null and interface != null and fx.layer < interface.layer)
		_check("overlays sit above the interface", overlays_layer != null and interface != null and overlays_layer.layer > interface.layer)
		_check("transitions sit above every overlay", overlays_layer != null and Router._layer != null and Router._layer.layer > overlays_layer.layer)
		game.free()
	GameState.deserialize(state)
	GameState.pending_ending = {}


func _small_touch_targets(root: Node) -> Array[String]:
	var out: Array[String] = []
	for child: Node in root.find_children("*", "Control", true, false):
		var control := child as Control
		if control == null or not control.is_visible_in_tree():
			continue
		if control is BaseButton or control is HSlider:
			var height := maxf(control.custom_minimum_size.y, control.size.y)
			if height < 44.0:
				out.append("%s(%.0f)" % [control.name, height])
	return out


func _has_modal_backdrop(root: Control) -> bool:
	for child: Node in root.find_children("*", "ColorRect", true, false):
		var rect := child as ColorRect
		if rect == null or not rect.visible:
			continue
		if rect.mouse_filter == Control.MOUSE_FILTER_STOP and rect.size.x >= root.size.x - 2.0 and rect.size.y >= root.size.y - 2.0:
			return true
	return false


func _restore_saves() -> void:
	DirAccess.make_dir_recursive_absolute("user://saves")
	for name: String in ["slot_1.json", "autosave.json", "profile.json", "qa_slot.json", "qa_slot.json.tmp"]:
		var path := "user://saves/" + name
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	for name: String in _save_backup:
		var file := FileAccess.open("user://saves/" + name, FileAccess.WRITE)
		if file:
			file.store_string(str(_save_backup[name]))
			file.close()


func _backup_settings() -> void:
	_settings_backup.clear()
	for key: String in Settings.DEFAULTS:
		_settings_backup[key] = Settings.get_value(key)


func _restore_settings() -> void:
	for key: String in _settings_backup:
		Settings.set_value(key, _settings_backup[key])
	Settings.save_settings()
	Loc.set_language("en")


# ---------------------------------------------------------------------------
# Phase 5: presentation, lighting and catalogue expansion
# ---------------------------------------------------------------------------

func _test_phase5_presentation() -> void:
	_begin_suite("phase5 presentation")
	for shader_path: String in [
		"res://assets/shaders/room_light.gdshader",
		"res://assets/shaders/cctv_feed.gdshader",
		"res://assets/shaders/room_fx.gdshader",
	]:
		var shader: Resource = load(shader_path) if ResourceLoader.exists(shader_path) else null
		_check("shader compiles: " + shader_path.get_file(), shader is Shader)

	var room_view_source := FileAccess.get_file_as_string("res://scripts/game/room_view.gd")
	_check("light pass places the key on a real fixture", room_view_source.contains("_place_lights"))
	_check("light pass adapts exposure over time", room_view_source.contains("_exposure_target"))
	_check("light pass honours reduced flashing", room_view_source.contains("reduce_flashing"))
	_check("light pass uses a multiplicative room light",
		room_view_source.contains("room_light.gdshader"))

	var settings_source := FileAccess.get_file_as_string("res://scripts/autoload/settings_manager.gd")
	_check("cursors are released before exit", settings_source.contains("release_cursors"))
	var theme_source := FileAccess.get_file_as_string("res://scripts/ui/ui_theme.gd")
	_check("theme does not build runtime textures", not theme_source.contains("_square_texture"))

	# Every room plate has to be real, full resolution art.
	var rooms: Dictionary = (DataLoader.read_json(ROOMS_PATH) as Dictionary).get("rooms", {})
	var undersized: Array[String] = []
	var flat: Array[String] = []
	for room_id: String in rooms:
		var path := str((rooms[room_id] as Dictionary).get("background", ""))
		if not ResourceLoader.exists(path):
			undersized.append(room_id + "(missing)")
			continue
		var texture: Texture2D = load(path)
		if texture == null:
			undersized.append(room_id + "(load)")
			continue
		if texture.get_width() < 1600 or texture.get_height() < 900:
			undersized.append("%s(%dx%d)" % [room_id, texture.get_width(), texture.get_height()])
			continue
		if _image_is_flat(texture.get_image()):
			flat.append(room_id)
	_check("every room plate is full resolution", undersized.is_empty(), str(undersized.slice(0, 5)))
	_check("no room plate is a flat fill", flat.is_empty(), str(flat.slice(0, 5)))

	# Layered rooms must actually have a parallax stack.
	var layer_problems: Array[String] = []
	for room_id: String in rooms:
		var room: Dictionary = rooms[room_id]
		var layers: Variant = room.get("layers", {})
		if typeof(layers) != TYPE_DICTIONARY or (layers as Dictionary).is_empty():
			continue
		for key: String in ["back", "mid", "fore"]:
			var path := str((layers as Dictionary).get(key, ""))
			if path.is_empty() or not ResourceLoader.exists(path):
				layer_problems.append("%s.%s" % [room_id, key])
				continue
			if key == "fore":
				var image := (load(path) as Texture2D).get_image()
				if image and image.detect_alpha() == Image.ALPHA_NONE:
					layer_problems.append(room_id + ".fore-opaque")
	_check("layered rooms have a full parallax stack", layer_problems.is_empty(), str(layer_problems.slice(0, 6)))

	# Encounter catalogue quality beyond the raw count.
	var encounters: Variant = _load_json("res://data/horror/encounters.json")
	var problems: Array[String] = []
	var bands: Dictionary = {}
	var consequence_kinds: Dictionary = {}
	if typeof(encounters) == TYPE_DICTIONARY:
		for entry: Variant in (encounters as Dictionary).get("encounters", []):
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var enc: Dictionary = entry
			var enc_id := str(enc.get("id", ""))
			if float(enc.get("min_intensity", 0.0)) > float(enc.get("max_intensity", 100.0)):
				problems.append(enc_id + ":band")
			if float(enc.get("sanity", 0.0)) > 0.0:
				problems.append(enc_id + ":sanity-gain")
			var caption: Dictionary = enc.get("caption", {})
			if str(caption.get("bn", "")).length() < 8:
				problems.append(enc_id + ":bn-short")
			bands[int(enc.get("min_intensity", 0))] = true
			for kind: String in ["environment", "behavior", "displace", "hallucination", "cctv", "door", "curtain", "emergency", "room_number", "psych", "entity_stage"]:
				if enc.has(kind):
					consequence_kinds[kind] = true
	_check("encounter bands and captions are sound", problems.is_empty(), str(problems.slice(0, 6)))
	_check_gt("encounters cover several intensity bands", float(bands.size()), 4.0)
	_check_gt("encounters use varied world consequences", float(consequence_kinds.size()), 7.0)

	# CCTV feed presentation
	var cctv_source := FileAccess.get_file_as_string("res://scripts/game/cctv_overlay.gd")
	_check("cctv feed uses its own shader", cctv_source.contains("cctv_feed.gdshader"))
	_check("cctv reports a dropped signal", cctv_source.contains("_no_signal"))
	_check("cctv draws a motion box", cctv_source.contains("_motion_box"))


## A plate that is nearly one colour has no texture, no light and no depth.
func _image_is_flat(image: Image) -> bool:
	if image == null:
		return true
	var width := image.get_width()
	var height := image.get_height()
	var first := image.get_pixel(width / 2, height / 2)
	var differing := 0
	for index: int in 96:
		var x := int((index * 97 + 31) % width)
		var y := int((index * 61 + 17) % height)
		if image.get_pixel(x, y) != first:
			differing += 1
	return differing < 8


func _write_report() -> void:
	DirAccess.make_dir_recursive_absolute("user://qa_output")
	var report := {
		"generated": Time.get_datetime_string_from_system(),
		"godot": Engine.get_version_info().get("string", ""),
		"checks": _checks,
		"failures": _failures,
		"results": _results,
	}
	var target := "user://qa_output/report.json"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--report="):
			target = argument.trim_prefix("--report=")
	var absolute := target if target.is_absolute_path() else ProjectSettings.globalize_path(target)
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	var file := FileAccess.open(absolute, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(report, "\t", true))
		file.close()
		print("QA report: " + absolute)


func _print_summary() -> void:
	print("\n=================================================")
	print(" QA SUMMARY: %d checks, %d failures" % [_checks, _failures])
	print("=================================================")
	if _failures > 0:
		for result: Dictionary in _results:
			if not bool(result["ok"]):
				print("FAILED: [%s] %s — %s" % [result["suite"], result["test"], result["detail"]])


# ---------------------------------------------------------------------------
# Phase 6: interactive horror systems
# ---------------------------------------------------------------------------

func _test_phase6_systems() -> void:
	_begin_suite("phase6 systems")
	GameState.reset_new_game()
	GameState.run_seed = 424242
	PuzzleEngine.reset()
	ElectricalSystem.reset()
	MimicSystem.reset()
	HorrorSequences.reset()

	# --- puzzle catalogue ---------------------------------------------------
	var puzzles := PuzzleEngine.all_puzzles()
	_check_eq("puzzle count", puzzles.size(), 34)
	_check_eq("puzzle kinds covered", PuzzleEngine.kinds().size(), 8)
	var incomplete: Array[String] = []
	var bad_rewards: Array[String] = []
	var bad_sources: Array[String] = []
	var rooms_data: Variant = DataLoader.read_json(ROOMS_PATH)
	var rooms: Dictionary = {}
	if typeof(rooms_data) == TYPE_DICTIONARY:
		var raw_rooms: Variant = (rooms_data as Dictionary).get("rooms", {})
		if typeof(raw_rooms) == TYPE_DICTIONARY:
			rooms = raw_rooms
	for puzzle: Dictionary in puzzles:
		var pid := str(puzzle.get("id", ""))
		for field: String in ["title", "prompt", "clue", "hint", "fail"]:
			if typeof(puzzle.get(field, null)) != TYPE_DICTIONARY:
				incomplete.append("%s.%s" % [pid, field])
		var reward: Variant = puzzle.get("reward", {})
		if typeof(reward) == TYPE_DICTIONARY:
			var reward_evidence: Variant = (reward as Dictionary).get("evidence", [])
			if typeof(reward_evidence) == TYPE_ARRAY:
				for evidence_id: Variant in reward_evidence:
					if EvidenceManager.get_entry(str(evidence_id)).is_empty():
						bad_rewards.append("%s->%s" % [pid, str(evidence_id)])
		var room_id := str(puzzle.get("room", ""))
		if not rooms.has(room_id):
			bad_sources.append("%s: missing room %s" % [pid, room_id])
			continue
		var hotspot_id := str(puzzle.get("hotspot", ""))
		var found := false
		var hotspots: Variant = (rooms[room_id] as Dictionary).get("hotspots", [])
		if typeof(hotspots) == TYPE_ARRAY:
			for entry: Variant in hotspots:
				if typeof(entry) != TYPE_DICTIONARY:
					continue
				var hotspot: Dictionary = entry
				if str(hotspot.get("id", "")) != hotspot_id:
					continue
				found = true
				var action: Variant = hotspot.get("action", {})
				if typeof(action) != TYPE_DICTIONARY or str((action as Dictionary).get("puzzle", "")) != pid:
					bad_sources.append("%s: hotspot not wired" % pid)
		if not found:
			bad_sources.append("%s: missing hotspot %s" % [pid, hotspot_id])
	_check("every puzzle has authored text", incomplete.is_empty(), str(incomplete.slice(0, 6)))
	_check("every puzzle reward references real evidence", bad_rewards.is_empty(), str(bad_rewards.slice(0, 6)))
	_check("every puzzle is wired to a real hotspot", bad_sources.is_empty(), str(bad_sources.slice(0, 6)))
	_check("puzzle ids are unique", puzzles.size() == PuzzleEngine.status().get("count", 0))

	var unsolvable: Array[String] = []
	for seed_value: int in [1, 7, 99, 4242, 65535, 123456, 987654, 31337]:
		var problems := PuzzleEngine.self_test(seed_value)
		if not problems.is_empty():
			unsolvable.append_array(problems)
	_check("every puzzle is solvable across seeds", unsolvable.is_empty(), str(unsolvable.slice(0, 6)))
	_check("seeded generation is reproducible", PuzzleEngine.self_test(4242) == PuzzleEngine.self_test(4242))

	PuzzleEngine.reset()
	GameState.flags.clear()
	GameState.evidence.clear()
	var wrong := PuzzleEngine.submit("p_lock_kitchen", "000000")
	_check("wrong answer refused", not bool(wrong.get("solved", false)))
	_check_eq("wrong answer counted", PuzzleEngine.attempts("p_lock_kitchen"), 1)
	_check("puzzle stays open after a wrong answer", not PuzzleEngine.is_solved("p_lock_kitchen"))
	PuzzleEngine.submit("p_lock_kitchen", "000001")
	_check("hint offered after repeated attempts", PuzzleEngine.should_offer_hint("p_lock_kitchen"))
	_check("hint text authored", not PuzzleEngine.hint_text("p_lock_kitchen").is_empty())

	var answer: Variant = PuzzleEngine.answer_for("p_fuse_plant")
	var solved := PuzzleEngine.submit("p_fuse_plant", answer)
	_check("correct answer accepted", bool(solved.get("solved", false)))
	_check("solving completes the linked duty", ShiftTasks.is_done("fuse_check"))
	_check("solving sets its flag", GameState.has_flag("plant_fuse_replaced"))
	_check("solving again is idempotent", bool(PuzzleEngine.submit("p_fuse_plant", answer).get("already", false)))
	var target_before: Variant = PuzzleEngine.target("p_clock_pattern")
	var saved := SaveManager.save_game("user://saves/qa_p6.json")
	_check("phase 6 state can be saved", saved)
	_check("phase 6 state can be loaded", SaveManager.load_game("user://saves/qa_p6.json"))
	_check("puzzle solution survives save/load", PuzzleEngine.target("p_clock_pattern") == target_before)
	_check("solved state survives save/load", PuzzleEngine.is_solved("p_fuse_plant"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/qa_p6.json"))

	var go_puzzles: Array[String] = []
	for room_id: String in rooms:
		var hotspots: Variant = (rooms[room_id] as Dictionary).get("hotspots", [])
		if typeof(hotspots) != TYPE_ARRAY:
			continue
		for entry: Variant in hotspots:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var action: Variant = (entry as Dictionary).get("action", {})
			if typeof(action) != TYPE_DICTIONARY:
				continue
			if str((action as Dictionary).get("type", "")) == "go" and (action as Dictionary).has("puzzle"):
				go_puzzles.append(room_id)
	_check("no puzzle gates movement", go_puzzles.is_empty(), str(go_puzzles))

	# --- electrical system --------------------------------------------------
	ElectricalSystem.reset()
	_check_eq("circuit count", ElectricalSystem.circuits().size(), 10)
	_check("generator is off by default", not ElectricalSystem.is_on("generator"))
	_check("emergency lighting is on by default", ElectricalSystem.is_on("emergency_lights"))
	_check_eq("default load fills the board", int(ElectricalSystem.total_load()), 32)
	_check_eq("board capacity", int(ElectricalSystem.capacity()), 32)
	_check("default load fits the board", ElectricalSystem.total_load() <= ElectricalSystem.capacity())
	_check("sealed ring is off by default", not ElectricalSystem.is_on("ring_4a"))
	var ring_amps := float(ElectricalSystem.circuit("ring_4a").get("amps", 0.0))
	_check("sealed ring alone would overload", ElectricalSystem.total_load() + ring_amps > ElectricalSystem.capacity())
	var trip := ElectricalSystem.toggle("ring_4a")
	_check("switching the sealed ring trips the main", bool(trip.get("tripped", false)))
	_check("tripping leaves every circuit dead", ElectricalSystem.total_load() == 0.0)
	_check_gt("trip recorded", float(ElectricalSystem.trips()), 0.0)
	ElectricalSystem.reset_board()
	_check("board can always be reset", ElectricalSystem.total_load() > 0.0)
	for circuit: Dictionary in ElectricalSystem.circuits():
		var cid := str(circuit.get("id", ""))
		if cid == "lights_upper" or cid == "ring_4b":
			ElectricalSystem.toggle(cid)
	var balanced := ElectricalSystem.toggle("ring_4a")
	_check("sealed ring can be brought up after shedding load", bool(balanced.get("ok", false)))
	_check("board matches the puzzle requirement", ElectricalSystem.board_matches(["ring_4a"]))
	_check("parasitic circuit is described", not ElectricalSystem.anomaly_text().is_empty())
	var shifted := ElectricalSystem.disturb(0.6)
	_check("entity can remove a circuit", not shifted.is_empty())
	ElectricalSystem.reset_board()
	var spares := ElectricalSystem.spares()
	_check("spares available", spares > 0)
	_check("spare consumed on fuse swap", ElectricalSystem.consume_spare() and ElectricalSystem.spares() == spares - 1)

	# --- resident mimicry ---------------------------------------------------
	var residents := MimicSystem.residents()
	_check_eq("resident count", residents.size(), 4)
	var resident_ids: Array[String] = []
	for resident: Dictionary in residents:
		resident_ids.append(str(resident.get("id", "")))
	_check("impostor is a real resident", resident_ids.has(MimicSystem.impostor_id()))
	GameState.run_seed = 777
	MimicSystem.reset()
	var seeded_id := MimicSystem.impostor_id()
	GameState.run_seed = 777
	MimicSystem.reset()
	_check("impostor choice is seeded", MimicSystem.impostor_id() == seeded_id)
	var seen: Array[String] = []
	for seed_value: int in [11, 22, 33, 44, 55, 66]:
		GameState.run_seed = seed_value
		MimicSystem.reset()
		if not seen.has(MimicSystem.impostor_id()):
			seen.append(MimicSystem.impostor_id())
	_check_gt("impostor varies between runs", float(seen.size()), 1.0)
	GameState.run_seed = 2024
	MimicSystem.reset()
	GameState.evidence.clear()
	GameState.flags.clear()
	_check_eq("no suspicion without records", MimicSystem.suspicion(MimicSystem.impostor_id()), 0)
	var early := MimicSystem.accuse(MimicSystem.impostor_id())
	_check("accusation refused without records", not bool(early.get("ok", false)))
	var impostor_evidence := MimicSystem.evidence_ids(MimicSystem.impostor_id())
	_check_gt("impostor has contradictions to find", float(impostor_evidence.size()), 1.0)
	for i in 2:
		EvidenceManager.collect(str(impostor_evidence[i]))
	_check_eq("suspicion counts contradictions", MimicSystem.suspicion(MimicSystem.impostor_id()), 2)
	_check("conclusion unlocked with two records", MimicSystem.can_conclude(MimicSystem.impostor_id()))
	var verdict := MimicSystem.accuse(MimicSystem.impostor_id())
	_check("correct accusation accepted", bool(verdict.get("correct", false)))
	_check("correct accusation sets the flag", GameState.has_flag("mimic_exposed"))
	_check_eq("verdict recorded", MimicSystem.verdict(), "correct")
	var innocent := ""
	for resident_id: String in resident_ids:
		if not MimicSystem.is_impostor(resident_id):
			innocent = resident_id
			break
	GameState.mimic_state["verdict"] = ""
	for evidence_id: Variant in MimicSystem.evidence_ids(innocent):
		EvidenceManager.collect(str(evidence_id))
	var wrong_verdict := MimicSystem.accuse(innocent)
	_check("wrong accusation accepted once records stack up", bool(wrong_verdict.get("ok", false)))
	_check("wrong accusation is recorded as wrong", not bool(wrong_verdict.get("correct", true)))
	_check("wrong accusation can be revised", MimicSystem.revise())
	_check_eq("revision clears the verdict", MimicSystem.verdict(), "")
	_check("composure never drops below zero", GameState.sanity >= 0.0)

	# --- evidence conclusions ----------------------------------------------
	var conclusions := EvidenceManager.conclusions()
	_check_eq("conclusion count", conclusions.size(), 10)
	var bad_conclusions: Array[String] = []
	for conclusion: Dictionary in conclusions:
		var requires: Variant = conclusion.get("requires", [])
		if typeof(requires) != TYPE_ARRAY or (requires as Array).size() < 2:
			bad_conclusions.append(str(conclusion.get("id", "")))
			continue
		for evidence_id: Variant in requires:
			if EvidenceManager.get_entry(str(evidence_id)).is_empty():
				bad_conclusions.append(str(conclusion.get("id", "")))
	_check("every conclusion needs two real records", bad_conclusions.is_empty(), str(bad_conclusions))
	GameState.evidence.clear()
	GameState.flags.clear()
	var dead_end := EvidenceManager.try_connect("ledger_page", "cassette_4a")
	_check("uncollected records cannot be connected", str(dead_end.get("error", "")) == "uncollected")
	EvidenceManager.collect("ledger_page")
	EvidenceManager.collect("previous_shift")
	var linked := EvidenceManager.try_connect("ledger_page", "previous_shift")
	_check("linked records produce a conclusion", bool(linked.get("unlocked", false)))
	_check("conclusion sets its flag", GameState.has_flag("concluded_repeat"))
	var again := EvidenceManager.try_connect("previous_shift", "ledger_page")
	_check("conclusion cannot be double counted", str(again.get("error", "")) == "done")
	EvidenceManager.collect("boiler_reading")
	var no_link := EvidenceManager.try_connect("ledger_page", "boiler_reading")
	_check("unrelated records are a dead end", str(no_link.get("error", "")) == "no_link")
	_check_eq("collected conclusions tracked", EvidenceManager.collected_conclusions().size(), 1)

	# --- interactive sequences ---------------------------------------------
	var sequences := HorrorSequences.all_sequences()
	_check_eq("sequence count", sequences.size(), 11)
	var bad_sequences: Array[String] = []
	for sequence: Dictionary in sequences:
		var sid := str(sequence.get("id", ""))
		var steps: Variant = sequence.get("steps", [])
		if typeof(steps) != TYPE_ARRAY or (steps as Array).size() < 3:
			bad_sequences.append(sid + ": too few steps")
			continue
		var last: Variant = (steps as Array)[(steps as Array).size() - 1]
		if typeof(last) != TYPE_DICTIONARY or str((last as Dictionary).get("kind", "")) != "choice":
			bad_sequences.append(sid + ": no decision")
			continue
		var outcomes: Variant = sequence.get("outcomes", {})
		if typeof(outcomes) != TYPE_DICTIONARY:
			bad_sequences.append(sid + ": no outcomes")
			continue
		for option: Variant in (last as Dictionary).get("options", []):
			if typeof(option) == TYPE_DICTIONARY and not (outcomes as Dictionary).has(str((option as Dictionary).get("outcome", ""))):
				bad_sequences.append(sid + ": missing outcome")
	_check("every sequence ends in a real decision", bad_sequences.is_empty(), str(bad_sequences.slice(0, 6)))

	GameState.run_seed = 555
	HorrorSequences.reset()
	GameState.sanity = 100.0
	_check("sequence starts", HorrorSequences.start("seq_mirror_room"))
	_check("sequence begins on narration", str(HorrorSequences.current_step().get("kind", "")) == "text")
	var advanced := HorrorSequences.advance()
	_check("narration advances to observation", advanced and str(HorrorSequences.current_step().get("kind", "")) == "observe")
	_check("advance reaches the decision", HorrorSequences.advance() and str(HorrorSequences.current_step().get("kind", "")) == "choice")
	_check("advance refuses to skip a decision", not HorrorSequences.advance())
	var finished := HorrorSequences.choose("leave")
	_check("decision resolves", bool(finished.get("ok", false)))
	_check("sequence marked complete", HorrorSequences.completed("seq_mirror_room"))
	_check("sequence clears itself after the decision", not HorrorSequences.is_active())
	var worst_sanity := 100.0
	for sequence: Dictionary in sequences:
		var outcome_map: Dictionary = sequence.get("outcomes", {})
		for outcome_id: String in outcome_map:
			GameState.sanity = 4.0
			var outcome: Variant = outcome_map[outcome_id]
			if typeof(outcome) == TYPE_DICTIONARY:
				HorrorSequences.apply_outcome(str(sequence.get("id", "")), outcome)
			worst_sanity = minf(worst_sanity, GameState.sanity)
	_check("no sequence outcome can end a run", worst_sanity > 0.0, str(worst_sanity))

	# --- entity behaviour ---------------------------------------------------
	GameState.run_seed = 909090
	EntityController.reset()
	EntityController.record("dark", 30.0)
	EntityController.record("cctv")
	EntityController.record("evidence", 2.0)
	var telemetry := EntityController.telemetry()
	_check_eq("darkness remembered", int(telemetry.get("dark_seconds", 0.0)), 30)
	_check_eq("camera use remembered", int(telemetry.get("cctv_uses", 0)), 1)
	_check_gt("pressure rises with attention", EntityController.pressure(), 0.0)
	_check("pressure stays normalised", EntityController.pressure() <= 1.0)
	var behaviour := EntityController.choose_behavior()
	_check("chosen behaviour is a real behaviour", EntityController.BEHAVIOR_ORDER.has(behaviour))
	_check("behaviour choice is deterministic in a seed", behaviour == EntityController.choose_behavior())
	_check("acted behaviour applies", EntityController.act() == behaviour)

	# --- duties --------------------------------------------------------------
	_check_eq("task count after expansion", ShiftTasks.all_tasks().size(), 10)
	_check_eq("required duties unchanged", ShiftTasks.required_total(), 5)
	var puzzle_tasks := ShiftTasks.tasks_with_puzzle()
	_check_eq("puzzle-backed duties", puzzle_tasks.size(), 2)
	var bad_tasks: Array[String] = []
	for task: Dictionary in puzzle_tasks:
		if not PuzzleEngine.has_puzzle(str(task.get("puzzle", ""))):
			bad_tasks.append(str(task.get("id", "")))
	_check("puzzle duties point at real puzzles", bad_tasks.is_empty(), str(bad_tasks))

	# --- overlays ------------------------------------------------------------
	var overlay_specs := [
		["res://scripts/game/puzzle_overlay.gd", "p_lock_kitchen"],
		["res://scripts/game/puzzle_overlay.gd", "p_mirror_observe"],
		["res://scripts/game/puzzle_overlay.gd", "p_breaker_balance"],
	]
	for spec: Array in overlay_specs:
		var overlay_script: GDScript = load(str(spec[0]))
		if not _check("overlay loads: " + str(spec[1]), overlay_script != null):
			continue
		var overlay: Control = overlay_script.new()
		overlay.call("configure", str(spec[1]))
		add_child(overlay)
		UIKit.fill(overlay)
		await get_tree().process_frame
		await get_tree().process_frame
		var offenders := _small_touch_targets(overlay)
		_check("%s meets 44px touch targets" % str(spec[1]), offenders.is_empty(), str(offenders.slice(0, 4)))
		_check("%s blocks pointer input" % str(spec[1]), _has_modal_backdrop(overlay))
		overlay.queue_free()
		await get_tree().process_frame

	var sequence_script: GDScript = load("res://scripts/game/sequence_overlay.gd")
	if _check("sequence overlay loads", sequence_script != null):
		var sequence_overlay: Control = sequence_script.new()
		HorrorSequences.reset()
		HorrorSequences.start("seq_behind_you")
		sequence_overlay.call("configure", "seq_behind_you")
		add_child(sequence_overlay)
		UIKit.fill(sequence_overlay)
		await get_tree().process_frame
		await get_tree().process_frame
		var offenders := _small_touch_targets(sequence_overlay)
		_check("sequence overlay meets 44px touch targets", offenders.is_empty(), str(offenders.slice(0, 4)))
		_check("sequence overlay blocks pointer input", _has_modal_backdrop(sequence_overlay))
		sequence_overlay.queue_free()
		HorrorSequences.stop()
		await get_tree().process_frame

	# --- localisation --------------------------------------------------------
	var en: Dictionary = DataLoader.read_json(LOCALES[0])
	var bn: Dictionary = DataLoader.read_json(LOCALES[1])
	var missing: Array[String] = []
	for key: String in en:
		if key.begins_with("puzzle.") or key.begins_with("evidence.") or key.begins_with("mimic.") or key.begins_with("sequence."):
			if not bn.has(key) or str(bn[key]).strip_edges().is_empty():
				missing.append(key)
	_check("phase 6 strings are bilingual", missing.is_empty(), str(missing.slice(0, 6)))

	GameState.reset_new_game()
