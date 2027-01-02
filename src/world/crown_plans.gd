class_name CrownPlans extends RefCounted
## A house of worship for each of the five ways, and the Great Works of a kingdom.

const C := preload("res://src/world/carpenter.gd")
const M := preload("res://src/world/mason.gd")
const V := preload("res://src/world/village_plans.gd")
const F := preload("res://src/world/fort_plans.gd")
const P := preload("res://src/world/prince_plans.gd")
const G := preload("res://src/world/great_plans.gd")
const S := preload("res://src/world/stone_plans.gd")
const RED := Kit.OXBLOOD
const BLUE := Kit.TURQUOISE
const GOLD := Kit.GOLD
const CREAM := Color(0.86, 0.80, 0.68)
const WHITE := Color(0.95, 0.91, 0.82)
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const PLASTER := Kit.Stuff.CLAY
const BRICKS := Kit.Stuff.BRICK
const METAL := Kit.Stuff.IRON
const HEWN := Kit.Stuff.HEWN
const SCALE := Kit.Stuff.SCALE
const TILES := Kit.Stuff.TILE

static var PLANS := {
	"church": church, "kirk": kirk, "mosque": mosque, "synagogue": synagogue, "monastery": monastery, "greattemple": greattemple, "cathedral": cathedral,
	"minster": minster, "grandmosque": grandmosque, "academy": academy, "goldpalace": goldpalace, "citadel": citadel, "observatory": observatory, "stoneharbour": stoneharbour }


## Something on each of the eight sides of a tower; z = 0 is the wall.
static func round_eight(k: Kit, r: float, plan: Callable) -> void:
	for i in 8:
		k.inside(C.turned(Vector3.ZERO, i * PI / 4) * C.turned(Vector3(0, 0, r * cos(PI / 8))), plan.bind(i))


## Eight walls of stone. _corner puts the edges where C.tent and C.drum have theirs.
static func octagon(k: Kit, r: float, y0: float, y1: float, color := M.LIME, stuff := HEWN) -> void:
	for i in 8:
		M.face(k, C._corner(8, i + 1, r) + Y * y0, C._corner(8, i, r) + Y * y0, y1 - y0, color, stuff)


# --- houses of worship --------------------------------------------------------------

## The old way to build for the new faith: logs up to the clouds and an onion of aspen shingles on top.
static func church(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.5, 0, -1.1)), func() -> void:
		k.body = {"at": k.at, "w": 5.6, "d": 5.6, "h": 4.4, "ridge": 9.0, "base": 0.6, "paint": RED, "second": BLUE, "logs": Kit.LOGWOOD}
		C.plinth(k, 6.0, 6.0, 0.6)
		C.walls(k, 5.6, 5.6, 4.5, 0.6)
		C.skirt(k, 7.5, 7.5, 4.9, 4.6, 4.6, 6.5, Kit.SHINGLE, SCALE)
		for q in [0, 1, 3]:
			k.inside(C.turned(Vector3.ZERO, q * PI / 2), func() -> void:
				M.keel(k, 1.35, 5.0, 1.0, 3.5, Kit.SHINGLE, SCALE, RED, [0, 1, 1, 2][q], GOLD)
				if q > 0:
					for x: float in [-1.5, 0.0, 1.5]:
						C.window(k, Vector3(x, 2.7, 2.97), BLUE, 0.5, 0.95, false))
		C.drum(k, 8, 2.45, 5.6, 9.2)
		round_eight(k, 2.45, func(i: int) -> void:
			if i % 2 == 0:
				C.window(k, Vector3(0, 7.9, 0.16), BLUE, 0.46, 0.95, false)
			k.frieze(Vector3(-0.98, 8.95, 0.20), Vector3(0.98, 8.95, 0.20), 0.32, Z, RED, 0))
		C.tent(k, 8, 3.6, 8.9, 16.4, Kit.SHINGLE, SCALE, 0.60)
		M.dome(k, Vector3(0, 16.1, 0), 0.66, 1.35, "onion", {"wall": Kit.HONEY, "stuff": Kit.Stuff.BOARDS, "roof": Color(0.62, 0.58, 0.52), "metal": SCALE, "head": "cross3", "size": 1.5, "slits": 4})
		k.inside(C.turned(Vector3(0, 0, -3.9)), func() -> void:       # the altar looks to where the light comes from
			C.walls(k, 3.4, 2.4, 2.9, 0.6)
			C.plinth(k, 3.7, 2.7, 0.6)
			M.keel(k, 1.95, 3.5, -1.55, 1.6, Kit.SHINGLE, SCALE, BLUE, -1, GOLD)
			M.dome(k, Vector3(0, 6.55, 0.1), 0.34, 0.75, "onion", {"wall": Kit.HONEY, "stuff": Kit.Stuff.BOARDS, "roof": Color(0.62, 0.58, 0.52), "metal": SCALE, "head": "cross3", "size": 0.95, "slits": 0}))
		k.inside(C.turned(Vector3(0, 0, 4.0)), func() -> void:
			C.hut(k, 4.4, 2.3, 2.5, 6.3, {"paint": RED, "second": BLUE, "base": 0.6, "head": "", "strip": 1, "medal": -1, "back": -0.4})
			P.painted(k, 2.2, 3.1, 5.6, 1.15, RED, GOLD, 1)
			C.door(k, Vector3(0, 0.6, 1.32), BLUE, 1.15, 1.9, RED)
			M.crown_piece(k, Vector3(0, 6.3, 1.9), "cross", 0.9)
			for s: float in [-1.0, 1.0]:
				C.window(k, Vector3(s * 1.45, 1.9, 1.32), BLUE, 0.42, 0.7, false)
			C.steps(k, Vector3(0, 0, 1.35), 2.0, 0.6)
			k.mark("glow", Vector3(0, 2.4, 3.6), [8.5, 1.8])))
	k.inside(C.turned(Vector3(3.7, 0, 3.6)), func() -> void:       # the bells hang in a tent of their own
		C.plinth(k, 2.1, 2.1, 0.5)
		C.walls(k, 1.7, 1.7, 2.6, 0.5, Kit.LOGWOOD, 0.14)
		k.box(Vector3(0, 3.2, 0), Vector3(2.7, 0.14, 2.7), Kit.OLD, Kit.Stuff.BOARDS)
		for q: Array in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
			C.post(k, Vector3(q[0] * 1.1, 3.2, q[1] * 1.1), 2.0, BLUE, 0.11)
		F.round_about(k, 1.25, func() -> void: k.frieze(Vector3(-1.3, 3.6, 0.05), Vector3(1.3, 3.6, 0.05), 0.5, Z, RED, 3))
		S.bell(k, Vector3(0, 5.2, 0), 0.46)
		C.skirt(k, 3.4, 3.4, 5.1, 0.5, 0.5, 9.0, Kit.SHINGLE, SCALE)
		M.dome(k, Vector3(0, 8.9, 0), 0.26, 0.5, "onion", {"wall": Kit.HONEY, "stuff": Kit.Stuff.BOARDS, "roof": Color(0.62, 0.58, 0.52), "metal": SCALE, "head": "cross3", "size": 0.9, "slits": 0}))
	k.mark("work", Vector3(0.6, 0, 5.2))


## Brick from the foot to the cock on the spire.
static func kirk(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -1.3)), func() -> void:
		M.house(k, 6.4, 8.4, 5.6, 11.0, {"wall": M.BRICK, "stuff": BRICKS, "base": 0.6, "second": GOLD})
		M.on_walls(k, 6.4, 8.4, func(q: int, long: float) -> void:
			if q % 2 == 0:
				return
			for i in 4:
				M.window(k, Vector3((i - 1.5) * 2.0, 2.2, 0), 0.62, 2.1)
			for i in 5:
				M.buttress(k, Vector3((i - 2) * 2.0, 0, 0), 0.5, 0.7, 4.6, M.BRICK, BRICKS)
			M.blind_belt(k, -long * 0.5, long * 0.5, 5.15, 0.85, 0.6))
		M.round_wall(k, Vector3(0, -1.0, -4.2), 2.3, 6.1, M.BRICK, BRICKS, 16)
		M.cap(k, Vector3(0, 5.1, -4.2), 2.3, "cone", M.TILE, TILES, 16)
		for i in 3:
			k.inside(C.turned(Vector3(0, 2.1, -4.2), PI + (i - 1) * 0.85) * C.turned(Vector3(0, 0, 2.28)), func() -> void: M.window(k, Vector3.ZERO, 0.46, 1.6))
		k.inside(C.turned(Vector3(0, 0, 5.3)), func() -> void:       # the tower
			C.plinth(k, 4.3, 4.3, 0.6)
			M.block(k, 4.0, 4.0, 0.6, 13.4, M.BRICK, BRICKS)
			for y: float in [5.0, 8.9, 13.3]:
				M.course(k, 4.0, 4.0, y, 0.24, 0.15)
			M.on_walls(k, 4.0, 4.0, func(q: int, long: float) -> void:
				M.twin(k, Vector3(0, 9.6, 0), 1.5, 2.5)
				M.blind_belt(k, -long * 0.5, long * 0.5, 7.9, 0.8, 0.57)
				for s: float in [-1.0, 1.0]:
					k.box(Vector3(s * 1.78, 7.0, 0.06), Vector3(0.44, 12.6, 0.24), M.BRICK, BRICKS)
				if q != 0:
					M.window(k, Vector3(0, 5.5, 0), 0.5, 1.5)
				M.gable(k, 2.0, 13.4, 16.0, 0.0, M.BRICK, BRICKS)
				C.disc(k, Vector3(0, 14.35, 0.02), 0.42, GOLD, 0, 0.06) if q == 0 else null)
			for turn in 2:
				k.inside(C.turned(Vector3.ZERO, turn * PI / 2), func() -> void: C.saddle(k, 2.3, 13.1, 16.1, -2.2, 2.2, M.COPPER, METAL, 0.0))
			C.skirt(k, 3.3, 3.3, 14.6, 0.08, 0.08, 22.6, M.COPPER, METAL)
			M.crown_piece(k, Vector3(0, 22.3, 0), "cross", 1.5)
			M.portal(k, Vector3(0, 0.6, 2.0), 1.35, 2.7, RED, M.LIME, 3, 0.0, 1)
			ring_picture(k, Vector3(0, 6.7, 2.03), 1.8)
			M.steps(k, Vector3(0, 0, 2.5), 2.8, 0.6)
			k.mark("glow", Vector3(0, 2.6, 4.2), [8.5, 1.8])))
	k.mark("work", Vector3(2.6, 0, 5.6))


## The rosette in a frame of stone.
static func ring_picture(k: Kit, at: Vector3, d: float, frame := M.LIME) -> void:
	M.picture(k, at + Z * 0.02, d, 6)
	var n := 8 if k.far else 20
	k._part += 1
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		k.beam(at + Vector3(cos(a), sin(a), 0.06) * Vector3(d * 0.52, d * 0.52, 1), at + Vector3(cos(b), sin(b), 0.06) * Vector3(d * 0.52, d * 0.52, 1), 0.07 + d * 0.03, frame, 6, Kit.Stuff.SLABS, -1.0, false)


## A slender tower to call from: a square foot, a round shaft, a walk near the top.
static func minaret(k: Kit, h: float, r: float, walks := 1, wall := M.LIME, stuff := HEWN) -> void:
	var foot := h * 0.16
	M.block(k, r * 2.5, r * 2.5, -1.0, foot, wall, stuff)
	M.course(k, r * 2.5, r * 2.5, foot, 0.2, 0.12)
	k.lathe(Vector3(0, foot, 0), [Vector2(r * 1.62, 0), Vector2(r, r * 1.1)], wall, Kit.Stuff.SLABS, 8)
	var top := h * 0.74
	M.round_wall(k, Vector3(0, foot, 0), r, top - foot, wall, stuff, 14, r * 0.84)
	for i in 3:
		var y := lerpf(foot + r, top, (i + 0.6) / 3.0)
		k.lathe(Vector3(0, y, 0), [Vector2(r * 0.9, 0), Vector2(r * 1.06, 0.06), Vector2(r * 1.06, 0.36), Vector2(r * 0.9, 0.42)], M.GLAZE, Kit.Stuff.PAINT, 14)
	for w in walks:
		var y := lerpf(top, h * 0.46, float(w) / 2.0)
		k.lathe(Vector3(0, y - r * 0.9, 0), [Vector2(r * 0.84, 0), Vector2(r * 1.2, r * 0.35), Vector2(r * 1.2, r * 0.5), Vector2(r * 1.62, r * 0.9), Vector2(r * 1.62, r * 1.02), Vector2(0, r * 1.02)], wall, Kit.Stuff.SLABS, 14)
		for i in 10:
			k.inside(C.turned(Vector3(0, y + r * 0.12, 0), TAU * i / 10.0), func() -> void:
				k.frieze(Vector3(-r * 0.50, 0.42, r * 1.5), Vector3(r * 0.50, 0.42, r * 1.5), 0.62, Z, M.GLAZE, 1, 0.05))
	M.round_wall(k, Vector3(0, top, 0), r * 0.62, h * 0.13, wall, stuff, 12)
	M.portal(k, Vector3(0, top + r * 0.12, r * 0.60), r * 0.55, h * 0.085, BLUE, wall, 1, 0.25)
	M.cap(k, Vector3(0, top + h * 0.13, 0), r * 0.72, "spire", M.LEAD, METAL, 12, h * 0.13 / (r * 0.72 * 3.6))
	M.crown_piece(k, Vector3(0, top + h * 0.255, 0), "crescent", 0.7 + r * 0.9)


static func mosque(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.8, 0, -1.7)), func() -> void:
		k.body = {"at": k.at, "w": 7.4, "d": 7.0, "h": 4.9, "ridge": 9.0, "base": 0.5, "paint": BLUE, "second": GOLD, "logs": M.CHALK}
		C.plinth(k, 7.7, 7.3, 0.5)
		M.block(k, 7.4, 7.0, 0.5, 5.3, M.CHALK, PLASTER, true)
		M.course(k, 7.4, 7.0, 5.15, 0.26, 0.17)
		M.rows(k, 7.4, 7.0, 0.5, 2.3, 2, {"point": 0.28, "h": 1.15, "every": 1.8, "w": 0.52})
		M.on_walls(k, 7.4, 7.0, func(_q: int, long: float) -> void:
			M.band(k, Vector3(-long * 0.5, 4.70, 0.02), Vector3(long * 0.5, 4.70, 0.02), 0.5, Z, 1)
			M.merlons(k, Vector3(-long * 0.5, 5.2, -0.15), Vector3(long * 0.5, 5.2, -0.15), 0.24, M.LIME, HEWN, 0.74, 0.42))
		M.dome(k, Vector3(0, 5.3, -0.3), 2.55, 1.7, "pear", {"wall": M.CHALK, "stuff": PLASTER, "roof": M.GLAZE, "metal": TILES, "head": "crescent", "size": 1.7, "slits": 12, "point": 0.28})
		k.inside(C.turned(Vector3(0, 0, 3.6)), func() -> void:       # the front, covered with stars
			M.block(k, 3.7, 1.1, -0.8, 6.9, M.LIME, HEWN, true)
			M.tiled(k, Vector3(0, 3.95, 0.56), 3.2, 5.2, 1.05)
			k.carve(M.arch(2.2, 5.0, 0.28), 0.0, M.CHALK, 0.60, PLASTER)
			M.ring(k, 2.2, 5.0, 0.20, 0.18, M.LIME, 0.28, HEWN, 0.55)
			M.portal(k, Vector3(0, 0.5, 0.60), 1.3, 2.6, BLUE, M.LIME, 1, 0.28)
			M.picture(k, Vector3(0, 4.05, 0.63), 0.95, 6)
			k.box(Vector3(0, 6.8, 0.05), Vector3(3.9, 0.24, 1.3), M.LIME, Kit.Stuff.SLABS)
			M.steps(k, Vector3(0, 0, 0.9), 2.2, 0.5)
			k.mark("glow", Vector3(0, 2.6, 2.6), [8.5, 1.8])))
	k.inside(C.turned(Vector3(3.85, 0, 2.6)), func() -> void: minaret(k, 15.5, 0.72))
	k.lathe(Vector3(-3.0, 0, 4.3), [Vector2(0.95, -0.2), Vector2(0.95, 0.5), Vector2(0.74, 0.5), Vector2(0.74, 0.2)], M.LIME, Kit.Stuff.SLABS, 8)       # wash before you go in
	k.lathe(Vector3(-3.0, 0, 4.3), [Vector2(0.78, 0.38), Vector2(0, 0.385)], M.WATER, Kit.Stuff.WATER, 10)
	C.bench(k, Vector3(-4.4, 0, 4.0), 1.3, PI / 2)
	for s: float in [-1.0, 1.0]:       # a carpet is being aired
		k.beam(Vector3(2.9 + s * 0.9, 0, 5.1), Vector3(2.9 + s * 0.9, 1.4, 5.1), 0.05, Kit.DARK, 5)
	k.beam(Vector3(1.9, 1.35, 5.1), Vector3(3.9, 1.35, 5.1), 0.04, Kit.DARK, 5)
	k.box(Vector3(2.9, 0.85, 5.12), Vector3(1.35, 1.05, 0.04), Color(0.60, 0.16, 0.13), Kit.Stuff.WOVEN)
	k.mark("work", Vector3(0.6, 0, 4.6))


## Three roofs over each other, as steep as hands that are put together.
static func synagogue(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -1.1)), func() -> void:
		k.body = {"at": k.at, "w": 7.0, "d": 7.0, "h": 4.4, "ridge": 10.0, "base": 0.6, "paint": BLUE, "second": GOLD, "logs": Kit.LOGWOOD}
		C.plinth(k, 7.4, 7.4, 0.6)
		C.walls(k, 7.0, 7.0, 4.6, 0.6)
		M.on_walls(k, 7.34, 7.34, func(q: int, _long: float) -> void:
			for x: float in [-2.1, 0.0, 2.1]:
				if q != 0:
					C.window(k, Vector3(x, 3.0, 0), BLUE if x == 0.0 else GOLD, 0.72, 1.6, false)
			k.frieze(Vector3(-3.7, 4.85, 0.06), Vector3(3.7, 4.85, 0.06), 0.40, Z, BLUE, 1))
		C.skirt(k, 9.3, 9.3, 4.7, 5.6, 5.6, 7.7)
		C.walls(k, 5.2, 5.2, 1.2, 7.3, Kit.LOGWOOD, 0.13)
		M.on_walls(k, 5.5, 5.5, func(_q: int, _long: float) -> void:
			for i in 4:
				C.window(k, Vector3((i - 1.5) * 1.15, 8.0, 0), GOLD, 0.44, 0.52, false, false)
			k.frieze(Vector3(-2.75, 8.48, 0.05), Vector3(2.75, 8.48, 0.05), 0.28, Z, BLUE, 0))
		C.skirt(k, 7.0, 7.0, 8.4, 3.7, 3.7, 10.9)
		C.walls(k, 3.3, 3.3, 1.0, 10.6, Kit.LOGWOOD, 0.12)
		M.on_walls(k, 3.56, 3.56, func(_q: int, _long: float) -> void: k.frieze(Vector3(-1.8, 11.4, 0.05), Vector3(1.8, 11.4, 0.05), 0.30, Z, GOLD, 2))
		C.skirt(k, 4.9, 4.9, 11.4, 0.1, 0.1, 15.6, Kit.SHINGLE, SCALE)
		M.crown_piece(k, Vector3(0, 15.4, 0), "ball", 1.7)
		for s: float in [-1.0, 1.0]:       # two rooms that guard the door
			k.inside(C.turned(Vector3(s * 3.0, 0, 4.1)), func() -> void:
				F.turret(k, 2.0, 3.0, 4.9, 8.6, BLUE, GOLD, 0.5))
		k.inside(C.turned(Vector3(0, 0, 3.67)), func() -> void:
			C.door(k, Vector3(0, 0.6, 0), BLUE, 1.5, 2.3, GOLD)
			k.box(Vector3(0, 0.45, 1.0), Vector3(3.8, 0.3, 2.0), Kit.OLD, Kit.Stuff.BOARDS)
			for x: float in [-1.6, -0.75, 0.75, 1.6]:
				C.post(k, Vector3(x, 0.6, 1.9), 2.5, GOLD if absf(x) > 1.0 else BLUE, 0.11)
			C.lean_to(k, Vector3(-2.1, 3.05, 2.3), Vector3(2.1, 3.05, 2.3), Vector3(0, 1.0, -2.1))
			k.carve(PackedVector2Array([Vector2(-1.1, 3.3), Vector2(1.1, 3.3), Vector2(1.1, 4.6), Vector2(0, 5.5), Vector2(-1.1, 4.6)]), 0.12, BLUE, 2.1)
			M.picture(k, Vector3(0, 4.15, 2.18), 1.45, 5)
			C.steps(k, Vector3(0, 0, 2.0), 2.2, 0.6)
			k.mark("glow", Vector3(0, 2.5, 3.4), [9.0, 1.8])))
	C.bench(k, Vector3(-3.6, 0, 4.9), 1.6)
	k.mark("work", Vector3(1.9, 0, 5.3))


## The body of a church of white stone: flat pillars part the walls, every part ends in a half round gable with a vault behind it.
## nx and nz are the parts along x and z. o: wall, stuff, base, roof, low (windows at the foot too), skip (sides without).
static func white_body(k: Kit, w: float, d: float, y0: float, y1: float, nx: int, nz: int, o := {}) -> void:
	var wall: Color = o.get("wall", M.LIME)
	var stuff: int = o.get("stuff", HEWN)
	var h := y1 - y0
	M.block(k, w, d, y0, y1, wall, stuff)
	M.on_walls(k, w, d, func(q: int, long: float) -> void:
		var n := nx if q % 2 == 0 else nz
		var b := long / n
		for i in n + 1:
			k.box(Vector3(-long * 0.5 + i * b + (0.2 if i == 0 else (-0.2 if i == n else 0.0)), y0 + h * 0.5, 0.09), Vector3(0.44, h, 0.26), wall, Kit.Stuff.SLABS)
		for i in n:
			var x := -long * 0.5 + (i + 0.5) * b
			M.lunette(k, x, y1, b, 0.03, wall, stuff, 0.20 + b * 0.02)
			if q in o.get("skip", []):
				continue
			M.window(k, Vector3(x, y0 + h * 0.60, 0), b * 0.17, h * 0.27)
			if o.get("low", true) and not (q == 0 and i == n / 2):
				M.window(k, Vector3(x, y0 + h * 0.13, 0), b * 0.15, h * 0.17)
		M.blind_belt(k, -long * 0.5, long * 0.5, y0 + h * 0.42, minf(h * 0.13, 1.5), 0.6))
	var roof: Color = o.get("roof", M.LEAD)
	for i in nx:
		k.inside(C.turned(Vector3(-w * 0.5 + (i + 0.5) * w / nx, 0, 0)), func() -> void: M.vault(k, w / nx * 0.5, y1, -d * 0.5 - 0.10, d * 0.5 + 0.10, roof, METAL, 1.03, 10))
	for i in nz:
		k.inside(C.turned(Vector3(0, 0, -d * 0.5 + (i + 0.5) * d / nz), PI / 2), func() -> void: M.vault(k, d / nz * 0.5, y1, -w * 0.5 - 0.10, w * 0.5 + 0.10, roof, METAL, 1.03, 10))


## Half a round tower behind the altar.
static func apse(k: Kit, x: float, z: float, r: float, h: float, wall := M.LIME, stuff := HEWN) -> void:
	M.round_wall(k, Vector3(x, -1.0, z), r, h + 1.0, wall, stuff, 16)
	k.lathe(Vector3(x, h - 0.2, z), [Vector2(r, 0), Vector2(r + 0.14, 0.05), Vector2(r + 0.14, 0.25), Vector2(r - 0.1, 0.3)], wall, Kit.Stuff.SLABS, 16)
	M.cap(k, Vector3(x, h, z), r * 1.02, "bowl", M.LEAD, METAL, 16)
	for i in 3:
		k.inside(C.turned(Vector3(x, h * 0.45, z), PI + (i - 1) * 0.9) * C.turned(Vector3(0, 0, r * 0.985)), func() -> void: M.window(k, Vector3.ZERO, r * 0.17, h * 0.24, wall, 0.0, false))


static func monastery(k: Kit, _v: int) -> void:
	const W := 14.8
	const D := 12.8
	k.body = {"at": k.at, "w": W, "d": D, "h": 2.6, "ridge": 2.9, "base": 0.0, "paint": RED, "logs": M.CHALK}
	M.on_walls(k, W, D, func(q: int, long: float) -> void:
		for part: Array in ([[-long * 0.5, -2.0], [2.0, long * 0.5]] if q == 0 else [[-long * 0.5, long * 0.5]]):
			var mid: float = (part[0] + part[1]) * 0.5
			var l: float = part[1] - part[0]
			k.box(Vector3(mid, 0.8, -0.25), Vector3(l, 3.6, 0.5), M.CHALK, PLASTER)
			k.inside(C.turned(Vector3(mid, 0, -0.25), PI / 2), func() -> void: C.saddle(k, 0.48, 2.55, 3.05, -l * 0.5, l * 0.5, M.TILE, TILES, 0.0)))
	for s: float in [-1.0, 1.0]:       # small towers look out from the corners
		for z: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * (W * 0.5 - 0.3), 0, z * (D * 0.5 - 0.3))), func() -> void:
				M.round_wall(k, Vector3(0, -1.0, 0), 1.05, 4.7, M.CHALK, PLASTER, 12)
				C.tent(k, 8, 1.45, 3.6, 6.4, Kit.SHINGLE, SCALE)
				C.spear(k, Vector3(0, 6.3, 0), 0.8, GOLD))
	k.inside(C.turned(Vector3(0, 0, D * 0.5 - 0.3)), func() -> void:       # the gate, and bells over it
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * 1.65, 0, 0)), func() -> void: M.block(k, 1.0, 1.7, -1.0, 4.4, M.CHALK, PLASTER))
		var head := Array(M.arch(2.4, 3.3, 0.0, 8)).slice(2)
		head.reverse()
		k.carve(PackedVector2Array([Vector2(-1.25, 4.4), Vector2(-1.25, 2.1)] + head + [Vector2(1.25, 2.1), Vector2(1.25, 4.4)]), 1.5, M.CHALK, 0.0, PLASTER, true)
		M.ring(k, 2.4, 3.3, 0.24, 0.12, M.LIME, 0.0, HEWN, 0.84)
		M.band(k, Vector3(-2.1, 3.98, 0.86), Vector3(2.1, 3.98, 0.86), 0.5, Z, 0)
		k.box(Vector3(0, 4.45, 0), Vector3(4.5, 0.20, 1.9), M.LIME, Kit.Stuff.SLABS)
		M.arcade(k, -2.0, 2.0, 4.55, 2.5, 0.0, 3, M.CHALK, PLASTER, 0.0, 0.7)
		for i in 3:
			S.bell(k, Vector3((i - 1) * 1.33, 6.35, 0), 0.30 + 0.07 * (1 - absi(i - 1)))
		k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void: C.saddle(k, 0.75, 6.95, 8.0, -2.3, 2.3, M.TILE, TILES, 0.0))
		M.dome(k, Vector3(0, 7.6, 0), 0.42, 0.9, "onion", {"wall": M.CHALK, "stuff": PLASTER, "slits": 4, "head": "cross3", "size": 1.0})
		for s: float in [-1.0, 1.0]:
			k.inside(Transform3D(Basis(Y, s * 1.3), Vector3(s * 1.2, 0, -0.6)), func() -> void: k.box(Vector3(-s * 0.6, 1.35, 0), Vector3(1.2, 2.6, 0.10), RED, Kit.Stuff.BOARDS))
		k.mark("glow", Vector3(0, 2.3, 2.0), [8.0, 1.6]))
	k.inside(C.turned(Vector3(1.6, 0, -1.9)), func() -> void:       # the church
		C.plinth(k, 6.4, 6.4, 0.5)
		white_body(k, 5.8, 5.8, 0.5, 7.0, 2, 2, {"wall": WHITE})
		M.dome(k, Vector3(0, 8.2, 0), 1.45, 2.9, "helm", {"wall": WHITE, "head": "cross3", "size": 1.5, "ribs": 10})
		for s: float in [-1.5, 1.5]:
			apse(k, s, -2.9, 1.15, 5.0, WHITE)
		M.portal(k, Vector3(0, 0.5, 3.0), 1.1, 2.5, RED, M.LIME, 3, 0.0, 1)
		M.steps(k, Vector3(0, 0, 3.3), 2.2, 0.5)
		k.mark("glow", Vector3(0, 2.4, 4.8), [7.5, 1.7]))
	k.inside(C.turned(Vector3(-5.5, 0, -1.2)), func() -> void:       # cells under one roof
		C.hut(k, 2.7, 8.6, 2.5, 5.9, {"paint": RED, "second": BLUE, "base": 0.4, "head": "", "strip": 0, "medal": -1, "hang": 0.6, "over": 0.6})
		k.inside(C.turned(Vector3(1.52, 0, 0), PI / 2), func() -> void:
			for i in 3:
				C.door(k, Vector3((i - 1) * 2.9 - 0.6, 0.4, 0), BLUE, 0.8, 1.7, RED)
				C.window(k, Vector3((i - 1) * 2.9 + 0.6, 1.7, 0), RED, 0.5, 0.6, false))
		for z: float in [-2.6, 2.0]:
			M.stack(k, Vector3(0, 5.1, z), 1.5, 0.5))
	for i in 6:       # the herb garden
		k.box(Vector3(3.3 + (i % 3) * 1.25, 0.1, 2.9 + i / 3 * 1.3), Vector3(1.0, 0.28, 1.05), Color(0.34, 0.26, 0.19), PLASTER)
		if not k.far:
			for j in 4:
				k.blob(Vector3(3.05 + (i % 3) * 1.25 + (j % 2) * 0.5, 0.34, 2.65 + i / 3 * 1.3 + j / 2 * 0.5), Vector3.ONE * k.rng.randf_range(0.3, 0.45), k.tint([Color(0.38, 0.50, 0.24), Color(0.48, 0.42, 0.60), Color(0.62, 0.62, 0.34)][i % 3], 0.1), Kit.Stuff.MOSS, 0.2, 3, 6)
	k.inside(C.turned(Vector3(-2.6, 0, 3.4)), func() -> void: V.well(k, 0))
	k.mark("work", Vector3(1.0, 0, 3.6))


# --- Great Works ---------------------------------------------------------------------

## Everything the old carpenters knew in one house: posts stand round it like a wood, three roofs climb over each other and gold looks down from the gable.
static func greattemple(k: Kit, _v: int) -> void:
	C.plinth(k, 20.8, 22.6, 0.6)
	C.plinth(k, 18.8, 20.6, 1.4)
	k.body = {"at": k.at, "w": 18.8, "d": 20.6, "h": 7.0, "ridge": 16.0, "base": 1.4, "paint": RED, "second": GOLD, "logs": Kit.LOGWOOD}
	k.inside(C.turned(Vector3(0, 1.4, -0.9)), func() -> void:
		C.walls(k, 11.6, 12.4, 8.0, 0.0, Kit.LOGWOOD, 0.22)
		C.skirt(k, 18.2, 19.0, 3.9, 11.9, 12.7, 6.5)
		M.on_walls(k, 16.8, 17.6, func(q: int, long: float) -> void:       # the walk round the hall
			var n := 7 if q % 2 else 6
			for i in n + 1:
				var x := lerpf(-long * 0.5, long * 0.5, float(i) / n)
				if q == 0 and absf(x) < 3.8 or i == n:
					continue
				C.post(k, Vector3(x, 0, 0), 3.95, [RED, BLUE, GOLD][(i + q) % 3], 0.19)
			for part: Array in ([[-long * 0.5, -3.9], [3.9, long * 0.5]] if q == 0 else [[-long * 0.5, long * 0.5]]):
				k.box(Vector3((part[0] + part[1]) * 0.5, 3.92, 0), Vector3(part[1] - part[0], 0.26, 0.30), Kit.DARK)
				k.frieze(Vector3(part[0], 3.58, 0.10), Vector3(part[1], 3.58, 0.10), 0.52, Z, RED if q % 2 else BLUE, 2)
				k.frieze(Vector3(part[0], 0.42, 0.10), Vector3(part[1], 0.42, 0.10), 0.62, Z, BLUE if q % 2 else RED, 1))
		M.on_walls(k, 12.05, 12.85, func(q: int, long: float) -> void:
			for i in 4:
				if q > 0:
					C.window(k, Vector3((i - 1.5) * long * 0.23, 1.9, 0), BLUE if i % 2 else GOLD, 0.6, 1.0, false)
				C.window(k, Vector3((i - 1.5) * long * 0.23, 7.05, 0), GOLD, 0.52, 0.72, false, false))
		C.skirt(k, 15.0, 15.8, 7.7, 8.5, 8.9, 12.1)
		C.walls(k, 8.0, 8.4, 2.9, 11.6, Kit.LOGWOOD, 0.19)
		M.on_walls(k, 8.4, 8.8, func(q: int, long: float) -> void:
			for i in 3:
				C.window(k, Vector3((i - 1) * 2.4, 12.9, 0), BLUE if i == 1 else GOLD, 0.6, 0.95, false, false)
			k.frieze(Vector3(-long * 0.5, 13.95, 0.06), Vector3(long * 0.5, 13.95, 0.06), 0.42, Z, RED, q))
		C.skirt(k, 11.3, 11.7, 14.1, 5.3, 5.5, 18.4, Kit.SHINGLE, SCALE)
		C.walls(k, 4.9, 5.1, 2.6, 17.9, Kit.LOGWOOD, 0.16)
		M.on_walls(k, 5.25, 5.45, func(q: int, long: float) -> void:
			for s: float in [-1.0, 1.0]:
				C.window(k, Vector3(s * 1.2, 19.0, 0), GOLD, 0.5, 0.85, false, false)
			k.frieze(Vector3(-long * 0.5, 20.15, 0.05), Vector3(long * 0.5, 20.15, 0.05), 0.36, Z, BLUE, q))
		C.skirt(k, 7.7, 7.9, 20.2, 2.9, 3.0, 24.0, Kit.SHINGLE, SCALE)
		C.skirt(k, 2.9, 3.0, 24.0, 0.1, 0.1, 31.0, Kit.SHINGLE, SCALE)
		C.finial(k, Vector3(0, 30.9, 0), "cock", 2.0, GOLD)
		for s: float in [-1.0, 1.0]:       # beasts look out from the corners of the roofs
			for z: float in [-1.0, 1.0]:
				for tier: Array in [[7.3, 7.7, 7.7, 1.7], [5.5, 5.7, 14.1, 1.3]]:
					k.inside(Transform3D(Basis(Y, -atan2(z, s)), Vector3(s * tier[0], tier[2], z * tier[1])), func() -> void: C._head(k, Vector3.ZERO, "horse" if z > 0.0 else "crane", tier[3], RED if s > 0.0 else BLUE, 1.0))
		k.inside(C.turned(Vector3(0, 0, 6.4)), func() -> void:       # the front
			C.hut(k, 7.4, 6.0, 7.9, 17.6, {"paint": RED, "second": GOLD, "base": 0.0, "plinth": false, "head": "deer", "size": 2.6, "strip": 2, "wide": 0.62, "over": 1.5, "hang": 1.3, "r": 0.21, "medal": -1, "comb": true})
			P.painted(k, 3.7, 8.3, 16.1, 3.0, RED, GOLD, 2)
			G.sun(k, Vector3(0, 7.5, 3.35), 1.25)
			C.door(k, Vector3(0, 0.0, 3.2), BLUE, 2.4, 3.7, RED)
			for s: float in [-1.0, 1.0]:
				C.post(k, Vector3(s * 2.9, 0, 4.1), 7.6, GOLD, 0.24)
				k.beam(Vector3(s * 2.9, 7.5, 2.9), Vector3(s * 2.9, 7.5, 4.5), 0.20, Kit.DARK, 7)
				G.flag(k, Vector3(s * 2.55, 6.3, 3.75), 1.0, 4.2, RED if s > 0.0 else BLUE)
				C.idol(k, Vector3(s * 4.7, 0, 3.5), 4.9, 0.36, RED if s > 0.0 else BLUE)
			k.mark("glow", Vector3(0, 3.4, 6.2), [15.0, 2.6])))
	for s: float in [-1.0, 1.0]:
		for z: float in [-8.7, 7.3]:
			k.inside(C.turned(Vector3(s * 8.3, 1.2, z)), func() -> void: F.turret(k, 2.5, 6.0, 8.3, 14.6, RED if s * z > 0.0 else BLUE, GOLD, 0.4))
		G.chain(k, Vector3(s * 7.2, 9.4, 8.2), Vector3(s * 3.9, 10.6, 9.4), M.LEAF)       # the golden chain under the eaves
		G.chain(k, Vector3(s * 8.3, 9.6, 5.9), Vector3(s * 8.3, 9.6, -7.3), M.LEAF)
		k.mark("fire", Vector3(s * 4.9, 2.1, 10.5), [0.6, 13.0, 2.4])
		k.lathe(Vector3(s * 4.9, 0.6, 10.5), [Vector2(0.10, 0), Vector2(0.08, 1.15), Vector2(0.46, 1.45), Vector2(0.40, 1.45), Vector2(0, 1.28)], Kit.IRON, METAL, 11)
		C.idol(k, Vector3(s * 7.6, 0.6, 10.6), 3.6, 0.28, GOLD, "owl")
	C.steps(k, Vector3(0, 0, 9.5), 5.4, 1.4)
	k.mark("glow", Vector3(0, 15.4, 9.0), [11.0, 1.5])


## Thirteen domes over white walls, the highest of gold.
static func cathedral(k: Kit, _v: int) -> void:
	C.plinth(k, 21.4, 22.2, 0.5)
	C.plinth(k, 20.4, 21.2, 0.9)
	k.body = {"at": k.at, "w": 20.0, "d": 20.0, "h": 11.0, "ridge": 15.0, "base": 0.9, "paint": RED, "second": GOLD, "logs": M.LIME}
	k.inside(C.turned(Vector3(0, 0, -0.9)), func() -> void:
		const W := 14.4
		const D := 15.6
		white_body(k, W, D, 0.9, 11.6, 3, 4, {"wall": WHITE})
		for i in 3:
			M.picture(k, Vector3((i - 1) * W / 3.0, 12.45, D * 0.5 + 0.10), 2.7 if i == 1 else 2.3, [1, 0, 3][i])
		M.on_walls(k, W, D, func(q: int, long: float) -> void: M.band(k, Vector3(-long * 0.5, 10.75, 0.24), Vector3(long * 0.5, 10.75, 0.24), 0.9, Z, 0) if q != 2 else null)
		for i in 3:
			apse(k, (i - 1) * 4.7, -D * 0.5, 2.25 if i == 1 else 1.75, 9.6 if i == 1 else 8.0, WHITE)
		# the domes stand in three ranks, the small ones outside
		var big := {"wall": WHITE, "head": "cross3", "ribs": 16, "slits": 12, "size": 2.3}
		var mid := {"wall": WHITE, "head": "cross3", "ribs": 10, "size": 1.5}
		var small := {"wall": WHITE, "head": "cross3", "roof": M.LEAD, "size": 1.2, "slits": 6}
		M.block(k, 6.2, 6.2, 13.0, 15.4, WHITE, HEWN, true)
		M.dome(k, Vector3(0, 15.3, 0), 2.65, 4.6, "helm", big)
		for s: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				M.dome(k, Vector3(s * 3.75, 13.0, z * 3.95), 1.45, 3.7, "helm", mid)
				M.dome(k, Vector3(s * 6.0, 12.3, z * 6.6), 1.0, 2.5, "helm", small)
			M.dome(k, Vector3(s * 6.0, 12.9, 0), 1.0, 2.7, "helm", small)
			M.dome(k, Vector3(0, 12.9, s * 6.6), 1.0, 2.7, "helm", small)
		for q: Array in [[0.0, D * 0.5, W + 5.6, 6], [PI / 2, W * 0.5, D, 5], [-PI / 2, W * 0.5, D, 5]]:       # a walk with arches in front and along the sides
			k.inside(C.turned(Vector3.ZERO, q[0]) * C.turned(Vector3(0, 0, q[1])), func() -> void:
				var l: float = q[2] * 0.5
				M.arcade(k, -l, l, 0.9, 4.6, 2.55, q[3], WHITE, HEWN, 0.0, 0.42, 0.21)
				k.box(Vector3(0, 5.55, 2.60), Vector3(l * 2.0 + 0.2, 0.20, 0.66), M.LIME, Kit.Stuff.SLABS)
				C.lean_to(k, Vector3(-l - 0.1, 5.5, 3.0), Vector3(l + 0.1, 5.5, 3.0), Vector3(0, 1.5, -2.9), M.LEAD, METAL))
		for s: float in [-1.0, 1.0]:       # the stairs to the gallery where the prince prays
			k.inside(C.turned(Vector3(s * (W * 0.5 + 1.5), 0, D * 0.5 + 0.9)), func() -> void:
				M.round_wall(k, Vector3(0, -0.6, 0), 1.75, 12.6, WHITE, HEWN, 16)
				for y: float in [6.2, 9.0]:
					k.lathe(Vector3(0, y, 0), [Vector2(1.72, 0), Vector2(1.88, 0.06), Vector2(1.88, 0.22), Vector2(1.72, 0.28)], M.LIME, Kit.Stuff.SLABS, 16)
				for i in 3:
					k.inside(C.turned(Vector3(0, 6.9 + i * 0.75, 0), s * (0.5 + i * 0.75)) * C.turned(Vector3(0, 0, 1.72)), func() -> void: M.window(k, Vector3.ZERO, 0.26, 1.15, WHITE, 0.0, false))
				M.dome(k, Vector3(0, 11.9, 0), 1.35, 1.7, "helm", {"wall": WHITE, "head": "cross3", "size": 1.4, "slits": 6}))
		k.inside(C.turned(Vector3(0, 0, D * 0.5)), func() -> void:       # the door, with a small gable over the walk
			M.portal(k, Vector3(0, 0.9, 0), 1.8, 3.9, Color(0.30, 0.42, 0.34), M.LIME, 4, 0.0, 1)
			M.block(k, 4.3, 5.9, 5.3, 6.1, WHITE)
			M.lunette(k, 0, 6.1, 4.3, 2.98, WHITE, HEWN, 0.3)
			M.picture(k, Vector3(0, 6.95, 3.03), 1.7, 2)
			M.vault(k, 2.2, 6.1, -0.2, 3.05, M.LEAF, METAL, 1.03)
			M.crown_piece(k, Vector3(0, 8.3, 2.9), "cross3", 1.2)
			k.mark("glow", Vector3(0, 3.2, 5.6), [13.0, 2.4])))
	for s: float in [-1.0, 1.0]:
		k.mark("fire", Vector3(s * 3.0, 2.2, 10.6), [0.35, 9.0, 1.8])
		k.lathe(Vector3(s * 3.0, 0.5, 10.6), [Vector2(0.16, 0), Vector2(0.06, 0.2), Vector2(0.06, 1.3), Vector2(0.30, 1.55), Vector2(0.24, 1.55), Vector2(0, 1.45)], BRONZE, METAL, 10)
	M.steps(k, Vector3(0, 0, 10.4), 5.2, 0.9)
	k.mark("glow", Vector3(0, 13.0, 11.0), [14.0, 1.3])


const BRONZE := Color(0.62, 0.42, 0.20)


## A square tower of brick whose roof folds up between four gables. w is its width, h where the gables begin, tip the top of the roof.
static func helm_tower(k: Kit, w: float, h: float, tip: float, belts: Array, color := M.BRICK, stuff := BRICKS) -> void:
	M.block(k, w, w, -0.6, h, color, stuff)
	var top := h + w * 0.72
	for y: float in belts:
		M.course(k, w, w, y, 0.24, 0.15)
	M.on_walls(k, w, w, func(q: int, long: float) -> void:
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * (long * 0.5 - 0.24), h * 0.5, 0.06), Vector3(0.48, h, 0.24), color, stuff)
		M.gable(k, w * 0.5, h, top, 0.0, color, stuff)
		M.twin(k, Vector3(0, h - 0.5, 0.0), w * 0.24, w * 0.42)
		for y: float in belts.slice(1):
			M.blind_belt(k, -long * 0.5, long * 0.5, y - 0.95, 0.8, 0.57) if q != 2 else null
			M.twin(k, Vector3(0, y - 3.9, 0), w * 0.36, 2.3))
	for turn in 2:
		k.inside(C.turned(Vector3.ZERO, turn * PI / 2), func() -> void: C.saddle(k, w * 0.5 + 0.25, h - 0.3, top + 0.1, -w * 0.5 - 0.2, w * 0.5 + 0.2, M.COPPER, METAL, 0.0))
	C.skirt(k, w * 0.80, w * 0.80, h + w * 0.30, 0.08, 0.08, tip, M.COPPER, METAL)
	M.crown_piece(k, Vector3(0, tip - 0.3, 0), "cross", 1.0 + w * 0.15)


## Two towers, a cross of two naves and a lantern over the middle: a mountain of brick and stone.
static func minster(k: Kit, _v: int) -> void:
	k.body = {"at": k.at, "w": 17.0, "d": 30.0, "h": 12.0, "ridge": 19.0, "base": 0.6, "paint": RED, "second": BLUE, "logs": M.BRICK}
	C.plinth(k, 16.6, 22.0, 0.6)
	k.inside(C.turned(Vector3(0, 0, 3.2)), func() -> void:       # the nave and its aisles
		M.house(k, 7.8, 19.6, 12.4, 19.2, {"wall": M.BRICK, "stuff": BRICKS, "base": 0.6, "plinth": false, "hang": 0.35})
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * 3.9, 0, 0), s * PI / 2), func() -> void:       # z = 0 is the wall of the nave
				k.inside(C.turned(Vector3(0, 0, 1.9)), func() -> void: M.block(k, 19.6, 3.8, 0.0, 6.6, M.BRICK, BRICKS))
				C.lean_to(k, Vector3(-9.9, 6.5, 4.15), Vector3(9.9, 6.5, 4.15), Vector3(0, 2.6, -4.2), M.TILE, TILES)
				M.blind_belt(k, -9.8, 9.8, 11.9, 0.85, 0.65)
				for i in 6:
					var x := (i - 2.5) * 3.1
					M.window(k, Vector3(x, 9.7, 0), 0.9, 1.9)
					M.window(k, Vector3(x, 2.1, 3.8), 0.85, 2.7)
				for i in 7:
					M.buttress(k, Vector3((i - 3) * 3.1, 0, 3.8), 0.6, 0.85, 5.6, M.BRICK, BRICKS)
				k.inside(C.turned(Vector3(0, 0, 3.8)), func() -> void: M.blind_belt(k, -9.8, 9.8, 5.6, 0.8, 0.65))))
	k.inside(C.turned(Vector3(0, 0, -7.2), PI / 2), func() -> void:       # across it
		M.house(k, 7.4, 18.2, 12.4, 19.0, {"wall": M.BRICK, "stuff": BRICKS, "base": 0.6, "hang": 0.35})
		for q in 2:
			k.inside(C.turned(Vector3.ZERO, q * PI) * C.turned(Vector3(0, 0, 9.1)), func() -> void:
				for i in 3:
					M.window(k, Vector3((i - 1) * 1.9, 2.4, 0), 0.9, 3.9 if i == 1 else 3.2)
				ring_picture(k, Vector3(0, 10.1, 0.03), 3.0)
				M.blind_belt(k, -3.7, 3.7, 12.0, 0.85, 0.62)
				M.twin(k, Vector3(0, 14.2, 0), 1.3, 2.0)
				for s: float in [-1.0, 1.0]:
					M.buttress(k, Vector3(s * 3.3, 0, 0), 0.8, 0.8, 11.4, M.BRICK, BRICKS)))
	k.inside(C.turned(Vector3(0, 0, -11.4)), func() -> void:       # the choir
		M.block(k, 7.4, 3.0, -0.6, 12.0, M.BRICK, BRICKS)
		M.round_wall(k, Vector3(0, -1.0, -1.0), 3.55, 12.2, M.BRICK, BRICKS, 20)
		for y: float in [5.4, 10.9]:
			k.lathe(Vector3(0, y, -1.0), [Vector2(3.5, 0), Vector2(3.75, 0.08), Vector2(3.75, 0.28), Vector2(3.5, 0.34)], M.LIME, Kit.Stuff.SLABS, 20)
		k.lathe(Vector3(0, 11.2, -1.0), [Vector2(3.95, 0), Vector2(0.1, 3.9)], M.COPPER, METAL, 20)
		for i in 5:
			k.inside(C.turned(Vector3(0, 0, -1.0), PI + (i - 2) * 0.62) * C.turned(Vector3(0, 0, 3.53)), func() -> void:
				M.window(k, Vector3(0, 6.4, 0), 0.75, 2.9)
				M.window(k, Vector3(0, 1.8, 0), 0.6, 2.0)))
	for s: float in [-1.0, 1.0]:       # two slender towers keep the choir company
		k.inside(C.turned(Vector3(s * 4.6, 0, -11.9)), func() -> void:
			M.round_wall(k, Vector3(0, -1.0, 0), 1.25, 18.0, M.BRICK, BRICKS, 14)
			for y: float in [6.0, 11.0, 16.4]:
				k.lathe(Vector3(0, y, 0), [Vector2(1.22, 0), Vector2(1.40, 0.06), Vector2(1.40, 0.24), Vector2(1.22, 0.3)], M.LIME, Kit.Stuff.SLABS, 14)
			for i in 6:
				k.inside(C.turned(Vector3(0, 14.2, 0), TAU * i / 6.0) * C.turned(Vector3(0, 0, 1.23)), func() -> void: M.window(k, Vector3.ZERO, 0.42, 1.5))
			k.lathe(Vector3(0, 17.0, 0), [Vector2(1.55, 0), Vector2(0.06, 5.4)], M.COPPER, METAL, 14)
			M.crown_piece(k, Vector3(0, 22.2, 0), "ball", 1.0))
	k.inside(C.turned(Vector3(0, 0, -7.2)), func() -> void:       # the lantern over the crossing
		octagon(k, 3.7, 15.5, 23.6, M.BRICK, BRICKS)
		round_eight(k, 3.7, func(_i: int) -> void:
			M.twin(k, Vector3(0, 19.3, 0), 1.35, 2.5)
			M.blind_belt(k, -1.42, 1.42, 22.3, 0.8, 0.56)
			k.box(Vector3(0, 18.7, 0.05), Vector3(2.9, 0.22, 0.3), M.LIME, Kit.Stuff.SLABS))
		C.tent(k, 8, 4.1, 23.4, 33.5, M.COPPER, METAL)
		M.crown_piece(k, Vector3(0, 33.3, 0), "cock", 1.9))
	k.inside(C.turned(Vector3(0, 0, 12.9)), func() -> void:       # the front
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * 5.45, 0, 0)), func() -> void:
				C.plinth(k, 5.3, 5.3, 0.6)
				helm_tower(k, 4.9, 24.0, 36.5, [6.4, 12.4, 18.2, 23.9]))
		M.block(k, 6.2, 3.6, -0.6, 14.4, M.BRICK, BRICKS)
		k.inside(C.turned(Vector3(0, 0, 1.8)), func() -> void:
			M.portal(k, Vector3(0, 0.6, 0), 2.0, 4.6, RED, M.LIME, 4, 0.0, 0)
			ring_picture(k, Vector3(0, 9.3, 0.03), 3.9)
			M.arcade(k, -3.0, 3.0, 12.0, 2.3, 0.35, 6, M.LIME, HEWN, 0.0, 0.3, 0.10)
			k.box(Vector3(0, 11.9, 0.3), Vector3(6.1, 0.2, 0.8), M.LIME, Kit.Stuff.SLABS)
			k.box(Vector3(0, 14.4, 0.3), Vector3(6.1, 0.22, 0.9), M.LIME, Kit.Stuff.SLABS)
			M.gable(k, 3.1, 14.4, 19.6, 0.1, M.BRICK, BRICKS)
			C.disc(k, Vector3(0, 16.1, 0.16), 0.75, GOLD, 1, 0.1)
			k.mark("glow", Vector3(0, 3.6, 4.0), [14.0, 2.5]))
		C.saddle(k, 3.4, 14.2, 19.8, -2.6, 2.3, M.TILE, TILES, 0.0)
		M.steps(k, Vector3(0, 0, 2.2), 4.6, 0.6))
	k.mark("glow", Vector3(0, 9.3, 18.0), [12.0, 1.4])


## A court full of light, and behind it a hall under one great dome.
static func grandmosque(k: Kit, _v: int) -> void:
	const HALF := 11.0
	const H := 4.3
	k.body = {"at": k.at, "w": HALF * 2.0, "d": HALF * 2.0, "h": 7.0, "ridge": 12.0, "base": 0.4, "paint": BLUE, "second": GOLD, "logs": M.CHALK}
	k.box(Vector3(0, 0.0, 0), Vector3(HALF * 2.0 + 0.8, 0.5, HALF * 2.0 + 0.8), M.LIME, Kit.Stuff.SLABS)
	for side: Array in [[0.0, HALF, HALF], [PI / 2, HALF, HALF], [-PI / 2, HALF, HALF]]:       # the court
		k.inside(C.turned(Vector3.ZERO, side[0]) * C.turned(Vector3(0, 0, side[1])), func() -> void:
			M.face(k, Vector3(-HALF, -1.0, 0), Vector3(HALF, -1.0, 0), H + 1.6, M.CHALK, PLASTER)
			for i in 6:
				if side[0] != 0.0 or absf(i - 2.5) > 1.0:
					M.window(k, Vector3((i - 2.5) * 3.2, 1.7, 0), 0.62, 1.5, M.LIME, 0.28)
			M.band(k, Vector3(-HALF, 4.05, 0.02), Vector3(HALF, 4.05, 0.02), 0.55, Z, 1)
			M.merlons(k, Vector3(-HALF, H + 0.45, -0.2), Vector3(HALF, H + 0.45, -0.2), 0.26, M.LIME, HEWN, 0.92, 0.5))
	for side: Array in [[PI, 9.0], [PI / 2, 9.0], [-PI / 2, 9.0]]:
		k.inside(C.turned(Vector3(0, 0, 3.2), side[0]), func() -> void:       # arches look at the basin; the wall behind them is the court's own
			k.inside(C.turned(Vector3(0, 0, -HALF + 3.2 + 3.0 if side[0] == PI else -HALF + 3.0)), func() -> void:
				var l := 7.8 if side[0] == PI else 4.7
				M.arcade(k, -l, l, 0.25, H - 0.25, 0.0, 6 if side[0] == PI else 4, M.CHALK, PLASTER, 0.28, 0.34, 0.17)
				M.face(k, Vector3(-l, H, 0.19), Vector3(l, H, 0.19), 0.45, M.CHALK, PLASTER)
				k.quad(Vector3(-l - 3.0, H + 0.04, -2.9), Vector3(l + 3.0, H + 0.04, -2.9), Vector3(l, H + 0.04, 0.17), Vector3(-l, H + 0.04, 0.17), M.LIME, Kit.Stuff.SLABS)
				k.quad(Vector3(-l - 3.0, H, -2.9), Vector3(l + 3.0, H, -2.9), Vector3(l + 3.0, 0, -2.9), Vector3(-l - 3.0, 0, -2.9), M.CHALK * 0.85, PLASTER)
				for i in (5 if side[0] == PI else 3):
					M.cap(k, Vector3((i - (2.0 if side[0] == PI else 1.0)) * 3.2, H + 0.05, -1.5), 1.0, "bowl", M.GLAZE, TILES, 14)))
	k.inside(C.turned(Vector3(0, 0, -6.6)), func() -> void:       # the hall
		M.block(k, 21.2, 8.6, 0.2, 8.0, M.CHALK, PLASTER, true)
		M.course(k, 21.2, 8.6, 7.85, 0.28, 0.20)
		M.on_walls(k, 21.2, 8.6, func(q: int, long: float) -> void:
			var n := 6 if q % 2 == 0 else 3
			for i in n:
				var x := (i - (n - 1) * 0.5) * long / n
				if q != 0 or absf(x) > 3.7:
					M.window(k, Vector3(x, 1.2, 0), 0.9, 2.5, M.LIME, 0.28)
				M.window(k, Vector3(x, 5.2, 0), 0.6, 1.3, M.LIME, 0.28)
			M.band(k, Vector3(-long * 0.5, 7.25, 0.02), Vector3(long * 0.5, 7.25, 0.02), 0.8, Z, 1)
			M.merlons(k, Vector3(-long * 0.5, 7.95, -0.15), Vector3(long * 0.5, 7.95, -0.15), 0.26, M.LIME, HEWN, 0.92, 0.5))
		octagon(k, 4.9, 7.9, 9.8, M.CHALK, PLASTER)
		C.tent(k, 8, 5.0, 9.7, 10.6, M.GLAZE, TILES, 4.1)
		M.dome(k, Vector3(0, 10.0, 0), 4.05, 2.9, "pear", {"wall": M.CHALK, "stuff": PLASTER, "roof": M.GLAZE, "metal": TILES, "head": "crescent", "size": 2.6, "slits": 16, "point": 0.28})
		for s: float in [-1.0, 1.0]:
			M.dome(k, Vector3(s * 7.3, 8.0, 0), 2.15, 1.5, "pear", {"wall": M.CHALK, "stuff": PLASTER, "roof": M.GLAZE, "metal": TILES, "head": "crescent", "size": 1.5, "slits": 10, "point": 0.28})
		k.inside(C.turned(Vector3(0, 0, 4.3)), func() -> void:       # the great arch towards the court
			M.block(k, 7.2, 1.6, 0.0, 11.4, M.LIME, HEWN, true)
			k.inside(C.turned(Vector3(0, 0, 0.81)), func() -> void:
				M.tiled(k, Vector3(0, 5.9, 0), 6.5, 10.4, 1.3)
				k.carve(M.arch(4.4, 9.0, 0.28), 0.0, Color(0.10, 0.20, 0.30), 0.03, Kit.Stuff.PAINT)
				M.ring(k, 4.4, 9.0, 0.34, 0.26, M.LIME, 0.28)
				M.portal(k, Vector3(0, 0.25, 0.04), 1.9, 4.0, BLUE, M.LIME, 2, 0.28)
				for i in 3:
					M.window(k, Vector3((i - 1) * 1.1, 5.1, 0.04), 0.5, 1.5, M.LIME, 0.28)
				M.picture(k, Vector3(0, 7.55, 0.06), 1.35, 6)
				k.box(Vector3(0, 11.35, 0.0), Vector3(7.4, 0.30, 0.5), M.LIME, Kit.Stuff.SLABS))
			M.merlons(k, Vector3(-3.6, 11.4, 0.5), Vector3(3.6, 11.4, 0.5), 0.26, M.LIME, HEWN, 0.9, 0.5)
			k.mark("glow", Vector3(0, 3.0, 3.2), [13.0, 2.3])))
	k.inside(C.turned(Vector3(0, 0, HALF)), func() -> void:       # the gate of the court
		M.block(k, 5.0, 1.5, -1.0, 7.4, M.LIME, HEWN, true)
		k.inside(C.turned(Vector3(0, 0, 0.76)), func() -> void:
			M.tiled(k, Vector3(0, 4.0, 0), 4.4, 6.0, 1.1)
			k.carve(M.arch(2.9, 5.4, 0.28), 0.0, M.CHALK, 0.04, PLASTER)
			M.ring(k, 2.9, 5.4, 0.26, 0.2, M.LIME, 0.28)
			M.portal(k, Vector3(0, 0.2, 0.05), 1.8, 3.4, BLUE, M.LIME, 1, 0.28)
			k.box(Vector3(0, 7.3, 0.0), Vector3(5.2, 0.26, 0.4), M.LIME, Kit.Stuff.SLABS))
		M.cap(k, Vector3(0, 7.4, 0), 1.3, "pear", M.GLAZE, TILES, 16)
		M.crown_piece(k, Vector3(0, 9.3, 0), "crescent", 1.1)
		M.steps(k, Vector3(0, 0, 0.9), 3.4, 0.25)
		k.mark("glow", Vector3(0, 2.8, 2.8), [10.0, 1.9]))
	for s: float in [-1.0, 1.0]:
		k.inside(C.turned(Vector3(s * (HALF - 0.6), 0, HALF - 0.6)), func() -> void: minaret(k, 27.0, 1.15, 2))
		for i in 3:
			C.pot(k, Vector3(s * 3.3, 0.25, 1.9 + i * 1.6), 0.34, 0.5, Color(0.62, 0.36, 0.24))
			k.blob(Vector3(s * 3.3, 1.15, 1.9 + i * 1.6), Vector3(0.8, 1.1, 0.8), k.tint(Color(0.30, 0.44, 0.22), 0.1), Kit.Stuff.MOSS, 0.16, 4, 8)
	k.lathe(Vector3(0, 0.2, 3.4), [Vector2(1.75, 0), Vector2(1.75, 0.55), Vector2(1.40, 0.55), Vector2(1.40, 0.2)], M.LIME, Kit.Stuff.SLABS, 8)
	k.lathe(Vector3(0, 0.2, 3.4), [Vector2(1.45, 0.42), Vector2(0, 0.425)], M.WATER, Kit.Stuff.WATER, 12)
	k.lathe(Vector3(0, 0.2, 3.4), [Vector2(0.22, 0.2), Vector2(0.16, 0.9), Vector2(0.60, 1.05), Vector2(0.56, 1.12), Vector2(0, 1.02)], M.LIME, Kit.Stuff.SLABS, 10)
	k.mark("glow", Vector3(0, 2.4, 3.4), [10.0, 1.2])


## The great house of study: an eight-sided hall under three roofs, and a tower full of books at every corner.
static func academy(k: Kit, _v: int) -> void:
	C.plinth(k, 20.6, 20.6, 0.7)
	k.body = {"at": k.at, "w": 20.0, "d": 20.0, "h": 8.0, "ridge": 14.0, "base": 0.7, "paint": BLUE, "second": GOLD, "logs": M.BRICK}
	for q in 4:       # wings with an arcade to the outside, a reading room above
		k.inside(C.turned(Vector3.ZERO, q * PI / 2) * C.turned(Vector3(0, 0, 7.9)), func() -> void:
			if q == 0:
				return
			M.block(k, 13.0, 3.0, 0.7, 7.4, M.BRICK, BRICKS)
			k.inside(C.turned(Vector3(0, 0, 1.5)), func() -> void:
				for i in 5:
					M.window(k, Vector3((i - 2) * 2.4, 1.5, 0), 0.95, 2.0)
					M.twin(k, Vector3((i - 2) * 2.4, 4.9, 0), 1.15, 1.65)
				k.box(Vector3(0, 4.25, 0.06), Vector3(13.0, 0.22, 0.3), M.LIME, Kit.Stuff.SLABS)
				M.blind_belt(k, -6.5, 6.5, 6.75, 0.6, 0.6))
			k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void: C.saddle(k, 1.95, 7.2, 10.2, -6.6, 6.6, M.TILE, TILES, 0.0)))
	octagon(k, 6.4, 0.5, 10.4, M.BRICK, BRICKS)
	round_eight(k, 6.4, func(i: int) -> void:
		M.window(k, Vector3(0, 6.2, 0), 1.15, 3.1)
		M.blind_belt(k, -2.45, 2.45, 9.5, 0.7, 0.6)
		k.inside(C.turned(Vector3(2.45, 0, 0), PI / 8), func() -> void: M.buttress(k, Vector3.ZERO, 0.7, 0.55, 9.6, M.BRICK, BRICKS)) if i % 2 else null)
	C.tent(k, 8, 7.7, 10.2, 15.0, Kit.SHINGLE, SCALE, 4.3)
	C.drum(k, 8, 4.25, 14.2, 17.4, Kit.LOGWOOD, 0.17)
	round_eight(k, 4.4, func(i: int) -> void:
		C.window(k, Vector3(0, 15.9, 0.05), BLUE if i % 2 else GOLD, 0.85, 1.25, false)
		k.frieze(Vector3(-1.68, 17.15, 0.10), Vector3(1.68, 17.15, 0.10), 0.42, Z, BLUE, 1))
	C.tent(k, 8, 6.0, 17.1, 21.4, Kit.SHINGLE, SCALE, 2.5)
	C.drum(k, 8, 2.45, 20.8, 23.4, Kit.LOGWOOD, 0.14)
	round_eight(k, 2.55, func(_i: int) -> void:
		C.window(k, Vector3(0, 22.1, 0.05), GOLD, 0.6, 1.0, false, false)
		k.frieze(Vector3(-1.0, 23.1, 0.08), Vector3(1.0, 23.1, 0.08), 0.34, Z, BLUE, 0))
	C.tent(k, 8, 3.8, 23.1, 30.6, Kit.SHINGLE, SCALE)
	M.crown_piece(k, Vector3(0, 30.4, 0), "ball", 2.4)
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * 8.3, 0, z * 8.3)), func() -> void:
				M.block(k, 3.8, 3.8, -0.4, 11.6, M.BRICK, BRICKS)
				M.quoins(k, 3.8, 3.8, 0.7, 11.4)
				for y: float in [4.25, 7.9, 11.5]:
					M.course(k, 3.8, 3.8, y, 0.24, 0.14)
				M.on_walls(k, 3.8, 3.8, func(_q: int, _long: float) -> void:
					M.window(k, Vector3(0, 1.6, 0), 0.6, 1.7)
					M.window(k, Vector3(0, 5.2, 0), 0.6, 1.8)
					M.twin(k, Vector3(0, 8.9, 0), 1.3, 1.9))
				C.skirt(k, 5.0, 5.0, 11.4, 2.6, 2.6, 14.0, Kit.SHINGLE, SCALE)
				C.walls(k, 2.3, 2.3, 1.3, 13.7, Kit.LOGWOOD, 0.13)
				F.round_about(k, 1.3, func() -> void: C.window(k, Vector3(0, 14.5, 0), BLUE, 0.6, 0.6, false, false))
				C.skirt(k, 3.6, 3.6, 14.9, 0.08, 0.08, 19.4, Kit.SHINGLE, SCALE)
				M.crown_piece(k, Vector3(0, 19.3, 0), "ball", 1.3))
	k.inside(C.turned(Vector3(0, 0, 7.4)), func() -> void:       # the door stands open to whoever wants to learn
		M.block(k, 7.4, 3.0, -0.4, 6.2, M.BRICK, BRICKS)
		M.arcade(k, -4.6, 4.6, 0.7, 5.4, 3.0, 3, M.LIME, HEWN, 0.0, 0.5, 0.26)
		k.box(Vector3(0, 6.2, 2.4), Vector3(9.8, 0.26, 2.0), M.LIME, Kit.Stuff.SLABS)
		M.gable(k, 4.9, 6.3, 10.8, 3.22, M.LIME, HEWN)
		M.picture(k, Vector3(0, 7.9, 3.27), 2.7, 5)
		for s: float in [-1.0, 1.0]:
			k.inside(Transform3D(Basis(X, PI / 2 - 0.25), Vector3(s * 2.55, 7.25, 3.3)), func() -> void: S.open_book(k, Vector3.ZERO, 0.52))
		C.saddle(k, 5.2, 6.1, 11.1, -2.6, 3.6, Kit.SHINGLE, SCALE, 0.0)
		k.inside(C.turned(Vector3(0, 0, 1.5)), func() -> void:
			M.portal(k, Vector3(0, 0.7, 0), 1.9, 4.0, BLUE, M.LIME, 3)
			for s: float in [-1.0, 1.0]:
				M.window(k, Vector3(s * 2.65, 1.7, 0), 0.7, 2.3))
		M.steps(k, Vector3(0, 0, 3.3), 6.4, 0.7)
		k.mark("glow", Vector3(0, 3.3, 5.4), [14.0, 2.4]))
	k.mark("glow", Vector3(0, 16.0, 8.0), [12.0, 1.4])
	for s: float in [-1.0, 1.0]:
		k.mark("fire", Vector3(s * 5.6, 2.3, 10.2), [0.32, 8.0, 1.7])
		k.lathe(Vector3(s * 5.6, 0.7, 10.2), [Vector2(0.20, 0), Vector2(0.07, 0.2), Vector2(0.07, 1.2), Vector2(0.28, 1.45), Vector2(0.22, 1.45), Vector2(0, 1.35)], BRONZE, METAL, 10)


## Roofs of gold over white stone: whoever comes up the river sees it before he sees the town.
static func goldpalace(k: Kit, _v: int) -> void:
	C.plinth(k, 24.6, 23.6, 0.6)
	k.body = {"at": k.at, "w": 23.0, "d": 20.0, "h": 9.0, "ridge": 16.0, "base": 0.6, "paint": RED, "second": GOLD, "logs": M.LIME}
	k.inside(C.turned(Vector3(0, 0, -1.2)), func() -> void:
		M.block(k, 23.0, 17.0, 0.6, 5.4, M.LIME, HEWN, true)       # the house of stone below
		M.course(k, 23.0, 17.0, 5.3, 0.26, 0.20)
		M.on_walls(k, 23.0, 17.0, func(q: int, long: float) -> void:
			var n := 8 if q % 2 == 0 else 6
			for i in n:
				var x := (i - (n - 1) * 0.5) * long / n
				if q != 0 or absf(x) > 3.6:
					M.window(k, Vector3(x, 1.7, 0), 0.8, 2.0)
			M.blind_belt(k, -long * 0.5, long * 0.5, 4.3, 0.75, 0.62)
			M.merlons(k, Vector3(-long * 0.5, 5.35, -0.3), Vector3(long * 0.5, 5.35, -0.3), 0.24, WHITE, HEWN, 0.9, 0.42) if q > 0 else null)
		k.inside(C.turned(Vector3(0, 5.4, -1.6)), func() -> void:       # the golden hall
			M.block(k, 11.0, 11.4, 0.0, 7.6, WHITE, PLASTER)
			M.on_walls(k, 11.0, 11.4, func(q: int, long: float) -> void:
				for i in 4:
					var x := (i - 1.5) * long * 0.245
					M.twin(k, Vector3(x, 1.2, 0), 1.35, 2.2, M.LIME)
					M.window(k, Vector3(x, 5.0, 0), 0.62, 1.3)
				M.band(k, Vector3(-long * 0.5, 4.15, 0.02), Vector3(long * 0.5, 4.15, 0.02), 0.85, Z, 0)
				M.band(k, Vector3(-long * 0.5, 7.05, 0.02), Vector3(long * 0.5, 7.05, 0.02), 0.75, Z, 1)
				k.box(Vector3(0, 7.55, 0.1), Vector3(long + 0.5, 0.24, 0.5), M.LEAF, METAL))
			M.keel(k, 4.55, 7.5, -6.3, 6.5, M.LEAF, METAL, RED, 2, GOLD)
			k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void: M.keel(k, 3.5, 7.5, -6.2, 6.2, M.LEAF, METAL, BLUE, 1, GOLD))
			octagon(k, 1.9, 13.4, 16.6, WHITE, PLASTER)
			round_eight(k, 1.9, func(_i: int) -> void: M.window(k, Vector3(0, 14.9, 0), 0.5, 1.1))
			M.cap(k, Vector3(0, 16.5, 0), 1.9, "onion", M.LEAF, METAL, 20, 1.0, 12)
			C.finial(k, Vector3(0, 20.5, 0), "deer", 1.7, GOLD)
			for s: float in [-1.0, 1.0]:
				k.mark("glow", Vector3(s * 3.0, 3.0, 7.6), [11.0, 1.7]))
		k.inside(C.turned(Vector3(-8.1, 0, 3.1)), func() -> void:       # a tower under a tent of gold
			M.round_wall(k, Vector3(0, -0.6, 0), 3.05, 1.6, M.GREY, Kit.Stuff.WALL, 20)
			octagon(k, 3.0, 0.0, 15.0)
			round_eight(k, 3.0, func(i: int) -> void:
				for y: float in [6.6, 10.6]:
					M.window(k, Vector3(0, y, 0), 0.66, 1.7)
				k.plate(Vector3(0, 9.55, 0.03), X * 2.2, Y * 0.75, Color.WHITE, Kit.Stuff.FRESCO, Rect2(0.25 * (i % 4), 0.5015, 0.25, 0.122))
				M.blind_belt(k, -1.14, 1.14, 13.6, 1.0, 0.55)
				k.box(Vector3(0, 15.0, 0.1), Vector3(2.6, 0.3, 0.6), M.LEAF, METAL))
			C.tent(k, 8, 3.7, 14.9, 26.0, M.LEAF, METAL, 0.45)
			M.dome(k, Vector3(0, 25.6, 0), 0.52, 1.0, "onion", {"wall": WHITE, "slits": 4, "head": "cock", "size": 1.6}))
		k.inside(C.turned(Vector3(8.3, 0, 2.9)), func() -> void:       # and one under an onion
			M.block(k, 5.2, 5.2, -0.4, 14.4)
			M.quoins(k, 5.2, 5.2, 0.6, 14.2, Color(0.96, 0.92, 0.82))
			for y: float in [5.3, 9.8, 14.3]:
				M.course(k, 5.2, 5.2, y, 0.26, 0.2)
			M.on_walls(k, 5.2, 5.2, func(q: int, _long: float) -> void:
				for s: float in [-1.0, 1.0]:
					M.window(k, Vector3(s * 1.2, 6.6, 0), 0.7, 1.9)
					M.window(k, Vector3(s * 1.2, 11.0, 0), 0.7, 1.9)
				M.picture(k, Vector3(0, 7.7, 0.04), 1.6, q)
				M.lunette(k, 0, 14.3, 5.0, 0.1, M.LIME, HEWN, 0.3)
				M.picture(k, Vector3(0, 15.45, 0.14), 1.5, 6))
			for q in 2:
				k.inside(C.turned(Vector3.ZERO, q * PI / 2), func() -> void: M.vault(k, 2.55, 14.3, -2.75, 2.75, M.LEAF, METAL, 1.03))
			M.dome(k, Vector3(0, 15.9, 0), 1.75, 2.6, "onion", {"ribs": 16, "head": "crane", "size": 1.5}))
		for s: float in [-1.0, 1.0]:       # the rooms of the family at the back
			k.inside(C.turned(Vector3(s * 8.4, 5.4, -5.0)), func() -> void:
				C.hut(k, 5.4, 6.2, 3.2, 8.4, {"paint": RED if s > 0.0 else BLUE, "second": GOLD, "base": 0.0, "plinth": false, "head": "crane", "size": 1.2, "strip": 2, "medal": 0, "shade": M.LEAF, "roof": METAL, "comb": false})
				for side: float in [-1.0, 1.0]:
					k.inside(C.turned(Vector3(side * 2.87, 0, 0), side * PI / 2), func() -> void:
						for x: float in [-1.7, 0.0, 1.7]:
							C.window(k, Vector3(x, 1.8, 0), GOLD if x == 0.0 else BLUE, 0.6, 0.95, false))
				M.stack(k, Vector3(s * 0.9, 6.0, -1.4), 2.9, 0.6))
		k.inside(C.turned(Vector3(0, 0, 8.5)), func() -> void:       # the great stair: broad steps, and a tent of gold where the guests are met
			k.box(Vector3(0, 1.5, 1.2), Vector3(6.6, 3.0, 2.4), M.LIME, HEWN)
			k.box(Vector3(0, 4.15, 0.9), Vector3(6.6, 2.4, 1.8), M.LIME, HEWN)
			for s: float in [-1.0, 1.0]:
				k.inside(C.turned(Vector3(s * 3.3, 0, 1.25), s * PI / 2), func() -> void:       # two flights, one from each side
					M.steps(k, Vector3(0, 0, 0), 2.2, 3.0, WHITE * 0.92))
				M.column(k, Vector3(s * 2.9, 5.4, 1.5), 3.1, 0.20, WHITE)
				M.column(k, Vector3(s * 2.9, 5.4, -0.3), 3.1, 0.20, WHITE)
				k.inside(C.turned(Vector3(s * 3.05, 5.4, 0.6), s * PI / 2), func() -> void: k.frieze(Vector3(-1.1, 0.42, 0), Vector3(1.1, 0.42, 0), 0.66, Z, RED, 1))
			M.arcade(k, -3.3, 3.3, 3.0, 2.3, 2.15, 3, WHITE, HEWN, 0.0, 0.3, 0.13)
			k.frieze(Vector3(-3.1, 5.82, 1.82), Vector3(3.1, 5.82, 1.82), 0.66, Z, RED, 1)
			k.box(Vector3(0, 8.55, 0.6), Vector3(6.5, 0.34, 2.5), M.LEAF, METAL)
			k.inside(C.turned(Vector3(0, 0, 0.6)), func() -> void:
				C.skirt(k, 7.3, 3.3, 8.6, 1.2, 0.8, 11.0, M.LEAF, METAL)
				C.skirt(k, 1.2, 0.8, 11.0, 0.08, 0.08, 13.6, M.LEAF, METAL)
				C.finial(k, Vector3(0, 13.5, 0), "cock", 1.1, GOLD))
			M.portal(k, Vector3(0, 0.6, 2.42), 1.5, 2.1, RED, WHITE, 1, 0.0)
			k.mark("glow", Vector3(0, 6.8, 2.6), [13.0, 2.4])
			k.mark("glow", Vector3(0, 2.2, 5.0), [10.0, 1.8])))
	for s: float in [-1.0, 1.0]:
		k.mark("fire", Vector3(s * 7.0, 2.4, 10.6), [0.5, 12.0, 2.2])
		k.lathe(Vector3(s * 7.0, 0.6, 10.6), [Vector2(0.24, 0), Vector2(0.09, 0.22), Vector2(0.09, 1.35), Vector2(0.42, 1.65), Vector2(0.36, 1.65), Vector2(0, 1.5)], M.LEAF, METAL, 12)
		k.inside(C.turned(Vector3(s * 4.9, 0.6, 11.0), -s * 0.2), func() -> void: F.lion(k, 0))
	k.mark("door", Vector3(0, 0, 12.0))


## Where the town holds out when all else is lost: a keep, four towers, a wall and a well that never runs dry.
static func citadel(k: Kit, _v: int) -> void:
	const AT := 9.0
	k.body = {"at": k.at, "w": 21.0, "d": 21.0, "h": 8.0, "ridge": 14.0, "base": 0.0, "paint": RED, "second": BLUE, "logs": M.LIME}
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(sx * AT, 0, sz * AT), atan2(sx, sz)), func() -> void: S.stonetower(k, 1))
	for q in 4:
		k.inside(C.turned(Vector3.ZERO, q * PI / 2) * C.turned(Vector3(0, 0, AT)), func() -> void:
			for part: Array in ([[-6.9, -3.9], [3.9, 6.9]] if q == 0 else [[-6.9, 6.9]]):
				var l: float = part[1] - part[0]
				k.inside(C.turned(Vector3((part[0] + part[1]) * 0.5, 0, 0)), func() -> void:
					M.block(k, l, 1.7, -1.3, 6.2, M.LIME, HEWN)
					k.box(Vector3(0, 6.25, 0), Vector3(l, 0.16, 2.1), M.GREY, Kit.Stuff.SLABS)
					M.merlons(k, Vector3(-l * 0.5, 6.3, 0.75), Vector3(l * 0.5, 6.3, 0.75), 0.36)
					if q > 0:
						for i in 3:
							M.window(k, Vector3((i - 1) * 4.4, 2.6, 0.86), 0.2, 1.1, M.LIME, 0.0, false)
							M.buttress(k, Vector3((i - 1) * 4.4 + 2.2, -0.6, 0.85), 0.9, 0.7, 5.2) if i < 2 else null
					for i in (1 if q == 0 else 3):
						k.mark("top", Vector3((i - (0.0 if q == 0 else 1.0)) * 3.6, 6.35, 0.35))))
	k.inside(C.turned(Vector3(0, 0, AT)), func() -> void: S.stonegate(k, 0))
	k.inside(C.turned(Vector3(-2.3, 0, -2.6)), func() -> void:       # the keep
		M.block(k, 9.0, 9.0, -1.0, 2.2, M.GREY, Kit.Stuff.WALL)
		M.course(k, 9.0, 9.0, 2.2, 0.3, 0.1)
		M.block(k, 8.4, 8.4, 2.2, 18.6)
		for y: float in [7.4, 12.6]:
			M.course(k, 8.4, 8.4, y, 0.26, 0.16)
		M.on_walls(k, 8.4, 8.4, func(q: int, _long: float) -> void:
			for i in 3:
				M.twin(k, Vector3((i - 1) * 2.5, 14.0, 0), 1.25, 2.1)
				M.window(k, Vector3((i - 1) * 2.5, 9.0, 0), 0.5, 1.7)
				if q > 0 or i != 1:
					M.window(k, Vector3((i - 1) * 2.5, 4.0, 0), 0.26, 1.4, M.LIME, 0.0, false)
			for s: float in [-1.0, 1.0]:
				M.buttress(k, Vector3(s * 3.6, 2.2, 0), 1.1, 0.6, 12.0)
			for i in 11:       # the walk on top stands out on corbels
				k.box(Vector3((i - 5) * 0.84, 18.0, 0.28), Vector3(0.30, 0.75, 0.62), M.LIME * 0.95, Kit.Stuff.SLABS)
			k.box(Vector3(0, 18.5, 0.25), Vector3(9.5, 0.3, 0.9), M.LIME, Kit.Stuff.SLABS)
			M.merlons(k, Vector3(-4.7, 18.65, 0.5), Vector3(4.7, 18.65, 0.5), 0.36)
			k.mark("top", Vector3(0, 18.75, 0.1))
			if q == 0:
				G.flag(k, Vector3(-1.25, 12.2, 0.35), 1.1, 5.0, RED)
				G.flag(k, Vector3(1.25, 12.2, 0.35), 1.1, 5.0, BLUE))
		k.quad(Vector3(-4.7, 18.62, -4.7), Vector3(4.7, 18.62, -4.7), Vector3(4.7, 18.62, 4.7), Vector3(-4.7, 18.62, 4.7), M.GREY, Kit.Stuff.SLABS)
		M.block(k, 6.4, 6.4, 18.6, 20.9, M.LIME, HEWN)
		C.skirt(k, 7.6, 7.6, 20.6, 0.1, 0.1, 29.0, M.TILE, TILES)
		C.spear(k, Vector3(0, 28.9, 0), 2.0, GOLD)
		for s: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:       # small round towers hang from its corners
				k.inside(C.turned(Vector3(s * 4.3, 0, z * 4.3)), func() -> void:
					k.lathe(Vector3(0, 14.9, 0), [Vector2(0.1, 0), Vector2(1.15, 1.6), Vector2(1.15, 1.8)], M.LIME, Kit.Stuff.SLABS, 14)
					M.round_wall(k, Vector3(0, 16.6, 0), 1.12, 4.0, M.LIME, HEWN, 14)
					C.tent(k, 8, 1.55, 20.4, 24.6, M.TILE, TILES)
					C.spear(k, Vector3(0, 24.5, 0), 0.9, GOLD))
		C.door(k, Vector3(0, 2.3, 4.24), BLUE, 1.3, 2.4, RED)
		k.inside(C.turned(Vector3(0, 0, 4.3)), func() -> void: C.steps(k, Vector3.ZERO, 2.0, 2.3))
		k.mark("glow", Vector3(0, 4.4, 6.2), [12.0, 2.2])
		k.mark("glow", Vector3(0, 15.4, 6.6), [12.0, 1.5]))
	k.inside(C.turned(Vector3(5.5, 0, -2.9)), func() -> void:       # the hall of the guard
		M.house(k, 5.0, 8.6, 5.0, 11.2, {"wall": M.LIME, "stuff": HEWN, "base": 0.4, "paint": BLUE, "second": GOLD})
		M.rows(k, 5.0, 8.6, 0.4, 2.5, 2, {"every": 1.9, "h": 1.1, "skip": [1, 2]})
		M.portal(k, Vector3(0, 0.4, 4.3), 1.2, 2.2, BLUE, M.LIME, 2)
		P.painted(k, 1.6, 6.3, 10.0, 4.14, RED, GOLD, 2)
		M.stack(k, Vector3(1.0, 8.0, -1.6), 3.8)
		k.mark("glow", Vector3(0, 2.6, 6.2), [9.0, 1.7]))
	k.inside(C.turned(Vector3(3.6, 0, 4.3)), func() -> void: V.well(k, 0))
	k.mark("fire", Vector3(-4.6, 1.5, 4.6), [0.5, 11.0, 2.0])
	k.lathe(Vector3(-4.6, 0, 4.6), [Vector2(0.10, 0), Vector2(0.08, 1.1), Vector2(0.42, 1.38), Vector2(0.36, 1.38), Vector2(0, 1.24)], Kit.IRON, METAL, 11)


## A hoop of bronze round at; turned says how it lies, the hoop runs round its y axis.
static func hoop(k: Kit, at: Vector3, r: float, lie: Basis, thick := 0.05, color := BRONZE, part := TAU) -> void:
	var n := 10 if k.far else 28
	k._part += 1
	for i in n:
		var a := part * i / n
		var b := part * (i + 1) / n
		k.beam(at + lie * Vector3(cos(a), 0, sin(a)) * r, at + lie * Vector3(cos(b), 0, sin(b)) * r, thick, color, 6, METAL, -1.0, false)


## The heavens in rings of bronze on a terrace, and a room whose roof opens to the stars.
static func observatory(k: Kit, _v: int) -> void:
	k.body = {"at": k.at, "w": 10.0, "d": 10.0, "h": 9.0, "ridge": 13.0, "base": 0.5, "paint": BLUE, "second": GOLD, "logs": M.BRICK}
	k.lathe(Vector3.ZERO, [Vector2(7.5, -0.6), Vector2(7.4, 0.5), Vector2(0, 0.5)], M.GREY, Kit.Stuff.SLABS, 28)
	M.round_wall(k, Vector3(0, 0.4, 0), 5.2, 9.1, M.BRICK, BRICKS, 28, 5.0)
	for y: float in [3.9, 8.9]:
		k.lathe(Vector3(0, y, 0), [Vector2(5.05, 0), Vector2(5.34, 0.08), Vector2(5.34, 0.34), Vector2(5.05, 0.42)], M.LIME, Kit.Stuff.SLABS, 28)
	k.lathe(Vector3(0, 9.3, 0), [Vector2(5.1, 0), Vector2(5.55, 0.24), Vector2(5.55, 0.46), Vector2(0, 0.48)], M.LIME, Kit.Stuff.SLABS, 28)
	for i in 12:
		k.inside(C.turned(Vector3.ZERO, TAU * i / 12.0) * C.turned(Vector3(0, 0, 5.10)), func() -> void:
			if i != 0:
				M.window(k, Vector3(0, 1.3, 0.02), 0.62, 1.6, M.LIME, 0.28)
			k.inside(C.turned(Vector3(0, 4.7, -0.08)), func() -> void:
				k.carve(M.arch(1.5, 3.5, 0.28), 0.0, M.GLAZE, 0.10, TILES)
				M.ring(k, 1.5, 3.5, 0.20, 0.22, M.LIME, 0.28)
				M.window(k, Vector3(0, 0.7, 0.10), 0.5, 1.5, M.LIME, 0.28))
			k.inside(C.turned(Vector3(1.34, 0, -0.16), PI / 12), func() -> void: k.box(Vector3(0, 4.7, 0.05), Vector3(0.42, 8.5, 0.36), M.BRICK, BRICKS)))
	for i in 24:       # a balustrade
		k.inside(C.turned(Vector3(0, 9.75, 0), TAU * i / 24.0), func() -> void:
			k.box(Vector3(0, 0.82, 5.36), Vector3(1.42, 0.14, 0.26), M.LIME, Kit.Stuff.SLABS)
			if not k.far:
				for x: float in [-0.35, 0.35]:
					k.lathe(Vector3(x, 0, 5.36), [Vector2(0.10, 0), Vector2(0.06, 0.12), Vector2(0.12, 0.36), Vector2(0.06, 0.62), Vector2(0.10, 0.78)], M.LIME, Kit.Stuff.SLABS, 6))
	k.inside(C.turned(Vector3(0, 9.75, -2.0)), func() -> void:       # the round room
		M.dome(k, Vector3.ZERO, 2.5, 3.4, "bowl", {"wall": WHITE, "stuff": PLASTER, "roof": M.COPPER, "slits": 10, "point": 0.28, "ribs": 18, "head": "ball", "size": 1.3, "tall": 1.1})
		M.portal(k, Vector3(0, 0, 2.45), 1.0, 2.2, BLUE, M.LIME, 1, 0.28)
		k.inside(C.turned(Vector3(0, 3.4, 0), 0.5), func() -> void:       # the slit one looks through
			var o: Array = M.SHAPES.bowl
			for j in range(1, 6):
				var a := Vector3(0, o[j * 2 + 1] * 1.1, o[j * 2]) * 2.575
				var b := Vector3(0, o[j * 2 + 3] * 1.1, o[j * 2 + 2]) * 2.575
				var out := (b - a).normalized().cross(X) * -0.045
				k.quad(a - X * 0.38 + out, b - X * 0.38 + out, b + X * 0.38 + out, a + X * 0.38 + out, Color(0.85, 0.62, 0.32), Kit.Stuff.GLASS) if out.z < 0.0 else k.quad(b - X * 0.38 + out, b + X * 0.38 + out, a + X * 0.38 + out, a - X * 0.38 + out, Color(0.85, 0.62, 0.32), Kit.Stuff.GLASS)
				for s: float in [-1.0, 1.0]:
					k.beam(a + X * 0.42 * s, b + X * 0.42 * s, 0.06, M.LEAF, 5, METAL)))
	k.inside(C.turned(Vector3(-2.3, 9.75, 2.2)), func() -> void:       # the rings of the sky
		k.lathe(Vector3.ZERO, [Vector2(0.75, 0), Vector2(0.75, 0.16), Vector2(0.24, 0.30), Vector2(0.16, 1.0), Vector2(0.30, 1.12), Vector2(0, 1.14)], M.LIME, Kit.Stuff.SLABS, 12)
		var c := Vector3(0, 2.75, 0)
		hoop(k, c, 1.62, Basis(X, PI / 2), 0.075)
		hoop(k, c, 1.58, Basis(Z, PI / 2), 0.055)
		for d: float in [-0.62, 0.0, 0.62]:
			hoop(k, c + Basis(X, 0.6) * Vector3(0, d, 0), sqrt(1.52 * 1.52 - d * d), Basis(X, 0.6), 0.045 if d != 0.0 else 0.065, M.LEAF if d == 0.0 else BRONZE)
		hoop(k, c, 1.50, Basis(X, 0.6) * Basis(Z, 0.41), 0.075, M.LEAF)
		k.beam(c - Basis(X, 0.6) * Y * 1.75, c + Basis(X, 0.6) * Y * 1.75, 0.035, BRONZE, 6, METAL)
		k.blob(c, Vector3.ONE * 0.42, Color(0.20, 0.34, 0.52), Kit.Stuff.PAINT, 0.0, 7, 12))
	k.inside(C.turned(Vector3(2.6, 9.75, 2.0), 0.5), func() -> void:       # a quarter of a circle to measure how high a star stands
		k.box(Vector3(0, 0.12, 0), Vector3(2.6, 0.22, 0.9), M.LIME, Kit.Stuff.SLABS)
		k.beam(Vector3(-1.1, 0.2, 0), Vector3(-1.1, 2.75, 0), 0.09, Kit.DARK, 7)
		k.inside(C.turned(Vector3(-1.1, 0.35, 0)), func() -> void:
			hoop(k, Vector3.ZERO, 2.25, Basis(X, -PI / 2), 0.075, M.LEAF, PI / 2)
			hoop(k, Vector3.ZERO, 1.95, Basis(X, -PI / 2), 0.04, BRONZE, PI / 2)
			k.beam(Vector3.ZERO, Vector3(2.25, 0, 0), 0.07, Kit.DARK, 6)
			k.beam(Vector3(0, 0, 0.12), Vector3(1.55, 1.70, 0.12), 0.05, M.LEAF, 6, METAL)))
	for i in 7:       # stones that mark where the sun comes up
		var a := -0.9 + i * 0.3
		k.box(Vector3(sin(a + PI) * 6.7, 1.15, cos(a + PI) * 6.7), Vector3(0.62, 1.5, 0.36), k.tint(M.GREY), Kit.Stuff.ROCK, Basis(Y, a))
	M.portal(k, Vector3(0, 0.5, 5.18), 1.4, 2.7, BLUE, M.LIME, 3, 0.28)
	M.steps(k, Vector3(0, 0, 7.0), 3.0, 0.5)
	k.mark("glow", Vector3(0, 2.8, 7.4), [10.0, 1.9])
	k.mark("glow", Vector3(-0.2, 12.0, 2.6), [9.0, 1.5])
	for s: float in [-1.0, 1.0]:
		k.mark("fire", Vector3(s * 2.3, 2.1, 6.6), [0.3, 8.0, 1.6])
		k.lathe(Vector3(s * 2.3, 0.5, 6.6), [Vector2(0.18, 0), Vector2(0.06, 0.2), Vector2(0.06, 1.2), Vector2(0.28, 1.45), Vector2(0.22, 1.45), Vector2(0, 1.35)], BRONZE, METAL, 10)


## Quays of squared stone that no ice pushes away, a light for those who come late and room for a fleet.
static func stoneharbour(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, 1.2)), func() -> void:
		M.block(k, 23.2, 15.0, -4.4, -0.02, M.GREY, Kit.Stuff.ASHLAR, true))
	k.inside(C.turned(Vector3(0, 0, -6.15)), func() -> void: k.box(Vector3(0, 0.02, 0), Vector3(23.4, 0.20, 0.7), M.LIME, Kit.Stuff.SLABS))
	for s: float in [-1.0, 1.0]:       # two arms of stone hold the current off
		k.inside(C.turned(Vector3(s * 9.7, 0, -7.6)), func() -> void:
			M.block(k, 3.8, 3.0, -4.4, 0.0, M.GREY, Kit.Stuff.ASHLAR, true)
			M.round_wall(k, Vector3(0, -4.4, -1.5), 1.9, 4.4, M.GREY, Kit.Stuff.ASHLAR, 16, -1.0, TAU, true))
		for i in 2:       # bollards
			k.lathe(Vector3(s * (2.2 + i * 3.4), 0, -5.7), [Vector2(0.24, 0), Vector2(0.17, 0.45), Vector2(0.27, 0.62), Vector2(0.20, 0.74), Vector2(0, 0.78)], Kit.IRON, METAL, 10)
	k.inside(C.turned(Vector3(0, 0, -6.2), PI), func() -> void:       # steps down to the water
		for i in 9:
			k.box(Vector3(0, -0.25 * i - 1.4, i * 0.34 + 0.17), Vector3(2.6, 2.6, 0.36), k.tint(M.LIME, 0.05), Kit.Stuff.SLABS))
	k.inside(C.turned(Vector3(-9.7, 0, -8.2)), func() -> void:       # the light
		M.round_wall(k, Vector3(0, -0.2, 0), 1.65, 1.6, M.GREY, Kit.Stuff.WALL, 16, 1.55)
		M.round_wall(k, Vector3(0, 1.3, 0), 1.45, 9.4, WHITE, HEWN, 16, 1.10)
		for y: float in [4.2, 7.4]:
			k.lathe(Vector3(0, y, 0), [Vector2(1.25, 0), Vector2(1.46, 0.06), Vector2(1.46, 0.5), Vector2(1.2, 0.56)], RED, Kit.Stuff.PAINT, 16)
		k.lathe(Vector3(0, 10.5, 0), [Vector2(1.08, 0), Vector2(1.65, 0.45), Vector2(1.65, 0.62), Vector2(0, 0.63)], M.LIME, Kit.Stuff.SLABS, 16)
		for i in 6:
			var a := TAU * i / 6.0
			M.column(k, Vector3(cos(a) * 1.25, 11.1, sin(a) * 1.25), 1.9, 0.11, M.LIME)
		k.lathe(Vector3(0, 11.1, 0), [Vector2(0.5, 0), Vector2(0.62, 0.45), Vector2(0.5, 0.45), Vector2(0, 0.35)], Kit.IRON, METAL, 10)
		k.mark("fire", Vector3(0, 11.6, 0), [0.75, 26.0, 3.2])
		M.cap(k, Vector3(0, 13.0, 0), 1.55, "bowl", M.COPPER, METAL, 16)
		M.crown_piece(k, Vector3(0, 14.5, 0), "crane", 1.0)
		M.portal(k, Vector3(0, 0.0, 1.55), 0.8, 1.8, BLUE, M.LIME, 1)
		M.window(k, Vector3(0, 5.6, 1.28), 0.3, 0.9))
	k.inside(C.turned(Vector3(-5.6, 0, 3.6)), func() -> void:       # the storehouse
		M.house(k, 9.4, 7.8, 7.6, 14.2, {"wall": M.BRICK, "stuff": BRICKS, "gable": "steps", "base": 0.3, "paint": RED, "second": GOLD})
		for y: float in [3.0, 5.5, 7.9]:
			M.course(k, 9.4, 7.8, y, 0.22, 0.11)
		M.rows(k, 9.4, 7.8, 0.3, 2.55, 3, {"kind": "twin", "every": 2.3, "h": 1.15})
		for q in 2:
			k.inside(C.turned(Vector3.ZERO, q * PI) * C.turned(Vector3(0, 0, 3.9)), func() -> void:
				M.portal(k, Vector3(0, 0.3, 0), 2.0, 2.5, BLUE, M.LIME, 2)
				for i in 2:
					C.door(k, Vector3(0, 8.3 + i * 2.5, 0.06), BLUE, 1.2, 1.5, RED)
				k.beam(Vector3(0, 13.0, -0.4), Vector3(0, 13.0, 1.9), 0.13, Kit.DARK, 7)
				k.beam(Vector3(0, 12.9, 1.7), Vector3(0, 4.0, 1.7), 0.022, S.ROPE, 4, Kit.Stuff.WICKER, -1.0, false)
				k.box(Vector3(0, 3.6, 1.7), Vector3(0.95, 0.8, 0.8), Color(0.72, 0.62, 0.46), Kit.Stuff.CLOTH)
				k.mark("glow", Vector3(0, 2.6, 2.2), [11.0, 1.8])))
	k.inside(C.turned(Vector3(6.1, 0, 4.7)), func() -> void:       # and a hall with open arches for what does not stay
		M.arcade(k, -4.3, 4.3, 0.0, 3.9, 2.6, 4, M.BRICK, BRICKS, 0.0, 0.44, 0.2)
		k.inside(C.turned(Vector3.ZERO, PI), func() -> void: M.arcade(k, -4.3, 4.3, 0.0, 3.9, 2.6, 4, M.BRICK, BRICKS, 0.0, 0.44, 0.2))
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * 4.3, 0, 0), s * PI / 2), func() -> void:
				k.box(Vector3(0, 1.9, -0.22), Vector3(5.6, 4.0, 0.44), M.BRICK, BRICKS)
				M.gable(k, 2.85, 3.9, 7.3, 0.0, M.BRICK, BRICKS, "steps"))
		k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void: C.saddle(k, 3.2, 3.6, 7.5, -4.1, 4.1, M.TILE, TILES, 0.0))
		for i in 4:
			C.barrel(k, Vector3(-3.0 + (i % 2) * 0.75, 0, -0.5 + i / 2 * 0.8), 0.34, 0.9)
			V.crate(k, Vector3(0.4 + (i % 2) * 0.95, i / 2 * 0.72, 0.2), 0.78, 0.1 * i)
			C.sack(k, Vector3(2.7 + (i % 2) * 0.55, 0, -0.4 + i / 2 * 0.7), 0.6))
	k.inside(C.turned(Vector3(3.2, 0, -3.2), PI - 0.25), func() -> void: S.crane(k, 6.2, 4.4))
	k.inside(C.turned(Vector3(9.5, 0, -2.0)), func() -> void: V.cart(k, Vector3.ZERO, 0.6))
	S.blocks(k, Vector3(-2.2, 0, -3.4), 6, M.LIME, 0.3)
	for i in 4:
		V.crate(k, Vector3(-7.4 + (i % 2) * 0.95, i / 2 * 0.76, -2.7), 0.8, 0.12 * i)
	V.boat(k, Vector3(5.0, -1.45, -7.9), 4.6, 1.3, PI / 2 + 0.06)
	V.boat(k, Vector3(-5.4, -1.45, -7.8), 4.0, 1.2, PI / 2 - 0.08)
	k.mark("work", Vector3(0.6, 0, -3.0))
