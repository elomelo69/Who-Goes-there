extends Node
## The thing that wears residents.
##
## Entity state is deliberately small and serializable: a stage, a chosen
## guise, a room and a node. It only ever appears as an optional, dismissible
## sighting; it never blocks an exit or a required task.

signal appeared(guise: Dictionary, room_id: String, node_id: String)
signal withdrew
signal stage_changed(stage: int)

const ENTITY_PATH := "res://data/horror/entity.json"

var _guises: Array[Dictionary] = []
var _stages: Array[Dictionary] = []
var _sighting_nodes: Array[String] = []


func _ready() -> void:
	load_entity()


func load_entity() -> bool:
	_guises.clear()
	_stages.clear()
	_sighting_nodes.clear()
	var data: Variant = DataLoader.read_json(ENTITY_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("EntityController: cannot read entity data")
		return false
	var guises: Variant = (data as Dictionary).get("guises", [])
	if typeof(guises) == TYPE_ARRAY:
		for entry: Variant in guises:
			if typeof(entry) == TYPE_DICTIONARY:
				_guises.append(entry)
	var stages: Variant = (data as Dictionary).get("stages", [])
	if typeof(stages) == TYPE_ARRAY:
		for entry: Variant in stages:
			if typeof(entry) == TYPE_DICTIONARY:
				_stages.append(entry)
	var nodes: Variant = (data as Dictionary).get("sighting_nodes", [])
	if typeof(nodes) == TYPE_ARRAY:
		for entry: Variant in nodes:
			if typeof(entry) == TYPE_STRING:
				_sighting_nodes.append(str(entry))
	_ensure_state()
	return not _guises.is_empty()


func _ensure_state() -> void:
	if GameState.entity_state.is_empty():
		GameState.entity_state = {
			"stage": 0,
			"guise": _guise_id(0),
			"active": false,
			"room": "",
			"node": "",
			"sightings": 0,
		}
	if str(GameState.entity_state.get("guise", "")).is_empty():
		GameState.entity_state["guise"] = _guise_id(int(GameState.entity_state.get("stage", 0)))


func reset() -> void:
	GameState.entity_state = {
		"stage": 0,
		"guise": _guise_id(0),
		"active": false,
		"room": "",
		"node": "",
		"sightings": 0,
	}
	withdrew.emit()


func stage() -> int:
	return int((GameState.entity_state as Dictionary).get("stage", 0))


func set_stage(value: int) -> void:
	_ensure_state()
	var next := clampi(value, 0, maxi(0, _stages.size() - 1))
	var previous := stage()
	GameState.entity_state["stage"] = next
	if next > previous:
		GameState.entity_state["guise"] = _guise_id(next)
	stage_changed.emit(next)


func guise() -> Dictionary:
	_ensure_state()
	var id := str(GameState.entity_state.get("guise", _guise_id(0)))
	for entry: Dictionary in _guises:
		if str(entry.get("id", "")) == id:
			return entry
	return _guises[0] if not _guises.is_empty() else {}


func guise_name() -> String:
	var entry := guise()
	return Loc.resolve(entry.get("name", ""), "")


func is_active() -> bool:
	return bool((GameState.entity_state as Dictionary).get("active", false))


func active_room() -> String:
	return str((GameState.entity_state as Dictionary).get("room", ""))


func active_node() -> String:
	return str((GameState.entity_state as Dictionary).get("node", ""))


func appear(room_id: String = "", node_id: String = "") -> bool:
	_ensure_state()
	if not _stages.is_empty():
		var stage_data: Dictionary = _stages[clampi(stage(), 0, _stages.size() - 1)]
		if not bool(stage_data.get("appears", true)):
			return false
	var target_room := room_id
	if target_room.is_empty():
		target_room = str(GameState.entity_state.get("last_room", GameState.room_id))
	var target_node := node_id
	if target_node.is_empty() and not _sighting_nodes.is_empty():
		target_node = _sighting_nodes[_rng_index(_sighting_nodes.size())]
	GameState.entity_state["active"] = true
	GameState.entity_state["room"] = target_room
	GameState.entity_state["node"] = target_node
	GameState.entity_state["sightings"] = int(GameState.entity_state.get("sightings", 0)) + 1
	appeared.emit(guise(), target_room, target_node)
	return true


func withdraw() -> void:
	_ensure_state()
	if not bool(GameState.entity_state.get("active", false)):
		return
	GameState.entity_state["active"] = false
	GameState.entity_state["last_room"] = str(GameState.entity_state.get("room", ""))
	GameState.entity_state["room"] = ""
	GameState.entity_state["node"] = ""
	withdrew.emit()


func advance() -> void:
	set_stage(stage() + 1)


func _guise_id(stage_index: int) -> String:
	if _guises.is_empty():
		return ""
	return str(_guises[clampi(stage_index, 0, _guises.size() - 1)].get("id", ""))


func _rng_index(count: int) -> int:
	if count <= 0:
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.run_seed + stage() * 7919 + int((GameState.entity_state as Dictionary).get("sightings", 0))
	return rng.randi_range(0, count - 1)


func stage_label() -> String:
	if _stages.is_empty():
		return ""
	var entry: Dictionary = _stages[clampi(stage(), 0, _stages.size() - 1)]
	return Loc.resolve(entry.get("label", ""), "")
