extends Node
## The thing that wears residents.
##
## Entity state is deliberately small and serializable: a stage, a behaviour, a
## chosen guise, a room and a node. The eight behaviours form a small machine
## that the horror director nudges; none of them can block an exit, a hotspot or
## a required duty. A sighting always withdraws on its own after a short while.

signal appeared(guise: Dictionary, room_id: String, node_id: String)
signal withdrew
signal stage_changed(stage: int)
signal behavior_changed(behavior: String, label: String)

const ENTITY_PATH := "res://data/horror/entity.json"
const BEHAVIOR_ORDER := [
	"dormant", "observing", "stalking", "mimicking",
	"manipulating", "manifesting", "hunting", "retreating",
]

var _guises: Array[Dictionary] = []
var _stages: Array[Dictionary] = []
var _sighting_nodes: Array[String] = []
var _behaviors: Array[Dictionary] = []
var _behavior_by_id: Dictionary = {}


func _ready() -> void:
	load_entity()


func load_entity() -> bool:
	_guises.clear()
	_stages.clear()
	_sighting_nodes.clear()
	_behaviors.clear()
	_behavior_by_id.clear()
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
	var behaviours: Variant = (data as Dictionary).get("behaviors", [])
	if typeof(behaviours) == TYPE_ARRAY:
		for entry: Variant in behaviours:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var behaviour: Dictionary = entry
			var id := str(behaviour.get("id", ""))
			if id.is_empty():
				continue
			_behaviors.append(behaviour)
			_behavior_by_id[id] = behaviour
	_ensure_state()
	return not _guises.is_empty()


func _ensure_state() -> void:
	if typeof(GameState.entity_state) != TYPE_DICTIONARY:
		GameState.entity_state = {}
	var state: Dictionary = GameState.entity_state
	if state.is_empty():
		state["stage"] = 0
		state["guise"] = _guise_id(0)
		state["active"] = false
		state["room"] = ""
		state["node"] = ""
		state["sightings"] = 0
		state["behavior"] = "dormant"
		state["behavior_timer"] = 0.0
		state["telemetry"] = _empty_telemetry()
	if str(state.get("guise", "")).is_empty():
		state["guise"] = _guise_id(int(state.get("stage", 0)))
	if not _behavior_by_id.has(str(state.get("behavior", "dormant"))):
		state["behavior"] = "dormant"
	if not state.has("behavior_timer"):
		state["behavior_timer"] = 0.0
	if typeof(state.get("telemetry", {})) != TYPE_DICTIONARY:
		state["telemetry"] = _empty_telemetry()


func _empty_telemetry() -> Dictionary:
	return {
		"room_revisits": 0,
		"dark_seconds": 0.0,
		"evidence_found": 0,
		"ignored": 0,
		"cctv_uses": 0,
		"duties_done": 0,
		"observed": 0,
	}


# ---------------------------------------------------------------------------
# Behaviour telemetry
# ---------------------------------------------------------------------------
## The entity pays attention. These counters are what it has learned about how
## this particular player moves through the building; choose_behavior() turns
## them into a behaviour. Everything is serialized with the run, so loading a
## save does not give the player a blank slate.

func record(event: String, amount: float = 1.0) -> void:
	_ensure_state()
	var telemetry: Dictionary = GameState.entity_state.get("telemetry", _empty_telemetry())
	match event:
		"room_revisit":
			telemetry["room_revisits"] = int(telemetry.get("room_revisits", 0)) + int(maxf(1.0, amount))
		"dark":
			telemetry["dark_seconds"] = float(telemetry.get("dark_seconds", 0.0)) + amount
		"evidence":
			telemetry["evidence_found"] = int(telemetry.get("evidence_found", 0)) + int(maxf(1.0, amount))
		"ignored":
			telemetry["ignored"] = int(telemetry.get("ignored", 0)) + int(maxf(1.0, amount))
		"cctv":
			telemetry["cctv_uses"] = int(telemetry.get("cctv_uses", 0)) + int(maxf(1.0, amount))
		"duty":
			telemetry["duties_done"] = int(telemetry.get("duties_done", 0)) + int(maxf(1.0, amount))
		"observed":
			telemetry["observed"] = int(telemetry.get("observed", 0)) + int(maxf(1.0, amount))
		_:
			pass
	GameState.entity_state["telemetry"] = telemetry


func telemetry() -> Dictionary:
	_ensure_state()
	return (GameState.entity_state.get("telemetry", {}) as Dictionary).duplicate(true)


## A single 0..1 number describing how much the entity has learned. Used by the
## horror director to decide whether a quiet stretch is earned or overdue.
func pressure() -> float:
	var t := telemetry()
	var raw := 0.0
	raw += minf(float(t.get("room_revisits", 0)) / 14.0, 1.0) * 0.20
	raw += minf(float(t.get("dark_seconds", 0.0)) / 90.0, 1.0) * 0.22
	raw += minf(float(t.get("evidence_found", 0)) / 8.0, 1.0) * 0.22
	raw += minf(float(t.get("cctv_uses", 0)) / 6.0, 1.0) * 0.12
	raw += minf(float(t.get("ignored", 0)) / 3.0, 1.0) * 0.14
	raw += minf(float(t.get("duties_done", 0)) / 6.0, 1.0) * 0.10
	return clampf(raw, 0.0, 1.0)


## Choose the next behaviour from what the entity has learned. Deterministic in
## the run seed so a seeded playthrough stays reproducible, and always returns a
## behaviour that withdraws on its own (see tick()).
func choose_behavior() -> String:
	_ensure_state()
	var t := telemetry()
	var weights: Dictionary = {
		"observing": 1.0,
		"stalking": 0.6,
		"mimicking": 0.5,
		"manipulating": 0.5,
		"manifesting": 0.3,
	}
	weights["stalking"] = float(weights["stalking"]) + minf(float(t.get("room_revisits", 0)) / 10.0, 1.0) * 1.6
	weights["manifesting"] = float(weights["manifesting"]) + minf(float(t.get("dark_seconds", 0.0)) / 80.0, 1.0) * 1.4
	weights["mimicking"] = float(weights["mimicking"]) + minf(float(t.get("evidence_found", 0)) / 6.0, 1.0) * 1.5
	weights["manipulating"] = float(weights["manipulating"]) + minf(float(t.get("cctv_uses", 0)) / 5.0, 1.0) * 1.5
	weights["observing"] = float(weights["observing"]) + (1.0 - minf(float(t.get("ignored", 0)) / 3.0, 1.0)) * 0.8
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.run_seed + int((GameState.entity_state as Dictionary).get("sightings", 0)) * 131 + int(pressure() * 1000.0)
	var total := 0.0
	for key: String in weights:
		total += maxf(0.01, float(weights[key]))
	var roll := rng.randf() * total
	var running := 0.0
	for key: String in weights:
		running += maxf(0.01, float(weights[key]))
		if roll <= running:
			if _behavior_by_id.has(key):
				return key
	return "observing"


## Apply the chosen behaviour, and remember that the entity acted.
func act() -> String:
	var next := choose_behavior()
	set_behavior(next)
	return next


func reset() -> void:
	GameState.entity_state = {
		"stage": 0,
		"guise": _guise_id(0),
		"active": false,
		"room": "",
		"node": "",
		"sightings": 0,
		"behavior": "dormant",
		"behavior_timer": 0.0,
		"telemetry": _empty_telemetry(),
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


# ---------------------------------------------------------------------------
# Behaviours
# ---------------------------------------------------------------------------

func behavior() -> String:
	_ensure_state()
	return str(GameState.entity_state.get("behavior", "dormant"))


func behavior_label() -> String:
	var entry: Dictionary = _behavior_by_id.get(behavior(), {})
	return Loc.resolve(entry.get("label", behavior()), behavior())


func behavior_duration(id: String = "") -> float:
	var key := id if not id.is_empty() else behavior()
	var entry: Dictionary = _behavior_by_id.get(key, {})
	return float(entry.get("duration", 18.0))


func set_behavior(id: String, duration: float = -1.0) -> bool:
	_ensure_state()
	if not _behavior_by_id.has(id):
		return false
	var entry: Dictionary = _behavior_by_id[id]
	var next_duration := duration
	if next_duration < 0.0:
		next_duration = float(entry.get("duration", 18.0))
	GameState.entity_state["behavior"] = id
	GameState.entity_state["behavior_timer"] = next_duration
	if not bool(entry.get("appears", false)) and is_active():
		withdraw()
	behavior_changed.emit(id, behavior_label())
	return true


## Behaviours escalate in a fixed order, skipping dormant when a sighting is
## already active. Deterministic so seeded playthroughs remain diagnosable.
func advance_behavior() -> String:
	var current := behavior()
	var index := BEHAVIOR_ORDER.find(current)
	if index < 0:
		index = 0
	var next: String = BEHAVIOR_ORDER[mini(index + 1, BEHAVIOR_ORDER.size() - 1)]
	if next == "retreating":
		next = "dormant"
	set_behavior(next)
	return next


func behavior_follows_player() -> bool:
	var entry: Dictionary = _behavior_by_id.get(behavior(), {})
	return bool(entry.get("follows", false))


## Call once per frame from the game controller. The timer is the fairness
## guarantee: a figure that has been standing in the room for twenty seconds
## leaves, whether or not the player clicked it.
func tick(delta: float) -> void:
	if not HorrorDirector.is_active():
		return
	_ensure_state()
	var state: Dictionary = GameState.entity_state
	var timer := float(state.get("behavior_timer", 0.0))
	if timer <= 0.0:
		return
	timer = maxf(0.0, timer - delta)
	state["behavior_timer"] = timer
	if timer > 0.0:
		return
	match behavior():
		"observing", "mimicking", "manifesting":
			withdraw()
			set_behavior("dormant", 0.0)
		"stalking":
			if is_active():
				withdraw()
			set_behavior("dormant", 0.0)
		"hunting":
			set_behavior("retreating")
		"retreating":
			withdraw()
			set_behavior("dormant", 0.0)
		"manipulating":
			set_behavior("dormant", 0.0)
		_:
			state["behavior_timer"] = 0.0


# ---------------------------------------------------------------------------
# Manifestation
# ---------------------------------------------------------------------------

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
	if behavior() == "dormant" or behavior() == "retreating":
		set_behavior("observing")
	elif float(GameState.entity_state.get("behavior_timer", 0.0)) <= 0.0:
		GameState.entity_state["behavior_timer"] = behavior_duration()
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


func status() -> Dictionary:
	return {
		"stage": stage(),
		"behavior": behavior(),
		"behavior_timer": float((GameState.entity_state as Dictionary).get("behavior_timer", 0.0)),
		"active": is_active(),
		"room": active_room(),
		"guise": str((GameState.entity_state as Dictionary).get("guise", "")),
		"sightings": int((GameState.entity_state as Dictionary).get("sightings", 0)),
		"pressure": pressure(),
		"telemetry": telemetry(),
	}
