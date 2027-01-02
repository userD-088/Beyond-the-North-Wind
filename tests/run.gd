extends Node
## Rule checks without graphics:  godot --headless --path . res://tests/run.tscn
## The numbers come from the concept paper, pages 26, 27 and 83.

const STEP := 0.1
var failed := 0


func _ready() -> void:
	var only := OS.get_cmdline_user_args()
	var tests: Array = get_script().get_script_method_list().map(func(m: Dictionary) -> String: return m.name).filter(func(m: String) -> bool: return m.ends_with("_test"))
	for test: String in tests if only.is_empty() else [only[0]]:
		print("\n== ", test)
		if not has_method(test):
			check(false, "there is such a test")
			continue
		var t := Time.get_ticks_msec()
		call(test)
		print("   %d ms" % (Time.get_ticks_msec() - t))
	print("\n", "ALL GOOD" if failed == 0 else "%d FAILED" % failed)
	get_tree().quit(1 if failed else 0)


## Reads "name=5" from the command line, so long tests can be split over several processes.
func arg(key: String, fallback: int) -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return int(a.get_slice("=", 1))
	return fallback


## The same for a word, "" without one.
func word(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.get_slice("=", 1)
	return ""


func check(ok: bool, what: String) -> void:
	print("   ", "ok    " if ok else "FAIL  ", what)
	if not ok:
		failed += 1


var _looked := {}         # [village, type]: how far round the fire there was no room for it, so that nobody looks there twice

func put(v: Village, type: String, from := Vector2(0, 8)) -> bool:
	if Data.buildings[type].has("forest"):   # cutters and hunters want trees around them
		from = Steward.wooded(v, type)
	elif Data.buildings[type].has("near_water"):
		var x: float = -20.0 + [0, 150, -150, 300, -300][v.count(type) / 8 % 5]       # further along the bank when this stretch is full
		from = Vector2(x, v.land.river_z(x) + v.land.river_half(x) + 10.0)
	elif Data.buildings[type].has("bog"):
		from = v.land.lake + Vector2(0, 46)
	var key := [v.get_instance_id(), type]
	var n: int = _looked.get(key, 0) if from == Vector2(0, 8) and not Data.buildings[type].get("shore", false) else 0
	if v.why_not(type, Land.cell(from), 0) in Steward.NEVER:
		return false
	Steward.rings = 110       # a big town reaches farther out than a steward looks
	var place := []
	while place.is_empty() and n < (2 * Steward.rings + 1) * (2 * Steward.rings + 1):
		place = Steward.search(v, type, from, n, 400)
		n += 400
	if from == Vector2(0, 8):
		_looked[key] = n - 400
	return not place.is_empty() and v.build(type, place[0], place[1])


## The realm in a file, whether the game saved it, with a note for the menu in front, or a test did.
static func opened(path: String) -> Realm:
	var f := FileAccess.open(path, FileAccess.READ)
	var d: Dictionary = f.get_var()
	return Realm.restore(d if d.has("rng") else f.get_var())


func run(v: Village, seconds: float) -> void:
	for i in int(seconds / STEP):
		v.tick(STEP)


## Something for the stores that nobody had to make.
func give(v: Village, goods: Dictionary) -> void:
	for good: String in goods:
		v.gain(good, goods[good])


## Both languages say the same things with the same blanks, and every text the game asks for exists.
func texts_test() -> void:
	var de := Data.read("lang/de.json")
	var en := Data.read("lang/en.json")
	check(de.keys() == en.keys(), "both files have the same %d texts in the same order" % de.size())
	var blank := RegEx.create_from_string("\\{(\\w+)\\}")
	var blanks := func(text: String) -> Array:
		var list := blank.search_all(text).map(func(m: RegExMatch) -> String: return m.get_string(1))
		list.sort()
		return list
	check(de.keys().filter(func(k: String) -> bool: return blanks.call(de[k]) != blanks.call(en.get(k, "")) or de[k].strip_edges() == "").is_empty(), "the blanks to fill in match")
	var mark := RegEx.create_from_string("\\[(\\w+)\\]")
	var marks := func(text: String) -> Array: return mark.search_all(text).map(func(m: RegExMatch) -> String: return m.get_string(1))
	check(de.keys().all(func(k: String) -> bool: return marks.call(de[k]) == marks.call(en.get(k, "")) and marks.call(de[k]).all(func(a: String) -> bool: return a in Keys.USUAL)), "and so do the keys they speak of")
	# texts named in the code as they are, and those put together from a list
	var code := ""
	for folder: String in ["src", "src/sim", "src/ui", "src/world"]:
		for file in DirAccess.get_files_at("res://" + folder):
			if file.ends_with(".gd"):
				code += FileAccess.get_file_as_string("res://%s/%s" % [folder, file])
	var word := RegEx.create_from_string("\"([a-z_]+(?:\\.[a-z_0-9]+)+)\"")
	var wanted := {"title": 1, "subtitle": 1, "chapter": 1, "advice": 1, "mode": 1, "yes": 1, "no": 1, "cost": 1, "decimal": 1, "line_hint": 1, "spread_hint": 1, "chop_hint": 1, "clear_hint": 1, "pull_hint": 1, "add_hint": 1, "turn_hint": 1, "trees_near": 1}
	for m in word.search_all(RegEx.create_from_string("(power|said\\.emit)\\(\"[^\"]*\"").sub(code, "", true)):
		if de.keys().any(func(k: String) -> bool: return k.begins_with(m.get_string(1).get_slice(".", 0) + ".")):
			wanted[m.get_string(1)] = 1
	var want := func(key: String, ends: Array) -> void:
		for end: String in ends:
			wanted[key + end] = 1
	for type: String in Data.buildings.keys() + ["hearth"]:
		want.call("b." + type, ["", ".d"])
	for good: String in Data.goods:
		want.call("good." + good, ["", ".d"])
		want.call("group." + Data.goods[good].group, [""])
	for id: String in Data.inventions:
		want.call("inv." + id, ["", ".d"])
		want.call("branch." + Data.inventions[id].branch, [""])
	for id: String in Data.annexes:
		want.call("annex." + id, ["", ".d"])
		if Data.annexes[id].at == ["gable"]:
			want.call("named." + id, [""])
	for i in Kit.PAINTS.size():
		want.call("paint.%d" % i, [""])
	for law: String in Data.laws:
		want.call("law." + law, ["", ".d"])
	for god: String in Data.gods:
		want.call("god." + god, ["", ".of", ".d"])
	for people: String in Data.peoples:
		want.call("people." + people, ["", ".leader", ".d"])
		if Data.peoples[people].has("asks"):
			want.call("ask." + people, ["", ".d"])
	for plot: String in Data.plots:
		want.call("plot." + plot, ["", ".d"])
		want.call("town." + plot, [""])
	for place: String in Data.places:
		want.call("place." + place, ["", ".d"])
		want.call("news.found." + place, [""])
		if Data.places[place].get("overgrown", false):
			want.call("news.reached." + place, [""])
		if Data.places[place].has("trial"):
			want.call("news.reached." + place, [""])
			want.call("trial." + Data.places[place].trial, [".begin", ".how", ".won", ".won.d"])
			if Data.places[place].trial != "torch":      # nobody fails at carrying a fire
				want.call("news.missed." + place, [""])
				want.call("trial." + Data.places[place].trial, [".lost"])
		want.call("learn.place." + place, [""])
	for kind: String in Data.units:
		if Data.units[kind] is Dictionary:
			want.call("war." + kind, [""])
	for estate: String in Village.ESTATES:
		want.call("estate." + estate, [""])
	for need: String in Data.rules.needs:
		want.call("mood.need." + need, [""])
	for part: String in ["crowd", "places", "feast", "realm", "court"]:
		want.call("mood." + part, [""])
	for group: String in Keys.GROUPS:
		want.call("keys." + group, [""])
		for action: String in Keys.GROUPS[group]:
			want.call(Keys.text(action), [""])
	want.call("", de.keys().filter(func(k: String) -> bool: return k.begins_with("keyname.")))
	want.call("loading.", ["land", "ground", "river", "forest", "stones", "houses"])
	want.call("menu.", ["mood", "bench"])
	want.call("new.", ["shore", "shore.d", "village", "village.d", "grown", "grown.d", "kingdom", "kingdom.d"])
	for i in Menu.NAMES:
		want.call("village.%d" % (i + 1), [""])
	for i in Loading.HINTS:
		want.call("hint.%d" % (i + 1), [""])
	for age: int in Ages.WHEN:
		want.call("age.%d" % age, ["", ".d", ".new"])
	want.call("age.0", [""])
	for state: String in ["known", "work", "open", "shut"]:
		want.call("tree." + state, [""])
	for tab: String in Hud.TABS:
		want.call("tab." + tab, [""])
	want.call("site.road.", ["none", "path", "planks", "mud"])
	for page: String in Hud.PAGES:
		want.call("page." + page, ["", ".d"])
	for tile: String in ["heads", "houses", "born", "died", "life", "age"]:
		want.call("people." + tile, ["", ".n", ".more", ".d"])
	want.call("flows.for.", ["found", "eat", "fire", "need", "build", "trade", "town", "army", "gift", "feast", "lost", "loot", "journey", "court"])
	for cause: String in ["infancy", "childbed", "sickness", "age", "hunger", "cold", "battle"]:
		want.call("people.dead." + cause, [""])
	for how: String in Data.crown.forms:
		want.call("crown." + how, ["", ".d"])
	for level: String in Data.crown.taxes.levels:
		want.call("tax." + level, [""])
	for how: String in Data.crown.volga:
		want.call("volga." + how, ["", ".d"])
		want.call("volga.go." + how, [""])
	for how: String in Data.crown.faiths:
		want.call("faith." + how, ["", ".says", ".d"])
		want.call("news.believed." + how, [""])
	want.call("news.", ["crowned", "election_won", "election_lost", "quarrel", "no_pay", "tolerated", "forbidden", "volga.war", "volga.trade", "volga.pact", "guards_home", "rise.clergy"])
	want.call("goals.elect.", ["2", "3"])
	for list: String in ["sell", "buy"]:
		want.call("stores." + list, [".on", ".off"])
	for page: String in ["goals", "learn", "thing", "talk", "court", "crown", "faith"]:
		want.call("page." + page, [".calls"])
	for kind: String in ["settlers", "explorers", "caravan", "journey", "voyage"]:
		want.call("party." + kind, [""])
	for tribe: String in Data.tribes:
		want.call("tribe." + tribe, [""])
	for f: String in Court.FACTIONS:
		want.call("faction." + f, ["", ".d"])
	for part: String in ["laws", "court", "gods", "land", "pasture"]:
		want.call("part." + part, [""])
	for post: String in Data.court.offices:
		want.call("office." + post, ["", ".d"])
	for id: String in Data.court.requests:
		want.call("request." + id, ["", ".d", ".yes"])
	for goal: String in Pages.STEWARD:
		want.call("steward." + goal, ["", ".d"])
	for how: String in ["tribute", "settle", "grow", "drive_out"]:
		want.call("fate." + how, ["", ".d"])
	for way: String in ["sign", "wed", "storm"]:
		want.call("tribe." + way, ["", ".d"])
	for bond: String in ["free", "treaty", "forced"]:
		want.call("tribe." + bond, [""])
	for field: String in ["begin", "storm", "won", "lost", "storm.won", "storm.lost"]:
		want.call("field." + field, ["", ".d"])
	for way: String in ["ice", "land", "ship"]:
		want.call("news", [".scouts." + way, ".alarm." + way])
	for id: String in Omens.SIGNS:
		want.call("omen." + id, ["", ".d", ".give", ".keep"])
		want.call("omen.line." + id, [""])
	want.call("omen.line.riddle", [""])
	for id: String in Omens.LOADS:
		want.call("omen.line." + id, [""])
	want.call("omen.rise", ["", ".d", ".give", ".keep"])
	want.call("omen.caravan", ["", ".d", ".honey", ".wood", ".keep"])
	want.call("trial.song", [".begin", ".how"])
	for i in int(Data.rules.trek.marches):
		want.call("trek.camp.%d" % i, [""])
	for what: String in Trek.MEETS.values():
		want.call("trek." + what, ["", ".give", ".keep"])
		want.call("trek.news." + what, [".give", ".keep"])
	for end: String in ["hungry", "late", "lost", "kept", "shut", "home"]:
		want.call("trek." + end, [""])
	for age in range(1, Realm.LAST_AGE + 1):
		var r := Realm.begin(1)
		r.age = age
		for step: Array in r.steps() + r.goals():
			want.call("goal." + step[0], ["", ".d"])
		want.call("goals.title.%d" % age, [""])
		want.call("age.%d" % age, ["", ".d"] if age == 1 else ["", ".d", ".tale"])
	for i in 4:
		want.call("season.%d" % i, ["", ".d"])
		want.call("stage.%d" % i, [""])
		want.call("year.feast.%d" % i, [""])
		want.call("news", [".feast.%d" % i, ".dance.%d" % i])
	for m in RegEx.create_from_string("said\\.emit\\(\"([\\w.]*[a-z])\"").search_all(code):
		wanted["news." + m.get_string(1)] = 1
	var missing := wanted.keys().filter(func(k: String) -> bool: return not de.has(k) and not de.has("news." + k))
	check(missing.is_empty(), "every text the code names exists %s" % [missing])
	var said := FileAccess.get_file_as_string("res://src/sim/advice.gd")
	var advice := RegEx.create_from_string("\"key\": \"(\\w+)\"|_wish\\(v, [^,]+, \"(\\w+)\"\\)|\\[\"\\w+\", \\d, \"(\\w+)\"\\]").search_all(said).map(func(m: RegExMatch) -> String: return m.get_string(1) + m.get_string(2) + m.get_string(3))
	advice.append_array(["elect", "prince", "king", "greathall", "highfort", "dragonyard", "great"])
	check(advice.size() > 70 and advice.all(func(k: String) -> bool: return k == "none" or de.has("advice." + k)), "the elders never lack words %s" % [advice.filter(func(k: String) -> bool: return k != "none" and not de.has("advice." + k))])
	# these are put together while playing; advice_test hears the ones about the village
	var spare := de.keys().filter(func(k: String) -> bool: return not wanted.has(k) and k.get_slice(".", 0) not in ["quality", "set", "key", "do", "note", "tool", "side", "news", "advice", "chron", "bench"])
	check(spare.is_empty(), "no text is left over %s" % [spare])
	var letters := "".join(de.values() + en.values()).replace("\n", "")
	var strange := range(letters.length()).filter(func(i: int) -> bool: return not Look.TEXT.has_char(letters.unicode_at(i))).map(func(i: int) -> String: return letters[i])
	check(strange.is_empty(), "the typeface knows every letter %s" % [strange])


## The number files lying next to the finished game: changes win, gaps and broken files fall back to the built-in ones.
func files_test() -> void:
	var folder := ProjectSettings.globalize_path("user://test_beside")
	DirAccess.make_dir_recursive_absolute(folder.path_join("data"))
	var file := folder.path_join("data/rules.json")
	var inside := Data.read("data/rules.json")
	var write := func(text: String) -> Dictionary:
		var f := FileAccess.open(file, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		return Data.read("data/rules.json", folder)
	var changed: Dictionary = write.call('{"scouts_minute": 3}')
	check(changed.scouts_minute == 3.0 and changed.raid == inside.raid, "a changed number counts, the rest stays")
	check(write.call('{"scouts_minute": 3,') == inside, "a broken file changes nothing")
	check(write.call("\uFEFF" + JSON.stringify(inside)) == inside, "a file saved by the Windows editor is readable")
	DirAccess.remove_absolute(file)
	check(Data.read("data/rules.json", folder) == inside, "no file, no change")
	check(Game.next_step(0, 20.0, 2.0) == 1 and Game.next_step(0, 20.0, 1.0) == 0 and Game.next_step(1, 14.0, 9.0) == 1 and Game.next_step(1, 8.0, 9.0) == 0 and Game.next_step(3, 40.0, 9.0) == 3,
		"the sharpness follows the graphics card, but without hurry")


## Every kind can do every thing with everything in its hands, and lands on its own bone sheet.
func figures_test() -> void:
	var crowd := Crowd.new()
	crowd.begin(0.1)
	var lost := []
	var beasts := Figures.BEASTS.keys()
	for kind: String in ["man", "woman", "child", "warrior", "stranger", "rider"] + beasts:
		for act: Crowd.Act in Crowd.Act.values():
			for hand: Crowd.Hand in Crowd.Hand.values():
				if kind in ["woman", "child"] and hand in [Crowd.Hand.CROSSBOW, Crowd.Hand.SIPHON]:
					continue      # only men are under arms with these
				crowd.add(kind, Vector3.ZERO, Vector2.DOWN, 1.0, act, hand, act * 3 + hand, 0.5)
				var way: Crowd.Way = crowd._ways[kind][act * 16 + hand]
				if way == null or way.frames < 4 or way.length <= 0.0:
					lost.append([kind, act, hand])
	check(lost.is_empty(), "%d kinds know every motion %s" % [6 + beasts.size(), lost])
	crowd.free()
	var bare := []
	for type: String in Data.buildings:
		if not Data.buildings[type].get("trees", false):
			bare += Data.buildings[type].get("crops", {}).keys().filter(func(crop: String) -> bool: return Plants.small(crop).get_surface_count() == 0)
	check(bare.is_empty(), "whatever is sown can be seen growing %s" % [bare])
	var silent := {}
	for file in ["src", "src/sim", "src/ui", "src/world"]:
		for name in DirAccess.get_files_at("res://" + file):
			if name.ends_with(".gd"):
				for m in RegEx.create_from_string("Sound\\.(?:ui|at)\\((?:[a-z_]+, )?\"([a-z_]+)\"").search_all(FileAccess.get_file_as_string("res://%s/%s" % [file, name])):
					if not Sound.LOUD.has(m.get_string(1)) or not ResourceLoader.exists("res://assets/sound/%s.ogg" % m.get_string(1)):
						silent[m.get_string(1)] = name
	check(silent.is_empty(), "every sound the code asks for exists %s" % [silent])


func land_test() -> void:
	for s in 20:
		var v := Village.new(s)
		var land := v.land
		var t := 0
		for i in land.trees:
			t += int(i != 0)
		var edge := Land.HALF - 5.0
		var from := Vector2(edge, land.river_z(edge))
		var open := land.way(land.riders, from, Village.FIRE + Vector2(0, 3))
		var free := 0
		var middle := Land.cell(Village.FIRE)
		for y in range(-15, 15):
			for x in range(-20, 20):
				free += int(land.forest(middle + Vector2i(x, y)) < 0.4 and not land.is_river(middle + Vector2i(x, y)))
		if s < 3:
			print("   seed %d: %d trees, %d free cells, way %d points, cost %.0f" % [s, t, free, open.size(), land.cost(land.riders, open)])
		if open.is_empty() or open[-1].distance_to(Village.FIRE) > 5.0:
			check(false, "seed %d: riders find the village over the ice" % s)
		if free < 700:
			check(false, "seed %d: there is room for a village (%d cells)" % [s, free])
		var banks := {}
		for at: Vector2 in [Vector2(0, land.river_z(0) + land.river_half(0)), land.lake + Vector2(0, 40), land.lake - Vector2(0, 40), land.lake + Vector2(40, 0), land.lake - Vector2(40, 0)]:
			var place := v.shore_place("pier", at)
			banks[place[1] if v.why_not("pier", place[0], place[1]) in ["", "why.forest"] else -1] = true
		if banks.size() < 4 or banks.has(-1):
			check(false, "seed %d: piers fit on every side of the lake %s" % [s, banks.keys()])


## Plays the plan from page 26 by a fixed list, the way a careful player would.
func play_year(v: Village, cutters: int, until := 1199.5) -> void:
	var list: Array[String] = []
	for i in cutters:
		list.append("woodcutter")
	list.append_array(["pier", "hunter", "house", "house", "field", "house", "landing", "house", "smithy", "bakery", "store", "tower"])
	var middle := Land.cell(Village.FIRE)
	var ring: Array[Vector2i] = []
	for y in range(-14, 15):
		for x in range(-11, 12):
			if absi(x) == 11 or absi(y) == 14:
				ring.append(middle + Vector2i(x, y))
	ring.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y)   # the river side first
	var next := v.sites.size()
	var led := false
	var go: Callable = v.realm.tick if v.realm else v.tick
	while v.over == "" and v.time < until:
		go.call(STEP)
		if int(v.time / STEP) % 10 != 0:
			continue
		if next < list.size() and v.unlocked(list[next]):
			var price := int(Data.buildings[list[next]].cost.get("wood", 0))
			if v.stock.wood >= price + (8 if v.season() == Village.WINTER else 0):
				if put(v, list[next]):
					next += 1
				elif v.stock.wood >= price:
					print("      no room for ", list[next])
					next += 1
		elif next >= list.size() and v.unlocked("fence") and v.tally.get("fence", 0) < 50 and v.stock.wood >= 20:
			while not ring.is_empty() and not v.build("fence", ring.pop_front()):
				pass
		for type: String in ["woodcutter", "pier", "hunter", "field", "bakery", "smithy"]:
			for s in v.sites:
				if s.type == type and s.built >= 1.0:
					if type == "field" and s.note in ["growing", "harvested", "winter", "too_late"] or type == "bakery" and s.note == "lack:rye" or type == "smithy" and s.note == "lack:iron" and v.season() == Village.WINTER:
						v.staff(s, false)
					elif not s.staffed:
						v.staff(s, true)
		if v.under_arms() and not led and v.time > v.raid_at + 8.0:
			led = true
			v.battle.let_captain_lead()


func plan_test() -> void:
	for cutters: int in [3, 2]:
		if arg("cutters", cutters) != cutters:
			continue
		var r := Realm.begin(arg("seed", 5))
		var v := r.home()
		var news: Array[String] = []
		var hear := func(key: String, _args: Dictionary, _at: Vector2) -> void: news.append("%.1f %s" % [v.time / 60.0, key])
		v.said.connect(hear)
		play_year(v, cutters, Village.season_start(Village.AUTUMN))
		print("   %d cutters, autumn: %s" % [cutters, goods(v)])
		play_year(v, cutters, Village.season_start(Village.WINTER))
		var fence: int = v.tally.get("fence", 0)
		print("   %d cutters, winter: %s, %d sites, %d m fence, %d families, spears made %d" % [cutters, goods(v), v.sites.size(), fence * 2, v.families, v.tally.get("spear", 0)])
		play_year(v, cutters)
		v.said.disconnect(hear)   # the lambda holds v, and v the lambda
		print("   ", ", ".join(news))
		print("   end: %s, hearths %d, families %d, loyalty %.0f, %s" % [v.over, v.hearths_burning(), v.families, v.loyalty, v.tally])
		if cutters == 3:
			check(v.count("house") == 4 and v.has("smithy") and v.has("tower"), "three cutters: every building stands")
			check(fence >= 35, "three cutters: most of the palisade stands by winter")
			check(v.tally.get("spear", 0) >= 10, "three cutters: ten spears")
			check(v.tally.get("lost", 0) == 0, "three cutters: nobody starves or freezes")
		else:
			check(fence < 25, "two cutters: the village is not finished by winter")


## What lies in the stores, without the empty shelves.
func goods(v: Village) -> String:
	return ", ".join(v.stock.keys().filter(func(g: String) -> bool: return v.stock[g] > 0).map(func(g: String) -> String: return "%s %d" % [g, v.stock[g]]))


## Which inventions somebody wants who follows the goals: first what the village needs, then what leads to the great hall.
const PATH := ["tally_stick", "brewing", "wells", "herbs", "ropes", "tanning", "charcoal", "bloomery", "bows", "shields", "stars", "drying", "hook_plough", "elders", "horns", "seed_choice", "rampart", "owners_marks", "nails", "shingles", "guest_right", "pitch", "old_signs", "loom", "goldsmithing",
	"court_offices", "envoys", "seals", "tall_houses", "stewards", "tribute_round", "ships", "three_fields", "dragon_taming", "mail", "horn_bows", "lamellar", "wire", "marriages", "harbour", "potash", "soap", "dyeing",
	"lime_burning", "brick_burning", "faith_talks", "writing", "glassmaking", "court_tailoring", "bell_casting", "taxes", "coinage", "friday_mosque", "ink_making", "parchment", "book_craft", "study_house", "great_offering", "icon_painting", "stone_walls", "crane", "builders_lodge", "fire_gilding", "enamelling", "domes", "cathedral_lodge",
	"cucumbers", "fish_ponds", "water_pipes", "schools", "hospital", "written_law", "trading_post"]

## Does what the elders say, nothing else. Every second of play is enough.
func obey(v: Village, a: Dictionary) -> void:
	var r := v.realm
	match a.key:
		"staff", "great_hands": v.staff(v.site(a.site), true)
		"leave": v.staff(v.site(a.site), false)
		"wait_wood", "wait_goods", "great_goods": pass
		"flax", "sow": v.site(a.site).crop = a.get("good", "flax")
		"buy": v.buys[a.good] = a.n
		"sell": v.sells[a.good] = 40
		"town_roofs", "town_food": put(r.town(a.town), "house" if a.key == "town_roofs" else "pier")
		"no_trees":
			if not v.move(v.site(a.site), Land.cell(Steward.wooded(v, v.site(a.site).type)), 0):
				v.demolish(v.site(a.site))
		"chop":
			var cells: Array[Vector2i] = []
			for i in range(-10, 30):
				var x := float(i * 2 * v.raid_from)
				cells.append(Land.cell(Vector2(x, v.land.river_z(x) + v.land.river_half(x) - 5.0)))
			v.order_chop(cells)
		"muster": v.muster()
		"line": v.battle.let_captain_lead()
		"fence", "fence_gap", "rampart":
			var middle := Land.cell(Village.FIRE)
			for i in 23 * 2 + 29 * 2:
				var c := Vector2i(i - 11, -14) if i < 23 else (Vector2i(11, i - 23 - 14) if i < 52 else (Vector2i(-11, i - 52 - 14) if i < 81 else Vector2i(i - 81 - 11, 14)))
				if a.key == "rampart" and v.land.fences.has(middle + c) and not v.land.ramparts.has(middle + c):
					v.pull_fence(middle + c)
				if v.why_not(a.type, middle + c, 0) == "":
					v.build(a.type, middle + c)
					break
		"learn":
			var can := Advice.teachable(r)
			can.sort_custom(func(x: String, y: String) -> bool: return (PATH.find(x) if x in PATH else 99) < (PATH.find(y) if y in PATH else 99))
			r.learn(can[0])
		"befriend", "peace": r.give(a.of, r.gifts(a.of)[0])
		"vote": r.propose(Advice.best_law(r))
		"elect", "prince", "king": r.elect()
		"crown": r.crown.be_crowned(word("form") if word("form") != "" else "crown")
		"faith": r.crown.believe(word("faith") if word("faith") != "" else "greek")
		"taxes": r.crown.set_taxes("mild")
		"volga": r.crown.settle_volga("trade")
		"fate": r.abroad.decide("grow" if r.towns.size() < 5 else "tribute")
		"request": if not r.court.answer(true): r.court.answer(false)
		"office":
			for post: String in Data.court.offices:
				if not r.court.offices.has(post):
					r.court.appoint(post, r.court.candidates(post)[0])
					break
		"steward": r.court.send_steward(r.town(a.of), r.court.candidates("steward:" + a.of)[0])
		"journey": r.abroad.set_out()
		"voyage": r.abroad.sail(r.abroad.good_cargo(), 8)
		"treaty": r.abroad.treaty(a.of)
		"tribe_gift": r.abroad.give(a.of, r.abroad.gift_for(a.of))
		"steppe": r.settle(a.of)
		"place": r.explore(a.of)
		"shore": r.explore("shore")
		"settle": r.settle("river")
		"annex": v.add(v.site(a.site), "wing", v.spot_for(v.site(a.site), "wing"))
		_:
			if a.has("type"):
				put(v, a.type)


var _led := -1

## Two seconds of somebody who does whatever the elders say.
func follow(r: Realm, but := "") -> String:
	var v := r.home()
	for i in 20:
		r.tick(STEP)
	if not r.demand.is_empty():
		r.answer("pay" if r.demand.has("voyage") or r.town(r.demand.town).can_pay(r.demand.takes) else "refuse")
	var a := Advice.of(v)
	if a.key != but:
		obey(v, a)
	if v.battle.raiding() and _led != v.year() and v.clock() > v.raid_at + 8.0:
		_led = v.year()
		v.battle.let_captain_lead()
	return a.key


## No check: lets the realm grow that comes with the game, in about three minutes. Needed again only if old saves no longer fit.
##   godot --headless --path . res://tests/run.tscn -- grow seed=43 to=assets/principality.save
func grow() -> void:
	var r := Realm.begin(arg("seed", 43))
	if word("load") != "":
		r = opened(word("load"))
	var v := r.home()
	var last := -1
	var great := ["highfort", "suntower", "birdship"]
	while v.over == "" and v.year() < 24 and not (r.deeds.has_all(great) and v.clock() > 390.0 and v.clock() < 410.0):
		follow(r, "dragonyard")
		if v.year() != last:
			last = v.year()
			print("   year %d: %d families, age %d, %s, great works %s" % [last + 1, v.families, r.age, v.record.get("raid", ""), v.sites.filter(func(s: Dictionary) -> bool: return s.has("stage")).map(func(s: Dictionary) -> String: return "%s %d %s" % [s.type, s.stage, s.note])])
		for s in v.sites:
			if s.has("stage") and s.stage < 4:      # its great works want for nothing
				var lacks: Dictionary = Data.buildings[s.type].stages[s.stage]
				for good: String in lacks:
					v.stock[good] = maxi(v.stock[good], int(lacks[good]))
		if r.deeds.has("highfort"):
			for type: String in great:
				if not r.deeds.has(type):
					put(v, type)
	for t in r.towns:
		Showcase.extend(t)
		for good: String in ["wood", "planks", "clay"]:      # so that the player can begin with something at once
			t.stock[good] = maxi(t.stock[good], t.room(good) / 3)
	for t: Village in r.towns.slice(1):      # its towns help each other out
		var way := r.open_route(v.plot, t.plot)
		for good: String in ["wood", "fish", "bread", "rye", "iron", "clothes", "salt"]:
			r.set_load(way, v.plot if v.stock[good] > t.stock[good] else t.plot, good, 15)
	for place: Array in [["dragon_swamp", "dragon_taming"], ["golden_mountain", "eternal_fire"], ["stone_head", "stone_song"]]:      # these are left to the player
		r.found.erase(place[0])
		r.known.erase(place[1])
	print("   year %d, %s, %d families, deeds %s, bound %d" % [v.year() + 1, v.over, v.families, r.deeds.keys(), r.abroad.bound()])
	var saves := Game.saves
	Game.saves = ""
	check(v.over == "" and Game.save_game("", r, word("to").trim_suffix(".save")), "the realm is kept")
	Game.saves = saves


## No check: lets that realm go on until it has elected a king and fired its first bricks, in about two minutes.
##   godot --headless --path . res://tests/run.tscn -- grow_king to=assets/kingdom.save
func grow_king() -> void:
	var r := Game.load_game(Menu.GROWN.grown)
	var v := r.home()
	for place: Array in [["dragon_swamp", "dragon_taming"], ["golden_mountain", "eternal_fire"], ["stone_head", "stone_song"]]:
		r.found[place[0]] = true
		r.known[place[1]] = true
	r.deeds.steppe = true
	r._sum()
	var first := ["lime_burning", "brick_burning"]
	while v.over == "" and v.year() < 20 and not (v.has("brickyard") and v.clock() > 390.0 and v.clock() < 410.0):
		for good: String in Data.rules.found.stock:
			v.stock[good] = maxi(v.stock[good], int(Data.rules.found.stock[good]))
		if r.town("black_earth") == null:
			r.settle("black_earth")
		for s in v.sites:
			if s.has("stage") and s.stage < 4:
				var lacks: Dictionary = Data.buildings[s.type].stages[s.stage]
				for good: String in lacks:
					v.stock[good] = maxi(v.stock[good], int(lacks[good]))
		for id: String in first:
			if r.why_not_learn(id) == "":
				r.learn(id)
		for type: String in ["dragonyard", "quarry", "sandpit", "limekiln", "brickyard"]:
			if v.unlocked(type) and not r.deeds.has(type) and v.sites.all(func(s: Dictionary) -> bool: return s.type != type):
				for good: String in Village.price(type):
					v.stock[good] = maxi(v.stock[good], int(Village.price(type)[good]))
				put(v, type)
		follow(r, "learn" if r.age == 4 else "")
	for t in r.towns:
		for good: String in ["wood", "planks", "clay"]:
			t.stock[good] = maxi(t.stock[good], t.room(good) / 3)
	print("   year %d, age %d, %s, %s families, works %s, stock %s" % [v.year() + 1, r.age, v.over, r.towns.map(func(t: Village) -> int: return t.families), r.deeds.keys(), goods(v)])
	var saves := Game.saves
	Game.saves = ""
	check(v.over == "" and r.age == 4 and Game.save_game("", r, word("to").trim_suffix(".save")), "the kingdom is kept")
	Game.saves = saves


## The night at the stone head and the hunt in the swamp: lost by whoever does nothing, won by whoever knows how.
func trial_test() -> void:
	for place: String in ["stone_head", "dragon_swamp", "stone_bird"].filter(func(p: String) -> bool: return word("place") in ["", p]):
		for lead: bool in [false, true]:
			var won := 0
			var longest := 0.0
			var rounds := 6
			for i in rounds:
				var r := Realm.begin(60 + i)
				r.known.merge({"court_offices": 1})
				r.parties.append({"kind": "explorers", "from": r.home().plot, "to": place, "left": 0.0, "whole": 1.0, "load": {}, "there": true})
				r.go_along()
				var v := r.field
				while v.trial.state == "":
					if i == 0 and lead and absf(v.trial.clock - 20.0) < STEP * 0.5:      # put away in the middle of it, and taken out again as from a file
						r.field = Village.restore(bytes_to_var(var_to_bytes(v.save())), r)
						v = r.field
					r.tick(STEP)
					if lead and int(v.trial.clock / STEP) % 10 == 0:
						v.trial.let_captain_lead()
				won += int(r.found.has(place))
				longest = maxf(longest, v.trial.clock)
				if i == 0:
					var half := Village.restore(v.save(), r)
					check(half.trial.state == v.trial.state and half.quest == place, "%s: a save keeps it" % place)
					r.leave_field()
					check(r.field == null and r.reached() == "", "%s: afterwards everybody goes home" % place)
			if lead:
				check(won >= rounds - 1, "%s: %d of %d succeed who know how, after %d seconds at most" % [place, won, rounds, longest])
			else:
				check(won == 0, "%s: whoever only watches fails (%d of %d won, at most %d seconds)" % [place, won, rounds, longest])
	for season in 4 if word("place") in ["", "golden_mountain"] else 0:
		var r := Realm.begin(70)
		r.home().time = Village.season_start(season) + 30.0
		r.home().land.freeze(season == Village.WINTER)
		r.parties.append({"kind": "explorers", "from": "home", "to": "golden_mountain", "left": 0.0, "whole": 1.0, "load": {}, "there": true})
		r.go_along()
		for i in 1200:
			r.tick(STEP)
		r.field = Village.restore(bytes_to_var(var_to_bytes(r.field.save())), r)
		var waits := r.field.trial.state == "" and not r.found.has("golden_mountain")
		r.field.trial.carry_up()
		check(waits and r.field.season() == [Village.SPRING, Village.SPRING, Village.AUTUMN, Village.WINTER][season] and absf(r.field.clock() / 60.0 - Data.rules.torch.minutes[season][1]) < 0.01 and r.field.land.frozen == (season == Village.WINTER) and r.found.has("golden_mountain") and r.field.trial.state == "won",
			"season %d: the torches wait at the foot of the golden mountain until somebody sends them up" % season)


## A newcomer who does nothing but what the elders say has to come through the winter.
func advice_test() -> void:
	for s: int in [arg("seed", 0)] if arg("seed", -1) >= 0 else [0, 1, 2, 3]:
		var r := Realm.begin(40 + s, false, s == 3)        # the last one begins with the small village
		var v := r.home()
		if s == 3:
			var types := v.sites.map(func(site: Dictionary) -> String: return site.type)
			check(types.count("house") >= 3 and Data.rules.start.village.sites.all(func(t: String) -> bool: return t in types) and v.sites.all(func(site: Dictionary) -> bool: return site.built == 1.0), "the small village stands: %s" % [types])
			check(v.families == 9 and v.homes() >= 9 and v.people.houses.size() == 9 and v.sites.all(func(site: Dictionary) -> bool: return site.staffed or not Data.buildings[site.type].get("work", false)), "everybody has a roof, and every workshop somebody")
			check(v.land.fences.is_empty() and v.stock.wood == int(Data.rules.start.village.stock.wood), "the palisade is left to the player")
		var heard: Array[String] = []
		var led := false
		var texts := Data.read("lang/de.json")
		var mute := {}
		v.said.connect(func(key: String, _args: Dictionary, _at: Vector2) -> void: if not texts.has("news." + key): mute["news." + key] = 1)
		while v.over == "" and v.time < 1199.5:
			r.tick(STEP)
			if int(v.time / STEP) % 20 != 0:
				continue
			var a := Advice.of(v)
			for key: String in ["advice." + a.key] + v.sites.map(func(site: Dictionary) -> String: return "note." + site.note.get_slice(":", 0)):
				if not texts.has(key):
					mute[key] = 1
			if heard.is_empty() or heard[-1].get_slice(" ", 1) != a.key:
				heard.append("%.1f %s" % [v.time / 60.0, a.key])
			obey(v, a)
			if v.battle.raiding() and not led and v.time > v.raid_at + 8.0:
				led = true
				v.battle.let_captain_lead()
		print("   seed %d: %s" % [s, ", ".join(heard)])
		check(mute.is_empty(), "everything said on the way has words %s" % [mute.keys()])
		check(v.over == "" and v.tally.get("lost", 0) == 0, "whoever follows the elders sees the spring: %d hearths, %d families, raid %s, %s" % [v.hearths_burning(), v.families, v.done.get("raid_result", "-"), v.tally])


## Whoever lives off the forest follows it once they have learned to look after it, and not before.
func forest_test() -> void:
	for known: bool in [false, true]:
		var r := Realm.begin(44)
		var v := r.home()
		if known:
			r.known.forest_care = true
			r._sum()
		for type: String in ["woodcutter", "hunter"]:
			put(v, type)
			var s: Dictionary = v.sites[-1]
			s.built = 1.0
			s.staffed = true
			for c in v.land.trees_near(Land.cell(Village.middle(s)), 34.0):
				v.land.fell(c)
		var was := v.sites.map(func(s: Dictionary) -> Vector2i: return s.cell)
		for i in 600:
			r.tick(STEP)
		var moved := v.sites.filter(func(s: Dictionary) -> bool: return s.cell != was[v.sites.find(s)])
		if known:
			check(moved.size() == 2 and v.sites.all(func(s: Dictionary) -> bool: return s.built >= 1.0 and s.staffed and s.note == "" and v.land.trees_near(Land.cell(Village.middle(s)), 26.0).size() > 15), "foresters move on to the next wood and go on working %s" % [v.sites.map(func(s: Dictionary) -> String: return "%s %s %.1f %s %s %d" % [s.type, s.note, s.built, s.staffed, s.cell, v.land.trees_near(Land.cell(Village.middle(s)), 26.0).size()])])
		else:
			check(moved.is_empty() and v.sites[0].note == "no_trees" and Advice.of(v).key == "no_trees", "nobody else moves house without being told to")


## Every workshop makes what it promises once it has the goods, and everything that is needed can be made or bought somewhere.
func chains_test() -> void:
	var made := {}
	var used := {}
	for type: String in Data.buildings:
		var def: Dictionary = Data.buildings[type]
		for rec: Dictionary in def.get("recipes", []):
			made.merge(rec.makes)
			used.merge(rec.get("takes", {}))
		made.merge(def.get("crops", {}))
		used.merge(def.cost)
		used.merge(def.get("eats", {}))
		for stage: Dictionary in def.get("stages", []):
			used.merge(stage)
	for kind: String in Data.units.levy:
		used.merge(Data.units[kind].get("takes", {}))
	var bought := {}
	for people: String in Data.peoples:
		bought.merge(Data.peoples[people].sells)
		bought.merge(Data.peoples[people].get("later", {}))
		bought.merge(Data.peoples[people].get("crown", {}))
	for good: String in Data.rules.voyage.brings + Data.rules.voyage.crown_brings:
		bought[good] = 1
	for tribe: String in Data.tribes:
		bought.merge(Data.tribes[tribe].pays)
	bought.merge(Data.rules.signs.caravan.brings)
	check(used.keys().all(func(g: String) -> bool: return made.has(g) or bought.has(g)), "nothing is asked for that nobody makes or sells %s" % [used.keys().filter(func(g: String) -> bool: return not made.has(g) and not bought.has(g))])
	check(Data.goods.keys().all(func(g: String) -> bool: return made.has(g) or bought.has(g)), "every good comes from somewhere %s" % [Data.goods.keys().filter(func(g: String) -> bool: return not made.has(g) and not bought.has(g))])
	var silent := []
	for type: String in Data.buildings:
		if arg("part", -1) >= 0 and Data.buildings.keys().find(type) % 6 != arg("part", 0):
			continue
		var def: Dictionary = Data.buildings[type]
		for i in def.get("recipes", []).size():
			var plot: String = def.recipes[i].get("plot", "salt" if def.has("spring") else "home")
			var v := Village.new(7, null, plot)
			v.visit = {}
			v.raid = {}
			v.families = 12
			for good: String in v.stock:
				v.stock[good] = 400
			if not put(v, type):
				silent.append([type, "no room"])
				continue
			for good: String in v.stock:
				v.stock[good] = 12
			v.stock.wood = 50
			var s := v.sites[0]
			s.built = 1.0
			s.pick = i
			v.staff(s, true)
			run(v, 330.0)
			if not def.recipes[i].makes.keys().all(func(g: String) -> bool: return v.tally.get(g, 0) > 0):
				silent.append([type, i, s.note])
	check(silent.is_empty(), "every recipe of every workshop works %s" % [silent])


## The great work puts its goods by, calls hands from where they are missed least and sends them back.
## Buildings grow the way their owner likes, and nobody is walled in by it.
func annex_test() -> void:
	var v := Village.new(41)
	var all := {}
	for good: String in Data.goods:
		all[good] = 4000
	give(v, all)
	# everything the list promises can be built on, and does what it says
	var bad := []
	for id: String in Data.annexes:
		var def: Dictionary = Data.annexes[id]
		for type: String in def.on:
			for at: String in def.at:
				v.time = 0.0         # it stays the first morning of spring
				give(v, all)
				if not put(v, type, Vector2(0, 40)):
					bad.append(["no room for", type])
					continue
				var s: Dictionary = v.sites[-1]
				s.built = 1.0
				var before := [v.homes(), v.room("wood") + v.room("jewel") + v.room("fur") + v.room("bread") + v.room("candle") + v.room("sword"), v.fires(), v._extra.get("joy", 0.0)]
				var first := Village.area(s)
				if not v.add(s, id, at):
					bad.append([id, type, at, v.why_not_add(s, id, at)])
					continue
				var grew: int = Village.area(s).get_area() - first.get_area()
				for i in int(def.seconds) + 1:
					v.tick(1.0)
				var after := [v.homes(), v.room("wood") + v.room("jewel") + v.room("fur") + v.room("bread") + v.room("candle") + v.room("sword"), v.fires(), v._extra.get("joy", 0.0)]
				if (after[0] > before[0]) != def.has("homes") or (after[1] > before[1]) != def.has("room") or (after[2] < before[2]) != (def.has("saves") and v.families * 0.6 < before[2]) or (after[3] > before[3]) != def.has("joy") or (grew > 0) != def.has("grow") or v.annexes(id) != 1:
					bad.append([id, type, at, before, after, grew])
				v.demolish(s)
	check(bad.is_empty(), "every annex fits where the list says and does what it promises %s" % [bad])
	bad = Data.annexes.keys().filter(func(id: String) -> bool: return not Data.inventions.has(Data.annexes[id].get("needs", "lime_burning")))
	check(bad.is_empty(), "and there is a way to learn it %s" % [bad])
	check(v._used.size() == 9, "nothing is left on the ground after they are gone")
	# a house that grows in every direction
	v.time = 0.0
	put(v, "house", Vector2(0, 40))
	var h: Dictionary = v.sites[-1]
	check(v.why_not_add(h, "wing", "left") == "why.busy", "first the house, then what is built on")
	run(v, 17.0)
	var wood: int = v.stock.wood
	check(v.add(h, "wing", "left") and v.stock.wood == wood - 14 and not v.add(h, "wing", "right"), "one thing after the other")
	run(v, 15.0)
	check(v.why_not_add(h, "patch", "left") == "why.spot", "one thing in one place")
	for more: Array in [["wing", "right"], ["pen", "back"], ["loft", "roof"], ["gable_owl", "gable"]]:
		v.add(h, more[0], more[1])
		run(v, 17.0)
	check(h.add.size() == 5 and v.homes() == 5 and Village.area(h) == Rect2i(h.cell - Vector2i(1, 1), Vector2i(6, 5)), "a house for five families on a larger plot: %d, %s" % [v.homes(), Village.area(h)])
	check(Village.middle(h) == Vector2(h.cell + Vector2i(2, 2)) * Land.CELL + Land.CORNER, "the hearth stays where it was")
	check(v.land.rise(Village.area(h)) < 0.01, "and it stands on level ground")
	check(v.why_not("house", h.cell + Vector2i(5, 0), 0) == "why.taken" and v.why_not("house", h.cell + Vector2i(6, 0), 0) == "", "neighbours keep their distance from the wing")
	var twin := Village.restore(v.save())
	check(twin.homes() == 5 and twin.site_at(h.cell - Vector2i(1, 0)).get("id", -9) == h.id and twin.sites[0].add == h.add, "a saved house comes back with everything on it")
	wood = 20
	v.stock.wood = wood
	v.take_off(h, Village.annex_at(h, "left"))
	check(v.homes() == 4 and v.site_at(h.cell - Vector2i(1, 0)).is_empty() and v.stock.wood == wood + 7, "what is torn down gives half of its wood and the ground back")
	var turned := []
	for rot in 4:
		var s := {"type": "smokehouse", "cell": Vector2i(100, 100), "rot": rot, "add": [{"id": "bench", "at": "right"}]}
		var side := Vector2(Village.area(s).get_center()) - Vector2(Village.core(s).get_center())
		var strip := Village.area(s).grow(0).end + Village.area(s).position - Village.core(s).end - Village.core(s).position
		turned.append(Vector2(strip).normalized().is_equal_approx(Vector2(1, 0).rotated(rot * PI / 2)) and side.length() < 1.5)
	check(turned == [true, true, true, true], "right stays right, whichever way the house looks %s" % [turned])
	# bench and autumn
	v = Village.new(41)
	give(v, all)
	put(v, "carpenter")
	var c: Dictionary = v.sites[-1]
	run(v, 20.0)
	var speed := func() -> float:
		v.stock.woodware = 0
		c.work = 0.0
		run(v, 10.0)
		return c.work
	var alone: float = speed.call()
	v.add(c, "bench", "right")
	run(v, 11.0)
	var helped: float = speed.call()
	check(is_equal_approx(helped, alone * 1.4), "a second bench gets more done: %.3f, %.3f in ten seconds" % [alone, helped])
	put(v, "house")
	run(v, 17.0)
	v.add(v.sites[-1], "patch", "back")
	run(v, 6.0)
	v.stock.cabbage = 0
	while v.season() < Village.AUTUMN:
		v.tick(STEP)
	check(v.stock.cabbage == 8, "the patch gives %d cabbages in autumn" % v.stock.cabbage)
	# houses all round a house: the last way out stays open
	v = Village.new(41)
	give(v, all)
	var middle := Land.cell(Vector2(-10, 14))
	v._clear(Rect2i(middle, Vector2i(14, 14)))
	for y in 3:
		for x in 3:
			v.build("house", middle + Vector2i(x, y) * 5)
	run(v, 17.0)
	check(v.sites.size() == 9, "nine houses in three rows")
	var walled := 0
	for round in 2:
		for s in v.sites:
			for more: Array in [["patch", "back"], ["wing", "left"], ["wing", "right"]]:
				if v.why_not_add(s, more[0], more[1]) == "why.walled":
					walled += 1
				v.add(s, more[0], more[1])
				run(v, 15.0)
	var ways := v.sites.map(func(s: Dictionary) -> bool: return not v.land.walkers.get_id_path(Village.doorstep(s), Land.cell(Village.FIRE + Vector2(0, 3))).is_empty())
	check(walled > 0 and ways.all(func(open: bool) -> bool: return open), "wings close the alleys but never the last way to the fire: %d refused, %d families" % [walled, v.homes()])


## Fields as large as one likes, and walls with towers and gates in them.
func build_test() -> void:
	var v := Village.new(11)
	v.families = 9
	v.stock.merge({"wood": 40, "tools": 4}, true)      # less than there is room for, or nothing could come back
	var at := Land.cell(Village.FIRE + Vector2(0, 30))
	for c in v.land.trees_near(at, 60.0):
		v.land.fell(c)
	var wood: int = v.stock.wood
	check(v.build("field", at, 0, Vector2i(12, 5)) and v.build("field", at - Vector2i(10, 0)) and v.stock.wood == wood, "land costs no wood")
	var wide: Dictionary = v.sites[0]
	var usual: Dictionary = v.sites[1]
	check(Village.area(wide) == Rect2i(at, Vector2i(12, 5)) and v.site_at(at + Vector2i(11, 4)).id == wide.id and v.why_not("house", at + Vector2i(12, 0), 0) == "why.taken", "a field lies where it was drawn out")
	check(Village.crew(wide) == 2 and Village.crew(usual) == 1 and is_equal_approx(v.bears(wide, "rye"), 2.0 * v.bears(usual, "rye")), "twice the land bears twice as much and takes twice the hands")
	run(v, 60.0)
	check(wide.sown > 0.0 and absf(wide.sown - usual.sown - 6.0) < 0.5 and v.staffed() == 3, "it is broken and sown by as many more in the same time: %.1f and %.1f" % [usual.sown, wide.sown])
	check(v.build("orchard", at + Vector2i(0, 8), 0, Vector2i(10, 8)) and v.stock.wood == wood - 16 and v.stock.tools == 0, "four times the trees cost four times the wood")
	v.demolish(v.sites[2])
	check(v.stock.tools == 4 and v.stock.wood == wood, "and it comes back while nothing stands yet")
	var twin := Village.restore(v.save())
	check(twin.site_at(at + Vector2i(11, 4)).get("id", -9) == wide.id and twin.bears(twin.sites[0], "rye") == v.bears(wide, "rye"), "its size is saved")
	v.stock.merge({"wood": 600, "planks": 60, "iron": 6}, true)
	# a palisade with a gate
	var line := Play.trail(at + Vector2i(-12, 16), at + Vector2i(13, 16))
	check(line.all(func(c: Vector2i) -> bool: return v.build("fence", c)), "a palisade of %d pieces" % line.size())
	var place := v.wall_place("stakegate", Land.centre(at + Vector2i(0, 16)) + Vector2(1.0, 2.5))
	check(place[1] == 0 and v.build("stakegate", place[0], place[1]) and v.land.fences.size() == line.size() and v.land.gates.size() == 2, "a gate takes the place of two pieces and looks outwards")
	var through := v.land.way(v.land.walkers, Land.centre(at + Vector2i(-3, 12)), Land.centre(at + Vector2i(-3, 20)))
	var crossed := false
	for i in through.size() - 1:
		crossed = crossed or Array(Play.trail(Land.cell(through[i]), Land.cell(through[i + 1]))).any(func(c: Vector2i) -> bool: return v.land.gates.has(c))
	check(crossed, "whoever wants to go out takes the gate")
	check(v.land.fence_between(Land.centre(at + Vector2i(1, 14)), Land.centre(at + Vector2i(1, 18))).x > 0, "strangers stand before a closed one")
	place = v.wall_place("tower", Land.centre(at + Vector2i(8, 17)))
	check(v.build("tower", place[0], place[1]) and v.land.fences.size() == line.size() - 2 and v.land.walkers.is_point_solid(at + Vector2i(8, 16)), "a tower grows out of the wall")
	check(v.wall_place("gate", Land.centre(at + Vector2i(0, 30))).is_empty(), "and far from any wall it stands where one likes")
	for c in Play.trail(at + Vector2i(14, 6), at + Vector2i(14, 15)):
		v.build("fence", c)
	check(v.wall_place("gate", Land.centre(at + Vector2i(15, 10)))[1] == 3, "in the east a gate looks to the east")
	v.demolish(v.sites.filter(func(s: Dictionary) -> bool: return s.type == "stakegate")[0])
	check(v.land.gates.is_empty() and not v.land.fences.has(Land.cell(Land.centre(at + Vector2i(0, 16)) + Vector2(1.0, 0.0))), "torn down it leaves a gap")


## Roads that somebody lays, and the trails that come by themselves.
func roads_test() -> void:
	var v := Village.new(11)
	v.visit = {}
	v.raid = {}
	v.families = 12
	give(v, {"wood": 600, "planks": 100, "tools": 10})
	check(put(v, "store") and put(v, "sawpit", Vector2(46, 26)) and put(v, "sawpit") and put(v, "house"), "a store, two saw pits and a house")
	var store: Dictionary = v.sites[0]
	var pit: Dictionary = v.sites[1]
	for s in v.sites:
		s.built = 1.0
		v.site_changed.emit(s)
	give(v, {"wood": 40})
	var wood: int = v.stock.wood
	var line := v.land.walkers.get_id_path(Village.doorstep(pit), Village.doorstep(store))
	check(line.all(func(c: Vector2i) -> bool: return v.build("road", c)) and v.land.roads.size() == line.size() and v.stock.wood == wood and v.why_not("road", line[1], 0) == "why.taken", "a path of %d cells costs nothing" % line.size())
	check(v.road_of(pit) == 1 and v.road_of(v.sites[2]) == 0 and v.haul(pit) == 0.0, "it leads to the store, but in spring it is mud")
	v.time = 400.0
	check(is_equal_approx(v.haul(pit), float(Data.rules.roads.path)), "in summer it is dry")
	v.pull_fence(line[line.size() / 2])
	check(v.road_of(pit) == 0, "with a gap in it it leads nowhere")
	check(line.all(func(c: Vector2i) -> bool: return v.build("plankroad", c)) and v.stock.wood == wood - line.size() and v.road_of(pit) == 2, "split logs take its place, for wood")
	v.time = 100.0
	check(is_equal_approx(v.haul(pit), float(Data.rules.roads.planks)) and v.why_not("road", line[1], 0) == "", "no mud on them, not even in spring")
	for s: Dictionary in [pit, v.sites[2]]:
		v.staff(s, true)
		s.work = 0.0
	v.tick(STEP)
	v.tick(STEP)
	check(pit.work > v.sites[2].work * (1.0 + 0.9 * float(Data.rules.roads.planks)), "who has one is faster: %.4f and %.4f" % [pit.work, v.sites[2].work])
	# a wall across it, and a gate in the wall
	var mid: Vector2i = line[line.size() / 2]
	check(v.build("fence", mid) and v.road_of(pit) == 0, "a palisade closes it")
	v.pull_fence(mid)
	check(v.road_of(pit) == 2 and Village.restore(v.save()).land.roads == v.land.roads, "without it, it is open again, and it is saved")
	var far := Land.cell(Village.FIRE + Vector2(0, 90))
	for c in v.land.trees_near(far, 30.0):
		v.land.fell(c)
	for c in Play.trail(far + Vector2i(-6, 0), far + Vector2i(6, 0)):
		v.build("fence", c)
	var place := v.wall_place("stakegate", Land.centre(far))
	check(v.build("stakegate", place[0], place[1]), "a gate")
	for i in range(-4, 5):
		v.build("road", place[0] + Vector2i(1, i))
	check(range(-4, 5).all(func(i: int) -> bool: return v.land.roads.has(place[0] + Vector2i(1, i))) and v.why_not("road", far + Vector2i(5, 0), 0) == "why.taken", "a road goes out through the gate and not through the palisade")
	v.demolish(v.sites[-1])
	check(v.build("house", place[0] + Vector2i(-1, 1)) and not v.land.roads.has(place[0] + Vector2i(1, 2)), "who builds on a road takes it away")
	# trails: two hamlets far from the fire
	v = Village.new(11)
	v.families = 20
	for c in v.land.trees_near(Land.cell(Vector2(0, 60)), 90.0):
		v.land.fell(c)
	for middle: Vector2 in [Vector2(-52, 62), Vector2(52, 62)]:
		for i in 4:
			give(v, {"wood": 60})
			put(v, "house", middle)
	var ways := Ways.new(v)
	ways.at_once = true
	ways.renew()
	var doors := v.sites.map(func(s: Dictionary) -> Vector2: return v.door(s))
	var star := 0.0
	var long_way := 0
	for i in doors.size():
		star += doors[i].distance_to(Village.FIRE)
		check(ways.way(doors[i], Village.FIRE + Vector2(0, 3))[-1].distance_to(Village.FIRE) < 6.0, "from the door to the fire")
		for j in i:
			if doors[i].distance_to(doors[j]) < 40.0:
				var along := ways.way(doors[i], doors[j])
				long_way += int(Ways._length(along) > doors[i].distance_to(doors[j]) * 2.2 + 8.0)
	check(long_way == 0, "neighbours have a trail of their own, nobody goes round by the fire")
	var trodden := 0.0
	for i in ways.net.get_point_ids():
		for j in ways.net.get_point_connections(i):
			trodden += ways.net.get_point_position(i).distance_to(ways.net.get_point_position(j)) * 0.5
	check(doors.size() == 8 and trodden < star * 0.75, "one way out to a hamlet, not one from every door: %d metres, %d as a star" % [trodden, star])
	check(ways.worn().count(0) < ways.worn().size() - 200, "and it shows on the ground")
	ways.free()


func great_test() -> void:
	var v := Village.new(7)
	v.visit = {}
	v.raid = {}
	v.families = 30
	for type: String in ["store", "greathall", "sawpit", "potter", "potter", "carpenter", "weaver", "tailor", "tanner", "smithy", "bakery", "pier"]:
		give(v, {"wood": 60, "clay": 20})
		check(put(v, type), "room for " + type)
	var hall: Dictionary = v.sites[1]
	for s in v.sites:
		if s != hall:
			s.built = 1.0
			v.staff(s, true)
	v.families = v.staffed()
	for good: String in v.stock:
		v.stock[good] = 20
	v.staff(hall, true)
	run(v, 1.0)
	check(hall.waiting and v.staffed() == v.families and v.put_by.has("clay"), "the great work waits for its goods and nobody leaves the old work")
	run(v, 60.0)
	check(v.stock.clay >= 18 and v.sites[3].note == "put_by", "no potter touches the clay (%d, %s)" % [v.stock.clay, v.sites[3].note])
	v.stock.merge({"wood": 90, "clay": 45}, true)
	run(v, 1.0)
	check(hall.staffed and v.staffed() <= v.families and v.sites[11].staffed, "then the craftsmen come, and the fishermen stay (%s)" % [hall.get("lent")])
	run(v, 250.0)
	check(hall.stage == 1 and hall.waiting and v.staffed() == v.families and not hall.has("lent"), "after the first stage all are back at their work")
	v.demolish(hall)
	check(v.put_by.is_empty(), "nothing is put by for a hall that is given up")
	check(put(v, "greathall"), "but one can begin again")
	hall = v.sites[-1]
	v.staff(hall, true)
	for i in 4:
		for good: String in v.stock:
			v.stock[good] = 150
		run(v, 1.0)
		hall.work = 0.99
		run(v, 8.0)
	check(hall.built == 1.0 and not hall.staffed and v.staffed() == v.families, "the hall gets finished and everybody goes home (%s)" % [hall])
	check(not v.staff(hall, true) and not hall.waiting, "and nobody can be sent there any more")
	v.stock.merge({"iron": 20, "wood": 90, "spear": 30, "tools": 0}, true)
	run(v, 90.0)
	check(v.stock.tools > 0, "the smith makes what is scarcest (%s)" % [v.sites.filter(func(s: Dictionary) -> bool: return s.type == "smithy")])
	# of four great works the elders speak of the one that is begun, because the others have to wait for it
	var r := prince()
	for type: String in ["store", "sawpit", "carpenter"]:
		put(r.home(), type)
		r.home().sites[-1].built = 1.0
	var first := Advice._princely_work(r.home())
	check(put(r.home(), "birdship"), "room for a ship")
	var then := Advice._princely_work(r.home())
	check(first.key == "highfort" and then.key == "great_hands" and then.site == r.home().sites[-1].id, "the elders want the castle first, but hands for the ship once that is begun (%s, %s)" % [first, then])


## The decisions about the whole people, one after the other.
func realm_test() -> void:
	var r := Realm.begin(3)
	var v := r.home()
	r.tick(STEP)
	check(not v.unlocked("fence") and v.why_not("fence", Land.cell(Vector2(30, 20)), 0) == "why.unknown", "nobody knows how to build a palisade yet")
	for i in 3700:
		r.tick(STEP)
	check(r.known.has("palisade") and r.known.has("barter") and v.unlocked("fence"), "after six minutes the first two masters are done")
	check(r.why_not_learn("horses") == "learn.age" and r.why_not_learn("shield_wall") == "learn.after" and r.learn("bows"), "some things have to wait, others can begin")
	check(r.why_no_vote() == "vote.no_thing", "no assembly without a place for it")
	give(v, {"wood": 40, "mead": 10, "honey": 30, "silver": 30, "feast": 6})
	put(v, "thing")
	put(v, "idol")
	for s in v.sites:
		s.built = 1.0
	var passed := 0
	for i in 40:
		r.voted = -1
		r.laws.clear()
		passed += int(r.propose("fair_day", true))
		v.stock.mead = 10
	check(passed > 30, "a popular plan with mead for everyone passes nearly always (%d of 40)" % passed)
	passed = 0
	for i in 40:
		r.voted = -1
		passed += int(r.propose("arms_duty"))
	check(passed < 10, "an unpopular one hardly ever (%d of 40)" % passed)
	check(r.offer(v, "mokosch", "honey") and r.power("yield.field") > 0.0, "an offering brings favour, and favour a better harvest")
	r.relations.finns = 0.0
	check(r.give("finns", "silver") and r.relations.finns > 5.0 and not r.give("finns", "silver"), "one gift each season warms a neighbour")
	r.relations.finns = 40.0
	check(r.marry("finns") and r.calm("finns"), "a wedding binds two peoples")
	# the demand of the Avars, and what follows from each answer
	for how: String in ["pay", "refuse", "bargain"]:
		var q := Realm.begin(8)
		var w := q.home()
		w.visit = {}
		w.time = Village.season_start(4) + 11.4 * 60.0
		w.done = {"ask.avars": false, "scouts": true, "due": 0}
		w.raid = {}
		give(w, {"fur": 20, "bread": 20})
		q.tick(STEP)
		check(q.demand.get("by", "") == "avars", "the Avars come for their dues in autumn")
		check(q.answer(how), "one can %s" % how)
		if how == "pay":
			check(q.demand.is_empty() and q.calm("avars") and w.raid.is_empty(), "whoever pays is left alone this year")
		elif how == "refuse":
			check(q.demand.is_empty() and w.raid.get("way", "") == "ice", "whoever refuses will see them on the ice")
		else:
			check(not q.demand.is_empty() and not q.answer("bargain"), "one bargains only once")
	# the second age, a new town, a battle in the field, and all of it in a save
	r.known.merge({"bows": true, "tanning": true, "ropes": true, "wells": true, "herbs": true, "charcoal": true, "shields": true, "brewing": true, "elders": true})
	v.families = 20
	v.loyalty = 80.0
	give(v, {"wood": 200, "bread": 100, "spear": 20, "shield": 10, "bow": 6})
	check(r.can_elect() and r.elect() and r.age == 2 and r.masters.size() == 4, "the assembly elects a chief, and a fourth master comes")
	check(r.settle("river") and v.families == 15, "five families leave with their embers")
	for i in 3000:
		r.tick(STEP)
	check(r.towns.size() == 2 and r.towns[1].hearth > 0.0 and r.towns[1].families == 5, "and light a fire somewhere else")
	var far := r.towns[1]
	for good: String in far.stock:
		far.stock[good] = 0
	give(v, {"bread": 200, "silver": 40, "planks": 40})
	r.parties.clear()
	for i in 200:
		r._share(STEP)
	check(r.parties.size() == 1 and Data.goods[r.parties[0].load.keys()[0]].has("eat"), "the first waggon brings food to the hungry (%s)" % [r.parties.map(func(p: Dictionary) -> Dictionary: return p.load)])
	r.demand = {"by": "khazars", "town": "home", "takes": {"fur": 99}, "until": r.now() + 100.0, "bargained": false}
	give(v, {"spear": 20, "shield": 10, "bow": 6})
	var arms: int = v.stock.spear
	check(r.answer("field") and r.place() == r.field and r.field.battle.men().size() >= 20, "the men march out: %d" % (r.field.battle.men().size() if r.field else 0))
	for i in 1200:
		r.tick(STEP)
	check(r.field.battle.raiding(), "the Khazars are there")
	var bytes := var_to_bytes(r.save())
	var payer := Realm.restore(bytes_to_var(bytes))
	payer.field = null
	payer.masters.fill("bows")      # everybody is busy
	payer.deeds.greathall = true
	payer.found.shore = true
	for i in 20:
		payer.home().land.ramparts[Vector2i(i, 0)] = 1
	give(payer.home(), {"honey": 30})
	check(not payer.can_elect() and Advice._beyond(payer.home()).key == "peace", "whoever only ever pays the Khazars hears how to find peace with them")
	var copy := Realm.restore(bytes_to_var(bytes))
	check(copy.save() == r.save(), "a loaded realm equals the saved one (%d kB)" % [bytes.size() / 1024])
	r.field.battle.let_captain_lead()
	for i in 4000:
		if r.field.done.has("raid_result"):
			break
		r.tick(STEP)
	check(r.field.done.has("raid_result"), "the battle ends: %s, %s" % [r.field.done.get("raid_result", "-"), r.field.tally])
	r.leave_field()
	check(r.place() == v and v.stock.spear <= arms, "and those who are left come home")


## The way up to the old sanctuary has to be cut free, by the player or by those who wait there.
## A people in its third age: everything learned, a town of forty families with full stores.
func prince(from_seed := 5) -> Realm:
	var r := Realm.begin(from_seed)
	r.age = 3
	for id: String in Data.inventions:
		if Data.inventions[id].age <= r.age:
			r.known[id] = true
	var v := r.home()
	v.time = 3.0 * 1200.0
	v.visit = {}
	v.raid = {}
	Steward.raise(v, 40, ["thing", "temple", "stable", "smithy", "weaver", "market", "shipyard", "boyarcourt", "barracks"] + Abroad.SETTLERS)
	stock_up(r)
	r._sum()
	return r


## The same people some generations later: a kingdom that has learned everything its faith allows.
func king(from_seed := 5, faith := "") -> Realm:
	var r := prince(from_seed)
	r.age = 4
	r.ages[4] = r.age_year
	for type: String in ["sawpit", "carpenter"]:
		put(r.home(), type)
		r.home().sites[-1].built = 1.0
	r.crown.faith = faith
	r.crown.strict = r.crown.converted()
	for id: String in Data.inventions:
		if Data.inventions[id].age <= r.age and (not Data.inventions[id].has("faith") or Data.inventions[id].faith == faith):
			r.known[id] = true
	stock_up(r)
	r._sum()
	return r


func stock_up(r: Realm) -> void:
	for good: String in Data.goods:
		r.home().stock[good] = maxi(r.home().room(good), 40)


## Lets a realm go on until something is true, at most so many seconds. The seconds it took, or -1.
func until(r: Realm, seconds: float, there: Callable) -> float:
	for i in int(seconds / STEP):
		if there.call():
			return i * STEP
		r.tick(STEP)
	return -1.0


func court_test() -> void:
	var r := prince()
	var v := r.home()
	var c := r.court
	var three := c.candidates("judge")
	check(three.size() == 3 and three == c.candidates("judge") and three[0].name != three[1].name and three[1].name != three[2].name, "three people stand for an office, the same ones all year")
	for post: String in Data.court.offices:
		c.appoint(post, c.candidates(post)[0])
	r._sum()
	check(c.offices.size() == 5 and r.power("envoy") > 0.0 and r.power("mood") > 0.0, "five offices are filled and help the land")
	var names := c.offices.values().map(func(o: Dictionary) -> String: return o.name)
	check(names.all(func(n: String) -> bool: return names.count(n) == 1), "nobody holds two of them %s" % [names])
	var judge: String = c.offices.judge.of
	var felt := c.feeling(judge)
	c.dismiss("judge")
	check(c.feeling(judge) <= felt - 12.0, "whoever loses an office is hurt")
	var weighs := c.might()
	check(absf(weighs.values().reduce(func(sum: float, x: float) -> float: return sum + x, 0.0) - 1.0) < 0.001 and weighs.farm > 0.1, "what the factions weigh adds up to one %s" % [weighs])
	# somebody comes to ask
	var waited := until(r, 300.0, func() -> bool: return not c.request.is_empty())
	check(waited > 0.0, "after %d seconds somebody asks for %s" % [waited, c.request.get("id", "-")])
	var bad := []
	for id: String in Data.court.requests:
		for yes: bool in [true, false]:
			stock_up(r)
			c.heart = {}
			c.request = {"id": id, "who": "Mila", "until": r.now() + 100.0}
			var of: String = Data.court.requests[id].of
			if not c.answer(yes) or (c.feeling(of) > c.seats(of) * 5.0) != yes or not c.request.is_empty():
				bad.append([id, yes])
	check(bad.is_empty(), "whoever hears yes is glad, whoever hears no is not %s" % [bad])
	c.request = {"id": "seed_corn", "who": "Mila", "until": r.now() + 20.0}
	c.heart = {}
	until(r, 30.0, func() -> bool: return c.request.is_empty())
	check(c.feeling("farm") < 0.0, "no answer is a no")
	# the strong and discontented act, each in their own way
	for f: String in Court.FACTIONS:
		stock_up(r)
		c.settled = 40
		c.favours = []
		var before := [v.families, v.stock.sword, v.stock.silver, v.stock.horse]
		if c.loyalty.has(f):
			c.loyalty[f] = 5.0
		c.anger = {}
		var heard := []
		var hear := func(key: String, _a: Dictionary, _p: Vector2) -> void: heard.append(key)
		r.said.connect(hear)
		c.heart = {f: -45.0}
		for t in r.towns:
			if v.moods.has(f):
				t.moods[f] = 5.0
		var limit: float = Data.court.angry.might
		Data.court.angry.might = 0.0
		c.anger[f] = float(Data.court.angry.seconds) - 1.5
		until(r, 5.0, func() -> bool: return ("rise." + f) in heard)
		Data.court.angry.might = limit
		r.said.disconnect(hear)
		var after := [v.families, v.stock.sword, v.stock.silver, v.stock.horse]
		check(("rise." + f) in heard and c.loyal(f) >= 40.0, "%s act and calm down again (%s, %s)" % [f, before, after])
	# a steward builds a town
	stock_up(r)
	v.time = 4.0 * 1200.0 + 10.0
	v.raid = {}
	check(r.settle("river"), "five families go to found a town")
	until(r, 300.0, func() -> bool: return r.towns.size() > 1)
	var w := r.town("river")
	check(w != null and c.send_steward(w, c.candidates("steward:river")[0]), "a steward goes there")
	w.steward.goal = "goods"
	until(r, 1800.0, func() -> bool:
		w.stock.wood = maxi(w.stock.wood, 40)
		w.stock.bread = maxi(w.stock.bread, 40)
		r.demand = {}
		return false)
	check(w.sites.size() >= 9 and w.over == "" and w.families >= 6, "a year later there are %d buildings and %d families: %s" % [w.sites.size(), w.families, w.sites.map(func(s: Dictionary) -> String: return s.type)])
	var stood := w.sites.size()
	check(r.abroad.fall_away() and r.towns.size() == 1 and r.abroad.tribes.has("river"), "a town can fall away")
	r = Realm.restore(bytes_to_var(var_to_bytes(r.save())))
	r.abroad.join("river", 60.0)
	check(r.town("river").sites.size() == stood, "and come back as it was")


func abroad_test() -> void:
	var r := prince(6)
	var v := r.home()
	var a := r.abroad
	check(a.tribes.size() == Data.tribes.size() and r.why_not_found("heron") == "found.tribe", "six tribes live where they always have")
	for i in 8:
		stock_up(r)
		v.time += 300.0
		a.give("heron", Data.tribes.heron.likes[0])
		a.give("badger", "honey")
	check(a.tribes.heron.trust >= 65.0 and a.tribes.badger.trust > 40.0, "gifts win their trust (%d, %d)" % [a.tribes.heron.trust, a.tribes.badger.trust])
	check(a.treaty("heron") and a.treaty("badger") and not a.treaty("owl") and a.bound() == 2, "with a seal and trust there is a treaty, without trust there is none")
	a.new_year()
	stock_up(r)
	v.families = 40
	var t0 := Time.get_ticks_msec()
	check(a.wed("heron") and r.town("heron") != null and r.town("heron").count("house") >= 4 and r.town("heron").has("tower") and a.bound() == 2, "a wedding joins two houses, and there is a town of %d buildings (%d ms)" % [r.town("heron").sites.size(), Time.get_ticks_msec() - t0])
	# the winter journey
	v.time = 5.0 * 1200.0 + 903.0
	v.raid = {}
	r.demand = {}
	stock_up(r)
	v.battle.disband()
	var swords: int = v.stock.sword + v.stock.shield + v.stock.spear + v.stock.horse
	var hands: int = v.levy().values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	check(a.why_no_journey() == "" and a.set_out() and v.away > 5 and v.levy().values().reduce(func(sum: int, n: int) -> int: return sum + n, 0) < hands, "in winter the prince leaves with %d warriors" % v.away)
	check(a.why_no_journey() == "why.journey.out", "and nobody can leave twice")
	r = Realm.restore(bytes_to_var(var_to_bytes(r.save())))
	v = r.home()
	a = r.abroad
	var iron: int = v.stock.iron
	v.stock.iron = 0
	v.stock.charcoal = 0
	v.stock.cheese = 0
	var took := until(r, 900.0, func() -> bool: return r.deeds.has("journey"))
	check(took > 30.0 and v.away == 0 and v.stock.cheese >= 8, "after %d seconds they are back with what the Badger Folk owe" % took)
	check(v.stock.sword + v.stock.shield + v.stock.spear + v.stock.horse >= swords - 12, "and with their weapons (%d of %d)" % [v.stock.sword + v.stock.shield + v.stock.spear + v.stock.horse, swords])
	# ships to the Greeks
	for how: String in ["", "pay", "fight", "back"]:
		v.time = (6.0 + ["", "pay", "fight", "back"].find(how)) * 1200.0 + 20.0
		v.raid = {}
		v.battle.disband()
		r.parties.clear()
		r.demand = {}
		r.deeds.erase("voyage")
		v.away = 0
		stock_up(r)
		r.relations.khazars = -40.0 if how != "" else 60.0
		r.relations.pechenegs = 60.0
		r.pacts = {}
		Data.rules.voyage.danger = 2.0 if how != "" else 0.0
		check(a.hold() >= 40 and a.sail({"fur": 20, "honey": 20}, 8), "ships leave with forty pieces")
		v.stock.wine = 0
		v.stock.silk = 0
		v.stock.oil = 0
		if how != "":
			until(r, 400.0, func() -> bool: return r.demand.has("voyage"))
			check(r.demand.get("by", "") == "khazars", "somebody waits at the rapids")
			r.answer(how)
		until(r, 900.0, func() -> bool:
			if not r.demand.has("voyage"):
				r.demand = {}
			return a.party("voyage").is_empty())
		check(v.away == 0 and r.demand.is_empty() and (how in ["back", "fight"] or r.deeds.has("voyage") and v.stock.wine + v.stock.silk + v.stock.oil > 5), "%s: they come home with %d wine, %d oil, %d silk" % ["through" if how == "" else how, v.stock.wine, v.stock.oil, v.stock.silk])
	Data.rules.voyage.danger = 0.15


func war_test() -> void:
	# a fort of a small tribe is stormed: too few men fail, enough of them with rams get in
	for army: Array in [[12, 0], [32, 2]]:
		var r := prince(8)
		var v := r.home()
		v.time = 5.0 * 1200.0 + 400.0
		v.families = army[0]
		v.raid = {}
		stock_up(r)
		for good: String in ["lamellar", "mail", "hornbow"]:
			v.stock[good] = 4 if army[1] else 0
		v.stock.merge({"axe": 8, "shield": 30, "ram": army[1]} if army[1] else {"axe": 0, "shield": 0, "ram": 0, "horse": 0, "sword": 0}, true)
		r.march(v, "owl")
		var f := r.field
		var tribe := f.battle.foes().size()
		check(f != null and f.battle.phase == "hold" and tribe >= 50 and f.sites.size() > 10, "%d of ours stand before a fort with %d men" % [f.battle.men().size(), tribe])
		r = Realm.restore(bytes_to_var(var_to_bytes(r.save())))      # a loaded siege goes on where it was
		f = r.field
		f.battle.let_captain_lead()
		var stakes := f.land.fences.size()
		var took := until(r, 400.0, func() -> bool: return f.battle.phase == "")
		check(took > 10.0 and r.campaign.get("won", false) == (army[1] > 0), "after %d seconds it %s, %d stakes broken, %s" % [took, "falls" if r.campaign.won else "stands", stakes - f.land.fences.size(), f.tally])
		r.leave_field()
		check((r.abroad.fate == "owl") == (army[1] > 0) and r.place() == r.home(), "and everybody goes home")
	for how: String in ["tribute", "settle", "grow", "drive_out"]:
		var r := prince(8)
		r.abroad.fate = "owl"
		var before := [r.towns.size(), r.court.settled, r.abroad.tribes.lynx.trust]
		check(r.abroad.decide(how) and r.abroad.fate == "" and [r.abroad.tribes.get("owl", {}).get("bond", "") == "forced", r.court.settled > before[1], r.towns.size() > before[0], not r.abroad.tribes.has("owl") and r.why_not_found("owl") != "found.tribe"][["tribute", "settle", "grow", "drive_out"].find(how)] and r.abroad.tribes.lynx.trust < before[2], "%s: the others have heard of it" % how)
	# knights and rams before the own town
	var q := prince(9)
	var w := q.home()
	w.time = 5.0 * 1200.0 + 500.0
	w.families = 30
	stock_up(q)
	w.raid = {"at": w.clock() + 5.0, "side": 1, "by": "franks", "band": {"footman": 24, "knight": 8, "foeram": 2}, "way": "land"}
	var seen := []
	until(q, 330.0, func() -> bool:
		if seen.is_empty() or seen[-1] != w.battle.phase:
			seen.append(w.battle.phase)
			if w.battle.phase == "camp":
				check(w.battle.foes().all(func(x: Battle.Fighter) -> bool: return x.pos.distance_to(Village.FIRE) > 60.0), "they set up their camp out of bow range")
		return w.done.has("raid_result"))
	check("camp" in seen and "charge" in seen, "they cut off the town first and storm it later %s" % [seen])
	# iron thorns in the grass
	var u := Village.new(5)
	for x in range(-20, 21):
		u.land.traps[Land.cell(Vector2(x * 2.0, 40.0))] = 3
	var horse := u.battle.enlist("rider", Vector2(0, 60))
	for i in 100:
		if not horse.up():
			break
		u.battle._walk(horse, Vector2(0, 10), STEP)
	check(horse.hp < float(Data.units.rider.hp), "a horse treads on the thorns")
	# how long a large battle takes to work out
	var z := prince(5)
	var y := z.home()
	y.families = 70
	stock_up(z)
	for good: String in y.stock:
		y.stock[good] = 200
	y.time = 5.0 * 1200.0 + 500.0
	y.raid = {"at": y.clock() + 5.0, "side": 1, "by": "khazars", "band": {"bowrider": 72, "rider": 48}, "way": "land"}
	y.muster()
	y.battle.let_captain_lead()
	var took: Array[int] = []
	while took.size() < 700 and not y.done.has("raid_result"):
		var t := Time.get_ticks_usec()
		z.tick(STEP)
		if y.battle.raiding():
			took.append(Time.get_ticks_usec() - t)
	took.sort()
	check(took.size() > 300, "%d men against %d: %.1f ms a step as a rule, %.1f in the worst hundredth" % [y.battle.strength.men, y.battle.strength.foes, took[took.size() / 2] / 1000.0, took[took.size() * 99 / 100] / 1000.0])


## The crown, its taxes and its army, and building in stone.
func crown_test() -> void:
	# the way up
	var p := prince()
	for g: Array in p.goals():
		p.deeds[g[0]] = true
	var k := p.crown
	check(k.why_not_crown() == "crown.why.age" and not p.can_elect(), "a prince is no king yet: %s" % [p.steps()])
	var r := king()
	var v := r.home()
	k = r.crown
	check(r.goals().size() == 6 and r.goals().all(func(g: Array) -> bool: return not g[1]), "a kingdom has six things to do %s" % [r.goals().map(func(g: Array) -> String: return g[0])])
	v.stock.mantle = 0
	check(k.why_not_crown() == "crown.why.goods" and not k.be_crowned("crown"), "nobody is crowned without a mantle")
	v.stock.mantle = 2
	var yes := r.yes_share("fair_day")
	check(k.be_crowned("crown") and v.stock.mantle == 1 and r.goals()[0][1] and r.yes_share("fair_day") > yes + 0.1 and not k.be_crowned("league"), "the crown is put on once, and the assembly listens to it")
	# taxes: silver, then coins; the more the worse the mood
	var before: int = v.stock.silver
	v.stock.coin = 0
	check(k.income("usual").get("silver", 0) >= 3 and k.income("hard").silver > k.income("mild").silver and k.income("none").is_empty(), "taxes bring %s silver a season" % [k.income("usual")])
	var mood := r.power("mood")
	k.set_taxes("usual")
	check(r.power("mood") < mood and r.abroad.why_no_journey() == "why.journey.taxes", "nobody likes them, and nobody rides out for dues any more")
	k._settle_accounts()
	check(v.stock.silver == before + k.income().silver - k.pay_due(), "they come in with every season, and the warriors are paid")
	check(put(v, "mint"), "room for a mint")
	v.sites[-1].built = 1.0
	check(k.income().has("coin"), "a mint makes coins of them: %s" % [k.income()])
	# a standing army needs no hands from the workshops, as long as it is paid
	v.families = v.staffed()
	var who := v.levy()
	var ten := {}
	for kind: String in who:
		ten[kind] = 10 if ten.is_empty() and who[kind] >= 10 else 0
		if ten[kind] == 0 and not ten.values().has(10):
			ten.clear()
	for kind: String in who:
		ten.get_or_add(kind, 0)
	v.muster(ten)
	check(k.standing(v) == 10 and k.pay_due() == 3 and v.battle.ours().size() == 10 and v.called.is_empty(), "ten men live in the barracks for three silver a season, and no workshop falls silent (%d, %s)" % [v.battle.ours().size(), v.called])
	v.stock.silver = 0
	v.stock.coin = 0
	k.level = "none"
	k._settle_accounts()
	v._call_up()
	check(not k.paid and k.standing(v) == 0 and not v.called.is_empty(), "without pay they are missing at their work")
	v.dismiss()
	# the three ways to rule: who was chosen can be sent away, and brothers quarrel
	for form: String in ["republic", "league"]:
		var q := king()
		q.crown.crowned = q.year()
		q.crown.judged = q.year() - 3
		q.crown.form = form
		q.fame = 50.0
		q.court.appoint("judge", q.court.candidates("judge")[0])
		if form == "republic":
			q.court.heart = {"trade": -60.0, "craft": -60.0}
			q.court.loyalty.trade = 5.0
			q.crown.new_year()
			check(q.fame < 50.0 and q.court.offices.is_empty(), "unhappy merchants choose another king")
		else:
			q.known.erase("succession")
			q._sum()
			q.settle("river")
			q.home().time = 1200.0 * 4.0 + 10.0
			until(q, 200.0, func() -> bool: return q.towns.size() > 1)
			var felt: float = q.towns[1].moods.farm
			q.crown.judged = q.year() - 3
			q.crown.new_year()
			check(q.towns[1].moods.farm < felt, "without a law on it brothers quarrel over the towns")
	# stone rests in winter
	var w := r.home()
	w.time = 4.0 * 1200.0 + 3.0 * 60.0
	stock_up(r)
	check(put(w, "stonetower") and put(w, "tallhouse"), "a tower of stone and a house of wood are begun")
	var tower: Dictionary = w.sites[-2]
	var house: Dictionary = w.sites[-1]
	w.time = 4.0 * 1200.0 + 15.1 * 60.0
	run(w, 5.0)
	check(tower.built == 0.0 and tower.note == "frost" and house.built > 0.0 and w.why_not("stonetower", tower.cell, 0) == "why.frost", "mortar does not set in the frost, wood goes on")
	w.time = 5.0 * 1200.0 + 10.0
	w.raid = {}
	run(w, 60.0)
	check(tower.built == 1.0, "in spring they go on")
	# a lodge for master builders: two great works at once
	stock_up(r)
	w.time = 5.0 * 1200.0 + 60.0
	check(put(w, "stoneharbour"), "room for a harbour of stone")
	var at := Steward.search(w, "observatory", Vector2(0, 90))
	check(at.is_empty() and w.why_not("observatory", Land.cell(Vector2(0, 90)), 0) in ["why.great", "why.forest", "why.occupied"], "one great work at a time")
	check(put(w, "lodge"), "room for a lodge")
	w.sites[-1].built = 1.0
	check(put(w, "observatory"), "two with a lodge")
	for s: Dictionary in w.sites.filter(func(x: Dictionary) -> bool: return x.has("stage")):
		w.staff(s, true)
	for good: String in ["limestone", "mortar"]:
		w.stock[good] = 0
	run(w, 1.0)
	check(w.put_by.get("limestone", 0) == int(Data.buildings.stoneharbour.stages[0].limestone) + int(Data.buildings.observatory.stages[0].limestone), "both put their goods by %s" % [w.put_by])
	var copy := Realm.restore(bytes_to_var(var_to_bytes(r.save())))
	check(copy.save() == r.save() and copy.crown.form == "crown", "a loaded kingdom equals the saved one")


## Five ways to believe, and what each of them opens and closes.
func faith_test() -> void:
	for faith: String in Data.crown.faiths:
		var r := king(5)
		var v := r.home()
		r.known.erase("faith_talks")
		check(not r.crown.believe(faith), "%s: nobody has asked the envoys yet" % faith)
		r.known.faith_talks = true
		r.patron = "perun"
		r.favour.perun = 80.0
		r.omens.awake = {"embers": 1}
		r._sum()
		var way: Dictionary = Data.crown.faiths[faith]
		var warm := {}
		for people: String in way.relations:
			warm[people] = r.relations[people]
		var closed := v.unlocked(way.house) and faith != "old"
		check(not closed and r.crown.believe(faith) and not r.crown.believe("old") and r.goals()[1][1], "%s: chosen once and for all" % faith)
		for people: String in way.relations:
			check(signf(r.relations[people] - warm[people]) == signf(way.relations[people]) or absf(r.relations[people]) >= 99.0, "   the %s take note" % people)
		var old := r.crown.old_gods()
		if faith == "old":
			check(old > 1.0 and r.patron == "perun" and v.unlocked("temple") and r.omens.gone < 0, "   the gods stay and give more")
			check(r.court.might().clergy == 0.0, "   and there are no new priests")
		else:
			check(old == 0.0 and r.patron == "" and not v.unlocked("temple") and not r.offer(v, "perun", "honey") and r.omens.stars() == 0 and r.omens.waiting().is_empty(), "   the old gods are forbidden")
			check(r.court.might().clergy > 0.0, "   new priests sit in the council")
			check(r.crown.tolerate(true) and r.crown.old_gods() == 0.5 and v.unlocked("temple"), "   or stay beside it")
		for id: String in Data.inventions:
			if Data.inventions[id].get("faith", faith) != faith and r.why_not_learn(id) != "learn.faith":
				check(false, "   %s belongs to another way" % id)
		for id: String in Data.inventions:
			if Data.inventions[id].get("faith", "") == faith:
				r.known[id] = true
		r._sum()
		check(v.unlocked(way.house) and v.unlocked(way.great) and not Data.crown.faiths.keys().any(func(f: String) -> bool: return f != faith and v.unlocked(Data.crown.faiths[f].great)), "   its own houses can be built, no others")
		# houses of worship: piety, a need that is met, a troop of its own
		stock_up(r)
		v.time = 4.0 * 1200.0 + 30.0
		check(r.crown.seats(v) == (70 if faith == "old" else 0), "   room for %d families" % r.crown.seats(v))
		if faith != "old":
			check(put(v, way.house), "   room for a house of worship")
			v.sites[-1].built = 1.0
		check(r.crown.devotion() >= 70.0 and "worship" in v.needs_of("farm"), "   everybody finds room in it")
		var own: Array = Data.units.levy.filter(func(u: String) -> bool: return Data.units[u].has("faith"))
		var levy := v.levy()
		check(own.all(func(u: String) -> bool: return (levy.get(u, 0) > 0) == (Data.units[u].faith == faith)), "   its own warriors, and only those: %s" % [own.filter(func(u: String) -> bool: return levy.get(u, 0) > 0)])
	# what the council asks for from now on
	var q := king(5, "greek")
	var asked := {}
	for i in 60:
		q.court.request = {}
		q.court.recent = []
		q.home().time = (4.0 + i % 4) * 1200.0 + [60.0, 400.0, 800.0, 1000.0][i % 4]
		q.court._ask()
		asked[q.court.request.get("id", "-")] = true
	check(asked.keys().any(func(id: String) -> bool: return Data.court.requests.get(id, {}).get("age", 0) == 4) and not asked.has("peace_customers"), "the council of a king asks for other things: %s" % [asked.keys()])
	var v := q.home()
	stock_up(q)
	q.court.request = {"id": "emperor", "who": "Mila", "until": q.now() + 100.0}
	check(q.court.answer(true) and v.away > 10 and q.parties[-1].kind == "guards", "%d men go to guard the emperor" % v.away)
	q.parties[-1].left = 0.1
	var gold: int = v.stock.gold
	q.tick(STEP)
	check(v.away == 0 and v.stock.gold > gold, "and come home years later with gold")
	# the realm on the Volga
	check(q.crown.why_not_volga("pact") == "volga.why.trust" and q.crown.settle_volga("trade") and q.crown.volga == "trade" and q.goals()[5][1] and not q.crown.settle_volga("war"), "a contract with the realm on the Volga")
	var z := king(5, "greek")
	z.home().time = 5.0 * 1200.0 + 400.0
	z.home().raid = {}
	check(z.crown.settle_volga("war") and z.field != null and z.field.battle.men().size() > 10, "or a war: %d men march" % z.field.battle.men().size())
	z.field.battle.let_captain_lead()
	z.campaign.won = true
	z._field_over(true)
	check(z.crown.volga == "war" and z.home().stock.silver > 0, "won, and it is settled")
	check(king(5, "islam").crown.why_not_volga("war") == "volga.why.brothers", "nobody rides against brothers in faith")
	# an old church
	z = king(5, "greek")
	v = z.home()
	stock_up(z)
	check(put(v, "church") and z.omens.oldest().is_empty(), "a church is begun")
	v.sites[-1].built = 1.0
	z.omens.go_out()
	z.omens._plan()
	check(z.omens.oldest().id == v.sites[-1].id and z.omens.due.size() == 1 and z.omens.due[0][1] == "wipes", "somebody looks after it")
	z.omens.heard("ransom", false)
	z.omens.heard("old_priest", true)
	check(z.omens.borne.is_empty(), "the easy way leaves nothing behind")
	z.omens.heard("ransom", true)
	z.omens.heard("brother", false)
	z.home().time += 1200.0
	z.omens._plan()
	check(z.omens.borne.size() == 2 and z.omens.due.is_empty(), "the other way does")
	check(king(5, "rome").omens.oldest().is_empty(), "elsewhere there is none")


## An engine before walls of wood and of stone, and what crossbows and fire are good for.
func siege_test() -> void:
	var left := {}
	for wall: String in ["fence", "stonewall"]:
		var v := Village.new(5)
		v.visit = {}
		for x in range(-16, 17):
			for c: Vector2i in [Vector2i(x, -16), Vector2i(x, 16), Vector2i(-16, x), Vector2i(16, x)]:
				v.land.set_fence(Land.cell(Village.FIRE) + c, int(Data.buildings[wall].blows), Village.WALLS.find(wall))
		var engine := v.battle.enlist("foeengine", Vector2(0, 110))
		v.raid = {"side": 1, "by": "order", "band": {}, "way": "land", "at": 0.0}
		v.battle.phase = "camp"
		engine.goal = engine.pos
		var flown := []
		v.battle.hurled.connect(func(_a: Vector2, _b: Vector2, seconds: float) -> void: flown.append(seconds))
		var stakes := v.land.fences.size()
		for i in 900:
			v.battle._drop_stones(STEP)
			engine.cool = maxf(engine.cool - STEP, 0.0)
			v.battle._work_engine(engine)
		if flown.is_empty():
			flown.append(0.0)
		left[wall] = stakes - v.land.fences.size()
		check(flown.size() >= 3 and flown.all(func(x: float) -> bool: return x > 1.0), "%s: an engine throws %d stones in ninety seconds, each %.1f s in the air, %d cells fall" % [wall, flown.size(), flown[0], left[wall]])
	check(left.fence > 0 and left.stonewall == 0, "stone stands longer than stakes")
	# with a way in between the walls it is still the walls it throws at, and nobody takes it along when they run
	var o := Village.new(5)
	for x in range(-16, 17):
		if absi(x) > 2:
			o.land.set_fence(Land.cell(Village.FIRE) + Vector2i(x, 16), 6)
	var thrower := o.battle.enlist("foeengine", Vector2(0, 110))
	var man := o.battle.enlist("spear", Vector2(1, 60))
	o.battle.phase = "camp"
	thrower.cool = 0.0
	o.battle._work_engine(thrower)
	check(o.land.fences.size() == 28 and o.battle.stones[0].to.distance_to(man.pos) > 9.0 and absf(o.battle.stones[0].to.y - 39.0) < 9.0, "an engine throws at walls, not at people: %s" % [o.battle.stones[0].to])
	o.battle.enlist("footman", Vector2(3, 110)).hp = 0.1
	o.battle.strength = {"foes": 40, "men": 1}
	o.battle._judge(STEP)
	check(o.battle.phase == "flee" and not thrower.up(), "and it stays behind when they run")
	# an order to a place nobody can reach takes people as far as there is a way, and a large troop of horses has room on the wings
	var n := Village.new(5)
	var horses: Array[Battle.Fighter] = []
	for i in 80:
		horses.append(n.battle.enlist("horseman", Vector2(i % 10, 10.0 + int(i / 10.0) * 2.0)))
	var strays := func() -> int: return horses.filter(func(h: Battle.Fighter) -> bool:
		var way := n.land.way(n.land.walkers, h.pos, h.goal)
		return way.is_empty() or way[-1].distance_to(h.goal) > 3.0).size()
	for where: Vector2 in [Vector2(0, n.land.river_z(0.0) - 60.0), Vector2(0, n.land.river_z(0.0)), n.land.hill]:
		n.battle.order_move(horses, Battle.cluster(where, 80))
		check(strays.call() == 0, "eighty horses are sent to %s and get %s" % [where, horses[0].goal])
	n.battle.order_line(horses, Vector2(-4, 30), Vector2(4, 30), Vector2.DOWN)
	check(horses.all(func(h: Battle.Fighter) -> bool: return absf(h.goal.x) < 36.0) and strays.call() == 0, "eighty horses stand on two wings in ranks")
	# a bolt goes through a shield, an arrow does not
	var hits := {}
	for kind: String in ["archer", "crossbow"]:
		var v := Village.new(5)
		v.battle.rng.seed = 3
		var us := v.battle.enlist(kind, Vector2(0, 20))
		var struck := 0
		for i in 400:
			var foe := v.battle.enlist("order", Vector2(0, 40))
			us.cool = 0.0
			v.battle._sort_in()
			v.battle._shoot(us)
			struck += int(foe.hp < float(Data.units.order.hp))
			v.battle.disband()
			us = v.battle.enlist(kind, Vector2(0, 20))
		hits[kind] = struck
	check(hits.crossbow > hits.archer * 1.4, "crossbows pierce armour and shields: %s of 400" % [hits])
	# fire among rams
	var w := Village.new(5)
	w.battle.rng.seed = 2
	var ram := w.battle.enlist("foeram", Vector2(0, 30))
	var near := w.battle.enlist("footman", Vector2(1, 30))
	w.battle._burst(Vector2(0, 30), Data.units.fireman, false)
	check(float(Data.units.foeram.hp) - ram.hp > (float(Data.units.footman.hp) - near.hp) * 4.0 and near.hp < float(Data.units.footman.hp), "fire burns whoever stands there, and rams best of all")


func visit_test() -> void:
	for along: bool in [false, true]:
		var r := Realm.begin(5)
		r.age = 2
		give(r.home(), {"bread": 30, "honey": 10})
		check(r.explore("shore") and not r.explore("shore"), "some set out for the old sanctuary, once")
		for i in 6000:
			if r.reached() != "":
				break
			r.tick(STEP)
		check(r.reached() == "shore" and not r.found.has("shore"), "they stand before an overgrown way")
		if not along:
			for i in int(Data.rules.explorers_wait / STEP) + 20:
				r.tick(STEP)
			check(r.found.has("shore") and r.reached() == "", "nobody comes along, so they manage alone")
			continue
		r.go_along()
		var v := r.field
		check(v != null and r.place() == v and not v.way_is_free() and not v.bring_offering(), "whoever goes along finds thicket all round the hill")
		var foot := Land.cell(v.foot_of_hill())
		var top := Land.cell(v.land.hill)
		v.order_chop([top + Vector2i(0, -9)] as Array[Vector2i])
		for i in 100:
			r.tick(STEP)
		check(v.cleared.size() == 1, "nobody can cut where nobody can get to")
		v.order_chop(Play.trail(foot, top))
		for i in 200:
			r.tick(STEP)
		r = Realm.restore(bytes_to_var(var_to_bytes(r.save())))
		v = r.field
		check(v.cleared.size() > 5 and not v.way_is_free(), "half of the way can be saved and loaded (%d cells)" % v.cleared.size())
		r.leave_field()
		check(r.reached() == "shore", "whoever turns back can come again")
		r.go_along()
		v = r.field
		v.order_chop(Play.trail(Land.cell(v.foot_of_hill()), Land.cell(v.land.hill)))
		var seconds := 0.0
		while not v.way_is_free() and seconds < 200.0:
			r.tick(STEP)
			seconds += STEP
		check(v.way_is_free() and seconds > 20.0, "the way is free after %d seconds" % seconds)
		check(v.bring_offering() and not v.bring_offering(), "the offering is brought once")
		for i in 200:
			r.tick(STEP)
		check(r.found.has("shore"), "and the signs are found")
		r.leave_field()
		check(r.place() == r.home() and r.reached() == "" and r.known.has("old_signs") == false and r.why_not_learn("old_signs") != "learn.place.shore", "at home the masters can learn to read them")


## Whatever comes by wants to be let go: then it never has to come again. Whoever takes what it is worth sees it once more in another year.
func omens_test() -> void:
	var r := prince()
	var v := r.home()
	var o := r.omens
	for id: String in Omens.SIGNS:
		for how: String in ["keep", "give"]:
			stock_up(r)
			o._show(id, v)
			var at: Vector2 = o.now.at
			var before := v.stock.duplicate()
			var people := v.families
			r = Realm.restore(bytes_to_var(var_to_bytes(r.save())))
			v = r.home()
			o = r.omens
			check(o.now.id == id and o.now.at == at and Land.inside(Land.cell(at), 4), "%s waits for an answer, in a saved game too" % id)
			var choice: Array = o.choices()[0 if how == "give" else 1]
			check(o.answer(how) and o.now.is_empty(), "%s: %s, for %s" % [id, how, choice[1] if how == "give" else choice[2]])
			if id == "stone" and how == "give":
				var song: Song = r.field.trial
				check(not o.awake.has(id) and r.place() == r.field, "the stone wants to be heard first")
				var wrong := 0
				for i in 4000:
					r.tick(STEP)
					if song.listening():
						if wrong == 1:
							r.field = Village.restore(bytes_to_var(var_to_bytes(r.field.save())), r)
							song = r.field.trial
						wrong += int(not song.play((song.tune[song.played] + int(wrong < 2)) % song.fires.size()))
					if song.state != "":
						break
				check(song.state == "won" and wrong == 2, "two wrong notes, and still it sings to the end (%d s)" % song.clock)
				r.leave_field()
				check(r.field == null and r.reached() == "" and v.done.has("feast3"), "then everybody goes home, and nobody has danced")
			check(o.awake.has(id) == (how == "give"), "%s is %s" % [id, "done" if how == "give" else "still to come"])
			for good: String in choice[2]:
				check(v.stock[good] >= mini(before[good] + int(choice[2][good]), v.room(good)), "%s brings %s" % [id, good])
			if how == "give" and id in ["embers", "singer"]:
				check(v.stock.wood + v.food() + v.stock.planks < before.wood + before.planks + Village.edible().reduce(func(sum: int, g: String) -> int: return sum + before[g], 0), "%s costs something" % id)
			if how == "give" and id == "birds":
				check(v.families == people - 1 and o.scouts_gone(), "one family of scouts is gone")
				v.time = (v.year() + 1) * 1200.0 + 60.0
				for i in 20:
					r.tick(STEP)
				check(v.families == people and not o.scouts_gone(), "and back in spring")
	check(o.stars() == 127 and o.waiting().is_empty(), "seven stars")

	# merchants with sleds need no landing
	r = prince(8)
	v = r.home()
	v.sites = v.sites.filter(func(s: Dictionary) -> bool: return s.type not in ["landing", "harbour"])
	v.time = v.year() * 1200.0 + 16.1 * 60.0
	v.land.freeze(true)
	v.done.erase("docked")
	for key: String in ["trader", "trader_here", "trader_left"]:
		v.done.erase(key)
	var load := {"ermine": 2}
	v.visit = {"by": "finns", "minute": 16.2, "sells": load}
	v.visits = []
	v.buys = {"ermine": 9}
	v.sells = {"honey": 0}
	v.stock.merge({"honey": 60, "ermine": 0}, true)
	for i in 900:
		r.tick(STEP)
	check(load.ermine == 0 and v.stock.ermine >= 2 and v.stock.honey < 60 and v.dock().is_empty(), "in winter the finns come over the ice and trade without a landing")

	# years that nobody answers: everything comes again, at its own time, and nothing else in the realm is any different for it
	var seen := {}
	var lines := 0
	r = prince(8)
	var twin := prince(8)
	twin.omens.planned = 99999
	for who: Realm in [r, twin]:
		who.home().cozy = true
	var heard := func(key: String, _args: Dictionary, _at: Vector2) -> void: lines_heard.append(key)
	lines_heard.clear()
	r.said.connect(heard)
	r.omens.came.connect(func() -> void:
		seen[r.omens.now.id] = int(seen.get(r.omens.now.id, 0)) + 1
		var minute := r.home().clock() / 60.0
		var times: Array = Data.rules.signs.minutes[r.omens.now.id]
		check(minute >= times[0] and minute < times[1] + Data.rules.signs.grace + 0.1, "year %d, minute %.1f: %s" % [r.year(), minute, r.omens.now.id]))
	for y in 4:
		for i in 12000:
			for who: Realm in [r, twin]:
				who.home().visit = {}
				who.home().raid = {}
				who.demand = {}
				who.tick(STEP)
		stock_up(r)
		stock_up(twin)
	lines = lines_heard.filter(func(k: String) -> bool: return k.begins_with("omen.")).size()
	check(seen.size() >= 5 and lines >= 3, "in four years %s come by, and the fire tells %d lines" % [seen, lines])
	check(r.rng.state == twin.rng.state and r.home().families == twin.home().families, "the same luck with and without them")


var lines_heard: Array[String] = []


## Nine marches in twelve nights, against the table of the concept paper: how many of a hundred get there, by sleds and by heart.
func trek_test() -> void:
	var rounds := arg("rounds", 300)
	var near := trek(6, 0)
	near.omens = Near.new(near)
	for c: Array in [[3, true, 37], [4, true, 61], [5, true, 79], [6, true, 88], [6, false, 75]]:
		var there := 0
		var gates := 0
		var ends := {}
		for i in rounds:
			var t: Trek = Trial.make(near.field, "trek")
			near.field.trial = t
			t.load_up(c[0])
			while t.state == "" and t.phase != "gate" and t.phase != "shut":
				if t.phase == "march" or t.phase == "rest":
					t.tick(0.5)
				elif not c[1] and t.phase != "camp":
					t.answer(false)
				else:
					t._lead()
			there += int(t.state == "")
			gates += int(t.phase == "gate")
			ends[t.state] = int(ends.get(t.state, 0)) + 1
		check(absf(there * 100.0 / rounds - c[2]) < 9.0 and (gates == there if c[1] else gates == 0), "%d sleds, %s: %d of 100 reach the gate (%d expected), ends %s" % [c[0], "soft" if c[1] else "hard", there * 100 / rounds, c[2], ends])

	# one of them from the longest night to the thaw, put away at every evening
	var i := 0
	var r := trek(6, i)
	while true:
		var t: Trek = r.field.trial
		t.led = true
		while t.state == "":
			r.tick(STEP)
			if r.field.trial != t:
				t = r.field.trial
				r = Realm.restore(bytes_to_var(var_to_bytes(r.save())))
				t = r.field.trial
				check(t.sleds > 0 and t.night > 0 and t.led, "into the land of march %d in night %d with %d sleds and %d loads" % [t.march + 1, t.night, t.sleds, t.loads])
		if t.state == "given":
			break
		i += 1
		r = trek(6, i)
	var t: Trek = r.field.trial
	while t.clock < float(Data.rules.trek.sunrise_seconds):
		r.tick(STEP)
	var v := r.home()
	var people := v.families
	r.omens.come_home(t)
	check(r.field == null and r.omens.elk == "given" and r.known.has("ice_building") and v.unlocked("sungate"), "the embers stay there, and something new can be built")
	v.time = (v.year() + 1) * 1200.0 + 60.0
	for k in 20:
		r.tick(STEP)
	check(v.families == people + 6 and r.omens.back.is_empty(), "with the thaw everybody is back")
	r.omens._plan()
	check(r.omens.due.size() == 1 and r.omens.due[0][1] == "caravan", "from now on a caravan comes every winter")
	stock_up(r)
	r.omens._show("caravan", v)
	v.stock.sable = 0
	check(r.omens.answer("honey") and v.stock.sable > 0, "it brings sable for honey")
	r = trek(1, 0)
	(r.field.trial as Trek)._end("kept")
	r.omens.come_home(r.field.trial)
	check(r.omens.stars() == 0 and not r.known.has("ice_building"), "whoever keeps them sees no elk any more")


## All lands of the way in one, for counting many journeys.
class Near extends Omens:
	func cross_over(_trek: Trek) -> void:
		pass


## A realm with all its stars on the first evening of the way.
func trek(sleds: int, luck: int) -> Realm:
	var r := prince()
	r.rng.seed = 1000 + luck
	for id: String in Omens.SIGNS:
		r.omens.wake(id)
	r.home().stock.elk = 40
	r.omens._show("rise", r.home())
	r.omens.answer("give")
	assert(r.omens.set_out(sleds))
	return r


## The elders lead a people through many years: how it grows and when it reaches the next age.
## From the first day, from a saved realm (load=file) or from the first day of the third age (age=3).
func years_test() -> void:
	var r := Realm.begin(arg("seed", 40))
	if word("load") != "":
		r = opened(word("load"))
	elif arg("age", 1) == 3:
		r = prince(arg("seed", 40))
		for id: String in Data.inventions:
			if int(Data.inventions[id].age) == 3:
				r.known.erase(id)
	var v := r.home()
	var last := -1
	var heard := {}
	var until := arg("years", 6) * 1200.0
	while v.over == "" and v.time < until:
		var key := follow(r)
		heard[key] = heard.get(key, 0) + 1
		if arg("great", 0) and int(v.time / STEP) % 1200 == 0:
			for s in v.sites:
				if s.has("stage"):
					print("      %.0f great work %.2f %s, %s" % [v.time / 60.0, s.built, s.note, Data.buildings[s.type].stages[mini(s.stage, 3)].keys().map(func(g: String) -> String: return "%s %d" % [g, v.stock[g]])])
		if arg("trace", 0) == v.year() + 1 and int(v.time / STEP) % 600 == 0:
			print("      %.0f wood %d of %d, needs %d, %d families, free %d, advice %s, cutters %s" % [v.clock() / 60.0, v.stock.wood, v.room("wood"), v.firewood(), v.families, v.free_families(), key,
				v.sites.filter(func(s: Dictionary) -> bool: return s.type == "woodcutter").map(func(s: Dictionary) -> String: return "%s%d%s" % ["+" if s.staffed else "-", v.land.trees_near(Land.cell(Village.middle(s)), 26).size(), s.note])])
		if v.year() != last:
			last = v.year()
			print("   year %d: age %d, %d families, %d homes, loyalty %.0f, %d inventions, %d sites, %d fields, food %d, record %s" % [last + 1, r.age, v.families, v.homes(), v.loyalty, r.known.size(), v.sites.size(), v.count("field"), v.food(), v.record.get("raid", "")])
			print("      ", goods(v))
			print("      heard ", heard)
			if r.age >= 3:
				print("      court ", Court.FACTIONS.map(func(f: String) -> String: return "%s %d/%d" % [f, r.court.might()[f] * 100, r.court.loyal(f)]), ", offices %d, bound %d, deeds %s, trust %s" % [r.court.offices.size(), r.abroad.bound(), r.deeds.keys(), r.relations])
				print("      towns ", r.towns.slice(1).map(func(t: Village) -> String: return "%s %d fam %d homes %d sites loyal %d food %d %s" % [t.plot, t.families, t.homes(), t.sites.size(), t.loyalty, t.food(), t.record.get("raid", "")]))
			heard = {}
	print("   end: ", v.sites.map(func(s: Dictionary) -> String: return s.type), " ", r.goals())
	check(v.over == "", "the people live through %d years" % arg("years", 6))
	check(r.age >= mini(arg("age", 2), Realm.LAST_AGE), "and reach age %d" % r.age)


## Teams that go to and fro between two towns of ours.
func routes_test() -> void:
	var r := prince(8)
	var a := r.home()
	var b := Village.new(77, r, "river")
	Steward.raise(b, 12, ["store"])
	r._add(b)
	r._sum()
	r.sharing = false
	for v: Village in [a, b]:
		v.books.clear()
		for good: String in v.stock:
			v.stock[good] = 0
	# the clock of the towns stands still, only the waggons go
	var go := func(seconds: float) -> void:
		for i in int(seconds):
			r._drive()
			r._travel(1.0)
	var goods := func() -> Dictionary:       # all there is, in the towns and on the road
		var all := {}
		for v: Village in [a, b]:
			for good: String in v.stock:
				all[good] = all.get(good, 0) + v.stock[good]
		for p in r.parties:
			for good: String in p.load:
				all[good] += p.load[good]
		return all
	a.gain("wood", 100)
	b.gain("fish", 60)
	var before: Dictionary = goods.call()
	var way := r.open_route("home", "river")
	check(r.open_route("river", "home") == way and r.routes.size() == 1, "one route between two towns, whichever end one starts from")
	go.call(100.0)
	check(r.parties.is_empty() and way.teams == ["home"], "without a list nobody sets off")
	r.set_load(way, "home", "wood", 20)
	r.set_load(way, "river", "fish", 15)
	r.set_load(way, "home", "iron", 99)
	check(r.team_load() > 20 and way.goods.home == {"wood": 20, "iron": r.team_load() - 20}, "a team carries %d pieces and no more" % r.team_load())
	r.set_load(way, "home", "iron", 0)
	go.call(1.0)
	check(a.stock.wood == 80 and r.parties.size() == 1 and r.parties[0].kind == "route" and way.teams.is_empty(), "the first team leaves with 20 wood")
	var trip := r.round_trip(way)
	go.call(trip * 30.0 + 2.0)
	check(b.stock.wood == 20 and b.stock.fish == 45, "it unloads over there and takes the fish home")
	go.call(trip * 60.0 * 8.0)
	check(a.stock.wood == 20 and b.stock.wood == 80 and b.stock.fish == 20 and a.stock.fish == 40, "until both have only left what they keep for themselves (%d %d %d %d)" % [a.stock.wood, b.stock.wood, b.stock.fish, a.stock.fish])
	check(goods.call() == before and way.teams.size() == 1 and r.parties.is_empty(), "nothing is lost on the way, and the team waits")
	check(b.flows(20).wood.by == {"town": 80} and a.flows(20).wood.by.town == -80, "it is in the books of both towns")
	# room, more teams, rest
	way.keep.home = 0
	a.gain("wood", a.room("wood") - a.stock.wood)
	b.stock.wood = b.room("wood") - 7
	go.call(trip * 60.0 * 2.0)
	check(b.stock.wood == b.room("wood"), "nobody carries more than there is room for")
	check(r.spare_carts() == 0, "further teams need carts")
	r.more_teams(way, 1)
	check(way.size == 1, "so there is no second one")
	a.stock.cart = 2
	r.more_teams(way, 1)
	r.more_teams(way, 1)
	r.more_teams(way, 1)
	check(way.size == 3 and r.spare_carts() == 0, "two carts are two more teams")
	b.stock.wood = 0
	go.call(3.0)
	check(r.parties.size() == 3, "and all of them are on the road")
	r.more_teams(way, -1)
	go.call(trip * 30.0 + 2.0)
	check(way.size == 2 and way.teams.size() + r.on_route(way) == 2, "one that is taken off goes home after its journey")
	way.rest = true
	go.call(trip * 120.0)
	check(r.parties.is_empty() and way.teams == ["home", "home"], "a route at rest: all are at home")
	way.rest = false
	var back := Realm.restore(bytes_to_var(var_to_bytes(r.save())))
	check(back.routes == r.routes and not back.sharing, "it is all in the save")
	# what the route carries the caravans do not bring back
	r.sharing = true
	b.stock.wood = b.room("wood")
	a.stock.wood = 0
	a.stock.fish = a.room("fish")
	for i in 600:
		r._share(0.1)
	check(not r.parties.any(func(p: Dictionary) -> bool: return p.kind == "caravan" and (p.load.has("wood") or p.load.has("fish"))), "the caravans leave alone what is on a route")
	r.lose(b)
	check(r.routes.is_empty(), "a town that is lost ends its routes")


## The tree of inventions: everybody has a place of their own, right of what they need, in the band of their craft.
func tree_test() -> void:
	var r := Realm.begin(5)
	var tree := InventionTree.new(r, "")
	var open := Data.inventions.keys().filter(func(id: String) -> bool: return Data.inventions[id].age <= Realm.LAST_AGE)
	check(tree._at.size() == open.size() and open.all(func(id: String) -> bool: return tree._at.has(id)), "all %d that can be learned are there, and no other" % open.size())
	var wrong := []
	for a: String in tree._at:
		var mine := Rect2(tree._at[a], InventionTree.CARD)
		for b: String in tree._at:
			if a < b and mine.grow(4.0).intersects(Rect2(tree._at[b], InventionTree.CARD)):
				wrong.append([a, b])
		for p: String in Data.inventions[a].get("after", []):
			if tree._at[p].x + InventionTree.CARD.x > mine.position.x:
				wrong.append([p, "left of", a])
		var band: Array = tree._bands.filter(func(e: Array) -> bool: return e[0] == Data.inventions[a].branch)[0]
		var age: Array = tree._ages.filter(func(e: Array) -> bool: return e[0] == int(Data.inventions[a].age))[0]
		if not Rect2(age[1], band[1], age[2] - age[1], band[2] - band[1]).encloses(mine):
			wrong.append([a, "outside"])
	check(wrong.is_empty(), "nobody stands in the wrong place %s" % [wrong])
	check(tree._state.clearing == "known" and tree._state.wells == "open" and tree._state.steel == "shut", "known, possible and not yet possible are told apart")
	check(tree._way_to("steel").keys().all(func(id: String) -> bool: return id == "steel" or id in ["bloomery", "charcoal", "clearing", "blockhouse"] or Data.inventions[id].age < 3) and tree._way_to("steel").has("bloomery"), "the way to one of them is found")
	tree.free()
	# the years in which the ages began, in an old save as well
	r.age = 2
	r.age_year = 4
	var old := r.save()
	old.erase("ages")
	check(Realm.restore(old).ages == {1: 0, 2: 4}, "an old save knows when its age began")


## Nothing comes into the stores or leaves them without a line in the books.
func books_test() -> void:
	var wrong := func(v: Village, before: Dictionary) -> Array:
		var flows := v.flows(20)
		return v.stock.keys().filter(func(g: String) -> bool: return v.stock[g] != before.get(g, 0) + flows.get(g, {"in": 0}).in - flows.get(g, {"out": 0}).out)
	var v := Village.new(42)
	check([v, Realm.begin(42, false, true).home()].all(func(w: Village) -> bool: return w.stock.keys().all(func(g: String) -> bool: return w.stock[g] == 0 or w.seen.has(g))), "what a village begins with is on its lists from the first day")
	var before := v.stock.duplicate()
	play_year(v, 3, 1140.0)
	check(wrong.call(v, before).is_empty(), "the books of the first year are right %s" % [wrong.call(v, before)])
	var wood: Dictionary = v.flows(20).wood
	check(wood.by.get("woodcutter", 0) > 100 and wood.by.get("build", 0) < -50 and wood.by.get("fire", 0) < 0, "wood comes from the cutters and goes into houses and hearths: %s" % [wood])
	check(v.flows(5).wood.in < wood.in and v.books.size() <= 20, "the last minutes are only a part of it")
	# a whole realm with court, caravans and traders
	var r := prince(8)
	stock_up(r)
	var h := r.home()
	h.books.clear()
	before = h.stock.duplicate()
	for i in 500 * 10:
		if i % 50 == 0:
			follow(r)
		else:
			r.tick(STEP)
		if i == 3000:
			for good: String in r.gifts("heron"):
				r.abroad.give("heron", good)
	check(wrong.call(h, before).is_empty(), "and so are those of a principality %s" % [wrong.call(h, before)])
	var back := Village.restore(bytes_to_var(var_to_bytes(h.save())))
	check(back.flows(20) == h.flows(20), "they are kept in the save")
	run(back, 1300.0)
	check(back.books.size() <= 20, "and forgotten after a year")


## Households: who is born, who marries, who is left alone, and that the rules never lose count of them.
func people_test() -> void:
	var life := func(v: Village, years: float, hungry := false) -> void:
		for i in int(years * 1200.0):
			v.time += 1.0
			v.want.food = 30.0 if hungry else 0.0
			v.people.tick(1.0)
			if int(v.clock()) in [480, 830]:
				v._keep_weddings()
			if i % 1200 == 1199:
				v.people.close_year()
	var town := func(families: int, roofs: int, seed := 3) -> Village:
		var v := Village.new(seed)
		v.families = families
		v._extra["homes"] = roofs - v.homes()
		return v
	var v: Village = town.call(20, 999)
	var p := v.people
	check(p.houses.size() == 20 and p.houses.all(func(h: People.House) -> bool: return h.pair.size() == 2 and h.pair[1].woman and not h.pair[0].woman), "twenty families are twenty couples, %d people" % p.count().heads)
	life.call(v, 8.0)
	check(v.families > 32 and v.families < 75 and p.houses.size() == v.families, "fed and with roofs enough they become %d families and %d people in eight years" % [v.families, p.count().heads])
	check(p.years.size() == 8 and p.years.all(func(y: Dictionary) -> bool: return y.born > People.deaths(y)) and p.curve.size() == 3 * 65, "every year is in the book")
	var full: Village = town.call(20, 22)
	life.call(full, 8.0)
	check(full.families <= 22 and full.people.waiting > 5, "without roofs %d couples wait" % full.people.waiting)
	check(full.people.count().children < p.count().children / 2, "and there are few children: %d" % full.people.count().children)
	full._extra["homes"] = 99
	full._keep_weddings()
	check(full.families > 25 and full.people.waiting == 0, "new houses are filled at the next feast: %d families" % full.families)
	var poor: Village = town.call(20, 999)
	life.call(poor, 3.0, true)
	check(poor.people.count().heads < 80 and poor.people.years[0].get("dead.hunger", 0) > 5, "hunger takes many: %d are left" % poor.people.count().heads)
	# what helps
	var before := p.expected()
	p._health = 0.4
	check(before > 30.0 and before < 45.0 and p.expected() > before + 6.0, "whoever is healed gets older: %.0f years, then %.0f" % [before, p.expected()])
	# nobody is lost when a hearth goes out
	var w: Village = town.call(9, 99)
	var h: People.House = w.people.houses[4]
	var all: int = w.people.count().heads
	var orphans := h.kin.size()
	w.people._die(h, h.pair[0], "sickness")
	w.people._die(h, h.pair[0], "sickness")
	check(w.people.count().heads == all - 2 and w.families == w.people.houses.size() and (orphans == 0 or w.families == 9 or not w.people.houses.has(h)), "orphans find a home with others")
	while w.families > 1:
		w.people._die(w.people.houses[0], w.people.houses[0].all()[0], "sickness")
	check(w.families == 1 and w.people.count().heads > 0, "whatever happens the others take them in")
	w.people.mourn(40)
	check(w.people.houses.all(func(o: People.House) -> bool: return o.all().all(func(q: People.Person) -> bool: return q.woman or w.people.now() - q.born < 16.0 or w.people.now() - q.born >= 55.0)) or w.families == 0, "only men fall")
	# the numbers of the rules win
	v.families += 5
	check(p.houses.size() == v.families, "newcomers are people too")
	var gone := v.send_away(3)
	var names := gone.map(func(l: PackedFloat32Array) -> float: return l[5])
	v.welcome(3, gone)
	check(p.houses.size() == v.families and p.pack(v.families - 3).map(func(l: PackedFloat32Array) -> float: return l[5]) == names, "whoever comes back is still the same")
	# the same people after loading, and the same future
	var twin := Village.restore(bytes_to_var(var_to_bytes(v.save())))
	check(twin.people.pack() == p.pack() and twin.people.count() == p.count() and twin.people.years.size() == 8, "%d people come back from the save" % p.count().heads)
	twin._extra["homes"] = v._extra.homes
	life.call(v, 1.0)
	life.call(twin, 1.0)
	check(twin.people.pack() == p.pack(), "and live the same life")
	var old := v.save()
	old.erase("people")
	var made := Village.restore(old)
	check(made.people.houses.size() == v.families and made.people.ages().age > 55 and made.people.count().children > made.families, "a town from an older save gets people of all ages, the oldest is %d" % made.people.ages().age)
	# who lives where
	var built := Village.new(8)
	built.stock.wood = 400
	for i in 5:
		put(built, "house")
	for s in built.sites:
		s.built = 1.0
	built.families = 8
	var seen := []
	for s in built.sites:
		seen.append_array(built.residents(s))
	check(seen.size() == 8 and seen.all(func(o: People.House) -> bool: return seen.count(o) == 1), "every family has its house (%d in %d)" % [seen.size(), built.sites.size()])
	check("(" in built.people.tell(built.people.houses[0]), "and a name: " + built.people.tell(built.people.houses[0]))


func save_test() -> void:
	var v := Village.new(5)
	play_year(v, 3, v.raid_at + 25.0)
	var bytes := var_to_bytes(v.save())   # what FileAccess.store_var writes
	var w := Village.restore(bytes_to_var(bytes))
	check(w.save() == v.save(), "a loaded game equals the saved one (%d kB)" % [bytes.size() / 1024])
	check(w.battle.raiding(), "the battle is still on after loading")
	play_year(w, 3)
	check(w.over != "" or w.done.has("raid_result"), "and the year goes on to its end: %s, raid %s" % [w.over, w.done.get("raid_result", "-")])
	var k := Game.load_game(Menu.GROWN.kingdom)
	check(k != null and k.age == 4 and k.crown.crowned < 0 and k.crown.faith == "" and not k.known.has("faith_talks") and k.home().has("brickyard"), "the young kingdom opens, and nothing is decided yet")
	var r := Game.load_game(Menu.GROWN.grown)
	check(r != null and r.age == 3 and r.deeds.has_all(["highfort", "suntower", "birdship"]) and not r.known.has("dragon_taming"), "the grown realm opens")
	var gated: Village = prince(8).home()
	var gate: Vector2i = gated.land.gates.keys()[0]
	gated.land.set_fence(gate, 7, -1, true)
	check(Village.restore(gated.save()).land.fences[gate] == 7, "a battered gate is as battered after loading")
	for big: Realm in [r, k]:
		for i in 600:
			big.tick(STEP)
		check(big.home().over == "" and big.towns.size() > 1, "and goes on: %d families, %d towns, %d at court" % [big.home().families, big.towns.size(), big.court.offices.size()])
	var stored: Dictionary = FileAccess.open("res://tests/realm_0_2.var", FileAccess.READ).get_var()      # kept by version 0.2.0 in the middle of a raid
	var old := Realm.restore(stored)
	check(Realm.opens(stored) and old.home().families == stored.towns[0].families and old.home().battle.raiding(), "a realm from version 0.2 opens")
	old.home().battle.let_captain_lead()
	for i in 3000:
		if old.home().battle.raiding():
			old.tick(STEP)
	check(old.home().over == "" and old.home().done.has("raid_result"), "and its raid is fought to the end: %s, %d families" % [old.home().done.get("raid_result", "-"), old.home().families])


func cozy_test() -> void:
	var w := Village.new(9)
	var before: int = w.stock.wood
	w.quench(-1, 100.0)
	var left: int = w.stock.wood
	w.quench(-1, 100.0)
	check(left < before and w.stock.wood == left, "two riders at one hearth plunder it once (%d, %d, %d)" % [before, left, w.stock.wood])
	for s in 3:
		var r := Realm.begin(20 + s, true)
		var v := r.home()
		play_year(v, 2)
		check(v.over == "" and v.families >= 5, "cosy year %d ends well: %d hearths, %d families, raid %s" % [s, v.hearths_burning(), v.families, v.done.get("raid_result", "-")])


## The riders come where the red track says, and if they get past the line the captain sends everybody after them.
func track_test() -> void:
	for s in 4:
		var v := Realm.begin(40 + s, false, true).home()
		v.time = Village.season_start(Village.WINTER) + 60.0
		v.land.freeze(true)
		v.stock.merge({"spear": 30, "shield": 30}, true)
		v.raid_at = v.clock() + 2.0
		v.muster()
		var track := v.battle.forecast()
		var near := 0
		var seen := 0
		while v.battle.phase in ["", "ride"] and v.time < 1100.0:
			v.tick(STEP)
			for f in v.battle.foes():
				if f.pos.distance_to(Village.FIRE) < 100.0:
					seen += 1
					near += int(Array(track).any(func(p: Vector2) -> bool: return p.distance_to(f.pos) < 14.0))
		check(track.size() > 20 and seen > 20 and near >= seen * 0.8, "valley %d: for %d %% of the last hundred metres the riders keep to the red track" % [s, 100 * near / maxi(seen, 1)])
		var men := v.battle.men()
		v.battle.order_line(men, Vector2(-3, 90), Vector2(3, 90), Vector2.UP)      # far too deep in the south
		for f in men:
			f.pos = f.goal
		v.battle.captain = true
		var lit := v.hearths_burning()
		for i in 1200:
			v.tick(STEP)
		check(men.size() >= 8 and v.done.get("raid_result", "") == "won" and v.hearths_burning() >= lit - 2, "%d men who stood in the wrong place come running, %d of %d hearths are still burning" % [men.size(), v.hearths_burning(), lit])


func battle_test() -> void:
	var rounds := arg("rounds", 40)
	var expected := [0, 20, 34, 73, 86]
	var names := ["open field, no order", "hold", "+ tower", "+ palisade", "+ chopped ice"]
	for level in 5:
		if arg("level", level) != level:
			continue
		var wins := 0
		var secs := 0.0
		var fire := 0.0
		var downs := Vector2.ZERO
		for r in range(arg("from", 0), arg("from", 0) + rounds):
			var v := battle_setup(r, level)
			var began := v.time
			var under_fire := 0.0
			while v.battle.raiding() and v.over == "" and v.time - began < 300.0:
				v.tick(STEP)
				if v.battle.phase in ["ride", "gather"] and v.battle.alive("archer").any(func(f: Battle.Fighter) -> bool: return f.foe != null):
					under_fire += STEP
			wins += int(v.done.get("raid_result", "") == "won" and v.over == "")
			secs += v.time - began
			fire += under_fire
			downs += Vector2(v.tally.get("fallen", 0), v.tally.get("foes", 0))
		if arg("raw", 0) == 1:
			print("raw %d %d %d %f %f %f %f" % [level, rounds, wins, secs, fire, downs.x, downs.y])
			continue
		print("   %-24s %3d %% won   (concept %d %%)   %.0f s, %.0f s under fire, %.1f men and %.1f riders fell" % [names[level], 100 * wins / rounds, expected[level], secs / rounds, fire / rounds, downs.x / rounds, downs.y / rounds])


## Draws one battle as text:  -- battle_trace level=3 seed=2
func battle_trace() -> void:
	if arg("level", -1) < 0:
		return
	var v := battle_setup(arg("seed", 0), arg("level", 0))
	var began := v.time
	var next := 30.0
	while v.battle.raiding() and v.over == "" and v.time - began < 300.0:
		v.tick(STEP)
		if v.time - began >= next:
			next += arg("every", 6)
			print("\n%.0f s  phase %s  men %d (courage %.2f)  riders %d (courage %.2f)" % [v.time - began, v.battle.phase,
				v.battle.men().size(), v.battle.courage(false), v.battle.foes().size(), v.battle.courage(true)])
			draw(v)
	print("result ", v.done.get("raid_result", "-"), " ", v.tally)


func draw(v: Village) -> void:
	var path := {}
	for p in v.battle.forecast():
		path[Land.cell(p)] = true
	var middle := Land.cell(Village.FIRE)
	for y in range(middle.y - 33, middle.y + 9):
		var row := ""
		for x in range(middle.x - 32, middle.x + 32):
			var c := Vector2i(x, y)
			var glyph := "." if not v.land.is_river(c) else "~"
			if path.has(c):
				glyph = "*"
			if v.land.tree(c) != Land.Plant.NONE:
				glyph = "t"
			if v.land.holes.has(c):
				glyph = "O"
			if v.land.fences.has(c):
				glyph = "#"
			if v.land.solid[y * Land.N + x] == 1:
				glyph = "H"
			for f in v.battle.fighters:
				if Land.cell(f.pos) == c:
					glyph = {"spear": "S", "shield": "S", "guard": "G", "bow": "B", "horseman": "M", "archer": "A"}.get(f.kind, "R") if f.up() else "x"
			row += glyph
		print(row)


## The concept's own table leaves out terrain, so this is a clearing: one fire, ten spears, twelve riders.
func battle_setup(s: int, level: int) -> Village:
	var v := Village.new(1000 + s)
	for c in v.land.trees_near(Land.cell(Village.FIRE), 55.0):
		v.land.trees[c.y * Land.N + c.x] = Land.Plant.NONE
	v.families = 8
	give(v, {"wood": 1000, "fish": 20, "spear": 10})
	if level >= 2:
		put(v, "tower", Vector2(4 * v.raid_from, -4))
		v.sites[0].built = 1.0
	v.time = Village.season_start(Village.WINTER) + 60.0
	v.done.scouts = true
	v.done.frozen = true
	# a ring of palisades around the fire
	if level >= 3:
		var middle := Land.cell(Village.FIRE)
		for y in range(-7, 7):
			for x in range(-6, 7):
				if (absi(x) == 6 or y == -7 or y == 6) and v.land.solid[(middle.y + y) * Land.N + middle.x + x] == 0:
					v.land.set_fence(middle + Vector2i(x, y), int(Data.buildings.fence.blows))
	# open water along the bank, so the riders have to go round it
	if level >= 4:
		for x in range(-20, 62, 2):
			var xx := float(x * v.raid_from)
			v.land.set_hole(Land.cell(Vector2(xx, v.land.river_z(xx) + v.land.river_half(xx) - 5.0)))
	v.land.freeze(true)
	v.muster()
	v.raid_at = v.time + 20.0
	run(v, 10.0)
	if level >= 1:
		v.battle.let_captain_lead()
		v.battle.captain = false      # the table is about what one order is worth: whoever stands in the line stays there
	run(v, 10.5)
	return v
