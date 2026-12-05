extends Node
## Lok Kotha save system.
##
## Saves are checksummed JSON envelopes in a Lok Kotha-only user directory, so a
## discontinued WHO GOES THERE? save can never be mistaken for this game's
## progress. The profile remembers endings and bookmarks across playthroughs.

signal game_saved(path: String)
signal game_loaded(path: String)
signal save_failed(reason: String)

const SAVE_ROOT := "user://lok_kotha"
const SAVE_DIR := "user://lok_kotha/saves"
const SLOT_PATH := "user://lok_kotha/saves/tale_01.json"
const AUTO_PATH := "user://lok_kotha/saves/autosave.json"
const PROFILE_PATH := "user://lok_kotha/profile.json"
## A fresh namespace and schema: there is no migration from the old campaign.
const SAVE_VERSION := 1
const SAVE_SCHEMA := 3


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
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
	if int(env.get("version", -1)) != SAVE_VERSION:
		return {"exists": false}
	return {
		"exists": true,
		"chapter": str(env.get("chapter_title", "")),
		"room": str(env.get("room_name", "")),
		"timestamp": str(env.get("created", "")),
		"checkpoint": bool(env.get("checkpoint", false)),
		"path": target,
	}


# ---------------------------------------------------------------------------
# Save
# ---------------------------------------------------------------------------

func save_game(path: String = SLOT_PATH, checkpoint: bool = false) -> bool:
	var state := GameState.serialize()
	var payload := JSON.stringify(state, "", true, true)
	var envelope := {
		"game": "lok_kotha",
		"version": SAVE_VERSION,
		"schema": SAVE_SCHEMA,
		"created": Time.get_datetime_string_from_system(),
		"checkpoint": checkpoint,
		"chapter": GameState.chapter_id,
		"chapter_title": Narrative.get_chapter_title(GameState.chapter_id),
		"node": GameState.node_id,
		"room_name": Loc.t("room." + GameState.room_id) if Loc.has_key("room." + GameState.room_id) else GameState.room_id,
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
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		_fail("cannot commit save (%d)" % err)
		return false
	_save_profile()
	game_saved.emit(path)
	return true


func checkpoint() -> void:
	if GameState.autosave_enabled:
		save_game(AUTO_PATH, true)


# ---------------------------------------------------------------------------
# Load
# ---------------------------------------------------------------------------

func load_game(path: String = "") -> bool:
	var target := path if not path.is_empty() else latest_save_path()
	if target.is_empty() or not FileAccess.file_exists(target):
		_fail("no Lok Kotha save file")
		return false
	var envelope: Variant = DataLoader.read_json(target)
	if typeof(envelope) != TYPE_DICTIONARY:
		_fail("save is not a JSON object")
		return false
	var env: Dictionary = envelope
	if str(env.get("game", "")) != "lok_kotha":
		_fail("save belongs to another game")
		return false
	if int(env.get("version", -1)) != SAVE_VERSION:
		_fail("save version does not match this build")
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
	GameState.deserialize(parsed)
	game_loaded.emit(target)
	return true


func delete_slot(path: String = SLOT_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func delete_all() -> void:
	for path in [SLOT_PATH, AUTO_PATH]:
		delete_slot(path)


# ---------------------------------------------------------------------------
# Profile
# ---------------------------------------------------------------------------

func load_profile() -> void:
	if not FileAccess.file_exists(PROFILE_PATH):
		return
	var data: Variant = DataLoader.read_json(PROFILE_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		return
	var profile: Dictionary = data
	if str(profile.get("game", "")) != "lok_kotha":
		return
	for ending_id: Variant in profile.get("endings", []):
		GameState.unlock_ending(str(ending_id))
	var marks: Variant = profile.get("bookmarks", {})
	if typeof(marks) == TYPE_DICTIONARY:
		GameState.bookmarks = (marks as Dictionary).duplicate(true)


func persist_profile() -> void:
	_save_profile()


func _save_profile() -> void:
	var profile := {
		"game": "lok_kotha",
		"version": SAVE_VERSION,
		"endings": GameState.endings.duplicate(),
		"bookmarks": GameState.bookmarks.duplicate(),
	}
	DirAccess.make_dir_recursive_absolute(SAVE_ROOT)
	var file := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(profile, "\t", true))
	file.close()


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
