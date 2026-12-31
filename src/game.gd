extends Node
## The frame around everything: settings, languages, saved games and changing between title and village.

const SETTINGS := "user://settings.json"
const LANGUAGES := ["de", "en"]
const QUALITIES := ["low", "medium", "high"]

var saves := "user://saves/" if OS.get_cmdline_user_args().is_empty() else "user://test_saves/"    # tests keep their hands off real games
var settings := {"language": "", "quality": "high", "fullscreen": true, "size": 1.0, "volume": 0.8, "edge": false, "advice": true, "cozy": false}


func _ready() -> void:
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS)) if FileAccess.file_exists(SETTINGS) else null
	if stored is Dictionary:
		for key: String in settings:
			if stored.has(key) and typeof(stored[key]) == typeof(settings[key]):
				settings[key] = stored[key]
	if settings.language not in LANGUAGES:
		settings.language = "de" if OS.get_locale_language() == "de" else "en"
	for code: String in LANGUAGES:
		var t := Translation.new()
		t.locale = code
		var texts := Data.read("lang/%s.json" % code)
		for key: String in texts:
			t.add_message(key, texts[key])
		TranslationServer.add_translation(t)
	DirAccess.make_dir_recursive_absolute(saves)
	get_window().theme = Look.theme()
	get_window().size_changed.connect(_fit)
	apply()


## Puts the settings into effect and remembers them.
func apply() -> void:
	TranslationServer.set_locale(settings.language)
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty():
		get_window().mode = Window.MODE_FULLSCREEN if settings.fullscreen else Window.MODE_WINDOWED
	get_window().title = tr("title")
	AudioServer.set_bus_volume_db(0, linear_to_db(settings.volume))
	AudioServer.set_bus_mute(0, settings.volume <= 0.001)
	var view := get_viewport()
	var level: int = QUALITIES.find(settings.quality)
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	view.scaling_3d_scale = [0.77, 1.0, 1.0][level]
	view.mesh_lod_threshold = [2.5, 1.5, 1.0][level]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][level], level < 2)
	get_tree().call_group("quality", "set_quality", level)
	_fit()
	if OS.get_cmdline_user_args().is_empty():
		var f := FileAccess.open(SETTINGS, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(settings, "\t"))


func quality() -> int:
	return QUALITIES.find(settings.quality)


func _fit() -> void:
	var s := Vector2(get_window().size)
	get_window().content_scale_factor = clampf(minf(s.x / 1920.0, s.y / 1080.0), 0.55, 4.0) * float(settings.size)


## "{n} families" with the numbers filled in. Numbers from JSON are floats, but nobody wants to read "2.0 families".
func say(key: String, args := {}) -> String:
	var facts := {}
	for k: String in args:
		facts[k] = args[k]
		if args[k] is float:
			facts[k] = str(snappedf(args[k], 0.1)).trim_suffix(".0").replace(".", tr("decimal"))
	return tr(key).format(facts)


# --- saved games: one file each ----------------------------------------------

## The file keeps a short note for the list first, then everything else.
func save_game(title: String, realm: Realm, mark := "") -> bool:
	var file: String = mark if mark != "" else title.validate_filename().strip_edges().left(60)
	if file == "":
		file = str(int(Time.get_unix_time_from_system()))
	var f := FileAccess.open(saves + file + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_var({"title": title, "mark": mark, "season": realm.home().season(), "year": realm.year() + 1, "age": realm.age, "families": realm.families(), "cozy": realm.cozy,
		"when": Time.get_unix_time_from_system(), "version": Realm.VERSION})
	f.store_var(realm.save())
	var fine := f.get_error() == OK
	f.close()
	# only a complete file replaces the old one
	return fine and DirAccess.rename_absolute(saves + file + ".tmp", saves + file + ".save") == OK


## Newest first.
func list_saves() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for file in DirAccess.get_files_at(saves):
		if file.ends_with(".save"):
			var f := FileAccess.open(saves + file, FileAccess.READ)
			var note: Variant = f.get_var() if f and f.get_length() > 8 else null
			if note is Dictionary and note.get("version", 0) == Realm.VERSION:
				note.file = file
				list.append(note)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.when > b.when)
	return list


func load_game(file: String) -> Realm:
	var f := FileAccess.open(saves + file, FileAccess.READ)
	if f == null:
		return null
	f.get_var()
	var d: Variant = f.get_var()
	return Realm.restore(d) if d is Dictionary and d.get("version", 0) == Realm.VERSION else null


func delete_save(file: String) -> void:
	DirAccess.remove_absolute(saves + file)


# --- changing the scene ------------------------------------------------------

func _switch(scene: Node) -> void:
	var tree := get_tree()
	var old := tree.current_scene
	tree.root.add_child(scene)
	tree.current_scene = scene
	tree.paused = false
	if old:
		old.queue_free()


func open(script: String) -> void:
	_switch(load(script).new())


func open_title() -> void:
	open("res://src/title.gd")


func start(realm: Realm) -> void:
	_switch(Play.new(realm))


func new_game() -> void:
	start(Realm.begin(randi() % 1000000, settings.cozy))
