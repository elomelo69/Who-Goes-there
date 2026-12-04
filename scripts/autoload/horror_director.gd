extends Node
## Dynamic horror director.
##
## Chooses seeded paranormal encounters from data while respecting narrative
## context, cooldowns, intensity bands, recent history and a hard fairness
## floor. It never blocks movement, tasks or puzzles: encounters are atmosphere,
## information or a brief sighting, and their sanity cost cannot push the player
## below SAFETY_FLOOR.

signal intensity_changed(value: float)
signal encounter_triggered(encounter: Dictionary)
signal context_changed(context: String)
signal shift_started(seed_value: int)
signal shift_ended
signal world_event(event_id: String, consequence: Dictionary)

const ENCOUNTER_PATH := "res://data/horror/encounters.json"
const SAFETY_FLOOR := 15.0
const MAX_HISTORY := 4
const MIN_INTERVAL := 18.0
const MAX_INTERVAL := 58.0

var _encounters: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _context: String = "exploration"
var _active: bool = false
var _accumulator: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	load_encounters()


func load_encounters() -> bool:
	_encounters.clear()
	_by_id.clear()
	var data: Variant = DataLoader.read_json(ENCOUNTER_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("HorrorDirector: cannot read encounter data")
		return false
	var raw: Variant = (data as Dictionary).get("encounters", [])
	if typeof(raw) != TYPE_ARRAY:
		return false
	for entry: Variant in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var encounter: Dictionary = entry
		var id := str(encounter.get("id", ""))
		if id.is_empty():
			continue
		_encounters.append(encounter)
		_by_id[id] = encounter
	return not _encounters.is_empty()


# ---------------------------------------------------------------------------
# Session
# ---------------------------------------------------------------------------

func start_shift(seed_value: int = 0) -> int:
	_active = true
	_context = "exploration"
	_accumulator = 0.0
	var seed_to_use := seed_value
	if seed_to_use == 0:
		seed_to_use = GameState.run_seed
	if seed_to_use == 0:
		seed_to_use = int(Time.get_unix_time_from_system()) ^ int(Time.get_ticks_usec() & 0x7fffffff)
	GameState.run_seed = seed_to_use
	GameState.director_state = {
		"elapsed": 0.0,
		"cooldowns": {},
		"history": [],
		"triggered": 0,
	}
	GameState.seen_encounters.clear()
	GameState.horror_intensity = 24.0
	_rng.seed = seed_to_use
	intensity_changed.emit(GameState.horror_intensity)
	shift_started.emit(seed_to_use)
	return seed_to_use


func resume_shift() -> void:
	if GameState.run_seed == 0:
		start_shift()
		return
	_active = true
	_context = "exploration"
	_accumulator = 0.0
	_rng.seed = GameState.run_seed
	if GameState.director_state.is_empty():
		GameState.director_state = {"elapsed": 0.0, "cooldowns": {}, "history": [], "triggered": 0}
	intensity_changed.emit(GameState.horror_intensity)


func stop_shift() -> void:
	if not _active:
		return
	_active = false
	_context = "exploration"
	shift_ended.emit()


func is_active() -> bool:
	return _active


func set_context(context: String) -> void:
	var next := context.strip_edges().to_lower()
	if next.is_empty():
		next = "exploration"
	if next == _context:
		return
	_context = next
	context_changed.emit(_context)


func get_context() -> String:
	return _context


func is_safe_context() -> bool:
	return _context != "exploration"


func intensity() -> float:
	return GameState.horror_intensity


func add_intensity(amount: float) -> void:
	set_intensity(GameState.horror_intensity + amount)


func set_intensity(value: float) -> void:
	var next := clampf(value, 0.0, 100.0)
	if is_equal_approx(next, GameState.horror_intensity):
		return
	GameState.horror_intensity = next
	intensity_changed.emit(next)


func shift_elapsed() -> float:
	return float((GameState.director_state as Dictionary).get("elapsed", 0.0))


# ---------------------------------------------------------------------------
# Selection and fairness
# ---------------------------------------------------------------------------

func can_trigger(encounter: Dictionary) -> bool:
	if not _active or _context != "exploration":
		return false
	if GameState.sanity <= SAFETY_FLOOR:
		return false
	var id := str(encounter.get("id", ""))
	if id.is_empty():
		return false
	if bool(encounter.get("once", false)) and GameState.seen_encounters.has(id):
		return false
	var band_min := float(encounter.get("min_intensity", 0.0))
	var band_max := float(encounter.get("max_intensity", 100.0))
	if GameState.horror_intensity < band_min or GameState.horror_intensity > band_max:
		return false
	var cooldowns: Dictionary = (GameState.director_state as Dictionary).get("cooldowns", {})
	var ready_at := float(cooldowns.get(id, 0.0))
	if shift_elapsed() < ready_at:
		return false
	var history: Array = (GameState.director_state as Dictionary).get("history", [])
	if history.size() > 0 and str(history[history.size() - 1]) == id:
		return false
	if history.size() > 1 and str(history[history.size() - 2]) == id:
		return false
	var requires: Variant = encounter.get("requires", {})
	if not Narrative.evaluate(requires):
		return false
	var forbidden: Variant = encounter.get("forbidden_rooms", [])
	if typeof(forbidden) == TYPE_ARRAY and (forbidden as Array).has(GameState.room_id):
		return false
	return true


func eligible_encounters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for encounter: Dictionary in _encounters:
		if can_trigger(encounter):
			out.append(encounter)
	return out


func pick_next() -> Dictionary:
	var eligible := eligible_encounters()
	if eligible.is_empty():
		return {}
	var total := 0.0
	for encounter: Dictionary in eligible:
		total += maxf(0.05, float(encounter.get("weight", 1.0)))
	var roll := _rng.randf() * total
	var running := 0.0
	for encounter: Dictionary in eligible:
		running += maxf(0.05, float(encounter.get("weight", 1.0)))
		if roll <= running:
			return encounter
	return eligible[eligible.size() - 1]


func simulate(delta: float) -> void:
	if not _active:
		return
	var state: Dictionary = GameState.director_state
	var elapsed := float(state.get("elapsed", 0.0)) + delta
	state["elapsed"] = elapsed
	_update_intensity(delta, elapsed)
	PsychologicalSystem.tick(delta, _active)
	if _context != "exploration":
		return
	_accumulator += delta
	# The frequency setting shortens the interval, it must never shorten it below
	# the authored floor: two sightings closer than MIN_INTERVAL * 0.7 feel like
	# a burst rather than a haunting. At most one encounter per simulation step,
	# so a long frame cannot release several events at once.
	var interval := maxf(MIN_INTERVAL * 0.7, _current_interval() / _frequency_scale())
	if _accumulator >= interval:
		_accumulator = 0.0
		trigger_next()


func _update_intensity(delta: float, elapsed: float) -> void:
	var tasks := get_node_or_null("/root/ShiftTasks")
	var missing := 0
	var done := 0
	if tasks:
		missing = int(tasks.call("required_remaining"))
		done = int(tasks.call("completed_count"))
	var entity := get_node_or_null("/root/EntityController")
	var stage := int(entity.call("stage")) if entity else 0
	var target := 22.0 + minf(elapsed / 60.0, 12.0) * 3.0
	target += float(missing) * 5.0 + float(stage) * 8.0
	target -= minf(float(done), 6.0) * 2.0
	if _context == "cctv" or _context == "dialogue" or _context == "task":
		target -= 12.0
	target = clampf(target, 8.0, 92.0)
	var previous := GameState.horror_intensity
	GameState.horror_intensity = move_toward(GameState.horror_intensity, target, delta * 1.2)
	# Emitting every frame would wake every listener sixty times a second for no
	# visible change; only announce a meaningful step.
	if absf(GameState.horror_intensity - previous) >= 0.05:
		intensity_changed.emit(GameState.horror_intensity)


func _frequency_scale() -> float:
	var setting := clampf(float(Settings.get_value("horror_intensity")), 0.1, 1.0)
	var pressure := 0.65 + GameState.horror_intensity / 180.0
	return clampf(setting * pressure, 0.05, 1.35)


func _current_interval() -> float:
	var setting := clampf(float(Settings.get_value("horror_intensity")), 0.1, 1.0)
	var base := lerpf(MAX_INTERVAL, MIN_INTERVAL, setting)
	base -= GameState.horror_intensity * 0.12
	# A manipulative entity makes the building feel busier, but only within the
	# same floor as the authored minimum interval.
	base -= PsychologicalSystem.ratio() * 3.5
	return maxf(MIN_INTERVAL * 0.7, base)


# ---------------------------------------------------------------------------
# Triggering
# ---------------------------------------------------------------------------

func trigger_next() -> bool:
	var encounter := pick_next()
	if encounter.is_empty():
		return false
	return trigger_encounter(str(encounter.get("id", "")))


func force_encounter(id: String) -> bool:
	return trigger_encounter(id, true)


func trigger_encounter(id: String, forced: bool = false) -> bool:
	if not _by_id.has(id):
		return false
	var encounter: Dictionary = _by_id[id]
	if not forced and not can_trigger(encounter):
		return false
	if forced and (_context != "exploration" or not _active):
		return false
	var state: Dictionary = GameState.director_state
	var cooldowns: Dictionary = state.get("cooldowns", {})
	cooldowns[id] = shift_elapsed() + float(encounter.get("cooldown", 90.0))
	state["cooldowns"] = cooldowns
	var history: Array = state.get("history", [])
	history.append(id)
	while history.size() > MAX_HISTORY:
		history.pop_front()
	state["history"] = history
	state["triggered"] = int(state.get("triggered", 0)) + 1
	if not GameState.seen_encounters.has(id):
		GameState.seen_encounters.append(id)
	add_intensity(float(encounter.get("intensity_delta", 0.0)))

	var sanity_cost := float(encounter.get("sanity", 0.0))
	if sanity_cost < 0.0:
		sanity_cost = maxf(sanity_cost, SAFETY_FLOOR - GameState.sanity)
		GameState.change_sanity(sanity_cost)

	var entity := get_node_or_null("/root/EntityController")
	if encounter.has("entity_stage"):
		if entity:
			entity.call("set_stage", int(encounter["entity_stage"]))
	if bool(encounter.get("entity_appear", false)) and entity:
		entity.call("appear", str(encounter.get("entity_room", GameState.room_id)), str(encounter.get("entity_node", "")))
	var environment := get_node_or_null("/root/EnvironmentController")
	var environment_change: Variant = encounter.get("environment", {})
	if environment and typeof(environment_change) == TYPE_DICTIONARY:
		var changes: Dictionary = environment_change
		for key: String in changes:
			environment.call("set_value", GameState.room_id, key, changes[key])
	var effects: Variant = encounter.get("effects", [])
	if typeof(effects) == TYPE_ARRAY and not (effects as Array).is_empty():
		Narrative.apply_effects(effects)
	_apply_consequences(encounter)
	encounter_triggered.emit(encounter)
	return true


## Paranormal events must leave a mark on the world, not only a line of text.
## Every consequence here mutates room/entity/CCTV state that the presentation
## layer already renders, and every one of them is reversible or self-clearing.
func _apply_consequences(encounter: Dictionary) -> void:
	var room := GameState.room_id
	var applied: Dictionary = {}
	if encounter.has("behavior"):
		EntityController.set_behavior(str(encounter["behavior"]))
		applied["behavior"] = str(encounter["behavior"])
	if encounter.has("psych"):
		PsychologicalSystem.add(float(encounter["psych"]))
		applied["psych"] = float(encounter["psych"])
	if encounter.has("displace"):
		EnvironmentController.set_value(room, "displaced", str(encounter["displace"]))
		EnvironmentController.set_value(room, "displaced_at", Time.get_ticks_msec())
		applied["displace"] = str(encounter["displace"])
	if encounter.has("door"):
		EnvironmentController.set_value(room, "door_open", 1.0 if bool(encounter["door"]) else 0.0)
		applied["door"] = bool(encounter["door"])
	if encounter.has("curtain"):
		EnvironmentController.set_value(room, "curtain", 1.0 if bool(encounter["curtain"]) else 0.0)
		applied["curtain"] = bool(encounter["curtain"])
	if encounter.has("emergency"):
		EnvironmentController.set_value(room, "emergency", 1.0 if bool(encounter["emergency"]) else 0.0)
		EnvironmentController.set_value(room, "light", 0.12 if bool(encounter["emergency"]) else 1.0)
		applied["emergency"] = bool(encounter["emergency"])
	if encounter.has("room_number"):
		EnvironmentController.set_value(room, "room_number", str(encounter["room_number"]))
		applied["room_number"] = str(encounter["room_number"])
	if encounter.has("cctv"):
		var cctv_raw: Variant = encounter["cctv"]
		if typeof(cctv_raw) == TYPE_DICTIONARY:
			var camera := str((cctv_raw as Dictionary).get("camera", ""))
			var kind := str((cctv_raw as Dictionary).get("kind", "anomaly"))
			if CCTVSystem.inject_event(camera, kind):
				applied["cctv"] = camera
	if encounter.has("hallucination"):
		var hallucination := PsychologicalSystem.hallucinate(str(encounter["hallucination"]))
		applied["hallucination"] = str(hallucination.get("text", ""))
	if encounter.has("sfx_position"):
		applied["sfx_position"] = str(encounter["sfx_position"])
	if not applied.is_empty():
		world_event.emit(str(encounter.get("id", "")), applied)


func status() -> Dictionary:
	return {
		"active": _active,
		"context": _context,
		"intensity": GameState.horror_intensity,
		"elapsed": shift_elapsed(),
		"seed": GameState.run_seed,
		"eligible": eligible_encounters().size(),
		"triggered": int((GameState.director_state as Dictionary).get("triggered", 0)),
		"seen": GameState.seen_encounters.duplicate(),
		"psych": PsychologicalSystem.ratio(),
		"behavior": EntityController.behavior(),
	}
