extends Control
## Collection of Tales.
##
## The anthology (eight public-domain adaptations) comes first, with author,
## source and rights shown on every card; drafts are visible but cannot be
## entered. The preserved WHO GOES THERE? campaign follows in an archive
## section so nothing from the earlier phases is lost.

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const BG_PATH := "res://assets/textures/rooms/title.png"
const FOLKLORE_SCENE := "res://scenes/ui/folklore_screen.tscn"

var _list: VBoxContainer
var _title: Label
var _subtitle: Label
var _back: Button
var _glossary: Button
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
	_animate_book()


func _build() -> void:
	add_child(UIKit.background(BG_PATH, 0.7))
	add_child(UIKit.dim_background(Color(0.006, 0.008, 0.010, 0.86)))
	add_child(UIKit.fog(0.10))

	_margin = UIKit.margin(120, 52, 120, 40)
	UIKit.fill(_margin)
	add_child(_margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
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
	_glossary = UITheme.button("", 44)
	_glossary.custom_minimum_size = Vector2(180, 44)
	_glossary.pressed.connect(_on_glossary)
	header.add_child(_glossary)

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
	_list.modulate.a = 0.0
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
	_list.add_child(_section_heading(Loc.t("collection.anthology_heading"), Loc.t("collection.subtitle")))
	for episode: Dictionary in Episodes.all():
		_list.add_child(_episode_card(episode))

	if _all_endings_found():
		_list.add_child(_hidden_page())

	_list.add_child(_spacer(12))
	_list.add_child(_section_heading(Loc.t("collection.archive"), Loc.t("collection.archive_note")))
	for chapter: Dictionary in Narrative.get_chapters():
		var chapter_id := str(chapter.get("id", ""))
		if chapter_id.is_empty() or (not chapter_id.begins_with("chapter_") and chapter_id != "prologue"):
			continue
		_list.add_child(_archive_card(chapter))


func _section_heading(title_text: String, note: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	var heading := UITheme.label(title_text.to_upper(), 20, UITheme.BONE_BRIGHT, UITheme.serif())
	box.add_child(heading)
	var line := UITheme.label(note, 12, UITheme.MUTED_DIM)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(line)
	return box


func _spacer(height: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	return c


func _cover(path: String) -> TextureRect:
	var rect := TextureRect.new()
	rect.custom_minimum_size = Vector2(236, 133)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if ResourceLoader.exists(path):
		rect.texture = load(path)
	return rect


func _title_text(key: String) -> String:
	return Loc.t(key)


## One anthology entry: cover, bilingual title, author/source/rights and either
## an entry button or an explicit in-development state.
func _episode_card(episode: Dictionary) -> Control:
	var card := PanelContainer.new()
	var playable := str(episode.get("status", "draft")) == "playable"

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	card.add_child(row)

	row.add_child(_cover(str(episode.get("cover", ""))))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	info.add_child(top)

	var number := UITheme.label("%02d" % int(episode.get("order", 0)), 22, UITheme.MUTED_DIM, UITheme.serif())
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(number)

	var title := UITheme.label(_title_text(str(episode.get("title_key", ""))).to_upper(), 23,
		UITheme.BONE_BRIGHT if playable else UITheme.MUTED, UITheme.serif())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	var kind_key := "collection.kind." + str(episode.get("classification", "literary_adaptation"))
	var kind := UITheme.label(Loc.t(kind_key).to_upper(), 10,
		UITheme.CRIMSON_GLOW if playable else UITheme.MUTED_DIM)
	kind.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(kind)

	var author := _author_line(episode)
	info.add_child(author)

	var synopsis := UITheme.label(Loc.t(str(episode.get("synopsis_key", ""))), 13, UITheme.MUTED)
	synopsis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(synopsis)

	if playable:
		var meta := HBoxContainer.new()
		meta.add_theme_constant_override("separation", 16)
		info.add_child(meta)
		var duration := UITheme.label(Loc.t(str(episode.get("duration_key", ""))).to_upper(), 10, UITheme.MUTED_DIM)
		meta.add_child(duration)
		var chapter_id := str(episode.get("chapter", ""))
		var endings := Narrative.ending_ids(chapter_id)
		var found := 0
		for ending_id: String in endings:
			if GameState.endings.has(ending_id):
				found += 1
		var endings_label := UITheme.label(
			"%s %d / %d" % [Loc.t("collection.endings"), found, endings.size()], 10, UITheme.MUTED_DIM)
		meta.add_child(endings_label)
		var read := _read_percent(chapter_id)
		meta.add_child(UITheme.label(Loc.t("collection.progress") % read, 10, UITheme.MUTED_DIM))
		var bookmark := UITheme.button(
			(Loc.t("collection.bookmarked") if GameState.is_bookmarked(chapter_id) else Loc.t("collection.bookmark")).to_upper(), 46)
		bookmark.custom_minimum_size = Vector2(180, 46)
		bookmark.pressed.connect(func() -> void:
			var marked := GameState.toggle_bookmark(chapter_id)
			bookmark.text = (Loc.t("collection.bookmarked") if marked else Loc.t("collection.bookmark")).to_upper()
			Audio.play_ui_preset("page")
			SaveManager.persist_profile()
		)
		meta.add_child(bookmark)

		var button := UITheme.button(Loc.t("collection.play").to_upper(), 46)
		button.custom_minimum_size = Vector2(170, 46)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(_on_play.bind(chapter_id, str(episode.get("id", ""))))
		row.add_child(button)
	else:
		var state := UITheme.label(Loc.t("collection.in_development").to_upper(), 10, UITheme.MUTED_DIM)
		state.custom_minimum_size = Vector2(170, 0)
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(state)

	return card


func _read_percent(chapter_id: String) -> int:
	var chapter := Narrative.get_chapter(chapter_id)
	var rooms: Variant = chapter.get("rooms", [])
	if typeof(rooms) != TYPE_ARRAY or (rooms as Array).is_empty():
		return 0
	var seen := 0
	for room_id: Variant in rooms:
		if GameState.visited_rooms.has(str(room_id)):
			seen += 1
	return int(round(float(seen) / float((rooms as Array).size()) * 100.0))


func _all_endings_found() -> bool:
	for episode: Dictionary in Episodes.playable():
		var endings := Narrative.ending_ids(str(episode.get("chapter", "")))
		if endings.is_empty():
			continue
		for ending_id: String in endings:
			if not GameState.endings.has(ending_id):
				return false
	return true


func _hidden_page() -> Control:
	var card := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UITheme.label(Loc.t("collection.hidden_page").to_upper(), 18, UITheme.CRIMSON_GLOW, UITheme.serif()))
	var body := UITheme.label(Loc.t("collection.commentary"), 13, UITheme.MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	return card


func _animate_book() -> void:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_list, "modulate:a", 1.0, 0.55)
	var cards := _list.get_children()
	for index: int in mini(cards.size(), 8):
		var card: Control = cards[index]
		if card == null:
			continue
		card.modulate.a = 0.0
		var row_tween := create_tween()
		row_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		row_tween.tween_interval(0.05 * index)
		row_tween.tween_property(card, "modulate:a", 1.0, 0.35)


func _author_line(episode: Dictionary) -> Control:
	var author: Dictionary = episode.get("author", {}) if typeof(episode.get("author")) == TYPE_DICTIONARY else {}
	var source: Dictionary = episode.get("source_title", {}) if typeof(episode.get("source_title")) == TYPE_DICTIONARY else {}
	var book: Dictionary = episode.get("source_book", {}) if typeof(episode.get("source_book")) == TYPE_DICTIONARY else {}
	var author_name := Loc.resolve(author)
	var source_name := Loc.resolve(source)
	var book_name := Loc.resolve(book)
	var text := "%s: %s  ·  %s: %s, %s, %d  ·  %s" % [
		Loc.t("collection.author"), author_name,
		Loc.t("collection.source"), book_name, source_name, int(episode.get("source_year", 0)),
		Loc.t("collection.rights.public_domain"),
	]
	var label := UITheme.label(text, 11, UITheme.MUTED_DIM)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.tooltip_text = str(episode.get("source_url", ""))
	return label


## Preserved original campaign: unchanged data, shown after the anthology.
func _archive_card(chapter: Dictionary) -> Control:
	var card := PanelContainer.new()
	var playable := bool(chapter.get("unlocked", false)) and not bool(chapter.get("coming_soon", false)) and chapter.has("file")

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	card.add_child(row)

	var number := UITheme.label("%02d" % int(chapter.get("order", 0)), 22, UITheme.MUTED_DIM, UITheme.serif())
	number.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(number)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	row.add_child(info)

	var title := UITheme.label(Loc.t(str(chapter.get("title_key", ""))).to_upper(), 19,
		UITheme.BONE if playable else UITheme.MUTED, UITheme.serif())
	info.add_child(title)

	var subtitle := UITheme.label(Loc.t(str(chapter.get("subtitle_key", ""))).to_upper(), 10, UITheme.MUTED_DIM)
	info.add_child(subtitle)

	if playable:
		var button := UITheme.button(Loc.t("chapters.play").to_upper(), 46)
		button.custom_minimum_size = Vector2(150, 46)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(_on_play.bind(str(chapter.get("id", "prologue")), ""))
		row.add_child(button)

	return card


func _refresh() -> void:
	_title.text = Loc.t("collection.heading").to_upper()
	_subtitle.text = Loc.t("collection.subtitle").to_upper()
	_back.text = Loc.t("chapters.back").to_upper()
	if _glossary:
		_glossary.text = Loc.t("collection.glossary").to_upper()
	_confirm_title.text = Loc.t("menu.overwrite_title")
	_confirm_body.text = Loc.t("menu.overwrite_body")
	_confirm_yes.text = Loc.t("menu.replace").to_upper()
	_confirm_no.text = Loc.t("menu.cancel").to_upper()

	var found := 0
	var total := 0
	for episode: Dictionary in Episodes.playable():
		var chapter_id := str(episode.get("chapter", ""))
		for ending_id: String in Narrative.ending_ids(chapter_id):
			total += 1
			if GameState.endings.has(ending_id):
				found += 1
	_progress.text = "%s  ·  %s" % [
		Loc.t("collection.credits_note"),
		Loc.t("chapters.endings", {"found": found, "total": total}),
	]


func _apply_responsive() -> void:
	if _margin == null:
		return
	var compact := size.x < 1000
	_margin.add_theme_constant_override("margin_left", 36 if compact else 120)
	_margin.add_theme_constant_override("margin_right", 36 if compact else 120)


func _on_play(chapter_id: String, episode_id: String) -> void:
	if SaveManager.has_save():
		_pending_chapter = chapter_id
		_confirm.visible = true
		return
	_begin(chapter_id, episode_id)


func _begin(chapter_id: String, episode_id: String) -> void:
	GameState.reset_new_game()
	GameState.chapter_id = chapter_id
	# The anthology is not the phone story: no phone, no inherited inventory.
	if not episode_id.is_empty():
		GameState.inventory.clear()
		Narrator.load_episode(episode_id)
	SaveManager.delete_all()
	Audio.play_ui_preset("page")
	Router.goto_game(0.9)


func _hide_confirm() -> void:
	_confirm.visible = false
	Audio.play_ui_preset("back")


func _on_confirm_yes() -> void:
	_confirm.visible = false
	var episode_id := ""
	for episode: Dictionary in Episodes.all():
		if str(episode.get("chapter", "")) == _pending_chapter:
			episode_id = str(episode.get("id", ""))
	_begin(_pending_chapter, episode_id)


func _on_language_changed(_lang: String) -> void:
	_refresh()
	_populate()


func _on_glossary() -> void:
	Audio.play_ui_preset("page")
	Router.goto_scene(FOLKLORE_SCENE, 0.35, 0.5)


func _on_back() -> void:
	Audio.play_ui_preset("back")
	Router.goto_scene(MENU_SCENE, 0.4, 0.6)
