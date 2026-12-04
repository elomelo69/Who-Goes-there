extends Node
## CCTV surveillance.
##
## Cameras are data. Each feed has a real signal state that can degrade, an
## independent timestamp (some feeds run behind the room), motion detection and
## a contradiction check against the room the camera is actually pointing at.
## Logged anomalies become evidence. The system can be driven by the director
## through `inject_event`, so a paranormal event is visible on the monitor too.

signal camera_changed(camera: Dictionary)
signal anomaly_logged(camera_id: String, note: String)
signal cctv_refreshed
signal signal_changed(camera_id: String, level: float)

const CAMERAS_PATH := "res://data/cctv/cameras.json"
const EVIDENCE_BY_CAMERA := {
	"cam_fourth": "cctv_camera_3",
	"cam_archive": "cctv_archive",
	"cam_flat_4b": "cctv_4b",
	"cam_stair_five": "cctv_4a",
}

var _cameras: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _current: String = ""


func _ready() -> void:
	load_cameras()


func load_cameras() -> bool:
	_cameras.clear()
	_by_id.clear()
	var data: Variant = DataLoader.read_json(CAMERAS_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("CCTVSystem: cannot read camera data")
		return false
	var raw: Variant = (data as Dictionary).get("cameras", [])
	if typeof(raw) != TYPE_ARRAY:
		return false
	for entry: Variant in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var camera: Dictionary = entry
		var id := str(camera.get("id", ""))
		if id.is_empty():
			continue
		_cameras.append(camera)
		_by_id[id] = camera
	_ensure_state()
	if _current.is_empty() and not _cameras.is_empty():
		_current = str((GameState.cctv_state as Dictionary).get("selected", ""))
		if not _by_id.has(_current):
			_current = str(_cameras[0].get("id", ""))
	return not _cameras.is_empty()


func _ensure_state() -> void:
	if typeof(GameState.cctv_state) != TYPE_DICTIONARY:
		GameState.cctv_state = {}
	var state: Dictionary = GameState.cctv_state
	if not state.has("events"):
		state["events"] = {}
	if not state.has("signal"):
		state["signal"] = {}
	if not state.has("visited"):
		state["visited"] = []
	if not state.has("selected"):
		state["selected"] = ""
	if not state.has("cycles"):
		state["cycles"] = 0


func reset() -> void:
	GameState.cctv_state = {
		"events": {},
		"signal": {},
		"visited": [],
		"selected": "",
		"cycles": 0,
	}
	if not _cameras.is_empty():
		_current = str(_cameras[0].get("id", ""))
	cctv_refreshed.emit()


func cameras() -> Array[Dictionary]:
	return _cameras.duplicate(true)


func camera(camera_id: String) -> Dictionary:
	return (_by_id.get(camera_id, {}) as Dictionary).duplicate(true)


func current() -> Dictionary:
	return _by_id.get(_current, {})


func current_id() -> String:
	return _current


func select(camera_id: String) -> bool:
	if not _by_id.has(camera_id):
		return false
	_current = camera_id
	_ensure_state()
	GameState.cctv_state["selected"] = camera_id
	_mark_visited(camera_id)
	camera_changed.emit(current())
	return true


func cycle(direction: int = 1) -> Dictionary:
	if _cameras.is_empty():
		return {}
	var index := 0
	for i in _cameras.size():
		if str(_cameras[i].get("id", "")) == _current:
			index = i
			break
	index = posmod(index + direction, _cameras.size())
	_current = str(_cameras[index].get("id", ""))
	_ensure_state()
	GameState.cctv_state["selected"] = _current
	GameState.cctv_state["cycles"] = int(GameState.cctv_state.get("cycles", 0)) + 1
	_mark_visited(_current)
	camera_changed.emit(current())
	return current()


func _mark_visited(camera_id: String) -> void:
	_ensure_state()
	var visited: Array = GameState.cctv_state.get("visited", [])
	if not visited.has(camera_id):
		visited.append(camera_id)
	GameState.cctv_state["visited"] = visited
	var required := 0
	var seen := 0
	for camera: Dictionary in _cameras:
		if not bool(camera.get("required_feed", false)):
			continue
		required += 1
		if visited.has(str(camera.get("id", ""))):
			seen += 1
	if required > 0 and seen >= required:
		ShiftTasks.complete("check_cctv")


# ---------------------------------------------------------------------------
# Feed simulation
# ---------------------------------------------------------------------------

func inject_event(camera_id: String, kind: String, note: String = "") -> bool:
	if not _by_id.has(camera_id):
		return false
	_ensure_state()
	var events: Dictionary = GameState.cctv_state.get("events", {})
	events[camera_id] = {
		"kind": kind,
		"note": note,
		"at": GameState.clock,
	}
	GameState.cctv_state["events"] = events
	var signal_level := 1.0
	match kind:
		"loss":
			signal_level = 0.03
		"static":
			signal_level = 0.32
		"entity", "movement":
			signal_level = 0.72
		"delay":
			signal_level = 0.88
		_:
			signal_level = 0.6
	set_signal(camera_id, signal_level)
	cctv_refreshed.emit()
	return true


func set_signal(camera_id: String, level: float) -> void:
	_ensure_state()
	var signals: Dictionary = GameState.cctv_state.get("signal", {})
	signals[camera_id] = clampf(level, 0.0, 1.0)
	GameState.cctv_state["signal"] = signals
	signal_changed.emit(camera_id, clampf(level, 0.0, 1.0))


func signal_level(camera_id: String) -> float:
	_ensure_state()
	var signals: Dictionary = GameState.cctv_state.get("signal", {})
	return clampf(float(signals.get(camera_id, 1.0)), 0.0, 1.0)


func event_for(camera_id: String) -> Dictionary:
	_ensure_state()
	var events: Dictionary = GameState.cctv_state.get("events", {})
	var entry: Variant = events.get(camera_id, {})
	return entry if typeof(entry) == TYPE_DICTIONARY else {}


func motion_detected(camera_id: String) -> bool:
	var camera: Dictionary = _by_id.get(camera_id, {})
	if camera.is_empty():
		return false
	var kind := str(event_for(camera_id).get("kind", ""))
	if kind == "movement" or kind == "entity":
		return true
	if EntityController.is_active() and EntityController.active_room() == str(camera.get("room", "")):
		return true
	return false


func entity_only_on_feed(camera_id: String) -> bool:
	var kind := str(event_for(camera_id).get("kind", ""))
	if kind == "entity":
		return true
	var camera: Dictionary = _by_id.get(camera_id, {})
	return EntityController.is_active() and EntityController.active_room() == str(camera.get("room", "")) and bool(camera.get("entity_visible", true))


## Footage is not always live. A camera with `delay_minutes` shows the room as it
## was before the player arrived, which is where contradictions come from.
func feed_clock(camera_id: String) -> String:
	var camera: Dictionary = _by_id.get(camera_id, {})
	var delay := int(camera.get("delay_minutes", 0))
	var clock := GameState.clock
	if delay > 0:
		clock = _shift_clock(clock, -delay)
	if is_compromised(camera_id) and PsychologicalSystem.ratio() > 0.5:
		clock = PsychologicalSystem.fake_clock(clock)
	return clock


func _shift_clock(clock: String, minutes_delta: int) -> String:
	var parts := clock.split(":")
	if parts.size() != 2:
		return clock
	var hours := int(parts[0])
	var minutes := int(parts[1]) + minutes_delta
	while minutes < 0:
		minutes += 60
		hours = posmod(hours - 1, 24)
	while minutes >= 60:
		minutes -= 60
		hours = posmod(hours + 1, 24)
	return "%02d:%02d" % [hours, minutes]


func compromised_camera_id() -> String:
	if not EntityController.is_active():
		return ""
	var room := EntityController.active_room()
	for camera: Dictionary in _cameras:
		if str(camera.get("room", "")) == room:
			return str(camera.get("id", ""))
	return ""


func is_compromised(camera_id: String) -> bool:
	return not compromised_camera_id().is_empty() and compromised_camera_id() == camera_id


func camera_for_room(room_id: String) -> String:
	for camera: Dictionary in _cameras:
		if str(camera.get("room", "")) == room_id:
			return str(camera.get("id", ""))
	return ""


## Compare what the feed shows with the room the player can actually stand in.
## This is the CCTV contradiction the brief asks for: the footage is evidence
## that the building is not consistent with itself.
func contradiction_note(camera_id: String) -> String:
	var camera: Dictionary = _by_id.get(camera_id, {})
	if camera.is_empty():
		return ""
	var shows: Variant = camera.get("shows", {})
	if typeof(shows) != TYPE_DICTIONARY:
		return ""
	var room := str(camera.get("room", ""))
	var lines: Array[String] = []
	for key: String in (shows as Dictionary):
		var expected := float((shows as Dictionary)[key])
		var actual := float(EnvironmentController.get_value(room, key, expected))
		if absf(actual - expected) > 0.25:
			lines.append(Loc.t("cctv.contradiction.line", {"key": key}))
	if lines.is_empty():
		return ""
	return Loc.t("cctv.contradiction") + " " + " ".join(PackedStringArray(lines))


func event_note(camera_id: String) -> String:
	var event := event_for(camera_id)
	if event.is_empty():
		return ""
	var camera: Dictionary = _by_id.get(camera_id, {})
	var kind := str(event.get("kind", ""))
	var raw: Variant = camera.get("events", {})
	if typeof(raw) == TYPE_DICTIONARY and (raw as Dictionary).has(kind):
		return Loc.resolve((raw as Dictionary)[kind], "")
	return str(camera.get("default_event", ""))


func anomaly_note(camera_id: String) -> String:
	var camera: Dictionary = _by_id.get(camera_id, {})
	if camera.is_empty():
		return ""
	if is_compromised(camera_id):
		var entity_name := EntityController.guise_name()
		return Loc.resolve(camera.get("anomaly", ""), "").replace("{name}", entity_name)
	var event_text := event_note(camera_id)
	if not event_text.is_empty():
		return event_text
	return contradiction_note(camera_id)


func log_anomaly(camera_id: String, note: String = "") -> bool:
	if not _by_id.has(camera_id) or logged_camera(camera_id):
		return false
	var text := note
	if text.is_empty():
		text = anomaly_note(camera_id)
	if text.is_empty():
		return false
	var entry := {
		"camera": camera_id,
		"note": text,
		"time": GameState.clock,
		"compromised": is_compromised(camera_id),
		"event": str(event_for(camera_id).get("kind", "")),
	}
	GameState.cctv_logs.append(entry)
	if EVIDENCE_BY_CAMERA.has(camera_id):
		EvidenceManager.collect(str(EVIDENCE_BY_CAMERA[camera_id]))
	anomaly_logged.emit(camera_id, text)
	cctv_refreshed.emit()
	return true


func logs() -> Array:
	return GameState.cctv_logs.duplicate(true)


func logged_camera(camera_id: String) -> bool:
	for entry: Variant in GameState.cctv_logs:
		if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("camera", "")) == camera_id:
			return true
	return false


func feed_status(camera_id: String) -> Dictionary:
	var camera: Dictionary = _by_id.get(camera_id, {})
	if camera.is_empty():
		return {}
	var level := signal_level(camera_id)
	var event := event_for(camera_id)
	return {
		"id": camera_id,
		"name": Loc.resolve(camera.get("name", ""), camera_id),
		"room": str(camera.get("room", "")),
		"signal": level,
		"static": clampf(1.0 - level, 0.0, 1.0),
		"signal_lost": level <= 0.08,
		"delayed": int(camera.get("delay_minutes", 0)) > 0,
		"delay_minutes": int(camera.get("delay_minutes", 0)),
		"timestamp": feed_clock(camera_id),
		"motion": motion_detected(camera_id),
		"entity_only": entity_only_on_feed(camera_id),
		"compromised": is_compromised(camera_id),
		"event": str(event.get("kind", "")),
		"note": anomaly_note(camera_id),
		"contradiction": contradiction_note(camera_id),
		"logged": logged_camera(camera_id),
	}
