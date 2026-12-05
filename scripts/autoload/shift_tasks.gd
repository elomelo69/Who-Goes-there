extends Node
## Night-shift routine tasks. Tasks are data-driven, completable only by their
## own ids, and never gate movement. Required tasks feed the ending logic;
## optional tasks add evidence or atmosphere.

signal task_completed(task: Dictionary)
signal task_reset
signal progress_changed(done: int, total: int)

const TASKS_PATH := "res://data/tasks/shift_tasks.json"

var _tasks: Array[Dictionary] = []
var _by_id: Dictionary = {}


func _ready() -> void:
	load_tasks()


func load_tasks() -> bool:
	_tasks.clear()
	_by_id.clear()
	var data: Variant = DataLoader.read_json(TASKS_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("ShiftTasks: cannot read task data")
		return false
	var raw: Variant = (data as Dictionary).get("tasks", [])
	if typeof(raw) != TYPE_ARRAY:
		return false
	for entry: Variant in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var task: Dictionary = entry
		var id := str(task.get("id", ""))
		if id.is_empty():
			continue
		_tasks.append(task)
		_by_id[id] = task
	return not _tasks.is_empty()


func start_shift() -> void:
	GameState.task_state = {"completed": [], "active": "", "started_at": GameState.clock}
	task_reset.emit()
	progress_changed.emit(0, _tasks.size())


func all_tasks() -> Array[Dictionary]:
	return _tasks.duplicate(true)


func get_task(task_id: String) -> Dictionary:
	return _by_id.get(task_id, {})


func has_task(task_id: String) -> bool:
	return _by_id.has(task_id)


## Tasks that are completed by a puzzle rather than by the duty sheet. The
## puzzle engine asks for this when it applies a reward, and the QA suite uses
## it to prove every puzzle-backed duty points at a real puzzle.
func tasks_with_puzzle() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for task: Dictionary in _tasks:
		if not str(task.get("puzzle", "")).is_empty():
			out.append(task)
	return out


func puzzle_for_task(task_id: String) -> String:
	return str(_by_id.get(task_id, {}).get("puzzle", ""))


func completed() -> Array:
	return (GameState.task_state as Dictionary).get("completed", [])


func is_done(task_id: String) -> bool:
	return completed().has(task_id)


func complete(task_id: String) -> bool:
	if task_id.is_empty() or not _by_id.has(task_id) or is_done(task_id):
		return false
	var list: Array = completed()
	list.append(task_id)
	GameState.task_state["completed"] = list
	GameState.task_state["active"] = ""
	var task: Dictionary = _by_id[task_id]
	GameState.add_journal(
		"task_" + task_id,
		Loc.resolve(task.get("title", ""), task_id),
		Loc.resolve(task.get("log", task.get("description", "")), "")
	)
	var effects: Variant = task.get("effects", [])
	if typeof(effects) == TYPE_ARRAY and not (effects as Array).is_empty():
		Narrative.apply_effects(effects)
	task_completed.emit(task)
	progress_changed.emit(completed().size(), _tasks.size())
	return true


func completed_count() -> int:
	return completed().size()


func required_completed_count() -> int:
	var total := 0
	for task: Dictionary in _tasks:
		if bool(task.get("required", false)) and is_done(str(task.get("id", ""))):
			total += 1
	return total


func required_total() -> int:
	var total := 0
	for task: Dictionary in _tasks:
		if bool(task.get("required", true)):
			total += 1
	return total


func required_remaining() -> int:
	var remaining := 0
	for task: Dictionary in _tasks:
		if bool(task.get("required", true)) and not is_done(str(task.get("id", ""))):
			remaining += 1
	return remaining


func required_done() -> bool:
	return required_remaining() == 0


func progress() -> Dictionary:
	return {
		"done": completed().size(),
		"total": _tasks.size(),
		"required": required_total(),
		"required_remaining": required_remaining(),
		"optional_done": completed().size() - required_completed_count(),
	}


func tasks_for_room(room_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for task: Dictionary in _tasks:
		if str(task.get("room", "")) == room_id:
			out.append(task)
	return out
