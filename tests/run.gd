extends Node
## Rule checks without graphics:  godot --headless --path . res://tests/run.tscn
## The numbers come from the concept paper, pages 26, 27 and 83.

const STEP := 0.1
var failed := 0


func _ready() -> void:
	var only := OS.get_cmdline_user_args()
	for test: Callable in [land_test, plan_test, save_test, cozy_test, battle_test, battle_trace]:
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


## First free spot for a building, spiralling out from a point.
func spot(v: Village, type: String, from := Vector2(0, 8), rot := 0) -> Vector2i:
	var start := Land.cell(from)
	for r in range(0, 50):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				var c := start + Vector2i(x, y)
				if Data.buildings[type].get("shore", false):
					c = v.shore_cell(type, c.x)
				var why := v.why_not(type, c, rot)
				if why == "":
					return c
				if why in ["why.wood", "why.season", "why.raid"]:
					return Vector2i(-1, -1)
	return Vector2i(-1, -1)


func put(v: Village, type: String, from := Vector2(0, 8)) -> bool:
	if Data.buildings[type].has("forest"):   # cutters and hunters want trees around them
		var most := 0
		for y in range(-8, 13, 2):
			for x in range(-18, 19, 2):
				var c := Land.cell(Village.FIRE) + Vector2i(x, y)
				var trees := v.land.trees_near(c, Data.buildings[type].forest).size() if v.why_not(type, c, 0) == "" else 0
				if trees > most:
					most = trees
					from = Land.centre(c)
	return v.build(type, spot(v, type, from))


func run(v: Village, seconds: float) -> void:
	for i in int(seconds / STEP):
		v.tick(STEP)


func land_test() -> void:
	for s in 20:
		var land := Land.new(s)
		var t := 0
		for i in land.trees:
			t += int(i != 0)
		var from := Vector2(116, land.river_z(116))
		var closed := land.way(land.riders, from, Village.FIRE + Vector2(0, 3))
		land.freeze(true)
		var open := land.way(land.riders, from, Village.FIRE + Vector2(0, 3))
		var free := 0
		for y in range(50, 80):
			for x in range(40, 80):
				free += int(land.forest(Vector2i(x, y)) < 0.4 and not land.is_river(Vector2i(x, y)))
		if s < 3:
			print("   seed %d: %d trees, %d free cells, way %d points, cost %.0f, summer end %s" % [s, t, free, open.size(), land.cost(land.riders, open), closed[-1] if closed.size() else "none"])
		if open.is_empty() or open[-1].distance_to(Village.FIRE) > 5.0:
			check(false, "seed %d: riders find the village over the ice" % s)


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


func save_test() -> void:
	var v := Village.new(5)
	play_year(v, 3, 990.0)
	v.muster()
	v.battle.raid(12, v.raid_from)
	run(v, 25.0)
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
	for y in range(34, 76):
		var row := ""
		for x in range(28, 92):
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


## The concept's own table leaves out terrain, so this is a bare field: one fire, ten spears, twelve riders.
func battle_setup(s: int, level: int) -> Village:
	var v := Village.new(1000 + s)
	for i in Land.N * Land.N:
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
		for x in range(-20, 100, 2):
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
