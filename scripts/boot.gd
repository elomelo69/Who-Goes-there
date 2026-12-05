extends Control
## Boot card. Establishes the tone before the menu and makes sure settings,
## locale and save profile are ready before any other screen runs.

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"

var _started: bool = false
var _title: Label
var _line: Label
var _studio: Label
var _hint: Label


func _ready() -> void:
	theme = UITheme.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	SaveManager.load_profile()
	Settings.apply_all()
	_build()
	for child in find_children("*", "Control", true, false):
		(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	Loc.language_changed.connect(_refresh)
	_refresh()
	if DisplayServer.get_name() != "headless":
		Router.fade_in(0.9)
		await get_tree().create_timer(3.0).timeout
		_go()
	else:
		call_deferred("_go")


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.008, 0.010, 0.012, 1.0)
	UIKit.fill(bg)
	add_child(bg)

	var glow := ColorRect.new()
	glow.color = Color(0.42, 0.06, 0.08, 0.16)
	glow.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	glow.custom_minimum_size = Vector2(760, 320)
	glow.size = Vector2(760, 320)
	glow.position = size * 0.5 - glow.size * 0.5
	add_child(glow)

	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 14)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 80
	center.offset_right = -80
	add_child(center)

	_studio = UITheme.label("", 12, UITheme.CRIMSON)
	_studio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(_studio)

	_title = UITheme.label(Loc.t("app.title"), 54, UITheme.BONE_BRIGHT, UITheme.serif())
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(_title)

	var rule := ColorRect.new()
	rule.color = UITheme.CRIMSON_DIM
	rule.custom_minimum_size = Vector2(64, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(rule)

	_line = UITheme.label("", 15, UITheme.MUTED)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(_line)

	_hint = UITheme.label("", 11, UITheme.MUTED_DIM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_top = -80
	_hint.offset_bottom = -52
	_hint.offset_left = -300
	_hint.offset_right = 300
	add_child(_hint)

	add_child(UIKit.crt())


func _refresh(_lang: String = "") -> void:
	_studio.text = _spaced(Loc.t("app.studio") + " PRESENTS")
	_line.text = Loc.t("boot.line")
	_hint.text = Loc.t("boot.skip")


func _spaced(text: String) -> String:
	var out := ""
	for i in text.length():
		out += text[i]
		if i < text.length() - 1:
			out += " "
	return out


func _go() -> void:
	if _started:
		return
	_started = true
	Router.goto_scene(MENU_SCENE, 0.6, 1.1)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_go()
	elif event.is_action_pressed("ui_accept"):
		_go()
