class_name FortPlans extends RefCounted
## Plans of the second age: tall painted houses, log towers with tent roofs, the gate and the Great Hall.

const C := preload("res://src/world/carpenter.gd")
const V := preload("res://src/world/village_plans.gd")
const RED := Kit.OXBLOOD
const BLUE := Kit.TURQUOISE
const GOLD := Kit.GOLD
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

static var PLANS := {
	"clanhouse": clanhouse, "greathall": greathall, "gate": gate, "stakegate": stakegate, "bastion": bastion, "saltworks": saltworks, "goldsmith": goldsmith,
	"stable": stable, "barracks": barracks, "cooper": cooper, "orchard": orchard, "shipyard": shipyard, "armourer": armourer,
	"chandler": chandler, "markethall": markethall, "temple": temple, "shoreshrine": shoreshrine, "lion": lion, "slab": slab, "stonehead": stonehead, "firebowl": firebowl, "hall": greathall }


## A window or anything else on each of the four sides of a square body.
static func round_about(k: Kit, half: float, plan: Callable) -> void:
	for q in 4:
		k.inside(Transform3D(Basis(Y, q * PI / 2), Vector3.ZERO), func() -> void: k.inside(C.turned(Vector3(0, 0, half)), plan))


## A square log tower with a skirt roof, an upper room and a tent roof on top. w is the lower width.
static func turret(k: Kit, w: float, low: float, high: float, tip: float, paint: Color, second: Color, base := 0.4) -> void:
	C.plinth(k, w + 0.35, w + 0.35, base)
	C.walls(k, w, w, low - base, base, Kit.LOGWOOD, 0.16)
	var wide := w + 1.1
	C.walls(k, wide - 0.3, wide - 0.3, high - low, low + 0.1, Kit.LOGWOOD * 0.95, 0.15)
	k.box(Vector3(0, low, 0), Vector3(wide + 0.35, 0.16, wide + 0.35), Kit.DARK, Kit.Stuff.BOARDS)
	round_about(k, wide * 0.5, func() -> void:
		k.frieze(Vector3(-wide * 0.5 - 0.1, low + 0.10, 0.16), Vector3(wide * 0.5 + 0.1, low + 0.10, 0.16), 0.36, Z, paint, 0)
		for s: float in [-1.0, 1.0]:
			C.window(k, Vector3(s * wide * 0.22, low + (high - low) * 0.56, 0.02), paint, 0.36, 0.62, false, false)
			k.beam(Vector3(s * w * 0.36, low - 0.9, -0.55), Vector3(s * w * 0.40, low - 0.05, 0.02), 0.08, Kit.DARK, 6))
	round_about(k, w * 0.5 + 0.16, func() -> void: C.window(k, Vector3(0, base + (low - base) * 0.55, 0), second, 0.34, 0.66, false, false))
	C.skirt(k, wide + 1.5, wide + 1.5, high - 0.35, wide * 0.52, wide * 0.52, high + (tip - high) * 0.30)
	C.skirt(k, wide * 0.52, wide * 0.52, high + (tip - high) * 0.30, 0.10, 0.10, tip)
	C.spear(k, Vector3(0, tip - 0.1, 0), 1.2, paint)


## The same with eight sides and a gallery all the way round.
static func roundel(k: Kit, r: float, low: float, high: float, tip: float, paint: Color, second: Color, base := 0.5) -> void:
	k.lathe(Vector3.ZERO, [Vector2(r + 0.65, -1.4), Vector2(r + 0.35, base), Vector2(0, base)], Kit.STONE, Kit.Stuff.WALL, 14)
	C.drum(k, 8, r, base, high)
	for i in 8:
		var a := TAU * i / 8.0
		k.inside(Transform3D(Basis(Y, PI / 2 - a), Vector3.ZERO), func() -> void:
			var inner := r * cos(PI / 8) + 0.1
			var wide := (inner + 0.95) * 2.0 * tan(PI / 8)
			k.box(Vector3(0, low - 0.06, inner + 0.45), Vector3(wide, 0.12, 1.0), Kit.OLD, Kit.Stuff.BOARDS)
			k.frieze(Vector3(-wide * 0.5, low + 0.40, inner + 0.92), Vector3(wide * 0.5, low + 0.40, inner + 0.92), 0.62, Z, paint, i % 4)
			k.box(Vector3(0, low + 0.76, inner + 0.92), Vector3(wide, 0.09, 0.14), second, Kit.Stuff.PAINT)
			k.beam(Vector3(0, low - 1.0, inner), Vector3(0, low - 0.1, inner + 0.85), 0.08, Kit.DARK, 6)
			C.post(k, Vector3(wide * 0.5, low, inner + 0.90), high - low - 0.1, second, 0.08)
			if i % 2 == 0:
				C.window(k, Vector3(0, low + 1.05, inner + 0.06), second, 0.42, 0.72, false, false)
				C.window(k, Vector3(0, base + (low - base) * 0.5, inner + 0.06), paint, 0.36, 0.66, false, false))
	C.tent(k, 8, r + 1.75, high - 0.30, high + (tip - high) * 0.42, Kit.SHINGLE, Kit.Stuff.SCALE, r * 0.42)
	C.drum(k, 8, r * 0.44, high + (tip - high) * 0.38, high + (tip - high) * 0.56, Kit.LOGWOOD, 0.10)
	C.tent(k, 8, r * 0.80, high + (tip - high) * 0.54, tip, Kit.SHINGLE, Kit.Stuff.SCALE)
	C.spear(k, Vector3(0, tip - 0.1, 0), 1.3, paint)


## Three looks of the house of a whole clan: with a round tower, with an upper storey that juts out, with a cross gable.
static func clanhouse(k: Kit, v: int) -> void:
	var paint: Color = [RED, BLUE, RED][v]
	var second: Color = [GOLD, RED, BLUE][v]
	k.inside(C.turned(Vector3([-0.6, 0.0, 0.0][v], 0, -1.0)), func() -> void:
		var w: float = [5.6, 5.4, 5.4][v]
		var d: float = [6.4, 5.8, 6.6][v]
		var base := 0.9
		var h: float = [4.6, 2.7, 4.4][v]
		var ridge: float = [11.2, 11.6, 10.8][v]
		var o := {"paint": paint, "base": base, "head": ["antler", "horse", "deer"][v], "size": 1.15, "medal": v, "second": second, "strip": [2, 1, 3][v], "wide": 0.36, "comb": true, "hang": 1.0, "over": 1.0}
		var top := base + h
		if v == 1:       # the upper storey rests on beams that stick out
			C.plinth(k, w + 0.3, d + 0.3, base)
			C.walls(k, w, d, h, base)
			k.body = {}
			k.box(Vector3(0, top + 0.06, 0), Vector3(w + 1.4, 0.2, d + 1.4), Kit.DARK, Kit.Stuff.BOARDS)
			for turn: float in [0.0, PI]:
				k.inside(C.turned(Vector3.ZERO, turn), func() -> void: k.frieze(Vector3(-w * 0.5 - 0.7, top + 0.12, d * 0.5 + 0.75), Vector3(w * 0.5 + 0.7, top + 0.12, d * 0.5 + 0.75), 0.4, Z, second, 0))
			k.inside(C.turned(Vector3(0, top + 0.16, 0)), func() -> void:
				o.merge({"base": 0.0, "plinth": false}, true)
				C.hut(k, w + 1.0, d + 1.0, 2.2, ridge - top - 0.16, o))
			w += 1.0
			d += 1.0
			top += 2.36
		else:
			C.hut(k, w, d, h, ridge, o)
		var front := d * 0.5 + 0.17
		var low := front - (0.5 if v == 1 else 0.0)
		C.door(k, Vector3(0, base, low), second, 1.05, 1.9, paint)
		C.porch(k, Vector3(0, 0, low), 2.1, 1.5, base, paint, second, 0, 2.15)
		k.mark("glow", Vector3(0, base + 1.8, low + 3.0), [9.5, 1.7])
		k.mark("door", Vector3(0, 0, low + 3.0))
		for s: float in [-1.0, 1.0]:
			C.window(k, Vector3(s * w * 0.33, base + 1.35, low), paint, 0.58, 0.74, false)
			C.window(k, Vector3(s * w * 0.20, top - 1.0, front), second, 0.56, 0.72, v == 1)
			k.inside(C.turned(Vector3(s * (w * 0.5 + 0.17), 0, 0), s * PI / 2), func() -> void:
				for x: float in [-1.6, 1.4]:
					C.window(k, Vector3(x, top - 1.0, 0), paint, 0.52, 0.68, false)
					if v != 1:
						C.window(k, Vector3(x, base + 1.35, 0), second, 0.52, 0.68, false))
			for i in 2:
				k.inside(C.turned(Vector3(s * w * 0.36, top + (ridge - top) * 0.20, -1.7 + i * 2.6), s * PI / 2), func() -> void: C.dormer(k, Vector3.ZERO, 1.05, 0.85, 1.9, paint, "antler" if i == 0 else "spear"))
		C.window(k, Vector3(0, top + 1.05, front), paint, 0.52, 0.66, false)
		if v != 1:
			C.gallery(k, -w * 0.5 + 0.15, w * 0.5 - 0.15, base + 2.75, front - 0.05, 0.75, 1.65, paint, second, 1)
		if v == 0 and "r" not in k.look:
			k.inside(C.turned(Vector3(w * 0.5 + 1.0, 0, 1.2)), func() -> void: roundel(k, 1.45, 5.0, 7.0, 12.6, paint, second))
		if v == 2:
			k.inside(C.turned(Vector3(0, 0, -0.6), PI / 2), func() -> void:
				for s: float in [0.0, PI]:
					k.inside(C.turned(Vector3.ZERO, s), func() -> void:
						k.inside(C.turned(Vector3(0, 0, w * 0.5 + 0.6)), func() -> void:
							C.hut(k, 3.4, 1.9, 4.0, 9.0, {"paint": paint, "base": 0.6, "head": "crane", "size": 0.8, "medal": 1, "back": 0.0, "hang": 0.7, "over": 0.7, "strip": 2})
							C.window(k, Vector3(0, 2.0, 1.12), second, 0.7, 0.85)
							C.window(k, Vector3(0, 4.1, 1.12), paint, 0.55, 0.7, false))))
		for z: float in [-1.6, 1.0]:
			C.chimney(k, Vector3(0, ridge - 0.45, z), 0.95, paint)
		k.mark("smoke", Vector3(0, ridge + 1.3, -1.6), [0.5]))
	C.woodpile(k, Vector3(-4.6, 0, -2.6), 4, 6, 1.0)
	C.barrel(k, Vector3(3.6 if v else -4.2, 0, 3.6), 0.3, 0.8, true)
	C.idol(k, Vector3(-3.3, 0, 4.0), 2.3, 0.2, paint, "owl")


## The hall where all come together, forty metres long: a nave under a steep roof, aisles and dormers on both sides,
## a cross gable with a tower where the roofs meet, round towers beside the door and a round room for the elders behind.
static func greathall(k: Kit, _v: int) -> void:
	k.body = {"at": k.at, "w": 16.4, "d": 34.2, "h": 7.0, "ridge": 18.0, "base": 0.55, "paint": RED, "second": BLUE, "logs": Kit.LOGWOOD}
	C.plinth(k, 15.0, 32.6, 1.3)
	C.plinth(k, 16.4, 34.2, 0.55)
	k.inside(C.turned(Vector3(0, 1.3, -1.2)), func() -> void:
		var o := {"paint": RED, "strip": 2, "medal": -1, "wide": 0.66, "base": 0.15, "head": "deer", "size": 2.6, "hang": 1.3, "over": 1.7, "back": 1.2, "comb": true, "r": 0.24, "plinth": false}
		C.hut(k, 8.8, 28.6, 6.6, 18.0, o)
		for s: float in [-1.0, 1.0]:       # aisles under roofs of their own, on both sides of the cross gable
			for q: float in [-8.6, 8.6]:
				k.inside(C.turned(Vector3(s * 5.75, 0, q)), func() -> void: C.walls(k, 2.3, 10.4, 3.1, 0.1, Kit.LOGWOOD, 0.2))
				k.inside(C.turned(Vector3(0, 0, q), s * PI / 2), func() -> void:
					C.lean_to(k, Vector3(-5.9, 2.75, 8.1), Vector3(5.9, 2.75, 8.1), Vector3(0, 2.6, -3.7))
					k.frieze(Vector3(-5.9, 2.62, 8.12), Vector3(5.9, 2.62, 8.12), 0.36, Z, RED, 0)
					for i in 3:
						C.window(k, Vector3(-3.4 + i * 3.4, 1.75, 7.12), BLUE, 0.85, 1.0)
						C.window(k, Vector3(-3.4 + i * 3.4, 5.95, 4.66), GOLD, 0.6, 0.62, false, false)
						k.inside(C.turned(Vector3(-3.7 + i * 3.7, 8.2, 3.65)), func() -> void: C.dormer(k, Vector3.ZERO, 1.6, 1.15, 2.4, RED if i != 1 else BLUE, "antler" if i != 1 else "spear"))
					for i in 2:
						k.inside(C.turned(Vector3(-1.85 + i * 3.7, 11.6, 2.25)), func() -> void: C.dormer(k, Vector3.ZERO, 1.0, 0.7, 1.5, RED, "")))
			k.inside(C.turned(Vector3(s * 5.9, -1.0, 14.3)), func() -> void: roundel(k, 2.0, 7.2, 9.9, 19.6, RED, GOLD, 1.3))
		k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void:
			C.hut(k, 5.8, 17.4, 5.6, 14.6, o.merged({"head": "crane", "size": 1.7, "wide": 0.5, "over": 1.2, "back": 1.2, "hang": 0.9}, true)))
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3.ZERO, s * PI / 2), func() -> void:
				C.door(k, Vector3(0, 0.15, 8.86), BLUE, 1.5, 2.3, RED)
				C.gallery(k, -2.6, 2.6, 5.3, 8.8, 1.0, 2.0, RED, BLUE, 2)
				C.door(k, Vector3(0, 5.3, 8.86), GOLD, 0.9, 1.8, RED)
				C.disc(k, Vector3(0, 10.4, 8.92), 0.95, GOLD, 1 if s > 0.0 else 3, 0.14)
				C.steps(k, Vector3(0, -1.3, 8.9), 2.0, 1.45)
				C.trim(k, [Vector2(3.8, 5.0), Vector2(0.0, 14.6)] as Array[Vector2], 9.9, BLUE, 0, 0.18))
		C.door(k, Vector3(0, 0.15, 14.56), BLUE, 2.3, 3.2, RED)
		for x: float in [-2.8, 2.8]:
			C.window(k, Vector3(x, 2.3, 14.56), BLUE, 0.9, 1.3)
			C.window(k, Vector3(x * 0.6, 9.9, 14.6), BLUE, 0.7, 0.95)
		C.disc(k, Vector3(0, 13.9, 14.65), 1.45, GOLD, 0, 0.16)
		C.gallery(k, -4.1, 4.1, 7.5, 14.5, 1.2, 2.2, RED, BLUE, 2)
		C.door(k, Vector3(0, 7.5, 14.56), GOLD, 1.0, 1.9, RED)
		C.porch(k, Vector3(0, -1.3, 14.5), 4.8, 3.0, 1.45, RED, GOLD, 2, 3.7)
		k.inside(C.turned(Vector3(0, 0, -14.6)), func() -> void:       # where the elders sit
			C.drum(k, 8, 3.3, -1.3, 5.0)
			C.tent(k, 8, 4.6, 4.7, 9.0, Kit.SHINGLE, Kit.Stuff.SCALE, 1.1)
			C.drum(k, 8, 1.0, 8.7, 10.2, Kit.LOGWOOD, 0.10)
			C.tent(k, 8, 1.8, 10.0, 13.6, Kit.SHINGLE, Kit.Stuff.SCALE)
			C.finial(k, Vector3(0, 13.6, 0), "crane", 0.9, BLUE)
			for a: float in [PI, PI * 0.75, PI * 1.25]:
				k.inside(C.turned(Vector3.ZERO, a), func() -> void: C.window(k, Vector3(0, 2.4, 3.12), BLUE, 0.7, 1.1)))
		k.inside(C.turned(Vector3(0, 15.4, 0)), func() -> void:       # the tower where the roofs meet
			C.walls(k, 3.4, 3.4, 4.6, 0.0, Kit.LOGWOOD, 0.16)
			round_about(k, 1.87, func() -> void:
				C.window(k, Vector3(0, 3.3, 0), BLUE, 0.8, 1.1, false)
				k.frieze(Vector3(-1.9, 2.3, 0.05), Vector3(1.9, 2.3, 0.05), 0.46, Z, RED, 3))
			C.skirt(k, 5.8, 5.8, 4.2, 2.1, 2.1, 6.8, Kit.SHINGLE, Kit.Stuff.SCALE)
			C.walls(k, 2.0, 2.0, 1.5, 6.4, Kit.LOGWOOD, 0.12)
			C.skirt(k, 3.3, 3.3, 7.7, 1.2, 1.2, 9.0, Kit.SHINGLE, Kit.Stuff.SCALE)
			C.skirt(k, 1.2, 1.2, 9.0, 0.1, 0.1, 13.4, Kit.SHINGLE, Kit.Stuff.SCALE)
			C.finial(k, Vector3(0, 13.4, 0), "cock", 1.6, GOLD))
		for z: float in [-8.4, 8.4]:       # and two small ones for the light
			k.inside(C.turned(Vector3(0, 16.6, z)), func() -> void:
				C.walls(k, 1.5, 1.5, 2.6, 0.0, Kit.LOGWOOD, 0.12)
				round_about(k, 0.85, func() -> void: C.window(k, Vector3(0, 1.95, 0), GOLD, 0.45, 0.6, false, false))
				C.skirt(k, 2.8, 2.8, 2.4, 0.1, 0.1, 6.2, Kit.SHINGLE, Kit.Stuff.SCALE)
				C.finial(k, Vector3(0, 6.2, 0), "crane", 0.9, RED))
		for z: float in [-11.6, -4.6, 4.6, 11.6]:
			C.chimney(k, Vector3(0, 17.5, z), 1.3, RED, 0.8)
			k.mark("smoke", Vector3(0, 19.9, z), [0.7])
		k.mark("glow", Vector3(0, 2.6, 18.2), [17.0, 2.8])
		k.mark("glow", Vector3(10.4, 1.8, 0), [9.0, 1.6])
		k.mark("glow", Vector3(-10.4, 1.8, 0), [9.0, 1.6]))
	for s: float in [-1.0, 1.0]:
		C.idol(k, Vector3(s * 3.7, 0, 18.4), 4.8, 0.36, RED, "god" if s > 0.0 else "owl")
		k.mark("fire", Vector3(s * 5.9, 1.35, 18.2), [0.55, 12.0, 2.2])
		k.lathe(Vector3(s * 5.9, 0, 18.2), [Vector2(0.10, 0), Vector2(0.08, 1.0), Vector2(0.42, 1.25), Vector2(0.36, 1.25), Vector2(0, 1.12)], Kit.IRON, Kit.Stuff.IRON, 11)


## The way through the palisade: two log towers, a bridge between them, birds on the roof. The passage runs along z, 4 m wide.
static func gate(k: Kit, _v: int) -> void:
	for s: float in [-1.0, 1.0]:
		k.inside(C.turned(Vector3(s * 3.0, 0, 0)), func() -> void:
			C.plinth(k, 2.2, 2.6, 0.5)
			C.walls(k, 1.6, 2.1, 5.2, 0.45, Kit.LOGWOOD, 0.15)
			for side: float in [1.0, -1.0]:
				k.inside(C.turned(Vector3.ZERO, 0.0 if side > 0.0 else PI), func() -> void:
					C.window(k, Vector3(0, 3.0, 1.22), RED, 0.32, 0.62, false, false)
					C.disc(k, Vector3(0, 4.5, 1.24), 0.42, RED, 0 if s > 0.0 else 1, 0.08)))
	k.box(Vector3(0, 4.05, 0), Vector3(4.6, 0.20, 2.3), Kit.OLD, Kit.Stuff.BOARDS)
	for side: float in [1.0, -1.0]:
		k.inside(C.turned(Vector3.ZERO, 0.0 if side > 0.0 else PI), func() -> void:
			k.frieze(Vector3(-2.2, 4.55, 1.10), Vector3(2.2, 4.55, 1.10), 0.90, Z, RED, 2)
			k.box(Vector3(0, 5.05, 1.10), Vector3(4.6, 0.10, 0.18), BLUE, Kit.Stuff.PAINT)
			k.carve(PackedVector2Array([Vector2(-2.1, 4.0), Vector2(-2.1, 3.0), Vector2(-1.7, 3.5), Vector2(-0.9, 3.85), Vector2(0, 3.95), Vector2(0.9, 3.85), Vector2(1.7, 3.5), Vector2(2.1, 3.0), Vector2(2.1, 4.0)]), 0.12, RED, 1.08))
		for x: float in [-1.35, 0.0, 1.35]:
			C.post(k, Vector3(x, 5.05, side * 1.10), 0.95, RED, 0.08)
	k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void:
		var line := C.saddle(k, 2.15, 5.75, 9.2, -4.6, 4.6)
		for turn: float in [0.0, PI]:
			k.inside(C.turned(Vector3.ZERO, turn), func() -> void:
				C.trim(k, line, 4.64, RED, 0, 0.30, 0)
				C.finial(k, Vector3(0, 9.25, 4.6), "crane", 1.1, RED)))
	for turn: float in [0.0, PI]:
		k.inside(C.turned(Vector3.ZERO, turn), func() -> void: C.dormer(k, Vector3(0, 6.2, 1.7), 1.5, 0.8, 1.8, RED, "deer"))
	for s: float in [-1.0, 1.0]:       # the leaves stand open
		k.inside(Transform3D(Basis(Y, s * 1.45), Vector3(s * 1.95, 0, -0.9)), func() -> void:
			k.box(Vector3(-s * 0.95, 1.6, 0), Vector3(1.9, 3.1, 0.14), Kit.OLD, Kit.Stuff.BOARDS)
			for y: float in [0.6, 2.6]:
				k.box(Vector3(-s * 0.95, y, 0.09), Vector3(1.8, 0.12, 0.04), Kit.IRON, Kit.Stuff.IRON))
		k.mark("fire", Vector3(s * 1.95, 2.55, 1.55), [0.30, 8.0, 1.8])
		k.beam(Vector3(s * 1.98, 1.95, 1.2), Vector3(s * 1.95, 2.5, 1.55), 0.045, Kit.DARK, 6)


## A way through a palisade of stakes: two carved trunks, a narrow roof, a sun face that looks outwards. 4 m wide, the passage runs along z.
static func stakegate(k: Kit, _v: int) -> void:
	for s: float in [-1.0, 1.0]:
		C.post(k, Vector3(s * 1.62, -0.3, 0), 3.9, RED, 0.20)
		for z: float in [-0.16, 0.16]:
			k.stake(Vector3(s * 1.93, -0.5, z), 3.15, 0.135, k.tint(Kit.OLD, 0.16), 7)
		k.beam(Vector3(s * 1.62, 2.35, 0), Vector3(s * 1.02, 3.12, 0), 0.075, Kit.DARK, 6)
		k.inside(Transform3D(Basis(Y, s * 1.30), Vector3(s * 1.42, 0, -0.14)), func() -> void:       # the leaves stand open to the inside
			k.box(Vector3(-s * 0.68, 1.35, 0), Vector3(1.36, 2.5, 0.10), Kit.OLD, Kit.Stuff.BOARDS)
			for y: float in [0.55, 2.15]:
				k.box(Vector3(-s * 0.68, y, 0.06), Vector3(1.28, 0.13, 0.05), Kit.DARK))
	for y: float in [3.14, 3.66]:
		k.beam(Vector3(-2.06, y, 0), Vector3(2.06, y, 0), 0.13, k.tint(Kit.LOGWOOD), 8)
	for turn: float in [0.0, PI]:
		k.inside(C.turned(Vector3.ZERO, turn), func() -> void:
			k.frieze(Vector3(-1.5, 3.40, 0.13), Vector3(1.5, 3.40, 0.13), 0.36, Z, BLUE, 2)
			if turn == 0.0:
				C.disc(k, Vector3(0, 3.42, 0.18), 0.40, RED, 0, 0.08))
	k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void:
		var line := C.saddle(k, 0.86, 3.72, 4.95, -2.28, 2.28)
		for turn: float in [0.0, PI]:
			k.inside(C.turned(Vector3.ZERO, turn), func() -> void:
				C.trim(k, line, 2.31, RED, 0, 0.18, 0)
				C.finial(k, Vector3(0, 4.98, 2.25), "horse", 0.55, RED)))


## The strong tower at the corner of a hillfort.
static func bastion(k: Kit, _v: int) -> void:
	roundel(k, 2.0, 6.6, 8.9, 15.4, RED, BLUE, 1.0)
	C.door(k, Vector3(0, 0.95, 2.02), BLUE, 0.9, 1.7, RED)
	C.steps(k, Vector3(0, 0, 2.45), 1.2, 0.95)
	k.mark("glow", Vector3(0, 2.4, 4.0), [7.0, 1.4])
	k.mark("top", Vector3(0, 6.7, 2.5))


static func saltworks(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -0.6)), func() -> void:
		V.shed(k, 7.0, 4.6, 2.6, 4.0, {"paint": BLUE, "strip": 0, "posts": 4})
		for x: float in [-1.8, 1.5]:       # long pans over glowing pits
			k.box(Vector3(x, 0.32, 0.2), Vector3(2.7, 0.64, 1.9), Kit.STONE, Kit.Stuff.WALL)
			k.box(Vector3(x, 0.70, 0.2), Vector3(2.5, 0.14, 1.7), Kit.IRON, Kit.Stuff.IRON)
			k.box(Vector3(x, 0.78, 0.2), Vector3(2.4, 0.03, 1.6), Color(0.86, 0.88, 0.88), Kit.Stuff.CLAY)
			k.plate(Vector3(x, 0.30, 1.16), X * 0.9, Y * 0.34, Color.BLACK, Kit.Stuff.EMBER)
			k.mark("smoke", Vector3(x, 4.2, 1.4), [0.75])
		k.mark("glow", Vector3(0, 1.0, 2.4), [8.0, 1.8]))
	k.lathe(Vector3(-3.0, 0, 3.0), [Vector2(0.8, -0.2), Vector2(0.78, 0.85), Vector2(0.62, 0.85), Vector2(0.60, 0.4), Vector2(0, 0.4)], Kit.DARK, Kit.Stuff.PLANK, 11)
	k.beam(Vector3(-3.0, 0, 3.7), Vector3(-3.0, 2.6, 3.4), 0.09, Kit.DARK, 7)
	k.beam(Vector3(-4.2, 3.1, 3.5), Vector3(-1.4, 2.0, 3.3), 0.07, Kit.OLD, 7)
	for i in 5:
		C.basket(k, Vector3(0.4 + (i % 3) * 0.72, 0, 3.0 + (i / 3) * 0.65), 0.30, 0.42, Color(0.90, 0.91, 0.90), Kit.Stuff.CLAY)
	C.woodpile(k, Vector3(2.6, 0, 3.0), 5, 5, 0.9)
	k.mark("work", Vector3(-0.2, 0, 2.2))


static func goldsmith(k: Kit, _v: int) -> void:
	V.small_hut(k, Vector3(-0.3, 0, -0.9), {"w": 3.7, "d": 3.3, "paint": GOLD, "second": BLUE, "head": "cock", "medal": 0, "strip": 3, "h": 2.1, "ridge": 6.0, "base": 0.5, "window": -1.05, "door": 0.8, "smokes": 0.35, "shutters": true})
	V.awning(k, Vector3(-1.2, 0, 1.9), 2.2, 1.3, 1.9, RED, Color(0.86, 0.80, 0.66))
	C.table(k, Vector3(-1.2, 0, 1.9), 1.7)
	for i in 4:
		k.lathe(Vector3(-1.85 + i * 0.42, 0.80, 1.9), [Vector2(0.09, 0), Vector2(0.10, 0.03), Vector2(0.06, 0.04), Vector2(0.06, 0.0)], Color(0.95, 0.70, 0.28), Kit.Stuff.IRON, 11)
	V.anvil(k, Vector3(1.6, 0, 1.7))
	k.mark("work", Vector3(1.4, 0, 2.4))


static func stable(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.6, 0, -2.2)), func() -> void:
		k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void:
			var line := C.saddle(k, 2.9, 2.35, 6.6, -5.2, 5.2)
			for turn: float in [0.0, PI]:
				k.inside(C.turned(Vector3.ZERO, turn), func() -> void:
					C.gable(k, 2.2, 2.9, 6.4, 4.4, 1.0)
					C.trim(k, line, 5.24, RED, 2, 0.32, 0)
					C.finial(k, Vector3(0, 6.65, 5.2), "horse", 1.2, RED)))
		C.plinth(k, 9.2, 4.4, 0.3)
		k.inside(C.turned(Vector3(-2.9, 0, 0)), func() -> void: C.walls(k, 3.0, 4.0, 2.6, 0.3))
		for i in 5:
			var x := -1.2 + i * 1.42
			k.beam(Vector3(x, 0.2, 1.9), Vector3(x, 2.9, 1.9), 0.15, k.tint(Kit.LOGWOOD), 8)
			if i < 4:
				for y: float in [0.75, 1.15]:
					k.beam(Vector3(x, y, 1.9), Vector3(x + 1.42, y, 1.9), 0.07, k.tint(Kit.OLD), 6)
		var y := 0.45
		while y < 2.8:
			k.beam(Vector3(-1.4, y, -2.0), Vector3(4.6, y, -2.0), 0.16, k.tint(Kit.LOGWOOD, 0.13), 7)
			k.beam(Vector3(4.5, y + 0.15, -2.3), Vector3(4.5, y + 0.15, 2.2), 0.16, k.tint(Kit.LOGWOOD, 0.13), 7)
			y += 0.30
		C.door(k, Vector3(-2.9, 0.3, 2.18), BLUE, 1.2, 1.9, RED)
		k.mark("glow", Vector3(-2.0, 1.8, 3.8), [7.0, 1.2]))
	C.rails(k, Vector3(-4.7, 0, 3.7), Vector3(-1.0, 0, 3.7))
	C.rails(k, Vector3(1.0, 0, 3.7), Vector3(4.7, 0, 3.7))
	C.rails(k, Vector3(4.7, 0, 3.7), Vector3(4.7, 0, 0.4))
	V.trough(k, Vector3(2.6, 0, 1.2), 2.2)
	V.haystack(k, Vector3(-3.6, 0, 1.9), 0.9, 2.0)
	k.mark("work", Vector3(0.6, 0, 1.9))


## Where the warbands live and train.
static func barracks(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -2.6)), func() -> void:
		k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void:
			C.hut(k, 4.4, 9.0, 2.7, 7.4, {"paint": RED, "head": "horse", "size": 1.2, "strip": 3, "medal": 3, "base": 0.45, "hang": 0.95, "over": 0.9, "back": 0.9, "wide": 0.34, "comb": true}))
		C.door(k, Vector3(0, 0.45, 2.37), BLUE, 1.2, 1.95, RED)
		C.porch(k, Vector3(0, 0, 2.37), 2.2, 1.4, 0.45, RED, BLUE, 0, 2.05)
		for x: float in [-3.2, -1.8, 1.8, 3.2]:
			C.window(k, Vector3(x, 1.75, 2.37), RED, 0.5, 0.62, false)
		for x: float in [-2.6, 2.6]:
			k.inside(C.turned(Vector3(x, 4.05, 1.7)), func() -> void: C.dormer(k, Vector3.ZERO, 1.2, 0.85, 2.0, RED, "spear"))
			C.chimney(k, Vector3(x * 0.6, 6.95, 0), 0.95, RED)
		k.mark("smoke", Vector3(1.56, 8.7, 0), [0.5])
		k.mark("glow", Vector3(0, 1.9, 5.2), [9.0, 1.6]))
	for i in 3:       # straw men to hit
		k.inside(C.turned(Vector3(-3.4 + i * 1.6, 0, 2.8)), func() -> void:
			k.beam(Vector3(0, -0.2, 0), Vector3(0, 1.3, 0), 0.05, Kit.OLD, 6)
			k.lathe(Vector3(0, 0.75, 0), [Vector2(0.16, 0), Vector2(0.24, 0.35), Vector2(0.20, 0.62), Vector2(0.06, 0.70), Vector2(0.14, 0.80), Vector2(0.10, 1.0), Vector2(0.0, 1.05)], k.tint(Kit.STRAW), Kit.Stuff.THATCH, 9)
			k.beam(Vector3(-0.5, 1.22, 0), Vector3(0.5, 1.22, 0), 0.07, Kit.STRAW, 7, Kit.Stuff.THATCH))
	for i in 2:       # and to shoot at
		k.inside(Transform3D(Basis(X, -0.12), Vector3(1.9 + i * 1.5, 0, 3.3)), func() -> void:
			k.beam(Vector3(0, 1.0, -0.10), Vector3(0, 1.0, 0.08), 0.55, Kit.STRAW, 14, Kit.Stuff.THATCH)
			k.beam(Vector3(0, 1.0, 0.08), Vector3(0, 1.0, 0.10), 0.20, RED, 12, Kit.Stuff.CLOTH)
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(s * 0.5, -0.1, -0.3), Vector3(s * 0.2, 1.4, 0), 0.05, Kit.OLD, 5))
	for i in 6:
		k.beam(Vector3(-4.4, 0, 0.7 + i * 0.16), Vector3(-4.7, 2.3, 0.7 + i * 0.16), 0.022, Kit.CUT, 5, Kit.Stuff.PLANK)
		k.beam(Vector3(-4.7, 2.3, 0.7 + i * 0.16), Vector3(-4.74, 2.62, 0.7 + i * 0.16), 0.045, Kit.IRON * 1.7, 4, Kit.Stuff.IRON, 0.005)
	k.mark("work", Vector3(-1.8, 0, 3.7))


static func cooper(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.3, 0, -1.2)), func() -> void: V.shed(k, 4.4, 2.6, 2.3, 3.2, {"paint": GOLD, "strip": 1}))
	for i in 6:
		C.barrel(k, Vector3(-2.2 + (i % 4) * 0.72, 0 if i < 4 else 0.85, 1.3 + (0.05 if i < 4 else 0.0)), 0.33, 0.85)
	C.barrel(k, Vector3(1.4, 0, 1.7), 0.42, 1.0, true)
	for i in 3:
		k.lathe(Vector3(2.3, 0.02 + i * 0.06, 0.8), [Vector2(0.40 - i * 0.05, 0), Vector2(0.40 - i * 0.05, 0.05)], Kit.IRON, Kit.Stuff.IRON, 14)
	C.table(k, Vector3(-0.4, 0, -1.1), 1.9)
	C.woodpile(k, Vector3(1.6, 0, -1.6), 4, 6, 1.0)
	k.mark("work", Vector3(0.6, 0, 1.9))


## Hives, baskets and a fence; the trees are planted by the world.
static func orchard(k: Kit, _v: int) -> void:
	V.hedge(k, 1.0)
	for i in 3:
		C.basket(k, Vector3(-1.9 + i * 0.7, 0, k.half.y - 1.3), 0.30, 0.36, Color(0.70, 0.22, 0.12))
	var tree: Vector2 = Models.grove(k.half)[-1]      # a ladder leans against the last one
	k.inside(C.turned(Vector3(tree.x, 0, tree.y)), func() -> void:
		for s: float in [-0.22, 0.22]:
			k.beam(Vector3(s, 0, 1.6), Vector3(s * 0.7, 2.7, 0.6), 0.035, Kit.CUT, 5, Kit.Stuff.PLANK)
		for i in 7:
			k.beam(Vector3(-0.22, 0.3 + i * 0.35, 1.49 - i * 0.13), Vector3(0.22, 0.3 + i * 0.35, 1.49 - i * 0.13), 0.022, Kit.CUT, 4, Kit.Stuff.PLANK, -1.0, false))
	k.mark("work", Vector3(0.0, 0, 1.8))


## A river ship on the slip; the water lies at -z.
static func shipyard(k: Kit, _v: int) -> void:
	for x: float in [-1.4, 1.4]:
		k.beam(Vector3(x, 0.45, 5.6), Vector3(x, -1.5, -6.6), 0.2, k.tint(Kit.DARK), 9)
	for i in 8:
		k.beam(Vector3(-2.2, 0.55 - i * 0.26, 4.8 - i * 1.6), Vector3(2.2, 0.55 - i * 0.26, 4.8 - i * 1.6), 0.15, k.tint(Kit.OLD), 8)
	k.inside(Transform3D(Basis(X, -0.16), Vector3(0, 1.75, -0.4)), func() -> void:
		C.hull(k, 11.0, 3.0, 1.8, Kit.HONEY, 1.1)
		k.inside(Transform3D(Basis(Y, PI / 2), Vector3(0, 1.6, -5.2)), func() -> void: C._head(k, Vector3.ZERO, "horse", 1.5, RED, 1.0)))
	for s: float in [-1.0, 1.0]:
		for z: float in [-3.4, -0.6, 2.2]:
			k.beam(Vector3(s * 2.9, -0.9, z), Vector3(s * 1.6, 2.2, z), 0.09, Kit.OLD, 6)
			k.beam(Vector3(s * 2.7, -0.9, z + 0.5), Vector3(s * 2.7, 2.6, z + 0.5), 0.09, Kit.OLD, 6)
		k.box(Vector3(s * 2.55, 1.65, -0.3), Vector3(0.6, 0.07, 7.0), Kit.OLD, Kit.Stuff.BOARDS)
	k.inside(C.turned(Vector3(-3.2, 0.5, 4.6), 0.0), func() -> void: V.shed(k, 2.6, 1.7, 1.9, 2.6, {"posts": 2, "paint": BLUE}))
	k.inside(C.turned(Vector3(2.0, 0.55, 5.0)), func() -> void:
		for i in 6:
			k.box(Vector3(0.5, 0.05 + i * 0.08, 0.0), Vector3(3.0, 0.06, 0.32), k.tint(Kit.HONEY, 0.12)))
	k.mark("work", Vector3(2.3, 0.5, 4.0))


static func armourer(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.4, 0, -1.0)), func() -> void:
		C.hut(k, 5.6, 3.2, 2.3, 6.2, {"paint": RED, "head": "horse", "strip": 0, "medal": 3, "base": 0.4, "size": 1.0})
		C.door(k, Vector3(1.5, 0.4, 1.77), GOLD, 0.95, 1.8, RED)
		C.steps(k, Vector3(1.5, 0, 1.8), 1.2, 0.4)
		C.window(k, Vector3(-1.2, 1.8, 1.77), BLUE, 0.7, 0.72)
		k.box(Vector3(-1.9, 4.6, -1.3), Vector3(0.95, 4.2, 0.9), Kit.STONE, Kit.Stuff.WALL)
		k.mark("smoke", Vector3(-1.9, 6.9, -1.3), [0.6])
		k.mark("glow", Vector3(0.8, 1.7, 3.4), [8.0, 1.7]))
	for i in 3:       # mail shirts and helmets on stands
		k.inside(C.turned(Vector3(-2.7 + i * 1.05, 0, 1.9)), func() -> void:
			k.beam(Vector3(0, 0, 0), Vector3(0, 1.5, 0), 0.05, Kit.DARK, 6)
			k.lathe(Vector3(0, 0.55, 0), [Vector2(0.30, 0), Vector2(0.26, 0.45), Vector2(0.27, 0.75), Vector2(0.10, 0.85)], Kit.IRON * 1.7, Kit.Stuff.IRON, 11)
			k.beam(Vector3(-0.42, 1.12, 0), Vector3(0.42, 1.12, 0), 0.10, Kit.IRON * 1.7, 8, Kit.Stuff.IRON)
			helmet(k, Vector3(0, 1.48, 0)))
	V.anvil(k, Vector3(1.0, 0, 2.2))
	for i in 3:
		k.inside(Transform3D(Basis(X, -0.25), Vector3(2.0 + i * 0.65, 0.5, 1.7)), func() -> void: V.shield(k, [RED, BLUE, GOLD][i], i))
	k.mark("work", Vector3(0.3, 0, 2.6))


static func helmet(k: Kit, at: Vector3, size := 1.0) -> void:
	k.lathe(at, [Vector2(0.19, 0) * size, Vector2(0.185, 0.10) * size, Vector2(0.14, 0.22) * size, Vector2(0.05, 0.33) * size, Vector2(0.015, 0.48) * size, Vector2(0, 0.50) * size], Color(0.62, 0.62, 0.64), Kit.Stuff.IRON, 12)
	k.lathe(at, [Vector2(0.20, -0.02) * size, Vector2(0.205, 0.05) * size], Color(0.85, 0.62, 0.26), Kit.Stuff.IRON, 12)
	k.box(at + Vector3(0, -0.06, 0.19) * size, Vector3(0.035, 0.18, 0.02) * size, Color(0.85, 0.62, 0.26), Kit.Stuff.IRON)


static func chandler(k: Kit, _v: int) -> void:
	V.small_hut(k, Vector3(-0.6, 0, -0.9), {"w": 3.4, "paint": GOLD, "second": RED, "head": "crane", "medal": 0, "ridge": 5.2, "smokes": 0.35, "window": -0.95, "door": 0.7})
	k.inside(C.turned(Vector3(-0.4, 0, 1.9)), func() -> void:       # candles drying on a rack
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 1.1, 0, 0), Vector3(s * 1.1, 1.5, 0), 0.05, Kit.OLD, 6)
		k.beam(Vector3(-1.2, 1.42, 0), Vector3(1.2, 1.42, 0), 0.04, Kit.OLD, 6)
		for i in 11:
			k.lathe(Vector3(-1.0 + i * 0.2, 0.95, 0), [Vector2(0.035, 0), Vector2(0.035, 0.34), Vector2(0.005, 0.42)], Color(0.92, 0.80, 0.52), Kit.Stuff.CLAY, 7))
	k.lathe(Vector3(1.9, 0.25, 1.4), [Vector2(0.0, 0), Vector2(0.30, 0.06), Vector2(0.36, 0.32), Vector2(0.31, 0.46), Vector2(0.27, 0.46), Vector2(0, 0.40)], Kit.IRON, Kit.Stuff.IRON, 11)
	k.blob(Vector3(1.9, 0.05, 1.4), Vector3(0.8, 0.2, 0.8), Color.BLACK, Kit.Stuff.EMBER, 0.1, 3, 8)
	for i in 3:
		C.pot(k, Vector3(1.8 + (i % 2) * 0.42, 0, -0.6 + i * 0.4), 0.2, 0.34, Color(0.80, 0.62, 0.30))
	k.mark("work", Vector3(1.0, 0, 1.9))


static func markethall(k: Kit, _v: int) -> void:
	C.plinth(k, 10.6, 8.6, 0.45)
	k.inside(C.turned(Vector3(0, 0.45, 0)), func() -> void:
		for x in 4:
			for z in 3:
				C.post(k, Vector3(-4.6 + x * 3.07, 0, -3.6 + z * 3.6), 3.2, RED if (x + z) % 2 else BLUE, 0.2)
		C.skirt(k, 11.6, 9.6, 3.0, 5.6, 3.8, 5.6)
		C.walls(k, 5.2, 3.4, 1.5, 5.3, Kit.LOGWOOD, 0.16)
		round_about(k, 1.86, func() -> void: C.window(k, Vector3(0, 6.15, 0), GOLD, 0.6, 0.7, false, false))
		k.inside(C.turned(Vector3(0, 6.5, 0), PI / 2), func() -> void:
			var line := C.saddle(k, 2.7, 0.0, 4.2, -3.6, 3.6)
			for turn: float in [0.0, PI]:
				k.inside(C.turned(Vector3.ZERO, turn), func() -> void:
					C.gable(k, 1.75, 0.6, 4.0, 2.6, 1.0)
					C.trim(k, line, 3.64, RED, 1, 0.34, 0)
					C.finial(k, Vector3(0, 4.25, 3.6), "crane", 1.2, RED)))
		for turn: float in [0.0, PI]:
			k.inside(C.turned(Vector3.ZERO, turn), func() -> void: k.frieze(Vector3(-5.6, 2.95, 4.78), Vector3(5.6, 2.95, 4.78), 0.40, Z, RED, 2))
		for i in 3:
			C.table(k, Vector3(-3.0 + i * 3.0, 0, 1.6), 2.2)
			C.table(k, Vector3(-3.0 + i * 3.0, 0, -1.6), 2.2)
			for j in 4:
				C.basket(k, Vector3(-3.8 + i * 3.0 + j * 0.5, 0.78, 1.6), 0.19, 0.2, [Color(0.66, 0.16, 0.10), Color(0.62, 0.70, 0.40), Color(0.70, 0.45, 0.20), Color(0.52, 0.42, 0.30)][(i + j) % 4])
				k.box(Vector3(-3.8 + i * 3.0 + j * 0.5, 0.86, -1.6), Vector3(0.4, 0.14, 0.5), [RED, Color(0.34, 0.42, 0.52), Color(0.86, 0.82, 0.72), GOLD][(i + j) % 4], Kit.Stuff.CLOTH)
		k.mark("glow", Vector3(0, 2.2, 0), [11.0, 1.8])
		k.mark("work", Vector3(0, 0, 0.2)))
	V.cart(k, Vector3(-4.0, 0, 5.3), 1.45, "sacks")
	C.barrel(k, Vector3(4.6, 0, 4.9))
	C.steps(k, Vector3(0, 0, 4.3), 2.6, 0.45)


## Four roofs stacked above a square house: the sun on top, the gods inside.
static func temple(k: Kit, _v: int) -> void:
	C.plinth(k, 8.6, 8.6, 0.7)
	k.inside(C.turned(Vector3(0, 0.7, 0)), func() -> void:
		round_about(k, 3.7, func() -> void:       # an open walk all round
			for i in 4:
				C.post(k, Vector3(-3.6 + i * 2.4, 0, 0), 2.5, RED if i % 2 else BLUE, 0.13)
			k.frieze(Vector3(-3.8, 2.6, 0.12), Vector3(3.8, 2.6, 0.12), 0.40, Z, RED, 3))
		C.walls(k, 4.8, 4.8, 3.6, 0.0, Kit.LOGWOOD, 0.2)
		C.skirt(k, 9.4, 9.4, 2.55, 4.4, 4.4, 5.0, Kit.SHINGLE, Kit.Stuff.SCALE)
		C.walls(k, 3.6, 3.6, 1.8, 4.6, Kit.LOGWOOD, 0.17)
		C.skirt(k, 6.4, 6.4, 6.1, 2.8, 2.8, 8.0, Kit.SHINGLE, Kit.Stuff.SCALE)
		C.walls(k, 2.3, 2.3, 1.5, 7.7, Kit.LOGWOOD, 0.14)
		C.skirt(k, 4.2, 4.2, 9.0, 1.5, 1.5, 10.6, Kit.SHINGLE, Kit.Stuff.SCALE)
		C.skirt(k, 1.5, 1.5, 10.6, 0.1, 0.1, 14.6, Kit.SHINGLE, Kit.Stuff.SCALE)
		C.finial(k, Vector3(0, 14.6, 0), "cock", 1.1, GOLD)
		round_about(k, 0.0, func() -> void:
			C.disc(k, Vector3(0, 5.75, 2.0), 0.5, GOLD, 0, 0.1)
			C.dormer(k, Vector3(0, 3.6, 3.3), 1.5, 0.8, 1.7, RED, "crane")
			C.window(k, Vector3(0, 8.5, 1.31), BLUE, 0.4, 0.62, false, false)
			for s: float in [-1.0, 1.0]:
				C.window(k, Vector3(s * 1.6, 1.6, 2.6), GOLD, 0.5, 0.9, false))
		C.door(k, Vector3(0, 0, 2.62), BLUE, 1.5, 2.3, RED)
		k.mark("glow", Vector3(0, 1.8, 5.0), [11.0, 2.2]))
	C.steps(k, Vector3(0, 0, 4.35), 2.6, 0.7)
	for s: float in [-1.0, 1.0]:
		C.idol(k, Vector3(s * 2.6, 0, 5.2), 3.6, 0.28, RED if s > 0.0 else GOLD, "god" if s > 0.0 else "owl")
		k.mark("fire", Vector3(s * 1.7, 0.95, 5.6), [0.40, 8.0, 1.8])
		k.lathe(Vector3(s * 1.7, 0, 5.6), [Vector2(0.09, 0), Vector2(0.07, 0.7), Vector2(0.34, 0.9), Vector2(0.28, 0.9), Vector2(0, 0.8)], Kit.IRON, Kit.Stuff.IRON, 10)


## He guards the way up to it. Of the one across from him only the block is left.
static func lion(k: Kit, v: int) -> void:
	k.box(Vector3(0, 0.05, 0), Vector3(1.75, 1.0, 3.2), Kit.STONE * 0.88, Kit.Stuff.WALL, Basis(Z, 0.03))
	if v == 0 and k.far:
		k.box(Vector3(0, 1.15, -0.1), Vector3(0.75, 1.2, 2.3), Kit.STONE, Kit.Stuff.ROCK)
		k.box(Vector3(0, 1.95, 0.85), Vector3(0.85, 0.95, 0.85), Kit.STONE, Kit.Stuff.ROCK)
		return
	elif v == 0:
		k.inside(Transform3D(Basis(Z, 0.03), Vector3(0, 0.53, 0)), func() -> void: k.graft(preload("res://assets/lion.obj"), Kit.STONE * Color(1.0, 0.98, 0.92)))
	else:
		k.blob(Vector3(-0.25, 0.60, 1.05), Vector3(0.40, 0.34, 0.62), Kit.STONE, Kit.Stuff.ROCK, 0.10, 5, 9)
		k.blob(Vector3(0.9, 0.05, 2.3), Vector3(1.1, 0.8, 0.9), Kit.STONE * 0.95, Kit.Stuff.ROCK, 0.16, 5, 9)
	for i in 7:
		var a := k.rng.randf() * TAU
		k.blob(Vector3(cos(a) * 0.85, k.rng.randf_range(0.0, 0.5), sin(a) * 1.6), Vector3(0.5, 0.22, 0.6) * k.rng.randf_range(0.7, 1.4), k.tint(Color(0.40, 0.46, 0.24)), Kit.Stuff.MOSS, 0.2, 4, 8)


## One of the flat stones the old way was laid with, sunk in and tilted.
static func slab(k: Kit, _v: int) -> void:
	k.inside(Transform3D(Basis(Z, k.rng.randf_range(-0.07, 0.07)) * Basis(X, k.rng.randf_range(-0.07, 0.07)), Vector3(k.rng.randf_range(-0.2, 0.2), 0, 0)), func() -> void:
		k.blob(Vector3(0, -0.02, 0), Vector3(k.rng.randf_range(1.5, 1.9), 0.26, k.rng.randf_range(0.9, 1.2)), k.tint(Kit.STONE * 1.05), Kit.Stuff.ROCK, 0.14, 4, 8)
		k.blob(Vector3(k.rng.randf_range(-0.7, 0.7), 0.02, k.rng.randf_range(-0.4, 0.4)), Vector3(0.6, 0.18, 0.5), k.tint(Color(0.40, 0.46, 0.24)), Kit.Stuff.MOSS, 0.2, 4, 7))


## The face asleep in the rock, moss and turf on its crown. The water beside it comes from TrialView.
static func stonehead(k: Kit, _v: int) -> void:
	k.graft(preload("res://assets/stone_head.obj"), Kit.STONE * Color(1.0, 1.02, 1.03), Kit.Stuff.ROCK, 0.72)
	for i in 15:       # what has come off it
		var a := k.rng.randf_range(-2.4, 2.4) - PI / 2
		var p := Vector3(cos(a) * k.rng.randf_range(6.0, 7.2), 0.05, sin(a) * k.rng.randf_range(4.6, 6.0) - 0.8)
		k.blob(p, Vector3(1.3, 0.9, 1.1) * k.rng.randf_range(0.4, 1.3), k.tint(Kit.STONE * 0.92, 0.1), Kit.Stuff.ROCK, 0.16, 5, 9)


## A bowl of iron on a stone, for the fires of the watch.
static func firebowl(k: Kit, _v: int) -> void:
	k.lathe(Vector3(0, -0.2, 0), [Vector2(0.52, 0.0), Vector2(0.44, 0.28), Vector2(0.30, 0.52), Vector2(0.33, 0.86)], k.tint(Kit.STONE * 0.9), Kit.Stuff.WALL, 9)
	k.lathe(Vector3(0, 0.62, 0), [Vector2(0.16, 0.0), Vector2(0.46, 0.10), Vector2(0.64, 0.30), Vector2(0.67, 0.31), Vector2(0.60, 0.26), Vector2(0.30, 0.14), Vector2(0.0, 0.12)], Kit.IRON * 1.3, Kit.Stuff.IRON, 14)
	k.blob(Vector3(0, 0.80, 0), Vector3(0.95, 0.20, 0.95), Color.BLACK, Kit.Stuff.EMBER, 0.1, 3, 9)
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		k.beam(Vector3(cos(a) * 0.50, 0.86, sin(a) * 0.50), Vector3(-cos(a) * 0.12, 1.20, -sin(a) * 0.12), 0.055, k.tint(Color(0.22, 0.16, 0.13), 0.2), 6, Kit.Stuff.BARK)
	for i in 5:        # wood for the night
		k.beam(Vector3(0.62 + i % 3 * 0.17, 0.09 + i / 3 * 0.16, -0.62), Vector3(0.66 + i % 3 * 0.17, 0.09 + i / 3 * 0.16, 0.62), 0.085, k.tint(Color(0.60, 0.52, 0.46), 0.1), 7, Kit.Stuff.BIRCH)


## The old holy place by the river: a ring of scratched stones, posts with faces, a stone table. Nobody knows who built it.
static func shoreshrine(k: Kit, _v: int) -> void:
	for i in 11:
		var a := TAU * i / 11.0 + PI / 2
		if i == 0:
			continue
		var h := k.rng.randf_range(2.4, 4.2)
		k.inside(Transform3D(Basis(Y, -a + PI / 2) * Basis(X, k.rng.randf_range(-0.06, 0.1)), Vector3(cos(a) * 5.4, 0, sin(a) * 5.4)), func() -> void:
			k.blob(Vector3(0, h * 0.42, 0), Vector3(1.7, h * 1.15, 0.9), k.tint(Kit.STONE * 0.95, 0.1), Kit.Stuff.SCRATCHED if i % 2 else Kit.Stuff.ROCK, 0.10, 6, 9))
	k.blob(Vector3(0, 0.35, 0), Vector3(3.6, 0.9, 2.2), Kit.STONE, Kit.Stuff.SCRATCHED, 0.05, 5, 12)
	k.box(Vector3(0, 0.02, 0), Vector3(6.4, 0.10, 6.4), Kit.STONE * 0.9, Kit.Stuff.WALL)
	for i in 5:
		var a := -PI / 2 + (i - 2) * 0.62
		k.inside(C.turned(Vector3(cos(a) * 3.3, 0, sin(a) * 3.3), -a - PI / 2), func() -> void: C.idol(k, Vector3.ZERO, 3.2 + (2.0 if i == 2 else 0.0), 0.28 + (0.1 if i == 2 else 0.0), RED * 0.75, "owl" if i % 2 else "god"))
	for s: float in [-1.0, 1.0]:
		k.mark("fire", Vector3(s * 1.2, 0.85, 0), [0.4, 8.0, 1.8])
