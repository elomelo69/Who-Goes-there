class_name UITheme
extends RefCounted

## Central visual language for every screen.
##
## Palette: near-black ink, bone text, muted stone, one restrained crimson.
## Type: Cormorant Garamond (display serif), IBM Plex Mono (UI/body),
## Share Tech Mono (phone terminal). Noto Sans Bengali is registered as a
## fallback so Bengali text renders without changing type.

const BONE := Color(0.80, 0.77, 0.71)
const BONE_BRIGHT := Color(0.94, 0.92, 0.88)
const MUTED := Color(0.50, 0.47, 0.43)
const MUTED_DIM := Color(0.31, 0.29, 0.27)
const CRIMSON := Color(0.72, 0.20, 0.23)
const CRIMSON_DIM := Color(0.42, 0.07, 0.11)
const CRIMSON_GLOW := Color(0.90, 0.28, 0.29)
const INK := Color(0.024, 0.031, 0.039)
const INK_SOFT := Color(0.047, 0.055, 0.063)
const PANEL := Color(0.035, 0.043, 0.050, 0.90)

const SERIF_PATH := "res://assets/fonts/CormorantGaramond-Variable.ttf"
const MONO_PATH := "res://assets/fonts/IBMPlexMono-Regular.ttf"
const MONO_MEDIUM_PATH := "res://assets/fonts/IBMPlexMono-Medium.ttf"
const TERMINAL_PATH := "res://assets/fonts/ShareTechMono-Regular.ttf"
const BENGALI_PATH := "res://assets/fonts/NotoSansBengali-Variable.ttf"
const SLIDER_GRAB := "res://assets/textures/ui/slider_grab.png"
const SLIDER_GRAB_HOT := "res://assets/textures/ui/slider_grab_highlight.png"

static var _serif_font: Font
static var _mono_font: Font
static var _mono_medium_font: Font
static var _terminal_font: Font
static var _bengali_font: Font
static var _theme: Theme


static func _load_font(path: String) -> Font:
	if not ResourceLoader.exists(path):
		push_warning("UITheme: missing font " + path)
		return null
	var font: Font = load(path)
	return font


static func _fallbacks() -> Array[Font]:
	var out: Array[Font] = []
	var bn := bengali()
	if bn:
		out.append(bn)
	return out


static func serif() -> Font:
	if _serif_font == null:
		_serif_font = _load_font(SERIF_PATH)
		if _serif_font:
			_serif_font.fallbacks = _fallbacks()
	return _serif_font


static func serif_heavy() -> Font:
	var base := serif()
	if base == null:
		return null
	var variation := FontVariation.new()
	variation.base_font = base
	variation.variation_opentype = {"wght": 600}
	return variation


static func mono() -> Font:
	if _mono_font == null:
		_mono_font = _load_font(MONO_PATH)
		if _mono_font:
			_mono_font.fallbacks = _fallbacks()
	return _mono_font


static func mono_medium() -> Font:
	if _mono_medium_font == null:
		_mono_medium_font = _load_font(MONO_MEDIUM_PATH)
		if _mono_medium_font:
			_mono_medium_font.fallbacks = _fallbacks()
	return _mono_medium_font


static func terminal() -> Font:
	if _terminal_font == null:
		_terminal_font = _load_font(TERMINAL_PATH)
		if _terminal_font:
			_terminal_font.fallbacks = _fallbacks()
	return _terminal_font


static func bengali() -> Font:
	if _bengali_font == null:
		_bengali_font = _load_font(BENGALI_PATH)
	return _bengali_font


# ---------------------------------------------------------------------------
# Theme
# ---------------------------------------------------------------------------

static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = mono()
	t.default_font_size = 17

	# Labels --------------------------------------------------------------
	t.set_font("font", "Label", mono())
	t.set_font_size("font_size", "Label", 17)
	t.set_color("font_color", "Label", BONE)

	# Buttons -------------------------------------------------------------
	t.set_font("font", "Button", mono())
	t.set_font_size("font_size", "Button", 17)
	t.set_color("font_color", "Button", BONE)
	t.set_color("font_hover_color", "Button", BONE_BRIGHT)
	t.set_color("font_pressed_color", "Button", CRIMSON_GLOW)
	t.set_color("font_focus_color", "Button", BONE_BRIGHT)
	t.set_color("font_disabled_color", "Button", MUTED_DIM)
	t.set_stylebox("normal", "Button", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
	t.set_stylebox("hover", "Button", box(Color(0.72, 0.20, 0.23, 0.10), Color(0, 0, 0, 0), 0, 2))
	t.set_stylebox("pressed", "Button", box(Color(0.72, 0.20, 0.23, 0.20), CRIMSON_DIM, 0, 2))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), Color(0.55, 0.52, 0.47, 0.35), 1))
	t.set_stylebox("disabled", "Button", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))

	# Panels --------------------------------------------------------------
	var panel := box(PANEL, Color(0.55, 0.52, 0.47, 0.14), 1)
	panel.content_margin_left = 26
	panel.content_margin_right = 26
	panel.content_margin_top = 20
	panel.content_margin_bottom = 20
	t.set_stylebox("panel", "PanelContainer", panel)

	# Rich text -----------------------------------------------------------
	t.set_font("normal_font", "RichTextLabel", mono())
	t.set_font_size("normal_font_size", "RichTextLabel", 21)
	t.set_font("bold_font", "RichTextLabel", mono_medium())
	t.set_font_size("bold_font_size", "RichTextLabel", 21)
	t.set_color("default_color", "RichTextLabel", BONE)
	t.set_constant("line_separation", "RichTextLabel", 9)

	# Sliders -------------------------------------------------------------
	t.set_stylebox("slider", "HSlider", box(Color(0.16, 0.16, 0.16, 1.0), Color(0, 0, 0, 0), 0))
	t.set_stylebox("grabber_area", "HSlider", box(CRIMSON_DIM, Color(0, 0, 0, 0), 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(CRIMSON, Color(0, 0, 0, 0), 0))
	# Imported textures rather than runtime ImageTextures: the theme is cached for
	# the life of the process, and any GL texture created here would still be
	# allocated when RenderingServer shuts down.
	t.set_icon("grabber", "HSlider", _icon(SLIDER_GRAB))
	t.set_icon("grabber_highlight", "HSlider", _icon(SLIDER_GRAB_HOT))

	# Scrollbars ----------------------------------------------------------
	t.set_stylebox("scroll", "VScrollBar", box(Color(0.03, 0.035, 0.04, 0.6), Color(0, 0, 0, 0), 0))
	t.set_stylebox("grabber", "VScrollBar", box(Color(0.32, 0.30, 0.28, 0.8), Color(0, 0, 0, 0), 0))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(CRIMSON_DIM, Color(0, 0, 0, 0), 0))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(CRIMSON_DIM, Color(0, 0, 0, 0), 0))

	_theme = t
	return t


static func box(bg: Color, border: Color, width: int = 1, left_width: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = maxi(width, left_width)
	sb.border_width_top = width
	sb.border_width_right = width
	sb.border_width_bottom = width
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


# ---------------------------------------------------------------------------
# Helpers used by screens
# ---------------------------------------------------------------------------

static func label(text_key_or_text: String, size: int = 17, color: Color = BONE,
		font: Font = null) -> Label:
	var node := Label.new()
	node.text = text_key_or_text
	node.add_theme_font_override("font", font if font else mono())
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	return node


static func button(text: String, min_height: int = 48) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, min_height)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_constant_override("outline_size", 0)
	btn.pressed.connect(func() -> void: Audio.play_ui_preset("click"))
	btn.mouse_entered.connect(func() -> void: Audio.play_ui_preset("hover"))
	return btn


static func hairline(color: Color = CRIMSON_DIM, height: int = 1) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size = Vector2(0, height)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


static func spacer(height: int = 16) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(0, height)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func _icon(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path)


static func apply_to(root: Control) -> void:
	if root:
		root.theme = theme()
