extends Node
## Rendered capture for the four folk rooms and the new interfaces.
##
##   godot --path . --rendering-method gl_compatibility tests/capture.tscn \
##       -- --out=res://artifacts/screenshots
##
## This must run with a real display driver (Xvfb or desktop GPU). Analytics are
## deliberately simple: every shot must be full-size and contain more than one
## colour.

const GAME_SCENE := "res://scenes/game/game.tscn"
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const CHAPTERS_SCENE := "res://scenes/ui/chapter_select.tscn"
const SETTINGS_SCENE := "res://scenes/ui/settings_screen.tscn"
const ENDING_SCENE := "res://scenes/ui/ending_screen.tscn"

var _out := "res://artifacts/screenshots"
var _only := ""
var _shots := 0
var _failures := 0


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			_out = argument.trim_prefix("--out=")
		elif argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	if DisplayServer.get_name() == "headless":
		push_error("capture: needs a rendering display")
		get_tree().quit(2)
		return
	GameState.autosave_enabled = false
	await get_tree().process_frame
	print("CAPTURE driver=%s adapter=%s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	# First frame after a GL context starts can be black; a menu draw warms it.
	await _capture_scene(MENU_SCENE, "00_warmup", 1.1)
	if _only != "rooms":
		await _capture_scene(MENU_SCENE, "01_title", 1.1)
		await _capture_scene(CHAPTERS_SCENE, "02_collection", 1.0)
		await _capture_scene(SETTINGS_SCENE, "03_settings", 0.9)
	await _capture_rooms()
	if _only != "rooms":
		await _capture_moments()
	Audio.shutdown()
	for tween: Tween in get_tree().get_processed_tweens():
		tween.kill()
	print("CAPTURE SUMMARY: %d shots, %d failures" % [_shots, _failures])
	get_tree().quit(0 if _failures == 0 else 1)


func _capture_rooms() -> void:
	var game := await _spawn_game()
	if game == null:
		return
	for room in ["shak_angin", "shak_kitchen", "shak_ghar", "shak_ghat"]:
		game.call("_close_dialogue")
		game.call("_display_room", room)
		if room == "shak_ghar":
			game.call("_display_room", "shak_angin")
			game.call("_display_room", "shak_ghar")
		await get_tree().create_timer(1.2).timeout
		await _shot("10_room_" + room, 0.0)
	game.queue_free()
	await get_tree().process_frame


func _capture_moments() -> void:
	var game := await _spawn_game()
	if game == null:
		return
	game.call("_close_dialogue")
	game.call("_display_room", "shak_angin")
	Narrator.say("shk_n_open", 10)
	await get_tree().create_timer(1.2).timeout
	await _shot("20_narrator_courtyard", 0.0)
	Narrator.cancel()

	game.call("_open_memory", "shk_mem_photo")
	await get_tree().create_timer(1.4).timeout
	await _shot("21_memory_photograph", 0.0)
	var memory: Variant = game.get("_memory")
	if memory and is_instance_valid(memory):
		memory.queue_free()
		game.set("_memory", null)

	game.call("_open_listen")
	await get_tree().create_timer(1.0).timeout
	await _shot("22_listen_trial", 0.0)
	var listen: Variant = game.get("_listen")
	if listen and is_instance_valid(listen):
		listen.queue_free()
		game.set("_listen", null)

	GameState.set_flag("shk_clue_foot", true)
	GameState.set_flag("shk_clue_arm", true)
	GameState.set_flag("shk_clue_mirror", true)
	game.call("_open_signs")
	await get_tree().create_timer(1.0).timeout
	await _shot("23_signs_ritual", 0.0)
	var signs: Variant = game.get("_signs")
	if signs and is_instance_valid(signs):
		signs.queue_free()
		game.set("_signs", null)

	game.call("_open_journal")
	await get_tree().create_timer(1.0).timeout
	await _shot("24_journal", 0.0)
	var journal: Variant = game.get("_journal")
	if journal and is_instance_valid(journal):
		journal.queue_free()
		game.set("_journal", null)
	game.queue_free()
	await get_tree().process_frame

	GameState.pending_ending = {
		"id": "shk_exposed",
		"chapter": "folk_01",
		"title": "The Thing in the Sari",
		"epilogue": "The sari lay empty on the floor. Outside, the rain went on falling on a courtyard that no longer had a wife in it.",
		"sanity": 54.0,
		"playtime": 1430.0,
		"choices": [{"node": "shk_wife", "choice": "Burn the turmeric"}],
	}
	await _capture_scene(ENDING_SCENE, "30_ending_exposed", 1.0)
	GameState.pending_ending = {}
	await _capture_scene(CHAPTERS_SCENE, "31_collection_after_ending", 1.0)


func _capture_ending() -> void:
	await _capture_scene(CHAPTERS_SCENE, "31_collection_after_ending", 1.0)


func _spawn_game() -> Node:
	GameState.reset_new_game()
	GameState.autosave_enabled = false
	var packed: Resource = load(GAME_SCENE)
	if not packed is PackedScene:
		_fail("game scene failed to load")
		return null
	var game: Node = (packed as PackedScene).instantiate()
	add_child(game)
	# The chapter card is 1.7 s plus fades; wait past it so the room is visible.
	await get_tree().create_timer(3.6).timeout
	return game


func _capture_scene(path: String, name: String, wait: float) -> void:
	var packed: Resource = load(path)
	if not packed is PackedScene:
		_fail("%s: scene failed to load" % name)
		return
	var node: Node = (packed as PackedScene).instantiate()
	add_child(node)
	await get_tree().create_timer(wait).timeout
	await _shot(name, 0.0)
	node.queue_free()
	await get_tree().process_frame


func _shot(name: String, wait: float) -> void:
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null:
		_fail("%s: no framebuffer" % name)
		return
	if image.get_width() < 1024 or image.get_height() < 576:
		_fail("%s: framebuffer %dx%d" % [name, image.get_width(), image.get_height()])
		return
	if not _has_content(image):
		_fail("%s: blank frame" % name)
		return
	var path := ProjectSettings.globalize_path(_out.path_join(name + ".png"))
	if image.save_png(path) != OK:
		_fail("%s: cannot write %s" % [name, path])
		return
	_shots += 1
	print("CAPTURE %s %dx%d" % [name, image.get_width(), image.get_height()])


func _has_content(image: Image) -> bool:
	var first := image.get_pixel(image.get_width() / 2, image.get_height() / 2)
	for index: int in 48:
		var x := int((index * 37 + 11) % image.get_width())
		var y := int((index * 53 + 7) % image.get_height())
		if image.get_pixel(x, y) != first:
			return true
	return false


func _fail(message: String) -> void:
	_failures += 1
	push_error("capture: " + message)
