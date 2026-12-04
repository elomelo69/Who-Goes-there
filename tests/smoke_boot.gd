extends Node
## Boot smoke test: enter the real boot scene, let it settle, then leave the
## tree the way a player quitting the window would. Exit code 0 means the scene
## started and the engine reported a clean shutdown; 1 means either failed.

const BOOT_SCENE := "res://scenes/boot/boot.tscn"
const SETTLE_FRAMES := 90


func _ready() -> void:
	await get_tree().process_frame
	GameState.autosave_enabled = false
	var packed: Resource = load(BOOT_SCENE)
	if not packed is PackedScene:
		push_error("smoke: cannot load boot scene")
		get_tree().quit(1)
		return
	var boot: Node = (packed as PackedScene).instantiate()
	get_tree().root.add_child(boot)
	get_tree().current_scene = boot
	# The boot scene hands off to the menu router, so the current scene is
	# allowed (expected) to change; it must simply end up with one.
	for _frame: int in SETTLE_FRAMES:
		await get_tree().process_frame
	# The menu router fades in over about a second; make sure a frame actually
	# rendered with the boot scene attached.
	await get_tree().create_timer(1.2).timeout
	if get_tree().current_scene == null:
		push_error("smoke: no current scene after boot")
		get_tree().quit(1)
		return
	print("SMOKE OK scene=%s" % get_tree().current_scene.name)
	Audio.shutdown()
	# Stopping a stream releases its playback on the next audio mix, not in the
	# same frame; give the server those frames before quitting.
	await get_tree().create_timer(0.15).timeout
	await get_tree().process_frame
	get_tree().quit(0)
