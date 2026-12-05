extends Node
## Evidence collected during the shift. Entries can link to one another and are
## surfaced in the evidence board overlay and in ending conditions.

signal evidence_collected(entry: Dictionary)
signal evidence_refreshed

const EVIDENCE_PATH := "res://data/evidence/evidence.json"

var _entries: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _conclusions: Array[Dictionary] = []
var _conclusion_by_id: Dictionary = {}


func _ready() -> void:
	load_evidence()


func load_evidence() -> bool:
	_entries.clear()
	_by_id.clear()
	_conclusions.clear()
	_conclusion_by_id.clear()
	var data: Variant = DataLoader.read_json(EVIDENCE_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("EvidenceManager: cannot read evidence data")
		return false
	var raw: Variant = (data as Dictionary).get("entries", [])
	if typeof(raw) != TYPE_ARRAY:
		return false
	for entry: Variant in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = entry
		var id := str(item.get("id", ""))
		if id.is_empty():
			continue
		_entries.append(item)
		_by_id[id] = item
	var raw_conclusions: Variant = (data as Dictionary).get("conclusions", [])
	if typeof(raw_conclusions) == TYPE_ARRAY:
		for entry: Variant in raw_conclusions:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var conclusion: Dictionary = entry
			var cid := str(conclusion.get("id", ""))
			if cid.is_empty():
				continue
			_conclusions.append(conclusion)
			_conclusion_by_id[cid] = conclusion
	return not _entries.is_empty()


func collect(evidence_id: String) -> bool:
	if evidence_id.is_empty() or not _by_id.has(evidence_id):
		return false
	if GameState.evidence.has(evidence_id):
		return false
	GameState.evidence.append(evidence_id)
	var entry: Dictionary = _by_id[evidence_id]
	GameState.add_journal(
		"evidence_" + evidence_id,
		Loc.resolve(entry.get("title", ""), evidence_id),
		Loc.resolve(entry.get("body", ""), "")
	)
	evidence_collected.emit(entry)
	evidence_refreshed.emit()
	return true


func has(evidence_id: String) -> bool:
	return GameState.evidence.has(evidence_id)


func count() -> int:
	return GameState.evidence.size()


func all_entries() -> Array[Dictionary]:
	return _entries.duplicate(true)


func collected_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in _entries:
		if has(str(entry.get("id", ""))):
			out.append(entry)
	return out


func get_entry(evidence_id: String) -> Dictionary:
	return _by_id.get(evidence_id, {})


func related(evidence_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var entry: Dictionary = get_entry(evidence_id)
	var links: Variant = entry.get("links", [])
	if typeof(links) != TYPE_ARRAY:
		return out
	for link: Variant in links:
		var linked := get_entry(str(link))
		if not linked.is_empty():
			out.append(linked)
	return out


func has_all(ids: Array) -> bool:
	for id: Variant in ids:
		if not has(str(id)):
			return false
	return true


# ---------------------------------------------------------------------------
# Connections and conclusions
# ---------------------------------------------------------------------------
## Evidence is only useful once two records are read against each other. The
## board lets the player pick two collected entries and try to connect them; a
## matching authored pair unlocks a conclusion. Nothing is revealed for free and
## no conclusion is required for a chapter to finish.

func conclusions() -> Array[Dictionary]:
	return _conclusions.duplicate(true)


func get_conclusion(conclusion_id: String) -> Dictionary:
	return _conclusion_by_id.get(conclusion_id, {})


func conclusion_for(a: String, b: String) -> Dictionary:
	for conclusion: Dictionary in _conclusions:
		var requires: Variant = conclusion.get("requires", [])
		if typeof(requires) != TYPE_ARRAY or (requires as Array).size() < 2:
			continue
		var first := str((requires as Array)[0])
		var second := str((requires as Array)[1])
		if (first == a and second == b) or (first == b and second == a):
			return conclusion
	return {}


func is_concluded(conclusion_id: String) -> bool:
	return GameState.has_flag(_conclusion_flag(conclusion_id))


func _conclusion_flag(conclusion_id: String) -> String:
	return "conclusion_" + conclusion_id


## Try to link two collected entries. Returns the conclusion that was unlocked,
## an empty dictionary when the pair is a dead end, or {"error": ...} when the
## player is asking for something they have not collected.
func try_connect(a: String, b: String) -> Dictionary:
	if not has(a) or not has(b):
		return {"error": "uncollected"}
	if a == b:
		return {"error": "same"}
	var conclusion := conclusion_for(a, b)
	if conclusion.is_empty():
		return {"error": "no_link"}
	var id := str(conclusion.get("id", ""))
	if is_concluded(id):
		return {"error": "done", "conclusion": conclusion}
	GameState.set_flag(_conclusion_flag(id), true)
	var flag := str(conclusion.get("flag", ""))
	if not flag.is_empty():
		GameState.set_flag(flag, true)
	GameState.change_sanity(float(conclusion.get("sanity", 0.0)))
	GameState.add_journal(
		"conclusion_" + id,
		Loc.resolve(conclusion.get("title", ""), id),
		Loc.resolve(conclusion.get("body", ""), "")
	)
	PsychologicalSystem.anchor(10.0)
	evidence_refreshed.emit()
	return {"conclusion": conclusion, "unlocked": true}


func collected_conclusions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for conclusion: Dictionary in _conclusions:
		if is_concluded(str(conclusion.get("id", ""))):
			out.append(conclusion)
	return out


func categories() -> Array[String]:
	var out: Array[String] = []
	for entry: Dictionary in _entries:
		var category := str(entry.get("category", ""))
		if category.is_empty():
			category = "record"
		if not out.has(category):
			out.append(category)
	return out
