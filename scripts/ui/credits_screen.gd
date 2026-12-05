extends Control
## Credits. Restrained card over the hallway art with the full asset statement.

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const BG_PATH := "res://assets/textures/rooms/shak_ghat.png"

var _scroll: ScrollContainer
var _body: VBoxContainer
var _title: Label
var _back: Button
var _margin: MarginContainer
var _blocks: Array[Dictionary] = []


func _ready() -> void:
	theme = UITheme.theme()
	_build()
	_refresh()
	Loc.language_changed.connect(_on_language_changed)
	resized.connect(_apply_responsive)
	_apply_responsive()
	if DisplayServer.get_name() != "headless":
		Router.fade_in(0.5)


func _build() -> void:
	var bg := UIKit.background(BG_PATH, 0.6)
	add_child(bg)
	add_child(UIKit.dim_background(Color(0.006, 0.008, 0.010, 0.86)))
	add_child(UIKit.fog(0.08))

	_margin = UIKit.margin(160, 56, 160, 40)
	UIKit.fill(_margin)
	add_child(_margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	_margin.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	root.add_child(header)

	_title = UITheme.label("", 38, UITheme.BONE_BRIGHT, UITheme.serif())
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)

	_back = UITheme.button("", 44)
	_back.custom_minimum_size = Vector2(140, 44)
	_back.pressed.connect(_on_back)
	header.add_child(_back)

	root.add_child(UITheme.hairline(UITheme.CRIMSON_DIM, 1))

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)

	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 34)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)

	var keys := [
		"credits.role_writing",
		"credits.role_code",
		"credits.role_art",
		"credits.role_audio",
		"credits.role_engine",
		"credits.role_fonts",
		"credits.role_thanks",
	]
	for key: String in keys:
		var block := UITheme.label("", 15, UITheme.MUTED)
		block.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_theme_constant_override("line_spacing", 7)
		_body.add_child(block)
		_blocks.append({"node": block, "key": key})

	var legal := UITheme.label("", 11, UITheme.MUTED_DIM)
	legal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legal.add_theme_constant_override("line_spacing", 5)
	_body.add_child(legal)
	_blocks.append({"node": legal, "key": "credits.legal"})

	add_child(UIKit.crt())


func _refresh() -> void:
	_title.text = Loc.t("credits.title").to_upper()
	_back.text = Loc.t("credits.back").to_upper()
	for entry: Dictionary in _blocks:
		(entry["node"] as Label).text = Loc.t(str(entry["key"]))


func _apply_responsive() -> void:
	if _margin == null:
		return
	var compact := size.x < 1000
	_margin.add_theme_constant_override("margin_left", 44 if compact else 160)
	_margin.add_theme_constant_override("margin_right", 44 if compact else 160)


func _on_language_changed(_lang: String) -> void:
	_refresh()


func _on_back() -> void:
	Audio.play_ui_preset("back")
	Router.goto_scene(MENU_SCENE, 0.4, 0.6)
