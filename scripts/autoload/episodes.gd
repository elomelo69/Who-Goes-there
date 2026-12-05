extends Node
## Episode catalogue for লোককথা.
##
## Episodes are data, not chapters: the narrative engine still walks a chapter
## graph, while this catalogue carries the anthology metadata (titles, synopsis,
## rights status, completion state, narration languages). Draft entries are
## listed but never advertised as playable.

const CATALOG_PATH := "res://data/lokkotha/collection.json"

var _episodes: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _loaded: bool = false


func _ready() -> void:
	load_catalog()


func load_catalog() -> bool:
	_episodes.clear()
	_by_id.clear()
	_loaded = false
	var data: Variant = DataLoader.read_json(CATALOG_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Episodes: cannot read catalogue")
		return false
	var raw: Variant = (data as Dictionary).get("episodes", [])
	if typeof(raw) != TYPE_ARRAY:
		return false
	for entry: Variant in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var episode: Dictionary = entry
		var id := str(episode.get("id", ""))
		if id.is_empty():
			continue
		_episodes.append(episode)
		_by_id[id] = episode
	_loaded = true
	return true


func all() -> Array[Dictionary]:
	return _episodes.duplicate(true)


## Only episodes with status "playable" may be started or advertised as complete.
func playable() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for episode: Dictionary in _episodes:
		if str(episode.get("status", "draft")) == "playable":
			out.append(episode)
	return out


func drafts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for episode: Dictionary in _episodes:
		if str(episode.get("status", "draft")) != "playable":
			out.append(episode)
	return out


func get_episode(id: String) -> Dictionary:
	return _by_id.get(id, {})


func has_episode(id: String) -> bool:
	return _by_id.has(id)


func is_playable(id: String) -> bool:
	var episode := get_episode(id)
	return not episode.is_empty() and str(episode.get("status", "draft")) == "playable"


func count() -> int:
	return _episodes.size()


func title_key(id: String) -> String:
	var episode := get_episode(id)
	return str(episode.get("title_key", ""))


func chapter_id(id: String) -> String:
	var episode := get_episode(id)
	return str(episode.get("chapter", ""))
