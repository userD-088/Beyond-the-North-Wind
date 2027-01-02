extends Node
## Plays with a real mouse and keyboard:  godot --headless --path . res://tests/hand.tscn -- test
## Everything goes through the window, just as a player's hand would.

var play: Play
var failed := 0
var _at := Vector2(960, 540)
var _mask := 0


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	Game.settings.merge({"language": "de", "cozy": false, "size": 1.0, "names": true, "advice": true, "edge": false, "keys": {}}, true)      # whatever is set on this computer
	Game.name_keys()
	Game.apply()
	Game.saves += "%d/" % OS.get_process_id()      # several hands may play at the same time
	DirAccess.make_dir_recursive_absolute(Game.saves)
	await frames()
	get_tree().current_scene = null      # the game may change scenes, the hand stays
	var only := OS.get_cmdline_user_args().slice(1)      # some of them by name, or all
	for part: String in ["building", "fencing", "shaping", "moving", "looking", "menus", "pages", "counting", "extending", "ruling", "sizes", "fighting", "visiting", "travelling", "ending", "testing"]:
		if only.is_empty() or part in only:
			await call(part)
	for file in DirAccess.get_files_at(Game.saves):
		DirAccess.remove_absolute(Game.saves + file)
	DirAccess.remove_absolute(Game.saves)
	print("\n", "ALL GOOD" if failed == 0 else "%d FAILED" % failed)
	get_tree().quit(1 if failed else 0)


func check(ok: bool, what: String) -> void:
	print("   ", "ok    " if ok else "FAIL  ", what)
	failed += int(not ok)


# --- a hand ------------------------------------------------------------------

func frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame
	while Game.cover:       # nobody can do anything before the loading screen is gone
		await get_tree().process_frame


func move(to: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = to
	e.global_position = to
	e.relative = to - _at
	e.button_mask = _mask
	_at = to
	Input.parse_input_event(e)
	await frames(2)


func press(down: bool, button := MOUSE_BUTTON_LEFT, shift := false, twice := false) -> void:
	var e := InputEventMouseButton.new()
	e.position = _at
	e.global_position = _at
	e.button_index = button
	e.pressed = down
	e.shift_pressed = shift
	e.double_click = twice
	_mask = _mask | (1 << (button - 1)) if down else _mask & ~(1 << (button - 1))
	e.button_mask = _mask
	Input.parse_input_event(e)
	await frames(2)


func click(at: Vector2, button := MOUSE_BUTTON_LEFT, shift := false) -> void:
	await move(at)
	await press(true, button, shift)
	await press(false, button, shift)


func drag(a: Vector2, b: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	await move(a)
	await press(true, button)
	for i in range(1, 6):
		await move(a.lerp(b, i / 5.0))
	await press(false, button)


func key(code: Key, ctrl := false) -> void:
	for down: bool in [true, false]:
		hold_down(code, down, ctrl)
		await frames(2)


## Letters on a line.
func write(text: String) -> void:
	for letter in text:
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = OS.find_keycode_from_string(letter.to_upper()) if letter != " " else KEY_SPACE
			e.unicode = letter.unicode_at(0)
			e.pressed = down
			Input.parse_input_event(e)
			await frames(1)


func hold_down(code: Key, down: bool, ctrl := false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	e.ctrl_pressed = ctrl
	Input.parse_input_event(e)


## Finds a button by what it says, or else by its tooltip, and clicks its middle.
func button(text: String, inside: Node = null) -> bool:
	var written := func(b: Button) -> bool: return b.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == text)
	for i in 10:           # the surface looks five times a second what there is to do
		var all := (inside if inside else get_tree().root).find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled)
		for says: Callable in [func(b: Button) -> bool: return b.text.begins_with(text), func(b: Button) -> bool: return b.get_tooltip().begins_with(text), written]:
			var found := all.filter(says)
			if not found.is_empty():
				await click((found[0] as Button).get_global_rect().get_center())
				return true
		await get_tree().create_timer(0.05).timeout
	check(false, "there is a button \"%s\"" % text)
	return false


func on_screen(p: Vector2) -> Vector2:
	return play.eye.camera.unproject_position(play.village.land.ground(p))


## A people that has learned everything and lives in the hillfort of the mood test.
func grown() -> Realm:
	var r := Realm.begin(5)
	for id: String in Data.inventions:
		r.known[id] = true
	r.age = 2
	r.age_year = 1
	r.masters = ["", "", "", ""]
	Showcase.fill(r.home())
	r.home().time = 1200.0
	return r


func begin(r: Realm) -> void:
	if is_instance_valid(play):
		play.queue_free()
	await frames()
	play = Play.new(r)
	get_tree().root.add_child(play)
	get_tree().current_scene = play
	play.paused = true
	play.eye.go(Village.FIRE, 70.0)
	play.eye.place()
	await frames(5)


## Somewhere near the fire where the building in hand may stand, clear of the panels.
func free_place(around := Village.FIRE) -> Vector2:
	for r in range(4, 40):
		for i in 24:
			var p := around + Vector2.from_angle(i * TAU / 24.0) * r
			if Rect2(450, 200, 1000, 600).has_point(on_screen(p)) and play.village.why_not.callv([play.type] + play._place_for(play.eye.ground_at(on_screen(p)))) in ["", "" if play.moving.is_empty() else "why.goods"]:
				return p
	return Vector2.INF


# --- what a player does ------------------------------------------------------

func building() -> void:
	print("\n== building")
	await begin(Realm.begin(1))
	var v := play.village
	await button(tr("tab.home"))
	await button(tr("b.house"))
	check(play.tool == Play.Tool.BUILD and play.type == "house", "a click on the tile takes the house in hand")
	await move(on_screen(Village.FIRE))
	check(play.hud._hint.visible and play._tint.albedo_color.r > 0.9, "over the fire the ghost turns red and says why")
	var spot := free_place()
	await move(on_screen(spot))
	check(play._tint.albedo_color.g > 0.9, "over free ground it turns green")
	await key(KEY_R)
	check(play.rot == 1, "R turns it")
	spot = free_place()
	await click(on_screen(spot), MOUSE_BUTTON_LEFT, true)
	check(v.sites.size() == 1 and v.stock.wood == 40 and play.tool == Play.Tool.BUILD, "Shift and click sets it and keeps it in hand")
	await click(on_screen(spot))
	check(v.sites.size() == 1, "nothing stands twice on one spot")
	await click(_at, MOUSE_BUTTON_RIGHT)
	check(play.tool == Play.Tool.NONE and play._ghost == null, "a right click puts it back")
	play.paused = false
	play.set_speed(2.0)
	Engine.time_scale = 8.0
	for i in 400:
		await get_tree().process_frame
		if v.sites[0].built >= 1.0:
			break
	Engine.time_scale = 1.0
	play.paused = true
	check(v.sites[0].built >= 1.0, "the house gets built while time runs")
	await click(on_screen(Village.middle(v.sites[0])))
	check(play.chosen.get("id", -9) == v.sites[0].id and play.hud._site.visible, "a click opens its panel")
	await button(tr("tab.wood"))
	await button(tr("b.woodcutter"))
	await click(on_screen(free_place()))
	var cutter: Dictionary = v.sites[1]
	check(cutter.type == "woodcutter" and play.tool == Play.Tool.NONE, "the woodcutter is set and the hand is empty again")
	cutter.built = 1.0
	await click(on_screen(Village.middle(cutter)))
	var was: bool = cutter.staffed
	await button("Familie", play.hud._site)
	check(cutter.staffed != was, "its button sends a family or calls it back")
	await button("Abreißen", play.hud._site)
	check(v.sites.size() == 1 and play.chosen.is_empty(), "pulling down removes it and closes the panel")
	await click(on_screen(Village.FIRE))
	check(play.chosen.get("id", -9) == -1, "a click on the fire shows the hearth")
	await key(KEY_ESCAPE)
	check(play.chosen.is_empty(), "Esc closes the panel")


func fencing() -> void:
	print("\n== palisade")
	await begin(Realm.begin(2))
	var v := play.village
	v.realm.known.palisade = true
	v.stock.wood = 60
	play.hud.refresh()
	await button(tr("tab.war"))
	await button(tr("b.fence"))
	var a := Village.FIRE + Vector2(-12, 10)
	var b := Village.FIRE + Vector2(14, 16)
	for c in Play.trail(Land.cell(a), Land.cell(b)):
		v.land.trees[c.y * Land.N + c.x] = Land.Plant.NONE
	await drag(on_screen(a), on_screen(b))
	var laid := v.land.fences.size()
	check(laid == Play.trail(Land.cell(a), Land.cell(b)).size() and v.stock.wood == 60 - laid * int(Data.buildings.fence.cost.wood), "dragging sets a whole line of stakes (%d)" % laid)
	await key(KEY_ESCAPE)
	await button(tr("tool.pull"))
	await drag(on_screen(a), on_screen(a.lerp(b, 0.3)))
	check(v.land.fences.size() < laid, "the axe takes stakes away again")
	await key(KEY_ESCAPE)
	v.land.frozen = true
	await frames(20)
	await button(tr("tool.chop"))
	var x := Village.FIRE.x
	play.eye.go(Vector2(x, v.land.river_z(x)), 60.0)
	play.eye.place()
	await frames(5)
	await drag(on_screen(Vector2(x - 6, v.land.river_z(x))), on_screen(Vector2(x + 6, v.land.river_z(x))))
	check(v.chop.size() > 3, "ice to be chopped is marked (%d)" % v.chop.size())
	await key(KEY_ESCAPE)


## Fields of any size, roads round the houses, a gate in the palisade, and names over everything.
func shaping() -> void:
	print("\n== fields, roads and gates")
	var r := Realm.begin(2)
	r.known.palisade = true
	await begin(r)
	var v := play.village
	v.stock.wood = 200
	# level ground without trees round the fire, so that only the hand is tested
	var land := v.land
	for z in range(-24, 25):
		for x in range(-24, 25):
			var c := Land.cell(Village.FIRE) + Vector2i(x, z)
			land.trees[c.y * Land.N + c.x] = Land.Plant.NONE
	play.eye.go(Village.FIRE + Vector2(0, 8), 75.0)
	play.eye.place()
	play.hud.refresh()
	await frames(5)
	var wood: int = v.stock.wood
	await button(tr("tab.food"))
	await button(tr("b.field"))
	var a := Village.FIRE + Vector2(-20, 8)
	await drag(on_screen(a), on_screen(a + Vector2(15, 11)))
	var field: Dictionary = v.sites[0] if not v.sites.is_empty() else {}
	check(not field.is_empty() and field.type == "field" and field.size.x >= 6 and field.size.y >= 4 and v.stock.wood == wood, "a field is drawn out to any size and costs no wood (%s)" % [field.get("size")])
	check(Village.breadth(field) != 1.0, "and has its own amount of work and harvest (%.2f)" % Village.breadth(field))
	# a road from one side of a house to the other
	var at := Village.FIRE + Vector2(8, 12)
	check(v.build("house", Land.cell(at), 0), "a house in the way")
	v.sites[-1].built = 1.0
	await button(tr("tab.home"))
	await button(tr("b.road"))
	var from := Village.middle(v.sites[-1]) + Vector2(-12, 0)
	var to := Village.middle(v.sites[-1]) + Vector2(12, 0)
	await drag(on_screen(from), on_screen(to))
	var laid := v.land.roads.size()
	check(laid > 10 and v.land.roads.keys().any(func(c: Vector2i) -> bool: return c.y != Land.cell(from).y) and not v.land.roads.keys().any(func(c: Vector2i) -> bool: return Village.core(v.sites[-1]).has_point(c)), "a road finds its way round the house (%d)" % laid)
	await key(KEY_ESCAPE)
	await button(tr("tool.pull"))
	await drag(on_screen(from), on_screen(from + Vector2(2, 0)))
	check(v.land.roads.size() < laid and v.sites.size() == 2, "the axe takes some of it away and leaves the house alone")
	await key(KEY_ESCAPE)
	# a palisade and a gate in it
	await button(tr("tab.war"))
	await button(tr("b.fence"))
	a = Village.FIRE + Vector2(-14, -8)
	await drag(on_screen(a), on_screen(a + Vector2(26, 0)))
	await key(KEY_ESCAPE)
	var stakes := v.land.fences.size()
	await button(tr("b.stakegate"))
	await click(on_screen(a + Vector2(13, 1)))
	var gate: Dictionary = v.sites[-1]
	check(stakes > 8 and gate.type == "stakegate" and gate.rot % 2 == 0 and Village.core(gate).has_point(Land.cell(a + Vector2(13, 0))), "a gate finds its place in the palisade (%s %s)" % [gate.cell, gate.rot])
	var was: bool = Game.settings.names
	await key(KEY_N)
	await frames(4)
	check(Game.settings.names != was, "N shows the names or hides them")
	await key(KEY_N)


## A hut in a bare place goes where the trees are, and the men who are called are the ones that were ticked.
func moving() -> void:
	print("\n== moving a hut, calling some")
	var r := grown()
	var v := r.home()
	await begin(r)
	var hut: Dictionary = v.sites.filter(func(s: Dictionary) -> bool: return s.type == "woodcutter")[0]
	var was: Vector2i = hut.cell
	v.stock.wood = 0
	play.pick(hut)
	await frames()
	await button(tr("site.move"), play.hud._site)
	check(play.moving == hut and play.type == "woodcutter", "its button takes the hut in hand")
	var there := Village.FIRE + Vector2(-90, 20)
	play.eye.go(there, 70.0)
	play.eye.place()
	await frames(3)
	await click(on_screen(free_place(there)))
	check(hut.cell != was and v.sites.has(hut) and hut.built < 1.0 and play.moving.is_empty(), "a click puts it up again somewhere else, without any wood")
	await button(tr("war.muster"))
	check(play.hud._mustering and not v.under_arms(), "the spear asks who shall come")
	var free: Dictionary = v.levy()
	var home: String = Data.units.levy.filter(func(k: String) -> bool: return free.get(k, 0) > 0)[0]
	await button("%d  %s" % [free[home], tr("war." + home)], play.hud._war)
	await button(tr("war.call"), play.hud._war)
	check(v.under_arms() and v.battle.alive(home).is_empty(), "those who are not ticked stay at home (%s of %s)" % [home, free])


func looking() -> void:
	print("\n== camera and time")
	await begin(Realm.begin(3))
	var far := play.eye.far
	await move(Vector2(900, 500))
	await press(true, MOUSE_BUTTON_WHEEL_UP)
	await press(false, MOUSE_BUTTON_WHEEL_UP)
	check(play.eye.far < far, "the wheel comes closer")
	var turn := play.eye.turn
	await drag(Vector2(800, 500), Vector2(1000, 500), MOUSE_BUTTON_MIDDLE)
	check(play.eye.turn != turn, "the middle button turns the view")
	var spot := play.eye.spot
	await drag(Vector2(800, 500), Vector2(1000, 500), MOUSE_BUTTON_RIGHT)
	check(play.eye.spot != spot, "the right button pulls the ground along")
	await key(KEY_HOME)
	check(play.eye.spot == Village.FIRE, "Home goes back to the fire")
	await key(KEY_SPACE)
	check(not play.paused, "Space lets time run")
	await key(KEY_TAB)
	check(play.speed == 2.0, "Tab doubles it")
	await key(KEY_SPACE)
	check(play.paused, "Space stops it")
	await button("1×")
	check(play.speed == 1.0 and not play.paused, "so do the buttons")
	play.paused = true


func menus() -> void:
	print("\n== menu and saved games")
	await begin(Realm.begin(4))
	await key(KEY_ESCAPE)
	check(play.menu != null, "Esc opens the menu")
	await button(tr("menu.save"), play.menu)
	check(play.menu.page == "save", "the page for saving opens")
	await key(KEY_ENTER)
	check(play.menu == null and Game.list_saves().any(func(n: Dictionary) -> bool: return n.mark == ""), "Enter saves under the suggested name")
	play.village.stock.wood = 7
	await key(KEY_F5)
	check(Game.load_game(Game.list_saves()[0].file).home().stock.wood == 7, "F5 saves at once")
	await key(KEY_ESCAPE)
	await button(tr("menu.settings"), play.menu)
	await button("English", play.menu)
	await frames(5)
	check(TranslationServer.get_locale() == "en" and play.menu.page == "settings" and play.hud._live.top[0][0].text == "Craneford", "the language changes at once, the page stays open")
	await button("Deutsch", play.menu)
	await frames(5)
	await button("Gemütlich", play.menu)
	check(play.village.cozy, "so does the difficulty")
	await button("Fordernd", play.menu)
	# the keys: pause goes to P, and when names want P too, the two swap
	await button(tr("menu.controls"), play.menu)
	await button(Game.key_name("pause"), play.menu)
	await key(KEY_P)
	check(Keys.code("pause") == KEY_P and play.menu.page == "controls" and tr("speed.pause") == "Pause (P)", "a key can be laid somewhere else, and the texts know it")
	await button(Game.key_name("names"), play.menu)
	await key(KEY_P)
	check(Keys.code("names") == KEY_P and Keys.code("pause") == KEY_N, "two that want the same key swap places")
	await button(Game.key_name("hold"), play.menu)
	await key(KEY_3)
	check(Keys.code("hold") == KEY_H and play.menu._told == tr("keys.taken"), "the keys of the warbands stay where they are")
	await key(KEY_ESCAPE)
	check(play.menu.page == "controls" and play.menu._waiting == "", "Esc gives up waiting")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	check(play.menu == null, "Esc leads back to the village")
	play.paused = false
	await key(KEY_SPACE)
	check(not play.paused, "the old key does nothing any more")
	await key(KEY_N)
	check(play.paused, "and the new one works")
	var far := play.eye.far
	hold_down(KEY_PAGEDOWN, true)
	await frames(20)
	hold_down(KEY_PAGEDOWN, false)
	check(play.eye.far > far, "a key held down moves the camera away")
	await key(KEY_ESCAPE)
	await button(tr("menu.settings"), play.menu)
	await button(tr("menu.controls"), play.menu)
	await button(tr("keys.usual"), play.menu)
	check(Game.settings.keys.is_empty() and tr("speed.pause") == "Pause (Leertaste)", "one button brings the usual keys back")
	for i in 3:
		await key(KEY_ESCAPE)
	play.village.stock.wood = 1
	await key(KEY_F9)
	await frames(6)
	play = get_tree().current_scene
	check(play.village.stock.wood == 7, "F9 loads the last save")
	Game.open_title()
	await frames(8)
	# a small village with a name of its own, in a valley somebody has chosen
	await button(tr("menu.new"))
	var menu: Menu = get_tree().root.find_children("*", "Menu", true, false)[0]
	var valley: int = menu._plan.seed
	await button(tr("new.elsewhere"))
	check(menu._plan.seed != valley and menu._valley.from_seed == menu._plan.seed, "another valley can be looked at")
	await button(tr("new.dice"))
	check(menu._plan.name != "", "somebody thinks of a name")
	var line: LineEdit = menu.find_children("*", "LineEdit", true, false)[0]
	await click(line.get_global_rect().get_center())
	line.clear()
	await write("Am Moor")
	await button(tr("new.village"))
	valley = menu._plan.seed
	await button(tr("new.start"))
	await frames(8)
	play = get_tree().current_scene as Play
	check(play != null and play.village.town_name() == "Am Moor" and play.hud._live.top[0][0].text == "Am Moor", "the village is called as one likes, and the bar at the top says so")
	check(play.village.families == 9 and play.village.sites.size() >= 8 and play.village.land.rng_seed == valley, "the small village stands in the valley that was chosen")
	await key(KEY_F4)
	var map: RealmMap = play.menu.find_children("*", "", true, false).filter(func(c: Node) -> bool: return c is RealmMap)[0]
	await click(map.get_global_rect().position + map._at("home"))
	line = play.menu.find_children("*", "LineEdit", true, false)[0]
	await click(line.get_global_rect().get_center())
	line.clear()
	await write("Hohes Ufer")
	await key(KEY_ENTER)
	await key(KEY_ESCAPE)
	check(play.menu == null and play.village.town_name() == "Hohes Ufer", "and can be called something else later on")
	Game.open_title()
	await frames(8)
	await button(tr("menu.new"))
	await button(tr("new.grown"))
	await button(tr("new.start"))
	await frames(8)
	play = get_tree().current_scene as Play
	check(play != null and play.realm.age == 3, "the grown realm opens from the title")


## Every page about the whole people, by key and by button, and what one can do there.
func pages() -> void:
	print("\n== pages")
	var r := grown()
	var v := r.home()
	for id: String in ["bows", "ropes", "steel"]:
		r.known.erase(id)
	r.known.erase("swords")
	await begin(r)
	await key(KEY_F1)
	check(play.menu is Pages and play.menu.page == "learn", "F1 opens the inventions")
	await button(tr("inv.bows"), play.menu)          # from the list of what is possible now
	var tree := func() -> InventionTree: return play.menu.find_children("*", "InventionTree", true, false)[0]
	check(Rect2(tree.call().get_global_rect()).has_point(tree.call().spot("bows")), "the tree turns to what was chosen")
	await click(tree.call().spot("shields"))
	check(play.menu._chosen == "shields", "a click in the tree shows an invention")
	var before: Vector2 = tree.call().spot("bows")
	await drag(before + Vector2(20, 50), before + Vector2(-60, 90))
	check(before.distance_to(tree.call().spot("bows")) > 40.0 and play.menu._chosen == "shields", "dragging moves the tree and chooses nothing")
	before = tree.call().spot("bows") - tree.call().spot("shields")
	await move(tree.call().spot("bows"))
	await press(true, MOUSE_BUTTON_WHEEL_DOWN)
	await press(false, MOUSE_BUTTON_WHEEL_DOWN)
	check((tree.call().spot("bows") - tree.call().spot("shields")).length() < before.length() * 0.95, "the wheel makes it smaller")
	await click(tree.call().spot("bows"))
	await button(Game.say("learn.start", {"n": 1}), play.menu)
	check(r.masters[0] == "bows", "a master begins with what was chosen")
	await key(KEY_ESCAPE)
	await key(KEY_F2)
	await button(tr("vote.propose"), play.menu)
	check(r.voted == r.season_count(), "the assembly votes (%s)" % [r.laws.keys()])
	await button(tr("page.gods"), play.menu)
	check(r.favour.values().max() == 0.0, "nobody has favour yet")
	var gift: Button = play.menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.tooltip_text.ends_with("opfern"))[0]
	await click(gift.get_global_rect().get_center())
	check(r.favour.values().max() > 5.0, "an offering brings favour")
	await key(KEY_ESCAPE)
	await key(KEY_F3)
	check(play.menu.page == "talk", "F3 opens the neighbours")
	gift = play.menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.tooltip_text.ends_with("schenken"))[0]
	await click(gift.get_global_rect().get_center())
	check(r.pacts.values().any(func(p: Dictionary) -> bool: return p.has("gift")), "a gift reaches them")
	await key(KEY_ESCAPE)
	await key(KEY_F4)
	check(play.menu.page == "realm", "F4 opens the map of the realm")
	await key(KEY_ESCAPE)
	play.open_page("stores")
	await frames(4)
	await button("–", play.menu)
	check(play.menu.page == "stores", "the stores open")
	await key(KEY_ESCAPE)
	r.demand = {"by": "khazars", "town": "home", "takes": {"fur": 10}, "until": v.time + 60.0, "bargained": false}
	r.asked.emit()
	await frames(4)
	check(await button(Game.say("ask.pay", {"what": "10 " + tr("good.fur")}).left(8)), "envoys get their answer")
	check(r.demand.is_empty(), "and leave")


## Who lives here, where the goods go, and a route that brings more of them.
func counting() -> void:
	print("\n== numbers and trade routes")
	var tests: Node = preload("res://tests/run.gd").new()
	var r: Realm = tests.prince(8)
	tests.free()
	var v := r.home()
	var b := Village.new(77, r, "river")
	Steward.raise(b, 12, ["store"])
	r._add(b)
	b.gain("fish", 90)
	for i in 600:
		r.tick(0.1)
	v.stock.fish = 0
	v.stock.cart = 1
	await begin(r)
	await button(tr("page.people"))
	check(play.menu is Pages and play.menu.page == "people" and not play.menu.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is Charts.Pyramid).is_empty(), "the people page shows its charts")
	await button(tr("chart.numbers"), play.menu)
	check(play.menu.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is Charts.Pyramid).is_empty(), "or the same as a table")
	await button(tr("page.stores"), play.menu)
	await button(tr("stores.flows"), play.menu)
	var row: Control = play.menu.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == tr("good.fish"))[0]
	await click(row.get_global_rect().get_center())
	check(play.menu._good == "fish", "a click on a good shows where it comes from")
	await button(tr("flows.fetch"), play.menu)
	var way := r.route("home", "river")
	check(play.menu.page == "realm" and way.goods.river == {"fish": 10}, "fetching it from the other town opens a route")
	var plus := play.menu.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == "+")
	await click((plus[0] as Button).get_global_rect().get_center())
	check(way.goods.river.fish == 15, "a click takes more along")
	await button(tr("route.add"), play.menu)
	var pick := play.menu.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.icon and x.text == "" and x.tooltip_text.begins_with(tr("good.wood")))
	await click((pick[0] as Button).get_global_rect().get_center())
	check(way.goods.home == {"wood": 10}, "something goes the other way as well")
	plus = play.menu.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == "+")
	await click((plus[-1] as Button).get_global_rect().get_center())
	check(way.size == 2, "a cart makes a second team")
	await key(KEY_ESCAPE)
	for i in 30:
		r.tick(0.1)
	check(r.on_route(way) == 2, "and off they go")
	await key(KEY_F4)
	play.menu._chosen = "home"
	play.menu._way_to = "river"
	play.menu.open("realm")
	await frames()
	await button(tr("route.close"), play.menu)
	check(r.routes.is_empty() and play.menu._way_to == "", "a click ends the route")


## What is built on to a house, its colour and its name.
func extending() -> void:
	print("\n== building on")
	var r := grown()
	var v := r.home()
	for good: String in v.stock:
		v.stock[good] = 200
	await begin(r)
	var house: Dictionary = v.sites.filter(func(s: Dictionary) -> bool: return s.type == "house")[0]
	for s in v.sites.duplicate():      # room on both sides
		if s.id != house.id and s.type != "hearth" and Village.middle(s).distance_to(Village.middle(house)) < 16.0:
			v.demolish(s)
	for a: Dictionary in house.get("add", []).duplicate():
		v.take_off(house, a)
	house.erase("paint")
	play.eye.go(Village.middle(house), 45.0)
	play.eye.place()
	play.pick(house)
	await frames(5)
	await button(tr("annex.wing"), play.hud._site)
	check(play.tool == Play.Tool.ADD and play.type == "wing" and house.get("add", []).is_empty(), "a wing fits on either side, so the hand asks for one")
	await click(on_screen(Village.middle(house) + Vector2(-9, 0).rotated(house.rot * PI / 2)))
	check(house.add.map(func(a: Dictionary) -> String: return a.id + " " + a.at) == ["wing left"] and play.tool == Play.Tool.NONE, "a click beside the house puts it there %s" % [house.get("add")])
	house.add[0].built = 1.0
	await button(tr("annex.loft"), play.hud._site)
	check(house.add.size() == 2, "what has only one place goes there at once")
	await button(tr("paint.2"), play.hud._site)
	check(house.get("paint", -1) == 2, "a pot of paint colours the house")
	await button(tr("site.rename"), play.hud._site)
	var field: LineEdit = play.hud._site.find_children("*", "LineEdit", true, false)[0]
	check(field.has_focus() and not play.eye.free, "the feather asks for a name and keeps the camera still")
	field.text = "  Zum Kranich "
	await key(KEY_ENTER)
	check(house.get("name") == "Zum Kranich" and play.eye.free, "which the house bears from then on")
	await button(tr("annex.wing"), play.hud._site)
	check(house.add.size() == 1 and house.add[0].id == "loft", "another click takes the wing off again")


## The court, the tribes on the map, the ships and those who have been beaten.
func ruling() -> void:
	print("\n== the court and the tribes")
	var tests: Node = load("res://tests/run.gd").new()
	var r: Realm = tests.prince()
	tests.free()
	var v := r.home()
	r.court.request = {"id": "ride_south", "who": "Vesna", "until": r.now() + 200.0}
	await begin(r)
	await key(KEY_F6)
	check(play.menu is Pages and play.menu.page == "court", "F6 opens the court")
	await button(tr("court.choose"), play.menu)
	var post: String = play.menu._chosen
	await button(r.court.candidates(post)[0].name, play.menu)
	check(r.court.offices.size() == 1 and r.court.offices.has(post), "one of three takes an office (%s)" % post)
	await button(tr("court.yes"), play.menu)
	check(r.court.request.is_empty(), "who waits in the hall gets an answer")
	await key(KEY_ESCAPE)
	await key(KEY_F4)
	var map: Control = play.menu.find_children("*", "", true, false).filter(func(c: Node) -> bool: return c is RealmMap)[0]
	await click(map.get_global_rect().position + map._at("heron"))
	check(play.menu._chosen == "heron", "a click on the map chooses a tribe")
	var trust: float = r.abroad.tribes.heron.trust
	var gift: Button = play.menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.tooltip_text.ends_with("schenken"))[0]
	await click(gift.get_global_rect().get_center())
	check(r.abroad.tribes.heron.trust > trust, "a gift wins trust (%d, %d)" % [trust, r.abroad.tribes.heron.trust])
	r.abroad.tribes.heron.trust = 90.0
	play.open_page("realm", "heron")
	await frames(4)
	await button(tr("tribe.sign"), play.menu)
	check(r.abroad.tribes.heron.bond == "treaty", "a treaty binds them")
	r.abroad.fate = "badger"
	play.open_page("fate")
	await frames(4)
	await button(tr("fate.tribute"), play.menu)
	check(r.abroad.fate == "" and r.abroad.tribes.badger.bond == "forced" and play.menu == null, "the beaten hear what becomes of them")
	v.time = v.year() * 1200.0 + 240.0
	play.open_page("realm", "greeks")
	await frames(4)
	await button(tr("voyage.go"), play.menu)
	check(not r.abroad.party("voyage").is_empty(), "the ships leave for the Greeks")


## Even with the largest type nothing leaves the screen and no panel covers another, in both languages.
## Which parts of the surface reach over the edge, or over each other.
func crowded(hud: Hud, parts: Dictionary) -> Array:
	var bad := []
	for a: String in parts:
		var box: Rect2 = parts[a].get_global_rect()
		if not hud._root.get_global_rect().grow(0.5).encloses(box):
			bad.append(a)
		for b: String in parts:
			if a < b and box.intersects(parts[b].get_global_rect()):
				bad.append(a + " over " + b)
	return bad


func sizes() -> void:
	print("== the largest type")
	var r := grown()
	var v := r.home()
	v.time = 2200.0
	r.cozy = true
	for good: String in v.stock:
		v.stock[good] = 120
	await begin(r)
	play.muster()
	play.pick(v.sites.filter(func(s: Dictionary) -> bool: return s.type == "landing")[0])
	var hud := play.hud
	hud._work.show()
	for screen: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 800), Vector2i(2560, 1080)]:
		get_window().size = screen
		for code: String in Game.LANGUAGES:
			Game.settings.language = code
			Game.settings.size = 1.3
			Game.apply()
			hud.refresh()
			await frames(4)
			hud.refresh()
			await frames(4)
			var bad := crowded(hud, {"top": hud._line.get_parent(), "advice": hud._advice, "work": hud._work, "war": hud._war, "site": hud._site, "bar": hud._bar})
			play.open_menu()
			for page: String in ["main", "settings", "controls", "save", "load_page", "sure", "new"]:
				play.menu.open(page)
				await frames(2)
				if not hud._root.get_global_rect().encloses(play.menu._frame.get_child(0).get_global_rect()):
					bad.append(page)
			play.close_menu()
			check(bad.is_empty(), "%d x %d, %s %s" % [screen.x, screen.y, code, bad])
	await begin(Game.load_game(Menu.GROWN))      # nowhere are the pages as full as in a grown principality
	play.realm.masters[0] = "stone_song"
	play.pick(play.village.sites.filter(func(s: Dictionary) -> bool: return s.type == "house")[0])
	for screen: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 800), Vector2i(2560, 1080)]:
		get_window().size = screen
		for code: String in Game.LANGUAGES:
			Game.settings.language = code
			Game.apply()
			play.hud.refresh()
			await frames(4)
			var bad := crowded(play.hud, {"top": play.hud._line.get_parent(), "advice": play.hud._advice, "site": play.hud._site, "bar": play.hud._bar})
			for side: Array in Hud.PAGES.keys().map(func(page: String) -> Array: return [page, ""]) + [["age", ""], ["year", ""], ["stores", "_flowing"], ["people", "_numbers"]]:
				play.open_page(side[0])
				if side[1] != "":
					play.menu.set(side[1], true)
					play.menu.open(side[0])
				await frames(2)
				if not play.hud._root.get_global_rect().encloses(play.menu._frame.get_child(0).get_global_rect()):
					bad.append(side[0] + side[1])
			play.close_menu()
			check(bad.is_empty(), "pages %d x %d, %s %s" % [screen.x, screen.y, code, bad])
	get_window().size = Vector2i(1920, 1080)
	Game.settings.size = 1.0
	Game.settings.language = "de"
	Game.settings.cozy = false
	Game.apply()


func fighting() -> void:
	print("\n== battle")
	var r := Realm.begin(5)
	var v := r.home()
	Showcase.fill(v)
	for good: String in ["bow", "shield", "sword", "armour", "horse"]:
		v.stock[good] = 0
	v.time = 15.5 * 60.0
	v.land.frozen = true
	v.stock.spear = 10
	await begin(r)
	await key(KEY_G)
	if play.hud._mustering:
		await button(tr("war.call"), play.hud._war)
	check(v.under_arms() and play.selected.size() == 10, "G calls ten to arms and has them selected")
	for i in 200:
		v.tick(0.1)
	await frames(20)
	await click(Vector2(1500, 300))
	check(play.selected.is_empty(), "a click beside them lets them go")
	play.eye.go(play._centre(v.battle.alive("spear")), 40.0)
	play.eye.place()
	await frames(30)
	var low := Vector2.INF
	var high := -Vector2.INF
	for f in v.battle.alive("spear"):
		low = low.min(play._on_screen(f))
		high = high.max(play._on_screen(f))
	await drag(low - Vector2(20, 20), high + Vector2(20, 20))
	check(play.selected.size() == 10, "a box around them selects all")
	var half := v.battle.alive("spear").slice(0, 5)
	play.selected.assign(half)
	await key(KEY_2, true)
	await key(KEY_1)
	check(play.groups.size() == 2 and play.selected.size() == 5 and not play.selected.any(func(f: Battle.Fighter) -> bool: return f in half), "Ctrl and 2 makes a second warband")
	await key(KEY_2)
	check(play.selected.size() == 5 and play.selected.all(func(f: Battle.Fighter) -> bool: return f in half), "2 calls it back")
	var to := play._centre(v.battle.alive("spear")) + Vector2(6, 5)
	await click(on_screen(to), MOUSE_BUTTON_RIGHT)
	check(half.all(func(f: Battle.Fighter) -> bool: return f.order == Battle.Order.MOVE and f.goal.distance_to(to) < 7.0), "a right click sends them there")
	var from := to + Vector2(-5, -4)
	await drag(on_screen(from), on_screen(from + Vector2(10, 0)), MOUSE_BUTTON_RIGHT)
	var wide := half.map(func(f: Battle.Fighter) -> float: return f.goal.x)
	check(wide.max() - wide.min() > 7.0 and half.all(func(f: Battle.Fighter) -> bool: return f.brace), "a line drawn with the right button sets width and face")
	await key(KEY_H)
	check(half.all(func(f: Battle.Fighter) -> bool: return f.order == Battle.Order.HOLD), "H lets them hold")
	await key(KEY_R)
	check(half.all(func(f: Battle.Fighter) -> bool: return f.order == Battle.Order.RETREAT), "R calls them back")
	await key(KEY_G)
	check(not v.under_arms(), "G sends them home")


func past_film() -> void:
	await key(KEY_SPACE)
	while play.film:
		await frames(1)


func visiting() -> void:
	print("\n== the old sanctuary")
	var r := grown()
	r.parties.append({"kind": "explorers", "from": "home", "to": "shore", "left": 0.0, "whole": 1.0, "load": {}, "families": 0, "there": true})
	await begin(r)
	await key(KEY_F4)
	await button(tr("realm.along"), play.menu)
	await frames(10)
	play = get_tree().current_scene
	var v := play.village
	check(play.film != null and not play.hud.visible, "the first sight of an old place is a film")
	await frames(30)
	var then := v.time
	await frames(10)
	check(v.time == then and play.film._time > 0.0, "nothing else goes on meanwhile")
	await click(Vector2(600, 400), MOUSE_BUTTON_WHEEL_UP)
	check(not play.film._gone, "and the wheel of the mouse does not end it")
	await past_film()
	check(play.hud.visible and v.quest == "shore" and play.tool == Play.Tool.CHOP, "the map leads to the foot of the hill, axe in hand")
	play.eye.go(v.foot_of_hill().lerp(v.land.hill, 0.25), 90.0)
	play.eye.place()
	await frames(5)
	await drag(on_screen(v.foot_of_hill()), on_screen(v.land.hill))
	check(v.chop.size() > 12, "one stroke of the hand marks the way through the thicket (%d)" % v.chop.size())
	for i in 600:
		r.tick(0.1)
	play.hud.refresh()       # it looks five times a second by itself, frames may be faster here
	await button(tr("visit.offer"))
	for i in 200:
		r.tick(0.1)
	play.hud.refresh()
	check(r.found.has("shore") and play.film != null, "the offering brings the signs to light")
	await past_film()
	await button(tr("visit.home"))
	await frames(10)
	play = get_tree().current_scene
	check(play.village == r.home() and r.field == null, "and the way leads home again")

	print("\n== the night watch and the dragon")
	for place: String in ["stone_head", "dragon_swamp"]:
		r = grown()
		r.parties.append({"kind": "explorers", "from": "home", "to": place, "left": 0.0, "whole": 1.0, "load": {}, "families": 0, "there": true})
		await begin(r)
		await key(KEY_F4)
		await button(tr("realm.along"), play.menu)
		await frames(10)
		play = get_tree().current_scene
		v = play.village
		var trial := v.trial
		check(trial != null and v.quest == place and play.film != null, "%s: the map leads there" % place)
		await past_film()
		if place == "stone_head":
			trial.fires[2] = 9.0
			await click(on_screen(trial.on_ring(trial.turn_of(2))))
			check(2 in trial.calls or trial.keepers.any(func(k: Dictionary) -> bool: return k.goes == 2), "a click sends somebody to the fire")
			for i in 80:
				r.tick(0.1)
			check(trial.fires[2] > 30.0, "who puts wood on it (%d s)" % trial.fires[2])
		else:
			await key(KEY_1)
			check(play.selected.size() == int(trial.rules.heads) and trial.band_of(play.selected[0]) == 0, "the key 1 takes the first warband")
			await click(on_screen(trial.pos), MOUSE_BUTTON_RIGHT)
			check(trial.stalk.has(0) and trial.stalk.size() == 1, "a right click on the dragon lets it creep up")
			await click(on_screen(trial.sled()), MOUSE_BUTTON_RIGHT)
			check(trial.stalk.is_empty() and play.selected[0].goal.distance_to(trial.sled()) < 8.0, "another order calls it off")
		await button(tr("visit.home"))
		await frames(10)
		play = get_tree().current_scene
		check(play.village == r.home() and not r.found.has(place) and r.reached() == place, "whoever leaves early may go back and try again")
		await key(KEY_F4)
		await button(tr("realm.along"), play.menu)
		await frames(10)
		play = get_tree().current_scene
		check(play.village.quest == place and play.film == null and play.hud.visible, "the second time there is no film")

	print("\n== the golden mountain")
	r = grown()
	r.parties.append({"kind": "explorers", "from": "home", "to": "golden_mountain", "left": 0.0, "whole": 1.0, "load": {}, "families": 0, "there": true})
	r.deeds["seen.golden_mountain"] = true
	await begin(r)
	r.go_along()
	await frames(10)
	play = get_tree().current_scene
	check(play.film == null and play.world.trial is PeakView and play.world.trial.climb == 0.0, "the torches wait round the fire")
	await button(tr("trial.torch.go"))
	check(r.found.has("golden_mountain") and play.film != null, "one click sends them up")
	await past_film()
	check(play.world.trial.climb == 1.0 and play.world.trial.fire == 1.0 and play.hud.visible, "whoever does not want to see it finds them on the top")


func travelling() -> void:
	print("\n== something in the land, and a long way")
	var tests: Node = preload("res://tests/run.gd").new()
	var r: Realm = tests.prince(8)
	tests.stock_up(r)
	var hard: Realm = tests.trek(4, 3)
	tests.free()
	var o := r.omens
	o._show("embers", r.home())
	await begin(r)
	check(play.hud._question.visible, "a few words at the lower edge")
	await button(tr("omen.embers.give"))
	check(o.awake.has("embers") and not play.hud._question.visible, "one click, and somebody stays awake")
	for id: String in Omens.SIGNS:
		o.wake(id)
	r.home().stock.elk = 40
	o._show("rise", r.home())
	play.hud.refresh()
	await frames()
	await button(tr("omen.rise.give"))
	check(play.menu and play.menu.page == "sleds", "the sleds can be loaded")
	var most := o.most_sleds()
	for i in 9:
		if not play.menu.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "+" and not b.disabled):
			break
		await button("+", play.menu)
	await button("–", play.menu)
	await button(tr("trek.plan.go"), play.menu)
	await frames(10)
	play = get_tree().current_scene
	var t := play.village.trial as Trek
	check(t != null and t.sleds == most - 1, "off they go, with %d sleds" % (most - 1))
	t.storm = false
	play.hud.refresh()
	await frames()
	await button(tr("trek.go"))
	check(t.phase == "march" and play.world.trial is TrekView, "on into the night")
	t.march = 1
	while t.phase == "march":
		r.tick(0.1)
	play.hud.refresh()
	await frames()
	var had := t.loads
	await button(Game.say("trek.wolves.give", {"n": float(t.rules.gives.wolves)}))
	check(t.gave.get("wolves", false) and t.loads < had and t.phase == "march", "the wolves get their share")
	t.phase = "gate"
	play.hud.refresh()
	await frames()
	await button(tr("trek.gate.give"))
	check(t.state == "given" and not play.hud._question.visible, "nobody says anything while it comes up")
	t.clock = 20.0
	await frames(4)
	check(play.eye.pace < 1.0 and absf(play.eye.turn) > 3.0, "and the eye turns round")
	play.hud.refresh()
	await frames()
	await button(tr("trek.go_on"))
	await button(tr("visit.home"))
	await frames(10)
	play = get_tree().current_scene
	check(play.village == r.home() and o.elk == "given", "and home again")

	# the same with a hard heart: nothing is given away
	await begin(hard)
	t = play.village.trial
	t.order("go")
	t.march = 1
	while t.phase == "march":
		hard.tick(0.1)
	t.answer(false)
	await frames()
	t.march = 4
	for lost: String in ["under the ice", "in the storm"]:
		hard.omens.cross_over(t)
		await frames(10)
		play = get_tree().current_scene
		t = play.village.trial
		t.storm = lost == "in the storm"
		had = t.sleds
		t.phase = "camp"
		t.way = 0.0
		t.order("go")
		if t.storm:
			t.blind = true
			for i in 200:
				hard.tick(0.1 * float(t.blind))
		else:
			t._lose_sled()
		await frames(30)
		check(t.sleds == had - 1 and (play.world.trial._left != null) != (lost == "in the storm"), "a sled stays behind " + lost)
	t.march = 8
	hard.omens.cross_over(t)
	await frames(10)
	play = get_tree().current_scene
	t = play.village.trial
	t._arrive()
	await frames(10)
	check(t.phase == "shut" and not play.world.trial._gate == null, "the gate stays shut")
	await button(tr("trek.turn"))
	await frames(10)
	play = get_tree().current_scene
	check(play.village == hard.home() and hard.omens.elk == "" and hard.omens.back.size() == 1, "and it is a long way home")


func ending() -> void:
	print("\n== the end")
	var r := Realm.begin(6)
	await begin(r)
	r.home().time = Village.season_start(4) - 0.1
	play.paused = false
	var last := await last_page()
	await button(tr("end.go_on"), last)
	await frames(10)
	check(play.village.year() == 1 and play.world.light.minute < 1.0 and play.hud.visible, "after the first winter it is spring (minute %.1f)" % play.world.light.minute)
	play.village.time += 400.0
	await frames(3)
	check(play.world.light.leaves == 1.0 and play.world.light.snow == 0.0, "and then summer")

	r = Realm.begin(6)
	await begin(r)
	r.home()._fall()
	last = await last_page()
	check(play.world.wolves and not play.hud.visible, "wolves come when the last fire is out")
	await button(tr("end.again"), last)
	await frames(6)
	play = get_tree().current_scene
	check(play is Play and play.village.over == "" and play.village.time < 2.0, "a new year can begin")


## Waits until the last words of a year stand there and can be clicked.
func last_page() -> Ending:
	Engine.time_scale = 6.0
	var last: Ending = null
	for i in 3600:
		await get_tree().process_frame
		if last == null:
			for c in play.get_children():
				last = c as Ending if c is Ending else last
		elif last._page.get_child_count() == 2 and last._page.get_child(1).modulate.a > 0.95:
			break
	Engine.time_scale = 1.0
	return last


## The two test scenes open from the title and lead back to it.
func testing() -> void:
	print("== mood test and stress test")
	Game.open_title()
	await frames(5)
	check(get_tree().root.find_children("*", "Button", true, false).all(func(b: Button) -> bool: return b.text not in [tr("menu.mood"), tr("menu.bench")]), "nobody sees the tests on the title")
	await button(tr("menu.settings"))
	check(await button(tr("menu.mood")), "the settings lead to the mood test")
	await frames(5)
	check(await button("mood.winter") and get_tree().current_scene.goal > 17.0, "winter comes at the push of a button")
	await button("menu.back")
	await frames(5)
	await button(tr("menu.settings"))
	check(await button(tr("menu.bench")), "the settings lead to the stress test")
	await frames(5)
	var bench: Node = get_tree().current_scene
	check(await button("bench.start"), "there is a button to start it")
	await frames(20)
	check(bench._scene == 0, "the measuring begins")
