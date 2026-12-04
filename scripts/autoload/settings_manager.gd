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
	"master_volume": 0.85,
	"music_volume": 0.65,
	"ambience_volume": 0.80,
	"sfx_volume": 0.85,
	"ui_volume": 0.80,
	"fullscreen": false,
	"vsync": true,
	"text_speed": 38.0,
	"language": "en",
	"reduce_motion": false,
	"reduce_flashing": false,
	"horror_intensity": 0.7,
	"show_hotspots": true,
	"custom_cursor": true,
}

const CURSOR_ARROW := "res://assets/textures/ui/cursor.png"
const CURSOR_HAND := "res://assets/textures/ui/cursor_hover.png"

var _values: Dictionary = {}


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
	_apply_display()
	_apply_cursor()
	applied.emit()


func apply_key(key: String) -> void:
	match key:
		"master_volume", "music_volume", "ambience_volume", "sfx_volume", "ui_volume":
			var audio := get_node_or_null("/root/Audio")
			if audio and audio.has_method("apply_settings"):
				audio.apply_settings()
		"fullscreen", "vsync":
			_apply_display()
		"language":
			var loc := get_node_or_null("/root/Loc")
			if loc:
				loc.set_language(str(get_value("language")))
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
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
		return
	var arrow: Texture2D = load(CURSOR_ARROW)
	if arrow:
		Input.set_custom_mouse_cursor(arrow, Input.CURSOR_ARROW, Vector2(24, 24))
	var hand: Texture2D = load(CURSOR_HAND)
	if hand:
		Input.set_custom_mouse_cursor(hand, Input.CURSOR_POINTING_HAND, Vector2(24, 24))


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
			if key == "language" and not Loc.LOCALES.has(text):
				return "en"
			return text
	return value
