extends Node
## Interactive horror sequences.
##
## A sequence is a short authored set piece made of three step kinds: narration,
## observation (find the thing in a rendered frame that should not be there) and
## a decision whose outcome has a mechanical consequence. Nothing here is a text
## cutscene: the observation step cannot be skipped by pressing continue, and the
## decision is not cosmetic.
##
## Every outcome is survivable. A sequence can cost composure, raise the entity a
## stage or add evidence, but it cannot end a run, close a room or fail a duty.

signal sequence_started(sequence_id: String)
signal step_changed(sequence_id: String, index: int)
signal sequence_finished(sequence_id: String, outcome_id: String, consequence: Dictionary)

const SEQUENCES_PATH := "res://data/horror/sequences.json"

var _sequences: Array[Dictionary] = []
var _by_id: Dictionary = {}


func _ready() -> void:
	load_sequences()


func load_sequences() -> bool:
	_sequences.clear()
	_by_id.clear()
	var data: Variant = DataLoader.read_json(SEQUENCES_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("HorrorSequences: cannot read sequence data")
		return false
	var raw: Variant = (data as Dictionary).get("sequences", [])
	if typeof(raw) != TYPE_ARRAY:
		return false
	for entry: Variant in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var sequence: Dictionary = entry
		var id := str(sequence.get("id", ""))
		if id.is_empty():
			continue
		_sequences.append(sequence)
		_by_id[id] = sequence
	return not _sequences.is_empty()


func _ensure_state() -> void:
	if typeof(GameState.sequence_state) != TYPE_DICTIONARY:
		GameState.sequence_state = {}
	var state: Dictionary = GameState.sequence_state
	if not state.has("active"):
		state["active"] = ""
	if not state.has("step"):
		state["step"] = 0
	if not state.has("done"):
		state["done"] = []
	if not state.has("outcomes"):
		state["outcomes"] = {}


func reset() -> void:
	GameState.sequence_state = {"active": "", "step": 0, "done": [], "outcomes": {}}


# ---------------------------------------------------------------------------
# Catalogue
# ---------------------------------------------------------------------------

func all_sequences() -> Array[Dictionary]:
	return _sequences.duplicate(true)


func get_sequence(sequence_id: String) -> Dictionary:
	return _by_id.get(sequence_id, {})


func count() -> int:
	return _sequences.size()


func completed(sequence_id: String) -> bool:
	_ensure_state()
	return (GameState.sequence_state["done"] as Array).has(sequence_id)


func available(sequence_id: String) -> bool:
	var sequence := get_sequence(sequence_id)
	if sequence.is_empty() or completed(sequence_id):
		return false
	return Narrative.evaluate(sequence.get("requires", {}))


# ---------------------------------------------------------------------------
# Flow
# ---------------------------------------------------------------------------

func start(sequence_id: String) -> bool:
	_ensure_state()
	if not _by_id.has(sequence_id):
		return false
	if completed(sequence_id):
		return false
	var sequence: Dictionary = _by_id[sequence_id]
	var steps: Variant = sequence.get("steps", [])
	if typeof(steps) != TYPE_ARRAY or (steps as Array).is_empty():
		return false
	GameState.sequence_state["active"] = sequence_id
	GameState.sequence_state["step"] = 0
	sequence_started.emit(sequence_id)
	step_changed.emit(sequence_id, 0)
	return true


func active_id() -> String:
	_ensure_state()
	return str(GameState.sequence_state.get("active", ""))


func is_active() -> bool:
	return not active_id().is_empty()


func step_index() -> int:
	_ensure_state()
	return int(GameState.sequence_state.get("step", 0))


func current_step() -> Dictionary:
	var sequence := get_sequence(active_id())
	if sequence.is_empty():
		return {}
	var steps: Variant = sequence.get("steps", [])
	if typeof(steps) != TYPE_ARRAY:
		return {}
	var index := step_index()
	if index < 0 or index >= (steps as Array).size():
		return {}
	return (steps as Array)[index] if typeof((steps as Array)[index]) == TYPE_DICTIONARY else {}


func step_count() -> int:
	var sequence := get_sequence(active_id())
	var steps: Variant = sequence.get("steps", [])
	return (steps as Array).size() if typeof(steps) == TYPE_ARRAY else 0


## Advance a narration or a satisfied observation step. A choice step must be
## resolved with choose() instead, and returns false here on purpose so a stray
## click cannot skip the decision.
func advance() -> bool:
	_ensure_state()
	var step := current_step()
	if step.is_empty():
		stop()
		return false
	if str(step.get("kind", "")) == "choice":
		return false
	var next := step_index() + 1
	if next >= step_count():
		return false
	GameState.sequence_state["step"] = next
	step_changed.emit(active_id(), next)
	return true


func choose(outcome_id: String) -> Dictionary:
	_ensure_state()
	var step := current_step()
	if step.is_empty() or str(step.get("kind", "")) != "choice":
		return {"ok": false}
	var valid := false
	var options: Variant = step.get("options", [])
	if typeof(options) == TYPE_ARRAY:
		for option: Variant in options:
			if typeof(option) == TYPE_DICTIONARY and str((option as Dictionary).get("outcome", "")) == outcome_id:
				valid = true
				break
	if not valid:
		return {"ok": false}
	return finish(outcome_id)


func finish(outcome_id: String) -> Dictionary:
	_ensure_state()
	var sequence_id := active_id()
	var sequence := get_sequence(sequence_id)
	if sequence.is_empty():
		return {"ok": false}
	var outcomes: Dictionary = sequence.get("outcomes", {}) if typeof(sequence.get("outcomes", {})) == TYPE_DICTIONARY else {}
	var outcome: Dictionary = outcomes.get(outcome_id, {}) if typeof(outcomes.get(outcome_id, {})) == TYPE_DICTIONARY else {}
	var consequence := apply_outcome(sequence_id, outcome)
	var done: Array = GameState.sequence_state.get("done", [])
	if not done.has(sequence_id):
		done.append(sequence_id)
	GameState.sequence_state["done"] = done
	GameState.sequence_state["active"] = ""
	GameState.sequence_state["step"] = 0
	sequence_finished.emit(sequence_id, outcome_id, consequence)
	return {"ok": true, "consequence": consequence}


## Apply a sequence outcome's mechanics. Public so the QA suite can exercise
## every branch without driving the overlay.
func apply_outcome(sequence_id: String, outcome: Dictionary) -> Dictionary:
	var applied: Dictionary = {}
	var text := Loc.resolve(outcome.get("text", ""), "")
	applied["text"] = text
	if outcome.has("sanity"):
		var delta := float(outcome["sanity"])
		if delta < 0.0 and GameState.sanity + delta < 1.0:
			delta = 1.0 - GameState.sanity
			applied["near_collapse"] = true
		GameState.change_sanity(delta)
		applied["sanity"] = delta
	if outcome.has("psych"):
		PsychologicalSystem.add(float(outcome["psych"]))
		applied["psych"] = float(outcome["psych"])
	if outcome.has("entity_stage"):
		EntityController.set_stage(EntityController.stage() + int(outcome["entity_stage"]))
		applied["entity_stage"] = int(outcome["entity_stage"])
	var evidence := str(outcome.get("evidence", ""))
	if not evidence.is_empty():
		EvidenceManager.collect(evidence)
		applied["evidence"] = evidence
	var flag := str(outcome.get("flag", ""))
	if not flag.is_empty():
		GameState.set_flag(flag, true)
		applied["flag"] = flag
	if not text.is_empty():
		GameState.add_journal("sequence_" + sequence_id, Loc.t("sequence.log_title"), text)
	var record: Dictionary = GameState.sequence_state.get("outcomes", {})
	record[sequence_id] = applied
	GameState.sequence_state["outcomes"] = record
	return applied


func stop() -> void:
	_ensure_state()
	GameState.sequence_state["active"] = ""
	GameState.sequence_state["step"] = 0


func status() -> Dictionary:
	return {
		"count": _sequences.size(),
		"active": active_id(),
		"step": step_index(),
		"done": (GameState.sequence_state.get("done", []) as Array).duplicate(),
	}
