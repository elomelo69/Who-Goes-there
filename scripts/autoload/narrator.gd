extends Node
## Narrator controller.
##
## Plays the anthology's storyteller: an offline audio line with a synchronised
## subtitle, or — when no recording exists for the requested language — the
## subtitle alone for a reading-length interval. It never blocks exploration and
## it never invents a voice that was not produced.
##
## Responsibilities kept here so every episode behaves the same:
##   queue + priority, cancellation on scene change, pause/resume, skip, replay,
##   volume, subtitle synchronisation, ambience ducking, missing-file fallback,
##   save/restore of the last line, duplicate-playback prevention.

signal line_started(line_id: String, text: String, language: String)
signal line_finished(line_id: String)
signal queue_changed(pending: int)
signal ducking_changed(ducked: bool)

const NARRATION_DIR := "res://data/lokkotha/stories/"
const PREVIEW_LINE := "shk_n_open"
const BUS := "Narration"
const DUCK_DB := -9.0
const MIN_READ_SECONDS := 2.2
const CHARS_PER_SECOND := 14.0

var _lines: Dictionary = {}
var _episode_id: String = ""
var _queue: Array[Dictionary] = []
var _current: Dictionary = {}
var _player: AudioStreamPlayer
var _preview_player: AudioStreamPlayer
var _timer: Timer
var _duck_tween: Tween
var _ambience_db: float = 0.0
var _music_db: float = 0.0
var _ducked_buses: Array[String] = ["Ambience", "Music"]
var _paused: bool = false
var _last_line_id: String = ""
var _stats := {"played": 0, "text_only": 0, "missing_audio": 0}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus()
	_player = AudioStreamPlayer.new()
	_player.name = "NarrationPlayer"
	_player.bus = BUS
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_player)
	_player.finished.connect(_on_audio_finished)
	_preview_player = AudioStreamPlayer.new()
	_preview_player.name = "NarrationPreviewPlayer"
	_preview_player.bus = BUS
	_preview_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_preview_player)
	_preview_player.finished.connect(_on_preview_finished)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_timer)
	_timer.timeout.connect(_finish_current)
	apply_volume()
	Settings.changed.connect(_on_setting_changed)


func _ensure_bus() -> void:
	if AudioServer.get_bus_index(BUS) != -1:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, BUS)
	AudioServer.set_bus_send(index, "Master")


func apply_volume() -> void:
	var index := AudioServer.get_bus_index(BUS)
	if index == -1:
		return
	var linear := clampf(float(Settings.get_value("narration_volume")), 0.0, 1.0)
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))


func _on_setting_changed(key: String, _value: Variant) -> void:
	if key == "narration_volume":
		apply_volume()


# ---------------------------------------------------------------------------
# Loading
# ---------------------------------------------------------------------------

func load_episode(episode_id: String) -> bool:
	_lines.clear()
	_episode_id = episode_id
	var path := NARRATION_DIR + episode_id + "/narration.json"
	if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
		push_warning("Narrator: no narration script for '%s'" % episode_id)
		return false
	var data: Variant = DataLoader.read_json(path)
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var raw: Variant = (data as Dictionary).get("lines", {})
	if typeof(raw) == TYPE_DICTIONARY:
		_lines = raw
	return not _lines.is_empty()


func has_line(line_id: String) -> bool:
	return _lines.has(line_id)


func line_count() -> int:
	return _lines.size()


func episode_id() -> String:
	return _episode_id


## True when a real recording exists for the language. Used by QA and by the
## collection screen so an unvoiced episode is never advertised as narrated.
func has_voice(language: String, episode_id: String = "") -> bool:
	var id := episode_id if not episode_id.is_empty() else _episode_id
	for line_id: String in _lines:
		var entry: Dictionary = _lines[line_id]
		var audio: Dictionary = entry.get("audio", {})
		if audio.has(language) and not str(audio[language]).is_empty():
			return true
	if not id.is_empty():
		return false
	return false


func voice_coverage(language: String) -> Dictionary:
	var with_voice := 0
	for line_id: String in _lines:
		var entry: Dictionary = _lines[line_id]
		var audio: Dictionary = entry.get("audio", {})
		if audio.has(language) and not str(audio[language]).is_empty():
			with_voice += 1
	var total := _lines.size()
	return {"voiced": with_voice, "total": total}


func stats() -> Dictionary:
	return _stats.duplicate(true)


# ---------------------------------------------------------------------------
# Queue
# ---------------------------------------------------------------------------

func say(line_id: String, priority: int = 0) -> void:
	if line_id.is_empty():
		return
	# A scene may speak before its controller has loaded the episode; recover
	# from the active chapter rather than dropping the line.
	if _lines.is_empty():
		var chapter := str(GameState.chapter_id)
		if not chapter.is_empty():
			load_episode(chapter)
	if not _lines.has(line_id):
		push_warning("Narrator: unknown line '%s'" % line_id)
		return
	if str(_current.get("id", "")) == line_id:
		return
	for entry: Dictionary in _queue:
		if str(entry.get("id", "")) == line_id:
			return
	var raw: Dictionary = _lines[line_id]
	_enqueue({
		"id": line_id,
		"text": raw.get("text", {}),
		"audio": raw.get("audio", {}),
		"priority": priority if priority != 0 else int(raw.get("priority", 0)),
		"speaker": str(raw.get("speaker", "")),
	})


## Ad-hoc narration that has no script entry (a generated subtitle).
func say_text(text: String, priority: int = 0) -> void:
	if text.strip_edges().is_empty():
		return
	_enqueue({"id": "", "text": {"bn": text, "en": text}, "audio": {}, "priority": priority, "speaker": ""})


func _enqueue(entry: Dictionary) -> void:
	var at := _queue.size()
	for i in _queue.size():
		if int(_queue[i].get("priority", 0)) < int(entry.get("priority", 0)):
			at = i
			break
	_queue.insert(at, entry)
	queue_changed.emit(_queue.size())
	if _current.is_empty():
		_start_next()


func _start_next() -> void:
	while not _queue.is_empty() and _current.is_empty():
		var next: Dictionary = _queue.pop_front()
		queue_changed.emit(_queue.size())
		_play(next)


func _play(entry: Dictionary) -> void:
	_current = entry
	_paused = false
	_last_line_id = str(entry.get("id", ""))
	var language := str(Settings.get_value("narration_language"))
	var subtitle_language := str(Settings.get_value("subtitle_language"))
	var text := _resolve(entry.get("text", {}), subtitle_language)
	var audio_path := _audio_for(entry.get("audio", {}), language)
	var autoplay := bool(Settings.get_value("narration_autoplay"))
	if audio_path.is_empty():
		_stats["missing_audio"] = int(_stats["missing_audio"]) + 1
		_stats["text_only"] = int(_stats["text_only"]) + 1
	if not audio_path.is_empty() and autoplay:
		_player.stream = load(audio_path)
		_player.play()
		_duck(true)
		_stats["played"] = int(_stats["played"]) + 1
	else:
		# Text-only fallback keeps the same subtitle timing contract.
		_timer.start(_reading_time(text))
	line_started.emit(str(entry.get("id", "")), text, subtitle_language)


func _audio_for(audio: Dictionary, language: String) -> String:
	if audio.is_empty():
		return ""
	var candidates: Array[String] = [language, "bn" if language == "en" else "en"]
	for code: String in candidates:
		var path := str(audio.get(code, ""))
		if not path.is_empty() and ResourceLoader.exists(path):
			return path
	return ""


func _resolve(value: Variant, language: String) -> String:
	if typeof(value) == TYPE_STRING:
		return value
	if typeof(value) == TYPE_DICTIONARY:
		var dict: Dictionary = value
		if dict.has(language) and not str(dict[language]).is_empty():
			return str(dict[language])
		if dict.has("bn"):
			return str(dict["bn"])
		if dict.has("en"):
			return str(dict["en"])
	return ""


func _reading_time(text: String) -> float:
	return maxf(MIN_READ_SECONDS, float(text.length()) / CHARS_PER_SECOND)


func _on_audio_finished() -> void:
	if _current.is_empty():
		return
	_finish_current()


func _finish_current() -> void:
	if _current.is_empty():
		return
	var finished_id := str(_current.get("id", ""))
	_current = {}
	_timer.stop()
	_player.stop()
	_player.stream = null
	_duck(false)
	line_finished.emit(finished_id)
	_start_next()


# ---------------------------------------------------------------------------
# Playback control
# ---------------------------------------------------------------------------

func skip() -> void:
	if _current.is_empty():
		return
	_finish_current()


func replay_last() -> void:
	if _last_line_id.is_empty() or not _lines.has(_last_line_id):
		return
	cancel()
	say(_last_line_id, 100)


func cancel() -> void:
	_queue.clear()
	queue_changed.emit(0)
	if not _current.is_empty():
		_current = {}
		_timer.stop()
		_player.stop()
		_player.stream = null
		_duck(false)


## Scene changes must not leave a previous episode's voice playing.
func cancel_for_scene() -> void:
	cancel()


func pause() -> void:
	if _current.is_empty() or _paused:
		return
	_paused = true
	_timer.paused = true
	if _player.playing:
		_player.stream_paused = true


func resume() -> void:
	if not _paused:
		return
	_paused = false
	_timer.paused = false
	if _player.stream_paused:
		_player.stream_paused = false


func is_playing() -> bool:
	return not _current.is_empty()


func current_text() -> String:
	if _current.is_empty():
		return ""
	return _resolve(_current.get("text", {}), str(Settings.get_value("subtitle_language")))


# ---------------------------------------------------------------------------
# Ducking
# ---------------------------------------------------------------------------

func _duck(on: bool) -> void:
	if _duck_tween and _duck_tween.is_valid():
		_duck_tween.kill()
	var tween: Tween = null
	for bus_name: String in _ducked_buses:
		var index := AudioServer.get_bus_index(bus_name)
		if index == -1:
			continue
		var current := AudioServer.get_bus_volume_db(index)
		if on:
			if bus_name == "Ambience":
				_ambience_db = current
			else:
				_music_db = current
		var base := _ambience_db if bus_name == "Ambience" else _music_db
		if not on and absf(current - base) < 0.01:
			continue
		if tween == null:
			tween = create_tween()
			tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var target := base + DUCK_DB if on else base
		tween.tween_method(func(value: float) -> void: AudioServer.set_bus_volume_db(index, value), current, target, 0.45)
	if tween == null:
		ducking_changed.emit(on)
		return
	_duck_tween = tween
	ducking_changed.emit(on)


# ---------------------------------------------------------------------------
# Save / restore
# ---------------------------------------------------------------------------

func snapshot() -> Dictionary:
	return {
		"episode": _episode_id,
		"last_line": _last_line_id,
		"played": int(_stats["played"]),
		"text_only": int(_stats["text_only"]),
	}


func restore(state: Variant) -> void:
	if typeof(state) != TYPE_DICTIONARY:
		return
	var data: Dictionary = state
	var episode := str(data.get("episode", ""))
	if not episode.is_empty() and episode != _episode_id:
		load_episode(episode)
	_last_line_id = str(data.get("last_line", ""))
	_stats["played"] = int(data.get("played", 0))
	_stats["text_only"] = int(data.get("text_only", 0))


func preview_available(language: String = "") -> bool:
	var lang := language if not language.is_empty() else str(Settings.get_value("narration_language"))
	if _lines.is_empty():
		load_episode(_episode_id if not _episode_id.is_empty() else "folk_01")
	var entry: Variant = _lines.get(PREVIEW_LINE, {})
	if typeof(entry) != TYPE_DICTIONARY:
		return false
	var audio: Dictionary = (entry as Dictionary).get("audio", {})
	var path := str(audio.get(lang, ""))
	return not path.is_empty() and ResourceLoader.exists(path)


func play_preview(language: String = "") -> bool:
	var lang := language if not language.is_empty() else str(Settings.get_value("narration_language"))
	if not preview_available(lang):
		return false
	stop_preview()
	if _lines.is_empty():
		load_episode(_episode_id if not _episode_id.is_empty() else "folk_01")
	var entry: Variant = _lines.get(PREVIEW_LINE, {})
	if typeof(entry) != TYPE_DICTIONARY:
		return false
	var path := _audio_for((entry as Dictionary).get("audio", {}), lang)
	if path.is_empty():
		return false
	_preview_player.stream = load(path)
	_preview_player.play()
	_duck(true)
	return true


func replay_preview(language: String = "") -> bool:
	stop_preview()
	return play_preview(language)


func stop_preview() -> void:
	if _preview_player == null or not is_instance_valid(_preview_player):
		return
	_preview_player.stop()
	_preview_player.stream = null
	_duck(false)


func is_previewing() -> bool:
	return _preview_player != null and is_instance_valid(_preview_player) and _preview_player.playing


func _on_preview_finished() -> void:
	if _preview_player:
		_preview_player.stream = null
	_duck(false)


func shutdown() -> void:
	cancel()
	stop_preview()
	if is_instance_valid(_player):
		_player.stop()
		_player.stream = null
	if is_instance_valid(_timer):
		_timer.stop()
	if _duck_tween and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()
