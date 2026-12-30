class_name Data extends RefCounted
## Rules, buildings and fighters come from plain text files, so numbers can change without touching code.

static var rules: Dictionary = read("res://data/rules.json")
static var buildings: Dictionary = read("res://data/buildings.json")
static var units: Dictionary = read("res://data/units.json")


static func read(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(parsed is Dictionary, "Broken data file: " + path)
	return parsed
