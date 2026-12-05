extends Node
## Save system.
##
## Saves are JSON envelopes written atomically to user://saves/. The payload is
## stored as a string next to a SHA-256 checksum, so a corrupted or hand-edited
## save is rejected instead of crashing the game. An autosave slot is written at
## narrative checkpoints. A small profile file remembers unlocked chapters and
## endings across playthroughs.

signal game_saved(path: String)
signal game_loaded(path: String)
signal save_failed(reason: String)

const SAVE_DIR := "user://saves"
const SLOT_PATH := "user://saves/slot_1.json"
const AUTO_PATH := "user://saves/autosave.json"
const PROFILE_PATH := "user://saves/profile.json"
const SAVE_VERSION := 2


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	GameState.chapter_unlocked.connect(_on_chapter_unlocked)
	GameState.ending_unlocked.connect(_on_ending_unlocked)


# ---------------------------------------------------------------------------
# Queries
# ---------------------------------------------------------------------------

func has_save() -> bool:
	return FileAccess.file_exists(SLOT_PATH) or FileAccess.file_exists(AUTO_PATH)


func latest_save_path() -> String:
	var slot_time := _file_modified(SLOT_PATH)
	var auto_time := _file_modified(AUTO_PATH)
	if auto_time > slot_time:
		return AUTO_PATH
	return SLOT_PATH if slot_time > 0.0 else ""


func get_save_summary(path: String = "") -> Dictionary:
	var target := path if not path.is_empty() else latest_save_path()
	if target.is_empty() or not FileAccess.file_exists(target):
		return {"exists": false}
	var envelope: Variant = DataLoader.read_json(target)
	if typeof(envelope) != TYPE_DICTIONARY:
		return {"exists": false}
	var env: Dictionary = envelope
	return {
		"exists": true,
		"chapter": str(env.get("chapter_title", "")),
		"room": str(env.get("room_name", "")),
		"timestamp": str(env.get("created", "")),
		"checkpoint": bool(env.get("checkpoint", false)),
		"sanity": float(env.get("sanity", 100.0)),
		"path": target,
	}


# ---------------------------------------------------------------------------
# Save
# ---------------------------------------------------------------------------

func save_game(path: String = SLOT_PATH, checkpoint: bool = false) -> bool:
	var state := GameState.serialize()
	var payload := JSON.stringify(state, "", true, true)
	var envelope := {
		"version": SAVE_VERSION,
		"created": Time.get_datetime_string_from_system(),
		"checkpoint": checkpoint,
		"chapter": GameState.chapter_id,
		"chapter_title": Narrative.get_chapter_title(GameState.chapter_id),
		"node": GameState.node_id,
		"room_name": Loc.t("room." + GameState.room_id) if Loc.has_key("room." + GameState.room_id) else GameState.room_id,
		"sanity": GameState.sanity,
		"checksum": payload.sha256_text(),
		"payload": payload,
	}
	var text := JSON.stringify(envelope, "\t", true)
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		_fail("cannot open %s (%d)" % [tmp, FileAccess.get_open_error()])
		return false
	file.store_string(text)
	file.flush()
	file.close()
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		_fail("cannot commit save (%d)" % err)
		return false
	_save_profile()
	game_saved.emit(path)
	return true


func checkpoint() -> void:
	if not GameState.autosave_enabled:
		return
	save_game(AUTO_PATH, true)


# ---------------------------------------------------------------------------
# Load
# ---------------------------------------------------------------------------

func load_game(path: String = SLOT_PATH) -> bool:
	var target := path
	if target.is_empty():
		target = latest_save_path()
	if target.is_empty() or not FileAccess.file_exists(target):
		_fail("no save file")
		return false
	var envelope: Variant = DataLoader.read_json(target)
	if typeof(envelope) != TYPE_DICTIONARY:
		_fail("save is not a JSON object")
		return false
	var env: Dictionary = envelope
	if int(env.get("version", -1)) > SAVE_VERSION:
		_fail("save version is newer than this build")
		return false
	var payload := str(env.get("payload", ""))
	var checksum := str(env.get("checksum", ""))
	if payload.is_empty() or checksum != payload.sha256_text():
		_fail("save checksum mismatch (file corrupted or edited)")
		return false
	var parsed: Variant = JSON.parse_string(payload)
	if typeof(parsed) != TYPE_DICTIONARY:
		_fail("save payload is invalid")
		return false
	var state: Dictionary = _migrate(parsed, int(env.get("version", 1)))
	GameState.deserialize(state)
	game_loaded.emit(target)
	return true


# Version 2 only adds state containers that older payloads never wrote. Missing
# containers deserialize as empty dictionaries, so older saves keep playing; the
# migration is what makes that guarantee explicit and testable.
func _migrate(state: Dictionary, from_version: int) -> Dictionary:
	var migrated := state.duplicate(true)
	if from_version < 2:
		for key: String in ["flags", "puzzle_state", "electrical_state", "sequence_state", "mimic_state", "environment_state"]:
			if not (migrated.get(key) is Dictionary):
				migrated[key] = {}
		migrated["save_schema"] = 2
	return migrated


func delete_slot(path: String = SLOT_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func delete_all() -> void:
	for path in [SLOT_PATH, AUTO_PATH]:
		delete_slot(path)


# ---------------------------------------------------------------------------
# Profile (unlocks across playthroughs)
# ---------------------------------------------------------------------------

func load_profile() -> void:
	if not FileAccess.file_exists(PROFILE_PATH):
		return
	var data: Variant = DataLoader.read_json(PROFILE_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		return
	var profile: Dictionary = data
	for chapter_id: Variant in profile.get("unlocked_chapters", []):
		GameState.unlock_chapter(str(chapter_id))
	for ending_id: Variant in profile.get("endings", []):
		GameState.unlock_ending(str(ending_id))
	var marks: Variant = profile.get("bookmarks", {})
	if typeof(marks) == TYPE_DICTIONARY:
		GameState.bookmarks = (marks as Dictionary).duplicate(true)


func persist_profile() -> void:
	_save_profile()


func _save_profile() -> void:
	var profile := {
		"unlocked_chapters": GameState.unlocked_chapters.duplicate(),
		"endings": GameState.endings.duplicate(),
		"bookmarks": GameState.bookmarks.duplicate(),
	}
	var file := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(profile, "\t", true))
	file.close()


func _on_chapter_unlocked(_chapter_id: String) -> void:
	_save_profile()


func _on_ending_unlocked(_ending_id: String) -> void:
	_save_profile()


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _file_modified(path: String) -> float:
	if not FileAccess.file_exists(path):
		return 0.0
	return FileAccess.get_modified_time(path)


func _fail(reason: String) -> void:
	push_warning("SaveManager: " + reason)
	save_failed.emit(reason)
