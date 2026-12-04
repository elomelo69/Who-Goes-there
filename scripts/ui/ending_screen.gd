extends Control
## Ending screen. Presents the outcome, its epilogue and a quiet summary of the
## session, then returns the player to the menu or restarts the prologue.

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const BG_PATH := "res://assets/textures/rooms/title.png"

var _ending: Dictionary = {}
var _eyebrow: Label
var _title: Label
var _epilogue: Label
var _epilogue_label: Label
var _stats_row: HBoxContainer
var _endings_label: Label
var _menu_button: Button
var _continue_button: Button
var _retry_button: Button
var _margin: MarginContainer
var _stats: Array[Dictionary] = []


func _ready() -> void:
	theme = UITheme.theme()
	_ending = GameState.pending_ending.duplicate(true)
	if _ending.is_empty():
		_ending = {
			"id": "unknown",
			"title": Loc.t("ending.title"),
			"epilogue": Loc.t("journal.empty"),
			"sanity": GameState.sanity,
			"playtime": GameState.playtime,
			"choices": [],
			"chapter": GameState.chapter_id,
		}
	_build()
	_refresh()
	Loc.language_changed.connect(_on_language_changed)
	resized.connect(_apply_responsive)
	_apply_responsive()

	Audio.stop_ambience(1.6)
	Audio.play_sfx("res://assets/audio/sfx/ending_swell.wav", -7.0, 0.0, false)
	if DisplayServer.get_name() != "headless":
		Router.fade_in(1.2)


func _build() -> void:
	add_child(UIKit.background(BG_PATH, 0.55))
	add_child(_red_wash())
	add_child(UIKit.dim_background(Color(0.005, 0.007, 0.009, 0.80)))
	add_child(UIKit.fog(0.12))

	_margin = UIKit.margin(150, 64, 150, 48)
	UIKit.fill(_margin)
	add_child(_margin)

	var root := VBoxContainer.new()
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 14)
	_margin.add_child(root)

	var top_spacer := Control.new()
	top_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_spacer)

	_eyebrow = UITheme.label("", 12, UITheme.CRIMSON)
	_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_eyebrow)

	_title = UITheme.label("", 54, UITheme.BONE_BRIGHT, UITheme.serif())
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_title)

	var rule := ColorRect.new()
	rule.color = UITheme.CRIMSON_DIM
	rule.custom_minimum_size = Vector2(80, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(rule)

	_epilogue_label = UITheme.label("", 11, UITheme.MUTED)
	_epilogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_epilogue_label)

	_epilogue = UITheme.label("", 17, UITheme.BONE)
	_epilogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_epilogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_epilogue.add_theme_constant_override("line_spacing", 9)
	_epilogue.custom_minimum_size = Vector2(760, 0)
	_epilogue.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(_epilogue)

	root.add_child(UITheme.spacer(18))

	_stats_row = HBoxContainer.new()
	_stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_stats_row.add_theme_constant_override("separation", 56)
	root.add_child(_stats_row)

	_endings_label = UITheme.label("", 12, UITheme.MUTED)
	_endings_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_endings_label)

	root.add_child(UITheme.spacer(26))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	root.add_child(buttons)

	_menu_button = UITheme.button("", 50)
	_menu_button.custom_minimum_size = Vector2(300, 50)
	_menu_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_button.pressed.connect(_on_menu)
	buttons.add_child(_menu_button)

	_continue_button = UITheme.button("", 50)
	_continue_button.custom_minimum_size = Vector2(320, 50)
	_continue_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_button.pressed.connect(_on_continue)
	buttons.add_child(_continue_button)

	_retry_button = UITheme.button("", 50)
	_retry_button.custom_minimum_size = Vector2(300, 50)
	_retry_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_retry_button.pressed.connect(_on_retry)
	buttons.add_child(_retry_button)

	var bottom_spacer := Control.new()
	bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom_spacer)

	add_child(UIKit.crt())


func _red_wash() -> TextureRect:
	var rect := TextureRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.42, 0.05, 0.07, 0.30),
		Color(0.24, 0.02, 0.04, 0.10),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	rect.texture = texture
	return rect


func _refresh() -> void:
	_eyebrow.text = _spaced(Loc.t("ending.title").to_upper())
	_title.text = str(_ending.get("title", "")).to_upper()
	_epilogue_label.text = Loc.t("ending.epilogue").to_upper()
	_epilogue.text = str(_ending.get("epilogue", ""))
	_menu_button.text = Loc.t("ending.menu").to_upper()
	_retry_button.text = Loc.t("ending.retry").to_upper()
	var next_chapter := _next_chapter()
	if not next_chapter.is_empty():
		_continue_button.text = (Loc.t("ending.continue") + " — " + Narrative.get_chapter_title(next_chapter)).to_upper()
	else:
		_continue_button.text = Loc.t("ending.continue").to_upper()
	_continue_button.visible = not next_chapter.is_empty()

	for child in _stats_row.get_children():
		child.queue_free()
	_stats.clear()
	_add_stat(Loc.t("ending.time"), _format_time(float(_ending.get("playtime", 0.0))))
	_add_stat(Loc.t("ending.sanity"), "%d%%" % int(round(float(_ending.get("sanity", 0.0)))))
	var choice_count: int = (_ending.get("choices", []) as Array).size()
	_add_stat(Loc.t("ending.decisions"), str(choice_count))

	var chapter := str(_ending.get("chapter", "prologue"))
	var ids := Narrative.ending_ids(chapter)
	var found := 0
	for ending_id: String in ids:
		if GameState.endings.has(ending_id):
			found += 1
	_endings_label.text = Loc.t("ending.endings_found", {"found": found, "total": ids.size()})


func _add_stat(label_text: String, value_text: String) -> void:
	var block := VBoxContainer.new()
	block.alignment = BoxContainer.ALIGNMENT_CENTER
	block.add_theme_constant_override("separation", 2)
	_stats_row.add_child(block)

	var value := UITheme.label(value_text, 30, UITheme.BONE_BRIGHT, UITheme.terminal())
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	block.add_child(value)

	var caption := UITheme.label(label_text.to_upper(), 10, UITheme.MUTED)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	block.add_child(caption)


func _format_time(seconds: float) -> String:
	var minutes := int(seconds / 60.0)
	var secs := int(seconds) % 60
	if minutes <= 0:
		return "%dS" % secs
	return "%d:%02d" % [minutes, secs]


func _spaced(text: String) -> String:
	var out := ""
	for i in text.length():
		out += text[i]
		if i < text.length() - 1:
			out += " "
	return out


func _apply_responsive() -> void:
	if _margin == null:
		return
	var compact := size.x < 1000
	_margin.add_theme_constant_override("margin_left", 40 if compact else 150)
	_margin.add_theme_constant_override("margin_right", 40 if compact else 150)
	_title.add_theme_font_size_override("font_size", 36 if compact else 54)
	_stats_row.add_theme_constant_override("separation", 26 if compact else 56)
	_epilogue.custom_minimum_size = Vector2(0 if compact else 760, 0)
	_menu_button.custom_minimum_size = Vector2(200 if compact else 300, 50)
	_continue_button.custom_minimum_size = Vector2(240 if compact else 320, 50)
	_retry_button.custom_minimum_size = Vector2(200 if compact else 300, 50)


func _on_language_changed(_lang: String) -> void:
	_refresh()


func _on_menu() -> void:
	GameState.pending_ending = {}
	Router.goto_menu(0.8)


func _next_chapter() -> String:
	var current := str(_ending.get("chapter", ""))
	var next_chapter := ""
	if current == "prologue":
		next_chapter = "chapter_2"
	elif current == "chapter_2":
		next_chapter = "chapter_3"
	elif current == "chapter_3":
		next_chapter = "chapter_4"
	elif current == "chapter_4":
		next_chapter = "chapter_5"
	if next_chapter.is_empty():
		return ""
	if not Narrative.get_chapter(next_chapter).has("file"):
		return ""
	if not GameState.unlocked_chapters.has(next_chapter):
		return ""
	return next_chapter


func _on_continue() -> void:
	var next_chapter := _next_chapter()
	if next_chapter.is_empty():
		return
	GameState.begin_chapter(next_chapter)
	Audio.play_ui_preset("page")
	Router.goto_game(1.0)


func _on_retry() -> void:
	GameState.pending_ending = {}
	GameState.reset_new_game()
	SaveManager.delete_all()
	Audio.play_ui_preset("page")
	Router.goto_game(1.0)
