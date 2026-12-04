extends Node
## Localization registry.
##
## UI strings live in data/localization/<code>.json as flat dot-separated keys.
## Narrative text is stored inline in the chapter files as either a plain string
## or a dictionary keyed by language, so chapters stay self-contained and can be
## translated incrementally without touching the engine.

const LOCALES := {
	"en": "res://data/localization/en.json",
	"bn": "res://data/localization/bn.json",
}
const FALLBACK := "en"
const LANGUAGE_NAMES := {
	"en": "ENGLISH",
	"bn": "বাংলা",
}

var language: String = FALLBACK
var _tables: Dictionary = {}

signal language_changed(lang: String)


func _ready() -> void:
	_reload()


func _reload() -> void:
	_tables.clear()
	for code: String in LOCALES:
		var data: Variant = DataLoader.read_json(LOCALES[code])
		if typeof(data) == TYPE_DICTIONARY:
			_tables[code] = data
	if not _tables.has(language):
		push_warning("Loc: falling back to %s" % FALLBACK)
		language = FALLBACK


func set_language(code: String) -> void:
	if not LOCALES.has(code):
		push_warning("Loc: unknown language '%s'" % code)
		return
	if code == language:
		return
	language = code
	language_changed.emit(language)


func get_language_name(code: String = "") -> String:
	var key := code if code != "" else language
	return LANGUAGE_NAMES.get(key, key.to_upper())


func has_key(key: String) -> bool:
	if _tables.has(language) and (_tables[language] as Dictionary).has(key):
		return true
	return _tables.has(FALLBACK) and (_tables[FALLBACK] as Dictionary).has(key)


## Translate a UI key. Missing keys return the key itself (visible in QA, never
## a crash) and are logged once per key.
func t(key: String, params: Dictionary = {}) -> String:
	var raw: Variant = null
	if _tables.has(language):
		raw = (_tables[language] as Dictionary).get(key)
	if raw == null and _tables.has(FALLBACK):
		raw = (_tables[FALLBACK] as Dictionary).get(key)
	if raw == null:
		push_warning("Loc: missing key '%s'" % key)
		return key
	var out := str(raw)
	for k: String in params:
		out = out.replace("{%s}" % k, str(params[k]))
	return out


## Resolve narrative text: plain string or {"en": "...", "bn": "..."}.
func resolve(value: Variant, fallback_text: String = "") -> String:
	if typeof(value) == TYPE_STRING:
		return value
	if typeof(value) == TYPE_DICTIONARY:
		var dict := value as Dictionary
		if dict.has(language):
			var localised := str(dict[language])
			if not localised.is_empty():
				return localised
		if dict.has(FALLBACK):
			return str(dict[FALLBACK])
	return fallback_text
