extends Node
## Data-driven environmental puzzle engine.
##
## Every puzzle in data/puzzles/puzzles.json declares a widget kind, a way to
## derive its solution, and a reward. Solutions for randomised puzzles are
## generated once per run from GameState.run_seed and written into
## GameState.puzzle_state, so the answer a save was given survives a reload.
##
## Three guarantees this file exists to keep:
##   1. Every puzzle is solvable by construction. target() always returns a
##      value the widget can express, and a wrong answer never locks anything.
##   2. No puzzle can be required for a chapter exit. Rewards are evidence,
##      items, flags, duties and room state.
##   3. Repeated wrong attempts raise a hint, never a lockout.

signal puzzle_solved(puzzle_id: String, reward: Dictionary)
signal puzzle_failed(puzzle_id: String, attempts: int)
signal puzzle_hinted(puzzle_id: String)

const PUZZLES_PATH := "res://data/puzzles/puzzles.json"
const ITEMS_PATH := "res://data/items/items.json"
const MAX_SANITY_COST := 6.0

var _puzzles: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _items: Dictionary = {}
var _suppress_rewards: bool = false


func _ready() -> void:
	load_puzzles()


func load_puzzles() -> bool:
	_puzzles.clear()
	_by_id.clear()
	var data: Variant = DataLoader.read_json(PUZZLES_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("PuzzleEngine: cannot read puzzle data")
		return false
	var raw: Variant = (data as Dictionary).get("puzzles", [])
	if typeof(raw) != TYPE_ARRAY:
		return false
	for entry: Variant in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var puzzle: Dictionary = entry
		var id := str(puzzle.get("id", ""))
		if id.is_empty():
			continue
		_puzzles.append(puzzle)
		_by_id[id] = puzzle
	var items_data: Variant = DataLoader.read_json(ITEMS_PATH)
	if typeof(items_data) == TYPE_DICTIONARY:
		var items: Variant = (items_data as Dictionary).get("items", {})
		if typeof(items) == TYPE_DICTIONARY:
			_items = items
	return not _puzzles.is_empty()


# ---------------------------------------------------------------------------
# Catalogue
# ---------------------------------------------------------------------------

func all_puzzles() -> Array[Dictionary]:
	return _puzzles.duplicate(true)


func has_puzzle(puzzle_id: String) -> bool:
	return _by_id.has(puzzle_id)


func get_puzzle(puzzle_id: String) -> Dictionary:
	return _by_id.get(puzzle_id, {})


func count() -> int:
	return _puzzles.size()


func kinds() -> Array[String]:
	var out: Array[String] = []
	for puzzle: Dictionary in _puzzles:
		var kind := str(puzzle.get("kind", ""))
		if not out.has(kind):
			out.append(kind)
	return out


func puzzles_in_room(room_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for puzzle: Dictionary in _puzzles:
		if str(puzzle.get("room", "")) == room_id:
			out.append(puzzle)
	return out


func item_label(item_id: String) -> String:
	var data: Dictionary = _items.get(item_id, {})
	if data.is_empty():
		return item_id.capitalize()
	return Loc.t(str(data.get("name_key", item_id)))


func item_icon(item_id: String) -> String:
	var data: Dictionary = _items.get(item_id, {})
	return str(data.get("icon", ""))


# ---------------------------------------------------------------------------
# Per-run state
# ---------------------------------------------------------------------------

func _ensure_state() -> void:
	if typeof(GameState.puzzle_state) != TYPE_DICTIONARY:
		GameState.puzzle_state = {}
	var state: Dictionary = GameState.puzzle_state
	if not state.has("instances") or typeof(state["instances"]) != TYPE_DICTIONARY:
		state["instances"] = {}
	if not state.has("opened"):
		state["opened"] = []


func reset() -> void:
	GameState.puzzle_state = {"instances": {}, "opened": []}
	_ensure_state()


func instance(puzzle_id: String) -> Dictionary:
	_ensure_state()
	if not _by_id.has(puzzle_id):
		return {}
	var instances: Dictionary = GameState.puzzle_state["instances"]
	if instances.has(puzzle_id) and typeof(instances[puzzle_id]) == TYPE_DICTIONARY:
		return instances[puzzle_id]
	var puzzle: Dictionary = _by_id[puzzle_id]
	var record := {
		"target": _generate(puzzle),
		"solved": false,
		"attempts": 0,
		"hints": 0,
	}
	instances[puzzle_id] = record
	return record


func target(puzzle_id: String) -> Variant:
	return instance(puzzle_id).get("target", null)


func is_solved(puzzle_id: String) -> bool:
	if not _by_id.has(puzzle_id):
		return false
	return bool(instance(puzzle_id).get("solved", false))


func attempts(puzzle_id: String) -> int:
	return int(instance(puzzle_id).get("attempts", 0))


func hints_used(puzzle_id: String) -> int:
	return int(instance(puzzle_id).get("hints", 0))


func mark_opened(puzzle_id: String) -> void:
	_ensure_state()
	var opened: Array = GameState.puzzle_state.get("opened", [])
	if not opened.has(puzzle_id):
		opened.append(puzzle_id)
	GameState.puzzle_state["opened"] = opened


func solved_count() -> int:
	var total := 0
	for puzzle: Dictionary in _puzzles:
		if is_solved(str(puzzle.get("id", ""))):
			total += 1
	return total


# ---------------------------------------------------------------------------
# Solutions
# ---------------------------------------------------------------------------

## Derive the answer a widget must accept. Every branch is deterministic given
## the run seed, and every branch returns something a player can type, click or
## arrange — that is the solvability guarantee.
func _generate(puzzle: Dictionary) -> Variant:
	var kind := str(puzzle.get("kind", ""))
	var config: Dictionary = puzzle.get("config", {}) if typeof(puzzle.get("config", {})) == TYPE_DICTIONARY else {}
	var generator: Dictionary = puzzle.get("generator", {}) if typeof(puzzle.get("generator", {})) == TYPE_DICTIONARY else {}
	match kind:
		"sequence":
			return _generate_sequence(puzzle, generator)
		"toggles":
			if config.has("solution"):
				return (config["solution"] as Array).duplicate()
			return _seeded_subset(int(config.get("count", 4)), 2, puzzle)
		"order":
			var items: Array = []
			var listed: Variant = config.get("items", [])
			if typeof(listed) == TYPE_ARRAY:
				for entry: Variant in listed:
					if typeof(entry) == TYPE_DICTIONARY:
						items.append(str((entry as Dictionary).get("id", "")))
			if config.has("solution"):
				return (config["solution"] as Array).duplicate()
			var shuffled := items.duplicate()
			_shuffle(shuffled, _rng_for(puzzle, 11))
			return items
		"pairs":
			var solution: Variant = config.get("solution", {})
			return (solution as Dictionary).duplicate() if typeof(solution) == TYPE_DICTIONARY else {}
		"slots":
			var sockets: Array = []
			var listed_sockets: Variant = config.get("sockets", [])
			if typeof(listed_sockets) == TYPE_ARRAY:
				for entry: Variant in listed_sockets:
					if typeof(entry) != TYPE_DICTIONARY:
						continue
					var socket: Dictionary = entry
					var accepts: Variant = socket.get("accepts", [])
					var first := ""
					if typeof(accepts) == TYPE_ARRAY and not (accepts as Array).is_empty():
						first = str((accepts as Array)[0])
					elif typeof(accepts) == TYPE_STRING:
						first = str(accepts)
					sockets.append({"id": str(socket.get("id", "")), "item": first})
			return sockets
		"dial":
			var solution: Variant = config.get("solution", [])
			return (solution as Array).duplicate() if typeof(solution) == TYPE_ARRAY else []
		"observe":
			var ids: Array = []
			var regions: Variant = config.get("regions", [])
			if typeof(regions) == TYPE_ARRAY:
				for entry: Variant in regions:
					if typeof(entry) != TYPE_DICTIONARY:
						continue
					if bool((entry as Dictionary).get("correct", false)):
						ids.append(str((entry as Dictionary).get("id", "")))
			return ids
		"breaker":
			return {"capacity": 32}
	return null


func _generate_sequence(puzzle: Dictionary, generator: Dictionary) -> String:
	var length := maxi(1, int(generator.get("length", 3)))
	var from_clock := str(generator.get("from_clock", ""))
	if not from_clock.is_empty():
		var digits := ""
		for ch in from_clock:
			if ch >= "0" and ch <= "9":
				digits += ch
		if digits.length() >= length:
			return digits.substr(digits.length() - length)
		while digits.length() < length:
			digits = "0" + digits
		return digits
	var rng := _rng_for(puzzle, 3)
	var out := ""
	if bool(generator.get("unique", true)) and length <= 10:
		var pool: Array = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]
		_shuffle(pool, rng)
		for i in length:
			out += str(pool[i])
		return out
	for i in length:
		out += str(rng.randi_range(0, 9))
	return out


func _seeded_subset(count: int, size: int, puzzle: Dictionary) -> Array:
	var indices: Array = []
	for i in maxi(count, 1):
		indices.append(i)
	_shuffle(indices, _rng_for(puzzle, 17))
	var out: Array = indices.slice(0, clampi(size, 1, indices.size()))
	out.sort()
	return out


func _rng_for(puzzle: Dictionary, salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	var seed_value := GameState.run_seed
	if seed_value == 0:
		seed_value = 7717
	rng.seed = seed_value + _stable_hash(str(puzzle.get("id", ""))) + salt
	return rng


func _stable_hash(text: String) -> int:
	var total := 0
	for i in text.length():
		total = (total * 31 + text.unicode_at(i)) & 0x7fffffff
	return total


func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp


## Presentation order for lists and pairs. Seeded so a re-open shows the same
## arrangement, which matters when the player wrote a partial solution down.
func presented_order(puzzle_id: String, ids: Array, salt: int = 5) -> Array:
	var puzzle := get_puzzle(puzzle_id)
	if puzzle.is_empty():
		return ids.duplicate()
	var out := ids.duplicate()
	_shuffle(out, _rng_for(puzzle, salt))
	return out


# ---------------------------------------------------------------------------
# Submission
# ---------------------------------------------------------------------------

## `answer` is whatever the widget produced: a String for sequence/dial,
## an Array for toggles/order/observe, a Dictionary for pairs/slots.
func submit(puzzle_id: String, answer: Variant) -> Dictionary:
	if not _by_id.has(puzzle_id):
		return {"ok": false, "solved": false, "attempts": 0}
	var record := instance(puzzle_id)
	if bool(record.get("solved", false)):
		return {"ok": true, "solved": true, "attempts": int(record.get("attempts", 0)), "already": true}
	var puzzle: Dictionary = _by_id[puzzle_id]
	var accepted := _accepts(puzzle, record.get("target", null), answer)
	record["attempts"] = int(record.get("attempts", 0)) + 1
	if not accepted:
		_apply_failure(puzzle, int(record["attempts"]))
		puzzle_failed.emit(puzzle_id, int(record["attempts"]))
		return {"ok": false, "solved": false, "attempts": int(record["attempts"])}
	record["solved"] = true
	var reward: Dictionary = puzzle.get("reward", {}) if typeof(puzzle.get("reward", {})) == TYPE_DICTIONARY else {}
	if not _suppress_rewards:
		_apply_reward(puzzle, reward)
	puzzle_solved.emit(puzzle_id, reward)
	return {"ok": true, "solved": true, "attempts": int(record["attempts"]), "reward": reward}


func _accepts(puzzle: Dictionary, puzzle_target: Variant, answer: Variant) -> bool:
	var kind := str(puzzle.get("kind", ""))
	match kind:
		"sequence":
			return str(answer) == str(puzzle_target)
		"dial":
			var want: Array = puzzle_target if typeof(puzzle_target) == TYPE_ARRAY else []
			if typeof(answer) != TYPE_ARRAY or (answer as Array).size() != want.size():
				return false
			for i in want.size():
				if str((answer as Array)[i]) != str(want[i]):
					return false
			return true
		"toggles":
			var want: Array = puzzle_target if typeof(puzzle_target) == TYPE_ARRAY else []
			var have: Array = answer if typeof(answer) == TYPE_ARRAY else []
			var a := _int_set(want)
			var b := _int_set(have)
			return a == b
		"order":
			var want: Array = puzzle_target if typeof(puzzle_target) == TYPE_ARRAY else []
			var have: Array = answer if typeof(answer) == TYPE_ARRAY else []
			if want.size() != have.size():
				return false
			for i in want.size():
				if str(want[i]) != str(have[i]):
					return false
			return true
		"pairs":
			var want: Dictionary = puzzle_target if typeof(puzzle_target) == TYPE_DICTIONARY else {}
			if typeof(answer) != TYPE_DICTIONARY:
				return false
			var have: Dictionary = answer
			for key: String in want:
				if str(have.get(key, "")) != str(want[key]):
					return false
			return not want.is_empty()
		"slots":
			var want: Array = puzzle_target if typeof(puzzle_target) == TYPE_ARRAY else []
			if typeof(answer) != TYPE_DICTIONARY:
				return false
			var have: Dictionary = answer
			for entry: Variant in want:
				if typeof(entry) != TYPE_DICTIONARY:
					return false
				var socket: Dictionary = entry
				if str(have.get(str(socket.get("id", "")), "")) != str(socket.get("item", "")):
					return false
			return not want.is_empty()
		"observe":
			var want_ids: Array = puzzle_target if typeof(puzzle_target) == TYPE_ARRAY else []
			var have_ids: Array = answer if typeof(answer) == TYPE_ARRAY else []
			var required := mini(int((puzzle.get("config", {}) as Dictionary).get("required", want_ids.size())), want_ids.size())
			if required <= 0:
				return false
			var found := 0
			for entry: Variant in have_ids:
				if want_ids.has(str(entry)):
					found += 1
			return found >= required
		"breaker":
			var config: Dictionary = puzzle.get("config", {}) if typeof(puzzle.get("config", {})) == TYPE_DICTIONARY else {}
			var required: Array = config.get("require_on", []) if typeof(config.get("require_on", [])) == TYPE_ARRAY else []
			return not required.is_empty() and ElectricalSystem.board_matches(required)
	return false


func _int_set(values: Array) -> Array:
	var out: Array = []
	for value: Variant in values:
		var number := int(value)
		if not out.has(number):
			out.append(number)
	out.sort()
	return out


func _apply_failure(puzzle: Dictionary, attempt: int) -> void:
	var fail: Dictionary = puzzle.get("fail", {}) if typeof(puzzle.get("fail", {})) == TYPE_DICTIONARY else {}
	# A puzzle may cost composure, but never more than a fixed budget, and never
	# below the fairness floor the horror director also respects.
	var cost := 1.5
	if attempt > 2:
		cost = 0.0
	if GameState.sanity > 20.0:
		GameState.change_sanity(-minf(cost, MAX_SANITY_COST))
	if attempt == 3:
		puzzle_hinted.emit(str(puzzle.get("id", "")))
	if not fail.is_empty():
		PsychologicalSystem.add(1.5)


func _apply_reward(puzzle: Dictionary, reward: Dictionary) -> void:
	var evidence: Variant = reward.get("evidence", [])
	if typeof(evidence) == TYPE_ARRAY:
		for entry: Variant in evidence:
			EvidenceManager.collect(str(entry))
	var item := str(reward.get("item", ""))
	if not item.is_empty():
		GameState.add_item(item)
	var flag := str(reward.get("flag", ""))
	if not flag.is_empty():
		GameState.set_flag(flag, true)
	var task := str(reward.get("task", ""))
	if not task.is_empty() and ShiftTasks.has_task(task):
		ShiftTasks.complete(task)
	var environment: Variant = reward.get("environment", {})
	if typeof(environment) == TYPE_DICTIONARY:
		for key: String in (environment as Dictionary):
			EnvironmentController.set_value(GameState.room_id, key, (environment as Dictionary)[key])
	var power := str(reward.get("power", ""))
	if not power.is_empty():
		ElectricalSystem.restore_circuit(power)
	if reward.has("psych"):
		PsychologicalSystem.add(float(reward["psych"]))
	if reward.has("sanity"):
		GameState.change_sanity(float(reward["sanity"]))
	GameState.add_journal(
		"puzzle_" + str(puzzle.get("id", "")),
		Loc.resolve(puzzle.get("title", ""), str(puzzle.get("id", ""))),
		Loc.resolve(puzzle.get("solved_log", puzzle.get("clue", "")), "")
	)


# ---------------------------------------------------------------------------
# Hints and text
# ---------------------------------------------------------------------------

func hint_text(puzzle_id: String) -> String:
	var puzzle := get_puzzle(puzzle_id)
	if puzzle.is_empty():
		return ""
	return Loc.resolve(puzzle.get("hint", puzzle.get("clue", "")), "")


func clue_text(puzzle_id: String) -> String:
	var puzzle := get_puzzle(puzzle_id)
	if puzzle.is_empty():
		return ""
	return Loc.resolve(puzzle.get("clue", ""), "")


func fail_text(puzzle_id: String) -> String:
	var puzzle := get_puzzle(puzzle_id)
	if puzzle.is_empty():
		return ""
	return Loc.resolve(puzzle.get("fail", ""), "")


func should_offer_hint(puzzle_id: String) -> bool:
	if not bool(Settings.get_value("puzzle_hints")):
		return false
	return attempts(puzzle_id) >= 2 or hints_used(puzzle_id) > 0


func use_hint(puzzle_id: String) -> String:
	_ensure_state()
	var record := instance(puzzle_id)
	record["hints"] = int(record.get("hints", 0)) + 1
	puzzle_hinted.emit(puzzle_id)
	return hint_text(puzzle_id)


# ---------------------------------------------------------------------------
# Self test (used by the QA suite; never called during play)
# ---------------------------------------------------------------------------

## Generate and solve every puzzle for a given seed without touching the run.
## Returns a list of failures so the suite can report exactly what broke.
func self_test(seed_value: int) -> Array[String]:
	var problems: Array[String] = []
	var previous_seed := GameState.run_seed
	var previous_state := GameState.puzzle_state
	GameState.run_seed = seed_value
	_suppress_rewards = true
	for puzzle: Dictionary in _puzzles:
		var puzzle_id := str(puzzle.get("id", ""))
		GameState.puzzle_state = {"instances": {}, "opened": []}
		var answer: Variant = answer_for(puzzle_id)
		if answer == null:
			problems.append("%s: no answer could be derived" % puzzle_id)
			continue
		var result := submit(puzzle_id, answer)
		if not bool(result.get("solved", false)):
			problems.append("%s: correct answer rejected" % puzzle_id)
		if not is_solved(puzzle_id):
			problems.append("%s: not marked solved" % puzzle_id)
	_suppress_rewards = false
	GameState.run_seed = previous_seed
	GameState.puzzle_state = previous_state
	return problems


## The canonical correct answer for a puzzle, in the shape its widget submits.
func answer_for(puzzle_id: String) -> Variant:
	if not _by_id.has(puzzle_id):
		return null
	var puzzle: Dictionary = _by_id[puzzle_id]
	var record := instance(puzzle_id)
	var puzzle_target: Variant = record.get("target", null)
	match str(puzzle.get("kind", "")):
		"sequence":
			return str(puzzle_target)
		"dial":
			return (puzzle_target as Array).duplicate() if typeof(puzzle_target) == TYPE_ARRAY else null
		"toggles":
			return (puzzle_target as Array).duplicate() if typeof(puzzle_target) == TYPE_ARRAY else null
		"order":
			return (puzzle_target as Array).duplicate() if typeof(puzzle_target) == TYPE_ARRAY else null
		"pairs":
			return (puzzle_target as Dictionary).duplicate() if typeof(puzzle_target) == TYPE_DICTIONARY else null
		"slots":
			var out: Dictionary = {}
			if typeof(puzzle_target) == TYPE_ARRAY:
				for entry: Variant in puzzle_target:
					if typeof(entry) == TYPE_DICTIONARY:
						out[str((entry as Dictionary).get("id", ""))] = str((entry as Dictionary).get("item", ""))
			return out
		"observe":
			return (puzzle_target as Array).duplicate() if typeof(puzzle_target) == TYPE_ARRAY else null
		"breaker":
			var config: Dictionary = puzzle.get("config", {}) if typeof(puzzle.get("config", {})) == TYPE_DICTIONARY else {}
			var required: Array = config.get("require_on", []) if typeof(config.get("require_on", [])) == TYPE_ARRAY else []
			ElectricalSystem.arrange(required)
			return {"valid": ElectricalSystem.board_matches(required)}
	return null


func status() -> Dictionary:
	return {
		"count": _puzzles.size(),
		"kinds": kinds(),
		"solved": solved_count(),
		"opened": (GameState.puzzle_state as Dictionary).get("opened", []).duplicate(),
	}
