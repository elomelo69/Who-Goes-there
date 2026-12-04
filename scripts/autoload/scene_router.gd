extends Node
## Cinematic scene transitions and chapter title cards.
##
## All screen changes go through here so fades, audio changes and title cards
## stay consistent. The overlay is process-always so it also works while paused.

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const GAME_SCENE := "res://scenes/game/game.tscn"
const ENDING_SCENE := "res://scenes/ui/ending_screen.tscn"

var _layer: CanvasLayer
var _fade: ColorRect
var _card_layer: CanvasLayer
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.name = "TransitionLayer"
	_layer.layer = 250
	add_child(_layer)

	_fade = ColorRect.new()
	_fade.name = "Fade"
	_fade.color = Color(0.008, 0.010, 0.012, 1.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_fade)

	_card_layer = CanvasLayer.new()
	_card_layer.name = "CardLayer"
	_card_layer.layer = 240
	add_child(_card_layer)


func is_transitioning() -> bool:
	return _busy


func set_black(on: bool) -> void:
	if _fade:
		_fade.color.a = 1.0 if on else 0.0


func fade_in(duration: float = 0.8) -> void:
	await _fade_to(0.0, duration)


func fade_out(duration: float = 0.8) -> void:
	await _fade_to(1.0, duration)


func goto_scene(path: String, out_time: float = 0.75, in_time: float = 0.85) -> bool:
	if _busy:
		return false
	_busy = true
	await _fade_to(1.0, out_time)
	var err := get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await _fade_to(0.0, in_time)
	_busy = false
	if err != OK:
		push_error("Router: cannot change scene to '%s' (%d)" % [path, err])
		return false
	return true


func goto_menu(out_time: float = 0.8) -> void:
	await goto_scene(MENU_SCENE, out_time, 0.9)


func goto_game(out_time: float = 1.0) -> void:
	await goto_scene(GAME_SCENE, out_time, 1.0)


func goto_ending(out_time: float = 1.2) -> void:
	await goto_scene(ENDING_SCENE, out_time, 1.4)


## Chapter title card: restrained serif title over black with a crimson rule.
func chapter_card(title: String, subtitle: String = "", hold: float = 2.2) -> void:
	if _card_layer == null:
		return
	var root := Control.new()
	root.name = "ChapterCard"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.modulate.a = 0.0
	_card_layer.add_child(root)

	var bg := ColorRect.new()
	bg.color = Color(0.008, 0.010, 0.012, 0.94)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 18)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 120
	center.offset_right = -120
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(72, 2)
	rule.color = Color(0.63, 0.12, 0.16, 1.0)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(rule)

	var title_label := Label.new()
	title_label.text = title.to_upper()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_override("font", UITheme.serif())
	title_label.add_theme_font_size_override("font_size", 54)
	title_label.add_theme_color_override("font_color", UITheme.BONE)
	title_label.add_theme_constant_override("outline_size", 0)
	center.add_child(title_label)

	if not subtitle.is_empty():
		var sub := Label.new()
		sub.text = subtitle
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_override("font", UITheme.mono())
		sub.add_theme_font_size_override("font_size", 16)
		sub.add_theme_color_override("font_color", UITheme.MUTED)
		center.add_child(sub)

	var tween := create_tween()
	tween.tween_property(root, "modulate:a", 1.0, 0.9)
	tween.tween_interval(hold)
	tween.tween_property(root, "modulate:a", 0.0, 0.9)
	tween.tween_callback(root.queue_free)
	await tween.finished


func _fade_to(alpha: float, duration: float) -> void:
	if _fade == null:
		return
	if duration <= 0.01:
		_fade.color.a = alpha
		return
	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_fade, "color:a", alpha, duration)
	await tween.finished
