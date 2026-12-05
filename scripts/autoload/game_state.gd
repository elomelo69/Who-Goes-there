extends Node
## Session state for one tale in লোককথা.
##
## A run is deliberately small: story flags, carried objects, the narrator's
## hidden composure, visited rooms and nodes, choices, journal entries, endings
## and the authored folk-director state. It contains no apartment systems.

signal flag_changed(key: String, value: Variant)
signal inventory_changed(items: Array)
signal sanity_changed(value: float)
signal clock_changed(value: String)
signal journal_changed(entries: Array)
signal ending_unlocked(ending_id: String)

const START_CHAPTER := "folk_01"
const START_ROOM := "shak_angin"
const START_CLOCK := "19:20"
const MAX_SANITY := 100.0

var chapter_id: String = START_CHAPTER
var node_id: String = ""
var room_id: String = START_ROOM
var flags: Dictionary = {}
var inventory: Array[String] = []
var sanity: float = MAX_SANITY
var visited_nodes: Array[String] = []
var visited_rooms: Array[String] = []
var choices: Array[Dictionary] = []
var journal: Array[Dictionary] = []
var endings: Array[String] = []
var playtime: float = 0.0
var clock: String = START_CLOCK
var autosave_enabled: bool = true
var run_seed: int = 0
var folk_state: Dictionary = {}
var environment_state: Dictionary = {}
var narration_state: Dictionary = {}
var bookmarks: Dictionary = {}
var pending_ending: Dictionary = {}
var last_room_name: String = ""


func reset_new_game() -> void:
	chapter_id = START_CHAPTER
	node_id = ""
	room_id = START_ROOM
	flags.clear()
	inventory.clear()
	sanity = MAX_SANITY
	clock = START_CLOCK
	visited_nodes.clear()
	visited_rooms.clear()
	choices.clear()
	journal.clear()
	playtime = 0.0
	pending_ending = {}
	last_room_name = ""
	folk_state = {}
	environment_state = {}
	narration_state = {}
	run_seed = int(Time.get_unix_time_from_system()) & 0x7fffffff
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


# ---------------------------------------------------------------------------
# Clock and composure
# ---------------------------------------------------------------------------

func set_clock(value: String) -> void:
	var next := value.strip_edges()
	if next.is_empty() or next == clock:
		return
	clock = next
	clock_changed.emit(clock)


func change_sanity(delta: float) -> float:
	var previous := sanity
	sanity = clampf(sanity + delta, 0.0, MAX_SANITY)
	if not is_equal_approx(previous, sanity):
		sanity_changed.emit(sanity)
	return sanity


func sanity_ratio() -> float:
	return clampf(sanity / MAX_SANITY, 0.0, 1.0)


# ---------------------------------------------------------------------------
# Exploration
# ---------------------------------------------------------------------------

func mark_room(id: String) -> void:
	room_id = id
	last_room_name = id
	if not visited_rooms.has(id):
		visited_rooms.append(id)


func mark_node(id: String) -> void:
	node_id = id
	if not visited_nodes.has(id):
		visited_nodes.append(id)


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


func unlock_ending(ending_id: String) -> void:
	if ending_id.is_empty() or endings.has(ending_id):
		return
	endings.append(ending_id)
	ending_unlocked.emit(ending_id)


# ---------------------------------------------------------------------------
# Collection bookmarks
# ---------------------------------------------------------------------------

func is_bookmarked(chapter: String) -> bool:
	return bool(bookmarks.get(chapter, false))


func toggle_bookmark(chapter: String) -> bool:
	if chapter.is_empty():
		return false
	var next := not is_bookmarked(chapter)
	if next:
		bookmarks[chapter] = true
	else:
		bookmarks.erase(chapter)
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
		"choices": choices.duplicate(true),
		"journal": journal.duplicate(true),
		"endings": endings.duplicate(),
		"playtime": playtime,
		"clock": clock,
		"run_seed": run_seed,
		"folk_state": folk_state.duplicate(true),
		"environment_state": environment_state.duplicate(true),
		"narration_state": narration_state.duplicate(true),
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
	choices = _safe_dict_array(data.get("choices"))
	journal = _safe_dict_array(data.get("journal"))
	endings = _safe_string_array(data.get("endings"))
	playtime = maxf(0.0, float(data.get("playtime", 0.0)))
	clock = str(data.get("clock", START_CLOCK))
	run_seed = int(data.get("run_seed", 0))
	folk_state = _safe_dict(data.get("folk_state"))
	environment_state = _safe_dict(data.get("environment_state"))
	narration_state = _safe_dict(data.get("narration_state"))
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
