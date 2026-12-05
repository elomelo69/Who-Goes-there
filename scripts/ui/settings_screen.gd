extends Control
## Settings screen. Reused as a full scene from the menu and embedded inside the
## pause overlay. Changes apply immediately and persist to user://settings.cfg.

signal closed

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const BG_PATH := "res://assets/textures/rooms/shak_angin.png"

var embedded: bool = false

var _labels: Dictionary = {}
var _section_labels: Array = []
var _toggles: Dictionary = {}
var _toggle_labels: Dictionary = {}
const SLIDER_LABELS := {
	"master_volume": "settings.master",
	"music_volume": "settings.music",
	"sfx_volume": "settings.sfx",
	"ambience_volume": "settings.ambience",
	"ui_volume": "settings.ui",
	"character_volume": "settings.character_voices",
	"paranormal_volume": "settings.paranormal",
	"narration_volume": "settings.narration",
	"text_speed": "settings.text",
	"horror_intensity": "settings.horror",
}

var _sliders: Dictionary = {}
var _slider_labels: Dictionary = {}
var _value_labels: Dictionary = {}
var _lang_buttons: Dictionary = {}
## setting key -> {language code: button} for the four independent tracks.
var _lang_rows: Dictionary = {}
var _narrator_preview_buttons: Dictionary = {}
var _narrator_preview_status: Label
var _hint: Label
var _back: Button
var _syncing: bool = false
var _margin: MarginContainer


func _ready() -> void:
	theme = UITheme.theme()
	_build()
	_sync_from_settings()
	_refresh_texts()
	Loc.language_changed.connect(_on_language_changed)
	resized.connect(_apply_responsive)
	_apply_responsive()


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


# ---------------------------------------------------------------------------
# Construction
# ---------------------------------------------------------------------------

func _build() -> void:
	var bg := UIKit.background(BG_PATH, 0.75)
	add_child(bg)
	add_child(UIKit.dim_background(Color(0.006, 0.008, 0.010, 0.78)))
	add_child(UIKit.fog(0.10))

	_margin = UIKit.margin(110, 54, 110, 40)
	UIKit.fill(_margin)
	add_child(_margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	_margin.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	root.add_child(header)

	var title := UITheme.label("", 40, UITheme.BONE_BRIGHT, UITheme.serif())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_labels["settings.title"] = title

	_back = UITheme.button("", 44)
	_back.custom_minimum_size = Vector2(150, 44)
	_back.pressed.connect(_on_back)
	header.add_child(_back)

	root.add_child(UITheme.hairline(UITheme.CRIMSON_DIM, 1))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 26)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)

	_build_audio(content)
	_build_display(content)
	_build_game(content)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 16)
	root.add_child(footer)

	_hint = UITheme.label("", 12, UITheme.MUTED_DIM)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_child(_hint)

	var reset := UITheme.button("", 44)
	reset.custom_minimum_size = Vector2(210, 44)
	reset.pressed.connect(_on_reset)
	footer.add_child(reset)
	_labels["settings.reset"] = reset

	add_child(UIKit.crt())


func _section(parent: VBoxContainer, key: String) -> VBoxContainer:
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", 10)
	parent.add_child(block)

	var header := UITheme.label(Loc.t(key), 12, UITheme.CRIMSON)
	block.add_child(header)
	_section_labels.append({"label": header, "key": key})
	block.add_child(UITheme.hairline(Color(0.35, 0.32, 0.29, 0.35), 1))

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	block.add_child(body)
	return body


func _slider_row(parent: VBoxContainer, key: String, minimum: float, maximum: float,
		step: float, suffix: String = "%") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	parent.add_child(row)

	var label := UITheme.label("", 15, UITheme.BONE)
	label.custom_minimum_size = Vector2(250, 0)
	row.add_child(label)
	_slider_labels[key] = {"label": label, "suffix": suffix, "key": str(SLIDER_LABELS.get(key, "settings." + key))}

	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.custom_minimum_size = Vector2(0, 44)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.add_child(slider)
	_sliders[key] = slider
	slider.value_changed.connect(_on_slider_changed.bind(key, suffix))

	var value_label := UITheme.label("", 14, UITheme.MUTED)
	value_label.custom_minimum_size = Vector2(86, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	_value_labels[key] = value_label


func _toggle_row(parent: VBoxContainer, key: String, label_key: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	parent.add_child(row)

	var label := UITheme.label(Loc.t(label_key), 15, UITheme.BONE)
	label.custom_minimum_size = Vector2(250, 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_toggle_labels[key] = {"label": label, "key": label_key}

	var button := UITheme.button("", 44)
	button.custom_minimum_size = Vector2(120, 44)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(_on_toggle.bind(key))
	row.add_child(button)
	_toggles[key] = button


func _build_audio(parent: VBoxContainer) -> void:
	var body := _section(parent, "settings.audio")
	_slider_row(body, "master_volume", 0.0, 1.0, 0.01)
	_slider_row(body, "narration_volume", 0.0, 1.0, 0.01)
	_slider_row(body, "character_volume", 0.0, 1.0, 0.01)
	_slider_row(body, "music_volume", 0.0, 1.0, 0.01)
	_slider_row(body, "ambience_volume", 0.0, 1.0, 0.01)
	_slider_row(body, "sfx_volume", 0.0, 1.0, 0.01)
	_slider_row(body, "paranormal_volume", 0.0, 1.0, 0.01)
	_slider_row(body, "ui_volume", 0.0, 1.0, 0.01)
	_build_narrator_preview(body)


func _build_display(parent: VBoxContainer) -> void:
	var body := _section(parent, "settings.display")
	_toggle_row(body, "fullscreen", "settings.fullscreen")
	_toggle_row(body, "vsync", "settings.vsync")


func _build_game(parent: VBoxContainer) -> void:
	var body := _section(parent, "settings.section_game")
	_slider_row(body, "text_speed", 10.0, 90.0, 1.0, " CPS")
	_slider_row(body, "horror_intensity", 0.1, 1.0, 0.05, "%")
	_toggle_row(body, "reduce_motion", "settings.motion")
	_toggle_row(body, "reduce_flashing", "settings.flashing")
	_toggle_row(body, "reduce_startle", "settings.reduce_startle")
	_toggle_row(body, "presence_captions", "settings.presence_captions")
	_toggle_row(body, "show_hotspots", "settings.hotspots")
	_toggle_row(body, "puzzle_hints", "settings.hints")
	_toggle_row(body, "custom_cursor", "settings.cursor")

	_toggle_row(body, "narration_autoplay", "settings.narration_autoplay")
	_toggle_row(body, "subtitles", "settings.subtitles")

	_language_row(body, "settings.ui_language", "language")
	_language_row(body, "settings.story_language", "story_language")
	_language_row(body, "settings.narration_language", "narration_language")
	_language_row(body, "settings.subtitle_language", "subtitle_language")


## One independent language track: interface, story prose, narrator voice or
## subtitles. Each track keeps its own selection.
func _language_row(parent: VBoxContainer, label_key: String, setting_key: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)

	var title := UITheme.label(Loc.t(label_key), 15, UITheme.BONE)
	title.custom_minimum_size = Vector2(250, 0)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	_toggle_labels[setting_key] = {"label": title, "key": label_key}

	var buttons: Dictionary = {}
	for code: String in ["en", "bn"]:
		var button := UITheme.button(Loc.get_language_name(code), 44)
		button.custom_minimum_size = Vector2(104, 44)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.pressed.connect(_on_track_pressed.bind(setting_key, code))
		row.add_child(button)
		buttons[code] = button
	_lang_rows[setting_key] = buttons


# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------

func _build_narrator_preview(parent: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	parent.add_child(row)

	var label := UITheme.label(Loc.t("settings.narrator_preview"), 15, UITheme.BONE)
	label.custom_minimum_size = Vector2(250, 0)
	row.add_child(label)

	var play := UITheme.button(Loc.t("settings.narrator_preview_play"), 44)
	play.custom_minimum_size = Vector2(110, 44)
	play.pressed.connect(_on_narrator_preview_play)
	row.add_child(play)
	_narrator_preview_buttons["play"] = play

	var stop := UITheme.button(Loc.t("settings.narrator_preview_stop"), 44)
	stop.custom_minimum_size = Vector2(110, 44)
	stop.pressed.connect(_on_narrator_preview_stop)
	row.add_child(stop)
	_narrator_preview_buttons["stop"] = stop

	var replay := UITheme.button(Loc.t("settings.narrator_preview_replay"), 44)
	replay.custom_minimum_size = Vector2(130, 44)
	replay.pressed.connect(_on_narrator_preview_replay)
	row.add_child(replay)
	_narrator_preview_buttons["replay"] = replay

	_narrator_preview_status = UITheme.label("", 12, UITheme.MUTED)
	_narrator_preview_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_narrator_preview_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(_narrator_preview_status)


func _on_narrator_preview_play() -> void:
	var lang := str(Settings.get_value("narration_language"))
	var nar := get_node_or_null("/root/Narrator")
	if nar and nar.has_method("play_preview"):
		if not bool(nar.call("play_preview", lang)):
			Audio.play_ui_preset("error")
		_update_narrator_preview_status()


func _on_narrator_preview_stop() -> void:
	var nar := get_node_or_null("/root/Narrator")
	if nar and nar.has_method("stop_preview"):
		nar.call("stop_preview")
	_update_narrator_preview_status()


func _on_narrator_preview_replay() -> void:
	var lang := str(Settings.get_value("narration_language"))
	var nar := get_node_or_null("/root/Narrator")
	if nar and nar.has_method("replay_preview"):
		if not bool(nar.call("replay_preview", lang)):
			Audio.play_ui_preset("error")
		_update_narrator_preview_status()


func _update_narrator_preview_status() -> void:
	if _narrator_preview_status == null:
		return
	var lang := str(Settings.get_value("narration_language"))
	var nar := get_node_or_null("/root/Narrator")
	var available := false
	if nar and nar.has_method("preview_available"):
		available = bool(nar.call("preview_available", lang))
	if available:
		_narrator_preview_status.text = Loc.t("settings.narrator_preview_available")
	else:
		_narrator_preview_status.text = Loc.t("settings.narrator_preview_unavailable")
	for key: String in _narrator_preview_buttons:
		var button: Button = _narrator_preview_buttons[key]
		button.disabled = not available and key != "stop"


func _sync_from_settings() -> void:
	_syncing = true
	for key: String in _sliders:
		var slider: HSlider = _sliders[key]
		slider.value = float(Settings.get_value(key))
		_update_value_label(key)
	for key: String in _toggles:
		_toggles[key].text = Loc.t("settings.on") if bool(Settings.get_value(key)) else Loc.t("settings.off")
	_syncing = false
	_update_language_buttons()
	_update_narrator_preview_status()


func _refresh_texts() -> void:
	for key: String in _labels:
		var node: Control = _labels[key]
		if node is Label:
			(node as Label).text = Loc.t(key).to_upper() if key != "settings.performance" else Loc.t(key)
		elif node is Button:
			(node as Button).text = Loc.t(key).to_upper()
	if _labels.has("settings.title"):
		(_labels["settings.title"] as Label).text = Loc.t("settings.title").to_upper()
	for entry: Dictionary in _section_labels:
		var label: Label = entry["label"]
		label.text = Loc.t(str(entry["key"])).to_upper()
	for key: String in _slider_labels:
		var entry: Dictionary = _slider_labels[key]
		(entry["label"] as Label).text = Loc.t(str(entry["key"])).to_upper()
	for key: String in _toggle_labels:
		var entry: Dictionary = _toggle_labels[key]
		(entry["label"] as Label).text = Loc.t(str(entry["key"])).to_upper()
	for key: String in _toggles:
		_toggles[key].text = Loc.t("settings.on") if bool(Settings.get_value(key)) else Loc.t("settings.off")
	_hint.text = Loc.t("settings.performance")
	_back.text = Loc.t("settings.back").to_upper()
	_update_language_buttons()
	_update_narrator_preview_status()


func _update_language_buttons() -> void:
	for key: String in _lang_rows:
		var buttons: Dictionary = _lang_rows[key]
		for code: String in buttons:
			var button: Button = buttons[code]
			var active := code == str(Settings.get_value(key))
			button.add_theme_color_override("font_color", UITheme.CRIMSON_GLOW if active else UITheme.MUTED)
			button.text = Loc.get_language_name(code)
	for code: String in _lang_buttons:
		var legacy: Button = _lang_buttons[code]
		var legacy_active := code == Loc.language
		legacy.add_theme_color_override("font_color", UITheme.CRIMSON_GLOW if legacy_active else UITheme.MUTED)
		legacy.text = Loc.get_language_name(code)


func _on_track_pressed(setting_key: String, code: String) -> void:
	Settings.set_value(setting_key, code)
	Audio.play_ui_preset("click")
	_update_language_buttons()
	_update_narrator_preview_status()


func _update_value_label(key: String) -> void:
	if not _value_labels.has(key):
		return
	var value := float(Settings.get_value(key))
	var entry: Dictionary = _slider_labels.get(key, {})
	var suffix := str(entry.get("suffix", ""))
	var text := ""
	if suffix == "%":
		text = "%d%%" % int(round(value * 100.0))
	else:
		text = "%d%s" % [int(round(value)), suffix]
	(_value_labels[key] as Label).text = text


func _apply_responsive() -> void:
	if _margin == null:
		return
	var compact := size.x < 1000
	_margin.add_theme_constant_override("margin_left", 40 if compact else 110)
	_margin.add_theme_constant_override("margin_right", 40 if compact else 110)
	_margin.add_theme_constant_override("margin_top", 28 if compact else 54)
	for key: String in _slider_labels:
		var label: Label = _slider_labels[key]["label"]
		label.custom_minimum_size = Vector2(150 if compact else 250, 0)


# ---------------------------------------------------------------------------
# Actions
# ---------------------------------------------------------------------------

func _on_slider_changed(value: float, key: String, suffix: String) -> void:
	if _syncing:
		return
	Settings.set_value(key, value)
	if _value_labels.has(key):
		var text := ""
		if suffix == "%":
			text = "%d%%" % int(round(value * 100.0))
		else:
			text = "%d%s" % [int(round(value)), suffix]
		(_value_labels[key] as Label).text = text


func _on_toggle(key: String) -> void:
	var next := not bool(Settings.get_value(key))
	Settings.set_value(key, next)
	_toggles[key].text = Loc.t("settings.on") if next else Loc.t("settings.off")


func _on_language_pressed(code: String) -> void:
	Settings.set_value("language", code)
	Audio.play_ui_preset("page")
	_update_language_buttons()


func _on_language_changed(_lang: String) -> void:
	_refresh_texts()


func _on_reset() -> void:
	Settings.reset_defaults()
	_sync_from_settings()
	_refresh_texts()
	Audio.play_ui_preset("back")


func _on_back() -> void:
	Audio.play_ui_preset("back")
	if embedded:
		closed.emit()
		queue_free()
	else:
		Router.goto_scene(MENU_SCENE, 0.4, 0.6)
