extends Control
## লোকবিশ্বাস — a short bilingual glossary of the folk terms the anthology uses.
##
## Terms keep their Bengali names in both languages; only the explanation
## follows the story-language track, so a foreign player is never asked to
## understand a Bengali definition and a Bengali reader never loses the term.

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const BG_PATH := "res://assets/textures/rooms/nishir_pukur.png"

const TERMS := [
	["নিশি", "NISHI"],
	["নিশির ডাক", "NISHIR DAK"],
	["শাঁখচুন্নি", "SHAKCHUNNI"],
	["আলেয়া", "ALEYA"],
	["ব্রহ্মদৈত্য", "BRAHMADAITYA"],
	["কঙ্কাল", "KANKAL"],
	["ক্ষুধিত পাষাণ", "KSHUDITA PASHAN"],
	["ছদ্মবেশী", "CHHADMABESHI"],
	["জীবিত ও মৃত", "JIBITO O MRITO"],
	["হাড়ের প্রান্তর", "HARER PRANTAR"],
	["সিঁদুর", "SINDUR"],
]

var _margin: MarginContainer
var _title: Label
var _subtitle: Label
var _back: Button
var _term_labels: Array[Label] = []
var _body_labels: Array[Label] = []


func _ready() -> void:
	theme = UITheme.theme()
	_build()
	_refresh()
	Loc.language_changed.connect(_on_language_changed)
	Loc.story_language_changed.connect(_on_language_changed)
	resized.connect(_apply_responsive)
	_apply_responsive()
	if DisplayServer.get_name() != "headless":
		Router.fade_in(0.5)


func _build() -> void:
	add_child(UIKit.background(BG_PATH, 0.55))
	add_child(UIKit.dim_background(Color(0.006, 0.008, 0.010, 0.88)))
	add_child(UIKit.fog(0.07))

	_margin = UIKit.margin(150, 52, 150, 40)
	UIKit.fill(_margin)
	add_child(_margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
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

	_subtitle = UITheme.label("", 13, UITheme.MUTED)
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_subtitle)

	root.add_child(UITheme.hairline(UITheme.CRIMSON_DIM, 1))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 22)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	for index: int in TERMS.size():
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 6)
		list.add_child(card)
		var term := UITheme.label("", 22, UITheme.BONE_BRIGHT, UITheme.serif())
		card.add_child(term)
		_term_labels.append(term)
		var body := UITheme.label("", 15, UITheme.MUTED)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_constant_override("line_spacing", 6)
		card.add_child(body)
		_body_labels.append(body)
		if index < TERMS.size() - 1:
			list.add_child(UITheme.hairline(UITheme.CRIMSON_DIM, 1))

	add_child(UIKit.crt())


func _refresh() -> void:
	_title.text = Loc.t("folklore.title").to_upper()
	_subtitle.text = Loc.t("folklore.intro")
	_back.text = Loc.t("folklore.back").to_upper()
	for index: int in TERMS.size():
		var pair: Array = TERMS[index]
		_term_labels[index].text = ("%s  ·  %s" % [str(pair[0]), str(pair[1])]) if Loc.language == "bn" else ("%s  ·  %s" % [str(pair[1]), str(pair[0])])
		_body_labels[index].text = Loc.t_in("folklore.term_%d" % index, Loc.story_language)


func _apply_responsive() -> void:
	if _margin == null:
		return
	var compact := size.x < 1000
	_margin.add_theme_constant_override("margin_left", 44 if compact else 150)
	_margin.add_theme_constant_override("margin_right", 44 if compact else 150)


func _on_language_changed(_lang: String) -> void:
	_refresh()
	_title.text = Loc.t("folklore.title").to_upper()


func _on_back() -> void:
	Audio.play_ui_preset("back")
	Router.goto_scene(MENU_SCENE, 0.4, 0.6)
