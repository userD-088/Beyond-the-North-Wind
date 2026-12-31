extends Node
## Rule checks without graphics:  godot --headless --path . res://tests/run.tscn
## The numbers come from the concept paper, pages 26, 27 and 83.

const STEP := 0.1
var failed := 0


func _ready() -> void:
	var only := OS.get_cmdline_user_args()
	for test: Callable in [texts_test, files_test, figures_test, land_test, plan_test, advice_test, save_test, cozy_test, battle_test, battle_trace]:
		if only.is_empty() or only[0] == test.get_method():
			var t := Time.get_ticks_msec()
			print("\n== ", test.get_method())
			test.call()
			print("   %d ms" % (Time.get_ticks_msec() - t))
	print("\n", "ALL GOOD" if failed == 0 else "%d FAILED" % failed)
	get_tree().quit(1 if failed else 0)


## Reads "name=5" from the command line, so long tests can be split over several processes.
func arg(key: String, fallback: int) -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return int(a.get_slice("=", 1))
	return fallback


func check(ok: bool, what: String) -> void:
	print("   ", "ok    " if ok else "FAIL  ", what)
	if not ok:
		failed += 1


## First free spot for a building, spiralling out from a point: [cell, rot], or nothing.
func spot(v: Village, type: String, from := Vector2(0, 8), rot := 0) -> Array:
	var start := Land.cell(from)
	if Data.buildings[type].get("shore", false):
		for i in 60:
			var x := from.x + (i + 1) / 2 * 3.0 * (1 if i % 2 else -1)
			var place := v.shore_place(type, Vector2(x, v.land.river_z(x) + v.land.river_half(x)))
			if v.why_not(type, place[0], place[1]) == "":
				return place
		return []
	for r in range(0, 50):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				var c := start + Vector2i(x, y)
				var why := v.why_not(type, c, rot)
				if why == "":
					return [c, rot]
				if why in ["why.wood", "why.season", "why.raid"]:
					return []
	return []


func put(v: Village, type: String, from := Vector2(0, 8)) -> bool:
	if Data.buildings[type].has("forest"):   # cutters and hunters want trees around them
		var most := 0
		for y in range(-8, 27, 3):
			for x in range(-33, 34, 3):
				var c := Land.cell(Village.FIRE) + Vector2i(x, y)
				var trees := v.land.trees_near(c, Data.buildings[type].forest).size() if v.why_not(type, c, 0) == "" else 0
				if trees > most:
					most = trees
					from = Land.centre(c)
	var place := spot(v, type, from)
	return not place.is_empty() and v.build(type, place[0], place[1])


func run(v: Village, seconds: float) -> void:
	for i in int(seconds / STEP):
		v.tick(STEP)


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
	# texts named in the code as they are, and those put together from a list
	var code := ""
	for folder: String in ["src", "src/sim", "src/ui", "src/world"]:
		for file in DirAccess.get_files_at("res://" + folder):
			if file.ends_with(".gd"):
				code += FileAccess.get_file_as_string("res://%s/%s" % [folder, file])
	var word := RegEx.create_from_string("\"([a-z_]+(?:\\.[a-z_0-9]+)+)\"")
	var wanted := {"title": 1, "subtitle": 1, "chapter": 1, "advice": 1, "mode": 1, "yes": 1, "no": 1, "cost": 1, "line_hint": 1, "chop_hint": 1, "pull_hint": 1, "turn_hint": 1, "trees_near": 1}
	for m in word.search_all(code):
		if de.keys().any(func(k: String) -> bool: return k.begins_with(m.get_string(1).get_slice(".", 0) + ".")):
			wanted[m.get_string(1)] = 1
	for type: String in Data.buildings:
		wanted["b." + type] = 1
		wanted["b.%s.d" % type] = 1
	for good: String in Hud.GOODS:
		wanted["good." + good] = 1
		wanted["good.%s.d" % good] = 1
	for i in 4:
		wanted["season.%d" % i] = 1
		wanted["season.%d.d" % i] = 1
	for m in RegEx.create_from_string("said\\.emit\\(\"(\\w*[a-z])\"").search_all(code):
		wanted["news." + m.get_string(1)] = 1
	var missing := wanted.keys().filter(func(k: String) -> bool: return not de.has(k))
	check(missing.is_empty(), "every text the code names exists %s" % [missing])
	# these are put together while playing; advice_test hears the ones about the village
	var spare := de.keys().filter(func(k: String) -> bool: return not wanted.has(k) and k.get_slice(".", 0) not in ["quality", "set", "key", "do", "group", "note", "tool", "war", "side", "news", "advice", "chron", "bench", "b"])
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


## Every kind can do every thing with everything in its hands, and lands on its own bone sheet.
func figures_test() -> void:
	var crowd := Crowd.new()
	crowd.begin(0.1)
	var lost := []
	var beasts := Figures.BEASTS.keys()
	for kind: String in ["man", "woman", "child", "warrior", "stranger", "rider"] + beasts:
		for act: Crowd.Act in Crowd.Act.values():
			for hand: Crowd.Hand in Crowd.Hand.values():
				crowd.add(kind, Vector3.ZERO, Vector2.DOWN, 1.0, act, hand, act * 3 + hand, 0.5)
				var way: Crowd.Way = crowd._ways[kind][act * 16 + hand]
				if way == null or way.frames < 4 or way.length <= 0.0:
					lost.append([kind, act, hand])
	check(lost.is_empty(), "%d kinds know every motion %s" % [6 + beasts.size(), lost])
	crowd.free()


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
		for at: Vector2 in [Vector2(0, land.river_z(0) + 13), land.lake + Vector2(0, 40), land.lake - Vector2(0, 40), land.lake + Vector2(40, 0), land.lake - Vector2(40, 0)]:
			var place := v.shore_place("pier", at)
			banks[place[1] if v.why_not("pier", place[0], place[1]) in ["", "why.forest"] else -1] = true
		if banks.size() < 4 or banks.has(-1):
			check(false, "seed %d: piers fit on every side of the lake %s" % [s, banks.keys()])


## Plays the plan from page 26 by a fixed list, the way a careful player would.
func play_year(v: Village, cutters: int, until := 1200.0) -> void:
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
	while v.over == "" and v.time < until:
		v.tick(STEP)
		if int(v.time / STEP) % 10 != 0:
			continue
		if next < list.size():
			if v.stock.wood >= int(Data.buildings[list[next]].cost) + (8 if v.season() == Village.WINTER else 0):
				if put(v, list[next]):
					next += 1
				elif v.stock.wood >= int(Data.buildings[list[next]].cost):
					print("      no room for ", list[next])
					next += 1
		elif v.tally.get("fence", 0) < 50 and v.stock.wood >= 20:
			while not ring.is_empty() and not v.build("fence", ring.pop_front()):
				pass
		for type: String in ["woodcutter", "pier", "hunter", "field", "bakery", "smithy"]:
			for s in v.sites:
				if s.type == type and s.built >= 1.0:
					if type == "field" and s.note in ["growing", "harvested", "winter", "too_late"] or type == "bakery" and s.note == "no_rye" or type == "smithy" and s.note == "no_iron" and v.season() == Village.WINTER:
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
		var v := Village.new(arg("seed", 5))
		var news: Array[String] = []
		v.said.connect(func(key: String, _args: Dictionary, _at: Vector2) -> void: news.append("%.1f %s" % [v.time / 60.0, key]))
		play_year(v, cutters, Village.season_start(Village.AUTUMN))
		print("   %d cutters, autumn: %s" % [cutters, v.stock])
		play_year(v, cutters, Village.season_start(Village.WINTER))
		var fence: int = v.tally.get("fence", 0)
		print("   %d cutters, winter: %s, %d sites, %d m fence, %d families, spears made %d" % [cutters, v.stock, v.sites.size(), fence * 2, v.families, v.tally.get("spears", 0)])
		play_year(v, cutters)
		v.said.disconnect(v.said.get_connections()[0].callable)   # the lambda holds v, and v the lambda
		print("   ", ", ".join(news))
		print("   end: %s, hearths %d, families %d, loyalty %.0f, %s" % [v.over, v.hearths_burning(), v.families, v.loyalty, v.tally])
		if cutters == 3:
			check(v.count("house") == 4 and v.has("smithy") and v.has("tower"), "three cutters: every building stands")
			check(fence >= 40, "three cutters: the palisade stands by winter")
			check(v.tally.get("spears", 0) >= 10, "three cutters: ten spears")
			check(v.tally.get("lost", 0) == 0, "three cutters: nobody starves or freezes")
		else:
			check(fence < 25, "two cutters: the village is not finished by winter")


## A newcomer who does nothing but what the elders say has to come through the winter.
func advice_test() -> void:
	for s in 3:
		if arg("seed", s) != s:
			continue
		var v := Village.new(40 + s)
		var heard: Array[String] = []
		var led := false
		var texts := Data.read("lang/de.json")
		var mute := {}
		v.said.connect(func(key: String, _args: Dictionary, _at: Vector2) -> void: if not texts.has("news." + key): mute["news." + key] = 1)
		while v.over == "":
			v.tick(STEP)
			if int(v.time / STEP) % 20 != 0:
				continue
			var a := Advice.of(v)
			for key: String in ["advice." + a.key] + v.sites.map(func(site: Dictionary) -> String: return "note." + site.note):
				if not texts.has(key):
					mute[key] = 1
			if heard.is_empty() or heard[-1].get_slice(" ", 1) != a.key:
				heard.append("%.1f %s" % [v.time / 60.0, a.key])
			match a.key:
				"staff": v.staff(v.site(a.site), true)
				"leave": v.staff(v.site(a.site), false)
				"wait_wood": pass
				"chop":
					var cells: Array[Vector2i] = []
					for i in range(-10, 30):
						var x := float(i * 2 * v.raid_from)
						cells.append(Land.cell(Vector2(x, v.land.river_z(x) + v.land.river_half(x) - 5.0)))
					v.order_chop(cells)
				"muster": v.muster()
				"line": v.battle.let_captain_lead()
				"fence", "fence_gap":
					var middle := Land.cell(Village.FIRE)
					for i in 23 * 2 + 29 * 2:
						var c := Vector2i(i - 11, -14) if i < 23 else (Vector2i(11, i - 23 - 14) if i < 52 else (Vector2i(-11, i - 52 - 14) if i < 81 else Vector2i(i - 81 - 11, 14)))
						if v.why_not("fence", middle + c, 0) == "":
							v.build("fence", middle + c)
							break
				_:
					if a.has("type"):
						put(v, a.type)
			if v.battle.raiding() and not led and v.time > v.raid_at + 8.0:
				led = true
				v.battle.let_captain_lead()
		print("   seed %d: %s" % [s, ", ".join(heard)])
		check(mute.is_empty(), "everything said on the way has words %s" % [mute.keys()])
		check(v.over == "won" and v.tally.get("lost", 0) == 0, "whoever follows the elders wins: %d hearths, %d families, raid %s, %s" % [v.hearths_burning(), v.families, v.done.get("raid_result", "-"), v.tally])


func save_test() -> void:
	var v := Village.new(5)
	play_year(v, 3, v.raid_at + 25.0)
	var bytes := var_to_bytes(v.save())   # what FileAccess.store_var writes
	var w := Village.restore(bytes_to_var(bytes))
	check(w.save() == v.save(), "a loaded game equals the saved one (%d kB)" % [bytes.size() / 1024])
	check(w.battle.raiding(), "the battle is still on after loading")
	play_year(w, 3)
	check(w.over != "" and w.done.has("raid_result"), "and the year goes on to its end: %s, raid %s" % [w.over, w.done.get("raid_result", "-")])


func cozy_test() -> void:
	for s in 3:
		var v := Village.new(20 + s)
		v.cozy = true
		play_year(v, 2)
		check(v.over == "won" and v.families >= 5, "cosy year %d ends well: %d hearths, %d families, raid %s" % [s, v.hearths_burning(), v.families, v.done.get("raid_result", "-")])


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
		for r in rounds:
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
			downs += Vector2(v.tally.get("spear", 0), v.tally.get("rider", 0))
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
				v.battle.alive("spear").size(), v.battle.courage("spear"), v.battle.alive("rider").size(), v.battle.courage("rider")])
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
					glyph = {"spear": "S", "rider": "R", "archer": "A"}[f.kind] if f.up() else "x"
			row += glyph
		print(row)


## The concept's own table leaves out terrain, so this is a clearing: one fire, ten spears, twelve riders.
func battle_setup(s: int, level: int) -> Village:
	var v := Village.new(1000 + s)
	for i in Land.N * Land.N:
		if Land.centre(Vector2i(i % Land.N, i / Land.N)).distance_to(Village.FIRE) < 55.0:
			v.land.trees[i] = Land.Plant.NONE
	v.families = 8
	v.stock = {"wood": 1000, "fish": 20, "bread": 20, "rye": 0, "fur": 0, "iron": 0, "spear": 10}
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
					v.land.set_fence(middle + Vector2i(x, y), int(Data.units.fence_blows))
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
	run(v, 10.5)
	return v
