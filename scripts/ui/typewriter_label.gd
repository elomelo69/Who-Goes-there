class_name TypewriterLabel
extends RichTextLabel

## Typewriter reveal for narration and dialogue.
##
## Uses visible_characters so BBCode stays intact, plays a very quiet tick every
## few glyphs and can be skipped instantly (click / advance) without losing text.

signal typing_finished

const TICK_PATH := "res://assets/audio/ui/type.wav"

var chars_per_second: float = 38.0
var tick_every: int = 4
var play_ticks: bool = true

var _typing: bool = false
var _progress: float = 0.0
var _total: int = 0
var _chars_since_tick: int = 0


func _ready() -> void:
	bbcode_enabled = true
	fit_content = true
	scroll_active = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible_characters_behavior = TextServer.VC_CHARS_BEFORE_SHAPING
	set_process(false)


func show_text(value: String, instant: bool = false) -> void:
	text = value
	_total = get_total_character_count()
	_progress = 0.0
	_chars_since_tick = 0
	visible_characters = 0
	if instant or chars_per_second <= 0.0:
		_typing = false
		visible_characters = -1
		set_process(false)
		typing_finished.emit()
	else:
		_typing = true
		set_process(true)


func finish() -> void:
	if not _typing:
		return
	_typing = false
	visible_characters = -1
	set_process(false)
	typing_finished.emit()


func is_typing() -> bool:
	return _typing


func _process(delta: float) -> void:
	if not _typing:
		return
	_progress += delta * chars_per_second
	var next_chars := int(_progress)
	if next_chars >= _total:
		finish()
		return
	if next_chars != visible_characters:
		_chars_since_tick += next_chars - visible_characters
		visible_characters = next_chars
		if play_ticks and _chars_since_tick >= tick_every:
			_chars_since_tick = 0
			Audio.play_ui(TICK_PATH, -30.0)
