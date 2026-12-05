extends Control
## Main menu — cinematic title over the hallway, restrained crimson accents,
## drifting fog, CRT grain and an ambient bed with distant thunder.

const BG_PATH := "res://assets/textures/rooms/title.png"
const MENU_AMBIENCE := "res://assets/audio/ambience/menu_drone.wav"
const SETTINGS_SCENE := "res://scenes/ui/settings_screen.tscn"
const CREDITS_SCENE := "res://scenes/ui/credits_screen.tscn"
const FOLKLORE_SCENE := "res://scenes/ui/folklore_screen.tscn"
const CHAPTERS_SCENE := "res://scenes/ui/chapter_select.tscn"

var _bg: TextureRect
var _title: Label
var _subtitle: Label
var _studio: Label
var _clock: Label
var _clock_label: Label
var _tagline: Label
var _build_label: Label
var _footer: Label
var _warning: Label
var _save_hint: Label
var _content: VBoxContainer
var _margin: MarginContainer
var _buttons: Dictionary = {}
var _number_labels: Array[Label] = []
var _confirm: Control
var _confirm_title: Label
var _toast: Label
var _thunder_timer: Timer
var _flicker_timer: Timer
var _bg_tween: Tween


func _ready() -> void:
	theme = UITheme.theme()
	set_process_input(true)
	_build()
	_refresh()
	_apply_responsive()
	resized.connect(_apply_responsive)
	Loc.language_changed.connect(_on_language_changed)
	Settings.applied.connect(_on_settings_applied)
	Audio.play_ambience(MENU_AMBIENCE, 4.0)
	_setup_timers()
	_start_background_motion()
	if DisplayServer.get_name() != "headless":
		Router.fade_in(1.2)


func _exit_tree() -> void:
	if _thunder_timer:
		_thunder_timer.queue_free()
	if _flicker_timer:
		_flicker_timer.queue_free()
	# The drifting background loops forever; stop it when the menu is torn down
	# instead of leaving a tween holding the node after it leaves the tree.
	if _bg_tween and _bg_tween.is_valid():
		_bg_tween.kill()


# ---------------------------------------------------------------------------
# Construction
# ---------------------------------------------------------------------------

func _build() -> void:
	_bg = UIKit.background(BG_PATH, 1.35)
	_bg.pivot_offset = size * 0.5
	add_child(_bg)

	add_child(UIKit.fog(0.16))
	add_child(_left_gradient())
	add_child(UIKit.dim_background(Color(0.006, 0.008, 0.010, 0.30)))

	var crt := UIKit.crt()
	crt.material.set_shader_parameter("vignette_strength", 0.45)
	add_child(crt)

	_margin = UIKit.margin(92, 64, 92, 44)
	UIKit.fill(_margin)
	add_child(_margin)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 0)
	_margin.add_child(_content)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 24)
	_content.add_child(top)

	var title_block := VBoxContainer.new()
	title_block.add_theme_constant_override("separation", 10)
	title_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_block)

	_studio = UITheme.label("", 12, UITheme.CRIMSON)
	_studio.add_theme_constant_override("letter_spacing", 0)
	title_block.add_child(_studio)

	_title = UITheme.label("", 82, UITheme.BONE_BRIGHT, UITheme.serif())
	_title.add_theme_constant_override("line_spacing", -6)
	title_block.add_child(_title)

	var rule := ColorRect.new()
	rule.color = UITheme.CRIMSON
	rule.custom_minimum_size = Vector2(72, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	title_block.add_child(rule)

	_subtitle = UITheme.label("", 13, UITheme.MUTED)
	title_block.add_child(_subtitle)

	var clock_block := VBoxContainer.new()
	clock_block.alignment = BoxContainer.ALIGNMENT_BEGIN
	clock_block.size_flags_horizontal = Control.SIZE_SHRINK_END
	top.add_child(clock_block)

	_clock = UITheme.label("03:13", 40, UITheme.CRIMSON, UITheme.terminal())
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_block.add_child(_clock)

	_clock_label = UITheme.label("AM", 12, UITheme.MUTED)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_block.add_child(_clock_label)

	_content.add_child(UITheme.spacer(46))

	var menu_column := VBoxContainer.new()
	menu_column.add_theme_constant_override("separation", 2)
	menu_column.custom_minimum_size = Vector2(360, 0)
	menu_column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_content.add_child(menu_column)

	var entries := [
		["new_game", "menu.new_game", "01"],
		["continue", "menu.continue", "02"],
		["chapters", "menu.chapters", "03"],
		["folklore", "menu.folklore", "04"],
		["settings", "menu.settings", "05"],
		["credits", "menu.credits", "06"],
		["exit", "menu.exit", "07"],
	]
	for entry: Array in entries:
		var key := str(entry[0])
		var button := UITheme.button("", 46)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		menu_column.add_child(button)
		button.pressed.connect(_on_menu_pressed.bind(key))
		_buttons[key] = button

	_save_hint = UITheme.label("", 12, UITheme.MUTED_DIM)
	_save_hint.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	menu_column.add_child(_save_hint)

	var expand := Control.new()
	expand.size_flags_vertical = Control.SIZE_EXPAND_FILL
	expand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(expand)

	var footer_row := HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 40)
	_content.add_child(footer_row)

	var footer_left := VBoxContainer.new()
	footer_left.add_theme_constant_override("separation", 4)
	footer_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_row.add_child(footer_left)

	_tagline = UITheme.label("", 12, UITheme.MUTED)
	footer_left.add_child(_tagline)

	_build_label = UITheme.label("", 11, UITheme.MUTED_DIM)
	footer_left.add_child(_build_label)

	_footer = UITheme.label("", 11, UITheme.MUTED_DIM)
	footer_left.add_child(_footer)

	_warning = UITheme.label("", 11, UITheme.MUTED_DIM)
	_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warning.custom_minimum_size = Vector2(360, 0)
	_warning.size_flags_horizontal = Control.SIZE_SHRINK_END
	footer_row.add_child(_warning)

	_toast = UITheme.label("", 13, UITheme.CRIMSON)
	_toast.modulate.a = 0.0
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.offset_top = -130
	_toast.offset_bottom = -100
	add_child(_toast)

	_build_confirm()


func _left_gradient() -> TextureRect:
	var rect := TextureRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.004, 0.006, 0.008, 0.90),
		Color(0.004, 0.006, 0.008, 0.45),
		Color(0.004, 0.006, 0.008, 0.0),
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.0, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	rect.texture = texture
	return rect


func _build_confirm() -> void:
	_confirm = Control.new()
	_confirm.visible = false
	UIKit.fill(_confirm)
	_confirm.z_index = 20
	add_child(_confirm)

	var dim := UIKit.dim_background(Color(0.004, 0.006, 0.008, 0.86))
	_confirm.add_child(dim)

	var center := CenterContainer.new()
	UIKit.fill(center)
	_confirm.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)

	_confirm_title = UITheme.label(Loc.t("menu.overwrite_title"), 26, UITheme.BONE_BRIGHT, UITheme.serif())
	box.add_child(_confirm_title)

	var body := UITheme.label(Loc.t("menu.overwrite_body"), 14, UITheme.MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)

	var cancel := UITheme.button(Loc.t("menu.cancel"), 46)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(_hide_confirm)
	row.add_child(cancel)

	var replace := UITheme.button(Loc.t("menu.replace"), 46)
	replace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	replace.pressed.connect(_confirm_new_game)
	row.add_child(replace)


# ---------------------------------------------------------------------------
# Text / state
# ---------------------------------------------------------------------------

func _refresh() -> void:
	_studio.text = _spaced(Loc.t("app.studio") + " PRESENTS")
	_title.text = Loc.t("app.title").to_upper()
	_subtitle.text = Loc.t("app.subtitle").to_upper()
	_tagline.text = Loc.t("app.tagline")
	_build_label.text = Loc.t("app.build")
	_footer.text = Loc.t("menu.footer")
	_warning.text = Loc.t("menu.warning")
	_clock_label.text = "AM"

	var numbers := ["01", "02", "03", "04", "05", "06", "07"]
	var keys := ["new_game", "continue", "chapters", "folklore", "settings", "credits", "exit"]
	for i in keys.size():
		var button: Button = _buttons[keys[i]]
		button.text = "%s    %s" % [numbers[i], Loc.t("menu." + keys[i]).to_upper()]

	var summary := SaveManager.get_save_summary()
	var has_save := bool(summary.get("exists", false))
	_buttons["continue"].disabled = not has_save
	_buttons["continue"].tooltip_text = "" if has_save else Loc.t("menu.continue_empty")
	if has_save:
		_save_hint.text = Loc.t("menu.continue_hint", {
			"chapter": str(summary.get("chapter", "")),
			"room": str(summary.get("room", "")),
		})
		_save_hint.add_theme_color_override("font_color", UITheme.MUTED)
	else:
		_save_hint.text = Loc.t("menu.continue_empty")
		_save_hint.add_theme_color_override("font_color", UITheme.MUTED_DIM)

	if is_instance_valid(_confirm_title):
		_confirm_title.text = Loc.t("menu.overwrite_title")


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
	var width := size.x
	var compact := width < 1000
	_margin.add_theme_constant_override("margin_left", 36 if compact else 92)
	_margin.add_theme_constant_override("margin_right", 36 if compact else 92)
	_margin.add_theme_constant_override("margin_top", 36 if compact else 64)
	_margin.add_theme_constant_override("margin_bottom", 28 if compact else 44)
	_title.add_theme_font_size_override("font_size", clampi(int(width * 0.058), 40, 86))
	_clock.add_theme_font_size_override("font_size", 28 if compact else 40)
	_warning.custom_minimum_size = Vector2(0 if compact else 360, 0)
	_warning.visible = not compact


# ---------------------------------------------------------------------------
# Audio / motion
# ---------------------------------------------------------------------------

func _setup_timers() -> void:
	_thunder_timer = Timer.new()
	_thunder_timer.one_shot = true
	_thunder_timer.wait_time = randf_range(16.0, 32.0)
	add_child(_thunder_timer)
	_thunder_timer.timeout.connect(_on_thunder)
	_thunder_timer.start()

	_flicker_timer = Timer.new()
	_flicker_timer.one_shot = true
	_flicker_timer.wait_time = randf_range(6.0, 14.0)
	add_child(_flicker_timer)
	_flicker_timer.timeout.connect(_on_flicker)
	_flicker_timer.start()


func _on_thunder() -> void:
	Audio.play_sfx("res://assets/audio/sfx/thunder_far.wav", -16.0, 0.02, false)
	_thunder_timer.wait_time = randf_range(18.0, 42.0)
	_thunder_timer.start()


func _on_flicker() -> void:
	if not bool(Settings.get_value("reduce_motion")) and _title:
		var tween := create_tween()
		tween.tween_property(_title, "modulate:a", 0.55, 0.05)
		tween.tween_property(_title, "modulate:a", 1.0, 0.07)
		tween.tween_property(_title, "modulate:a", 0.7, 0.04)
		tween.tween_property(_title, "modulate:a", 1.0, 0.16)
	_flicker_timer.wait_time = randf_range(7.0, 16.0)
	_flicker_timer.start()


func _start_background_motion() -> void:
	if bool(Settings.get_value("reduce_motion")):
		return
	_bg.pivot_offset = size * 0.5
	_bg_tween = create_tween()
	_bg_tween.set_loops()
	_bg_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bg_tween.tween_property(_bg, "scale", Vector2(1.055, 1.055), 34.0)
	_bg_tween.tween_property(_bg, "scale", Vector2(1.0, 1.0), 34.0)


func _on_settings_applied() -> void:
	if _bg == null or _bg.material == null:
		return
	var material := _bg.material as ShaderMaterial
	if material:
		material.set_shader_parameter("breathing", 0.0 if bool(Settings.get_value("reduce_motion")) else 0.4)


func _on_language_changed(_lang: String) -> void:
	_refresh()


# ---------------------------------------------------------------------------
# Actions
# ---------------------------------------------------------------------------

func _on_menu_pressed(key: String) -> void:
	match key:
		"new_game":
			if SaveManager.has_save():
				_confirm.visible = true
			else:
				_start_new_game()
		"continue":
			_continue_game()
		"chapters":
			Router.goto_scene(CHAPTERS_SCENE)
		"folklore":
			Router.goto_scene(FOLKLORE_SCENE)
		"settings":
			Router.goto_scene(SETTINGS_SCENE)
		"credits":
			Router.goto_scene(CREDITS_SCENE)
		"exit":
			get_tree().quit()


func _start_new_game() -> void:
	GameState.reset_new_game()
	SaveManager.delete_all()
	# The collection opens on its first playable tale; the archived ten-chapter
	# campaign remains reachable from the collection screen.
	var playable := Episodes.playable()
	if not playable.is_empty():
		var episode: Dictionary = playable[0]
		var chapter_id := str(episode.get("chapter", ""))
		if not chapter_id.is_empty():
			var chapter := Narrative.get_chapter(chapter_id)
			GameState.chapter_id = chapter_id
			GameState.room_id = str(chapter.get("start_room", "shak_angin"))
			GameState.node_id = ""
			GameState.inventory.clear()
			Narrator.load_episode(str(episode.get("id", "")))
			print("MainMenu: starting tale %s" % chapter_id)
	Audio.play_ui_preset("page")
	Router.goto_game(0.9)


func _continue_game() -> void:
	if not SaveManager.load_game():
		_show_toast(Loc.t("sys.load_failed"))
		return
	Audio.play_ui_preset("page")
	Router.goto_game(0.9)


func _hide_confirm() -> void:
	_confirm.visible = false
	Audio.play_ui_preset("back")


func _confirm_new_game() -> void:
	_confirm.visible = false
	_start_new_game()


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(2.4)
	tween.tween_property(_toast, "modulate:a", 0.0, 0.8)
