extends Control
## Pause overlay. Runs while the tree is paused, embeds the settings screen and
## keeps saving explicit.

signal resumed
signal save_requested
signal menu_requested
signal quit_requested

const SETTINGS_SCENE := "res://scenes/ui/settings_screen.tscn"

var _settings: Control
var _title: Label
var _subtitle: Label
var _buttons: Dictionary = {}
var _panel: PanelContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UITheme.theme()
	modulate.a = 0.0
	_build()
	_refresh()
	Loc.language_changed.connect(_on_language_changed)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.18)
	var resume: Button = _buttons.get("resume")
	if resume:
		resume.call_deferred("grab_focus")


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _build() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	var dim := ColorRect.new()
	dim.color = Color(0.004, 0.006, 0.008, 0.80)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.fill(dim)
	add_child(dim)

	var centre := CenterContainer.new()
	UIKit.fill(centre)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(560, 0)
	_panel.add_theme_stylebox_override("panel", _panel_style())
	centre.add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	_panel.add_child(root)

	_title = UITheme.label("", 38, UITheme.BONE_BRIGHT, UITheme.serif())
	root.add_child(_title)

	_subtitle = UITheme.label("", 11, UITheme.MUTED_DIM)
	root.add_child(_subtitle)

	root.add_child(UITheme.spacer(10))
	root.add_child(UITheme.hairline(Color(0.72, 0.20, 0.23, 0.28), 1))
	root.add_child(UITheme.spacer(8))

	var entries := [
		["resume", "pause.resume", true],
		["save", "pause.save", true],
		["settings", "pause.settings", true],
		["menu", "pause.menu", true],
		["quit", "pause.quit", true],
	]
	for entry: Array in entries:
		var key := str(entry[0])
		var button := UITheme.button("", 48)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_on_pressed.bind(key))
		root.add_child(button)
		_buttons[key] = button

	add_child(UIKit.crt())


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.024, 0.029, 0.034, 0.98)
	style.border_color = Color(0.72, 0.20, 0.23, 0.35)
	style.border_width_left = 2
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.content_margin_left = 34
	style.content_margin_right = 34
	style.content_margin_top = 28
	style.content_margin_bottom = 26
	return style


func _refresh() -> void:
	_title.text = Loc.t("pause.title").to_upper()
	_subtitle.text = Narrative.get_chapter_title(GameState.chapter_id, true)
	for key: String in _buttons:
		(_buttons[key] as Button).text = Loc.t("pause." + key).to_upper()


func _on_pressed(key: String) -> void:
	match key:
		"resume":
			resumed.emit()
		"save":
			save_requested.emit()
			Audio.play_ui_preset("page")
		"settings":
			_open_settings()
		"menu":
			menu_requested.emit()
		"quit":
			quit_requested.emit()


func _open_settings() -> void:
	if _settings and is_instance_valid(_settings):
		return
	var scene: PackedScene = load(SETTINGS_SCENE)
	if scene == null:
		return
	_settings = scene.instantiate()
	_settings.embedded = true
	add_child(_settings)
	_settings.closed.connect(func() -> void:
		_settings = null
	)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _settings and is_instance_valid(_settings):
			_settings.queue_free()
			_settings = null
		else:
			resumed.emit()


func _on_language_changed(_lang: String) -> void:
	_refresh()
