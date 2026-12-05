extends Node
## Tracks per-room environmental state (light level, damp, doors, screens) and
## exposes it to RoomView. Values are persisted with the run so a room stays
## changed after a save/load or a return visit.

signal room_changed(room_id: String, state: Dictionary)

const ENVIRONMENT_PATH := "res://data/lokkotha/stories/folk_01/environment.json"

var _defaults: Dictionary = {}
var _room_defaults: Dictionary = {}


func _ready() -> void:
	load_environments()


func load_environments() -> bool:
	var data: Variant = DataLoader.read_json(ENVIRONMENT_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("EnvironmentController: cannot read environment data")
		return false
	var defaults: Variant = (data as Dictionary).get("defaults", {})
	if typeof(defaults) == TYPE_DICTIONARY:
		_defaults = defaults
	var rooms: Variant = (data as Dictionary).get("rooms", {})
	if typeof(rooms) == TYPE_DICTIONARY:
		_room_defaults = rooms
	return not _defaults.is_empty()


func reset() -> void:
	GameState.environment_state.clear()


func room_state(room_id: String) -> Dictionary:
	var stored: Dictionary = GameState.environment_state.get(room_id, {})
	var base: Dictionary = _defaults.duplicate(true)
	var overrides: Variant = _room_defaults.get(room_id, {})
	if typeof(overrides) == TYPE_DICTIONARY:
		for key: String in (overrides as Dictionary):
			base[key] = (overrides as Dictionary)[key]
	for key: String in stored:
		base[key] = stored[key]
	return base


func get_value(room_id: String, key: String, fallback: Variant = 0.0) -> Variant:
	return room_state(room_id).get(key, fallback)


func set_value(room_id: String, key: String, value: Variant) -> void:
	if room_id.is_empty() or key.is_empty():
		return
	var stored: Dictionary = GameState.environment_state.get(room_id, {})
	if stored.get(key) == value:
		return
	stored[key] = value
	GameState.environment_state[room_id] = stored
	room_changed.emit(room_id, room_state(room_id))


func toggle(room_id: String, key: String) -> bool:
	var value := bool(get_value(room_id, key, false))
	set_value(room_id, key, not value)
	return not value


func snapshot() -> Dictionary:
	var out: Dictionary = {}
	for room_id: String in _room_defaults:
		out[room_id] = room_state(room_id)
	return out
