class_name AnnexPlans extends RefCounted
## Plans of everything that can be built on to a building. Each one stands before a wall that looks along +z:
## z = 0 is the wall, x runs along it, y = 0 is the ground. How long the wall is and how much room there is before it, says w.

const C := preload("res://src/world/carpenter.gd")
const V := preload("res://src/world/village_plans.gd")
const F := preload("res://src/world/fort_plans.gd")
const P := preload("res://src/world/prince_plans.gd")
const G := preload("res://src/world/great_plans.gd")
const M := preload("res://src/world/mason.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

static var PLANS := {
	"wing": wing, "woodshed": woodshed, "patch": patch, "pen": pen, "hives": hives, "bench": bench, "pantry": pantry, "aisle": aisle, "turret": turret,
	"stairtower": stairtower, "gallery": gallery, "treasury": treasury, "guesthouse": guesthouse, "fort_wing": fort_wing, "fort_hall": fort_hall, "fort_tower": fort_tower,
	"gable_deer": gable.bind("deer"), "gable_crane": gable.bind("crane"), "gable_horse": gable.bind("horse"), "gable_cock": gable.bind("cock"), "gable_owl": gable.bind("owl")}
## What lies on the second bench, by workshop.
const WARES := {"weaver": "yarn", "tailor": "cloth", "tanner": "pelt", "furrier": "pelt", "smokehouse": "fish", "potter": "pots", "bakery": "bread", "brewery": "barrels", "cooper": "barrels", "smithy": "iron", "armourer": "iron", "goldsmith": "iron", "bloomery": "iron"}


## body is the hut the annex leans on, as Kit wrote it down.
static func draw(k: Kit, type: String, body: Dictionary, id: String, at: String) -> void:
	k.body = body
	var g := k.ground()
	var half := Vector2(Data.buildings[type].size[0], Data.buildings[type].size[1]) * Land.CELL * 0.5
	var grow := float(Data.annexes[id].get("grow", 0)) * Land.CELL
	var w := body.duplicate()
	w.type = type
	w.second = body.get("second", Kit.TURQUOISE)
	var frame := body.at as Transform3D
	match at:
		"left", "left_corner":
			frame = C.turned(Vector3(g.position.x, 0, g.get_center().y), -PI / 2)
			w.merge({"out": g.position.x + half.x + grow, "long": g.size.y, "fore": 1.0}, true)
		"right", "right_corner":
			frame = C.turned(Vector3(g.end.x, 0, g.get_center().y), PI / 2)
			w.merge({"out": half.x + grow - g.end.x, "long": g.size.y, "fore": -1.0}, true)
		"back", "back_left", "back_right":
			frame = C.turned(Vector3(g.get_center().x, 0, g.position.y), PI)
			w.merge({"out": g.position.y + half.y + grow, "long": g.size.x, "fore": {"back": 0.0, "back_left": 1.0, "back_right": -1.0}[at]}, true)
	k.inside(frame, func() -> void: PLANS[id].call(k, w))


## A room of its own under a gable that looks to the side.
static func wing(k: Kit, w: Dictionary) -> void:
	var d := clampf(w.out - 0.75, 1.9, 3.4)
	var wide := minf(w.long - 1.2, 3.8)
	var base := minf(w.base, 0.6)
	var top: float = w.base + w.h                                   # where the big roof begins
	var ridge := minf(base + 4.9, w.ridge - 0.9)
	var into := maxf((ridge - top) / ((w.ridge - top) / (_across(w) * 0.5)), 0.0) + 0.15      # so far the small roof runs into the big one
	k.inside(C.turned(Vector3(-0.35 * w.fore, 0, d * 0.5)), func() -> void:
		var o := {"paint": w.paint, "logs": w.logs, "head": "spear", "size": 0.6, "medal": -1, "base": base, "back": into, "over": 0.6, "hang": 0.6, "wide": 0.24}
		for key: String in ["roof", "shade"]:
			if w.has(key):
				o[key] = w[key]
		C.hut(k, wide, d, 2.0, ridge, o)
		var front := d * 0.5 + 0.17
		C.window(k, Vector3(0.0, base + 1.25, front), w.second, 0.55, 0.66)
		C.window(k, Vector3(0.0, base + 2.75, front), w.paint, 0.34, 0.40, false, false))


## How wide the body is as this wall sees it: across its ridge.
static func _across(w: Dictionary) -> float:
	return w.w


## A low roof with split logs drying under it.
static func woodshed(k: Kit, w: Dictionary) -> void:
	var l := minf(w.long - 0.4, 4.6)
	var d := clampf(w.out + 0.5, 1.3, 2.0)
	C.lean_to(k, Vector3(-l * 0.5, 1.35, d), Vector3(l * 0.5, 1.35, d), Vector3(0, 1.15, -(d - 0.1)))
	k.beam(Vector3(-l * 0.5, 1.30, d - 0.2), Vector3(l * 0.5, 1.30, d - 0.2), 0.09, k.tint(Kit.DARK), 7)
	for i in 3:
		var x := lerpf(-l * 0.5 + 0.15, l * 0.5 - 0.15, i / 2.0)
		k.beam(Vector3(x, -0.4, d - 0.2), Vector3(x, 1.32, d - 0.2), 0.10, k.tint(Kit.DARK), 7)
	C.woodpile(k, Vector3(-l * 0.5 + 0.3, 0, 0.68), int((l - 0.6) / 0.25), 5, 0.95)


## Beds with cabbage and beans behind a low hurdle. The cabbages themselves grow with the year, see World.
static func patch(k: Kit, w: Dictionary) -> void:
	var l := minf(w.long + 0.4, 5.6) * 0.5
	var near := maxf(w.get("hang", 0.8), 0.8)
	var far: float = w.out - 0.15
	C.hurdle(k, Vector3(-l, 0, far), Vector3(l, 0, far), 0.55)
	for s: float in [-1.0, 1.0]:
		C.hurdle(k, Vector3(s * l, 0, near + (0.7 if s * w.fore > 0.0 else 0.0)), Vector3(s * l, 0, far), 0.55)
	var deep := (far - near) * 0.36
	for r in 2:
		var z := lerpf(near, far, 0.28 + r * 0.46)
		k.box(Vector3(-0.30, 0.06, z), Vector3(l * 2.0 - 1.2, 0.26, deep), Color(0.31, 0.23, 0.16), Kit.Stuff.CLAY)
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(-l + 0.22, 0.14, z + s * deep * 0.5), Vector3(l - 0.82, 0.14, z + s * deep * 0.5), 0.055, k.tint(Kit.DARK), 5)
		k.mark("bed", Vector3(-0.30, 0.16, z), [l * 2.0 - 1.4, "cabbage"])
	for z: float in [near + 0.35, far - 0.40]:       # beans climb up poles
		for i in 3:
			var a := i * TAU / 3.0 + z
			k.beam(Vector3(l - 0.45 + cos(a) * 0.26, 0, z + sin(a) * 0.26), Vector3(l - 0.45 - cos(a) * 0.08, 2.0, z - sin(a) * 0.08), 0.022, Kit.CUT, 5, Kit.Stuff.PLANK)
		k.lathe(Vector3(l - 0.45, 0, z), [Vector2(0.22, 0), Vector2(0.30, 0.25), Vector2(0.21, 0.55), Vector2(0.27, 0.80), Vector2(0.15, 1.15), Vector2(0.19, 1.35), Vector2(0.0, 1.75)], k.tint(Color(0.30, 0.42, 0.17), 0.1), Kit.Stuff.MOSS, 7)


## A yard for hens and a pig, with a coop.
static func pen(k: Kit, w: Dictionary) -> void:
	var l := minf(w.long + 0.4, 5.6) * 0.5
	var near := 0.35
	var far: float = w.out - 0.15
	var gate := -l if w.fore < 0.0 else l       # the side that looks to the lane
	C.rails(k, Vector3(-l, 0, far), Vector3(l, 0, far), 0.95)
	C.rails(k, Vector3(-gate, 0, near), Vector3(-gate, 0, far), 0.95)
	C.hurdle(k, Vector3(gate, 0, near + 0.2), Vector3(gate, 0, far), 0.90)
	k.inside(C.turned(Vector3(-signf(gate) * (l - 0.95), 0, far - 0.95), 0.0), func() -> void:
		C.hut(k, 1.35, 1.2, 0.95, 2.25, {"paint": w.paint, "logs": w.logs, "head": "", "medal": -1, "r": 0.10, "hang": 0.30, "over": 0.28, "back": 0.25, "wide": 0.13, "base": 0.12, "roof": Kit.Stuff.THATCH, "shade": Kit.STRAW * 0.9, "sweep": 0.0}))
	V.trough(k, Vector3(signf(gate) * (l - 1.3), 0, far - 0.55), 1.2)
	k.mark("pen", Vector3(-l + 0.5, 0, near + 0.2))
	k.mark("pen", Vector3(l - 0.5, 0, far - 1.0))
	k.blob(Vector3(0, 0.0, (near + far) * 0.5), Vector3(l * 1.5, 0.10, (far - near) * 0.7), k.tint(Kit.STRAW), Kit.Stuff.THATCH, 0.2, 4, 9)


## Straw skeps on a board, with a small roof against the rain and fireweed for the bees.
static func hives(k: Kit, w: Dictionary) -> void:
	var l := minf(w.long - 0.6, 3.6)
	var z: float = w.out - 0.95
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * l * 0.5, -0.3, z + 0.35), Vector3(s * l * 0.5, 1.45, z + 0.35), 0.07, k.tint(Kit.DARK), 6)
		k.beam(Vector3(s * l * 0.5, -0.3, z - 0.35), Vector3(s * l * 0.5, 1.85, z - 0.35), 0.07, k.tint(Kit.DARK), 6)
	k.box(Vector3(0, 0.52, z), Vector3(l + 0.2, 0.07, 0.75), k.tint(Kit.HONEY), Kit.Stuff.BOARDS)
	C.lean_to(k, Vector3(-l * 0.5 - 0.3, 1.40, z + 0.72), Vector3(l * 0.5 + 0.3, 1.40, z + 0.72), Vector3(0, 0.55, -1.35))
	var n := int(l / 0.72)
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.76
		var rings := []           # coils of straw, one on top of the other
		for j in 7:
			var r := 0.30 * sqrt(1.0 - pow(j / 7.0, 2.4))
			rings.append_array([Vector2(r * 0.93, j * 0.08), Vector2(r * 1.05, j * 0.08 + 0.04)])
		k.lathe(Vector3(x, 0.55, z), rings + [Vector2(0.0, 0.58)], k.tint(Kit.STRAW, 0.12), Kit.Stuff.THATCH, 11)
		k.box(Vector3(x, 0.62, z + 0.29), Vector3(0.13, 0.05, 0.05), Color(0.06, 0.04, 0.03))
	k.mark("bed", Vector3(0, -0.05, z + 1.0), [l + 1.0, "fireweed"])


## An open roof on four posts with a second place to work.
static func bench(k: Kit, w: Dictionary) -> void:
	var d := clampf(w.out - 0.9, 1.7, 2.6)
	var l := clampf(w.long, 3.0, 3.6)
	var ridge := 2.15 + l * 0.62
	var top: float = w.base + w.h
	var into: float = (ridge - top) / ((w.ridge - top) / (w.w * 0.5)) if w.ridge > ridge + 0.4 else 0.0       # a high roof swallows the end of it, a low one leaves it free
	k.inside(C.turned(Vector3(0, 0, w.out - d - 0.55)), func() -> void:
		for s: float in [-1.0, 1.0]:
			C.post(k, Vector3(s * (l * 0.5 - 0.1), 0, d - 0.1), 2.15, w.second, 0.10)
			k.beam(Vector3(s * (l * 0.5 - 0.1), -0.3, 0.15), Vector3(s * (l * 0.5 - 0.1), 2.15, 0.15), 0.10, k.tint(Kit.LOGWOOD), 7)
			k.beam(Vector3(s * (l * 0.5 - 0.1), 2.17, -0.1), Vector3(s * (l * 0.5 - 0.1), 2.17, d + 0.2), 0.10, k.tint(Kit.LOGWOOD), 7)
		k.beam(Vector3(-l * 0.5 - 0.15, 2.22, d - 0.1), Vector3(l * 0.5 + 0.15, 2.22, d - 0.1), 0.10, Kit.DARK, 7)
		var line := C.saddle(k, l * 0.5 + 0.42, 2.05, ridge, -maxf(into, 0.0) - (w.out - d - 0.55), d + 0.30, Kit.SHINGLE, Kit.Stuff.SHINGLE, 0.05)
		k.carve(PackedVector2Array([Vector2(-l * 0.5 - 0.2, 2.24), Vector2(l * 0.5 + 0.2, 2.24), Vector2(0, ridge - 0.10)]), 0.05, w.paint, d + 0.08)
		C.disc(k, Vector3(0, 2.15 + l * 0.22, d + 0.10), 0.42, w.second, 0)
		C.trim(k, line, d + 0.33, w.paint, 1, 0.20)
		k.inside(C.turned(Vector3(0, 0, d * 0.5)), func() -> void: _work(k, w, l)))


## What lies about at the second bench.
static func _work(k: Kit, w: Dictionary, l: float) -> void:
	C.table(k, Vector3(-l * 0.18, 0, -0.1), l * 0.52, 0.72)
	match WARES.get(w.type, "wood"):
		"yarn", "cloth", "pelt", "fish":
			C.rack(k, Vector3(l * 0.27, 0, -0.45), l * 0.34, WARES[w.type], 0.0, 1.6)
			C.basket(k, Vector3(-l * 0.30, 0.78, -0.1), 0.20, 0.24, Kit.GOLD, Kit.Stuff.CLOTH)
		"pots":
			for i in 5:
				C.pot(k, Vector3(-l * 0.38 + i * 0.34, 0.78, -0.12 + (i % 2) * 0.12), 0.14, 0.26)
			for i in 3:
				C.pot(k, Vector3(l * 0.24 + (i % 2) * 0.42, 0, -0.3 + i * 0.32), 0.21, 0.40)
		"bread":
			for i in 4:
				k.blob(Vector3(-l * 0.36 + i * 0.38, 0.86, -0.1), Vector3(0.32, 0.20, 0.26), k.tint(Color(0.66, 0.42, 0.22)), Kit.Stuff.CLAY, 0.06, 4, 8)
			C.sack(k, Vector3(l * 0.27, 0, -0.2), 0.60)
			C.sack(k, Vector3(l * 0.27 + 0.45, 0, 0.1), 0.52)
		"barrels":
			for i in 3:
				C.barrel(k, Vector3(l * 0.18 + (i % 2) * 0.58, 0, -0.42 + i * 0.36), 0.27, 0.74, i == 1)
			C.pot(k, Vector3(-l * 0.30, 0.78, -0.1), 0.15, 0.30)
		"iron":
			V.anvil(k, Vector3(l * 0.24, 0, 0.1))
			k.box(Vector3(-l * 0.25, 0.82, -0.05), Vector3(0.62, 0.05, 0.07), Kit.IRON, Kit.Stuff.IRON)
			k.box(Vector3(-l * 0.06, 0.82, 0.05), Vector3(0.40, 0.07, 0.09), Kit.IRON, Kit.Stuff.IRON)
		_:
			C.woodpile(k, Vector3(l * 0.14, 0, -0.15), 4, 4, 0.8)
			k.box(Vector3(-l * 0.22, 0.82, -0.05), Vector3(0.9, 0.05, 0.24), k.tint(Kit.CUT), Kit.Stuff.PLANK, Basis(Y, 0.15))
			V.axe(k, Vector3(l * 0.40, 0.4, 0.55))


## A small log room for what the workshop has finished.
static func pantry(k: Kit, w: Dictionary) -> void:
	var d := clampf(w.out - 0.75, 1.5, 2.3)
	k.inside(C.turned(Vector3(0, 0, w.out - d * 0.5 - 0.5)), func() -> void:
		C.hut(k, 2.7, d, 1.75, 3.5, {"paint": w.paint, "logs": w.logs, "head": "", "medal": -1, "base": 0.30, "back": 0.35, "over": 0.45, "hang": 0.45, "wide": 0.20, "r": 0.14})
		C.door(k, Vector3(0, 0.30, d * 0.5 + 0.14), w.second, 0.72, 1.35, w.paint))
	C.barrel(k, Vector3(1.85, 0, w.out - 0.95), 0.27, 0.72)
	C.sack(k, Vector3(-1.85, 0, w.out - 0.85), 0.55)


## Low walls and a long roof along the side of the store.
static func aisle(k: Kit, w: Dictionary) -> void:
	var d := clampf(w.out - 0.65, 1.6, 2.9)
	var l: float = w.long + 0.5
	k.inside(C.turned(Vector3(0, 0, d * 0.5)), func() -> void:
		C.plinth(k, l + 0.25, d + 0.2, 0.3)
		C.walls(k, l, d, 1.75, 0.3, Kit.LOGWOOD, 0.15)
		C.lean_to(k, Vector3(-l * 0.5 - 0.45, 1.92, d * 0.5 + 0.55), Vector3(l * 0.5 + 0.45, 1.92, d * 0.5 + 0.55), Vector3(0, 1.55, -d - 0.45))
		k.frieze(Vector3(-l * 0.5 - 0.45, 1.86, d * 0.5 + 0.58), Vector3(l * 0.5 + 0.45, 1.86, d * 0.5 + 0.58), 0.22, Z, w.paint, 1)
		C.window(k, Vector3(-l * 0.25, 1.30, d * 0.5 + 0.15), w.second, 0.42, 0.42, false, false)
		C.door(k, Vector3(l * 0.18, 0.30, d * 0.5 + 0.14), w.second, 0.85, 1.35, w.paint))


## A round tower at the corner that looks to the lane; there is room for watchmen on its gallery.
static func turret(k: Kit, w: Dictionary) -> void:
	var tall: float = w.ridge
	var r := 1.5 if w.w < 7.0 else 2.1
	k.inside(C.turned(Vector3(w.fore * (w.long * 0.5 - r), 0, w.out - r - 0.9)), func() -> void:
		F.roundel(k, r, tall * 0.55, tall * 0.55 + 2.3, tall * 1.22, w.paint, w.second)
		k.mark("top", Vector3(0, tall * 0.55, r + 0.35)))


## A round tower of stone with a winding stair in it and a room of its own under the tiles.
static func stairtower(k: Kit, w: Dictionary) -> void:
	var r := 1.35
	var tall: float = minf(w.base + w.h + 2.2, w.ridge - 1.2)
	k.inside(C.turned(Vector3(w.fore * (w.long * 0.5 - r - 0.1), 0, maxf(w.out - r - 0.75, 0.55))), func() -> void:
		C.plinth(k, r * 2.0 + 0.3, r * 2.0 + 0.3, 0.5)
		M.round_wall(k, Vector3(0, 0.3, 0), r, tall - 0.3, M.LIME, Kit.Stuff.HEWN, 14)
		for i in int(tall / 2.0):
			k.inside(C.turned(Vector3(0, 1.6 + i * 2.0, 0), (0.15 + i * 0.7) * w.fore) * C.turned(Vector3(0, 0, r - 0.01)), func() -> void: M.window(k, Vector3.ZERO, 0.30, 0.90, M.LIME, 0.0, false))
		C.tent(k, 8, r + 0.5, tall + 0.05, tall + 4.6, M.TILE, Kit.Stuff.TILE)
		C.spear(k, Vector3(0, tall + 4.5, 0), 1.0, Kit.GOLD))


## Rooms and walks hung on to the side of a tall house, with a stair up to them.
static func gallery(k: Kit, w: Dictionary) -> void:
	var deep := clampf(w.out - 1.5, 1.6, 2.4)
	var l: float = w.long - 0.5
	var floor: float = w.base + w.get("each", 2.5)
	for i in 4:
		var x := lerpf(-l * 0.5 + 0.2, l * 0.5 - 0.2, i / 3.0)
		k.beam(Vector3(x, -0.4, deep - 0.15), Vector3(x, floor, deep - 0.15), 0.15, k.tint(Kit.LOGWOOD), 8)
		k.beam(Vector3(x, floor - 0.8, deep - 0.15), Vector3(x, floor - 0.05, deep - 0.75), 0.07, Kit.DARK, 6)
	k.box(Vector3(0, floor, deep * 0.5), Vector3(l + 0.2, 0.16, deep + 0.2), Kit.DARK, Kit.Stuff.BOARDS)
	k.inside(C.turned(Vector3(0, floor + 0.08, deep * 0.5 - 0.1)), func() -> void:       # the rooms
		C.walls(k, l - 0.4, deep - 0.4, 2.3, 0.0, w.logs, 0.15)
		var n := maxi(int(l / 1.7), 2)
		for i in n:
			C.window(k, Vector3((i - (n - 1) * 0.5) * (l - 0.8) / n, 1.30, deep * 0.5 - 0.03), w.second if i % 2 else w.paint, 0.52, 0.70, false)
		C.lean_to(k, Vector3(-l * 0.5 - 0.3, 2.16, deep * 0.5 + 0.55), Vector3(l * 0.5 + 0.3, 2.16, deep * 0.5 + 0.55), Vector3(0, 1.55, -deep - 0.45))
		k.frieze(Vector3(-l * 0.5 - 0.3, 2.10, deep * 0.5 + 0.58), Vector3(l * 0.5 + 0.3, 2.10, deep * 0.5 + 0.58), 0.28, Z, w.paint, 2))
	k.frieze(Vector3(-l * 0.5, floor + 0.05, deep + 0.06), Vector3(l * 0.5, floor + 0.05, deep + 0.06), 0.36, Z, w.paint, 1)
	P.stairway(k, -w.fore * l * 0.42, w.fore * l * 0.36, floor, deep - 0.05, w.second, w.paint)
	C.woodpile(k, Vector3(-l * 0.5 + 0.3, 0, 0.65), int((l - 0.9) / 0.25), 5, 0.9)


## Stone walls, a small barred window and a door with more iron than wood.
static func treasury(k: Kit, w: Dictionary) -> void:
	var d := clampf(w.out - 1.1, 2.6, 3.6)
	var l := minf(w.long - 0.8, 4.4)
	k.inside(C.turned(Vector3(0, 0, d * 0.5 + 0.1)), func() -> void:
		C.plinth(k, l + 0.5, d + 0.4, 0.5)
		k.box(Vector3(0, 1.75, 0), Vector3(l, 2.7, d), Kit.STONE, Kit.Stuff.WALL)
		for s: float in [-1.0, 1.0]:       # props of stone at the corners
			k.box(Vector3(s * l * 0.5, 1.2, d * 0.5), Vector3(0.55, 2.2, 0.55), Kit.STONE * 0.9, Kit.Stuff.WALL)
			k.box(Vector3(s * l * 0.28, 2.2, d * 0.5 + 0.02), Vector3(0.44, 0.44, 0.06), Color(0.05, 0.04, 0.04))
			for i in 3:
				k.beam(Vector3(s * l * 0.28 - 0.12 + i * 0.12, 1.95, d * 0.5 + 0.07), Vector3(s * l * 0.28 - 0.12 + i * 0.12, 2.45, d * 0.5 + 0.07), 0.022, Kit.IRON, 5, Kit.Stuff.IRON)
		C.door(k, Vector3(0, 0.5, d * 0.5 + 0.02), Kit.IRON * 1.5, 1.0, 1.7, w.second)
		for y: float in [0.8, 1.15, 1.5, 1.85]:
			k.box(Vector3(0, y, d * 0.5 + 0.10), Vector3(0.98, 0.07, 0.03), Kit.IRON, Kit.Stuff.IRON)
		P.lock(k, Vector3(0.28, 1.12, d * 0.5 + 0.12), 0.6)
		C.steps(k, Vector3(0, 0, d * 0.5 + 0.15), 1.4, 0.5)
		k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void:
			var line := C.saddle(k, d * 0.5 + 0.55, 2.85, 5.0, -l * 0.5 - 0.4, l * 0.5 + 0.4, Kit.SHINGLE, Kit.Stuff.SCALE)
			for turn: float in [0.0, PI]:
				k.inside(C.turned(Vector3.ZERO, turn), func() -> void:
					C.gable(k, d * 0.5, 3.05, 4.8, l * 0.5 - 0.1, 1.0, w.logs, 0.15)
					C.trim(k, line, l * 0.5 + 0.44, w.paint, 1, 0.24, 0)
					C.finial(k, Vector3(0, 5.05, l * 0.5 + 0.4), "owl", 0.62, w.second)))
		k.mark("glow", Vector3(0, 1.8, d * 0.5 + 1.8), [6.0, 1.2]))


## A long low house beside the hall: a door for every guest and a walk before them.
static func guesthouse(k: Kit, w: Dictionary) -> void:
	var d := clampf(w.out - 2.3, 3.0, 4.6)
	var l := minf(w.long * 0.62, 17.0)
	k.inside(C.turned(Vector3(-w.fore * 2.0, 0, d * 0.5 + 0.7), PI / 2 * w.fore), func() -> void:       # its gable looks where that of the hall does
		P.storeys(k, d, l, 2, 8.8, {"paint": w.second, "second": w.paint, "logs": w.logs, "base": 0.5, "each": 2.3, "head": "crane", "size": 1.0, "strip": 1, "wide": 0.32, "over": 0.9, "hang": 0.7, "blind": [1, 3]})
		P.painted(k, d * 0.5, 5.2, 7.9, l * 0.5, w.second, Kit.GOLD, 1)
		for z: float in [-l * 0.28, l * 0.22]:
			C.chimney(k, Vector3(0, 8.4, z), 0.8, w.paint))
	k.inside(C.turned(Vector3(-w.fore * 2.0, 0, d + 0.88)), func() -> void:       # the long side looks away from the hall
		var n := maxi(int(l / 3.4), 2)
		for i in n:
			var x := (i - (n - 1) * 0.5) * l / n
			C.door(k, Vector3(x - 0.6, 0.5, 0), w.second if i % 2 else w.paint, 0.85, 1.65, w.paint if i % 2 else w.second)
			C.window(k, Vector3(x + 0.75, 1.75, 0), w.paint, 0.5, 0.62, false)
			C.window(k, Vector3(x, 4.1, 0), w.second, 0.5, 0.66, false)
		k.box(Vector3(0, 0.42, 0.55), Vector3(l + 0.3, 0.12, 1.2), Kit.OLD, Kit.Stuff.BOARDS)
		for i in n + 1:
			C.post(k, Vector3((i - n * 0.5) * l / n, 0.45, 1.0), 2.25, w.paint, 0.09)
		C.lean_to(k, Vector3(-l * 0.5 - 0.3, 2.62, 1.35), Vector3(l * 0.5 + 0.3, 2.62, 1.35), Vector3(0, 0.55, -1.30))
		k.mark("glow", Vector3(0, 1.9, 2.2), [9.0, 1.5]))


## Another hall along the side of the castle, as high as the others.
static func fort_wing(k: Kit, w: Dictionary) -> void:
	var d: float = w.out - 1.7
	k.inside(C.turned(Vector3(-w.fore * 1.4, 0, d * 0.5 + 0.35), PI / 2 * w.fore), func() -> void:
		P.storeys(k, d, 14.0, 4, 19.6, {"paint": w.second if w.fore > 0.0 else w.paint, "second": Kit.GOLD, "base": 1.4, "each": 2.9, "head": "horse" if w.fore > 0.0 else "deer", "size": 1.7, "strip": 3, "belt": 3, "wide": 0.46, "walks": [1, 3], "over": 1.3, "hang": 0.9, "comb": true, "blind": [3 if w.fore > 0.0 else 1]})
		P.painted(k, d * 0.5, 13.3, 18.4, 7.0, Kit.OXBLOOD, Kit.GOLD, 2 if w.fore > 0.0 else 1)
		P.side_dormers(k, d, 13.1, 19.6, [-4.4, 0.0, 4.4], w.paint, w.second)
		C.door(k, Vector3(0, 1.4, 7.17), w.second, 1.2, 2.1, w.paint)
		C.steps(k, Vector3(0, 0, 7.3), 1.9, 1.4)
		for z: float in [-3.0, 2.4]:
			C.chimney(k, Vector3(0, 19.0, z), 1.1, w.paint, 0.62)
		k.mark("glow", Vector3(0, 3.4, 10.0), [10.0, 1.8]))


## The great room for feasts behind the castle: high windows, a round end, two rows of posts.
static func fort_hall(k: Kit, w: Dictionary) -> void:
	var d: float = w.out - 2.4
	k.inside(C.turned(Vector3(0, 0, d * 0.5)), func() -> void:
		P.storeys(k, 9.6, d + 0.4, 2, 18.0, {"paint": Kit.OXBLOOD, "second": Kit.GOLD, "base": 1.4, "each": 4.2, "head": "deer", "size": 2.0, "strip": 2, "belt": 2, "wide": 0.56, "over": 1.4, "hang": 1.2, "back": 1.6, "comb": true, "blind": [0, 1, 2, 3]})
		P.painted(k, 4.8, 9.9, 16.8, d * 0.5 + 0.2, Kit.OXBLOOD, Kit.GOLD, 0)
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * 4.97, 0, 0), s * PI / 2), func() -> void:
				for x: float in [-1.6, 1.6]:
					C.window(k, Vector3(x, 5.6, 0), w.second, 1.0, 3.2, false))
			C.window(k, Vector3(s * 3.4, 5.6, d * 0.5 + 0.37), w.second, 1.0, 3.2, false)
			C.post(k, Vector3(s * 4.7, 0, d * 0.5 + 0.9), 9.4, w.second, 0.20))
	k.inside(C.turned(Vector3(0, 0, w.out - 2.2)), func() -> void: F.roundel(k, 2.1, 6.4, 8.8, 15.8, w.second, Kit.GOLD, 0.9))
	k.mark("glow", Vector3(0, 3.6, w.out + 1.4), [11.0, 1.8])


## A strong tower where two walls of the castle meet.
static func fort_tower(k: Kit, w: Dictionary) -> void:
	k.inside(C.turned(Vector3(w.fore * (w.long * 0.5 - 1.5), 0, w.out - 2.9)), func() -> void:
		F.roundel(k, 2.2, 13.0, 16.0, 27.0, w.paint, Kit.GOLD, 1.2)
		C.drum(k, 8, 2.34, 6.4, 6.9, w.second, 0.14)
		k.mark("top", Vector3(0, 13.1, 2.9)))


## The owner has the front carved: a tall beast on the ridge, flames along it, a second board and a painted sign.
static func gable(k: Kit, w: Dictionary, beast: String) -> void:
	var z: float = w.d * 0.5 + w.get("over", 0.85) + 0.04
	var top: float = w.base + w.h
	var line: Array[Vector2] = []
	line.assign(w.line)
	C.finial(k, Vector3(0, w.ridge + 0.10, z + 0.03), beast, 1.55, w.paint)
	C.finial(k, Vector3(0, w.ridge + 0.10, -w.d * 0.5 - 0.5), beast, 0.95, w.paint)
	C.comb(k, w.ridge + 0.14, -w.d * 0.5 - 0.2, z - 0.55, w.second, 0.36)
	var inner: Array[Vector2] = []
	for p in line:
		inner.append(Vector2(p.x * 0.93, p.y - 0.34))
	C.trim(k, inner, z - 0.03, w.second, 3, 0.22)
	var r := 0.58
	k.inside(C.turned(Vector3(0, top + (w.ridge - top) * 0.62, z + 0.06)), func() -> void:       # the sign hangs from the peak
		k.box(Vector3(0, r + 0.35, 0), Vector3(0.10, 0.9, 0.07), w.paint, Kit.Stuff.PAINT)
		k.beam(Vector3.ZERO, Z * 0.07, r, w.paint, 20, Kit.Stuff.PAINT)
		k.beam(Vector3.ZERO, Z * 0.09, r * 0.86, w.second, 20, Kit.Stuff.PAINT)
		var o := PackedVector2Array()
		var p: Array = C.HEADS[beast]
		for i in range(0, p.size(), 2):
			o.append((Vector2(p[i], p[i + 1]) - Vector2(0.08 if beast != "owl" else 0.0, 0.46)) * 0.66)
		k.carve(o, 0.09, Kit.GOLD, 0.10, Kit.Stuff.PAINT)
		if beast == "owl":
			for x: float in [-0.11, 0.11]:
				k.beam(Vector3(x, 0.17, 0.1), Vector3(x, 0.17, 0.16), 0.09, w.paint, 12, Kit.Stuff.PAINT))
