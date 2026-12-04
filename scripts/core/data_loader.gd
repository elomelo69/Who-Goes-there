class_name DataLoader
extends RefCounted

## Shared, fail-loud JSON loader used by the narrative, room, item and
## localization tables. Returns null on failure so callers can degrade safely.


static func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("DataLoader: missing file '%s'" % path)
		return null
	var text := FileAccess.get_file_as_string(path)
	if text.strip_edges().is_empty():
		push_error("DataLoader: empty file '%s'" % path)
		return null
	var json := JSON.new()
	var err := json.parse(text)
	if err != OK:
		push_error("DataLoader: parse error in '%s' line %d: %s" % [
			path, json.get_error_line(), json.get_error_message()
		])
		return null
	return json.data


static func read_json_file(path: String, fallback: Variant = null) -> Variant:
	var data: Variant = read_json(path)
	if data == null:
		return fallback
	return data
