class_name StonePlans extends RefCounted
## Plans of the fourth age: houses of brick and limestone, the workshops that serve them, walls no ram brings down in a hurry.

const C := preload("res://src/world/carpenter.gd")
const M := preload("res://src/world/mason.gd")
const V := preload("res://src/world/village_plans.gd")
const F := preload("res://src/world/fort_plans.gd")
const P := preload("res://src/world/prince_plans.gd")
const RED := Kit.OXBLOOD
const BLUE := Kit.TURQUOISE
const GOLD := Kit.GOLD
const CREAM := Color(0.86, 0.80, 0.68)
const PURPLE := Color(0.36, 0.10, 0.30)
const ROPE := Color(0.66, 0.56, 0.40)
const SAND := Color(0.80, 0.68, 0.46)
const LINEN := Color(0.86, 0.81, 0.70)
const BRONZE := Color(0.62, 0.42, 0.20)
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const PLASTER := Kit.Stuff.CLAY
const BRICKS := Kit.Stuff.BRICK
const METAL := Kit.Stuff.IRON

static var PLANS := {
	"stonehouse": stonehouse, "fountain": fountain, "hospital": hospital, "school": school, "lodge": lodge, "fishpond": fishpond, "windmill": windmill, "sails": sails,
	"picklecellar": picklecellar, "quarry": quarry, "sandpit": sandpit, "limekiln": limekiln, "brickyard": brickyard, "glassworks": glassworks, "fullingmill": fullingmill,
	"courttailor": courttailor, "enameller": enameller, "scribe": scribe, "iconpainter": iconpainter, "wingmaker": wingmaker, "mine": mine, "hammermill": hammermill,
	"mint": mint, "bellfounder": bellfounder, "tradehouse": tradehouse, "caravanserai": caravanserai, "stonegate": stonegate, "stonetower": stonetower,
	"firehouse": firehouse, "windtower": windtower, "engine": engine, "engineframe": engineframe, "enginearm": enginearm, "enginebox": enginebox, "shot": shot, "glider": glider }


# --- homes ---------------------------------------------------------------------

## Three looks of a house of stone: timber on a whitewashed foot, brick with a stepped gable, limestone with a round stair.
static func stonehouse(k: Kit, v: int) -> void:
	match v:
		0:
			k.inside(C.turned(Vector3(0.5, 0, -0.9)), func() -> void:
				k.body = {"at": k.at, "w": 6.6, "d": 7.0, "h": 8.0, "ridge": 15.0, "base": 0.5, "paint": RED, "second": BLUE, "logs": Kit.LOGWOOD}
				C.plinth(k, 6.9, 7.3, 0.5)
				M.block(k, 6.6, 7.0, 0.5, 3.8, M.CHALK, PLASTER)
				M.quoins(k, 6.6, 7.0, 0.5, 3.8)
				M.rows(k, 6.6, 7.0, 0.5, 3.0, 1, {"h": 1.35, "sill": 1.0})
				M.portal(k, Vector3(0, 0.5, 3.5), 1.15, 2.3, RED, M.LIME, 2)
				M.course(k, 6.6, 7.0, 3.78, 0.22, 0.20)
				k.inside(C.turned(Vector3(0, 3.9, 0)), func() -> void:
					P.storeys(k, 6.2, 6.6, 2, 11.0, {"paint": RED, "second": BLUE, "base": 0.0, "each": 2.4, "plinth": false, "head": "deer", "size": 1.2, "strip": 2, "walks": [0], "comb": true, "belt": 2})
					P.painted(k, 3.1, 4.9, 9.9, 3.3, RED, GOLD, 1)
					P.side_dormers(k, 6.2, 4.7, 11.0, [-1.5, 1.4], RED, BLUE))
				M.stack(k, Vector3(0.9, 11.2, -1.8), 3.4)
				M.steps(k, Vector3(0, 0, 3.55), 2.0, 0.5)
				k.mark("glow", Vector3(0, 2.6, 5.6), [9.0, 1.7])
				k.mark("door", Vector3(0, 0, 5.2)))
			C.woodpile(k, Vector3(-4.3, 0, 2.2), 5, 5, 0.9, PI / 2)
		1:
			k.inside(C.turned(Vector3(0, 0, -0.6)), func() -> void:
				M.house(k, 6.4, 7.8, 7.8, 13.4, {"wall": M.BRICK, "stuff": BRICKS, "gable": "steps", "base": 0.6, "paint": BLUE, "second": GOLD})
				for y: float in [3.2, 5.8]:
					M.course(k, 6.4, 7.8, y, 0.20, 0.10)
				M.rows(k, 6.4, 7.8, 0.6, 2.6, 3, {"kind": "twin", "every": 2.1, "h": 1.25})
				M.portal(k, Vector3(0, 0.6, 3.9), 1.2, 2.25, BLUE, M.LIME, 3)
				for x: float in [-1.0, 1.0]:
					M.window(k, Vector3(x, 8.9, 3.96), 0.46, 1.15)
				C.door(k, Vector3(0, 10.9, 3.96), BLUE, 0.9, 1.2, RED)
				k.beam(Vector3(0, 12.6, 3.4), Vector3(0, 12.6, 5.2), 0.11, Kit.DARK, 7)
				k.beam(Vector3(0, 12.5, 5.0), Vector3(0, 10.3, 5.0), 0.02, ROPE, 4, Kit.Stuff.WICKER, -1.0, false)
				M.stack(k, Vector3(1.5, 9.9, -2.4), 3.6)
				M.steps(k, Vector3(0, 0, 3.95), 2.1, 0.6)
				k.mark("glow", Vector3(0, 2.8, 6.0), [9.0, 1.7])
				k.mark("door", Vector3(0, 0, 5.6)))
			C.bench(k, Vector3(2.6, 0, 4.1), 1.5)
			C.barrel(k, Vector3(-2.6, 0, 4.0), 0.32, 0.85, true)
		2:
			k.inside(C.turned(Vector3(-0.5, 0, -0.8)), func() -> void:
				M.house(k, 6.6, 7.0, 7.4, 13.2, {"wall": M.LIME, "stuff": Kit.Stuff.HEWN, "base": 0.6, "paint": RED, "second": GOLD, "quoins": true, "trim": Color(0.94, 0.90, 0.80)})
				M.course(k, 6.6, 7.0, 3.1)
				M.course(k, 6.6, 7.0, 5.6)
				M.rows(k, 6.6, 7.0, 0.6, 2.5, 3, {"kind": "twin", "every": 2.2, "h": 1.15})
				M.portal(k, Vector3(-0.3, 0.6, 3.5), 1.15, 2.2, RED, M.LIME, 2)
				P.painted(k, 2.0, 8.6, 12.0, 3.34, RED, GOLD, 2)
				for s: float in [-1.0, 1.0]:
					k.inside(C.turned(Vector3(s * 2.2, 8.9, -0.6), s * PI / 2), func() -> void: C.dormer(k, Vector3.ZERO, 1.1, 0.9, 1.9, RED, "antler"))
				C.gallery(k, -1.9, 1.3, 5.72, 3.55, 0.95, 1.7, RED, BLUE, 2)
				M.stack(k, Vector3(-1.4, 9.8, -2.2), 3.4)
				M.steps(k, Vector3(-0.3, 0, 3.55), 1.9, 0.6)
				if "r" not in k.look:       # the stair goes up in a tower of its own
					k.inside(C.turned(Vector3(3.5, 0, 2.6)), func() -> void:
						C.plinth(k, 2.5, 2.5, 0.5)
						M.round_wall(k, Vector3(0, 0.3, 0), 1.25, 9.6, M.LIME, Kit.Stuff.HEWN, 14)
						for i in 4:
							k.inside(C.turned(Vector3(0, 1.7 + i * 1.9, 0), 0.2 + i * 0.75) * C.turned(Vector3(0, 0, 1.24)), func() -> void: M.window(k, Vector3.ZERO, 0.28, 0.85, M.LIME, 0.0, false))
						C.tent(k, 8, 1.75, 9.7, 14.2, M.TILE, Kit.Stuff.TILE)
						C.spear(k, Vector3(0, 14.1, 0), 1.0, GOLD))
				k.mark("glow", Vector3(0, 2.7, 5.6), [9.0, 1.7])
				k.mark("door", Vector3(-0.3, 0, 5.2)))
			C.sack(k, Vector3(-3.9, 0, 3.6), 0.6)


static func fountain(k: Kit, _v: int) -> void:
	k.lathe(Vector3.ZERO, [Vector2(2.7, -0.5), Vector2(2.7, 0.14), Vector2(0, 0.15)], M.GREY, Kit.Stuff.SLABS, 8)
	M.round_wall(k, Vector3(0, 0.1, 0), 2.05, 0.85, M.LIME, Kit.Stuff.HEWN, 8)
	k.lathe(Vector3(0, 0.95, 0), [Vector2(2.18, -0.10), Vector2(2.18, 0.06), Vector2(1.72, 0.06), Vector2(1.72, -0.30)], M.LIME, Kit.Stuff.SLABS, 8)
	k.lathe(Vector3.ZERO, [Vector2(1.76, 0.74), Vector2(0, 0.745)], M.WATER, Kit.Stuff.WATER, 16)
	M.column(k, Vector3(0, 0.2, 0), 1.75, 0.20)
	k.lathe(Vector3(0, 1.9, 0), [Vector2(0.18, 0), Vector2(0.78, 0.26), Vector2(0.84, 0.36), Vector2(0.70, 0.34)], M.LIME, Kit.Stuff.SLABS, 14)
	k.lathe(Vector3(0, 1.9, 0), [Vector2(0.74, 0.29), Vector2(0, 0.30)], M.WATER, Kit.Stuff.WATER, 12)
	for s: float in [-1.0, 1.0]:       # two cranes, back to back
		k.inside(C.turned(Vector3(0, 2.2, 0), 0.0 if s > 0.0 else PI), func() -> void: C._head(k, Vector3(0.02, 0, 0), "crane", 1.15, M.LEAF, 1.0))
	for i in 4:       # water runs from four mouths
		k.inside(C.turned(Vector3.ZERO, i * PI / 2 + PI / 4), func() -> void:
			k.beam(Vector3(0, 2.18, 0.82), Vector3(0, 0.76, 1.22), 0.030, Color(0.62, 0.72, 0.76), 5, Kit.Stuff.WATER, 0.05, false))
	k.mark("work", Vector3(0, 0, 2.5))


## Beds by the window, herbs before the door.
static func hospital(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.6, 0, -1.5), 0.0), func() -> void:
		k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void:
			M.house(k, 5.6, 9.6, 5.4, 10.6, {"wall": M.CHALK, "stuff": PLASTER, "base": 0.5, "paint": BLUE, "second": GOLD, "quoins": true})
			M.course(k, 5.6, 9.6, 3.2)
			for q: float in [0.0, PI]:
				k.inside(C.turned(Vector3.ZERO, q), func() -> void:
					M.twin(k, Vector3(0, 6.2, 4.8), 1.2, 1.7)
					for x: float in [-1.5, 1.5]:
						M.window(k, Vector3(x, 3.7, 4.8), 0.55, 1.3)
						M.window(k, Vector3(x, 1.2, 4.8), 0.55, 1.2)))
		k.inside(C.turned(Vector3(0, 0, 2.8)), func() -> void:       # the walk where the sick sit in the sun
			for i in 5:
				M.window(k, Vector3((i - 2) * 1.85, 3.8, 0), 0.6, 1.35)
			M.portal(k, Vector3(0, 0.5, 0), 1.15, 2.1, BLUE, M.LIME, 1)
			for x: float in [-3.4, -1.9, 1.9, 3.4]:
				M.window(k, Vector3(x, 1.2, 0), 0.55, 1.2)
			k.box(Vector3(0, 0.22, 0.95), Vector3(9.6, 0.5, 2.0), M.GREY, Kit.Stuff.SLABS)
			M.arcade(k, -4.7, 4.7, 0.47, 2.55, 1.72, 6, M.CHALK, PLASTER, 0.0, 0.36)
			C.lean_to(k, Vector3(-5.0, 2.9, 2.15), Vector3(5.0, 2.9, 2.15), Vector3(0, 0.95, -2.12), M.TILE, Kit.Stuff.TILE)
			M.steps(k, Vector3(0, 0, 1.95), 1.9, 0.46))
		k.inside(C.turned(Vector3(0, 10.2, 0)), func() -> void:       # a bell calls the sisters
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(s * 0.45, 0.55, 0), Vector3(0.14, 1.4, 0.14), Kit.DARK)
			bell(k, Vector3(0, 0.95, 0), 0.34)
			C.skirt(k, 1.7, 1.7, 1.2, 0.05, 0.05, 2.7, M.TILE, Kit.Stuff.TILE))
		M.stack(k, Vector3(-3.0, 8.3, -1.0), 2.8)
		k.mark("glow", Vector3(0, 2.4, 6.0), [10.0, 1.7])
		k.mark("door", Vector3(0, 0, 5.4)))
	for x: float in [-3.9, -2.1, 2.1, 3.9]:       # medicine grows here
		k.box(Vector3(x, 0.10, 3.7), Vector3(1.4, 0.30, 1.5), Color(0.34, 0.26, 0.19), Kit.Stuff.CLAY)
		if not k.far:
			for i in 9:
				k.blob(Vector3(x - 0.45 + (i % 3) * 0.45, 0.36, 3.25 + i / 3 * 0.45), Vector3(0.34, 0.40, 0.34) * k.rng.randf_range(0.8, 1.2), k.tint([Color(0.38, 0.50, 0.24), Color(0.48, 0.42, 0.60), Color(0.62, 0.62, 0.34)][(i + int(x)) % 3], 0.1), Kit.Stuff.MOSS, 0.2, 3, 6)
	C.bench(k, Vector3(5.2, 0, 1.6), 1.5, -PI / 2)
	k.mark("work", Vector3(1.0, 0, 4.4))


static func bell(k: Kit, top: Vector3, r: float, color := BRONZE) -> void:
	k.lathe(top - Y * r * 2.1, [Vector2(r, 0), Vector2(r * 0.96, r * 0.12), Vector2(r * 0.74, r * 0.55), Vector2(r * 0.58, r * 1.25), Vector2(r * 0.50, r * 1.70), Vector2(r * 0.24, r * 1.92), Vector2(0.02, r * 1.96)], color, METAL, 14)
	k.lathe(top - Y * r * 2.1, [Vector2(r * 0.98, 0.01), Vector2(0.03, r * 1.2)], color * 0.4, METAL, 10)
	k.beam(top - Y * r * 0.2, top + Y * 0.06, r * 0.10, Kit.IRON, 5, METAL)
	k.blob(top - Y * r * 2.12, Vector3.ONE * r * 0.34, Kit.IRON, METAL, 0.0, 4, 6)


static func school(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -1.2)), func() -> void:
		k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void:
			C.hut(k, 4.6, 7.8, 3.0, 8.0, {"paint": BLUE, "second": GOLD, "base": 0.6, "head": "owl", "size": 1.1, "strip": 3, "medal": -1, "comb": true})
			for q: float in [0.0, PI]:
				k.inside(C.turned(Vector3.ZERO, q), func() -> void:
					P.painted(k, 2.3, 3.7, 7.2, 3.9, BLUE, GOLD, 1)
					for x: float in [-1.0, 1.0]:
						C.window(k, Vector3(x, 2.1, 4.07), GOLD, 0.62, 0.95)))
		for i in 4:
			if i != 1:
				C.window(k, Vector3(-2.85 + i * 1.9, 2.1, 2.47), GOLD, 0.8, 1.05, false)
		C.door(k, Vector3(-0.95, 0.6, 2.47), GOLD, 1.0, 1.9, BLUE)
		C.porch(k, Vector3(-0.95, 0, 2.47), 1.9, 1.3, 0.6, BLUE, GOLD, 1, 2.0)
		for x: float in [-2.2, 1.9]:
			k.inside(C.turned(Vector3(x, 4.3, 1.5)), func() -> void: C.dormer(k, Vector3.ZERO, 1.1, 0.9, 1.8, GOLD, "spear"))
		k.inside(C.turned(Vector3(0.2, 7.6, 0)), func() -> void:       # lessons begin when it rings
			for q: Array in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
				k.box(Vector3(q[0] * 0.5, 0.7, q[1] * 0.5), Vector3(0.14, 1.7, 0.14), BLUE, Kit.Stuff.PAINT)
			bell(k, Vector3(0, 1.35, 0), 0.36)
			C.skirt(k, 2.0, 2.0, 1.5, 0.05, 0.05, 3.2, Kit.SHINGLE, Kit.Stuff.SCALE)
			C.finial(k, Vector3(0, 3.2, 0), "owl", 0.7, GOLD))
		C.chimney(k, Vector3(-2.9, 7.4, 0), 0.9, BLUE)
		k.mark("smoke", Vector3(-2.9, 9.0, 0), [0.4])
		k.mark("glow", Vector3(1.0, 2.2, 4.4), [9.0, 1.7])
		k.mark("door", Vector3(-0.95, 0, 5.0)))
	k.inside(C.turned(Vector3(2.9, 0, 2.5), -0.15), func() -> void:       # letters on a board for all to see
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 0.95, -0.3, 0), Vector3(s * 0.95, 2.1, 0), 0.07, Kit.DARK, 6)
		k.box(Vector3(0, 1.45, 0.02), Vector3(1.8, 1.05, 0.06), Color(0.86, 0.80, 0.66), Kit.Stuff.BIRCH)
		if not k.far:
			for row in 4:
				var x := -0.76
				while x < 0.72:
					var w := k.rng.randf_range(0.05, 0.12)
					k.box(Vector3(x, 1.80 - row * 0.22, 0.056), Vector3(0.022, 0.12, 0.01), Color(0.16, 0.10, 0.08))
					k.box(Vector3(x + w * 0.5, 1.80 - row * 0.22 + k.rng.randf_range(-0.05, 0.05), 0.056), Vector3(w, 0.020, 0.01), Color(0.16, 0.10, 0.08))
					x += w + 0.07)
	for i in 2:
		C.bench(k, Vector3(2.7 + i * 0.2, 0, 3.3 + i * 0.5), 1.7, -0.15)
	k.mark("work", Vector3(1.4, 0, 2.6))


# --- stone, lime, brick, glass ---------------------------------------------------

## A treadwheel that lifts blocks: the mark of every great building place. Turns on its foot, the jib points to +z.
static func crane(k: Kit, h := 5.0, reach := 3.4, load := true) -> void:
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.95, 0.12, -1.5), Vector3(s * 0.95, 0.12, 1.5), 0.13, k.tint(Kit.LOGWOOD), 7)
		k.beam(Vector3(s * 0.90, 0.2, -1.1), Vector3(s * 0.28, h, 0), 0.13, k.tint(Kit.LOGWOOD), 7)
		k.beam(Vector3(s * 0.90, 0.2, 1.1), Vector3(s * 0.28, h, 0), 0.13, k.tint(Kit.LOGWOOD), 7)
		V.wheel(k, Vector3(s * 0.34, 1.75, 0), 1.45)
	if not k.far:
		for i in 18:
			var a := TAU * i / 18.0
			k.box(Vector3(0, 1.75 + sin(a) * 1.36, cos(a) * 1.36), Vector3(0.66, 0.05, 0.40), k.tint(Kit.OLD, 0.14), Kit.Stuff.PLANK, Basis(X, PI / 2 - a))
	k.beam(Vector3(-1.1, 1.75, 0), Vector3(1.1, 1.75, 0), 0.10, Kit.DARK, 8)
	k.beam(Vector3(0, h * 0.72, -1.3), Vector3(0, h + reach * 0.42, reach), 0.14, k.tint(Kit.LOGWOOD), 8)
	k.beam(Vector3(0, h * 0.55, 0), Vector3(0, h + reach * 0.16, reach * 0.55), 0.09, k.tint(Kit.DARK), 6)
	var tip := Vector3(0, h + reach * 0.42 - 0.1, reach - 0.1)
	k.beam(tip, Vector3(tip.x, 1.7, tip.z), 0.025, ROPE, 4, Kit.Stuff.WICKER, -1.0, false)
	if load:
		k.box(Vector3(tip.x, 1.35, tip.z), Vector3(0.95, 0.62, 0.62), M.LIME, Kit.Stuff.ROCK)
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(tip.x + s * 0.4, 1.02, tip.z), Vector3(tip.x, 1.95, tip.z), 0.02, ROPE, 4, Kit.Stuff.WICKER, -1.0, false)


## Squared stones in a heap.
static func blocks(k: Kit, at: Vector3, n: int, color := M.LIME, angle := 0.0) -> void:
	k.inside(C.turned(at, angle), func() -> void:
		for i in n:
			var layer := i / 4
			k.box(Vector3(((i % 4) % 2 - 0.5) * 1.02 + layer * 0.12, 0.26 + layer * 0.50, ((i % 4) / 2 - 0.5) * 0.72), Vector3(0.95, 0.48, 0.64) * k.rng.randf_range(0.92, 1.0), k.tint(color, 0.08), Kit.Stuff.ROCK, Basis(Y, k.rng.randf_range(-0.05, 0.05))))


static func lodge(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-1.2, 0, -1.2)), func() -> void:
		V.shed(k, 6.4, 3.8, 2.6, 3.9, {"paint": BLUE, "strip": 1, "posts": 4})
		C.table(k, Vector3(-1.6, 0, 0.2), 2.2, 1.0)
		k.box(Vector3(-1.6, 0.81, 0.2), Vector3(1.5, 0.02, 0.8), LINEN, Kit.Stuff.CLOTH)       # the plan
		k.inside(C.turned(Vector3(1.2, 0, 0.3)), func() -> void:       # an arch on its wooden form
			M.ring(k, 1.5, 1.9, 0.34, 0.5, M.LIME)
			k.carve(M.arch(1.42, 1.86), 0.3, Kit.OLD, 0.1, Kit.Stuff.BOARDS, true))
		for i in 3:
			k.box(Vector3(-3.0 + i * 0.5, 1.5, -1.75), Vector3(0.36, 0.95, 0.05), k.tint(Kit.HONEY), Kit.Stuff.PLANK))
	k.inside(C.turned(Vector3(2.9, 0, -1.3), 0.5), func() -> void: crane(k, 4.6, 3.2))
	k.inside(C.turned(Vector3(-3.4, 0, 2.5), 0.2), func() -> void:       # the sign of the lodge: compass and square
		C.post(k, Vector3.ZERO, 2.6, BLUE, 0.11)
		k.box(Vector3(0.62, 2.3, 0), Vector3(1.3, 0.09, 0.09), Kit.DARK)
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(0.75, 2.05, 0.02), Vector3(0.75 + s * 0.34, 1.20, 0.02), 0.030, M.LEAF, 5, METAL, 0.008, false)
			k.beam(Vector3(0.75, 1.15, -0.03), Vector3(0.75 + s * 0.36, 1.50, -0.03), 0.032, M.LEAF, 4, METAL, -1.0, false))
	blocks(k, Vector3(-0.4, 0, 2.3), 7, M.LIME, 0.2)
	blocks(k, Vector3(1.6, 0, 2.9), 3, M.GREY, -0.4)
	column(k, Vector3(-2.0, 0, 2.9))
	k.mark("work", Vector3(0.7, 0, 1.6))


## A capital somebody is still working on.
static func column(k: Kit, at: Vector3) -> void:
	k.box(at + Y * 0.25, Vector3(0.9, 0.5, 0.9), M.GREY, Kit.Stuff.ROCK)
	k.lathe(at + Y * 0.5, [Vector2(0.26, 0), Vector2(0.26, 0.08), Vector2(0.20, 0.12), Vector2(0.30, 0.42), Vector2(0.44, 0.58), Vector2(0.44, 0.70), Vector2(0, 0.70)], M.LIME, Kit.Stuff.SLABS, 10)


## A face of stone cut into steps.
static func quarry(k: Kit, _v: int) -> void:
	const CUTS := [[-4.8, 2.6, 4.6, 2.2], [-4.4, 1.0, 3.0, 2.0], [-3.9, -0.7, 1.4, 1.9]]
	for i in 3:
		var c: Array = CUTS[i]
		for j in 5 - i:
			var w := 9.4 / 5.0
			var x := -4.7 + w * (j + 0.5) + (0.0 if i == 0 else 0.3 * i)
			k.box(Vector3(x, c[2] * 0.5 - 0.5 + k.rng.randf_range(-0.14, 0.14), c[0] + 0.9 + k.rng.randf_range(-0.10, 0.10) + i * 1.35), Vector3(w * 1.02, c[2] + 1.0, c[3]), k.tint(M.LIME, 0.08), Kit.Stuff.ROCK, Basis(Y, k.rng.randf_range(-0.04, 0.04)))
	for i in 7:
		k.blob(Vector3(-4.5 + i * 1.45, 4.4 + k.rng.randf_range(-0.2, 0.2), -4.3), Vector3(1.9, 0.9, 1.6), Color(0.46, 0.54, 0.28), Kit.Stuff.MOSS, 0.2, 4, 8)
	for i in 6:       # iron wedges in a line: here it will break
		k.beam(Vector3(-1.9 + i * 0.3, 1.45, -0.55), Vector3(-1.9 + i * 0.3, 1.75, -0.55), 0.035, Kit.IRON, 5, METAL)
	k.inside(C.turned(Vector3(2.7, 0, 0.9), -0.9), func() -> void: crane(k, 4.4, 3.0))
	blocks(k, Vector3(-2.9, 0, 2.4), 9, M.LIME, 0.15)
	blocks(k, Vector3(-0.3, 0, 3.6), 4, M.LIME, -0.3)
	for i in 9:
		k.blob(Vector3(k.rng.randf_range(-4.4, 4.4), 0.06, k.rng.randf_range(1.2, 4.3)), Vector3.ONE * k.rng.randf_range(0.2, 0.55), k.tint(M.LIME, 0.12), Kit.Stuff.ROCK, 0.25, 3, 6)
	k.inside(C.turned(Vector3(3.2, 0, 3.7), 0.4), func() -> void: sledge(k))
	k.mark("work", Vector3(-1.1, 0, 1.3))


static func sledge(k: Kit) -> void:
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(-1.1, 0.12, s * 0.42), Vector3(1.1, 0.12, s * 0.42), 0.09, k.tint(Kit.DARK), 6)
	for i in 4:
		k.box(Vector3(-0.75 + i * 0.5, 0.25, 0), Vector3(0.16, 0.08, 1.1), k.tint(Kit.OLD))
	k.box(Vector3(0, 0.58, 0), Vector3(1.3, 0.56, 0.75), M.LIME, Kit.Stuff.ROCK)


static func sandpit(k: Kit, _v: int) -> void:
	k.lathe(Vector3(-0.7, 0, -0.5), [Vector2(2.9, 0.06), Vector2(2.5, 0.22), Vector2(2.0, 0.10), Vector2(1.4, -0.25), Vector2(0, -0.32)], SAND, PLASTER, 16)
	for h: Array in [[2.3, 1.2, 1.5, 1.0], [-2.6, 1.6, 1.1, 0.75], [2.7, -1.5, 1.2, 0.8]]:
		k.lathe(Vector3(h[0], 0, h[1]), [Vector2(h[2], -0.1), Vector2(h[2] * 0.62, h[3] * 0.55), Vector2(0.06, h[3])], k.tint(SAND, 0.05), PLASTER, 12)
	k.inside(Transform3D(Basis(Y, 0.3) * Basis(X, -0.72), Vector3(0.9, 0.75, 1.5)), func() -> void:       # the sieve
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * 0.55, 0, 0), Vector3(0.09, 0.10, 1.9), Kit.OLD)
			k.box(Vector3(0, 0, s * 0.92), Vector3(1.15, 0.10, 0.09), Kit.OLD)
		k.box(Vector3.ZERO, Vector3(1.05, 0.03, 1.8), Color(0.60, 0.52, 0.38), Kit.Stuff.WICKER))
	V.cart(k, Vector3(-1.9, 0, 2.1), 0.3)
	for s: float in [0.0, 0.5]:
		k.beam(Vector3(-0.6 + s, 0.0, 0.7), Vector3(-0.5 + s, 1.35, 0.45), 0.03, Kit.HONEY, 5)
	k.mark("work", Vector3(0.2, 0, 2.3))


static func limekiln(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -0.5)), func() -> void:
		M.round_wall(k, Vector3(0, -0.5, 0), 2.1, 4.0, M.GREY, Kit.Stuff.WALL, 16, 1.55)
		k.lathe(Vector3(0, 3.5, 0), [Vector2(1.68, -0.1), Vector2(1.72, 0.16), Vector2(1.18, 0.18), Vector2(1.10, -0.4)], M.LIME, Kit.Stuff.ROCK, 14)
		k.blob(Vector3(0, 3.25, 0), Vector3(2.3, 0.5, 2.3), Color.BLACK, Kit.Stuff.EMBER, 0.08, 3, 9)
		M.ring(k, 0.95, 1.15, 0.30, 0.35, M.GREY, 0.0, Kit.Stuff.ROCK, 1.86)
		k.carve(M.arch(0.95, 1.15), 0.0, Color.BLACK, 1.98, Kit.Stuff.EMBER)
		k.mark("smoke", Vector3(0, 4.2, 0), [0.9])
		k.mark("glow", Vector3(0, 1.1, 2.9), [7.0, 2.0])
		for s: float in [-1.0, 1.0]:       # a ramp to fill it from above
			k.beam(Vector3(1.9 + s * 0.45 + 0.4, -0.1, 2.2), Vector3(0.9 + s * 0.45, 3.5, -0.9), 0.10, k.tint(Kit.DARK), 6))
	for i in 11:
		k.box(Vector3(lerpf(2.22, 1.08, i / 10.0), 0.25 + i * 0.31, lerpf(1.45, -1.05, i / 10.0)), Vector3(1.05, 0.06, 0.24), k.tint(Kit.OLD, 0.12))
	k.lathe(Vector3(-2.0, 0, 1.9), [Vector2(0.85, -0.1), Vector2(0.5, 0.45), Vector2(0.05, 0.75)], Color(0.94, 0.93, 0.89), PLASTER, 10)
	for i in 3:
		C.sack(k, Vector3(-0.9 + i * 0.5, 0, 2.4), 0.5, LINEN)
	C.woodpile(k, Vector3(-2.7, 0, -0.9), 3, 4, 0.9, PI / 2)
	k.mark("work", Vector3(0.1, 0, 2.5))


static func brick_stack(k: Kit, at: Vector3, w: float, h: float, d: float, color := M.BRICK) -> void:
	k.inside(C.turned(at), func() -> void: M.block(k, w, d, -0.05, h, color, BRICKS, true))


static func brickyard(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-2.0, 0, -1.7)), func() -> void:       # the kiln: a house of brick that burns from below
		k.body = {"at": k.at, "w": 4.6, "d": 3.4, "h": 3.0, "ridge": 4.6, "base": 0.0, "paint": RED, "logs": M.BRICK}
		M.block(k, 4.6, 3.4, -0.4, 3.0, M.BRICK, BRICKS)
		M.course(k, 4.6, 3.4, 2.95, 0.22, 0.14, M.BRICK * 0.85, BRICKS)
		k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void:
			M.vault(k, 1.7, 3.0, -2.3, 2.3, M.BRICK * 0.9, BRICKS, 0.62, 8)
			for s: float in [0.0, PI]:       # and its two ends are walled up
				k.inside(C.turned(Vector3.ZERO, s), func() -> void:
					var end := PackedVector2Array()
					for i in 9:
						end.append(Vector2(cos(PI * i / 8.0) * 1.7, 3.0 + sin(PI * i / 8.0) * 1.7 * 0.62))
					k.carve(end, 0.0, M.BRICK * 0.95, 2.28, BRICKS)))
		for i in 3:
			k.inside(C.turned(Vector3(-1.45 + i * 1.45, 0, 1.70)), func() -> void:
				M.ring(k, 0.72, 1.05, 0.22, 0.16, M.LIME, 0.0, BRICKS)
				k.carve(M.arch(0.72, 1.05), 0.0, Color.BLACK, 0.03, Kit.Stuff.EMBER))
		M.stack(k, Vector3(-1.5, 3.3, -0.9), 2.6, 0.75, M.BRICK, BRICKS, 0.9)
		k.mark("smoke", Vector3(1.2, 4.3, 0), [0.5])
		k.mark("glow", Vector3(0, 1.2, 3.2), [9.0, 2.0]))
	k.inside(C.turned(Vector3(2.9, 0, -0.3), -PI / 2), func() -> void:       # raw bricks dry under a long roof
		V.shed(k, 6.4, 2.2, 2.0, 2.7, {"posts": 4, "back": false})
		for i in 4:
			k.box(Vector3(0, 0.35 + i * 0.42, 0), Vector3(6.0, 0.05, 1.5), Kit.OLD, Kit.Stuff.BOARDS)
			if not k.far:
				for j in 14:
					k.box(Vector3(-2.8 + j * 0.43, 0.45 + i * 0.42, 0), Vector3(0.26, 0.14, 1.3), k.tint(Color(0.60, 0.47, 0.36), 0.08), PLASTER))
	brick_stack(k, Vector3(-3.6, 0, 2.3), 1.6, 1.25, 0.95)
	brick_stack(k, Vector3(-1.7, 0, 2.6), 1.3, 0.8, 0.9, M.BRICK * 1.08)
	C.table(k, Vector3(0.5, 0, 2.5), 1.7, 0.8)
	for i in 3:
		k.box(Vector3(0.1 + i * 0.4, 0.84, 2.5), Vector3(0.28, 0.12, 0.16), Color(0.58, 0.44, 0.33), PLASTER)
	k.blob(Vector3(0.6, 0.15, 1.1), Vector3(1.5, 0.8, 1.2), Color(0.55, 0.40, 0.29), PLASTER, 0.12, 4, 9)
	k.mark("work", Vector3(0.5, 0, 3.3))


## Sand turns to light in here. The furnace stands under a roof like a hat.
static func glassworks(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.3, 0, -0.5)), func() -> void:
		k.body = {"at": k.at, "w": 5.6, "d": 5.6, "h": 3.0, "ridge": 8.0, "base": 0.0, "paint": BLUE, "logs": Kit.LOGWOOD}
		for i in 8:
			var a := PI / 8 + i * PI / 4
			C.post(k, Vector3(cos(a) * 3.0, -0.2, sin(a) * 3.0), 3.1, BLUE if i % 2 else GOLD, 0.12)
		C.tent(k, 8, 3.6, 2.7, 6.6, Kit.SHINGLE, Kit.Stuff.SHINGLE, 0.75)
		M.round_wall(k, Vector3(0, 5.9, 0), 0.72, 2.2, M.BRICK, BRICKS, 10)
		k.lathe(Vector3(0, 8.1, 0), [Vector2(0.86, -0.1), Vector2(0.86, 0.1), Vector2(0.5, 0.1)], M.LIME, Kit.Stuff.SLABS, 10)
		k.lathe(Vector3.ZERO, [Vector2(1.55, -0.3), Vector2(1.55, 1.1), Vector2(1.42, 1.75), Vector2(1.05, 2.35), Vector2(0.60, 2.8), Vector2(0.60, 5.9)], M.BRICK, PLASTER, 14)
		for i in 4:
			k.inside(C.turned(Vector3.ZERO, (i - 1.5) * 0.9) * C.turned(Vector3(0, 0.85, 1.50)), func() -> void:
				M.ring(k, 0.46, 0.60, 0.14, 0.16, M.LIME, 0.0, BRICKS)
				k.carve(M.arch(0.46, 0.60), 0.0, Color.BLACK, 0.04, Kit.Stuff.EMBER))
		k.mark("smoke", Vector3(0, 8.5, 0), [0.9])
		k.mark("glow", Vector3(0, 1.5, 2.6), [8.5, 2.3]))
	k.inside(C.turned(Vector3(1.9, 0, 2.75), -0.1), func() -> void:       # what was blown yesterday
		for y: float in [0.55, 1.15, 1.75]:
			k.box(Vector3(0, y, 0), Vector3(2.3, 0.05, 0.42), Kit.OLD)
			for i in 5:
				var c: Color = [Color(0.18, 0.42, 0.40), Color(0.30, 0.44, 0.22), Color(0.20, 0.30, 0.56), Color(0.62, 0.36, 0.14)][(i + int(y * 4)) % 4]
				k.lathe(Vector3(-0.9 + i * 0.45, y + 0.03, 0), [Vector2(0.09, 0), Vector2(0.12, 0.10), Vector2(0.10, 0.20), Vector2(0.035, 0.27), Vector2(0.035, 0.36), Vector2(0.05, 0.38)], c * 1.5, METAL, 9)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * 1.15, 0.95, 0), Vector3(0.07, 1.9, 0.45), BLUE, Kit.Stuff.PAINT))
	k.beam(Vector3(-2.2, 0.9, 2.3), Vector3(-0.9, 1.35, 1.9), 0.025, Kit.IRON, 5, METAL)       # the pipe with a glowing drop
	k.blob(Vector3(-2.3, 0.86, 2.33), Vector3(0.30, 0.26, 0.26), Color.BLACK, Kit.Stuff.EMBER, 0.0, 6, 8)
	C.table(k, Vector3(-2.3, 0, 2.7), 1.5, 0.7, 0.7)
	C.sack(k, Vector3(3.1, 0, 0.9), 0.6, SAND)
	C.sack(k, Vector3(3.2, 0, 0.2), 0.55, SAND)
	k.mark("work", Vector3(-1.2, 0, 2.9))


# --- food ------------------------------------------------------------------------

## A dammed pond with a sluice.
static func fishpond(k: Kit, _v: int) -> void:
	var o := PackedVector2Array()
	for i in 22:
		var a := TAU * i / 22.0
		o.append(Vector2(cos(a) * (3.45 + 0.30 * sin(a * 3.0 + 1.0)), sin(a) * (2.95 + 0.25 * cos(a * 2.0))))
	k.inside(C.turned(Vector3(-0.75, 0, -1.0)), func() -> void:
		k.carve_flat(Vector3(0, 0.05, 0), o, 0.0, M.WATER, Kit.Stuff.WATER)
		for i in o.size():
			var p := o[i]
			var q := o[(i + 1) % o.size()]
			var out := Vector2(p.x, -p.y).normalized()
			var m := Vector3((p.x + q.x) * 0.5 + out.x * 0.3, 0.06, -(p.y + q.y) * 0.5 + out.y * 0.3)
			k.blob(m, Vector3(1.5, 0.55, 1.1), k.tint(Color(0.50, 0.54, 0.30), 0.10), Kit.Stuff.MOSS, 0.16, 4, 7)
			if i % 2 and not k.far:
				k.blob(Vector3((p.x + q.x) * 0.5, 0.10, -(p.y + q.y) * 0.5), Vector3.ONE * k.rng.randf_range(0.3, 0.55), k.tint(Kit.STONE, 0.15), Kit.Stuff.ROCK, 0.2, 3, 6)
			if i % 5 in [1, 2] and not k.far:
				for j in 6:
					var r := Vector3(p.x * 0.94 + k.rng.randf_range(-0.3, 0.3), 0, -p.y * 0.94 + k.rng.randf_range(-0.3, 0.3))
					k.beam(r, r + Vector3(k.rng.randf_range(-0.1, 0.1), k.rng.randf_range(0.9, 1.5), k.rng.randf_range(-0.1, 0.1)), 0.018, Color(0.50, 0.54, 0.26), 4, Kit.Stuff.CLOTH, 0.006, false)
		k.inside(C.turned(Vector3(0.4, 0.28, 2.0)), func() -> void: C.deck(k, 1.3, -1.6, 1.4, 0.5)))
	k.inside(C.turned(Vector3(3.15, 0, 3.0), -0.35), func() -> void: V.small_hut(k, Vector3.ZERO, {"paint": BLUE, "w": 2.2, "d": 2.2, "h": 1.7, "ridge": 3.9, "over": 0.45, "hang": 0.40}))
	k.inside(C.turned(Vector3(-3.7, 0, 1.3), 0.9), func() -> void:       # the sluice
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 0.7, -0.4, 0), Vector3(s * 0.7, 1.5, 0), 0.10, k.tint(Kit.DARK), 6)
		k.box(Vector3(0, 0.55, 0), Vector3(1.3, 0.9, 0.08), Kit.OLD, Kit.Stuff.BOARDS)
		k.beam(Vector3(-0.85, 1.45, 0), Vector3(0.85, 1.45, 0), 0.08, k.tint(Kit.DARK), 6))
	C.basket(k, Vector3(0.9, 0.06, 3.2), 0.34, 0.4, Color(0.62, 0.66, 0.68))
	k.mark("work", Vector3(-0.35, 0.3, 2.5))


## The whole house turns to the wind on one post. Its arms are a part of their own, see sails.
static func windmill(k: Kit, _v: int) -> void:
	for q in 4:
		k.inside(C.turned(Vector3.ZERO, q * PI / 2 + PI / 4), func() -> void:
			k.beam(Vector3(0, 0.16, 0), Vector3(0, 0.16, 3.0), 0.19, k.tint(Kit.DARK), 7)
			k.beam(Vector3(0, 0.25, 2.7), Vector3(0, 2.9, 0.2), 0.15, k.tint(Kit.LOGWOOD), 7)
			k.blob(Vector3(0, 0.0, 2.9), Vector3(0.9, 0.5, 0.8), Kit.STONE, Kit.Stuff.ROCK, 0.12, 4, 7))
	k.beam(Vector3(0, 0, 0), Vector3(0, 4.0, 0), 0.34, k.tint(Kit.LOGWOOD), 9)
	k.inside(C.turned(Vector3(0, 2.9, -0.3)), func() -> void:
		k.box(Vector3(0, 0.0, 0), Vector3(3.5, 0.24, 4.2), Kit.DARK, Kit.Stuff.BOARDS)
		k.body = {"at": k.at, "w": 3.3, "d": 4.0, "h": 4.2, "ridge": 7.4, "base": 0.1, "paint": RED, "second": BLUE, "logs": Kit.OLD}
		for f: Array in [[-1, 1, 1, 1], [1, 1, 1, -1], [1, -1, -1, -1], [-1, -1, -1, 1]]:
			var a := Vector3(1.65 * f[0], 0.1, 2.0 * f[1])
			var b := Vector3(1.65 * f[2], 0.1, 2.0 * f[3])
			k.quad(a + Y * 4.2, b + Y * 4.2, b, a, Kit.OLD, Kit.Stuff.BOARDS, [], [Vector2(0, 0), Vector2(0, a.distance_to(b)), Vector2(4.2, a.distance_to(b)), Vector2(4.2, 0)])
		for s: float in [1.0, -1.0]:
			k.inside(C.turned(Vector3.ZERO, 0.0 if s > 0.0 else PI), func() -> void:
				k.carve(PackedVector2Array([Vector2(-1.65, 4.3), Vector2(1.65, 4.3), Vector2(0, 7.1)]), 0.0, Kit.OLD, 2.0, Kit.Stuff.BOARDS)
				k.frieze(Vector3(-1.75, 4.25, 2.04), Vector3(1.75, 4.25, 2.04), 0.34, Z, RED, 0))
		var line := C.saddle(k, 2.15, 3.95, 7.4, -2.4, 2.4, Kit.SHINGLE, Kit.Stuff.SHINGLE, 0.05)
		C.trim(k, line, 2.44, RED, 0, 0.26)
		k.inside(C.turned(Vector3.ZERO, PI), func() -> void:
			C.trim(k, line, 2.44, RED, 0, 0.26, 0)
			C.door(k, Vector3(0.7, 0.15, 2.0), BLUE, 0.85, 1.7, RED)
			C.gallery(k, -1.6, 1.6, 0.12, 2.05, 0.8, 1.9, RED, BLUE, 1))
		C.window(k, Vector3(0, 1.5, 2.02), BLUE, 0.5, 0.65, false)
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * 1.66, 0, 0), s * PI / 2), func() -> void: C.window(k, Vector3(0, 2.3, 0), BLUE, 0.5, 0.65))
		k.beam(Vector3(0, 4.6, 1.2), Vector3(0, 4.6, 3.1), 0.21, k.tint(Kit.DARK), 9)
		k.beam(Vector3(0, 0.3, -2.0), Vector3(0, -2.5, -4.6), 0.14, k.tint(Kit.LOGWOOD), 7)       # the tail, to turn it by
		k.beam(Vector3(-0.35, -0.1, -2.6), Vector3(-0.6, -2.9, -3.9), 0.05, Kit.OLD, 5)
		k.beam(Vector3(0.55, -0.1, -2.6), Vector3(0.3, -2.9, -3.9), 0.05, Kit.OLD, 5)
		for i in 8:
			k.box(Vector3(lerpf(0.10, -0.15, i / 7.0), -0.3 - i * 0.36, -2.68 - i * 0.165), Vector3(0.9, 0.05, 0.16), k.tint(Kit.OLD))
		k.mark("sails", Vector3(0, 4.6, 3.0)))
	for i in 4:
		C.sack(k, Vector3(2.3 + (i % 2) * 0.55, 0, 0.8 + (i / 2) * 0.6), 0.55)
	k.mark("work", Vector3(1.9, 0, 2.0))


## Four arms with linen on a lattice; they turn about z.
static func sails(k: Kit, _v: int) -> void:
	k.crook = 0.0
	for q in 4:
		k.inside(Transform3D(Basis(Z, q * PI / 2), Vector3.ZERO), func() -> void:
			k.beam(Vector3(0, 0, 0), Vector3(0, 5.3, 0), 0.10, k.tint(Kit.LOGWOOD), 6, Kit.Stuff.LOG, 0.06)
			for i in 9:
				k.box(Vector3(0.52, 1.35 + i * 0.48, 0.04), Vector3(1.15, 0.05, 0.05), k.tint(Kit.OLD))
			k.box(Vector3(1.06, 3.3, 0.04), Vector3(0.05, 4.0, 0.05), Kit.OLD)
			k.inside(Transform3D(Basis(Y, 0.16), Vector3(0.55, 3.3, 0.09)), func() -> void:
				for back: float in [1.0, -1.0]:
					var x := X * 0.50 * back
					k.quad(-x + Y * 1.95 + Z * 0.01 * back, x + Y * 1.95 + Z * 0.01 * back, x - Y * 1.95 + Z * 0.01 * back, -x - Y * 1.95 + Z * 0.01 * back, LINEN, Kit.Stuff.CLOTH)))
	k.beam(Vector3(0, 0, -0.35), Vector3(0, 0, 0.35), 0.26, Kit.DARK, 9)
	C.disc(k, Vector3(0, 0, 0.34), 0.30, RED, 0, 0.05)


static func picklecellar(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -1.0)), func() -> void:       # half under the earth, turf on its back
		k.body = {"at": k.at, "w": 4.2, "d": 4.6, "h": 1.5, "ridge": 2.9, "base": 0.0, "paint": BLUE, "logs": Kit.STONE}
		k._part += 1
		var n := 5 if k.far else 10
		for i in n:
			var a := PI * i / n
			var b := PI * (i + 1) / n
			var p := Vector3(cos(a) * 2.6, sin(a) * 2.5 - 0.2, 0)
			var q := Vector3(cos(b) * 2.6, sin(b) * 2.5 - 0.2, 0)
			k.quad(p + Z * 2.1, q + Z * 2.1, q - Z * 2.6, p - Z * 2.6, Color(0.52, 0.60, 0.32), Kit.Stuff.MOSS, [Vector3(cos(a), sin(a), 0), Vector3(cos(b), sin(b), 0), Vector3(cos(b), sin(b), 0), Vector3(cos(a), sin(a), 0)])
			if i > 1 and i < n - 2:
				k.snow(p + Z * 2.1, p - Z * 2.6, q - Z * 2.6, q + Z * 2.1, 0.3)
		k.carve(PackedVector2Array([Vector2(-2.55, -0.2), Vector2(2.55, -0.2), Vector2(2.2, 1.35), Vector2(1.25, 2.15), Vector2(0, 2.45), Vector2(-1.25, 2.15), Vector2(-2.2, 1.35)]), 0.5, M.GREY, 2.1, Kit.Stuff.WALL)
		M.portal(k, Vector3(0, 0, 2.36), 1.15, 1.75, BLUE, M.LIME, 2)
		k.lathe(Vector3(0.8, 2.1, -1.0), [Vector2(0.16, 0), Vector2(0.14, 0.9), Vector2(0.22, 1.0), Vector2(0.0, 1.15)], Kit.OLD, Kit.Stuff.PLANK, 8)
		k.mark("glow", Vector3(0, 1.4, 3.6), [5.5, 1.4]))
	for i in 5:
		C.barrel(k, Vector3(-2.2 + i * 0.72, 0, 2.7 + (i % 2) * 0.35), 0.31, 0.82, i % 2 == 0)
	C.basket(k, Vector3(2.0, 0, 2.5), 0.42, 0.40, Color(0.42, 0.56, 0.22), Kit.Stuff.MOSS)
	C.basket(k, Vector3(2.2, 0, 3.3), 0.36, 0.36, Color(0.42, 0.56, 0.22), Kit.Stuff.MOSS)
	C.sack(k, Vector3(1.4, 0, 3.4), 0.5, Color(0.88, 0.86, 0.80))
	k.mark("work", Vector3(1.0, 0, 2.2))


# --- workshops ---------------------------------------------------------------------

## Cloth pinned to a long frame to dry.
static func tenter(k: Kit, a: Vector3, b: Vector3, color: Color) -> void:
	var n := maxi(roundi(a.distance_to(b) / 1.2), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		k.beam(p - Y * 0.3, p + Y * 1.75, 0.055, k.tint(Kit.DARK), 5)
	for y: float in [0.35, 1.65]:
		k.beam(a + Y * y, b + Y * y, 0.035, k.tint(Kit.OLD), 5)
	var out := Y.cross(b - a).normalized() * 0.03
	for s: float in [1.0, -1.0]:
		var l := a if s > 0.0 else b
		var r := b if s > 0.0 else a
		k.quad(l + Y * 1.63 - out * s, r + Y * 1.63 - out * s, r + Y * 0.37 - out * s, l + Y * 0.37 - out * s, color, Kit.Stuff.CLOTH)


## The river lifts the hammers that beat cloth until it is thick, or rags until they are paper.
static func fullingmill(k: Kit, _v: int) -> void:
	C.deck(k, 7.4, -2.2, 5.4)
	k.inside(C.turned(Vector3(-0.9, 0, 0.9)), func() -> void:
		M.block(k, 4.9, 5.0, -3.6, 2.6, M.BRICK, BRICKS)
		M.course(k, 4.9, 5.0, 2.6, 0.22, 0.14)
		M.rows(k, 4.9, 5.0, 0.1, 2.6, 1, {"h": 1.1, "every": 1.7})
		M.portal(k, Vector3(0, 0.1, 2.5), 1.2, 2.0, BLUE, M.LIME, 1)
		k.inside(C.turned(Vector3(0, 2.7, 0)), func() -> void:
			C.hut(k, 4.7, 4.8, 1.7, 6.3, {"paint": BLUE, "second": GOLD, "base": 0.0, "plinth": false, "head": "crane", "size": 1.0, "strip": 0, "medal": 3, "comb": true})
			for x: float in [-1.2, 1.2]:
				C.window(k, Vector3(x, 0.95, 2.57), GOLD, 0.6, 0.7)
			C.disc(k, Vector3(0, 2.9, 2.62), 0.62, GOLD, 1)))
	k.mark("glow", Vector3(-0.9, 2.0, 5.0), [8.0, 1.5])
	k.mark("wheel", Vector3(-0.9, 0.75, -2.95))
	k.beam(Vector3(-0.9, 0.75, -1.6), Vector3(-0.9, 0.75, -4.0), 0.17, k.tint(Kit.DARK), 9)
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(-0.9 + s * 0.55, -3.0, -3.85), Vector3(-0.9 + s * 0.12, 1.25, -3.85), 0.15, k.tint(Kit.DARK), 7)
	k.inside(C.turned(Vector3(2.55, 0, -0.5)), func() -> void:       # two hammers and the trough under them
		k.box(Vector3(0, 0.35, 0.3), Vector3(1.3, 0.7, 1.3), k.tint(Kit.LOGWOOD), Kit.Stuff.LOG)
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 0.55, -0.2, -0.9), Vector3(s * 0.55, 2.2, -0.9), 0.12, k.tint(Kit.DARK), 7)
			k.beam(Vector3(s * 0.30, 1.75, -1.0), Vector3(s * 0.30, 1.35 + s * 0.12, 0.55), 0.08, k.tint(Kit.LOGWOOD), 6)
			k.box(Vector3(s * 0.30, 1.05 + s * 0.14, 0.5), Vector3(0.42, 0.75, 0.42), k.tint(Kit.DARK), Kit.Stuff.LOG))
	tenter(k, Vector3(-3.3, 0, 4.9), Vector3(0.3, 0, 4.9), Color(0.68, 0.20, 0.16))
	tenter(k, Vector3(1.3, 0, 4.4), Vector3(3.3, 0, 2.6), Color(0.28, 0.38, 0.52))
	k.mark("work", Vector3(1.0, 0, 3.4))


## A tall house with a front of glass and coloured cloth.
static func courttailor(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.4, 0, -0.9)), func() -> void:
		M.house(k, 5.2, 5.4, 5.8, 11.2, {"wall": M.CHALK, "stuff": PLASTER, "base": 0.5, "paint": PURPLE, "second": GOLD, "quoins": true})
		M.course(k, 5.2, 5.4, 3.3)
		M.rows(k, 5.2, 5.4, 0.5, 2.8, 2, {"kind": "twin", "every": 2.3, "h": 1.2, "door": true})
		M.portal(k, Vector3(0, 0.5, 2.7), 1.1, 2.05, PURPLE, M.LIME, 2)
		P.painted(k, 1.75, 7.0, 10.3, 2.52, PURPLE, GOLD, 1)
		C.gallery(k, -2.4, 2.4, 3.42, 2.75, 0.85, 1.65, PURPLE, GOLD, 2)
		M.stack(k, Vector3(1.2, 8.0, -1.4), 3.2)
		M.steps(k, Vector3(0, 0, 2.75), 1.9, 0.5)
		k.mark("glow", Vector3(0, 2.4, 4.8), [8.5, 1.7]))
	k.inside(C.turned(Vector3(2.9, 0, 1.9), -0.5), func() -> void:       # a mantle fit for a king, on a stand
		k.beam(Vector3(0, 0, 0), Vector3(0, 1.75, 0), 0.05, Kit.DARK, 6)
		k.beam(Vector3(-0.4, 1.55, 0), Vector3(0.4, 1.55, 0), 0.05, Kit.DARK, 6)
		k.lathe(Vector3(0, 0.12, 0), [Vector2(0.72, 0), Vector2(0.60, 0.5), Vector2(0.46, 1.05), Vector2(0.38, 1.38), Vector2(0.14, 1.52)], PURPLE, Kit.Stuff.CLOTH, 12)
		k.lathe(Vector3(0, 0.10, 0), [Vector2(0.75, 0), Vector2(0.77, 0.07), Vector2(0.72, 0.14)], Color(0.94, 0.92, 0.86), Kit.Stuff.FUR, 12)
		k.lathe(Vector3(0, 1.48, 0), [Vector2(0.36, 0), Vector2(0.34, 0.12), Vector2(0.16, 0.18)], Color(0.94, 0.92, 0.86), Kit.Stuff.FUR, 10)
		k.box(Vector3(0, 0.95, 0.52), Vector3(0.10, 1.3, 0.05), M.LEAF, METAL, Basis(X, -0.25)))
	P.lengths(k, Vector3(-2.9, 0, 2.7), 4, 2.2, 0.15)
	k.mark("work", Vector3(1.5, 0, 2.9))


static func enameller(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.7, 0, -0.7)), func() -> void:
		M.house(k, 4.6, 3.8, 3.0, 7.4, {"wall": M.BRICK, "stuff": BRICKS, "base": 0.4, "paint": BLUE, "second": GOLD})
		for x: float in [-1.35, 1.35]:
			M.window(k, Vector3(x, 1.3, 1.9), 0.75, 1.3)
		M.portal(k, Vector3(0, 0.4, 1.9), 1.0, 1.95, BLUE, M.LIME, 1)
		M.picture(k, Vector3(0, 4.55, 1.96), 1.35, 6)
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3.ZERO, s * PI / 2), func() -> void: M.window(k, Vector3(0, 1.5, 2.3), 0.5, 1.1))
		M.stack(k, Vector3(1.3, 5.0, -0.9), 2.6, 0.7, M.BRICK, BRICKS, 0.6)
		k.mark("glow", Vector3(0, 2.0, 3.6), [7.0, 1.7]))
	k.inside(C.turned(Vector3(2.9, 0, 0.9)), func() -> void:       # a small hot oven
		M.block(k, 1.2, 1.2, 0.0, 0.8, M.BRICK, BRICKS, true)
		k.lathe(Vector3(0, 0.8, 0), [Vector2(0.55, 0), Vector2(0.55, 0.35), Vector2(0.35, 0.65), Vector2(0.14, 0.75), Vector2(0.14, 1.25)], M.BRICK, PLASTER, 12)
		k.plate(Vector3(0, 1.02, 0.56), X * 0.42, Y * 0.30, Color.BLACK, Kit.Stuff.EMBER)
		k.mark("smoke", Vector3(0, 2.1, 0), [0.35]))
	C.table(k, Vector3(1.0, 0, 2.3), 1.9, 0.7)
	for i in 5:
		var c: Color = [Color(0.10, 0.25, 0.60), Color(0.10, 0.52, 0.50), Color(0.66, 0.12, 0.10), Color(0.86, 0.80, 0.68), Color(0.20, 0.48, 0.24)][i]
		k.lathe(Vector3(0.3 + i * 0.35, 0.80, 2.3), [Vector2(0.13, 0), Vector2(0.14, 0.03), Vector2(0, 0.03)], M.LEAF, METAL, 10)
		k.lathe(Vector3(0.3 + i * 0.35, 0.825, 2.3), [Vector2(0.10, 0), Vector2(0, 0.025)], c, Kit.Stuff.PAINT, 10)
	k.mark("work", Vector3(0.9, 0, 3.0))


static func scribe(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.6, 0, -0.9)), func() -> void:
		C.plinth(k, 5.1, 5.2, 0.5)
		k.body = {"at": k.at, "w": 4.8, "d": 5.0, "h": 5.6, "ridge": 11.0, "base": 0.5, "paint": BLUE, "second": GOLD, "logs": Kit.LOGWOOD}
		M.block(k, 4.8, 5.0, 0.5, 3.1, M.LIME, Kit.Stuff.HEWN)
		M.rows(k, 4.8, 5.0, 0.5, 2.6, 1, {"every": 1.7, "h": 1.15})
		M.portal(k, Vector3(0, 0.5, 2.5), 1.05, 2.0, BLUE, M.LIME, 2)
		M.course(k, 4.8, 5.0, 3.1)
		k.inside(C.turned(Vector3(0, 3.2, 0)), func() -> void:
			P.storeys(k, 4.6, 4.8, 1, 7.6, {"paint": BLUE, "second": GOLD, "base": 0.0, "each": 2.6, "plinth": false, "head": "owl", "size": 1.1, "strip": 2, "comb": true, "blind": [0]})
			P.painted(k, 2.3, 2.7, 6.7, 2.4, BLUE, GOLD, 1)
			for i in 3:       # light on the desk is half the work
				C.window(k, Vector3((i - 1) * 1.4, 1.3, 2.57), GOLD, 0.85, 1.25, false))
		C.chimney(k, Vector3(0, 10.3, -1.2), 0.85, BLUE)
		k.mark("smoke", Vector3(0, 11.9, -1.2), [0.4])
		k.mark("glow", Vector3(0, 2.6, 4.6), [8.5, 1.8]))
	for i in 2:       # skins stretched in frames, scraped thin
		k.inside(Transform3D(Basis(Y, -0.25 - i * 0.15) * Basis(X, -0.14), Vector3(2.5 + i * 0.3, 0, 2.2 - i * 1.5)), func() -> void:
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(s * 0.62, 0, 0), Vector3(s * 0.62, 1.95, 0), 0.05, Kit.DARK, 5)
				k.beam(Vector3(-0.72, 0.98 + s * 0.78, 0), Vector3(0.72, 0.98 + s * 0.78, 0), 0.05, Kit.DARK, 5)
			k.carve(PackedVector2Array([Vector2(-0.46, 0.36), Vector2(-0.18, 0.46), Vector2(0.18, 0.46), Vector2(0.46, 0.36), Vector2(0.38, 0.95), Vector2(0.48, 1.58), Vector2(0.16, 1.48), Vector2(-0.16, 1.48), Vector2(-0.48, 1.58), Vector2(-0.38, 0.95)]), 0.02, Color(0.92, 0.86, 0.70), 0.0, Kit.Stuff.CLOTH, true)
			for q: Array in [[-0.46, 0.36], [0.46, 0.36], [0.48, 1.58], [-0.48, 1.58]]:
				k.beam(Vector3(q[0], q[1], 0), Vector3(signf(q[0]) * 0.62, 0.98 + signf(q[1] - 0.98) * 0.78, 0), 0.008, ROPE, 3, Kit.Stuff.WICKER, -1.0, false))
	C.table(k, Vector3(-2.9, 0, 2.7), 1.3, 0.7)
	open_book(k, Vector3(-2.9, 0.80, 2.7), 0.5)
	k.mark("work", Vector3(1.2, 0, 2.9))


static func open_book(k: Kit, at: Vector3, size: float) -> void:
	k.inside(C.turned(at), func() -> void:
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * size * 0.5, 0.03, 0), Vector3(size, 0.03, size * 1.35), Color(0.46, 0.14, 0.11), Kit.Stuff.CLOTH, Basis(Z, s * 0.10))
			k.box(Vector3(s * size * 0.48, 0.065, 0), Vector3(size * 0.90, 0.05, size * 1.22), Color(0.93, 0.89, 0.77), Kit.Stuff.CLOTH, Basis(Z, s * 0.10))
			if not k.far:
				for i in 7:
					k.box(Vector3(s * size * 0.48, 0.096 + size * 0.0, -size * 0.45 + i * size * 0.15), Vector3(size * 0.66, 0.004, size * 0.030), Color(0.14, 0.10, 0.09), Kit.Stuff.CLOTH, Basis(Z, s * 0.10)))


static func iconpainter(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -1.4)), func() -> void:
		C.hut(k, 4.0, 4.0, 3.0, 8.0, {"paint": RED, "second": BLUE, "base": 0.5, "head": "crane", "size": 1.0, "strip": 0, "medal": -1, "comb": true})
		P.painted(k, 2.0, 3.6, 7.2, 2.0, RED, GOLD, 1)
		C.door(k, Vector3(0, 0.5, 2.17), BLUE, 0.95, 1.8, RED)
		C.porch(k, Vector3(0, 0, 2.17), 1.8, 1.2, 0.5, RED, BLUE, 0, 2.0)
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * 2.17, 0, 0), s * PI / 2), func() -> void:
				for x: float in [-0.9, 0.9]:
					C.window(k, Vector3(x, 2.1, 0), BLUE, 0.66, 0.95, false))
		C.chimney(k, Vector3(0, 7.4, -1.0), 0.8, RED)
		k.mark("smoke", Vector3(0, 9.0, -1.0), [0.4])
		k.mark("glow", Vector3(0, 2.2, 4.6), [7.5, 1.7]))
	k.inside(C.turned(Vector3(-0.3, 0, 2.7), 0.06), func() -> void:       # boards that dry in the sun, gold first
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 1.9, -0.2, 0), Vector3(s * 1.9, 1.6, 0), 0.07, Kit.DARK, 6)
		for y: float in [0.45, 1.50]:
			k.box(Vector3(0, y, 0), Vector3(4.0, 0.07, 0.22), Kit.OLD)
		for i in 4:
			k.box(Vector3(-1.35 + i * 0.9, 0.97, -0.03), Vector3(0.56, 0.98, 0.06), M.LEAF * 0.8, Kit.Stuff.PLANK)
			M.picture(k, Vector3(-1.35 + i * 0.9, 0.97, 0.01), 0.90, i))
	C.table(k, Vector3(2.0, 0, 1.0), 0.9, 0.6)
	for i in 4:
		C.pot(k, Vector3(1.72 + i * 0.18, 0.78, 1.0), 0.07, 0.10, [RED, BLUE, M.LEAF, CREAM][i])
	k.mark("work", Vector3(-0.2, 0, 3.5))


## The great bird itself, wings spread; the one who flies hangs below it. It looks along +z, the hands hold on at the origin.
static func glider(k: Kit, _v: int) -> void:
	k.crook = 0.0
	var ribs := [[0.28, 0.95, -1.00, 0.55], [1.00, 1.28, -1.25, 0.86], [1.85, 1.34, -1.15, 1.02], [2.70, 1.10, -0.95, 0.98], [3.45, 0.62, -0.72, 0.80], [4.05, -0.06, -0.40, 0.58]]      # x, leading edge, trailing edge, y
	for s: float in [-1.0, 1.0]:
		for i in ribs.size():
			var r: Array = ribs[i]
			k.beam(Vector3(s * r[0], r[3], r[1]), Vector3(s * r[0], r[3] - 0.10, r[2]), 0.030, Kit.HONEY, 5, Kit.Stuff.LOG, 0.014)
			if i == 0:
				continue
			var q: Array = ribs[i - 1]
			k.beam(Vector3(s * q[0], q[3], q[1]), Vector3(s * r[0], r[3], r[1]), 0.042, Kit.DARK, 6, Kit.Stuff.LOG, 0.034)
			for side: float in [1.0, -1.0]:       # linen above, seen from below as well; the edge is cut in between the ribs
				var lift := Y * 0.012 * side
				var a := Vector3(s * q[0], q[3], q[1]) + lift
				var b := Vector3(s * r[0], r[3], r[1]) + lift
				var c := Vector3(s * r[0], r[3] - 0.10, r[2]) + lift
				var d := Vector3(s * q[0], q[3] - 0.10, q[2]) + lift
				var m := (c + d) * 0.5 + Vector3(0, 0.05, 0.24)
				var n := (a + b) * 0.5 + Y * 0.05
				var color := LINEN if i < 4 else RED
				var up := [Y * side, Y * side, Y * side, Y * side]
				if (s > 0.0) == (side > 0.0):
					k.quad(a, n, m, d, color, Kit.Stuff.CLOTH, up)
					k.quad(n, b, c, m, color, Kit.Stuff.CLOTH, up)
				else:
					k.quad(n, a, d, m, color, Kit.Stuff.CLOTH, up)
					k.quad(b, n, m, c, color, Kit.Stuff.CLOTH, up)
		k.beam(Vector3(s * 0.28, 0.55, 0.3), Vector3(s * 0.24, 0.0, 0.0), 0.028, Kit.DARK, 5)
		k.beam(Vector3(s * 1.85, 1.0, 0.2), Vector3(s * 0.24, 0.02, 0.0), 0.014, ROPE, 4, Kit.Stuff.WICKER)
		k.beam(Vector3(s * 0.28, 0.55, -0.95), Vector3(s * 0.55, 0.52, -2.75), 0.026, Kit.HONEY, 5)
		for side: float in [1.0, -1.0]:       # the tail opens like a fan
			var l := Y * 0.012 * side
			var t := [Vector3(0, 0.56, -0.9) + l, Vector3(0, 0.56, -2.85) + l, Vector3(s * 0.62, 0.52, -2.75) + l, Vector3(s * 0.28, 0.55, -0.95) + l]
			if (s > 0.0) != (side > 0.0):
				t.reverse()
			k.quad(t[0], t[3], t[2], t[1], RED, Kit.Stuff.CLOTH, [Y * side, Y * side, Y * side, Y * side])
	k.beam(Vector3(-0.30, 0, 0), Vector3(0.30, 0, 0), 0.032, Kit.DARK, 6)
	k.beam(Vector3(0, 0.56, 1.2), Vector3(0, 0.54, -2.8), 0.045, Kit.DARK, 6)
	k.inside(Transform3D(Basis(Y, -PI / 2), Vector3(0, 0.52, 1.15)), func() -> void: C._head(k, Vector3.ZERO, "crane", 0.62, GOLD, 1.0))


static func wingmaker(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-1.9, 0, -1.3)), func() -> void:
		C.hut(k, 4.8, 4.6, 3.4, 9.0, {"paint": BLUE, "second": RED, "base": 0.4, "head": "crane", "size": 1.5, "strip": 2, "medal": -1, "comb": true})
		P.painted(k, 2.4, 3.9, 8.1, 2.3, BLUE, GOLD, 1)
		C.door(k, Vector3(0, 0.4, 2.47), RED, 2.3, 2.7, BLUE)       # wide enough for a wing
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * 2.57, 0, 0), s * PI / 2), func() -> void: C.window(k, Vector3(0, 2.1, 0), RED, 0.8, 0.9))
		C.chimney(k, Vector3(0, 8.4, -1.2), 0.8, BLUE)
		k.mark("smoke", Vector3(0, 10.0, -1.2), [0.4])
		k.mark("glow", Vector3(0, 2.4, 4.4), [8.0, 1.7]))
	k.inside(C.turned(Vector3(1.0, 1.05, 2.1), -0.35), func() -> void: glider(k, 0))
	for q: Array in [[-0.6, 1.4], [2.7, 1.8], [1.5, 3.4]]:
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(q[0] + s * 0.35, 0, q[1]), Vector3(q[0], 1.25, q[1]), 0.05, Kit.DARK, 5)
	C.rack(k, Vector3(3.4, 0, -1.6), 2.4, "pelt", 0.4)
	for i in 5:
		k.beam(Vector3(4.2, 0.10 + i * 0.03, -0.2 + i * 0.14), Vector3(1.4, 0.10 + i * 0.03, -0.5 + i * 0.14), 0.045, k.tint(Kit.HONEY), 5, Kit.Stuff.BIRCH)
	k.mark("work", Vector3(-0.3, 0, 2.5))


## A hole in the hill, propped with oak, and a windlass over the shaft.
static func mine(k: Kit, _v: int) -> void:
	for b: Array in [[-2.6, 1.0, -2.3, 4.6, 4.4, 3.6], [0.4, 1.4, -2.9, 5.2, 5.0, 3.0], [3.1, 0.7, -2.0, 3.6, 3.4, 3.6], [-0.9, 2.6, -2.9, 4.4, 2.6, 2.6]]:
		k.blob(Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5]), k.tint(Color(0.52, 0.48, 0.43), 0.08), Kit.Stuff.ROCK, 0.13, 7, 12)
	k.blob(Vector3(0.2, 3.3, -2.9), Vector3(6.6, 1.5, 2.9), Color(0.48, 0.56, 0.30), Kit.Stuff.MOSS, 0.12, 5, 12)
	k.inside(C.turned(Vector3(-0.9, 0, -0.5)), func() -> void:       # the way in
		k.quad(Vector3(-0.9, 2.1, 0.02), Vector3(0.9, 2.1, 0.02), Vector3(0.9, -0.1, 0.02), Vector3(-0.9, -0.1, 0.02), Color(0.03, 0.03, 0.03), PLASTER)
		for i in 3:
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(s * 1.0, -0.3, i * 0.55), Vector3(s * 0.85, 2.2, i * 0.55), 0.15, k.tint(Kit.LOGWOOD), 7)
			k.beam(Vector3(-1.25, 2.3, i * 0.55), Vector3(1.25, 2.3, i * 0.55), 0.17, k.tint(Kit.LOGWOOD), 7)
		for i in 4:
			k.box(Vector3(-0.9 + i * 0.6, 2.52, 0.55), Vector3(0.52, 0.09, 1.6), k.tint(Kit.OLD))
		for s: float in [-1.0, 1.0]:       # rails of wood for the truck
			k.beam(Vector3(s * 0.38, 0.06, -0.2), Vector3(s * 0.38, 0.06, 4.2), 0.055, k.tint(Kit.DARK), 5)
		for i in 7:
			k.box(Vector3(0, 0.0, 0.2 + i * 0.62), Vector3(1.2, 0.08, 0.16), k.tint(Kit.OLD))
		k.box(Vector3(0, 0.62, 2.8), Vector3(0.95, 0.62, 1.35), Kit.OLD, Kit.Stuff.BOARDS)
		k.blob(Vector3(0, 0.95, 2.8), Vector3(0.85, 0.5, 1.2), Color(0.40, 0.24, 0.16), Kit.Stuff.ROCK, 0.18, 4, 8)
		for q: Array in [[-0.5, 2.35], [0.5, 2.35], [-0.5, 3.25], [0.5, 3.25]]:
			V.wheel(k, Vector3(q[0], 0.26, q[1]), 0.22)
		k.mark("glow", Vector3(0, 1.7, 1.6), [5.0, 1.6])
		k.mark("fire", Vector3(1.25, 1.9, 1.5), [0.20, 6.0, 1.3]))
	k.inside(C.turned(Vector3(2.7, 0, 1.5), 0.3), func() -> void:       # the shaft
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 0.95, 0.2, -0.85), Vector3(s * 0.95, 0.2, 0.85), 0.15, k.tint(Kit.LOGWOOD), 7)
			k.beam(Vector3(-1.1, 0.34, s * 0.75), Vector3(1.1, 0.34, s * 0.75), 0.15, k.tint(Kit.LOGWOOD), 7)
			C.post(k, Vector3(s * 0.95, 0.2, 0), 1.9, RED, 0.10)
		k.quad(Vector3(-0.8, 0.22, -0.65), Vector3(0.8, 0.22, -0.65), Vector3(0.8, 0.22, 0.65), Vector3(-0.8, 0.22, 0.65), Color(0.03, 0.03, 0.03), PLASTER)
		k.beam(Vector3(-1.15, 1.45, 0), Vector3(1.15, 1.45, 0), 0.15, k.tint(Kit.LOGWOOD), 8)
		k.beam(Vector3(0, 1.45, 0.1), Vector3(0, 0.55, 0.1), 0.02, ROPE, 4, Kit.Stuff.WICKER, -1.0, false)
		C.barrel(k, Vector3(0, 0.30, 0.1), 0.22, 0.34, true)
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 1.15, 1.45, 0), Vector3(s * 1.15, 1.0, 0.2), 0.035, Kit.DARK, 5)
		k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void: C.saddle(k, 1.2, 2.1, 3.3, -1.5, 1.5)))
	k.blob(Vector3(-3.5, 0.35, 2.3), Vector3(2.0, 1.3, 1.7), Color(0.42, 0.26, 0.18), Kit.Stuff.ROCK, 0.18, 5, 10)
	k.blob(Vector3(-2.6, 0.2, 3.2), Vector3(1.3, 0.8, 1.1), Color(0.46, 0.29, 0.20), Kit.Stuff.ROCK, 0.2, 4, 9)
	k.mark("work", Vector3(0.6, 0, 2.4))


## The river swings a hammer no man could lift.
static func hammermill(k: Kit, _v: int) -> void:
	C.deck(k, 9.0, -2.2, 5.6)
	k.inside(C.turned(Vector3(-1.3, 0, 0.8)), func() -> void:
		M.block(k, 5.8, 5.2, -3.6, 3.4, M.GREY, Kit.Stuff.WALL)
		k.body = {"at": k.at, "w": 5.8, "d": 5.2, "h": 3.4, "ridge": 8.2, "base": 0.0, "paint": RED, "second": BLUE, "logs": M.GREY}
		for q in 2:
			k.inside(C.turned(Vector3.ZERO, q * PI), func() -> void: M.gable(k, 2.9, 3.4, 8.1, 2.6, M.GREY, Kit.Stuff.WALL))
		var line := C.saddle(k, 3.4, 2.7, 8.2, -3.1, 3.3)
		C.trim(k, line, 3.34, RED, 0, 0.30)
		C.finial(k, Vector3(0, 8.25, 3.3), "horse", 1.1, RED)
		C.door(k, Vector3(-0.6, 0.1, 2.6), RED, 1.9, 2.4, BLUE)
		M.window(k, Vector3(1.8, 1.2, 2.6), 0.6, 1.2)
		M.twin(k, Vector3(0, 4.5, 2.6), 1.1, 1.5)
		k.inside(C.turned(Vector3.ZERO, -PI / 2), func() -> void:
			for x: float in [-1.3, 1.3]:
				M.window(k, Vector3(x, 1.3, 2.9), 0.55, 1.2))
		M.stack(k, Vector3(2.0, 4.0, -1.3), 5.6, 1.1, M.BRICK, BRICKS, 1.1)
		k.mark("glow", Vector3(-0.6, 1.7, 4.4), [9.5, 2.1]))
	k.mark("wheel", Vector3(-1.3, 0.75, -2.95))
	k.beam(Vector3(-1.3, 0.75, -1.6), Vector3(-1.3, 0.75, -4.0), 0.17, k.tint(Kit.DARK), 9)
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(-1.3 + s * 0.55, -3.0, -3.85), Vector3(-1.3 + s * 0.12, 1.25, -3.85), 0.15, k.tint(Kit.DARK), 7)
	k.inside(C.turned(Vector3(3.1, 0, 0.6)), func() -> void:       # the hammer under its own roof
		V.shed(k, 2.5, 3.8, 2.6, 3.5, {"paint": RED, "strip": 1, "posts": 2, "back": false})
		k.beam(Vector3(0, 1.35, -1.7), Vector3(0, 1.15, 0.85), 0.16, k.tint(Kit.LOGWOOD), 8)
		k.box(Vector3(0, 1.05, 0.85), Vector3(0.48, 1.0, 0.52), Kit.IRON, METAL)
		k.beam(Vector3(0, -0.2, 0.85), Vector3(0, 0.45, 0.85), 0.42, k.tint(Kit.DARK), 9)
		k.box(Vector3(0, 0.50, 0.85), Vector3(0.40, 0.14, 0.46), Kit.IRON * 1.3, METAL)
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 0.45, -0.2, -0.5), Vector3(s * 0.45, 2.0, -0.5), 0.13, k.tint(Kit.DARK), 7))
	for i in 9:
		k.box(Vector3(1.5 + (i % 3) * 0.16, 0.07 + i / 3 * 0.11, 4.7), Vector3(0.13, 0.10, 0.9), Kit.IRON * 1.2, METAL)
	k.blob(Vector3(-3.9, 0.3, 4.6), Vector3(1.1, 0.9, 1.0), Color(0.10, 0.10, 0.11), Kit.Stuff.ROCK, 0.2, 4, 8)
	C.barrel(k, Vector3(0.6, 0, 4.9), 0.34, 0.8, true)
	k.mark("work", Vector3(2.3, 0, 3.6))


static func coin(k: Kit, at: Vector3, r: float, color := M.LEAF) -> void:
	k.beam(at, at + Z * r * 0.14, r, color, 20, METAL)
	k.inside(C.turned(at + Z * r * 0.15), func() -> void:
		M.ring(k, r * 0.1, r * 0.1, 0.001, 0.001, color)
		for i in 16:
			var a := TAU * i / 16.0
			k.blob(Vector3(cos(a) * r * 0.84, sin(a) * r * 0.84, 0), Vector3.ONE * r * 0.13, color * 0.8, METAL, 0.0, 3, 5)
		k.inside(Transform3D(Basis.from_scale(Vector3.ONE * r * 0.92), Vector3(-r * 0.16, -r * 0.55, 0)), func() -> void: k.carve(C._moved(C.HEADS.crane, Vector2.ZERO), 0.05, color * 0.72, 0.0, METAL)))


## Thick walls, small windows, one door of iron. A coin as large as a shield hangs over it.
static func mint(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -0.9)), func() -> void:
		M.house(k, 5.6, 5.0, 4.4, 9.4, {"wall": M.LIME, "stuff": Kit.Stuff.ASHLAR, "base": 0.7, "paint": RED, "second": GOLD, "quoins": true, "trim": Color(0.94, 0.90, 0.80)})
		M.portal(k, Vector3(0, 0.7, 2.5), 1.1, 2.0, Kit.IRON, M.LIME, 3)
		for s: float in [-1.0, 1.0]:
			barred(k, Vector3(s * 2.0, 1.9, 2.5))
			barred(k, Vector3(s * 1.7, 3.9, 2.5))
			k.inside(C.turned(Vector3.ZERO, s * PI / 2), func() -> void:
				for x: float in [-1.4, 1.4]:
					barred(k, Vector3(x, 2.1, 2.8))
				for x: float in [-2.2, 0.0, 2.2]:
					M.buttress(k, Vector3(x, 0, 2.8), 0.6, 0.55, 4.2))
		coin(k, Vector3(0, 6.35, 2.52), 0.85)
		M.stack(k, Vector3(1.5, 6.0, -1.3), 3.6, 0.95, M.BRICK, BRICKS, 0.8)
		M.steps(k, Vector3(0, 0, 2.95), 2.2, 0.7)
		k.mark("glow", Vector3(0, 2.6, 5.0), [8.0, 1.7]))
	C.table(k, Vector3(-2.3, 0, 2.9), 1.5, 0.8)
	for i in 4:
		k.lathe(Vector3(-2.8 + i * 0.3, 0.80, 2.9), [Vector2(0.09, 0), Vector2(0.09, 0.05 + 0.05 * (i % 3)), Vector2(0, 0.06 + 0.05 * (i % 3))], Color(0.80, 0.80, 0.78), METAL, 10)
	V.crate(k, Vector3(2.5, 0, 2.8), 0.7, 0.2)
	k.mark("work", Vector3(-1.2, 0, 3.4))


static func barred(k: Kit, at: Vector3, w := 0.42, h := 0.7) -> void:
	M.window(k, at - Y * h * 0.5, w, h)
	if k.far:
		return
	for i in 3:
		k.beam(at + Vector3((i - 1) * w * 0.3, -h * 0.5, 0.10), at + Vector3((i - 1) * w * 0.3, h * 0.48, 0.10), 0.018, Kit.IRON, 4, METAL)
	k.beam(at + Vector3(-w * 0.5, 0, 0.11), at + Vector3(w * 0.5, 0, 0.11), 0.018, Kit.IRON, 4, METAL)


static func bellfounder(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-1.2, 0, -1.5)), func() -> void:       # the furnace
		V.shed(k, 4.6, 3.6, 3.0, 4.2, {"paint": RED, "strip": 3, "posts": 3})
		M.block(k, 2.0, 1.7, -0.2, 1.8, M.BRICK, BRICKS, true)
		k.lathe(Vector3(0, 1.8, 0), [Vector2(0.85, 0), Vector2(0.80, 0.45), Vector2(0.50, 0.85), Vector2(0.34, 1.0)], M.BRICK, PLASTER, 12)
		M.ring(k, 0.6, 0.75, 0.16, 0.18, M.LIME, 0.0, BRICKS, 0.84)
		k.inside(C.turned(Vector3(0, 0.25, 0.88)), func() -> void: k.carve(M.arch(0.6, 0.75), 0.0, Color.BLACK, 0.0, Kit.Stuff.EMBER))
		M.stack(k, Vector3(0, 2.5, -0.3), 3.6, 0.7, M.BRICK, BRICKS, 1.0)
		k.mark("glow", Vector3(0, 1.1, 2.2), [8.5, 2.3]))
	k.inside(C.turned(Vector3(1.5, 0, 1.7), -0.25), func() -> void:       # one that is ready, still in its pit
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 1.35, -0.3, -0.7), Vector3(s * 1.15, 3.1, 0), 0.13, k.tint(Kit.LOGWOOD), 7)
			k.beam(Vector3(s * 1.35, -0.3, 0.7), Vector3(s * 1.15, 3.1, 0), 0.13, k.tint(Kit.LOGWOOD), 7)
		k.beam(Vector3(-1.5, 3.1, 0), Vector3(1.5, 3.1, 0), 0.16, k.tint(Kit.DARK), 8)
		bell(k, Vector3(0, 2.75, 0), 0.82)
		k.lathe(Vector3.ZERO, [Vector2(1.25, 0.10), Vector2(1.05, 0.14), Vector2(0.95, -0.1), Vector2(0, -0.12)], Color(0.40, 0.30, 0.22), PLASTER, 12))
	k.lathe(Vector3(-2.7, 0, 1.9), [Vector2(0.62, 0), Vector2(0.58, 0.2), Vector2(0.44, 0.75), Vector2(0.34, 1.05), Vector2(0, 1.2)], Color(0.60, 0.46, 0.34), PLASTER, 12)       # the clay that will be the next one
	k.lathe(Vector3(-1.4, 0, 2.5), [Vector2(0.36, 0), Vector2(0.32, 0.16), Vector2(0.24, 0.46), Vector2(0, 0.66)], Color(0.60, 0.46, 0.34), PLASTER, 10)
	for i in 4:
		k.box(Vector3(-3.2 + (i % 2) * 0.35, 0.08 + i / 2 * 0.14, 3.0), Vector3(0.30, 0.13, 0.7), Color(0.66, 0.38, 0.24), METAL)
	k.mark("work", Vector3(-0.3, 0, 1.5))


# --- trade -------------------------------------------------------------------------

## Merchants who know the sea build here: an arcade below, writing rooms above, goods under the roof.
static func tradehouse(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.9, 0, -0.9)), func() -> void:
		M.house(k, 8.0, 6.6, 8.6, 15.4, {"wall": M.BRICK, "stuff": BRICKS, "gable": "steps", "base": 0.5, "paint": RED, "second": GOLD})
		for y: float in [3.9, 6.6]:
			M.course(k, 8.0, 6.6, y, 0.24, 0.12)
		M.blind_belt(k, -4.0, 4.0, 8.0 - 0.1, 1.0, 0.66)
		k.inside(C.turned(Vector3(0, 0, 3.3)), func() -> void:
			for i in 4:
				M.twin(k, Vector3(-2.85 + i * 1.9, 4.5, 0), 1.0, 1.6)
				M.window(k, Vector3(-2.85 + i * 1.9, 7.0 - 0.15, 0), 0.5, 0.85)
			M.window(k, Vector3(-1.1, 9.9, 0.06), 0.55, 1.2)
			M.window(k, Vector3(1.1, 9.9, 0.06), 0.55, 1.2)
			C.door(k, Vector3(0, 12.0, 0.06), BLUE, 1.0, 1.4, RED)
			k.beam(Vector3(0, 14.0, -0.4), Vector3(0, 14.0, 1.6), 0.12, Kit.DARK, 7)
			k.beam(Vector3(0, 13.9, 1.4), Vector3(0, 9.2, 1.4), 0.022, ROPE, 4, Kit.Stuff.WICKER, -1.0, false)
			k.box(Vector3(0, 8.85, 1.4), Vector3(0.9, 0.7, 0.7), Color(0.72, 0.62, 0.46), Kit.Stuff.CLOTH)
			M.portal(k, Vector3(0, 0.5, 0), 1.5, 2.6, BLUE, M.LIME, 2)
			for x: float in [-2.7, 2.7]:
				M.window(k, Vector3(x, 1.3, 0), 0.8, 1.5)
			k.box(Vector3(0, 0.22, 0.95), Vector3(8.3, 0.56, 2.0), M.GREY, Kit.Stuff.SLABS)
			M.arcade(k, -4.0, 4.0, 0.5, 3.0, 1.72, 5, M.BRICK, BRICKS)
			k.box(Vector3(0, 3.56, 0.95), Vector3(8.4, 0.16, 2.1), M.LIME, Kit.Stuff.SLABS)
			C.railing(k, Vector3(-4.1, 3.64, 1.9), Vector3(4.1, 3.64, 1.9), RED, 0.85)
			M.steps(k, Vector3(0, 0, 1.95), 3.0, 0.5))
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3.ZERO, s * PI / 2), func() -> void:
				for x: float in [-1.9, 0.0, 1.9]:
					M.window(k, Vector3(x, 1.4, 4.0), 0.55, 1.35)
					M.window(k, Vector3(x, 4.6, 4.0), 0.55, 1.35))
		M.stack(k, Vector3(2.6, 9.6, -1.9), 3.8)
		k.mark("glow", Vector3(0, 2.8, 6.2), [11.0, 1.9])
		k.mark("door", Vector3(0, 0, 6.4)))
	k.inside(C.turned(Vector3(4.7, 0, 1.4)), func() -> void:       # colours of a far harbour
		C.post(k, Vector3.ZERO, 5.6, RED, 0.12)
		for side: float in [1.0, -1.0]:
			k.quad(Vector3(0.1 * side, 5.4, 0), Vector3(0.1 * side + 0.02, 5.4, 1.9), Vector3(0.1 * side + 0.02, 3.5, 1.7), Vector3(0.1 * side, 3.6, 0), BLUE, Kit.Stuff.WOVEN) if side < 0.0 else k.quad(Vector3(0.12, 5.4, 1.9), Vector3(0.1, 5.4, 0), Vector3(0.1, 3.6, 0), Vector3(0.12, 3.5, 1.7), BLUE, Kit.Stuff.WOVEN))
	for i in 3:
		V.crate(k, Vector3(-5.1 + (i % 2) * 0.85, i / 2 * 0.72, 3.6 + (i % 2) * 0.3), 0.75, 0.15 * i)
	for i in 3:
		C.barrel(k, Vector3(3.5 + i * 0.72, 0, 3.9), 0.32, 0.85)
	V.cart(k, Vector3(1.4, 0, 4.1), 1.45)
	k.mark("work", Vector3(-2.4, 0, 3.9))


## A court with arches on all sides, water in the middle, a gate covered with stars.
static func caravanserai(k: Kit, _v: int) -> void:
	const HALF := 6.4
	const IN := 3.9
	const H := 3.5
	k.body = {"at": k.at, "w": HALF * 2, "d": HALF * 2, "h": H, "ridge": H, "base": 0.0, "paint": BLUE, "logs": M.LIME}
	M.on_walls(k, HALF * 2.0, HALF * 2.0, func(q: int, long: float) -> void:       # outside
		M.face(k, Vector3(-long * 0.5, -1.2, 0), Vector3(long * 0.5, -1.2, 0), H + 1.9, M.CHALK, PLASTER)
		if q > 0:
			for i in 4:
				barred(k, Vector3((i - 1.5) * 3.0, 2.3, 0), 0.4, 0.6)
		for i in 3:
			if q > 0 or i != 1:
				M.buttress(k, Vector3((i - 1) * long * 0.47, 0, 0), 0.8, 0.5, H)
		k.box(Vector3(0, H + 0.34, -0.17), Vector3(long, 0.74, 0.34), M.CHALK, PLASTER)
		k.box(Vector3(0, H + 0.74, -0.15), Vector3(long + 0.1, 0.14, 0.5), M.LIME, Kit.Stuff.SLABS))
	for q in 4:
		k.inside(C.turned(Vector3.ZERO, q * PI / 2), func() -> void:       # inside
			k.inside(C.turned(Vector3(0, 0, -IN)), func() -> void:
				M.arcade(k, -IN, IN, 0.0, H, 0.0, 4, M.CHALK, PLASTER, 0.28)
				k.quad(Vector3(-IN, H, -2.3), Vector3(IN, H, -2.3), Vector3(IN, 0, -2.3), Vector3(-IN, 0, -2.3), M.CHALK * 0.82, PLASTER)
				M.face(k, Vector3(-IN, H, 0.22), Vector3(IN, H, 0.22), 0.5, M.CHALK, PLASTER)
				if q % 2:
					V.trough(k, Vector3(0, 0, 0.55), 3.6))
			k.quad(Vector3(-HALF, H + 0.02, -HALF), Vector3(HALF, H + 0.02, -HALF), Vector3(IN, H + 0.02, -IN), Vector3(-IN, H + 0.02, -IN), M.LIME * 0.95, Kit.Stuff.SLABS))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			M.round_wall(k, Vector3(sx * HALF, -1.2, sz * HALF), 0.95, H + 2.5, M.CHALK, PLASTER, 12, 0.8)
			M.cap(k, Vector3(sx * HALF, H + 1.3, sz * HALF), 0.84, "bowl", M.GLAZE, Kit.Stuff.TILE, 12)
	k.inside(C.turned(Vector3(0, 0, HALF)), func() -> void:       # the gate
		M.block(k, 5.0, 1.5, -1.0, 6.6, M.LIME, Kit.Stuff.HEWN, true)
		k.inside(C.turned(Vector3(0, 0, 0.76)), func() -> void:
			M.tiled(k, Vector3(0, 3.7, 0.0), 4.4, 5.3, 1.1)
			k.carve(M.arch(2.9, 4.9, 0.25), 0.0, M.CHALK, 0.05, PLASTER)
			M.ring(k, 2.9, 4.9, 0.26, 0.20, M.LIME, 0.25)
			M.portal(k, Vector3(0, 0, 0.06), 1.9, 3.3, BLUE, M.LIME, 1, 0.25)
			k.box(Vector3(0, 6.45, 0.02), Vector3(5.1, 0.26, 0.26), M.LIME, Kit.Stuff.SLABS)
			M.band(k, Vector3(-2.0, 5.55, 0.02), Vector3(2.0, 5.55, 0.02), 0.5, Z, 1))
		M.merlons(k, Vector3(-2.5, 6.6, 0.5), Vector3(2.5, 6.6, 0.5), 0.3, M.LIME, Kit.Stuff.HEWN, 0.84, 0.5)
		k.mark("glow", Vector3(0, 3.0, 3.0), [10.0, 1.9]))
	k.lathe(Vector3.ZERO, [Vector2(1.25, -0.2), Vector2(1.25, 0.55), Vector2(0.95, 0.55), Vector2(0.95, 0.2)], M.LIME, Kit.Stuff.SLABS, 8)
	k.lathe(Vector3.ZERO, [Vector2(1.0, 0.40), Vector2(0, 0.405)], M.WATER, Kit.Stuff.WATER, 10)
	for i in 5:       # bales that have come further than anyone here
		k.box(Vector3(-2.4 + (i % 3) * 0.95, 0.35 + i / 3 * 0.62, 2.3), Vector3(0.85, 0.60, 0.65), [Color(0.56, 0.18, 0.14), Color(0.20, 0.34, 0.48), Color(0.70, 0.54, 0.26)][i % 3], Kit.Stuff.WOVEN)
	for i in 3:
		C.sack(k, Vector3(2.3 + i * 0.45, 0, 2.5 - i * 0.5), 0.55)
	k.mark("glow", Vector3(0, 2.0, 0), [9.0, 1.3])
	k.mark("work", Vector3(1.2, 0, 1.9))


# --- war ---------------------------------------------------------------------------

## The passage runs along z, 4 m wide; the enemy comes from +z.
static func stonegate(k: Kit, _v: int) -> void:
	for s: float in [-1.0, 1.0]:
		k.inside(C.turned(Vector3(s * 3.0, 0, 0)), func() -> void:
			M.block(k, 2.05, 4.6, -1.4, 7.4, M.LIME, Kit.Stuff.HEWN, true)
			M.round_wall(k, Vector3(0, -1.4, 2.0), 1.30, 8.8, M.LIME, Kit.Stuff.HEWN, 14, 1.22)
			k.lathe(Vector3(0, 7.2, 2.0), [Vector2(1.2, -0.3), Vector2(1.55, 0.15), Vector2(1.55, 0.3), Vector2(0, 0.3)], M.LIME, Kit.Stuff.SLABS, 14)
			for i in 7:
				var a := -0.35 + i * PI / 5.0 - PI * 0.1
				k.inside(C.turned(Vector3(0, 7.5, 2.0), a - PI / 2 + 0.3), func() -> void: k.box(Vector3(0, 0.55, 1.40), Vector3(0.52, 1.1, 0.30), k.tint(M.LIME, 0.06), Kit.Stuff.HEWN))
			C.tent(k, 8, 1.25, 8.2, 12.6, M.TILE, Kit.Stuff.TILE)
			C.spear(k, Vector3(0, 12.5, 0), 1.2, GOLD)
			for y: float in [2.6, 5.0]:
				k.inside(C.turned(Vector3(0, y, 2.0)), func() -> void: M.window(k, Vector3(0, 0, 1.25), 0.20, 1.05, M.LIME, 0.0, false))
				k.inside(C.turned(Vector3(0, y, 0), PI), func() -> void: M.window(k, Vector3(0, 0, 2.3), 0.34, 1.0)))
		k.mark("top", Vector3(s * 3.0, 7.5, 2.5))
		k.mark("fire", Vector3(s * 1.75, 2.9, 3.45), [0.30, 8.0, 1.8])
	for z: float in [2.1, -2.1]:       # an arch towards the field and one towards the town
		k.inside(C.turned(Vector3.ZERO, 0.0 if z > 0.0 else PI), func() -> void:
			var head := Array(M.arch(3.7, 4.3, 0.0, 4 if k.far else 10)).slice(2)
			head.reverse()
			k.inside(C.turned(Vector3(0, 0, 2.0)), func() -> void:
				k.carve(PackedVector2Array([Vector2(-2.05, 7.0), Vector2(-2.05, 2.45)] + head + [Vector2(2.05, 2.45), Vector2(2.05, 7.0)]), 0.7, M.LIME, 0.0, Kit.Stuff.HEWN, true)
				M.ring(k, 3.7, 4.3, 0.34, 0.12, Color(0.94, 0.89, 0.78), 0.0, Kit.Stuff.HEWN, 0.35)
				C.disc(k, Vector3(0, 5.75, 0.36), 0.66, RED if z > 0.0 else BLUE, 0 if z > 0.0 else 1, 0.10)
				for s: float in [-1.0, 1.0]:
					M.window(k, Vector3(s * 1.45, 5.2, 0.35), 0.26, 0.95, M.LIME, 0.0, false))
			M.merlons(k, Vector3(-2.0, 7.0, 2.15), Vector3(2.0, 7.0, 2.15), 0.36))
	k.box(Vector3(0, 6.9, 0), Vector3(4.1, 0.2, 4.2), M.GREY, Kit.Stuff.SLABS)
	k.quad(Vector3(-1.9, 4.45, 1.7), Vector3(1.9, 4.45, 1.7), Vector3(1.9, 4.45, -1.7), Vector3(-1.9, 4.45, -1.7), M.GREY, Kit.Stuff.HEWN)
	for i in 7:       # the grate, drawn up
		k.box(Vector3(-1.62 + i * 0.54, 3.65, 1.25), Vector3(0.11, 1.5, 0.11), Kit.DARK)
	for y: float in [3.15, 3.75]:
		k.box(Vector3(0, y, 1.25), Vector3(3.6, 0.11, 0.09), Kit.IRON, METAL)
	for s: float in [-1.0, 1.0]:
		k.inside(Transform3D(Basis(Y, s * 1.45), Vector3(s * 1.92, 0, -1.3)), func() -> void:
			k.box(Vector3(-s * 0.95, 1.6, 0), Vector3(1.9, 3.1, 0.16), Kit.OLD, Kit.Stuff.BOARDS)
			for y: float in [0.5, 1.6, 2.7]:
				k.box(Vector3(-s * 0.95, y, 0.10), Vector3(1.8, 0.14, 0.05), Kit.IRON, METAL))


static func stonetower(k: Kit, v: int) -> void:       # v 1: one whose door is inside a castle
	M.round_wall(k, Vector3(0, -1.4, 0), 2.75, 2.6, M.GREY, Kit.Stuff.WALL, 18, 2.45)
	M.round_wall(k, Vector3(0, 1.2, 0), 2.40, 8.4, M.LIME, Kit.Stuff.HEWN, 18, 2.20)
	k.lathe(Vector3(0, 5.2, 0), [Vector2(2.36, 0), Vector2(2.48, 0.06), Vector2(2.48, 0.2), Vector2(2.30, 0.26)], M.LIME, Kit.Stuff.SLABS, 18)
	k.lathe(Vector3(0, 9.0, 0), [Vector2(2.20, 0), Vector2(2.75, 0.55), Vector2(2.75, 0.72), Vector2(0, 0.73)], M.LIME, Kit.Stuff.SLABS, 18)
	for i in 12:
		k.inside(C.turned(Vector3(0, 9.7, 0), TAU * i / 12.0), func() -> void:
			k.box(Vector3(0, 0.24, 2.58), Vector3(1.40, 0.5, 0.34), M.LIME, Kit.Stuff.HEWN)
			k.box(Vector3(0, 0.86, 2.58), Vector3(0.74, 0.8, 0.34), k.tint(M.LIME, 0.06), Kit.Stuff.HEWN)
			k.box(Vector3(0.0, -0.62, 2.36), Vector3(0.26, 0.55, 0.5), M.LIME, Kit.Stuff.SLABS))
	for i in 8:
		var a := TAU * i / 8.0
		k.beam(Vector3(cos(a) * 1.9, 9.7, sin(a) * 1.9), Vector3(cos(a) * 1.9, 12.0, sin(a) * 1.9), 0.10, k.tint(Kit.LOGWOOD), 6)
	C.tent(k, 8, 2.95, 11.8, 16.6, M.TILE, Kit.Stuff.TILE)
	C.spear(k, Vector3(0, 16.5, 0), 1.4, GOLD)
	for i in 4:
		for y: float in [3.0, 6.6]:
			k.inside(C.turned(Vector3(0, y, 0), i * PI / 2 + (PI / 4 if y > 5.0 else 0.0)), func() -> void:
				if y > 5.0 or i != 0:
					M.window(k, Vector3(0, 0, 2.32 - (y - 1.2) * 0.022), 0.24, 1.1, M.LIME, 0.0, false))
	k.beam(Vector3(0, 9.45, 2.5), Vector3(0, 10.0, 3.75), 0.06, Kit.IRON, 6, METAL)       # the watch fire hangs outside, away from the beams
	k.lathe(Vector3(0, 9.95, 3.75), [Vector2(0.18, 0), Vector2(0.44, 0.42), Vector2(0.36, 0.42), Vector2(0, 0.2)], Kit.IRON, METAL, 8)
	k.mark("fire", Vector3(0, 10.25, 3.75), [0.5, 13.0, 2.4])
	if v == 0:
		M.portal(k, Vector3(0, 0.2, 2.50), 1.0, 2.0, BLUE, M.LIME, 1)
		M.steps(k, Vector3(0, 0, 2.6), 1.5, 0.2)
	for i in 5:
		var a := (i - 2) * 0.55
		k.mark("top", Vector3(sin(a) * 2.15, 9.75, cos(a) * 2.15))


## No wood, no straw, and the next house far away. What is cooked here burns on water.
static func firehouse(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.5, 0, -0.9)), func() -> void:
		k.body = {"at": k.at, "w": 5.4, "d": 4.6, "h": 2.9, "ridge": 5.0, "base": 0.0, "paint": RED, "logs": M.GREY}
		M.block(k, 5.4, 4.6, -1.0, 2.9, M.GREY, Kit.Stuff.WALL)
		M.course(k, 5.4, 4.6, 2.9, 0.24, 0.16)
		k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void: M.vault(k, 2.3, 3.0, -2.7, 2.7, M.LEAD, METAL, 0.75))
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3.ZERO, s * PI / 2), func() -> void:
				M.lunette(k, 0, 2.95, 4.6, 2.72, M.GREY, Kit.Stuff.WALL, 0.24, -0.25)
				barred(k, Vector3(0, 1.8, 2.7)))
			M.buttress(k, Vector3(s * 2.4, 0, 2.3), 0.7, 0.7, 2.9, M.GREY, Kit.Stuff.WALL)
		M.portal(k, Vector3(0, 0, 2.3), 1.3, 2.1, Kit.IRON, M.LIME, 2)
		k.blob(Vector3(0, 3.55, 2.20), Vector3(1.0, 1.0, 0.3), RED, Kit.Stuff.PAINT, 0.0, 6, 10)
		flame(k, Vector3(0, 3.20, 2.38), 0.75)
		for x: float in [-1.5, 1.5]:
			M.stack(k, Vector3(x, 4.2, -0.9), 2.4, 0.7, M.BRICK, BRICKS, 0.7)
		k.mark("glow", Vector3(0, 1.8, 4.0), [7.5, 2.0]))
	k.inside(C.turned(Vector3(2.3, 0, 2.6), -0.6), func() -> void: siphon(k))
	for i in 7:       # jars that nobody drops
		k.lathe(Vector3(-3.2 + (i % 4) * 0.42, 0, 2.5 + i / 4 * 0.45), [Vector2(0.10, 0), Vector2(0.19, 0.16), Vector2(0.17, 0.34), Vector2(0.07, 0.44), Vector2(0.09, 0.50), Vector2(0, 0.50)], Color(0.62, 0.34, 0.22), PLASTER, 9)
	C.barrel(k, Vector3(3.3, 0, 0.3), 0.34, 0.85)
	k.mark("work", Vector3(0.6, 0, 2.6))


## A tongue of fire as a sign, cut from sheet gold.
static func flame(k: Kit, at: Vector3, h: float) -> void:
	k.inside(C.turned(at), func() -> void:
		k.carve(PackedVector2Array([Vector2(-0.22, 0), Vector2(0.20, 0), Vector2(0.36, 0.24), Vector2(0.30, 0.52), Vector2(0.20, 0.40), Vector2(0.17, 0.74), Vector2(0.0, 1.0), Vector2(-0.03, 0.66), Vector2(-0.18, 0.56), Vector2(-0.24, 0.72), Vector2(-0.36, 0.34)].map(func(p: Vector2) -> Vector2: return p * h)), 0.05, M.LEAF, 0.0, METAL))


static func siphon(k: Kit) -> void:
	for z: float in [-0.55, 0.55]:
		for x: float in [-0.55, 0.55]:
			V.wheel(k, Vector3(x, 0.36, z), 0.34)
	k.box(Vector3(0, 0.62, 0), Vector3(0.95, 0.12, 1.6), Kit.OLD, Kit.Stuff.BOARDS)
	k.lathe(Vector3(0, 0.68, -0.25), [Vector2(0.36, 0), Vector2(0.42, 0.22), Vector2(0.38, 0.62), Vector2(0.14, 0.82), Vector2(0.14, 0.95)], BRONZE, METAL, 12)
	k.beam(Vector3(0, 1.45, -0.25), Vector3(0, 1.62, 1.35), 0.055, BRONZE, 8, METAL)
	k.inside(Transform3D(Basis(Y, -PI / 2), Vector3(0, 1.48, 1.3)), func() -> void: C._head(k, Vector3.ZERO, "cock", 0.5, M.LEAF, 1.0))
	k.beam(Vector3(-0.7, 1.35, -0.75), Vector3(0.7, 1.55, -0.75), 0.035, Kit.DARK, 5)


## So high that the wind is another one up there. From the plank a wing takes off.
static func windtower(k: Kit, _v: int) -> void:
	C.plinth(k, 4.0, 4.0, 0.7)
	for q in 4:
		k.inside(C.turned(Vector3.ZERO, q * PI / 2), func() -> void:
			k.beam(Vector3(1.75, 0, 1.75), Vector3(0.95, 16.0, 0.95), 0.20, k.tint(Kit.LOGWOOD), 8, Kit.Stuff.LOG, 0.15)
			for i in 5:
				var a := 1.75 - i * 0.165
				var b := 1.75 - (i + 1) * 0.165
				var y := 0.6 + i * 3.1
				k.beam(Vector3(-a, y, a + 0.1), Vector3(b, y + 3.1, b + 0.1), 0.085, k.tint(Kit.DARK, 0.12), 6)
				k.beam(Vector3(-b - 0.2, y + 3.1, b), Vector3(b + 0.2, y + 3.1, b), 0.12, k.tint(Kit.LOGWOOD), 7)
			k.frieze(Vector3(-1.45, 6.9, 1.44), Vector3(1.45, 6.9, 1.44), 0.5, Z, RED if q % 2 else BLUE, 2))
	C.walls(k, 2.7, 2.7, 2.7, 0.7, Kit.LOGWOOD, 0.15)
	C.door(k, Vector3(0, 0.7, 1.50), BLUE, 0.9, 1.7, RED)
	C.steps(k, Vector3(0, 0, 1.55), 1.2, 0.7)
	for i in 15:       # the ladder inside
		k.box(Vector3(0.0, 3.6 + i * 0.85, -0.55), Vector3(0.8, 0.06, 0.08), k.tint(Kit.OLD))
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.4, 3.2, -0.55), Vector3(s * 0.4, 16.2, -0.55), 0.05, k.tint(Kit.DARK), 5)
	k.box(Vector3(0, 16.05, 0.1), Vector3(3.5, 0.18, 3.6), Kit.OLD, Kit.Stuff.BOARDS)
	k.box(Vector3(0, 16.05, 3.0), Vector3(1.5, 0.16, 3.2), Kit.OLD, Kit.Stuff.BOARDS)       # the plank
	k.beam(Vector3(0, 13.2, 1.1), Vector3(0, 15.9, 4.0), 0.12, k.tint(Kit.DARK), 7)
	for q in [1, 2, 3]:
		k.inside(C.turned(Vector3(0, 16.1, 0), q * PI / 2), func() -> void: C.railing(k, Vector3(-1.7, 0, 1.65), Vector3(1.7, 0, 1.65), RED))
	for q: Array in [[-1.5, -1.5], [1.5, -1.5], [-1.5, 1.5], [1.5, 1.5]]:
		C.post(k, Vector3(q[0], 16.1, q[1]), 2.4, BLUE, 0.10)
	k.inside(C.turned(Vector3(0, 0, 0)), func() -> void:
		C.skirt(k, 4.3, 4.3, 18.3, 1.5, 1.5, 20.2, Kit.SHINGLE, Kit.Stuff.SCALE)
		C.skirt(k, 1.5, 1.5, 20.2, 0.08, 0.08, 23.2, Kit.SHINGLE, Kit.Stuff.SCALE)
		C.finial(k, Vector3(0, 23.1, 0), "crane", 1.5, GOLD))
	for s: float in [-1.0, 1.0]:       # streamers say where the wind comes from
		k.beam(Vector3(s * 1.7, 18.0, 1.7), Vector3(s * 2.5, 19.3, 1.9), 0.04, Kit.DARK, 5)
		for side: float in [1.0, -1.0]:
			var a := Vector3(s * 2.5, 19.2, 1.9)
			var b := a + Vector3(s * 1.9, -0.45, 0.5)
			var out := Vector3(0, 0, 0.01 * side)
			if (s > 0.0) == (side > 0.0):
				k.quad(a + out, b + out, b - Y * 0.20 + out, a - Y * 0.34 + out, RED, Kit.Stuff.CLOTH)
			else:
				k.quad(b + out, a + out, a - Y * 0.34 + out, b - Y * 0.20 + out, RED, Kit.Stuff.CLOTH)
	k.mark("top", Vector3(-0.9, 16.15, 0.9))
	k.mark("top", Vector3(0.9, 16.15, 0.9))
	k.mark("leap", Vector3(0, 16.2, 4.4))
	k.mark("glow", Vector3(0, 2.3, 3.2), [6.0, 1.4])


const PIVOT := Vector3(0, 3.5, 0)       # of the arm of an engine
const DRAWN := 0.92                    # how it lies when it is drawn down ...
const THROWN := -1.05                  # ... and after it has thrown

## A beam with a stone at one end and a heavy box at the other. v 0: drawn down, v 1: it has thrown. Looks along +z.
static func engine(k: Kit, v: int) -> void:
	engineframe(k, 0)
	var turn := DRAWN if v == 0 else THROWN
	k.inside(Transform3D(Basis(X, turn), PIVOT), func() -> void:
		enginearm(k, 0)
		k.inside(Transform3D(Basis(X, -turn), Vector3(0, 0, 1.3)), func() -> void: enginebox(k, 0)))       # the box hangs straight


static func engineframe(k: Kit, _v: int) -> void:
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.85, 0.42, -2.1), Vector3(s * 0.85, 0.42, 2.1), 0.15, k.tint(Kit.LOGWOOD), 7)
		for z: float in [-1.5, 1.5]:
			V.wheel(k, Vector3(s * 1.10, 0.48, z), 0.48)
		k.beam(Vector3(s * 0.85, 0.5, -1.4), Vector3(s * 0.62, 3.5, 0), 0.13, k.tint(Kit.LOGWOOD), 7)
		k.beam(Vector3(s * 0.85, 0.5, 1.4), Vector3(s * 0.62, 3.5, 0), 0.13, k.tint(Kit.LOGWOOD), 7)
		k.beam(Vector3(s * 0.80, 1.6, -0.9), Vector3(s * 0.80, 1.6, 0.9), 0.08, k.tint(Kit.DARK), 6)
	for z: float in [-2.0, -0.7, 0.7, 2.0]:
		k.beam(Vector3(-1.0, 0.42, z), Vector3(1.0, 0.42, z), 0.12, k.tint(Kit.DARK), 6)
	k.beam(Vector3(-0.85, 3.5, 0), Vector3(0.85, 3.5, 0), 0.13, Kit.IRON, 8, METAL)
	for i in 4:
		k.blob(Vector3(1.9 + (i % 2) * 0.45, 0.22, -0.9 + i / 2 * 0.5), Vector3.ONE * 0.5, k.tint(M.GREY), Kit.Stuff.ROCK, 0.08, 4, 7)


## The long end points to -z.
static func enginearm(k: Kit, _v: int) -> void:
	k.beam(Vector3(0, 0, 1.3), Vector3(0, 0, -3.9), 0.15, k.tint(Kit.LOGWOOD), 8, Kit.Stuff.LOG, 0.08)
	k.frieze(Vector3(0.14, 0, 0.9), Vector3(0.14, 0, -1.2), 0.24, X, RED, 0, 0.02)
	k.beam(Vector3(0, 0, -3.85), Vector3(0, -0.45, -2.7), 0.022, ROPE, 4, Kit.Stuff.WICKER, -1.0, false)


static func shot(k: Kit, _v: int) -> void:
	k.blob(Vector3.ZERO, Vector3.ONE * 0.62, M.GREY, Kit.Stuff.ROCK, 0.10, 4, 8)


static func enginebox(k: Kit, _v: int) -> void:
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.45, 0, 0), Vector3(s * 0.45, -0.5, 0), 0.05, Kit.IRON, 5, METAL)
	k.box(Vector3(0, -0.95, 0), Vector3(1.15, 1.0, 1.0), Kit.OLD, Kit.Stuff.BOARDS)
	k.blob(Vector3(0, -0.42, 0), Vector3(1.05, 0.4, 0.9), M.GREY, Kit.Stuff.ROCK, 0.18, 3, 7)
	for y: float in [-0.65, -1.25]:
		k.box(Vector3(0, y, 0), Vector3(1.20, 0.09, 1.05), Kit.IRON, METAL)
