extends Node
## Persistent player settings: volumes, display mode, text speed, language,
## motion reduction, hotspot visibility and the custom cursor.
##
## Stored in user://settings.cfg so it survives reinstall of the project files
## and works on Windows, Android and CI/headless runs.

signal changed(key: String, value: Variant)
signal applied

const SETTINGS_PATH := "user://settings.cfg"
const SECTION := "settings"

const DEFAULTS := {
	"master_volume": 0.5012,
	"music_volume": 0.0794,
	"ambience_volume": 0.1,
	"sfx_volume": 0.1585,
	"ui_volume": 0.0631,
	"character_volume": 0.5012,
	"paranormal_volume": 0.2512,
	"fullscreen": false,
	"vsync": true,
	"text_speed": 38.0,
	"language": "en",
	"story_language": "en",
	"narration_language": "en",
	"subtitle_language": "en",
	"narration_volume": 0.7079,
	"narration_autoplay": true,
	"subtitles": true,
	"reduce_motion": false,
	"reduce_flashing": false,
	"reduce_startle": false,
	"presence_captions": true,
	"horror_intensity": 0.7,
	"show_hotspots": true,
	"puzzle_hints": true,
	"custom_cursor": true,
}

const CURSOR_ARROW := "res://assets/textures/ui/cursor.png"
const CURSOR_HAND := "res://assets/textures/ui/cursor_hover.png"

var _values: Dictionary = {}
var _cursor_arrow: Texture2D
var _cursor_hand: Texture2D


func _ready() -> void:
	load_settings()


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func load_settings() -> void:
	_values = DEFAULTS.duplicate(true)
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for key: String in DEFAULTS:
			if cfg.has_section_key(SECTION, key):
				_values[key] = _coerce(key, cfg.get_value(SECTION, key))
	apply_all()


func save_settings() -> bool:
	var cfg := ConfigFile.new()
	for key: String in _values:
		cfg.set_value(SECTION, key, _values[key])
	var err := cfg.save(SETTINGS_PATH)
	if err != OK:
		push_error("Settings: failed to save (%d)" % err)
		return false
	return true


func reset_defaults() -> void:
	_values = DEFAULTS.duplicate(true)
	apply_all()
	save_settings()


func get_value(key: String) -> Variant:
	return _values.get(key, DEFAULTS.get(key))


func set_value(key: String, value: Variant, persist: bool = true) -> void:
	if not DEFAULTS.has(key):
		push_warning("Settings: unknown key '%s'" % key)
		return
	var coerced: Variant = _coerce(key, value)
	if _values.get(key) == coerced:
		return
	_values[key] = coerced
	apply_key(key)
	changed.emit(key, coerced)
	if persist:
		save_settings()


func apply_all() -> void:
	var audio := get_node_or_null("/root/Audio")
	if audio and audio.has_method("apply_settings"):
		audio.apply_settings()
	var loc := get_node_or_null("/root/Loc")
	if loc:
		loc.set_language(str(get_value("language")))
		loc.set_story_language(str(get_value("story_language")))
		loc.set_narration_language(str(get_value("narration_language")))
		loc.set_subtitle_language(str(get_value("subtitle_language")))
	_apply_display()
	_apply_cursor()
	applied.emit()


func apply_key(key: String) -> void:
	match key:
		"master_volume", "music_volume", "ambience_volume", "sfx_volume", "ui_volume", "character_volume", "paranormal_volume":
			var audio := get_node_or_null("/root/Audio")
			if audio and audio.has_method("apply_settings"):
				audio.apply_settings()
		"fullscreen", "vsync":
			_apply_display()
		"language":
			var loc := get_node_or_null("/root/Loc")
			if loc:
				loc.set_language(str(get_value("language")))
		"story_language":
			var story_loc := get_node_or_null("/root/Loc")
			if story_loc:
				story_loc.set_story_language(str(get_value("story_language")))
		"narration_language":
			var voice_loc := get_node_or_null("/root/Loc")
			if voice_loc:
				voice_loc.set_narration_language(str(get_value("narration_language")))
		"subtitle_language":
			var subtitle_loc := get_node_or_null("/root/Loc")
			if subtitle_loc:
				subtitle_loc.set_subtitle_language(str(get_value("subtitle_language")))
		"narration_volume":
			var nar := get_node_or_null("/root/Narrator")
			if nar and nar.has_method("apply_volume"):
				nar.apply_volume()
		"custom_cursor":
			_apply_cursor()


func _apply_display() -> void:
	if _is_headless():
		return
	var fullscreen := bool(get_value("fullscreen"))
	var target := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(target)
	var vsync_on := bool(get_value("vsync"))
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync_on else DisplayServer.VSYNC_DISABLED
	)


func _apply_cursor() -> void:
	if _is_headless():
		return
	if not bool(get_value("custom_cursor")):
		release_cursors()
		return
	if _cursor_arrow == null and ResourceLoader.exists(CURSOR_ARROW):
		_cursor_arrow = load(CURSOR_ARROW)
	if _cursor_hand == null and ResourceLoader.exists(CURSOR_HAND):
		_cursor_hand = load(CURSOR_HAND)
	if _cursor_arrow:
		Input.set_custom_mouse_cursor(_cursor_arrow, Input.CURSOR_ARROW, Vector2(24, 24))
	if _cursor_hand:
		Input.set_custom_mouse_cursor(_cursor_hand, Input.CURSOR_POINTING_HAND, Vector2(24, 24))


## The cursor textures live inside DisplayServer, not in the scene tree. If they
## are still installed when RenderingServer tears down, the engine reports two
## leaked GL texture allocations and frees the CompressedTexture2D too late.
## Dropping the cursors before exit releases them in the right order.
func release_cursors() -> void:
	if _is_headless():
		return
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_IBEAM)
	_cursor_arrow = null
	_cursor_hand = null


func _exit_tree() -> void:
	release_cursors()


## Clamp/convert values read from disk (or set by UI) into safe types.
func _coerce(key: String, value: Variant) -> Variant:
	var default: Variant = DEFAULTS.get(key)
	match typeof(default):
		TYPE_FLOAT:
			if key.ends_with("_volume") or key == "horror_intensity":
				return clampf(float(value), 0.0, 1.0)
			return maxf(float(value), 1.0)
		TYPE_BOOL:
			return bool(value)
		TYPE_STRING:
			var text := str(value)
			if key.ends_with("language") and not Loc.LOCALES.has(text):
				return "en"
			return text
	return value
