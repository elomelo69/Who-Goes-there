extends Node
## Rendered screenshot capture. This scene must run with a real rendering driver
## (Xvfb + Mesa or a desktop GPU); it reads the framebuffer, not a mock.
##
##   xvfb-run -a godot --path . --rendering-method gl_compatibility \
##       tests/capture.tscn -- --out=res://artifacts/screenshots
##
## Exit code 0 only when every shot was captured at full size with non-blank
## pixels.

const GAME_SCENE := "res://scenes/game/game.tscn"
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const CHAPTERS_SCENE := "res://scenes/ui/chapter_select.tscn"
const SETTINGS_SCENE := "res://scenes/ui/settings_screen.tscn"
const ENDING_SCENE := "res://scenes/ui/ending_screen.tscn"

var _out := "res://artifacts/screenshots"
var _failures := 0
var _shots := 0


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			_out = argument.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	if DisplayServer.get_name() == "headless":
		push_error("capture: needs a rendering display (run under Xvfb or a desktop session)")
		get_tree().quit(2)
		return
	GameState.autosave_enabled = false
	await get_tree().process_frame
	print("CAPTURE driver=%s adapter=%s" % [
		RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_api_version(),
	])
	await _capture_menus()
	await _capture_chapters()
	await _capture_overlays()
	await _capture_ending()
	Audio.shutdown()
	for tween: Tween in get_tree().get_processed_tweens():
		tween.kill()
	print("CAPTURE SUMMARY: %d shots, %d failures" % [_shots, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _capture_menus() -> void:
	GameState.reset_new_game()
	for chapter: Dictionary in Narrative.get_chapters():
		GameState.unlock_chapter(str(chapter.get("id", "")))
	await _capture_scene(MENU_SCENE, "01_main_menu", 1.0)
	await _capture_scene(CHAPTERS_SCENE, "02_chapter_select", 0.6)
	await _capture_scene(SETTINGS_SCENE, "03_settings", 0.6)


func _capture_chapters() -> void:
	var chapters: Array = Narrative.get_chapters()
	for index: int in chapters.size():
		var chapter: Dictionary = chapters[index]
		var chapter_id := str(chapter.get("id", ""))
		var room := str(chapter.get("start_room", ""))
		var game := await _spawn_game(chapter_id, room)
		if game == null:
			continue
		await _shot("%02d_chapter_%s" % [index + 1, chapter_id], 1.0)
		game.queue_free()
		await get_tree().process_frame


func _capture_overlays() -> void:
	var chapter := Narrative.get_chapter("chapter_3")
	var game := await _spawn_game("chapter_3", str(chapter.get("start_room", "lobby")))
	if game == null:
		return
	game.call("_on_action_requested", {"type": "cctv"})
	await get_tree().process_frame
	await _shot("20_cctv", 0.6)
	game.call("_on_action_requested", {"type": "cctv"})
	await get_tree().process_frame

	GameState.evidence.clear()
	for entry: Dictionary in EvidenceManager.all_entries():
		GameState.evidence.append(str(entry.get("id", "")))
	game.call("_on_action_requested", {"type": "evidence"})
	await get_tree().process_frame
	await _shot("21_evidence_journal", 0.6)
	game.call("_on_action_requested", {"type": "evidence"})
	await get_tree().process_frame

	game.call("_open_journal")
	await get_tree().process_frame
	await _shot("22_inventory_journal", 0.6)
	game.call("_open_journal")
	await get_tree().process_frame

	EntityController.set_stage(3)
	EntityController.appear(str(GameState.room_id))
	await _shot("23_entity_manifestation", 0.8)
	EntityController.withdraw()
	game.queue_free()
	await get_tree().process_frame


func _capture_ending() -> void:
	GameState.pending_ending = {
		"id": "ch5_morning",
		"chapter": "chapter_5",
		"title": "Morning",
		"epilogue": "You take the record to the street and wait for six. The rain stops before the sun does.",
		"sanity": 41.0,
		"playtime": 3725.0,
		"choices": [],
	}
	await _capture_scene(ENDING_SCENE, "30_ending_morning", 0.8)
	GameState.pending_ending = {}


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


func _spawn_game(chapter_id: String, room: String) -> Node:
	GameState.reset_new_game()
	for chapter: Dictionary in Narrative.get_chapters():
		GameState.unlock_chapter(str(chapter.get("id", "")))
	GameState.chapter_id = chapter_id
	GameState.room_id = room
	GameState.clock = "03:13"
	var packed: Resource = load(GAME_SCENE)
	if not packed is PackedScene:
		_fail("%s: game scene failed to load" % chapter_id)
		return null
	var game: Node = (packed as PackedScene).instantiate()
	add_child(game)
	await get_tree().create_timer(1.0).timeout
	return game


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
		_fail("%s: framebuffer is blank" % name)
		return
	var path := ProjectSettings.globalize_path(_out.path_join(name + ".png"))
	if image.save_png(path) != OK:
		_fail("%s: cannot write %s" % [name, path])
		return
	_shots += 1
	print("CAPTURE %s %dx%d" % [name, image.get_width(), image.get_height()])


func _has_content(image: Image) -> bool:
	# A few dozen samples are enough to reject an all-black or all-one-colour
	# frame without walking a 1600x900 image in GDScript.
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
