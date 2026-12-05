extends Control
## Lok Kotha title screen. One collection, one playable tale, no archive of the
## discontinued apartment campaign.

const BG_PATH := "res://assets/textures/rooms/shak_ghat.png"
const MENU_AMBIENCE := "res://assets/audio/ambience/rain_loop.wav"
const SETTINGS_SCENE := "res://scenes/ui/settings_screen.tscn"
const CREDITS_SCENE := "res://scenes/ui/credits_screen.tscn"
const FOLKLORE_SCENE := "res://scenes/ui/folklore_screen.tscn"
const CHAPTERS_SCENE := "res://scenes/ui/chapter_select.tscn"

var _bg: TextureRect
var _title: Label
var _subtitle: Label
var _tagline: Label
var _eyebrow: Label
var _build_label: Label
var _footer: Label
var _warning: Label
var _save_hint: Label
var _content: VBoxContainer
var _margin: MarginContainer
var _buttons: Dictionary = {}
var _confirm: Control
var _toast: Label
var _flicker_timer: Timer
var _bg_tween: Tween


func _ready() -> void:
	theme = UITheme.theme()
	_build()
	_refresh()
	_apply_responsive()
	resized.connect(_apply_responsive)
	Loc.language_changed.connect(_on_language_changed)
	Settings.applied.connect(_on_settings_applied)
	Audio.play_ambience(MENU_AMBIENCE, 4.0)
	_setup_flicker()
	_start_background_motion()
	if DisplayServer.get_name() != "headless":
		Router.fade_in(1.2)


func _exit_tree() -> void:
	if _flicker_timer:
		_flicker_timer.queue_free()
	if _bg_tween and _bg_tween.is_valid():
		_bg_tween.kill()


func _build() -> void:
	_bg = UIKit.background(BG_PATH, 1.22)
	_bg.pivot_offset = size * 0.5
	add_child(_bg)
	add_child(UIKit.fog(0.16))
	add_child(_left_gradient())
	add_child(UIKit.dim_background(Color(0.006, 0.008, 0.010, 0.34)))
	var crt := UIKit.crt()
	crt.material.set_shader_parameter("vignette_strength", 0.44)
	add_child(crt)

	_margin = UIKit.margin(92, 60, 92, 42)
	UIKit.fill(_margin)
	add_child(_margin)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 0)
	_margin.add_child(_content)

	_eyebrow = UITheme.label("", 11, UITheme.CRIMSON)
	_content.add_child(_eyebrow)

	_title = UITheme.label("", 86, UITheme.BONE_BRIGHT, UITheme.serif())
	_title.add_theme_constant_override("line_spacing", -6)
	_content.add_child(_title)

	var rule := ColorRect.new()
	rule.color = UITheme.CRIMSON
	rule.custom_minimum_size = Vector2(72, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_content.add_child(rule)

	_tagline = UITheme.label("", 16, UITheme.BONE, UITheme.serif())
	_tagline.add_theme_constant_override("line_spacing", 6)
	_content.add_child(_tagline)

	_subtitle = UITheme.label("", 11, UITheme.MUTED)
	_content.add_child(_subtitle)

	_content.add_child(UITheme.spacer(40))

	var menu_column := VBoxContainer.new()
	menu_column.add_theme_constant_override("separation", 2)
	menu_column.custom_minimum_size = Vector2(390, 0)
	menu_column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_content.add_child(menu_column)

	var entries := [
		["new_game", "menu.begin", "01"],
		["continue", "menu.continue", "02"],
		["chapters", "menu.collection", "03"],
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

	_build_label = UITheme.label("", 10, UITheme.MUTED_DIM)
	footer_left.add_child(_build_label)

	_footer = UITheme.label("", 10, UITheme.MUTED_DIM)
	footer_left.add_child(_footer)

	_warning = UITheme.label("", 11, UITheme.MUTED_DIM)
	_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warning.custom_minimum_size = Vector2(380, 0)
	_warning.size_flags_horizontal = Control.SIZE_SHRINK_END
	footer_row.add_child(_warning)

	_toast = UITheme.label("", 13, UITheme.CRIMSON)
	_toast.modulate.a = 0.0
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.offset_top = -128
	_toast.offset_bottom = -98
	add_child(_toast)

	_build_confirm()


func _left_gradient() -> TextureRect:
	var rect := TextureRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.004, 0.006, 0.008, 0.94),
		Color(0.004, 0.006, 0.008, 0.60),
		Color(0.004, 0.006, 0.008, 0.02),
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
	_confirm.add_child(UIKit.dim_background(Color(0.004, 0.006, 0.008, 0.88)))

	var center := CenterContainer.new()
	UIKit.fill(center)
	_confirm.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)

	var title := UITheme.label(Loc.t("menu.overwrite_title"), 26, UITheme.BONE_BRIGHT, UITheme.serif())
	title.name = "ConfirmTitle"
	box.add_child(title)

	var body := UITheme.label(Loc.t("menu.overwrite_body"), 14, UITheme.MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.name = "ConfirmBody"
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


func _refresh() -> void:
	_eyebrow.text = Loc.t("app.presentation").to_upper()
	_title.text = Loc.t("app.title")
	_subtitle.text = Loc.t("app.subtitle").to_upper()
	_tagline.text = Loc.t("app.tagline")
	_build_label.text = Loc.t("app.build")
	_footer.text = Loc.t("menu.footer")
	_warning.text = Loc.t("menu.warning")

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

	var confirm_title := _confirm.find_child("ConfirmTitle", true, false)
	if confirm_title is Label:
		(confirm_title as Label).text = Loc.t("menu.overwrite_title")
	var confirm_body := _confirm.find_child("ConfirmBody", true, false)
	if confirm_body is Label:
		(confirm_body as Label).text = Loc.t("menu.overwrite_body")


func _apply_responsive() -> void:
	if _margin == null:
		return
	var width := size.x
	var compact := width < 1000
	_margin.add_theme_constant_override("margin_left", 36 if compact else 92)
	_margin.add_theme_constant_override("margin_right", 36 if compact else 92)
	_margin.add_theme_constant_override("margin_top", 36 if compact else 60)
	_margin.add_theme_constant_override("margin_bottom", 28 if compact else 42)
	_title.add_theme_font_size_override("font_size", clampi(int(width * 0.058), 44, 88))
	_warning.custom_minimum_size = Vector2(0 if compact else 380, 0)
	_warning.visible = not compact


func _setup_flicker() -> void:
	_flicker_timer = Timer.new()
	_flicker_timer.one_shot = true
	_flicker_timer.wait_time = randf_range(8.0, 16.0)
	add_child(_flicker_timer)
	_flicker_timer.timeout.connect(_on_flicker)
	_flicker_timer.start()


func _on_flicker() -> void:
	if not bool(Settings.get_value("reduce_motion")) and _title:
		var tween := create_tween()
		tween.tween_property(_title, "modulate:a", 0.55, 0.05)
		tween.tween_property(_title, "modulate:a", 1.0, 0.07)
		tween.tween_property(_title, "modulate:a", 0.7, 0.04)
		tween.tween_property(_title, "modulate:a", 1.0, 0.16)
	_flicker_timer.wait_time = randf_range(9.0, 19.0)
	_flicker_timer.start()


func _start_background_motion() -> void:
	if bool(Settings.get_value("reduce_motion")):
		return
	_bg.pivot_offset = size * 0.5
	_bg_tween = create_tween()
	_bg_tween.set_loops()
	_bg_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bg_tween.tween_property(_bg, "scale", Vector2(1.045, 1.045), 38.0)
	_bg_tween.tween_property(_bg, "scale", Vector2(1.0, 1.0), 38.0)


func _on_settings_applied() -> void:
	if _bg == null or _bg.material == null:
		return
	var material := _bg.material as ShaderMaterial
	if material:
		material.set_shader_parameter("breathing", 0.0 if bool(Settings.get_value("reduce_motion")) else 0.4)


func _on_language_changed(_lang: String) -> void:
	_refresh()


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
	var chapter := Narrative.get_chapter(GameState.START_CHAPTER)
	GameState.chapter_id = GameState.START_CHAPTER
	GameState.room_id = str(chapter.get("start_room", GameState.START_ROOM))
	GameState.node_id = ""
	Narrator.load_episode(GameState.START_CHAPTER)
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
