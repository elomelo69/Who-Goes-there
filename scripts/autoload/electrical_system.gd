extends Node
## The building's electrical system.
##
## Eight circuits share a 32A board that was wired for a smaller building, so
## every state the player can reach has to be a choice. The system owns three
## things: which circuits are live, how many spare fuses are left, and what
## happens to a room's light when its circuit is off.
##
## Fairness: a trip is never terminal. reset_board() restores the authored
## defaults, the plant room keeps spares, and nothing here can remove an item,
## close a door or block a chapter.

signal circuit_changed(circuit_id: String, on: bool)
signal board_tripped(total_amps: float)
signal board_reset
signal power_changed(room_id: String, powered: bool)

const CIRCUITS_PATH := "res://data/electrical/circuits.json"

var _circuits: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _capacity: float = 32.0
var _spare_default: int = 2
var _room_index: Dictionary = {}
var _anomalies: Array[Dictionary] = []


func _ready() -> void:
	load_circuits()


func load_circuits() -> bool:
	_circuits.clear()
	_by_id.clear()
	_room_index.clear()
	_anomalies.clear()
	var data: Variant = DataLoader.read_json(CIRCUITS_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("ElectricalSystem: cannot read circuit data")
		return false
	_capacity = float((data as Dictionary).get("capacity_amps", 32.0))
	_spare_default = int((data as Dictionary).get("spare_fuses", 2))
	var raw: Variant = (data as Dictionary).get("circuits", [])
	if typeof(raw) == TYPE_ARRAY:
		for entry: Variant in raw:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var circuit: Dictionary = entry
			var id := str(circuit.get("id", ""))
			if id.is_empty():
				continue
			_circuits.append(circuit)
			_by_id[id] = circuit
			var rooms: Variant = circuit.get("rooms", [])
			if typeof(rooms) == TYPE_ARRAY:
				for room: Variant in rooms:
					if not _room_index.has(str(room)):
						_room_index[str(room)] = []
					(_room_index[str(room)] as Array).append(id)
	var anomalies: Variant = (data as Dictionary).get("anomalies", [])
	if typeof(anomalies) == TYPE_ARRAY:
		for entry: Variant in anomalies:
			if typeof(entry) == TYPE_DICTIONARY:
				_anomalies.append(entry)
	_ensure_state()
	return not _circuits.is_empty()


func _ensure_state() -> void:
	if typeof(GameState.electrical_state) != TYPE_DICTIONARY:
		GameState.electrical_state = {}
	var state: Dictionary = GameState.electrical_state
	if not state.has("on") or typeof(state["on"]) != TYPE_DICTIONARY:
		state["on"] = {}
	if not state.has("spares"):
		state["spares"] = _spare_default
	if not state.has("trips"):
		state["trips"] = 0
	if not state.has("interacted"):
		state["interacted"] = false
	if not state.has("anomaly_seen"):
		state["anomaly_seen"] = false
	var on: Dictionary = state["on"]
	for circuit: Dictionary in _circuits:
		var id := str(circuit.get("id", ""))
		if not on.has(id):
			on[id] = bool(circuit.get("default", false))


func reset() -> void:
	GameState.electrical_state = {}
	_ensure_state()


# ---------------------------------------------------------------------------
# Queries
# ---------------------------------------------------------------------------

func circuits() -> Array[Dictionary]:
	return _circuits.duplicate(true)


func capacity() -> float:
	return _capacity


func spares() -> int:
	_ensure_state()
	return int(GameState.electrical_state.get("spares", 0))


func trips() -> int:
	_ensure_state()
	return int(GameState.electrical_state.get("trips", 0))


func has_interacted() -> bool:
	_ensure_state()
	return bool(GameState.electrical_state.get("interacted", false))


func circuit(circuit_id: String) -> Dictionary:
	return _by_id.get(circuit_id, {})


func is_on(circuit_id: String) -> bool:
	_ensure_state()
	return bool((GameState.electrical_state["on"] as Dictionary).get(circuit_id, false))


func total_load() -> float:
	_ensure_state()
	var total := 0.0
	for circuit: Dictionary in _circuits:
		if is_on(str(circuit.get("id", ""))):
			total += float(circuit.get("amps", 0.0))
	return total


func overloaded() -> bool:
	return total_load() > _capacity + 0.001


## True when every circuit on the board can run at its authored load without
## tripping. The breaker puzzle asks for a live sealed ring under this limit.
func can_balance() -> bool:
	return not overloaded()


func board_matches(required_on: Array) -> bool:
	_ensure_state()
	if overloaded():
		return false
	for id: Variant in required_on:
		if not is_on(str(id)):
			return false
	return true


func rooms_for(circuit_id: String) -> Array:
	var entry := circuit(circuit_id)
	var rooms: Variant = entry.get("rooms", [])
	return rooms if typeof(rooms) == TYPE_ARRAY else []


func powered(room_id: String) -> bool:
	_ensure_state()
	var ids: Variant = _room_index.get(room_id, [])
	if typeof(ids) != TYPE_ARRAY or (ids as Array).is_empty():
		return true
	for id: Variant in ids:
		if is_on(str(id)):
			return true
	return false


func circuit_for_room(room_id: String) -> String:
	var ids: Variant = _room_index.get(room_id, [])
	if typeof(ids) == TYPE_ARRAY and not (ids as Array).is_empty():
		return str((ids as Array)[0])
	return ""


# ---------------------------------------------------------------------------
# Operations
# ---------------------------------------------------------------------------

func toggle(circuit_id: String) -> Dictionary:
	_ensure_state()
	if not _by_id.has(circuit_id):
		return {"ok": false, "reason": "unknown"}
	var on: Dictionary = GameState.electrical_state["on"]
	var next := not bool(on.get(circuit_id, false))
	if next:
		var circuit: Dictionary = _by_id[circuit_id]
		var projected := total_load() + float(circuit.get("amps", 0.0))
		if projected > _capacity + 0.001:
			_trip(projected)
			return {"ok": false, "tripped": true, "load": projected, "capacity": _capacity}
	on[circuit_id] = next
	GameState.electrical_state["on"] = on
	GameState.electrical_state["interacted"] = true
	circuit_changed.emit(circuit_id, next)
	_apply_environment()
	return {"ok": true, "on": next, "load": total_load(), "capacity": _capacity}


func _trip(projected: float) -> void:
	_ensure_state()
	var on: Dictionary = GameState.electrical_state["on"]
	for circuit: Dictionary in _circuits:
		on[str(circuit.get("id", ""))] = false
	GameState.electrical_state["on"] = on
	GameState.electrical_state["trips"] = trips() + 1
	GameState.electrical_state["interacted"] = true
	board_tripped.emit(projected)
	_apply_environment()


func reset_board() -> Dictionary:
	_ensure_state()
	var on: Dictionary = GameState.electrical_state["on"]
	for circuit: Dictionary in _circuits:
		on[str(circuit.get("id", ""))] = bool(circuit.get("default", false))
	GameState.electrical_state["on"] = on
	GameState.electrical_state["interacted"] = true
	board_reset.emit()
	_apply_environment()
	return {"ok": true, "load": total_load(), "capacity": _capacity}


## Put the board in a state that satisfies the puzzle: the required circuits live
## and everything else shed. The load always fits because the required set is
## authored to fit, so this is the guaranteed-solvable arrangement.
func arrange(required_on: Array) -> bool:
	_ensure_state()
	var on: Dictionary = GameState.electrical_state["on"]
	for circuit: Dictionary in _circuits:
		on[str(circuit.get("id", ""))] = false
	GameState.electrical_state["on"] = on
	for id: Variant in required_on:
		if _by_id.has(str(id)):
			on[str(id)] = true
	GameState.electrical_state["on"] = on
	GameState.electrical_state["interacted"] = true
	_apply_environment()
	return not overloaded()


## Restore one circuit without the breaker arithmetic — used by puzzle rewards
## that hand the player a live circuit as a consequence of solving something.
func restore_circuit(circuit_id: String) -> bool:
	_ensure_state()
	if not _by_id.has(circuit_id):
		return false
	var on: Dictionary = GameState.electrical_state["on"]
	on[circuit_id] = true
	GameState.electrical_state["on"] = on
	GameState.electrical_state["interacted"] = true
	circuit_changed.emit(circuit_id, true)
	_apply_environment()
	return true


func consume_spare() -> bool:
	_ensure_state()
	var left := spares()
	if left <= 0:
		return false
	GameState.electrical_state["spares"] = left - 1
	return true


func add_spares(amount: int) -> void:
	_ensure_state()
	GameState.electrical_state["spares"] = maxi(0, spares() + amount)


## The entity can take a circuit away for a while. It always leaves the board in
## a state the player can reset, and it never touches the circuit the room they
## are standing in needs to stay readable.
func disturb(pressure: float = 0.5) -> String:
	_ensure_state()
	var candidates: Array[String] = []
	for circuit: Dictionary in _circuits:
		var id := str(circuit.get("id", ""))
		if not is_on(id):
			continue
		var rooms: Array = rooms_for(id)
		if rooms.has(GameState.room_id):
			continue
		candidates.append(id)
	if candidates.is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.run_seed + trips() * 37 + int(pressure * 100.0)
	var pick: String = candidates[rng.randi_range(0, candidates.size() - 1)]
	var on: Dictionary = GameState.electrical_state["on"]
	on[pick] = false
	GameState.electrical_state["on"] = on
	GameState.electrical_state["interacted"] = true
	circuit_changed.emit(pick, false)
	_apply_environment()
	return pick


# ---------------------------------------------------------------------------
# Presentation
# ---------------------------------------------------------------------------

## Mirror circuit state onto room lighting. Only runs once the player has
## touched the board, so a story-authored light level is never overwritten by a
## system they have not interacted with yet.
func _apply_environment() -> void:
	if not has_interacted():
		return
	for room: String in _room_index:
		var live := powered(room)
		if live:
			EnvironmentController.set_value(room, "emergency", 0.0)
			EnvironmentController.set_value(room, "light", 0.82)
		else:
			EnvironmentController.set_value(room, "emergency", 1.0)
			EnvironmentController.set_value(room, "light", 0.1)
		power_changed.emit(room, live)


func anomaly_text() -> String:
	for entry: Dictionary in _anomalies:
		var circuit_id := str(entry.get("circuit", ""))
		if is_on(circuit_id):
			return Loc.resolve(entry.get("text", ""), "")
	return ""


func anomaly_evidence() -> String:
	for entry: Dictionary in _anomalies:
		if is_on(str(entry.get("circuit", ""))):
			return str(entry.get("evidence", ""))
	return ""


func status() -> Dictionary:
	return {
		"capacity": _capacity,
		"load": total_load(),
		"overloaded": overloaded(),
		"spares": spares(),
		"trips": trips(),
		"interacted": has_interacted(),
		"on": (GameState.electrical_state.get("on", {}) as Dictionary).duplicate(),
	}
