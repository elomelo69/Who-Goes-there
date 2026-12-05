extends Node
## Resident identity verification.
##
## One resident per run is not the person on the door plate. The impostor is
## chosen from GameState.run_seed, so a seeded run can be replayed and a bug
## reported against a seed can be reproduced.
##
## The mechanic is deliberately evidence-based rather than a reveal: the player
## collects building records, reads what a resident claims about themselves, and
## has to decide whether the records support the claim. Two collected records
## that contradict the same resident are enough to name them.
##
## Consequences are real but reversible: a wrong accusation costs composure and
## invites the entity closer, and the player can revise the conclusion later.
## Nobody is ever locked out of an ending by a wrong call.

signal conclusion_made(resident_id: String, correct: bool, consequence: Dictionary)
signal state_reset

const RESIDENTS_PATH := "res://data/residents/residents.json"

var _residents: Array[Dictionary] = []
var _by_id: Dictionary = {}


func _ready() -> void:
	load_residents()


func load_residents() -> bool:
	_residents.clear()
	_by_id.clear()
	var data: Variant = DataLoader.read_json(RESIDENTS_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("MimicSystem: cannot read resident data")
		return false
	var raw: Variant = (data as Dictionary).get("residents", [])
	if typeof(raw) != TYPE_ARRAY:
		return false
	for entry: Variant in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var resident: Dictionary = entry
		var id := str(resident.get("id", ""))
		if id.is_empty():
			continue
		_residents.append(resident)
		_by_id[id] = resident
	return not _residents.is_empty()


func _ensure_state() -> void:
	if typeof(GameState.mimic_state) != TYPE_DICTIONARY:
		GameState.mimic_state = {}
	var state: Dictionary = GameState.mimic_state
	if not state.has("impostor") or str(state["impostor"]).is_empty():
		state["impostor"] = _pick_impostor()
	if not state.has("conclusions"):
		state["conclusions"] = []
	if not state.has("wrong"):
		state["wrong"] = 0
	if not state.has("correct"):
		state["correct"] = 0
	if not state.has("verdict"):
		state["verdict"] = ""


func reset() -> void:
	GameState.mimic_state = {}
	_ensure_state()
	state_reset.emit()


func _pick_impostor() -> String:
	if _residents.is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	var seed_value := GameState.run_seed
	if seed_value == 0:
		seed_value = 4041
	rng.seed = seed_value + 9173
	var index := rng.randi_range(0, _residents.size() - 1)
	return str(_residents[index].get("id", ""))


# ---------------------------------------------------------------------------
# Queries
# ---------------------------------------------------------------------------

func residents() -> Array[Dictionary]:
	return _residents.duplicate(true)


func resident(resident_id: String) -> Dictionary:
	return _by_id.get(resident_id, {})


func impostor_id() -> String:
	_ensure_state()
	return str(GameState.mimic_state.get("impostor", ""))


func impostor_name() -> String:
	var entry := resident(impostor_id())
	return Loc.resolve(entry.get("name", ""), "")


func is_impostor(resident_id: String) -> bool:
	return resident_id == impostor_id()


## What the resident told you about themselves. For the impostor this is the
## false account; for everyone else it is the true one.
func claim(resident_id: String) -> String:
	var entry := resident(resident_id)
	if entry.is_empty():
		return ""
	if is_impostor(resident_id):
		return Loc.resolve(entry.get("false_claim", entry.get("claim", "")), "")
	return Loc.resolve(entry.get("claim", ""), "")


func evidence_ids(resident_id: String) -> Array:
	var entry := resident(resident_id)
	var ids: Variant = entry.get("evidence", [])
	return ids if typeof(ids) == TYPE_ARRAY else []


## Records the player has actually collected that bear on this resident.
func collected_evidence(resident_id: String) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in evidence_ids(resident_id):
		if EvidenceManager.has(str(id)):
			out.append(str(id))
	return out


## Contradictions only count for the impostor: the other three residents'
## records corroborate what they told you. That asymmetry is the investigation.
func contradictions(resident_id: String) -> Array[String]:
	if not is_impostor(resident_id):
		return []
	return collected_evidence(resident_id)


func suspicion(resident_id: String) -> int:
	return contradictions(resident_id).size()


func required_evidence() -> int:
	return 2


## Naming a resident needs enough of their records to argue from — not proof.
## An innocent resident with three records on file can be accused, and the
## verdict will be wrong. revise() lets the player recover from that.
func can_conclude(resident_id: String) -> bool:
	if resident_id.is_empty() or verdict() == "correct":
		return false
	return collected_evidence(resident_id).size() >= required_evidence()


func verdict() -> String:
	_ensure_state()
	return str(GameState.mimic_state.get("verdict", ""))


func wrong_count() -> int:
	_ensure_state()
	return int(GameState.mimic_state.get("wrong", 0))


func conclusions() -> Array:
	_ensure_state()
	return (GameState.mimic_state.get("conclusions", []) as Array).duplicate()


## How sure the resident is that the building is wrong about them, as a short
## line for the evidence board. Never reveals the answer.
func status_line(resident_id: String) -> String:
	var count := suspicion(resident_id)
	if verdict() == "correct" and is_impostor(resident_id) and resident_id == str(GameState.mimic_state.get("named", "")):
		return Loc.t("mimic.exposed")
	if count >= required_evidence():
		return Loc.t("mimic.contradicted") % count
	if count > 0:
		return Loc.t("mimic.thin") % count
	return Loc.t("mimic.no_evidence")


## Has this specific resident been named?
func named() -> String:
	_ensure_state()
	return str(GameState.mimic_state.get("named", ""))


# ---------------------------------------------------------------------------
# Conclusion
# ---------------------------------------------------------------------------

## Accuse a resident. `resident_id` is the one being named.
func accuse(resident_id: String) -> Dictionary:
	_ensure_state()
	if resident_id.is_empty() or not _by_id.has(resident_id):
		return {"ok": false, "reason": "unknown"}
	if not can_conclude(resident_id):
		return {"ok": false, "reason": "insufficient"}
	var correct := is_impostor(resident_id)
	GameState.mimic_state["named"] = resident_id
	var list: Array = GameState.mimic_state.get("conclusions", [])
	list.append({"resident": resident_id, "correct": correct, "suspicion": suspicion(resident_id)})
	GameState.mimic_state["conclusions"] = list
	var consequence: Dictionary = {}
	if correct:
		GameState.mimic_state["verdict"] = "correct"
		GameState.mimic_state["correct"] = int(GameState.mimic_state.get("correct", 0)) + 1
		EvidenceManager.collect("mimic_confession")
		GameState.set_flag("mimic_exposed", true)
		GameState.change_sanity(8.0)
		PsychologicalSystem.anchor(24.0)
		EntityController.set_stage(EntityController.stage() + 1)
		consequence = {
			"text": Loc.t("mimic.correct"),
			"correct": true,
			"evidence": "mimic_confession",
		}
	else:
		GameState.mimic_state["verdict"] = "wrong"
		GameState.mimic_state["wrong"] = int(GameState.mimic_state.get("wrong", 0)) + 1
		EvidenceManager.collect("mimic_wrong")
		GameState.set_flag("mimic_wrong_once", true)
		GameState.change_sanity(-6.0)
		PsychologicalSystem.add(16.0)
		EntityController.set_stage(EntityController.stage() + 1)
		consequence = {
			"text": Loc.t("mimic.wrong"),
			"correct": false,
		}
	GameState.add_journal(
		"mimic_" + resident_id,
		Loc.resolve(resident(resident_id).get("name", ""), resident_id),
		str(consequence.get("text", ""))
	)
	conclusion_made.emit(resident_id, correct, consequence)
	return {"ok": true, "correct": correct, "consequence": consequence}


## Undo a wrong verdict so a later, better-informed accusation is possible.
## This is the guarantee that a bad call never ends the investigation.
func revise() -> bool:
	_ensure_state()
	if verdict() != "wrong":
		return false
	GameState.mimic_state["verdict"] = ""
	GameState.mimic_state["named"] = ""
	return true


func status() -> Dictionary:
	return {
		"residents": _residents.size(),
		"impostor": impostor_id(),
		"verdict": verdict(),
		"wrong": wrong_count(),
		"named": named(),
	}
