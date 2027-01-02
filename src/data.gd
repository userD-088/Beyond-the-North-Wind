class_name Data extends RefCounted
## Rules, buildings and fighters come from plain text files, so numbers can change without touching code.

static var rules: Dictionary = read("data/rules.json")
static var buildings: Dictionary = read("data/buildings.json")
static var annexes: Dictionary = read("data/annexes.json")
static var units: Dictionary = read("data/units.json")
static var goods: Dictionary = read("data/goods.json")
static var inventions: Dictionary = read("data/inventions.json")
static var laws: Dictionary = read("data/laws.json")
static var gods: Dictionary = read("data/gods.json")
static var peoples: Dictionary = read("data/peoples.json")
static var plots: Dictionary = read("data/plots.json")
static var places: Dictionary = read("data/places.json")
static var court: Dictionary = read("data/court.json")
static var crown: Dictionary = read("data/crown.json")
static var tribes: Dictionary = read("data/tribes.json")
static var names: Dictionary = read("data/names.json")


## The finished game also has these files lying next to the program, and those win: anyone can try other numbers
## in a text editor. Whatever is missing or unreadable there comes from inside the program.
static func read(path: String, beside := OS.get_executable_path().get_base_dir() if OS.has_feature("template") else "") -> Dictionary:
	var texts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://" + path))
	var own := beside.path_join(path)
	if beside != "" and FileAccess.file_exists(own):
		var changed: Variant = JSON.parse_string(FileAccess.get_file_as_string(own))
		if changed is Dictionary:
			texts.merge(changed, true)
		else:
			push_warning("Not readable, using the built-in numbers: " + own)
	return texts
