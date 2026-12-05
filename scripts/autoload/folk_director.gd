extends Node
## Phase R3 signature director for the anthology.
##
## One authored brain owns the four reactive layers of a folk chapter:
##   * context narration rules (hesitation, repeats, revisits, warnings),
##   * a tension ladder that grades light and tint,
##   * deterministic room variants (a figure, a glow, changed fog),
##   * directional presence cues with a text equivalent.
##
## Everything is offline, data-driven and inspectable by QA. It never writes a
## puzzle answer into a line: the authored rules react to what the player has
## already found.

signal event_fired(rule_id: String, line_id: String)
signal tension_changed(state: String, config: Dictionary)
signal variant_changed(room_id: String, variant: Dictionary)
signal presence_cued(cue_id: String, caption: String, side: int)
signal silence_started(seconds: float)

const FOLK_PATH := "res://data/lokkotha/stories/folk_01/presence.json"
const EVENTS_PATH := "res://data/lokkotha/stories/folk_01/events.json"
const VARIANTS_PATH := "res://data/lokkotha/stories/folk_01/variants.json"
const MEMORIES_PATH := "res://data/lokkotha/stories/folk_01/memories.json"
const LISTEN_PATH := "res://data/lokkotha/stories/folk_01/listen.json"
const CLUE_FLAGS := ["shk_clue_foot", "shk_clue_arm", "shk_clue_mirror", "shk_listened", "shk_memory_photo"]

var _presence: Dictionary = {}
var _cues: Array = []
var _tension: Array = []
var _variants: Dictionary = {}
var _events: Array = []
var _memories: Dictionary = {}
var _listen: Dictionary = {}
var _episode: String = ""
var _room: String = ""
var _idle: float = 0.0
var _clock: float = 0.0
var _tick_accum: float = 0.0
var _silence_until: float = 0.0
var _last_rule: String = ""
var _last_line: String = ""
var _last_cue: Dictionary = {}
var _players: Array[AudioStreamPlayer2D] = []
var _configured: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not GameState.flag_changed.is_connected(_on_flag_changed):
		GameState.flag_changed.connect(_on_flag_changed)


func _on_flag_changed(key: String, value: Variant) -> void:
	if _episode.is_empty():
		return
	notify("flag", {"flag": key, "value": value})
	_update_tension()


# ---------------------------------------------------------------------------
# Loading and state
# ---------------------------------------------------------------------------

func configure(episode_id: String) -> bool:
	var folk: Variant = DataLoader.read_json(FOLK_PATH)
	var events: Variant = DataLoader.read_json(EVENTS_PATH)
	var variants: Variant = DataLoader.read_json(VARIANTS_PATH)
	if typeof(folk) != TYPE_DICTIONARY or typeof(events) != TYPE_DICTIONARY or typeof(variants) != TYPE_DICTIONARY:
		push_error("FolkDirector: signature data missing")
		return false
	_episode = episode_id
	var folk_dict: Dictionary = folk
	_presence = folk_dict.get("presence", {})
	_cues = folk_dict.get("cues", [])
	_tension = folk_dict.get("tension", [])
	_events = (events as Dictionary).get("events", [])
	_variants = (variants as Dictionary).get("rooms", {})
	var memories: Variant = DataLoader.read_json(MEMORIES_PATH)
	_memories = (memories as Dictionary).get("memories", {}) if typeof(memories) == TYPE_DICTIONARY else {}
	var listen: Variant = DataLoader.read_json(LISTEN_PATH)
	_listen = listen if typeof(listen) == TYPE_DICTIONARY else {}
	_configured = true
	_idle = 0.0
	_tick_accum = 0.0
	_silence_until = 0.0
	_ensure_state()
	_update_tension(true)
	return not _presence.is_empty() and not _events.is_empty()


func is_configured() -> bool:
	return _configured


func episode_id() -> String:
	return _episode


func _default_state() -> Dictionary:
	return {
		"seen_events": [],
		"seen_cues": [],
		"cooldowns": {},
		"room_entries": {},
		"hotspot_counts": {},
		"tension": "calm",
		"variants": {},
		"clock": 0.0,
	}


func _ensure_state() -> void:
	if not (GameState.folk_state is Dictionary) or GameState.folk_state.is_empty():
		GameState.folk_state = _default_state()
	var state: Dictionary = GameState.folk_state
	for key: String in _default_state():
		if not state.has(key):
			state[key] = _default_state()[key]


func reset() -> void:
	GameState.folk_state = _default_state()
	_room = ""
	_idle = 0.0
	_clock = 0.0
	_last_rule = ""
	_last_line = ""
	_last_cue = {}
	Narrator.cancel()


func room_id() -> String:
	return _room


func clock() -> float:
	return _clock


func current_tension() -> String:
	return str(GameState.folk_state.get("tension", "calm"))


func tension_config() -> Dictionary:
	for entry: Variant in _tension:
		if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("id", "")) == current_tension():
			return (entry as Dictionary).duplicate(true)
	return {}


func memory_ids() -> Array[String]:
	var out: Array[String] = []
	for key: String in _memories:
		out.append(key)
	return out


func get_memory(memory_id: String) -> Dictionary:
	var value: Variant = _memories.get(memory_id, {})
	return (value as Dictionary).duplicate(true) if typeof(value) == TYPE_DICTIONARY else {}


func listen_data() -> Dictionary:
	return _listen.duplicate(true)


# ---------------------------------------------------------------------------
# Room entry, variants, presence
# ---------------------------------------------------------------------------

func enter_room(room_id_value: String) -> void:
	if not _configured or room_id_value.is_empty():
		return
	_room = room_id_value
	_idle = 0.0
	_ensure_state()
	var entries: Dictionary = GameState.folk_state["room_entries"]
	entries[room_id_value] = int(entries.get(room_id_value, 0)) + 1
	GameState.folk_state["room_entries"] = entries
	var variant := variant_for(room_id_value, int(entries[room_id_value]))
	GameState.folk_state["variants"][room_id_value] = str(variant.get("id", ""))
	variant_changed.emit(room_id_value, variant)
	notify("room_entered", {"room": room_id_value, "visits": int(entries[room_id_value])})
	_try_presence(room_id_value)


func variant_for(room_id_value: String, visit: int) -> Dictionary:
	var raw: Variant = _variants.get(room_id_value, [])
	if typeof(raw) != TYPE_ARRAY or (raw as Array).is_empty():
		return {"id": "quiet"}
	var options: Array = raw
	if visit <= 1 or options.size() == 1:
		return (options[0] as Dictionary).duplicate(true)
	var seed_value := GameState.run_seed if GameState.run_seed != 0 else 7717
	var fingerprint := ("%s|%s|%d|%s" % [str(seed_value), room_id_value, visit, _flag_fingerprint()]).hash()
	var index := 1 + posmod(fingerprint, options.size() - 1)
	return (options[index] as Dictionary).duplicate(true)


func _flag_fingerprint() -> String:
	var keys: Array = GameState.flags.keys()
	keys.sort()
	var parts: Array[String] = []
	for key: Variant in keys:
		if bool(GameState.flags[key]):
			parts.append(str(key))
	return ",".join(parts)


func _try_presence(room_id_value: String) -> void:
	if _is_silenced():
		return
	for entry: Variant in _cues:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var cue: Dictionary = entry
		var rooms: Variant = cue.get("rooms", [])
		if typeof(rooms) != TYPE_ARRAY or not (rooms as Array).has(room_id_value):
			continue
		if not _cue_conditions_ok(cue):
			continue
		if bool(cue.get("once", false)) and (GameState.folk_state["seen_cues"] as Array).has(str(cue.get("id", ""))):
			continue
		var cue_id := str(cue.get("cue", ""))
		if not play_cue(cue_id):
			continue
		(GameState.folk_state["seen_cues"] as Array).append(str(cue.get("id", "")))
		GameState.folk_state["cooldowns"][str(cue.get("id", ""))] = _now()
		return


func _cue_conditions_ok(cue: Dictionary) -> bool:
	for key: Variant in cue.get("flags_all", []):
		if not GameState.has_flag(str(key)):
			return false
	for key: Variant in cue.get("flags_none", []):
		if GameState.has_flag(str(key)):
			return false
	var cooldown := float(cue.get("cooldown", 0.0))
	var cue_key := str(cue.get("id", ""))
	var last := float((GameState.folk_state.get("cooldowns", {}) as Dictionary).get(cue_key, -100000.0))
	return cooldown <= 0.0 or _now() - last >= cooldown


## Play one authored cue. `force` bypasses cooldown for the listening trial.
func play_cue(cue_id: String, force: bool = false) -> bool:
	if cue_id.is_empty() or not (_presence.get(cue_id) is Dictionary):
		return false
	var cue: Dictionary = _presence[cue_id]
	_last_cue = cue.duplicate(true)
	var side := int(cue.get("side", 0))
	var caption := Loc.t(str(cue.get("caption_key", "")))
	var stream_path := str(cue.get("sound", ""))
	var volume := float(cue.get("volume_db", -14.0))
	if bool(Settings.get_value("reduce_startle")):
		volume = minf(volume + 8.0, -6.0)
	if ResourceLoader.exists(stream_path):
		var player := _player_for(side)
		player.stream = load(stream_path)
		player.volume_db = volume
		player.play()
	if bool(Settings.get_value("presence_captions")):
		presence_cued.emit(cue_id, caption, side)
	else:
		presence_cued.emit(cue_id, "", side)
	return true


func _player_for(side: int) -> AudioStreamPlayer2D:
	if _players.is_empty():
		for i in 3:
			var player := AudioStreamPlayer2D.new()
			player.name = "Presence%d" % i
			player.bus = "Paranormal SFX"
			player.max_distance = 12000.0
			player.attenuation = 0.0
			player.panning_strength = 1.0
			add_child(player)
			_players.append(player)
	var index := 0 if side < 0 else (1 if side > 0 else 2)
	var chosen := _players[index]
	chosen.position = Vector2(-720.0 if side < 0 else (720.0 if side > 0 else 0.0), 0.0)
	return chosen


func last_presence() -> Dictionary:
	return _last_cue.duplicate(true)


func _is_silenced() -> bool:
	return _clock < _silence_until


func is_silenced() -> bool:
	return _is_silenced()


# ---------------------------------------------------------------------------
# Tension
# ---------------------------------------------------------------------------

func _update_tension(force: bool = false) -> void:
	if _tension.is_empty():
		return
	var clues := 0
	for flag_key: String in CLUE_FLAGS:
		if GameState.has_flag(flag_key):
			clues += 1
	var chosen: Dictionary = _tension[0]
	for entry: Variant in _tension:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var rule: Dictionary = entry
		if clues < int(rule.get("clues_min", 0)):
			continue
		var ok := true
		for flag_key: Variant in rule.get("flags_all", []):
			if not GameState.has_flag(str(flag_key)):
				ok = false
				break
		if ok:
			chosen = rule
	var previous := current_tension()
	GameState.folk_state["tension"] = str(chosen.get("id", "calm"))
	if force or previous != str(chosen.get("id", "calm")):
		tension_changed.emit(str(chosen.get("id", "calm")), chosen.duplicate(true))


# ---------------------------------------------------------------------------
# Context narration
# ---------------------------------------------------------------------------

func observe_node(node_id: String) -> void:
	if node_id.is_empty():
		return
	notify("node_entered", {"node": node_id})
	if node_id == "shk_wife":
		notify("confrontation", {})
	if node_id == "shk_test":
		notify("test_started", {})


func notify(event: String, context: Dictionary = {}) -> void:
	if not _configured:
		return
	_ensure_state()
	if event != "tick":
		_idle = 0.0
	var best: Dictionary = {}
	var best_priority := -1000
	for entry: Variant in _events:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var rule: Dictionary = entry
		if str(rule.get("event", "")) != event:
			continue
		if bool(rule.get("once", false)) and (GameState.folk_state["seen_events"] as Array).has(str(rule.get("id", ""))):
			continue
		if not _rule_conditions_ok(rule, context):
			continue
		var priority := int(rule.get("priority", 0))
		if priority > best_priority:
			best_priority = priority
			best = rule
	if best.is_empty():
		return
	var rule_id := str(best.get("id", ""))
	var last := float((GameState.folk_state.get("cooldowns", {}) as Dictionary).get(rule_id, -100000.0))
	if _now() - last < float(best.get("cooldown", 0.0)):
		return
	(GameState.folk_state["seen_events"] as Array).append(rule_id)
	GameState.folk_state["cooldowns"][rule_id] = _now()
	_last_rule = rule_id
	if str(best.get("action", "")) == "silence":
		Narrator.cancel()
		_silence_until = _clock + float(best.get("seconds", 3.0))
		silence_started.emit(float(best.get("seconds", 3.0)))
		event_fired.emit(rule_id, "")
		_update_tension()
		return
	var line_id := str(best.get("line", ""))
	if not line_id.is_empty() and Narrator.has_line(line_id):
		_last_line = line_id
		Narrator.say(line_id, int(best.get("priority", 0)))
		event_fired.emit(rule_id, line_id)
	_update_tension()


func _rule_conditions_ok(rule: Dictionary, ctx: Dictionary) -> bool:
	if rule.has("room") and str(rule["room"]) != _room:
		return false
	if rule.has("hotspot") and str(rule["hotspot"]) != str(ctx.get("hotspot", "")):
		return false
	if rule.has("memory") and not GameState.has_flag("shk_memory_photo"):
		return false
	if rule.has("flag"):
		var key := str(rule["flag"])
		if not GameState.has_flag(key):
			return false
		if ctx.has("flag") and str(ctx["flag"]) != key:
			return false
	for key: Variant in rule.get("flags_all", []):
		if not GameState.has_flag(str(key)):
			return false
	for key: Variant in rule.get("flags_none", []):
		if GameState.has_flag(str(key)):
			return false
	var idle_min := float(rule.get("idle_min", 0.0))
	if idle_min > 0.0 and _idle < idle_min:
		return false
	var revisits_min := int(rule.get("revisits_min", 0))
	if revisits_min > 0:
		var entries := int((GameState.folk_state["room_entries"] as Dictionary).get(str(rule.get("room", _room)), 0))
		if entries < revisits_min:
			return false
	var repeats_min := int(rule.get("repeats_min", 0))
	if repeats_min > 0:
		var hotspot := str(ctx.get("hotspot", ""))
		var counts: Dictionary = GameState.folk_state["hotspot_counts"]
		if int(counts.get(hotspot, 0)) < repeats_min:
			return false
	return true


func record_inspect(hotspot_id: String) -> void:
	if hotspot_id.is_empty():
		return
	_ensure_state()
	var counts: Dictionary = GameState.folk_state["hotspot_counts"]
	counts[hotspot_id] = int(counts.get(hotspot_id, 0)) + 1
	GameState.folk_state["hotspot_counts"] = counts
	notify("inspect", {"hotspot": hotspot_id})


func notify_puzzle_solved(puzzle_id: String) -> void:
	notify("puzzle_solved", {"puzzle": puzzle_id})
	_update_tension()


func notify_memory(memory_id: String) -> void:
	notify("memory_done", {"memory": memory_id})


func notify_listen() -> void:
	notify("listen_done", {})
	_update_tension()


func finish() -> void:
	GameState.set_flag("shk_ended", true)
	_update_tension(true)


# ---------------------------------------------------------------------------
# Tick and inspectable results
# ---------------------------------------------------------------------------

func tick(delta: float) -> void:
	if not _configured or _episode.is_empty():
		return
	_ensure_state()
	_clock += delta
	_idle += delta
	_tick_accum += delta
	GameState.folk_state["clock"] = _clock
	if _tick_accum >= 1.0:
		_tick_accum = 0.0
		notify("tick", {})
		_update_tension()


func _now() -> float:
	return Time.get_unix_time_from_system()


func last_fired() -> Dictionary:
	return {"rule": _last_rule, "line": _last_line}


func clear_cooldowns() -> void:
	GameState.folk_state["cooldowns"] = {}


func snapshot() -> Dictionary:
	return GameState.folk_state.duplicate(true)


func restore(state: Variant) -> void:
	if typeof(state) == TYPE_DICTIONARY and not (state as Dictionary).is_empty():
		GameState.folk_state = (state as Dictionary).duplicate(true)
		_ensure_state()


func shutdown() -> void:
	for player: AudioStreamPlayer2D in _players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
			player.queue_free()
	_players.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()
