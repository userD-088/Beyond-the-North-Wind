extends Node
## The frame around everything: settings, languages, saved games and changing between title and village.

const SETTINGS := "user://settings.json"
const LANGUAGES := ["de", "en"]
const QUALITIES := ["low", "medium", "high"]
const SHARPNESS := [1.0, 0.85, 0.72, 0.6]      # shares of the resolution in which the world is drawn; texts always stay sharp
const ALLOWED := 15.0      # milliseconds of the graphics card for one picture; sixty a second leave 16.7

var saves := "user://saves/" if OS.get_cmdline_user_args().is_empty() else "user://test_saves/"    # tests keep their hands off real games
var settings := {"language": "", "quality": "high", "fullscreen": true, "size": 1.0, "volume": 0.8, "edge": false, "advice": true, "cozy": false, "smooth": true, "names": true, "keys": {}}
var cover: Loading         # the loading screen as long as one is up
var _aside := Thread.new()
var _step := 0             # which of SHARPNESS
var _texts := {}           # language -> [the translation, all texts as they stand in the file]
var _load := 0.0           # milliseconds the graphics card needs, smoothed
var _calm := 0.0           # seconds since the last change


func _ready() -> void:
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS)) if FileAccess.file_exists(SETTINGS) else null
	if stored is Dictionary:
		for key: String in settings:
			if stored.has(key) and typeof(stored[key]) == typeof(settings[key]):
				settings[key] = stored[key]
	for action: String in settings.keys.keys():
		if action not in Keys.USUAL or not settings.keys[action] is float:
			settings.keys.erase(action)
	if settings.language not in LANGUAGES:
		settings.language = "de" if OS.get_locale_language() == "de" else "en"
	for code: String in LANGUAGES:
		var t := Translation.new()
		t.locale = code
		var texts := Data.read("lang/%s.json" % code)
		for key: String in texts:
			t.add_message(key, texts[key])
		TranslationServer.add_translation(t)
		_texts[code] = [t, texts]
	name_keys()
	DirAccess.make_dir_recursive_absolute(saves)
	get_window().theme = Look.theme()
	get_window().size_changed.connect(_fit)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	apply()


func _exit_tree() -> void:
	if _aside.is_started():       # the window was closed while something was being opened
		_aside.wait_to_finish()
	# the engine hangs for ever if it is left while pictures are still being prepared in the background: this comes after all of them
	WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(func() -> void: pass))


## Writes the names of the keys into the texts that speak of them: "Pause ([pause])" becomes "Pause (Space)".
func name_keys() -> void:
	var mark := RegEx.create_from_string("\\[(\\w+)\\]")
	for code: String in _texts:
		for key: String in _texts[code][1]:
			var text: String = _texts[code][1][key]
			if "[" in text:
				for m in mark.search_all(text):
					if m.get_string(1) in Keys.USUAL:
						text = text.replace(m.get_string(), Keys.label(m.get_string(1), _texts[code][1]))
				_texts[code][0].add_message(key, text)
	get_tree().root.propagate_notification(NOTIFICATION_TRANSLATION_CHANGED)


func key_name(action: String) -> String:
	return Keys.label(action, _texts[settings.language][1])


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
	_sharpen(0)
	view.mesh_lod_threshold = [2.5, 1.5, 1.0][level]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][level], level < 2)
	get_tree().call_group("quality", "set_quality", level)
	_fit()
	if OS.get_cmdline_user_args().is_empty():
		var f := FileAccess.open(SETTINGS, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(settings, "\t"))


func _sharpen(step: int) -> void:
	_step = step
	_calm = 0.0
	_load = 0.0
	var share: float = [0.77, 1.0, 1.0][quality()] * SHARPNESS[step]
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if share < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = share


## Coarser as soon as the card falls behind, finer only once there is clearly room for it.
static func next_step(step: int, ms: float, calm: float) -> int:
	if calm > 1.5 and ms > ALLOWED and step < SHARPNESS.size() - 1:
		return step + 1
	if calm > 8.0 and step > 0 and ms * pow(SHARPNESS[step - 1] / SHARPNESS[step], 2.0) < ALLOWED * 0.85:
		return step - 1
	return step


func _process(dt: float) -> void:
	if not settings.smooth or not get_tree().current_scene is Play:
		return
	_calm += dt
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_load = ms if _load == 0.0 else lerpf(_load, ms, minf(dt * 2.0, 1.0))
	var step := next_step(_step, _load, _calm)
	if step != _step:
		_sharpen(step)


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
			facts[k] = number(args[k])
	return tr(key).format(facts)


func number(x: float) -> String:
	return str(snappedf(x, 0.1)).trim_suffix(".0").replace(".", tr("decimal"))


# --- saved games: one file each ----------------------------------------------

## The file keeps a short note for the list first, then everything else.
func save_game(title: String, realm: Realm, mark := "") -> bool:
	var file: String = mark if mark != "" else title.validate_filename().strip_edges().left(60)
	if file == "":
		file = str(int(Time.get_unix_time_from_system()))
	var f := FileAccess.open(saves + file + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_var({"title": title, "mark": mark, "season": realm.home().season(), "year": realm.year() + 1, "age": realm.age, "families": realm.families(), "cozy": realm.cozy, "town": realm.home().town_name(),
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
			if note is Dictionary and Realm.opens(note):
				note.file = file
				list.append(note)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.when > b.when)
	return list


func load_game(file: String) -> Realm:
	var f := FileAccess.open(file if file.begins_with("res://") else saves + file, FileAccess.READ)
	if f == null:
		return null
	f.get_var()
	var d: Variant = f.get_var()
	return Realm.restore(d) if d is Dictionary and Realm.opens(d) else null


func delete_save(file: String) -> void:
	DirAccess.remove_absolute(saves + file)


# --- changing the scene ------------------------------------------------------

## Changes the scene behind the loading screen. first is what takes long and draws nothing; it is done aside, so that the screen keeps moving, and the scene is made
## from what it brings. If it brings nothing, all stays as it was and broken is told.
func _switch(scene: Callable, first := Callable(), broken := Callable(), title := "") -> void:
	if cover and cover.share < 1.0:
		return
	while cover:       # it is just being lifted, and the place has changed again behind it
		await get_tree().process_frame
	cover = Loading.new(title)
	add_child(cover)
	var tree := get_tree()
	tree.paused = true
	await cover.step(0.03, "land")
	var made: Variant = null
	if first.is_valid():
		_aside.start(first)
		while _aside.is_alive():
			await cover.step(minf(cover.share + 0.003, 0.25), "land")
		made = _aside.wait_to_finish()
		if made == null:
			tree.paused = false
			cover.queue_free()
			cover = null
			if broken.is_valid():
				broken.call()
			return
	if tree.current_scene:
		tree.current_scene.queue_free()
		await tree.process_frame       # two worlds at once would be too much for a small graphics card
	var next: Node = scene.call(made)
	tree.root.add_child(next)
	tree.current_scene = next
	if next.has_method("build"):
		await next.build()
	tree.paused = false
	_sharpen(0)
	await cover.lift()
	cover = null


func open(script: String) -> void:
	_switch(func(_made: Variant) -> Node: return load(script).new())


func open_title() -> void:
	open("res://src/title.gd")


func start(realm: Realm) -> void:
	_switch(func(_made: Variant) -> Node: return Play.new(realm), Callable(), Callable(), realm.place_name())


func open_save(file: String, broken := Callable()) -> void:
	_switch(func(realm: Realm) -> Node: return Play.new(realm), load_game.bind(file), broken)


## how: name of the village, seed of the valley, and start = shore, village or grown
func new_game(how := {}) -> void:
	_switch(func(realm: Realm) -> Node: return Play.new(realm), _found.bind(how), Callable(), how.name if how.get("name", "") != "" else tr("town.home"))


func _found(how: Dictionary) -> Realm:
	var start: String = how.get("start", "shore")
	var realm := load_game(Menu.GROWN[start]) if Menu.GROWN.has(start) else Realm.begin(how.get("seed", randi() % 1000000), settings.cozy, start == "village")
	realm.cozy = settings.cozy
	realm.home().title = how.get("name", "")
	return realm
