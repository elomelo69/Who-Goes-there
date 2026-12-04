extends Control
## Chapter selection. Only finished chapters are playable; unavailable ones are
## shown as disabled cards rather than dead buttons.

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const BG_PATH := "res://assets/textures/rooms/title.png"

var _list: VBoxContainer
var _title: Label
var _subtitle: Label
var _back: Button
var _progress: Label
var _margin: MarginContainer
var _confirm: Control
var _confirm_title: Label
var _confirm_body: Label
var _confirm_yes: Button
var _confirm_no: Button
var _pending_chapter: String = ""


func _ready() -> void:
	theme = UITheme.theme()
	_build()
	_populate()
	_refresh()
	Loc.language_changed.connect(_on_language_changed)
	resized.connect(_apply_responsive)
	_apply_responsive()
	if DisplayServer.get_name() != "headless":
		Router.fade_in(0.5)


func _build() -> void:
	add_child(UIKit.background(BG_PATH, 0.7))
	add_child(UIKit.dim_background(Color(0.006, 0.008, 0.010, 0.84)))
	add_child(UIKit.fog(0.10))

	_margin = UIKit.margin(140, 56, 140, 44)
	UIKit.fill(_margin)
	add_child(_margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	_margin.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	root.add_child(header)

	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 4)
	header.add_child(titles)

	_title = UITheme.label("", 40, UITheme.BONE_BRIGHT, UITheme.serif())
	titles.add_child(_title)

	_subtitle = UITheme.label("", 12, UITheme.MUTED)
	titles.add_child(_subtitle)

	_back = UITheme.button("", 44)
	_back.custom_minimum_size = Vector2(140, 44)
	_back.pressed.connect(_on_back)
	header.add_child(_back)

	root.add_child(UITheme.hairline(UITheme.CRIMSON_DIM, 1))

	_progress = UITheme.label("", 12, UITheme.MUTED)
	root.add_child(_progress)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)

	add_child(UIKit.crt())
	_build_confirm()


func _build_confirm() -> void:
	_confirm = Control.new()
	UIKit.fill(_confirm)
	_confirm.visible = false
	_confirm.z_index = 20
	add_child(_confirm)
	_confirm.add_child(UIKit.dim_background(Color(0.004, 0.006, 0.008, 0.88)))

	var center := CenterContainer.new()
	UIKit.fill(center)
	_confirm.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(580, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)

	_confirm_title = UITheme.label("", 26, UITheme.BONE_BRIGHT, UITheme.serif())
	box.add_child(_confirm_title)

	_confirm_body = UITheme.label("", 14, UITheme.MUTED)
	_confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_confirm_body)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)

	_confirm_no = UITheme.button("", 46)
	_confirm_no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_no.pressed.connect(_hide_confirm)
	row.add_child(_confirm_no)

	_confirm_yes = UITheme.button("", 46)
	_confirm_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_yes.pressed.connect(_on_confirm_yes)
	row.add_child(_confirm_yes)


func _populate() -> void:
	for child in _list.get_children():
		child.queue_free()
	for chapter: Dictionary in Narrative.get_chapters():
		_list.add_child(_chapter_card(chapter))


func _chapter_card(chapter: Dictionary) -> Control:
	var card := PanelContainer.new()
	var playable := bool(chapter.get("unlocked", false)) and not bool(chapter.get("coming_soon", false)) and chapter.has("file")

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	card.add_child(row)

	var number := UITheme.label("%02d" % int(chapter.get("order", 0)), 34, UITheme.MUTED_DIM, UITheme.serif())
	number.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(number)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)

	var title := UITheme.label(Loc.t(str(chapter.get("title_key", ""))).to_upper(), 24,
		UITheme.BONE_BRIGHT if playable else UITheme.MUTED, UITheme.serif())
	info.add_child(title)

	var subtitle := UITheme.label(Loc.t(str(chapter.get("subtitle_key", ""))).to_upper(), 11, UITheme.MUTED_DIM)
	info.add_child(subtitle)

	var status := "chapters.coming_soon" if bool(chapter.get("coming_soon", false)) else "chapters.locked"
	if playable:
		var button := UITheme.button(Loc.t("chapters.play").to_upper(), 46)
		button.custom_minimum_size = Vector2(150, 46)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var chapter_id := str(chapter.get("id", "prologue"))
		button.pressed.connect(_on_play.bind(chapter_id))
		row.add_child(button)
	else:
		var state := UITheme.label(Loc.t(status).to_upper(), 11, UITheme.MUTED_DIM)
		state.custom_minimum_size = Vector2(150, 0)
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(state)

	return card


func _refresh() -> void:
	_title.text = Loc.t("chapters.title").to_upper()
	_subtitle.text = Loc.t("chapters.subtitle").to_upper()
	_back.text = Loc.t("chapters.back").to_upper()
	_confirm_title.text = Loc.t("menu.overwrite_title")
	_confirm_body.text = Loc.t("menu.overwrite_body")
	_confirm_yes.text = Loc.t("menu.replace").to_upper()
	_confirm_no.text = Loc.t("menu.cancel").to_upper()

	var ids: Array[String] = []
	for chapter: Dictionary in Narrative.get_chapters():
		if chapter.has("file"):
			for ending_id: String in Narrative.ending_ids(str(chapter.get("id", ""))):
				if not ids.has(ending_id):
					ids.append(ending_id)
	var found := 0
	for ending_id: String in ids:
		if GameState.endings.has(ending_id):
			found += 1
	_progress.text = Loc.t("chapters.endings", {"found": found, "total": ids.size()})


func _apply_responsive() -> void:
	if _margin == null:
		return
	var compact := size.x < 1000
	_margin.add_theme_constant_override("margin_left", 40 if compact else 140)
	_margin.add_theme_constant_override("margin_right", 40 if compact else 140)


func _on_play(chapter_id: String) -> void:
	if SaveManager.has_save():
		_pending_chapter = chapter_id
		_confirm.visible = true
		return
	_begin(chapter_id)


func _begin(chapter_id: String) -> void:
	GameState.reset_new_game()
	GameState.chapter_id = chapter_id
	SaveManager.delete_all()
	Audio.play_ui_preset("page")
	Router.goto_game(0.9)


func _hide_confirm() -> void:
	_confirm.visible = false
	Audio.play_ui_preset("back")


func _on_confirm_yes() -> void:
	_confirm.visible = false
	_begin(_pending_chapter)


func _on_language_changed(_lang: String) -> void:
	_refresh()
	_populate()


func _on_back() -> void:
	Audio.play_ui_preset("back")
	Router.goto_scene(MENU_SCENE, 0.4, 0.6)
