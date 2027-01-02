class_name Menu extends Control
## All pages with buttons: the title menu, the pause menu, saves, settings, controls.

const STARTS := ["shore", "village", "grown", "kingdom"]
const GROWN := {"grown": "res://assets/principality.save", "kingdom": "res://assets/kingdom.save"}      # realms of later ages that come with the game
const GROWN_SEED := 43      # both grew in this valley
const NAMES := 24         # villages that have a name to offer

var play: Play            # null on the title screen
var page := ""

var _frame := MarginContainer.new()
var _saves: Array[Dictionary] = []
var _valley: Valley


func _init(of: Play = null) -> void:
	play = of


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Look.theme()
	if play:
		var dark := ColorRect.new()
		dark.color = Color(0.03, 0.04, 0.09, 0.62)
		dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(dark)
	else:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	open("main")


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and page != "":
		open.call_deferred(page)


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and e.keycode == KEY_ESCAPE:
		if page != "main":
			open("settings" if page == "controls" else "main")
		elif play:
			play.close_menu()
		get_viewport().set_input_as_handled()


## The next key goes to the action that waits for one.
func _input(e: InputEvent) -> void:
	if _waiting == "" or not e is InputEventKey or not e.pressed or e.echo:
		return
	get_viewport().set_input_as_handled()
	_told = ""
	if e.keycode == KEY_ESCAPE:
		_waiting = ""
	elif Keys.where(e) in Keys.TAKEN:
		_told = tr("keys.taken")
	else:
		var moved := Keys.lay(_waiting, Keys.where(e))
		_waiting = ""
		Game.name_keys()
		Game.apply()
		if not moved.is_empty():
			_told = Game.say("keys.swapped", {"what": ", ".join(moved.map(func(a: String) -> String: return tr(Keys.text(a)))), "key": Game.key_name(moved[0])})
	open("controls")


func open(what: String) -> void:
	page = what
	if what != "controls":
		_waiting = ""
		_told = ""
	for c in _frame.get_children():
		_frame.remove_child(c)
		c.queue_free()
	var inside: Control = call("_" + what)
	_frame.add_child(inside if what == "main" and play == null else Look.panel(inside))
	_place()


## The title menu stands at the left edge, everything else in the middle.
func _place() -> void:
	var first := page == "main" and play == null
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		_frame.add_theme_constant_override("margin_" + side, {"left": 110, "bottom": 70}.get(side, 10) if first else 10)
	var inside: Control = _frame.get_child(0)
	inside.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if first else Control.SIZE_SHRINK_CENTER
	inside.size_flags_vertical = Control.SIZE_SHRINK_END if first else Control.SIZE_SHRINK_CENTER


func _go(key: String, action: Callable, wide := 360.0) -> Button:
	var b := Look.button(tr(key), func() -> void:
		Sound.ui("click")
		action.call())
	b.add_theme_font_size_override("font_size", 25)
	b.custom_minimum_size.x = wide
	return b


func _to(where: String) -> Callable:
	return func() -> void: open(where)


func _back(where := "main") -> Button:
	return _go("menu.back", _to(where), 220)


# --- the first page ----------------------------------------------------------

func _main() -> Control:
	_saves = Game.list_saves()
	var list: Array[Control] = []
	if play:
		list.append(Look.title(tr("menu.pause"), 34))
		list.append(_go("menu.resume", play.close_menu))
		list.append(_go("menu.save", _to("save")))
	else:
		if not _saves.is_empty():
			list.append(_go("menu.continue", func() -> void: _load(_saves[0].file)))
		list.append(_go("menu.new", _to("new")))
	if not _saves.is_empty():
		list.append(_go("menu.load", _to("load_page")))
	list.append(_go("menu.settings", _to("settings")))
	if play:
		list.append(_go("menu.to_title", func() -> void: _leave(Game.open_title)))
	list.append(_go("menu.quit", func() -> void: _leave(func() -> void: get_tree().quit())))
	for b in list:
		if b is Label:
			b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return Look.column(list, 10)


var _then: Callable

## Asks first if more than half a minute would be lost.
func _leave(then: Callable) -> void:
	_then = then
	if play and play.village.over == "" and play.village.time - play.saved_at > 30.0:
		open("sure")
	else:
		then.call()


func _sure() -> Control:
	return Look.column([Look.note(tr("menu.sure_quit"), 420, 23),
		_go("menu.save_and_go", func() -> void:
			if play.save(default_name(play.realm)):
				_then.call(), 420),
		_go("menu.just_go", func() -> void: _then.call(), 420),
		_go("menu.cancel", _to("main"), 420)], 12)


var _plan := {"name": "", "start": "shore", "seed": randi() % 1000000}      # what the next village will be like

## Its name, what is there already, how hard it will be, and where it lies.
func _new() -> Control:
	var name := LineEdit.new()
	name.text = _plan.name
	name.placeholder_text = tr("town.home")
	name.max_length = 24
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.add_theme_font_size_override("font_size", 24)
	name.text_changed.connect(func(text: String) -> void: _plan.name = text)
	name.text_submitted.connect(func(_text: String) -> void: _begin())
	var other := Look.button(tr("new.dice"), func() -> void:
		Sound.ui("click")
		name.text = tr("village.%d" % (randi() % NAMES + 1))
		_plan.name = name.text)
	_valley = Valley.new()
	_valley.show_seed(_plan.seed)
	var elsewhere := Look.button(tr("new.elsewhere"), func() -> void:
		Sound.ui("click")
		_plan.seed = randi() % 1000000
		_valley.show_seed(_plan.seed))
	var starts: Array[Button] = []
	for start: String in STARTS:
		starts.append(_start_card(start))
	var show := func() -> void:
		for i in starts.size():
			starts[i].set_pressed_no_signal(STARTS[i] == _plan.start)
		elsewhere.disabled = GROWN.has(_plan.start)      # those stand where they stand
		_valley.show_seed(GROWN_SEED if GROWN.has(_plan.start) else _plan.seed)
	for i in starts.size():
		starts[i].pressed.connect(func() -> void:
			Sound.ui("click")
			_plan.start = STARTS[i]
			show.call())
	show.call()
	var words := Look.note(tr("mode.cozy.d" if Game.settings.cozy else "mode.hard.d") + " " + tr("mode.any_time"), 880, 18, Look.DIM)
	words.custom_minimum_size.y = 74
	var modes := _choice([[false, "mode.hard"], [true, "mode.cozy"]], func() -> Variant: return Game.settings.cozy, func(v: Variant) -> void:
		Game.settings.cozy = v
		Game.apply()
		words.text = tr("mode.cozy.d" if v else "mode.hard.d") + " " + tr("mode.any_time"))
	var left := Look.column([Look.row([Look.label(tr("new.name"), 21), name, other], 14), Look.row(starts, 12), Look.row([Look.label(tr("mode"), 21), modes], 14), words], 16)
	var right := Look.column([_valley, Look.row([Look.note(tr("new.valley"), 250, 17, Look.DIM), elsewhere], 12)], 10)
	return Look.column([Look.title(tr("menu.new"), 34), Look.row([left, right], 30), Look.row([_go("new.start", _begin, 300), _back()], 12)], 16)


func _start_card(start: String) -> Button:
	var picture := TextureRect.new()
	picture.texture = load("res://assets/ages/%s.webp" % start)
	picture.custom_minimum_size = Vector2(204, 126)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.clip_contents = true
	var inside := Look.column([picture, Look.label(tr("new." + start), 21, Look.HONEY, true), Look.note(tr("new.%s.d" % start), 204, 17)], 4)
	for c: Control in [inside] + inside.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.position = Vector2(6, 6)
	var b := Button.new()
	Look.niche(b)
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(inside)
	b.custom_minimum_size.x = 216
	inside.minimum_size_changed.connect(func() -> void: b.custom_minimum_size.y = inside.get_combined_minimum_size().y + 12.0)
	return b


func _begin() -> void:
	_valley.finish()
	var how := _plan.duplicate()
	how.name = _plan.name.strip_edges()
	Game.new_game(how)


# --- saves -------------------------------------------------------------------

func _load(file: String) -> void:
	Game.open_save(file, func() -> void: _problem(tr("save.broken")))


func _problem(text: String) -> void:
	var l := Look.note(text, 420, 20, Look.ALARM)
	(_frame.get_child(0).get_child(0) if _frame.get_child(0) is PanelContainer else _frame.get_child(0)).add_child(l)


static func name_of(note: Dictionary) -> String:
	if note.mark != "":
		return Game.say("save.auto", {"season": Game.tr("season.%d" % note.season)})
	return note.title


static func details_of(note: Dictionary) -> String:
	var when := Time.get_datetime_dict_from_unix_time(int(note.when) + int(Time.get_time_zone_from_system().bias) * 60)
	return "%s, %s, %s   %02d.%02d.  %02d:%02d   %s" % [Game.tr(note.get("town", "town.home")), Game.tr("age.%d" % note.age), Game.say("save.default", {"season": Game.tr("season.%d" % note.season), "year": note.year, "families": note.families}), when.day, when.month, when.hour, when.minute, Game.tr("mode.cozy" if note.cozy else "mode.hard")]


## All saves with one main action each; the second button deletes, but only when clicked twice.
func _list(action: Callable) -> Control:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for note in _saves:
		var b := Look.button(name_of(note) + "\n" + details_of(note), func() -> void: action.call(note))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var away := Look.button(tr("save.delete"), func() -> void: pass)
		away.pressed.connect(func() -> void:
			if away.text == tr("save.delete"):
				away.text = tr("save.delete_sure")
			else:
				Game.delete_save(note.file)
				_saves = Game.list_saves()
				open(page))
		list.add_child(Look.row([b, away]))
	var frame := ScrollContainer.new()
	frame.custom_minimum_size = Vector2(700, clampf(_saves.size() * 72.0, 0.0, 430.0))
	frame.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(list)
	return frame


func _load_page() -> Control:
	return Look.column([Look.title(tr("menu.load"), 34), _list(func(note: Dictionary) -> void: _load(note.file)) if not _saves.is_empty() else Look.label(tr("save.none"), 20, Look.DIM), _back()], 16)


static func default_name(realm: Realm) -> String:
	return Game.tr(realm.home().town_name()) + ", " + Game.say("save.default", {"season": Game.tr("season.%d" % realm.home().season()), "year": realm.year() + 1, "families": realm.families()})


func _save() -> Control:
	var name := LineEdit.new()
	name.text = default_name(play.realm)
	name.max_length = 60
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.select_all_on_focus = true
	var store := func(title: String) -> void:
		if play.save(title):
			play.close_menu()
		else:
			_problem(tr("save.failed"))
	name.text_submitted.connect(func(t: String) -> void: store.call(t))
	name.ready.connect(func() -> void: name.grab_focus())
	_saves = _saves.filter(func(n: Dictionary) -> bool: return n.mark == "")
	var box := Look.column([Look.title(tr("menu.save"), 34), Look.label(tr("save.name"), 18, Look.DIM),
		Look.row([name, _go("menu.save", func() -> void: store.call(name.text), 180)])], 12)
	if not _saves.is_empty():
		box.add_child(Look.label(tr("save.replace"), 18, Look.DIM))
		box.add_child(_list(func(note: Dictionary) -> void: store.call(note.title)))
	box.add_child(_back())
	return box


# --- settings ----------------------------------------------------------------

## A row of buttons of which exactly one is on.
func _choice(options: Array, now: Callable, action: Callable) -> Control:
	var buttons: Array[Button] = []
	for o: Array in options:
		var b := Look.button(tr(o[1]), func() -> void: pass)
		b.toggle_mode = true
		b.custom_minimum_size.x = 130
		buttons.append(b)
	var show := func() -> void:
		for i in options.size():
			buttons[i].set_pressed_no_signal(options[i][0] == now.call())
	for i in options.size():
		buttons[i].pressed.connect(func() -> void:
			Sound.ui("click")
			action.call(options[i][0])
			show.call())
	show.call()
	return Look.row(buttons, 6)


func _settings() -> Control:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 14)
	var add := func(key: String, control: Control) -> void:
		grid.add_child(Look.label(tr(key), 21))
		grid.add_child(control)
	var simple := func(key: String) -> Array:
		return [func() -> Variant: return Game.settings[key], func(v: Variant) -> void:
			Game.settings[key] = v
			Game.apply()]
	var language: Array = simple.call("language")
	add.call("set.language", _choice([["de", "Deutsch"], ["en", "English"]], language[0], language[1]))
	add.call("mode", _choice([[false, "mode.hard"], [true, "mode.cozy"]], func() -> Variant: return play.village.cozy if play else Game.settings.cozy, func(v: Variant) -> void:
		Game.settings.cozy = v
		if play:
			play.village.cozy = v
		Game.apply()))
	var quality: Array = simple.call("quality")
	add.call("set.quality", _choice(Game.QUALITIES.map(func(q: String) -> Array: return [q, "quality." + q]), quality[0], quality[1]))
	for key: String in ["smooth", "fullscreen", "names", "advice", "edge"]:
		var state: Array = simple.call(key)
		add.call("set." + key, _choice([[true, "yes"], [false, "no"]], state[0], state[1]))
	add.call("set.volume", _slider("volume", 0.0, 1.0, true))
	add.call("set.size", _slider("size", 0.8, 1.3, false))
	var box := Look.column([Look.title(tr("menu.settings"), 34), grid, Look.row([_go("menu.controls", _to("controls")), _back()], 12)], 20)
	if play == null:       # for whoever wants to measure their computer
		var tests := [Look.label(tr("set.tests"), 16, Look.DIM)]
		for which: String in ["mood", "bench"]:
			var b := Look.button(tr("menu." + which), func() -> void: Game.open("res://src/%s.gd" % which))
			b.add_theme_font_size_override("font_size", 16)
			tests.append(b)
		box.add_child(Look.row(tests, 8))
	return box


## The size only changes when the mouse lets go, or the slider would run away from under it.
func _slider(key: String, low: float, high: float, at_once: bool) -> Control:
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 0.05
	s.value = Game.settings[key]
	s.custom_minimum_size = Vector2(300, 30)
	s.focus_mode = Control.FOCUS_NONE
	var number := Look.label("%d %%" % roundi(s.value * 100), 20)
	number.custom_minimum_size.x = 60
	var set_it := func() -> void:
		Game.settings[key] = s.value
		Game.apply()
		_place()
	s.value_changed.connect(func(v: float) -> void:
		number.text = "%d %%" % roundi(v * 100)
		if at_once:
			set_it.call())
	s.drag_ended.connect(func(_changed: bool) -> void: set_it.call())
	return Look.row([s, number], 12)


var _waiting := ""         # the action that gets the next key
var _told := ""

## What the mouse does, and for every key which one it is. A click on a key and the next one pressed takes its place.
func _controls() -> Control:
	var all := HBoxContainer.new()
	all.add_theme_constant_override("separation", 32)
	for column: Array in [["camera"], ["village", "battle"], ["pages"]]:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 5)
		for group: String in column:
			grid.add_child(Look.label(tr("keys." + group), 21, Look.HONEY, true))
			grid.add_child(Control.new())
			for a: String in Keys.GROUPS[group]:
				var name := Look.label(tr(Keys.text(a)), 18)
				name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_child(name)
				var b := Look.button(tr("keys.press") if a == _waiting else Game.key_name(a), func() -> void:
					Sound.ui("click")
					_waiting = a
					_told = ""
					open("controls"))
				b.add_theme_font_size_override("font_size", 17)
				b.custom_minimum_size.x = 128
				b.toggle_mode = a == _waiting
				b.button_pressed = a == _waiting
				grid.add_child(b)
		all.add_child(grid)
	var mouse := VBoxContainer.new()
	mouse.add_theme_constant_override("separation", 7)
	mouse.add_child(Look.label(tr("keys.mouse"), 21, Look.HONEY, true))
	for k: String in ["wheel", "drag", "click", "shift", "select", "go", "line", "group", "arrows", "esc"]:
		mouse.add_child(Look.column([Look.note(tr("key." + k), 300, 18), Look.note(tr("do." + k), 300, 16, Look.DIM)], 0))
	all.add_child(mouse)
	var usual := _go("keys.usual", func() -> void:
		Game.settings.keys.clear()
		Game.name_keys()
		Game.apply()
		_waiting = ""
		_told = ""
		open("controls"), 300)
	usual.disabled = Game.settings.keys.is_empty()
	return Look.column([Look.title(tr("menu.controls"), 34), Look.label(_told if _told != "" else tr("keys.how"), 18, Look.HONEY if _told != "" else Look.DIM), all, Look.row([usual, _back("settings")], 12)], 14)
