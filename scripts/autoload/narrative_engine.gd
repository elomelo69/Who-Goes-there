extends Node
## Data-driven narrative engine.
##
## Chapters live in data/narrative/*.json. A chapter is a graph of nodes with a
## start node, optional room binding, text, choices, conditions and effects.
## The engine owns the graph walk; scenes only render the view it returns.
##
## Node schema (all keys optional unless noted):
##   "type": "narration" | "dialogue" | "choice" | "ending" | "auto"
##   "text": "..." | {"en": "...", "bn": "..."}       (required for most nodes)
##   "text_low": same shape, shown when composure is low
##   "speaker": "..." (literal or localization key)
##   "room": "bedroom"
##   "next": "node_id"
##   "choices": [{"text": ..., "next": ..., "requires": {..}, "effects": [..]}]
##   "effects": [{"type": "flag", ...}, ...]
##   "set": {"flag": true}
##   "sanity": -5
##   "sfx": ["knock"]
##   "ambience": "res://assets/audio/ambience/rain_loop.wav"
##   "checkpoint": true
##   "ending": {"id": "...", "title": ..., "epilogue": ..., "unlocks": ["..."]}

signal node_entered(view: Dictionary)
signal chapter_started(chapter_id: String)
signal ending_reached(ending: Dictionary)
signal conversation_closed
signal checkpoint_requested
signal room_change_requested(room_id: String)

const CHAPTERS_PATH := "res://data/narrative/chapters.json"
const LOW_SANITY := 45.0

const SFX_ALIASES := {
	"knock_single": "res://assets/audio/sfx/knock_single.wav",
	"knock": "res://assets/audio/sfx/knock_triple.wav",
	"knock_hard": "res://assets/audio/sfx/knock_five.wav",
	"footsteps": "res://assets/audio/sfx/footsteps.wav",
	"whisper": "res://assets/audio/sfx/whisper_1.wav",
	"whisper_1": "res://assets/audio/sfx/whisper_1.wav",
	"knock_three": "res://assets/audio/sfx/knock_triple.wav",
	"wind_loop": "res://assets/audio/ambience/wind_loop.wav",
	"whisper_2": "res://assets/audio/sfx/whisper_2.wav",
	"whisper_3": "res://assets/audio/sfx/whisper_3.wav",
	"thunder": "res://assets/audio/sfx/thunder_close.wav",
	"thunder_far": "res://assets/audio/sfx/thunder_far.wav",
	"door_creak": "res://assets/audio/sfx/door_creak.wav",
	"chain": "res://assets/audio/sfx/chain_rattle.wav",
	"lock": "res://assets/audio/sfx/lock_click.wav",
	"static": "res://assets/audio/sfx/tv_static.wav",
	"heartbeat": "res://assets/audio/sfx/heartbeat.wav",
	"drip": "res://assets/audio/sfx/drip.wav",
	"switch": "res://assets/audio/sfx/switch.wav",
	"stinger": "res://assets/audio/sfx/stinger.wav",
	"swell": "res://assets/audio/sfx/ending_swell.wav",
	"phone_vibrate": "res://assets/audio/sfx/phone_vibrate.wav",
	"phone_ping": "res://assets/audio/sfx/phone_ping.wav",
	"phone_dial": "res://assets/audio/sfx/phone_dial.wav",
	"lift_chime": "res://assets/audio/sfx/lift_chime.wav",
	"camera_switch": "res://assets/audio/sfx/camera_switch.wav",
	"task_chime": "res://assets/audio/sfx/task_chime.wav",
	"entity_breath": "res://assets/audio/ambience/entity_breath.wav",
	"pipe_knock": "res://assets/audio/sfx/pipe_knock.wav",
	"buzz": "res://assets/audio/ambience/fluorescent_buzz.wav",
	"breathing": "res://assets/audio/ambience/breathing.wav",
	"ventilation": "res://assets/audio/sfx/ventilation.wav",
	"wind": "res://assets/audio/ambience/wind_loop.wav",
	"wind_gust": "res://assets/audio/sfx/wind_gust.wav",
	"distant_footsteps": "res://assets/audio/sfx/distant_footsteps.wav",
	"whisper_crowd": "res://assets/audio/sfx/whisper_crowd.wav",
	"phone_interference": "res://assets/audio/sfx/phone_interference.wav",
	"page": "res://assets/audio/ui/page.wav",
	"type": "res://assets/audio/ui/type.wav",
}

var chapters: Array = []
var chapter_by_id: Dictionary = {}
var chapter_data: Dictionary = {}
var current_node_id: String = ""


func _ready() -> void:
	load_chapters()


# ---------------------------------------------------------------------------
# Chapter registry
# ---------------------------------------------------------------------------

func load_chapters() -> bool:
	chapters.clear()
	chapter_by_id.clear()
	var data: Variant = DataLoader.read_json(CHAPTERS_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var list: Variant = (data as Dictionary).get("chapters", [])
	if typeof(list) != TYPE_ARRAY:
		return false
	for entry: Variant in list:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var chapter: Dictionary = entry
		var id := str(chapter.get("id", ""))
		if id.is_empty():
			continue
		chapters.append(chapter)
		chapter_by_id[id] = chapter
	return not chapters.is_empty()


func get_chapters() -> Array:
	var out: Array = []
	for chapter: Dictionary in chapters:
		var item := chapter.duplicate(true)
		item["unlocked"] = GameState.unlocked_chapters.has(str(chapter.get("id", "")))
		out.append(item)
	return out


func get_chapter(chapter_id: String) -> Dictionary:
	return chapter_by_id.get(chapter_id, {})


func get_chapter_title(chapter_id: String, include_subtitle: bool = false) -> String:
	var chapter := get_chapter(chapter_id)
	if chapter.is_empty():
		return chapter_id
	var title := Loc.t(str(chapter.get("title_key", chapter_id)))
	if include_subtitle and chapter.has("subtitle_key"):
		return "%s — %s" % [title, Loc.t(str(chapter["subtitle_key"]))]
	return title


func load_chapter_data(chapter_id: String) -> bool:
	var chapter := get_chapter(chapter_id)
	if chapter.is_empty():
		push_error("Narrative: unknown chapter '%s'" % chapter_id)
		return false
	var path := str(chapter.get("file", ""))
	var data: Variant = DataLoader.read_json(path)
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var dict: Dictionary = data
	if typeof(dict.get("nodes")) != TYPE_DICTIONARY:
		push_error("Narrative: chapter '%s' has no nodes" % chapter_id)
		return false
	chapter_data = dict
	return true


# ---------------------------------------------------------------------------
# Flow
# ---------------------------------------------------------------------------

func start_chapter(chapter_id: String, node_override: String = "", apply_effects: bool = true) -> bool:
	if not load_chapter_data(chapter_id):
		return false
	GameState.chapter_id = chapter_id
	chapter_started.emit(chapter_id)
	if apply_effects:
		var chapter_clock := str(get_chapter(chapter_id).get("clock", ""))
		if not chapter_clock.is_empty():
			GameState.set_clock(chapter_clock)

	var start_id := node_override
	if start_id.is_empty():
		# Chapters may open on different nodes depending on the previous chapter's
		# outcome. Routes are evaluated in order; the first match wins.
		# Routes may live in the chapter file or in the chapter registry; the
		# registry keeps cross-chapter routing next to the chapter metadata.
		var routes: Variant = chapter_data.get("entry_routes", [])
		if typeof(routes) != TYPE_ARRAY or (routes as Array).is_empty():
			routes = get_chapter(chapter_id).get("entry_routes", [])
		if typeof(routes) == TYPE_ARRAY:
			for route: Variant in routes:
				if typeof(route) != TYPE_DICTIONARY:
					continue
				var route_data: Dictionary = route
				var target := str(route_data.get("node", ""))
				if target.is_empty() or not has_story_node(target):
					continue
				if evaluate(route_data.get("requires", {})):
					start_id = target
					break
	if start_id.is_empty():
		start_id = str(chapter_data.get("start", ""))
	if start_id.is_empty() or not has_story_node(start_id):
		push_error("Narrative: invalid start node '%s' in '%s'" % [start_id, chapter_id])
		return false
	var initial_room := str(chapter_data.get("start_room", ""))
	if not initial_room.is_empty():
		GameState.mark_room(initial_room)
	return enter_node(start_id, apply_effects)


func resume_from_state() -> bool:
	if GameState.node_id.is_empty():
		return false
	return start_chapter(GameState.chapter_id, GameState.node_id, false)


func current_node() -> Dictionary:
	var nodes: Dictionary = chapter_data.get("nodes", {})
	var node: Variant = nodes.get(current_node_id, {})
	return node if typeof(node) == TYPE_DICTIONARY else {}


func has_story_node(node_id: String) -> bool:
	if node_id.is_empty():
		return false
	var nodes: Dictionary = chapter_data.get("nodes", {})
	return nodes.has(node_id) and typeof(nodes[node_id]) == TYPE_DICTIONARY


func get_all_nodes() -> Dictionary:
	var nodes: Variant = chapter_data.get("nodes", {})
	return nodes if typeof(nodes) == TYPE_DICTIONARY else {}


func node_count() -> int:
	return get_all_nodes().size()


func ending_ids(chapter_id: String = "") -> Array[String]:
	var out: Array[String] = []
	var id := chapter_id if not chapter_id.is_empty() else GameState.chapter_id
	var chapter := get_chapter(id)
	if chapter.is_empty():
		return out
	var data: Variant = DataLoader.read_json(str(chapter.get("file", "")))
	if typeof(data) != TYPE_DICTIONARY:
		return out
	var nodes: Variant = (data as Dictionary).get("nodes", {})
	if typeof(nodes) != TYPE_DICTIONARY:
		return out
	for key: String in (nodes as Dictionary):
		var node: Variant = (nodes as Dictionary)[key]
		if typeof(node) != TYPE_DICTIONARY:
			continue
		var ending: Variant = (node as Dictionary).get("ending")
		if typeof(ending) == TYPE_DICTIONARY:
			var ending_id := str((ending as Dictionary).get("id", ""))
			if not ending_id.is_empty() and not out.has(ending_id):
				out.append(ending_id)
	return out


func count_endings(chapter_id: String = "") -> int:
	return ending_ids(chapter_id).size()


func enter_node(node_id: String, apply_entry: bool = true) -> bool:
	if not has_story_node(node_id):
		push_error("Narrative: missing node '%s' (from '%s')" % [node_id, current_node_id])
		return false
	current_node_id = node_id
	GameState.mark_node(node_id)
	var node := current_node()
	if apply_entry:
		if node.has("room"):
			var room := str(node["room"])
			if room != GameState.room_id:
				GameState.mark_room(room)
				room_change_requested.emit(room)
		_apply_node_effects(node)
	_play_node_audio(node)
	node_entered.emit(get_view())
	if bool(node.get("checkpoint", false)):
		checkpoint_requested.emit()
	return true


func get_view() -> Dictionary:
	var node := current_node()
	var text_key := "text"
	if GameState.sanity <= LOW_SANITY and node.has("text_low"):
		text_key = "text_low"
	var choices_out: Array = []
	var raw_choices: Variant = node.get("choices", [])
	if typeof(raw_choices) == TYPE_ARRAY:
		for i in (raw_choices as Array).size():
			var choice: Variant = (raw_choices as Array)[i]
			if typeof(choice) != TYPE_DICTIONARY:
				continue
			var requires: Variant = (choice as Dictionary).get("requires", {})
			var allowed := evaluate(requires)
			if not allowed and not bool((choice as Dictionary).get("show_locked", false)):
				continue
			choices_out.append({
				"index": i,
				"text": Loc.resolve((choice as Dictionary).get("text", ""), "…"),
				"enabled": allowed,
				"requires_text": _requires_hint(requires),
			})
	var ending: Variant = node.get("ending", {})
	return {
		"node_id": current_node_id,
		"type": str(node.get("type", "narration")),
		"speaker": _speaker_text(str(node.get("speaker", ""))),
		"text": Loc.resolve(node.get(text_key, ""), ""),
		"choices": choices_out,
		"is_ending": typeof(ending) == TYPE_DICTIONARY and not (ending as Dictionary).is_empty(),
		"ending": ending if typeof(ending) == TYPE_DICTIONARY else {},
		"room": str(node.get("room", GameState.room_id)),
		"auto": bool(node.get("auto", false)),
		"auto_delay": float(node.get("auto_delay", 2.6)),
		"sfx": node.get("sfx", []),
		"sanity": GameState.sanity,
	}


func advance() -> bool:
	var node := current_node()
	if node.is_empty():
		return false
	if typeof(node.get("ending")) == TYPE_DICTIONARY:
		_finish_ending(node["ending"])
		return true
	var next := str(node.get("next", ""))
	if next.is_empty():
		push_warning("Narrative: dead end at node '%s'" % current_node_id)
		return false
	return enter_node(next)


func choose(index: int) -> bool:
	var node := current_node()
	var raw_choices: Variant = node.get("choices", [])
	if typeof(raw_choices) != TYPE_ARRAY:
		return false
	var choices := raw_choices as Array
	if index < 0 or index >= choices.size():
		return false
	var choice: Variant = choices[index]
	if typeof(choice) != TYPE_DICTIONARY:
		return false
	var dict: Dictionary = choice
	if not evaluate(dict.get("requires", {})):
		return false
	GameState.record_choice(current_node_id, Loc.resolve(dict.get("text", ""), "?"))
	if dict.has("set") and typeof(dict["set"]) == TYPE_DICTIONARY:
		for key: String in dict["set"]:
			GameState.set_flag(key, dict["set"][key])
	if dict.has("sanity"):
		GameState.change_sanity(float(dict["sanity"]))
	apply_effects(dict.get("effects", []))
	var next := str(dict.get("next", ""))
	if next.is_empty():
		# Authored "step away / leave" choices deliberately end the
		# conversation and return the player to the room. This is a valid
		# destination, not a broken link.
		conversation_closed.emit()
		return true
	return enter_node(next)


# ---------------------------------------------------------------------------
# Effects and conditions
# ---------------------------------------------------------------------------

func _apply_node_effects(node: Dictionary) -> void:
	if node.has("clock"):
		GameState.set_clock(str(node["clock"]))
	if node.has("sanity"):
		GameState.change_sanity(float(node["sanity"]))
	if node.has("set") and typeof(node["set"]) == TYPE_DICTIONARY:
		for key: String in node["set"]:
			GameState.set_flag(key, node["set"][key])
	if node.has("effects"):
		apply_effects(node["effects"])


func apply_effects(effects: Variant) -> void:
	if typeof(effects) != TYPE_ARRAY:
		return
	for effect: Variant in effects:
		if typeof(effect) != TYPE_DICTIONARY:
			continue
		var e: Dictionary = effect
		match str(e.get("type", "")):
			"flag":
				GameState.set_flag(str(e.get("key", "")), e.get("value", true))
			"flag_inc":
				GameState.inc_flag(str(e.get("key", "")), int(e.get("amount", 1)))
			"item":
				var item_id := str(e.get("id", ""))
				if str(e.get("action", "add")) == "remove":
					GameState.remove_item(item_id)
				else:
					GameState.add_item(item_id)
			"sanity":
				GameState.change_sanity(float(e.get("amount", 0.0)))
			"room":
				var room := str(e.get("id", ""))
				if not room.is_empty():
					GameState.mark_room(room)
					room_change_requested.emit(room)
			"unlock_chapter":
				GameState.unlock_chapter(str(e.get("id", "")))
			"ending":
				_finish_ending({
					"id": str(e.get("id", "")),
					"title": e.get("title", ""),
					"epilogue": e.get("epilogue", ""),
					"unlocks": e.get("unlocks", []),
				})
			"audio":
				play_alias(str(e.get("id", "")), float(e.get("volume_db", -5.0)))
			"clock":
				GameState.set_clock(str(e.get("value", "")))
			"journal":
				GameState.add_journal(
					str(e.get("id", "")),
					Loc.resolve(e.get("title", ""), ""),
					Loc.resolve(e.get("body", ""), "")
				)
			"checkpoint":
				checkpoint_requested.emit()
			"task":
				ShiftTasks.complete(str(e.get("id", "")))
			"evidence":
				EvidenceManager.collect(str(e.get("id", "")))
			"cctv_log":
				var camera_id := str(e.get("camera", ""))
				var note := Loc.resolve(e.get("note", ""), "")
				CCTVSystem.log_anomaly(camera_id, note)
			"environment":
				EnvironmentController.set_value(
					str(e.get("room", GameState.room_id)),
					str(e.get("key", "")),
					e.get("value", 0.0)
				)
			"entity_stage":
				EntityController.set_stage(int(e.get("stage", 1)))
			"entity_withdraw":
				EntityController.withdraw()
			"entity_appear":
				EntityController.appear(
					str(e.get("room", GameState.room_id)),
					str(e.get("node", ""))
				)
			"behavior":
				EntityController.set_behavior(str(e.get("id", "observing")))
			"psych":
				PsychologicalSystem.add(float(e.get("amount", 0.0)))
			"psych_anchor":
				PsychologicalSystem.anchor(float(e.get("amount", 12.0)))
			"intensity":
				HorrorDirector.add_intensity(float(e.get("amount", 0.0)))
			"narrate":
				# Anthology narration: the storyteller speaks over the scene.
				var narrator := get_node_or_null("/root/Narrator")
				if narrator and narrator.has_method("say"):
					narrator.say(str(e.get("line", "")), int(e.get("priority", 0)))
			_:
				push_warning("Narrative: unknown effect type '%s'" % str(e.get("type", "")))


func evaluate(condition: Variant) -> bool:
	if typeof(condition) != TYPE_DICTIONARY:
		return true
	var cond: Dictionary = condition
	if cond.is_empty():
		return true
	for key: String in cond:
		var value: Variant = cond[key]
		match key:
			"flag":
				# {"flag": "flag_name"} or {"flag": {"key": "name", "value": X}}
				var flag_name := ""
				var expected: Variant = true
				if typeof(value) == TYPE_STRING:
					flag_name = str(value)
				elif typeof(value) == TYPE_DICTIONARY:
					flag_name = str((value as Dictionary).get("key", ""))
					expected = (value as Dictionary).get("value", true)
				else:
					push_error("Narrative: malformed flag condition in '%s'" % current_node_id)
					return false
				if GameState.get_flag(flag_name) != expected:
					return false
			"not_flag":
				if GameState.has_flag(str(value)):
					return false
			"item":
				if not GameState.has_item(str(value)):
					return false
			"not_item":
				if GameState.has_item(str(value)):
					return false
			"sanity_below":
				if GameState.sanity >= float(value):
					return false
			"sanity_above":
				if GameState.sanity <= float(value):
					return false
			"chapter_unlocked":
				if not GameState.unlocked_chapters.has(str(value)):
					return false
			"task_done":
				if not ShiftTasks.is_done(str(value)):
					return false
			"evidence":
				if not EvidenceManager.has(str(value)):
					return false
			"evidence_count":
				if EvidenceManager.count() < int(value):
					return false
			"entity_stage":
				if EntityController.stage() < int(value):
					return false
			"intensity_above":
				if HorrorDirector.intensity() <= float(value):
					return false
			"cctv_logged":
				if not CCTVSystem.logged_camera(str(value)):
					return false
			"all":
				if typeof(value) == TYPE_ARRAY:
					for sub: Variant in value:
						if not evaluate(sub):
							return false
			"any":
				var matched := false
				if typeof(value) == TYPE_ARRAY:
					for sub: Variant in value:
						if evaluate(sub):
							matched = true
							break
				if not matched:
					return false
			"not":
				if evaluate(value):
					return false
			_:
				push_warning("Narrative: unknown condition '%s'" % key)
				return false
	return true


func _requires_hint(requires: Variant) -> String:
	if typeof(requires) != TYPE_DICTIONARY:
		return ""
	var req: Dictionary = requires
	for group: String in ["all", "any"]:
		if req.has(group) and typeof(req[group]) == TYPE_ARRAY:
			for sub: Variant in req[group]:
				var hint := _requires_hint(sub)
				if not hint.is_empty() and hint != Loc.t("choice.locked"):
					return hint
	if req.has("item"):
		return Loc.t("choice.requires_item")
	if req.has("sanity_below") or req.has("sanity_above"):
		return Loc.t("choice.requires_composure")
	if req.has("task_done"):
		return Loc.t("choice.requires_task")
	if req.has("evidence") or req.has("evidence_count"):
		return Loc.t("choice.requires_evidence")
	return Loc.t("choice.locked")


func _finish_ending(raw: Dictionary) -> void:
	var ending_id := str(raw.get("id", "unnamed"))
	var ending := {
		"id": ending_id,
		"chapter": GameState.chapter_id,
		"title": Loc.resolve(raw.get("title", ""), ending_id),
		"epilogue": Loc.resolve(raw.get("epilogue", ""), ""),
		"sanity": GameState.sanity,
		"playtime": GameState.playtime,
		"choices": GameState.choices.duplicate(true),
	}
	GameState.unlock_ending(ending_id)
	var unlocks: Variant = raw.get("unlocks", [])
	if typeof(unlocks) == TYPE_ARRAY:
		for chapter_id: Variant in unlocks:
			GameState.unlock_chapter(str(chapter_id))
	GameState.pending_ending = ending
	ending_reached.emit(ending)


func _play_node_audio(node: Dictionary) -> void:
	var sfx: Variant = node.get("sfx", [])
	if typeof(sfx) == TYPE_ARRAY:
		for item: Variant in sfx:
			play_alias(str(item), float(node.get("sfx_volume_db", -5.0)))
	var ambience := str(node.get("ambience", ""))
	if not ambience.is_empty():
		Audio.play_ambience(ambience)


func play_alias(alias: String, volume_db: float = -5.0) -> void:
	if alias.is_empty():
		return
	var path := str(SFX_ALIASES.get(alias, alias))
	if path.begins_with("res://"):
		Audio.play_sfx(path, volume_db)


func _speaker_text(speaker: String) -> String:
	if speaker.is_empty():
		return ""
	if Loc.has_key(speaker):
		return Loc.t(speaker)
	return speaker
