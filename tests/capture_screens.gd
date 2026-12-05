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
var _only := ""
var _failures := 0
var _shots := 0


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			_out = argument.trim_prefix("--out=")
		elif argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=")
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
	if _only == "signature":
		# A real UI scene first: the first game draw after startup is black on GL.
		await _capture_menus()
		await _capture_folk_signature()
		print("CAPTURE SUMMARY: %d shots, %d failures" % [_shots, _failures])
		get_tree().quit(1 if _failures > 0 else 0)
		return
	await _capture_menus()
	await _capture_chapters()
	await _capture_rooms()
	await _capture_episode_narration()
	await _capture_overlays()
	await _capture_folk_signature()
	await _capture_interactive_horror()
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


## Room plates worth a picture. Chapter start rooms alone miss the caretaker
## wing, which is where most of the environment work lives.
const ROOM_SHOTS := [
	["prologue", "bedroom"], ["chapter_2", "living_room"], ["chapter_2", "kitchen"],
	["chapter_2", "bathroom"], ["chapter_2", "corridor"], ["chapter_3", "lobby"],
	["chapter_3", "security_office"], ["chapter_3", "plant_room"], ["chapter_4", "stairwell"],
	["chapter_4", "archive"], ["chapter_5", "sealed_4a"], ["chapter_5", "flat_4b"],
	["chapter_6", "basement_plant_stair"], ["chapter_6", "flooded_corridor"],
	["chapter_6", "generator_room"], ["chapter_6", "underground_store"],
	["chapter_6", "maintenance_office"], ["chapter_6", "sealed_tunnel"],
	["chapter_7", "forgotten_floor"], ["chapter_7", "old_caretaker_flat"],
	["chapter_7", "records_office"], ["chapter_7", "communal_room"],
	["chapter_7", "child_bedroom"], ["chapter_8", "endless_corridor"],
	["chapter_8", "repeating_stair"], ["chapter_8", "inverted_apartment"],
	["chapter_8", "distorted_office"], ["chapter_8", "false_exit"],
	["chapter_8", "anomaly_chamber"],
	["episode_01", "nishir_ghar"], ["episode_01", "nishir_uthon"],
	["episode_01", "nishir_pukur"],
	["folk_01", "shak_angin"], ["folk_01", "shak_kitchen"],
	["folk_01", "shak_ghar"], ["folk_01", "shak_ghat"],
]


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


## The narrator's subtitle band, captured on the real episode scene with the
## text-only fallback (no voice recordings exist yet).
func _capture_episode_narration() -> void:
	Settings.set_value("subtitles", true)
	var game := await _spawn_game("folk_01", "shak_angin")
	if game == null:
		return
	Narrator.say("shk_n_open")
	await _shot("13_episode_narration", 1.4)
	Narrator.cancel()
	game.queue_free()
	await get_tree().process_frame


func _capture_rooms() -> void:
	for i: int in ROOM_SHOTS.size():
		var entry: Array = ROOM_SHOTS[i]
		var game := await _spawn_game(str(entry[0]), str(entry[1]))
		if game == null:
			continue
		# The chapter starts itself in its own room, so force the room this shot
		# is actually about and let the light pass settle.
		if game.has_method("_display_room"):
			game.call("_display_room", str(entry[1]))
		await get_tree().create_timer(1.4).timeout
		await _shot("10_room_%02d_%s" % [i + 1, str(entry[1])], 0.0)
		game.queue_free()
		await get_tree().process_frame


func _capture_overlays() -> void:
	var chapter := Narrative.get_chapter("chapter_3")
	var start_room := str(chapter.get("start_room", "lobby"))

	var cctv_game := await _spawn_game("chapter_3", start_room)
	if cctv_game != null:
		cctv_game.call("_on_action_requested", {"type": "cctv"})
		await get_tree().create_timer(0.9).timeout
		await _shot("20_cctv", 0.0)
		cctv_game.queue_free()
		await get_tree().process_frame

	var evidence_game := await _spawn_game("chapter_3", start_room)
	if evidence_game != null:
		# Spawning resets the run, so the evidence has to be seeded afterwards.
		GameState.evidence.clear()
		for entry: Dictionary in EvidenceManager.all_entries():
			GameState.evidence.append(str(entry.get("id", "")))
		evidence_game.call("_on_action_requested", {"type": "evidence"})
		await get_tree().create_timer(0.9).timeout
		await _shot("21_evidence_journal", 0.0)
		evidence_game.queue_free()
		await get_tree().process_frame

	var journal_game := await _spawn_game("chapter_3", start_room)
	if journal_game != null:
		journal_game.call("_open_journal")
		await get_tree().create_timer(0.9).timeout
		await _shot("22_inventory_journal", 0.0)
		journal_game.queue_free()
		await get_tree().process_frame

	var entity_game := await _spawn_game("chapter_3", start_room)
	if entity_game != null:
		EntityController.set_stage(3)
		EntityController.appear(str(GameState.room_id))
		await get_tree().create_timer(1.2).timeout
		await _shot("23_entity_manifestation", 0.0)
		EntityController.withdraw()
		entity_game.queue_free()
		await get_tree().process_frame


func _capture_folk_signature() -> void:
	var game := await _spawn_game("folk_01", "shak_angin")
	if game != null:
		game.call("_display_room", "shak_angin")
		await get_tree().create_timer(1.2).timeout
		await _shot("40_variant_courtyard", 0.0)
		game.call("_open_memory", "shk_mem_photo")
		await get_tree().create_timer(1.4).timeout
		await _shot("41_memory_photo", 0.0)
		game.queue_free()
		await get_tree().process_frame

	var listen_game := await _spawn_game("folk_01", "shak_angin")
	if listen_game != null:
		listen_game.call("_open_listen")
		await get_tree().create_timer(1.1).timeout
		await _shot("42_listen_trial", 0.0)
		listen_game.queue_free()
		await get_tree().process_frame

	GameState.reset_new_game()
	for chapter: Dictionary in Narrative.get_chapters():
		GameState.unlock_chapter(str(chapter.get("id", "")))
	for ending_id: String in ["shk_exposed", "shk_wrong", "shk_bargain"]:
		GameState.unlock_ending(ending_id)
	GameState.toggle_bookmark("folk_01")
	await _capture_scene(CHAPTERS_SCENE, "43_storybook_marks", 1.0)
	GameState.toggle_bookmark("folk_01")


func _capture_interactive_horror() -> void:
	var chapter := Narrative.get_chapter("chapter_3")
	var start_room := str(chapter.get("start_room", "lobby"))

	var puzzles := ["p_lock_kitchen", "p_breaker_balance", "p_mirror_observe", "p_doc_match",
		"p_underground_power", "p_flood_pump", "p_tenancy_pairs", "p_drawings", "p_child_dial", "p_core_sigil"]
	for i: int in puzzles.size():
		var puzzle_id := str(puzzles[i])
		var game := await _spawn_game("chapter_3", start_room)
		if game == null:
			continue
		game.call("_open_puzzle", puzzle_id)
		await get_tree().create_timer(1.0).timeout
		await _shot("24_puzzle_%02d_%s" % [i + 1, puzzle_id], 0.0)
		game.queue_free()
		await get_tree().process_frame

	var sequence_game := await _spawn_game("chapter_3", start_room)
	if sequence_game != null:
		sequence_game.call("_open_sequence", "seq_mirror_room")
		await get_tree().create_timer(1.0).timeout
		await _shot("25_sequence_narration", 0.0)
		var overlay: Variant = sequence_game.get("_sequence")
		if overlay != null and is_instance_valid(overlay):
			overlay.call("_on_continue")
			await get_tree().create_timer(0.8).timeout
			await _shot("26_sequence_observe", 0.0)
			overlay.call("_on_continue")
			await get_tree().create_timer(0.8).timeout
			await _shot("27_sequence_decision", 0.0)
		sequence_game.queue_free()
		await get_tree().process_frame

	var ch7_game := await _spawn_game("chapter_7", "old_caretaker_flat")
	if ch7_game != null:
		ch7_game.call("_open_sequence", "seq_waiting_decades")
		await get_tree().create_timer(1.0).timeout
		await _shot("28_sequence_seven_narration", 0.0)
		var seven_overlay: Variant = ch7_game.get("_sequence")
		if seven_overlay != null and is_instance_valid(seven_overlay):
			seven_overlay.call("_on_continue")
			await get_tree().create_timer(0.8).timeout
			await _shot("29_sequence_seven_observe", 0.0)
			seven_overlay.call("_on_continue")
			await get_tree().create_timer(0.8).timeout
			await _shot("30_sequence_seven_decision", 0.0)
		ch7_game.queue_free()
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
	await _capture_scene(ENDING_SCENE, "31_ending_morning", 0.8)
	GameState.pending_ending = {
		"id": "ch8_witness",
		"chapter": "chapter_8",
		"title": "The Witness",
		"epilogue": "You write it down in one sitting. The building listens, and for the first time in fifty-two years it is the one that is afraid.",
		"sanity": 22.0,
		"playtime": 7420.0,
		"choices": [],
	}
	await _capture_scene(ENDING_SCENE, "32_ending_ch8_witness", 0.8)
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
	# The opening chapter card holds the screen for about 3.5 seconds. Shooting
	# before it clears photographs the title card, not the room.
	await get_tree().create_timer(4.0).timeout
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
