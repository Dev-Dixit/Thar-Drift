class_name Content
extends RefCounted
## Reads the JSON files in content/. Kept in one place so tests can check them.


static func read(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	if data is Dictionary:
		return data
	push_error("Could not read " + path)
	return {}
