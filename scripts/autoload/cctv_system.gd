extends Node
## CCTV surveillance. Camera definitions are data; logged anomalies become
## evidence and the entity's current room decides which feed is compromised.

signal camera_changed(camera: Dictionary)
signal anomaly_logged(camera_id: String, note: String)
signal cctv_refreshed

const CAMERAS_PATH := "res://data/cctv/cameras.json"
const EVIDENCE_BY_CAMERA := {
	"cam_fourth": "cctv_camera_3",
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
	if _current.is_empty() and not _cameras.is_empty():
		_current = str(_cameras[0].get("id", ""))
	return not _cameras.is_empty()


func cameras() -> Array[Dictionary]:
	return _cameras.duplicate(true)


func current() -> Dictionary:
	return _by_id.get(_current, {})


func current_id() -> String:
	return _current


func select(camera_id: String) -> bool:
	if not _by_id.has(camera_id):
		return false
	_current = camera_id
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
	camera_changed.emit(current())
	return current()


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


func anomaly_note(camera_id: String) -> String:
	var camera: Dictionary = _by_id.get(camera_id, {})
	if camera.is_empty():
		return ""
	if is_compromised(camera_id):
		var entity_name := EntityController.guise_name()
		return Loc.resolve(camera.get("anomaly", ""), "").replace("{name}", entity_name)
	return ""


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
