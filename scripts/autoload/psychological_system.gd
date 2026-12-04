extends Node
## Hidden psychological state.
##
## This is deliberately separate from story flags, evidence and inventory. It
## can change what the player is *shown* — descriptions, clocks, reflections,
## whispers — but it can never set a progression flag, remove evidence, block a
## required task or write a false entry into the evidence list. Everything it
## produces is marked `hallucinated` so the rest of the game can ignore it.

signal pressure_changed(value: float)
signal hallucinated(text: String, kind: String)
signal stabilised

const MAX_PRESSURE := 100.0
const DISTORT_FLOOR := 34.0
## Descriptions that may be swapped when pressure is high. These are cosmetic
## only; they are never written into `GameState.flags` or `GameState.evidence`.
const SWAPS := [
	["closed", "open"],
	["empty", "occupied"],
	["behind you", "in front of you"],
	["no one", "someone"],
	["four", "five"],
	["the fourth floor", "the fifth floor"],
	["your reflection", "someone else's reflection"],
	["still", "moving"],
	["dry", "wet"],
	["sealed", "open"],
]

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_ensure_state()
	_rng.seed = 0x51A9


func _ensure_state() -> void:
	if typeof(GameState.psych_state) != TYPE_DICTIONARY:
		GameState.psych_state = {}
	var state: Dictionary = GameState.psych_state
	if not state.has("pressure"):
		state["pressure"] = 0.0
	if not state.has("hallucinations"):
		state["hallucinations"] = 0
	if not state.has("last_kind"):
		state["last_kind"] = ""
	if not state.has("anchors"):
		state["anchors"] = 0
	if not state.has("unreliable"):
		state["unreliable"] = 0


func reset() -> void:
	GameState.psych_state = {
		"pressure": 0.0,
		"hallucinations": 0,
		"last_kind": "",
		"anchors": 0,
		"unreliable": 0,
	}
	_rng.seed = GameState.run_seed ^ 0x51A9
	pressure_changed.emit(0.0)


func pressure() -> float:
	_ensure_state()
	return clampf(float(GameState.psych_state.get("pressure", 0.0)), 0.0, MAX_PRESSURE)


func ratio() -> float:
	return pressure() / MAX_PRESSURE


func set_pressure(value: float) -> void:
	_ensure_state()
	var next := clampf(value, 0.0, MAX_PRESSURE)
	if is_equal_approx(next, pressure()):
		return
	GameState.psych_state["pressure"] = next
	pressure_changed.emit(next)


func add(amount: float) -> void:
	set_pressure(pressure() + amount)


## Anchor the player in something verifiable. This is the counter-play to high
## pressure: checking real evidence, completing a duty or re-reading the log
## brings the hidden state down without touching any story flag.
func anchor(amount: float = 12.0) -> void:
	_ensure_state()
	GameState.psych_state["anchors"] = int(GameState.psych_state.get("anchors", 0)) + 1
	set_pressure(pressure() - absf(amount))
	stabilised.emit()


## The stream of pressure. Entity stage, intensity, sanity and unmet duties push
## it up; safe contexts and completed duties pull it down. It is a suggestion
## system, never a difficulty spike that removes agency.
func tick(delta: float, active: bool) -> void:
	_ensure_state()
	if not active:
		return
	var target := 8.0
	target += HorrorDirector.intensity() * 0.45
	target += EntityController.stage() * 11.0
	target += (1.0 - GameState.sanity_ratio()) * 38.0
	target += float(ShiftTasks.required_remaining()) * 3.0
	if Narrative.current_node_id.is_empty():
		target += 6.0
	var context := HorrorDirector.get_context()
	if context == "cctv" or context == "task" or context == "dialogue":
		target -= 24.0
	target = clampf(target, 0.0, 92.0)
	var next := move_toward(pressure(), target, delta * 1.4)
	set_pressure(next)


## Cosmetic distortion for ambient text only. Never call this on narrative
## text, choice labels or evidence names.
func distort_ambient(text: String) -> String:
	if text.is_empty() or pressure() < DISTORT_FLOOR:
		return text
	var chance := (pressure() - DISTORT_FLOOR) / (MAX_PRESSURE - DISTORT_FLOOR)
	if _roll(chance * 0.55):
		return text
	var out := text
	var pairs := SWAPS.duplicate()
	_shuffle(pairs)
	for pair: Array in pairs:
		var from_text := str(pair[0])
		var to_text := str(pair[1])
		if out.to_lower().contains(from_text):
			out = _replace_ci(out, from_text, to_text)
			GameState.psych_state["unreliable"] = int(GameState.psych_state.get("unreliable", 0)) + 1
			break
	return out


## A wrong clock reading for the HUD. The real clock in GameState is untouched,
## so timestamps on evidence and saves stay correct.
func fake_clock(real_clock: String) -> String:
	if pressure() < 52.0:
		return real_clock
	var chance := (pressure() - 52.0) / (MAX_PRESSURE - 52.0)
	if not _roll(chance * 0.5):
		return real_clock
	var parts := real_clock.split(":")
	if parts.size() != 2:
		return real_clock
	var hours := int(parts[0])
	var minutes := int(parts[1])
	var drift := 1 + int(_rng.randf() * 9.0)
	minutes += drift * (1 if _roll(0.5) else -1)
	while minutes < 0:
		minutes += 60
		hours = posmod(hours - 1, 24)
	while minutes >= 60:
		minutes -= 60
		hours = posmod(hours + 1, 24)
	return "%02d:%02d" % [hours, minutes]


## A false line of ambience. It is recorded as a hallucination so the QA suite
## and the evidence board can tell it apart from an authored discovery.
func hallucinate(kind: String = "") -> Dictionary:
	_ensure_state()
	var entries := [
		{"kind": "whisper", "text": {"en": "Someone says your name from the room you just left.", "bn": "তুমি যে ঘর থেকে এইমাত্র বেরিয়েছ, সেখান থেকে কেউ তোমার নাম বলে।"}},
		{"kind": "steps", "text": {"en": "Footsteps stop when you stop. They start again half a second later.", "bn": "তুমি থামলে পায়ের শব্দ থামে। আধ সেকেন্ড পরে আবার শুরু হয়।"}},
		{"kind": "mirror", "text": {"en": "The reflection turns its head a moment after you do.", "bn": "তুমি ঘোরার এক মুহূর্ত পরে প্রতিচ্ছবিটা মাথা ঘোরায়।"}},
		{"kind": "door", "text": {"en": "A door closes on the floor above. The building has no floor above.", "bn": "উপরের তলায় একটা দরজা বন্ধ হয়। এই বাড়ির উপরে আর কোনো তলা নেই।"}},
		{"kind": "phone", "text": {"en": "The phone is warm, as if someone has just been holding it.", "bn": "ফোনটা উষ্ণ, যেন এইমাত্র কেউ হাতে ধরে ছিল।"}},
	]
	var pick: Dictionary = entries[_rng.randi_range(0, entries.size() - 1)]
	if not kind.is_empty():
		for entry: Dictionary in entries:
			if str(entry.get("kind", "")) == kind:
				pick = entry
				break
	var text := Loc.resolve(pick.get("text", ""), "")
	GameState.psych_state["hallucinations"] = int(GameState.psych_state.get("hallucinations", 0)) + 1
	GameState.psych_state["last_kind"] = str(pick.get("kind", kind))
	hallucinated.emit(text, str(pick.get("kind", kind)))
	return {"text": text, "kind": str(pick.get("kind", kind)), "hallucinated": true}


## A deliberately wrong observation attached to a real object. `real` is the
## authored description; the false half is marked so it can never be logged as
## evidence.
func false_observation(real: String) -> Dictionary:
	if pressure() < 48.0 or not _roll(0.3):
		return {"text": real, "hallucinated": false}
	var options := [
		"Nothing here has been moved. You moved it yourself.",
		"The door was open when you came in. You are sure of that.",
		"This is the same room you checked five minutes ago. The clock disagrees.",
		"The name on the record is yours. It has always been yours.",
	]
	var text: String = options[_rng.randi_range(0, options.size() - 1)]
	GameState.psych_state["hallucinations"] = int(GameState.psych_state.get("hallucinations", 0)) + 1
	hallucinated.emit(text, "observation")
	return {"text": text, "hallucinated": true, "real": real}


func is_active() -> bool:
	return pressure() >= DISTORT_FLOOR


func summary() -> Dictionary:
	_ensure_state()
	return {
		"pressure": pressure(),
		"ratio": ratio(),
		"hallucinations": int(GameState.psych_state.get("hallucinations", 0)),
		"anchors": int(GameState.psych_state.get("anchors", 0)),
		"unreliable": int(GameState.psych_state.get("unreliable", 0)),
		"active": is_active(),
	}


func _roll(chance: float) -> bool:
	return _rng.randf() < clampf(chance, 0.0, 1.0)


func _shuffle(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp


func _replace_ci(source: String, find: String, replacement: String) -> String:
	var index := source.to_lower().find(find)
	if index < 0:
		return source
	return source.substr(0, index) + replacement + source.substr(index + find.length())
