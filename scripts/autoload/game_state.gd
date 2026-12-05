extends Node
## Session state for a single playthrough: story flags, inventory, hidden
## composure (sanity), visited rooms and nodes, journal, choices and endings.
##
## Everything important is plain data so it can be serialized by SaveManager and
## inspected by the automated QA suite.

signal flag_changed(key: String, value: Variant)
signal inventory_changed(items: Array)
signal sanity_changed(value: float)
signal clock_changed(value: String)
signal journal_changed(entries: Array)
signal chapter_unlocked(chapter_id: String)
signal ending_unlocked(ending_id: String)

const START_CHAPTER := "prologue"
const START_ROOM := "bedroom"
const MAX_SANITY := 100.0

var chapter_id: String = START_CHAPTER
var node_id: String = ""
var room_id: String = START_ROOM
var flags: Dictionary = {}
var inventory: Array[String] = []
var sanity: float = MAX_SANITY
var visited_nodes: Array[String] = []
var visited_rooms: Array[String] = []
var unlocked_chapters: Array[String] = [START_CHAPTER]
var choices: Array[Dictionary] = []
var journal: Array[Dictionary] = []
var endings: Array[String] = []
var playtime: float = 0.0
var clock: String = "03:13"
var autosave_enabled: bool = true
# Night-shift systems. These live here so one checksummed save captures the
# whole run: seeded horror, entity progress, room damage, duties and evidence.
var run_seed: int = 0
var horror_intensity: float = 0.0
var director_state: Dictionary = {}
var entity_state: Dictionary = {}
var environment_state: Dictionary = {}
var task_state: Dictionary = {}
var evidence: Array[String] = []
var cctv_logs: Array[Dictionary] = []
var cctv_state: Dictionary = {}
var seen_encounters: Array[String] = []
# Hidden psychological pressure and the player's current light source. Neither
# is ever shown as a number; they only change how the world is described.
var psych_state: Dictionary = {}
# Phase 6 interactive systems. Puzzle solutions are generated per run and
# stored here so a save always keeps the answer the run was given.
var puzzle_state: Dictionary = {}
var electrical_state: Dictionary = {}
var mimic_state: Dictionary = {}
var sequence_state: Dictionary = {}
# Phase R3 signature systems: narrated events already heard, tension, room
# variants and the listening/memory discoveries made in the anthology.
var folk_state: Dictionary = {}
# Last narrator line and counters, so resuming a save restores the same book.
var narration_state: Dictionary = {}
# Collection bookmarks persist in the profile, not in a single run's save.
var bookmarks: Dictionary = {}
var flashlight_on: bool = false
var pending_ending: Dictionary = {}
var last_room_name: String = ""


func reset_new_game() -> void:
	chapter_id = START_CHAPTER
	node_id = ""
	room_id = START_ROOM
	flags.clear()
	inventory.clear()
	# The phone is carried from the first page; it is the story's only reliable
	# object and the source of the messages.
	inventory.append("phone")
	sanity = MAX_SANITY
	clock = "03:13"
	visited_nodes.clear()
	visited_rooms.clear()
	choices.clear()
	journal.clear()
	playtime = 0.0
	pending_ending = {}
	last_room_name = ""
	folk_state = {}
	narration_state = {}
	run_seed = 0
	horror_intensity = 0.0
	director_state = {}
	entity_state = {}
	environment_state = {}
	task_state = {}
	evidence.clear()
	cctv_logs.clear()
	cctv_state = {}
	seen_encounters.clear()
	psych_state = {}
	puzzle_state = {}
	electrical_state = {}
	mimic_state = {}
	sequence_state = {}
	flashlight_on = false
	inventory_changed.emit(inventory.duplicate())
	sanity_changed.emit(sanity)
	clock_changed.emit(clock)
	journal_changed.emit(journal.duplicate())


# ---------------------------------------------------------------------------
# Flags
# ---------------------------------------------------------------------------

func set_flag(key: String, value: Variant = true) -> void:
	if flags.get(key) == value:
		return
	flags[key] = value
	flag_changed.emit(key, value)


func get_flag(key: String, default_value: Variant = false) -> Variant:
	return flags.get(key, default_value)


func has_flag(key: String) -> bool:
	return bool(flags.get(key, false))


func inc_flag(key: String, amount: int = 1) -> int:
	var next := int(flags.get(key, 0)) + amount
	flags[key] = next
	flag_changed.emit(key, next)
	return next


# ---------------------------------------------------------------------------
# Inventory
# ---------------------------------------------------------------------------

func add_item(item_id: String) -> bool:
	if item_id.is_empty() or inventory.has(item_id):
		return false
	inventory.append(item_id)
	inventory_changed.emit(inventory.duplicate())
	return true


func remove_item(item_id: String) -> bool:
	var index := inventory.find(item_id)
	if index == -1:
		return false
	inventory.remove_at(index)
	inventory_changed.emit(inventory.duplicate())
	return true


func has_item(item_id: String) -> bool:
	return inventory.has(item_id)


## Move to another chapter while keeping the current run (used when an ending
## offers to continue into the next chapter). A fresh start should call
## reset_new_game() first instead.
func begin_chapter(next_chapter: String) -> void:
	if next_chapter.is_empty():
		return
	chapter_id = next_chapter
	node_id = ""
	pending_ending = {}
	if inventory.is_empty():
		inventory.append("phone")
		inventory_changed.emit(inventory.duplicate())


func set_clock(value: String) -> void:
	var next := value.strip_edges()
	if next.is_empty() or next == clock:
		return
	clock = next
	clock_changed.emit(clock)


# ---------------------------------------------------------------------------
# Sanity / composure
# ---------------------------------------------------------------------------

func change_sanity(delta: float) -> float:
	var previous := sanity
	sanity = clampf(sanity + delta, 0.0, MAX_SANITY)
	if not is_equal_approx(previous, sanity):
		sanity_changed.emit(sanity)
	return sanity


func sanity_ratio() -> float:
	return clampf(sanity / MAX_SANITY, 0.0, 1.0)


func sanity_tier() -> String:
	if sanity <= 25.0:
		return "fractured"
	if sanity <= 55.0:
		return "uneasy"
	return "steady"


# ---------------------------------------------------------------------------
# Exploration tracking
# ---------------------------------------------------------------------------

func mark_room(id: String) -> void:
	room_id = id
	if not visited_rooms.has(id):
		visited_rooms.append(id)


func mark_node(id: String) -> void:
	node_id = id
	if not visited_nodes.has(id):
		visited_nodes.append(id)


func room_visits(id: String) -> int:
	return int(flags.get("visits_" + id, 0))


# ---------------------------------------------------------------------------
# Journal, choices, endings
# ---------------------------------------------------------------------------

func add_journal(entry_id: String, title: String, body: String) -> void:
	for entry: Dictionary in journal:
		if str(entry.get("id", "")) == entry_id:
			return
	journal.append({"id": entry_id, "title": title, "body": body})
	journal_changed.emit(journal.duplicate())


func record_choice(node: String, choice_text: String) -> void:
	choices.append({"node": node, "choice": choice_text, "at": Time.get_time_string_from_system()})
	if choices.size() > 200:
		choices = choices.slice(choices.size() - 200)


func unlock_chapter(chapter_id_to_unlock: String) -> void:
	if chapter_id_to_unlock.is_empty() or unlocked_chapters.has(chapter_id_to_unlock):
		return
	unlocked_chapters.append(chapter_id_to_unlock)
	chapter_unlocked.emit(chapter_id_to_unlock)


func unlock_ending(ending_id: String) -> void:
	if ending_id.is_empty() or endings.has(ending_id):
		return
	endings.append(ending_id)
	ending_unlocked.emit(ending_id)


# ---------------------------------------------------------------------------
# Collection bookmarks
# ---------------------------------------------------------------------------

func is_bookmarked(chapter_id: String) -> bool:
	return bool(bookmarks.get(chapter_id, false))


func toggle_bookmark(chapter_id: String) -> bool:
	if chapter_id.is_empty():
		return false
	var next := not is_bookmarked(chapter_id)
	if next:
		bookmarks[chapter_id] = true
	else:
		bookmarks.erase(chapter_id)
	return next


# ---------------------------------------------------------------------------
# Serialization
# ---------------------------------------------------------------------------

func serialize() -> Dictionary:
	return {
		"chapter_id": chapter_id,
		"node_id": node_id,
		"room_id": room_id,
		"flags": flags.duplicate(true),
		"inventory": inventory.duplicate(),
		"sanity": sanity,
		"visited_nodes": visited_nodes.duplicate(),
		"visited_rooms": visited_rooms.duplicate(),
		"unlocked_chapters": unlocked_chapters.duplicate(),
		"choices": choices.duplicate(true),
		"journal": journal.duplicate(true),
		"endings": endings.duplicate(),
		"playtime": playtime,
		"clock": clock,
		"run_seed": run_seed,
		"horror_intensity": horror_intensity,
		"director_state": director_state.duplicate(true),
		"entity_state": entity_state.duplicate(true),
		"environment_state": environment_state.duplicate(true),
		"task_state": task_state.duplicate(true),
		"evidence": evidence.duplicate(),
		"cctv_logs": cctv_logs.duplicate(true),
		"cctv_state": cctv_state.duplicate(true),
		"seen_encounters": seen_encounters.duplicate(),
		"psych_state": psych_state.duplicate(true),
		"puzzle_state": puzzle_state.duplicate(true),
		"electrical_state": electrical_state.duplicate(true),
		"mimic_state": mimic_state.duplicate(true),
		"sequence_state": sequence_state.duplicate(true),
		"folk_state": folk_state.duplicate(true),
		"narration_state": narration_state.duplicate(true),
		"flashlight_on": flashlight_on,
	}


func deserialize(data: Dictionary) -> void:
	chapter_id = str(data.get("chapter_id", START_CHAPTER))
	node_id = str(data.get("node_id", ""))
	room_id = str(data.get("room_id", START_ROOM))
	flags = _safe_dict(data.get("flags"))
	inventory = _safe_string_array(data.get("inventory"))
	sanity = clampf(float(data.get("sanity", MAX_SANITY)), 0.0, MAX_SANITY)
	visited_nodes = _safe_string_array(data.get("visited_nodes"))
	visited_rooms = _safe_string_array(data.get("visited_rooms"))
	unlocked_chapters = _safe_string_array(data.get("unlocked_chapters"))
	if unlocked_chapters.is_empty():
		unlocked_chapters = [START_CHAPTER]
	choices = _safe_dict_array(data.get("choices"))
	journal = _safe_dict_array(data.get("journal"))
	endings = _safe_string_array(data.get("endings"))
	playtime = maxf(0.0, float(data.get("playtime", 0.0)))
	clock = str(data.get("clock", "03:13"))
	run_seed = int(data.get("run_seed", 0))
	horror_intensity = clampf(float(data.get("horror_intensity", 0.0)), 0.0, 100.0)
	director_state = _safe_dict(data.get("director_state"))
	entity_state = _safe_dict(data.get("entity_state"))
	environment_state = _safe_dict(data.get("environment_state"))
	task_state = _safe_dict(data.get("task_state"))
	evidence = _safe_string_array(data.get("evidence"))
	cctv_logs = _safe_dict_array(data.get("cctv_logs"))
	cctv_state = _safe_dict(data.get("cctv_state"))
	seen_encounters = _safe_string_array(data.get("seen_encounters"))
	psych_state = _safe_dict(data.get("psych_state"))
	puzzle_state = _safe_dict(data.get("puzzle_state"))
	electrical_state = _safe_dict(data.get("electrical_state"))
	mimic_state = _safe_dict(data.get("mimic_state"))
	sequence_state = _safe_dict(data.get("sequence_state"))
	folk_state = _safe_dict(data.get("folk_state"))
	narration_state = _safe_dict(data.get("narration_state"))
	flashlight_on = bool(data.get("flashlight_on", false))
	pending_ending = {}
	inventory_changed.emit(inventory.duplicate())
	sanity_changed.emit(sanity)
	clock_changed.emit(clock)
	journal_changed.emit(journal.duplicate())


func _safe_dict(value: Variant) -> Dictionary:
	if typeof(value) == TYPE_DICTIONARY:
		return (value as Dictionary).duplicate(true)
	return {}


func _safe_string_array(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if typeof(value) == TYPE_ARRAY:
		for item: Variant in value:
			if typeof(item) == TYPE_STRING:
				out.append(item)
	return out


func _safe_dict_array(value: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if typeof(value) == TYPE_ARRAY:
		for item: Variant in value:
			if typeof(item) == TYPE_DICTIONARY:
				out.append((item as Dictionary).duplicate(true))
	return out
