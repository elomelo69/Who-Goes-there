extends Node

## Rendered performance probe.
##
##   godot --path . --rendering-method gl_compatibility tests/perf.tscn
##
## Loads the real game scene, settles the chapter card, then samples frame times
## for a fixed window while cycling rooms. Prints min/median/mean/max frame time
## and the 95th percentile, and exits non-zero if the median exceeds the budget.
## Needs a rendering driver: it measures presented frames, not a simulation.

const GAME_SCENE := "res://scenes/game/game.tscn"
const WARMUP := 5.0
const SAMPLE := 8.0
const BUDGET_MS := 20.0
const ROOMS := ["bedroom", "corridor", "lobby", "security_office", "archive", "bathroom"]

var _samples: Array[float] = []


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("perf: needs a rendering display")
		get_tree().quit(2)
		return
	GameState.autosave_enabled = false
	GameState.reset_new_game()
	for chapter: Dictionary in Narrative.get_chapters():
		GameState.unlock_chapter(str(chapter.get("id", "")))
	GameState.chapter_id = "chapter_3"
	GameState.room_id = "lobby"
	GameState.clock = "03:13"
	var packed: Resource = load(GAME_SCENE)
	if not packed is PackedScene:
		push_error("perf: game scene failed to load")
		get_tree().quit(3)
		return
	var game: Node = (packed as PackedScene).instantiate()
	add_child(game)
	await get_tree().create_timer(WARMUP).timeout

	print("PERF adapter=%s" % RenderingServer.get_video_adapter_name())
	var start := Time.get_ticks_usec()
	var window_start := start
	var last := start
	var room_index := 0
	var next_room_at := start
	while true:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var delta_ms := float(now - last) / 1000.0
		last = now
		if now - start < int(WARMUP * 1_000_000):
			continue
		_samples.append(delta_ms)
		if now >= next_room_at:
			next_room_at = now + 1_600_000
			if game.has_method("_display_room"):
				game.call("_display_room", ROOMS[room_index % ROOMS.size()])
			room_index += 1
		if now - window_start >= int(SAMPLE * 1_000_000):
			break

	if _samples.is_empty():
		push_error("perf: no frames sampled")
		get_tree().quit(4)
		return
	_samples.sort()
	var total := 0.0
	for value: float in _samples:
		total += value
	var median := _percentile(0.50)
	var p95 := _percentile(0.95)
	print("PERF frames=%d mean=%.2fms median=%.2fms p95=%.2fms max=%.2fms (%.1f fps median)" % [
		_samples.size(), total / _samples.size(), median, p95,
		_samples[_samples.size() - 1], 1000.0 / maxf(median, 0.001),
	])
	print("PERF memory_static=%.1fMB objects=%d draw_calls=%d" % [
		OS.get_static_memory_usage() / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
	])
	Audio.shutdown()
	for tween: Tween in get_tree().get_processed_tweens():
		tween.kill()
	get_tree().quit(0 if median <= BUDGET_MS else 1)


func _percentile(fraction: float) -> float:
	var index := clampi(int(float(_samples.size() - 1) * fraction), 0, _samples.size() - 1)
	return _samples[index]
