extends Node
## Evidence collected during the shift. Entries can link to one another and are
## surfaced in the evidence board overlay and in ending conditions.

signal evidence_collected(entry: Dictionary)
signal evidence_refreshed

const EVIDENCE_PATH := "res://data/evidence/evidence.json"

var _entries: Array[Dictionary] = []
var _by_id: Dictionary = {}


func _ready() -> void:
	load_evidence()


func load_evidence() -> bool:
	_entries.clear()
	_by_id.clear()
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
