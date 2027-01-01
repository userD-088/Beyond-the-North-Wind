class_name VillagePlans extends RefCounted
## Plans of the first age: log huts on field stones, open sheds, kilns and racks. See Carpenter for the parts.

const C := preload("res://src/world/carpenter.gd")
const RED := Kit.OXBLOOD
const BLUE := Kit.TURQUOISE
const GOLD := Kit.GOLD
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

static var PLANS := {
	"house": house, "woodcutter": woodcutter, "sawpit": sawpit, "collier": collier, "pier": pier, "field": field, "garden": garden,
	"gatherer": gatherer, "beekeeper": beekeeper, "hunter": hunter, "farmyard": farmyard, "bakery": bakery, "mill": mill, "brewery": brewery,
	"smokehouse": smokehouse, "weaver": weaver, "tailor": tailor, "tanner": tanner, "furrier": furrier, "potter": potter, "claypit": claypit,
	"bogpit": bogpit, "bloomery": bloomery, "smithy": smithy, "bowyer": bowyer, "carpenter": carpenter, "store": store, "landing": landing,
	"road": road, "tower": tower, "well": well, "idol": idol, "thing": thing, "bath": bath, "boatyard": boatyard, "herbalist": herbalist, "feasthall": feasthall,
	"tarkiln": tarkiln, "ropewalk": ropewalk, "basketmaker": basketmaker, "carver": carver, "cartwright": cartwright, "market": market,
	"hearth": hearth, "ship": ship, "sled": sled, "stump": stump, "boulder": boulder, "deadwood": deadwood }


## Six looks: plain, with a lean-to, raised on stone, with a wing, under thatch, with an upper floor.
static func house(k: Kit, v: int) -> void:
	var paint: Color = [RED, RED, BLUE, RED, GOLD, RED][v]
	var second: Color = [BLUE, GOLD, RED, BLUE, RED, GOLD][v]
	var m := -1.0 if v % 2 else 1.0
	var logs: Color = [Kit.LOGWOOD, Kit.LOGWOOD * 0.9, Kit.LOGWOOD, Kit.OLD * 0.95, Kit.LOGWOOD * 0.85, Kit.LOGWOOD][v]
	var o := {"paint": paint, "second": second, "logs": logs, "head": ["antler", "horse", "deer", "crane", "horse", "antler"][v], "strip": [0, 3, 1, 2, 0, 1][v], "base": [0.5, 0.3, 1.15, 0.4, 0.25, 0.45][v]}
	var w: float = [5.4, 4.6, 5.0, 4.6, 5.8, 5.0][v]
	var d: float = [5.2, 5.6, 5.2, 5.0, 5.4, 4.8][v]
	var h: float = [2.4, 2.3, 2.3, 2.4, 1.9, 4.2][v]
	var ridge: float = [7.1, 6.5, 7.7, 6.6, 6.4, 8.6][v]
	var loft := "u" in k.look
	if loft:
		h += 1.95
		ridge += 1.95
	var shift := Vector3([0.0, 0.7, 0.0, -1.2, 0.0, 0.0][v], 0, -0.95)
	if v == 4:
		o.merge({"roof": Kit.Stuff.THATCH, "shade": Kit.STRAW * 0.82, "hang": 1.15, "sweep": 0.0, "wide": 0.24})
	var base: float = o.base
	k.inside(C.turned(shift), func() -> void:
		C.hut(k, w, d, h, ridge, o)
		var front := d * 0.5 + 0.17
		var dx := m * w * 0.24
		C.door(k, Vector3(dx, base, front), second, 0.92, 1.80, paint)
		k.mark("glow", Vector3(dx, base + 1.7, front + 2.4), [8.5, 1.5])
		k.mark("door", Vector3(dx, 0, front + 2.6))
		if v == 1:
			C.steps(k, Vector3(dx, 0, front), 1.2, base)
		else:
			C.porch(k, Vector3(dx, 0, front), 1.75, 1.35, base, paint, second, v % 4, 2.05)
		C.window(k, Vector3(-dx - m * 0.12, base + 1.32, front), paint)
		C.window(k, Vector3(0, base + h + 0.95 - (0.35 if v == 4 else 0.0), front), second, 0.44, 0.52, false, v != 4)
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * (w * 0.5 + 0.17), 0, 0), s * PI / 2), func() -> void: C.window(k, Vector3(-0.3 * s, base + 1.32, 0), second))
		k.inside(C.turned(Vector3(0, 0, -front), PI), func() -> void: C.window(k, Vector3(0, base + 1.32, 0), second, 0.5, 0.6, false, false))
		var top := base + h
		if v in [0, 2, 5]:       # small gables looking out of the roof
			for s: float in [-1.0, 1.0]:
				k.inside(C.turned(Vector3(s * w * 0.40, top + (ridge - top) * 0.22, -0.5), s * PI / 2), func() -> void: C.dormer(k, Vector3.ZERO, 0.95, 0.75, 1.9, paint, "antler" if v != 2 else ""))
		if v == 1 and "l" not in k.look:               # a shed leaning on the side, full of wood
			C.lean_to(k, Vector3(-w * 0.5 - 2.2, 1.35, -d * 0.5 + 0.2), Vector3(-w * 0.5 - 2.2, 1.35, d * 0.5 - 0.6), Vector3(2.0, 1.15, 0))
			for z: float in [-d * 0.5 + 0.35, 0.0, d * 0.5 - 0.75]:
				k.beam(Vector3(-w * 0.5 - 2.0, -0.3, z), Vector3(-w * 0.5 - 2.0, 1.42, z), 0.10, k.tint(Kit.DARK), 7)
			C.woodpile(k, Vector3(-w * 0.5 - 0.75, 0, -d * 0.5 + 0.5), 13, 5, 0.9, -PI / 2)
		if v == 3 and "r" not in k.look:               # a wing to the right
			k.inside(C.turned(Vector3(w * 0.5 + 1.3, 0, -0.5), PI / 2), func() -> void:
				C.hut(k, 3.4, 2.6, 2.0, 5.0, {"paint": paint, "logs": logs, "head": "", "medal": -1, "base": 0.3, "back": 0.0, "over": 0.6, "hang": 0.6})
				C.window(k, Vector3(0, 1.45, 1.47), second, 0.55, 0.66))
		if v == 5:
			C.gallery(k, -w * 0.5 + 0.1, w * 0.5 - 0.1, base + 2.35, front - 0.05, 0.85, 1.65, paint, second, 1)
			C.window(k, Vector3(-m * w * 0.2, base + 3.35, front), paint, 0.55, 0.7, false)
		if loft:                 # the upper floor: a carved belt, a row of windows, and at every second house a gallery
			var floor := base + h - 1.95
			for turn: float in [0.0, PI]:
				k.inside(C.turned(Vector3.ZERO, turn), func() -> void: k.frieze(Vector3(-w * 0.5 - 0.3, floor + 0.05, front + 0.10), Vector3(w * 0.5 + 0.3, floor + 0.05, front + 0.10), 0.30, Z, paint, 1))
			for s: float in [-1.0, 1.0]:
				C.window(k, Vector3(s * w * 0.25, floor + 1.15, front), paint, 0.55, 0.72, v % 2 == 1)
				k.inside(C.turned(Vector3(s * (w * 0.5 + 0.17), 0, 0), s * PI / 2), func() -> void: C.window(k, Vector3(0.6 * s, floor + 1.15, 0), paint, 0.5, 0.66, false))
			if v % 2 == 0:
				C.gallery(k, -w * 0.5 + 0.1, w * 0.5 - 0.1, floor + 0.10, front - 0.05, 0.85, 1.65, paint, second, 1)
		var smoke := Vector3(0.0, ridge - 0.45, -d * 0.24)
		C.chimney(k, smoke, 0.85, paint)
		k.mark("smoke", smoke + Y * 1.55, [0.42]))
	if v != 1:
		C.woodpile(k, Vector3(-m * 3.3 - (0.7 if m > 0.0 else 0.0), 0, -1.0), 5, 5, 0.9, 0.0 if v % 3 else 0.2)
	C.barrel(k, Vector3(-m * 2.9, 0, 2.2), 0.28, 0.72, true)
	if v % 3 == 0:
		C.bench(k, Vector3(-m * 1.5, 0, 2.55), 1.3)
	elif v % 3 == 1:
		C.rack(k, Vector3(m * 2.2, 0, 3.0), 1.9, "cloth", 0.2)
	else:
		for i in 3:
			C.pot(k, Vector3(-m * (1.2 + i * 0.42), 0, 2.45 + (i % 2) * 0.2), 0.19, 0.34)


static func shed(k: Kit, w: float, d: float, low: float, high: float, o := {}) -> void:
	if k.body.is_empty():
		k.body = o.merged({"at": k.at, "w": w, "d": d, "h": low, "ridge": high, "base": 0.0, "paint": o.get("paint", RED), "logs": Kit.LOGWOOD}, true)
	var posts: int = o.get("posts", 3)
	for i in posts:
		var x := lerpf(-w * 0.5, w * 0.5, float(i) / (posts - 1))
		k.beam(Vector3(x, -0.4, -d * 0.5), Vector3(x, low, -d * 0.5), 0.12, k.tint(Kit.LOGWOOD), 7)
		k.beam(Vector3(x, -0.4, d * 0.5), Vector3(x, high, d * 0.5), 0.12, k.tint(Kit.LOGWOOD), 7)
		if not k.far:
			k.beam(Vector3(x, high - 0.75, d * 0.5), Vector3(x + (0.55 if i == 0 else -0.55), high, d * 0.5), 0.06, Kit.DARK, 5, Kit.Stuff.LOG, -1.0, false)
	k.beam(Vector3(-w * 0.5 - 0.35, low + 0.06, -d * 0.5), Vector3(w * 0.5 + 0.35, low + 0.06, -d * 0.5), 0.12, k.tint(Kit.LOGWOOD))
	k.beam(Vector3(-w * 0.5 - 0.35, high + 0.06, d * 0.5), Vector3(w * 0.5 + 0.35, high + 0.06, d * 0.5), 0.12, k.tint(Kit.LOGWOOD))
	var rise := (high - low) / d
	var a := Vector3(w * 0.5 + 0.55, low - 0.55 * rise + 0.18, -d * 0.5 - 0.55)
	var b := Vector3(-w * 0.5 - 0.55, a.y, a.z)
	C.lean_to(k, a, b, Vector3(0, (d + 1.15) * rise, d + 1.15), o.get("shade", Kit.SHINGLE), o.get("roof", Kit.Stuff.SHINGLE))
	if o.has("paint"):
		k.frieze(Vector3(-w * 0.5 - 0.55, high + 0.30, d * 0.5 + 0.62), Vector3(w * 0.5 + 0.55, high + 0.30, d * 0.5 + 0.62), 0.24, Z, o.paint, o.get("strip", 0))
	if o.get("back", true):
		var y := 0.2
		while y < low - 0.1:
			k.beam(Vector3(-w * 0.5 - 0.15, y, -d * 0.5 - 0.06), Vector3(w * 0.5 + 0.15, y, -d * 0.5 - 0.06), 0.14, k.tint(Kit.LOGWOOD, 0.13), 7)
			y += 0.27


static func woodcutter(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -1.0)), func() -> void:
		shed(k, 4.4, 2.5, 2.0, 2.9, {"paint": RED, "strip": 2})
		C.woodpile(k, Vector3(-2.0, 0, -0.55), 8, 7, 1.0)
		C.woodpile(k, Vector3(0.35, 0, -0.55), 7, 5, 1.0))
	for r in 3:
		for i in 4 - r:
			var y := 0.22 + r * 0.38
			var z := 1.35 + (i + r * 0.5) * 0.46
			k.beam(Vector3(-2.8 + k.rng.randf_range(-0.15, 0.15), y, z), Vector3(0.4 + k.rng.randf_range(-0.25, 0.25), y, z), 0.22 + k.rng.randf_range(-0.02, 0.02), k.tint(Color(0.62, 0.55, 0.50), 0.14), 9, [Kit.Stuff.BIRCH, Kit.Stuff.BARK, Kit.Stuff.BARK][(i + r) % 3])
	k.beam(Vector3(1.7, -0.1, 1.9), Vector3(1.7, 0.55, 1.9), 0.34, k.tint(Kit.OLD), 11, Kit.Stuff.BARK)
	axe(k, Vector3(1.72, 0.55, 1.9))
	for i in 14:
		var a := k.rng.randf() * TAU
		var p := Vector3(1.8, 0.06, 1.9) + Vector3(cos(a), 0, sin(a)) * k.rng.randf_range(0.5, 1.15)
		k.beam(p, p + Vector3(cos(a * 3.0), 0.03, sin(a * 3.0)) * 0.42, 0.07, k.tint(Kit.CUT), 4, Kit.Stuff.PLANK)
	k.mark("work", Vector3(1.7, 0, 2.7))


static func axe(k: Kit, at: Vector3) -> void:
	k.beam(at + Vector3(0.02, 0.06, 0), at + Vector3(0.52, 0.62, -0.08), 0.03, Kit.CUT, 6, Kit.Stuff.PLANK)
	k.box(at + Vector3(0.0, 0.10, 0), Vector3(0.24, 0.17, 0.045), Kit.IRON * 1.4, Kit.Stuff.IRON, Basis(Z, -0.8))


static func sawpit(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0.4, 0, -1.2)), func() -> void: shed(k, 6.0, 2.6, 2.3, 3.3, {"posts": 4, "paint": BLUE, "strip": 1}))
	for x: float in [-1.7, 1.7]:       # the trunk lies high on trestles, one saws from above, one from below
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(x + s * 0.55, 0, 1.6), Vector3(x - s * 0.12, 1.85, 1.6), 0.09, Kit.DARK, 6)
			k.beam(Vector3(x, 0, 1.6 + s * 0.6), Vector3(x, 1.6, 1.6 + s * 0.12), 0.09, Kit.DARK, 6)
	k.beam(Vector3(-2.6, 2.02, 1.6), Vector3(2.7, 2.02, 1.6), 0.26, k.tint(Color(0.70, 0.55, 0.42)), 10, Kit.Stuff.BARK)
	k.box(Vector3(0.3, 2.02, 1.6), Vector3(0.05, 2.0, 0.24), Kit.IRON * 1.5, Kit.Stuff.IRON)
	for y: float in [1.0, 3.04]:
		k.beam(Vector3(0.3, y, 1.25), Vector3(0.3, y, 1.95), 0.035, Kit.CUT, 6, Kit.Stuff.PLANK)
	for r in 6:
		for i in 4:
			k.box(Vector3(-0.9 + (r % 2) * 0.05, 0.12 + r * 0.13, -1.75 + i * 0.36), Vector3(3.6 + k.rng.randf_range(-0.2, 0.2), 0.06, 0.31), k.tint(Kit.HONEY, 0.12), Kit.Stuff.PLANK)
	for i in 5:
		k.beam(Vector3(2.3, 0.24 + (i / 3) * 0.42, -1.7 + (i % 3) * 0.47 + (i / 3) * 0.23), Vector3(3.9, 0.24 + (i / 3) * 0.42, -1.7 + (i % 3) * 0.47 + (i / 3) * 0.23), 0.22, k.tint(Color(0.55, 0.45, 0.38)), 9, Kit.Stuff.BARK)
	k.blob(Vector3(0.3, 0.02, 1.6), Vector3(1.9, 0.34, 1.0), Color(0.86, 0.70, 0.46), Kit.Stuff.THATCH, 0.1, 4, 9)
	k.mark("work", Vector3(0.3, 0, 2.5))


static func collier(k: Kit, _v: int) -> void:
	k.lathe(Vector3(0.5, 0, -0.5), [Vector2(1.75, -0.2), Vector2(1.72, 0.35), Vector2(1.50, 0.95), Vector2(1.05, 1.55), Vector2(0.45, 1.90), Vector2(0.16, 1.96)], Color(0.34, 0.28, 0.20), Kit.Stuff.MOSS, 14)
	k.blob(Vector3(0.5, 1.88, -0.5), Vector3(0.42, 0.2, 0.42), Color.BLACK, Kit.Stuff.EMBER, 0.1, 3, 8)
	k.mark("smoke", Vector3(0.5, 2.3, -0.5), [0.9])
	for i in 9:
		var a := TAU * i / 9.0
		k.beam(Vector3(0.5 + cos(a) * 1.95, 0, -0.5 + sin(a) * 1.95), Vector3(0.5 + cos(a) * 1.25, 1.35, -0.5 + sin(a) * 1.25), 0.06, k.tint(Kit.OLD), 5)
	C.woodpile(k, Vector3(-2.7, 0, 1.9), 7, 4, 1.0)
	k.blob(Vector3(1.6, 0.05, 2.2), Vector3(1.7, 0.75, 1.1), Color(0.12, 0.11, 0.11), Kit.Stuff.ROCK, 0.18, 4, 9)
	C.basket(k, Vector3(0.35, 0, 2.3), 0.30, 0.42, Color(0.12, 0.11, 0.11))
	k.inside(C.turned(Vector3(-2.0, 0, -1.4), 0.5), func() -> void:   # a turf hut for the night watch
		C.saddle(k, 1.05, 0.05, 1.85, -0.9, 0.9, Color(0.40, 0.36, 0.22), Kit.Stuff.THATCH, 0.0)
		C.gable(k, 0.95, 0.0, 1.75, -0.7, -1.0, Kit.OLD, 0.09))
	k.mark("work", Vector3(1.0, 0, 2.6))


static func pier(k: Kit, _v: int) -> void:
	C.deck(k, 2.0, -5.0, 3.4)
	k.inside(C.turned(Vector3(0, 0.02, 3.0)), func() -> void:
		C.hut(k, 2.3, 2.0, 1.75, 3.95, {"paint": BLUE, "head": "crane", "base": 0.05, "plinth": false, "r": 0.13, "hang": 0.45, "over": 0.55, "back": 0.5, "wide": 0.2, "size": 0.6, "medal": -1})
		k.inside(C.turned(Vector3(0, 0, -1.13), PI), func() -> void: C.door(k, Vector3(0, 0.05, 0), RED, 0.75, 1.45, BLUE)))
	C.rack(k, Vector3(-0.1, 0, -0.1), 1.8, "fish")
	C.rack(k, Vector3(-0.1, 0, 0.95), 1.8, "fish")
	C.barrel(k, Vector3(0.7, 0, -2.2), 0.24, 0.55, true)
	C.basket(k, Vector3(0.1, 0, -2.5), 0.26, 0.30, Color(0.56, 0.58, 0.58), Kit.Stuff.FUR)
	k.blob(Vector3(-0.6, 0.10, -3.3), Vector3(0.9, 0.30, 0.8), Color(0.42, 0.38, 0.30), Kit.Stuff.WICKER)
	boat(k, Vector3(1.85, -0.62, -2.6), 4.2, 1.15)
	k.mark("work", Vector3(0.2, 0, -4.2))


static func boat(k: Kit, at: Vector3, length: float, w: float, angle := 0.0) -> void:
	k.inside(C.turned(at, angle), func() -> void:
		C.hull(k, length, w, 0.62, Kit.DARK, 0.35)
		for z: float in [-0.16, 0.18]:
			k.box(Vector3(0, 0.28, z * length), Vector3(w * 0.84, 0.05, 0.26), Kit.HONEY)
		k.beam(Vector3(-0.2, 0.36, -length * 0.3), Vector3(0.15, 0.42, length * 0.36), 0.03, Kit.CUT, 6, Kit.Stuff.PLANK))


static func field(k: Kit, _v: int) -> void:
	hedge(k, 1.5)
	scarecrow(k, Vector3(k.half.x * 0.53, 0, -k.half.y * 0.44))
	if k.half.x * k.half.y > 110.0:
		scarecrow(k, Vector3(-k.half.x * 0.47, 0, k.half.y * 0.36))


## Wattle round the whole plot with a gap in the middle of the front, so many metres to each side.
static func hedge(k: Kit, gap: float, h := 0.95) -> void:
	var at := k.half - Vector2(0.2, 0.2)
	C.hurdle(k, Vector3(-at.x, 0, -at.y), Vector3(at.x, 0, -at.y), h)
	for s: float in [-1.0, 1.0]:
		C.hurdle(k, Vector3(s * at.x, 0, -at.y), Vector3(s * at.x, 0, at.y), h)
		C.hurdle(k, Vector3(s * at.x, 0, at.y), Vector3(s * gap, 0, at.y), h)


static func scarecrow(k: Kit, at: Vector3) -> void:
	k.beam(at - Y * 0.3, at + Y * 1.95, 0.045, Kit.OLD, 5)
	k.beam(at + Vector3(-0.8, 1.42, 0), at + Vector3(0.8, 1.48, 0), 0.035, Kit.OLD, 5)
	k.carve(C._moved([-0.72, 1.55, 0.72, 1.60, 0.68, 1.22, 0.32, 1.16, 0.46, 0.55, 0.10, 0.66, -0.12, 0.50, -0.42, 0.60, -0.30, 1.16, -0.70, 1.18], Vector2(at.x, at.y)), 0.14, Color(0.58, 0.47, 0.34), at.z, Kit.Stuff.CLOTH, true)
	k.blob(at + Y * 1.86, Vector3(0.32, 0.38, 0.32), Color(0.78, 0.68, 0.46), Kit.Stuff.CLOTH, 0.06, 5, 8)
	k.lathe(at + Y * 1.96, [Vector2(0.30, 0), Vector2(0.15, 0.05), Vector2(0.0, 0.28)], Color(0.60, 0.50, 0.30), Kit.Stuff.THATCH, 8)


static func garden(k: Kit, _v: int) -> void:
	hedge(k, 0.9, 0.85)
	var at := k.half - Vector2(0.3, 0.3)
	var beds := ceili((at.x * 2.0 - 2.2) / 6.5)      # a path between them where they would be too long
	var long := (at.x * 2.0 - 2.2) / beds
	for r in roundi((at.y * 2.0 - 0.7) / 0.95):
		for i in beds:
			k.blob(Vector3(-at.x + 0.7 + (i + 0.5) * long, 0.0, -at.y + 0.7 + r * 0.95), Vector3(long - (0.5 if beds > 1 else 0.0), 0.36, 0.56), Color(0.27, 0.20, 0.14), Kit.Stuff.CLAY, 0.05, 4, 8)
	k.inside(C.turned(Vector3(at.x - 0.95, 0, -at.y + 1.1), -0.15), func() -> void:
		C.hut(k, 1.4, 1.4, 1.45, 2.9, {"paint": BLUE, "head": "", "medal": -1, "r": 0.11, "hang": 0.35, "over": 0.35, "back": 0.3, "wide": 0.16, "base": 0.15})
		C.door(k, Vector3(0, 0.15, 0.82), RED, 0.62, 1.25, BLUE))
	C.basket(k, Vector3(at.x - 1.1, 0, -at.y + 4.0), 0.30, 0.36, Color(0.62, 0.70, 0.40), Kit.Stuff.MOSS)
	for i in 4:
		k.beam(Vector3(at.x - 0.8 - i * 0.12, 0, -at.y + 3.2), Vector3(at.x - 0.6 - i * 0.05, 1.5, -at.y + 2.8), 0.025, Kit.CUT, 5, Kit.Stuff.PLANK)
	k.mark("work", Vector3(0, 0, 1.4))


static func small_hut(k: Kit, at: Vector3, o := {}) -> void:
	var w: float = o.get("w", 3.2)
	var d: float = o.get("d", 3.2)
	var base: float = o.get("base", 0.28)
	k.inside(C.turned(at, o.get("turn", 0.0)), func() -> void:
		var q := {"paint": RED, "head": "horse", "base": base, "r": 0.15, "hang": 0.65, "over": 0.75, "back": 0.45, "wide": 0.24, "size": 0.72}
		q.merge(o, true)
		C.hut(k, w, d, o.get("h", 1.85), o.get("ridge", 5.0), q)
		var front := d * 0.5 + 0.15
		var dx: float = o.get("door", 0.0)
		C.door(k, Vector3(dx, base, front), o.get("second", BLUE), 0.85, 1.6, q.paint)
		C.steps(k, Vector3(dx, 0, front + 0.05), 1.1, base)
		if o.has("window"):
			C.window(k, Vector3(o.window, base + 1.10, front), o.get("second", BLUE), 0.5, 0.6, o.get("shutters", false))
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * front * w / d, 0, 0), s * PI / 2), func() -> void: C.window(k, Vector3(0, base + 1.12, 0), q.paint, 0.46, 0.56, false, false))
		if o.get("smokes", 0.0) > 0.0:
			C.chimney(k, Vector3(0, o.get("ridge", 5.0) - 0.4, -d * 0.25), 0.75, q.paint, 0.45)
			k.mark("smoke", Vector3(0, o.get("ridge", 5.0) + 0.95, -d * 0.25), [o.smokes])
		k.mark("glow", Vector3(dx, base + 1.4, front + 1.6), [6.5, 1.2]))


static func gatherer(k: Kit, _v: int) -> void:
	small_hut(k, Vector3(-0.8, 0, -1.0), {"roof": Kit.Stuff.THATCH, "shade": Kit.STRAW * 0.75, "paint": BLUE, "second": RED, "head": "deer", "medal": 2, "h": 1.6, "ridge": 4.5, "sweep": 0.0, "window": -1.05})
	C.rack(k, Vector3(1.9, 0, 0.2), 1.9, "herb", 1.3)
	C.table(k, Vector3(-1.2, 0, 1.9), 1.7)
	C.basket(k, Vector3(-1.7, 0.78, 1.9), 0.22, 0.24, Color(0.30, 0.13, 0.32))
	C.basket(k, Vector3(-1.15, 0.78, 1.95), 0.22, 0.24, Color(0.66, 0.16, 0.10))
	C.basket(k, Vector3(-0.65, 0.78, 1.85), 0.22, 0.24, Color(0.62, 0.45, 0.28))
	C.basket(k, Vector3(0.4, 0, 1.7), 0.32, 0.40, Color(0.66, 0.50, 0.34))
	C.basket(k, Vector3(1.0, 0, 2.1), 0.28, 0.36, Color(0.52, 0.42, 0.30))
	k.mark("work", Vector3(-1.2, 0, 2.6))


static func beekeeper(k: Kit, _v: int) -> void:
	small_hut(k, Vector3(-1.1, 0, -1.2), {"w": 2.8, "d": 2.8, "paint": GOLD, "second": BLUE, "head": "crane", "medal": 0, "ridge": 4.7})
	for p: Array in [[1.5, -1.9, 0.2], [2.2, -0.7, -0.3], [1.5, 0.5, 0.1], [2.3, 1.6, 0.4]]:       # hollow logs for the bees
		k.inside(C.turned(Vector3(p[0], 0, p[1]), p[2] - 0.4), func() -> void:
			k.beam(Vector3(0, 0.12, 0), Vector3(0, 1.25, 0), 0.30, k.tint(Color(0.60, 0.48, 0.36)), 11, Kit.Stuff.BARK)
			k.lathe(Vector3(0, 1.25, 0), [Vector2(0.50, -0.02), Vector2(0.26, 0.16), Vector2(0.0, 0.42)], Kit.STRAW, Kit.Stuff.THATCH, 9)
			k.box(Vector3(0, 0.62, 0.30), Vector3(0.18, 0.04, 0.04), Color(0.05, 0.04, 0.03))
			k.box(Vector3(0, 0.56, 0.33), Vector3(0.24, 0.03, 0.12), Kit.CUT)
			k.box(Vector3(0, 0.05, 0), Vector3(0.75, 0.12, 0.75), Kit.OLD))
	C.table(k, Vector3(-1.6, 0, 1.9), 1.5)
	for i in 3:
		C.pot(k, Vector3(-2.1 + i * 0.45, 0.78, 1.9), 0.15, 0.28, Color(0.74, 0.50, 0.24))
	k.mark("work", Vector3(0.6, 0, 1.2))


static func hunter(k: Kit, _v: int) -> void:
	small_hut(k, Vector3(-0.8, 0, -1.0), {"logs": Kit.DARK * 1.05, "head": "deer", "medal": 2, "second": GOLD})
	k.inside(C.turned(Vector3(-0.8, 2.85, 1.0)), func() -> void: antler_rack(k, 0.7))
	C.rack(k, Vector3(2.1, 0, -0.9), 2.2, "pelt", 1.35, 1.8)
	C.rack(k, Vector3(1.7, 0, 1.9), 2.1, "pelt", 0.25, 1.8)
	C.woodpile(k, Vector3(-2.8, 0, 1.9), 4, 3, 0.7)
	k.mark("work", Vector3(0.6, 0, 1.4))


## Real antlers on a board.
static func antler_rack(k: Kit, size: float) -> void:
	k.lathe(Vector3(0, -0.1, 0), [Vector2(0.0, 0), Vector2(0.10, 0.05), Vector2(0.12, 0.2), Vector2(0.0, 0.3)], Color(0.80, 0.74, 0.62), Kit.Stuff.CLAY, 7)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * 0.05, 0.12, 0.05) * size
		var b := Vector3(s * 0.55, 0.38, 0.20) * size
		var c := Vector3(s * 0.90, 0.95, 0.30) * size
		k.beam(a, b, 0.045 * size, Color(0.74, 0.64, 0.50), 6, Kit.Stuff.CLAY, 0.04 * size, false)
		k.beam(b, c, 0.04 * size, Color(0.74, 0.64, 0.50), 6, Kit.Stuff.CLAY, 0.012, false)
		for t: float in [0.3, 0.75, 1.3, 1.7]:
			var p := a.lerp(b, t) if t < 1.0 else b.lerp(c, t - 1.0)
			k.beam(p, p + Vector3(s * 0.05, 0.36, 0.10) * size, 0.028 * size, Color(0.78, 0.68, 0.54), 5, Kit.Stuff.CLAY, 0.006, false)


static func farmyard(k: Kit, _v: int) -> void:
	var at := k.half - Vector2(0.3, 0.4)
	k.inside(C.turned(Vector3(-at.x + 3.1, 0, -at.y + 2.6)), func() -> void:       # the byre
		C.hut(k, 5.2, 3.8, 1.9, 5.6, {"paint": RED, "head": "horse", "roof": Kit.Stuff.THATCH, "shade": Kit.STRAW * 0.8, "sweep": 0.0, "base": 0.2, "strip": 2, "medal": 2})
		C.door(k, Vector3(0, 0.2, 2.05), Kit.OLD, 1.7, 1.75, RED)
		C.window(k, Vector3(-1.75, 1.45, 2.07), BLUE, 0.45, 0.42, false, false)
		C.window(k, Vector3(1.75, 1.45, 2.07), BLUE, 0.45, 0.42, false, false))
	C.rails(k, Vector3(-at.x, 0, at.y), Vector3(-1.2, 0, at.y))
	C.rails(k, Vector3(1.2, 0, at.y), Vector3(at.x, 0, at.y))
	C.rails(k, Vector3(at.x, 0, at.y), Vector3(at.x, 0, -at.y))
	C.rails(k, Vector3(at.x, 0, -at.y), Vector3(-at.x + 6.3, 0, -at.y))
	C.rails(k, Vector3(-at.x, 0, -at.y + 5.0), Vector3(-at.x, 0, at.y))
	haystack(k, Vector3(at.x - 1.8, 0, -at.y + 1.7), 1.15, 2.7)
	for i in int((at.x * 2.0 - 9.0) / 2.4):
		haystack(k, Vector3(at.x - 4.0 - i * 2.4, 0, -at.y + 1.2 + 0.3 * (i % 2)), 0.9 + 0.2 * (i % 2), 2.1 + 0.4 * (i % 2))
	for i in int(at.y / 4.0):
		trough(k, Vector3(at.x - 2.1, 0, -at.y + 6.0 + i * 5.0), 2.2, 0.3)
	k.inside(C.turned(Vector3(-at.x + 1.1, 0, -at.y + 6.6), 0.3), func() -> void:   # hens
		k.box(Vector3(0, 0.75, 0), Vector3(1.1, 0.8, 0.9), Kit.OLD, Kit.Stuff.BOARDS)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * 0.45, 0.2, 0), Vector3(0.09, 0.5, 0.8), Kit.DARK)
		C.saddle(k, 0.8, 1.05, 1.75, -0.65, 0.65)
		k.box(Vector3(0, 0.25, 0.75), Vector3(0.24, 0.04, 0.95), Kit.CUT, Kit.Stuff.PLANK, Basis(X, 0.55)))
	k.mark("work", Vector3(2.0, 0, 2.6))


static func haystack(k: Kit, at: Vector3, r: float, h: float) -> void:
	k.beam(at - Y * 0.2, at + Y * (h + 0.45), 0.05, Kit.OLD, 5)
	k.lathe(at, [Vector2(r * 0.80, -0.1), Vector2(r, h * 0.28), Vector2(r * 0.96, h * 0.50), Vector2(r * 0.62, h * 0.78), Vector2(r * 0.18, h)], k.tint(Color(0.66, 0.60, 0.34)), Kit.Stuff.THATCH, 13)


static func trough(k: Kit, at: Vector3, length: float, angle := 0.0) -> void:
	k.inside(C.turned(at, angle), func() -> void:
		k.box(Vector3(0, 0.22, 0), Vector3(length, 0.06, 0.42), Kit.OLD)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0, 0.36, s * 0.24), Vector3(length, 0.34, 0.06), k.tint(Kit.OLD))
			k.box(Vector3(s * length * 0.5, 0.36, 0), Vector3(0.06, 0.34, 0.5), k.tint(Kit.OLD))
			k.beam(Vector3(s * length * 0.38, 0, -0.3), Vector3(s * length * 0.38, 0, 0.3), 0.10, Kit.DARK, 6)
		k.box(Vector3(0, 0.44, 0), Vector3(length * 0.95, 0.02, 0.4), Color(0.16, 0.22, 0.24), Kit.Stuff.IRON))


static func clay_oven(k: Kit, at: Vector3, size := 1.0, chimney := 2.6) -> void:
	k.inside(C.turned(at), func() -> void:
		C.plinth(k, 1.9 * size, 1.9 * size, 0.55, Kit.STONE, 0.3)
		k.lathe(Vector3(0, 0.55, 0), [Vector2(0.90, 0) * size, Vector2(0.92, 0.35) * size, Vector2(0.78, 0.75) * size, Vector2(0.45, 1.02) * size, Vector2(0.0, 1.10) * size], Color(0.80, 0.70, 0.56), Kit.Stuff.CLAY, 14)
		k.lathe(Vector3(0, 0.55, -0.55 * size), [Vector2(0.30, 0.2), Vector2(0.26, chimney - 0.9), Vector2(0.33, chimney - 0.75), Vector2(0.33, chimney - 0.55), Vector2(0.20, chimney - 0.55)], Color(0.76, 0.66, 0.52), Kit.Stuff.CLAY, 9)
		k.plate(Vector3(0, 0.55 + 0.30 * size, 0.93 * size), X * 0.62 * size, Y * 0.50 * size, Color.BLACK, Kit.Stuff.EMBER)
		k.box(Vector3(0, 0.55, 1.02 * size), Vector3(0.95 * size, 0.09, 0.34), Kit.STONE, Kit.Stuff.ROCK)
		k.mark("smoke", Vector3(0, chimney + 0.2, -0.55 * size), [0.6])
		k.mark("glow", Vector3(0, 1.0, 1.9 * size), [6.0, 1.7]))


static func bakery(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.35, 0, -1.7)), func() -> void:
		C.hut(k, 4.0, 3.6, 2.1, 5.9, {"paint": GOLD, "head": "cock", "strip": 3, "medal": 0, "base": 0.35})
		C.window(k, Vector3(-0.95, 1.65, 1.97), RED, 0.6, 0.68)
		C.door(k, Vector3(0.80, 0.35, 1.97), BLUE, 0.88, 1.7, RED)
		C.steps(k, Vector3(0.80, 0, 2.02), 1.1, 0.35)
		k.mark("glow", Vector3(0.6, 1.7, 3.6), [6.0, 1.2]))
	clay_oven(k, Vector3(1.55, 0, 2.05))
	C.table(k, Vector3(-1.3, 0, 2.6), 1.8, 0.8)
	for i in 8:
		k.blob(Vector3(-2.0 + (i % 4) * 0.46, 0.90, 2.42 + (i / 4) * 0.36), Vector3(0.40, 0.24, 0.30), k.tint(Color(0.70, 0.42, 0.20)), Kit.Stuff.CLAY, 0.04, 5, 8)
	k.beam(Vector3(2.75, 0.0, 3.0), Vector3(2.62, 2.0, 2.6), 0.03, Kit.CUT, 5, Kit.Stuff.PLANK)
	C.woodpile(k, Vector3(2.0, 0, 0.3), 4, 4, 0.7)
	C.sack(k, Vector3(-2.5, 0, 1.4), 0.5)
	C.sack(k, Vector3(-2.0, 0, 1.2), 0.5)
	k.mark("work", Vector3(0.6, 0, 3.2))


## A water mill; stands on the bank with its wheel in the river, which lies at -z.
static func mill(k: Kit, _v: int) -> void:
	for x: float in [-1.9, 0.3]:
		for z: float in [-2.6, -0.4, 1.8]:
			k.beam(Vector3(x, -4.0, z), Vector3(x, 0.4, z), 0.20, k.tint(Kit.DARK), 8)
	k.box(Vector3(-0.8, 0.30, -0.4), Vector3(3.6, 0.16, 5.8), Kit.OLD, Kit.Stuff.BOARDS)
	k.inside(C.turned(Vector3(-0.8, 0.35, -0.7)), func() -> void:
		C.hut(k, 2.9, 3.4, 2.5, 5.9, {"paint": BLUE, "head": "crane", "strip": 0, "medal": 1, "base": 0.05, "plinth": false, "hang": 0.65, "over": 0.8})
		C.door(k, Vector3(0, 0.05, 1.87), RED, 0.95, 1.7, BLUE)
		C.window(k, Vector3(0, 2.85, 1.85), RED, 0.42, 0.45, false, false)
		k.mark("glow", Vector3(0, 1.6, 3.4), [6.0, 1.2]))
	k.inside(C.turned(Vector3(1.75, -0.15, -1.6)), func() -> void:      # the wheel
		k.beam(Vector3(-1.5, 0, 0), Vector3(0.75, 0, 0), 0.13, Kit.DARK, 8)
		var n := 6 if k.far else 14
		for x: float in [-0.42, 0.42]:
			for i in n:
				var a := TAU * i / n
				var b := TAU * (i + 1) / n
				k.beam(Vector3(x, cos(a) * 1.55, sin(a) * 1.55), Vector3(x, cos(b) * 1.55, sin(b) * 1.55), 0.075, Kit.OLD, 5, Kit.Stuff.PLANK, -1.0, false)
				if i % 2 == 0:
					k.beam(Vector3(x, 0, 0), Vector3(x, cos(a) * 1.55, sin(a) * 1.55), 0.05, Kit.OLD, 5, Kit.Stuff.PLANK, -1.0, false)
		for i in n:
			var a := TAU * i / n
			k.box(Vector3(0, cos(a) * 1.55, sin(a) * 1.55), Vector3(0.95, 0.50, 0.05), k.tint(Kit.OLD), Kit.Stuff.PLANK, Basis(X, -a)))
	C.deck(k, 1.6, 1.8, 4.8)
	for i in 5:
		C.sack(k, Vector3(-2.3 + (i % 3) * 0.55, 0.38, 2.15 + (i / 3) * 0.5), 0.5)
	k.mark("work", Vector3(0.2, 0.4, 2.8))


static func brewery(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.6, 0, -1.4)), func() -> void:
		C.hut(k, 5.0, 4.2, 2.3, 6.8, {"paint": RED, "head": "deer", "strip": 1, "medal": 0, "base": 0.4})
		C.door(k, Vector3(0.0, 0.4, 2.27), GOLD, 1.3, 1.8, RED)
		C.steps(k, Vector3(0, 0, 2.3), 1.6, 0.4)
		for x: float in [-1.65, 1.65]:
			C.window(k, Vector3(x, 1.75, 2.27), BLUE, 0.55, 0.66, false)
		C.chimney(k, Vector3(0, 6.35, -0.9), 0.9, RED)
		k.mark("smoke", Vector3(0, 7.9, -0.9), [0.55])
		k.mark("glow", Vector3(0, 1.8, 4.2), [7.0, 1.5]))
	k.lathe(Vector3(2.9, 0, 0.6), [Vector2(0.95, 0), Vector2(1.0, 0.6), Vector2(0.95, 1.25), Vector2(0.86, 1.25), Vector2(0.86, 1.05), Vector2(0, 1.05)], k.tint(Kit.HONEY), Kit.Stuff.PLANK, 14)
	for y: float in [0.25, 0.95]:
		k.lathe(Vector3(2.9, 0, 0.6), [Vector2(1.0, y - 0.04), Vector2(1.0, y + 0.04)], Kit.IRON, Kit.Stuff.IRON, 14)
	for i in 6:
		C.barrel(k, Vector3(1.0 + (i % 3) * 0.68, 0 if i < 3 else 0.78, 2.7 + (i / 3) * 0.1), 0.30, 0.78)
	C.table(k, Vector3(-2.2, 0, 2.7), 1.7)
	for i in 4:
		k.lathe(Vector3(-2.8 + i * 0.35, 0.78, 2.6 + (i % 2) * 0.2), [Vector2(0.07, 0), Vector2(0.08, 0.16), Vector2(0.065, 0.16), Vector2(0, 0.12)], Kit.CUT, Kit.Stuff.PLANK, 8)
	k.mark("work", Vector3(2.3, 0, 1.9))


static func smokehouse(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -0.9)), func() -> void:
		C.hut(k, 2.3, 2.3, 2.5, 5.5, {"logs": Kit.DARK * 0.85, "paint": RED, "head": "crane", "medal": -1, "hang": 0.5, "over": 0.55, "back": 0.45, "wide": 0.2, "size": 0.6})
		C.door(k, Vector3(0, 0.25, 1.30), Kit.OLD * 0.8, 0.8, 1.55, RED)
		k.mark("smoke", Vector3(0, 5.6, 0.0), [0.85]))
	C.rack(k, Vector3(-0.3, 0, 1.4), 2.2, "fish")
	C.woodpile(k, Vector3(0.95, 0, 0.9), 3, 4, 0.7)
	C.barrel(k, Vector3(-1.5, 0, 0.6), 0.26, 0.62, true)
	k.mark("work", Vector3(0.8, 0, 2.2))


static func weaver(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -1.6)), func() -> void:
		C.hut(k, 4.4, 3.8, 2.1, 6.1, {"paint": BLUE, "head": "crane", "strip": 1, "medal": 1, "base": 0.35})
		C.door(k, Vector3(-1.1, 0.35, 2.07), RED, 0.9, 1.7, BLUE)
		C.steps(k, Vector3(-1.1, 0, 2.1), 1.2, 0.35)
		C.window(k, Vector3(0.95, 1.65, 2.07), RED, 0.8, 0.72)
		k.mark("glow", Vector3(0, 1.8, 4.0), [7.0, 1.3]))
	k.inside(C.turned(Vector3(1.5, 0, 1.9), -0.25), func() -> void:     # a standing loom with half a cloth
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 0.75, 0, 0.25), Vector3(s * 0.75, 2.0, -0.15), 0.055, Kit.DARK, 6)
		k.beam(Vector3(-0.95, 1.95, -0.13), Vector3(0.95, 1.95, -0.13), 0.06, Kit.HONEY, 7)
		k.plate(Vector3(0, 1.45, -0.02), X * 1.3, Vector3(0, 0.95, -0.2), Color(0.86, 0.80, 0.68), Kit.Stuff.WOVEN)
		k.plate(Vector3(0, 0.65, 0.12), X * 1.3, Vector3(0, 0.75, -0.15), Color(0.80, 0.75, 0.62), Kit.Stuff.THATCH)
		for i in 9:
			k.blob(Vector3(-0.6 + i * 0.15, 0.24, 0.2), Vector3(0.10, 0.13, 0.10), Color(0.60, 0.42, 0.30), Kit.Stuff.CLAY, 0.0, 3, 6))
	C.rack(k, Vector3(-1.4, 0, 2.2), 2.0, "yarn", 0.1)
	C.basket(k, Vector3(0.2, 0, 2.4), 0.28, 0.34, Color(0.88, 0.84, 0.74), Kit.Stuff.FUR)
	k.mark("work", Vector3(1.3, 0, 2.7))


static func tailor(k: Kit, _v: int) -> void:
	small_hut(k, Vector3(-0.5, 0, -1.0), {"w": 3.6, "paint": BLUE, "second": GOLD, "head": "crane", "medal": 1, "door": 0.8, "window": -0.95, "shutters": true})
	C.rack(k, Vector3(-0.8, 0, 2.2), 3.0, "cloth", 0.05, 1.7)
	C.table(k, Vector3(2.2, 0, 1.2), 1.3, 0.7, 0.78, 1.4)
	k.box(Vector3(2.2, 0.84, 1.2), Vector3(0.5, 0.10, 0.6), Color(0.40, 0.46, 0.55), Kit.Stuff.CLOTH)
	k.mark("work", Vector3(1.6, 0, 2.0))


static func tanner(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-1.3, 0, -1.1)), func() -> void: shed(k, 4.6, 2.4, 2.1, 3.0, {"paint": RED, "strip": 2}))
	for i in 3:
		k.inside(C.turned(Vector3(-2.9 + i * 1.55, 0, 1.4)), func() -> void:      # pits full of oak bark
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(-0.68, 0.10, s * 0.62), Vector3(0.68, 0.10, s * 0.62), 0.11, k.tint(Kit.DARK), 7)
				k.beam(Vector3(s * 0.62, 0.12, -0.68), Vector3(s * 0.62, 0.12, 0.68), 0.11, k.tint(Kit.DARK), 7)
			k.box(Vector3(0, 0.06, 0), Vector3(1.15, 0.04, 1.15), [Color(0.24, 0.14, 0.08), Color(0.30, 0.20, 0.12), Color(0.20, 0.12, 0.07)][i], Kit.Stuff.CLAY))
	C.rack(k, Vector3(2.7, 0, -0.6), 3.1, "pelt", 1.45, 1.9)
	k.beam(Vector3(-2.2, 0.75, -1.0), Vector3(-1.0, 0.25, 0.0), 0.24, k.tint(Kit.OLD), 9)
	C.barrel(k, Vector3(0.6, 0, -1.4), 0.34, 0.8, true)
	C.barrel(k, Vector3(-3.2, 0, -1.4), 0.34, 0.8, true)
	k.mark("work", Vector3(-1.2, 0, 2.3))


static func furrier(k: Kit, _v: int) -> void:
	small_hut(k, Vector3(-0.8, 0, -0.9), {"paint": RED, "second": GOLD, "head": "deer", "medal": 2, "window": 1.05, "door": -0.6})
	C.rack(k, Vector3(2.0, 0, 0.2), 3.0, "pelt", 1.5, 1.85)
	C.table(k, Vector3(-1.4, 0, 2.0), 1.8)
	for i in 3:
		k.box(Vector3(-1.95 + i * 0.5, 0.84 + i % 2 * 0.05, 2.0), Vector3(0.42, 0.10, 0.6), [Color(0.52, 0.32, 0.18), Color(0.60, 0.57, 0.53), Color(0.34, 0.24, 0.18)][i], Kit.Stuff.FUR)
	k.mark("work", Vector3(-1.2, 0, 2.7))


static func potter(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.6, 0, -2.0)), func() -> void: shed(k, 3.6, 2.6, 2.1, 3.0, {"paint": GOLD, "strip": 3}))
	k.inside(C.turned(Vector3(1.4, 0, 1.6)), func() -> void:       # an upright kiln
		k.lathe(Vector3.ZERO, [Vector2(1.10, -0.2), Vector2(1.12, 0.5), Vector2(1.0, 1.1), Vector2(0.72, 1.7), Vector2(0.40, 2.05), Vector2(0.38, 2.35), Vector2(0.26, 2.35)], Color(0.62, 0.42, 0.30), Kit.Stuff.CLAY, 15)
		k.plate(Vector3(0, 0.34, 1.12), X * 0.6, Y * 0.55, Color.BLACK, Kit.Stuff.EMBER)
		for s: float in [-1.0, 1.0]:
			k.blob(Vector3(s * 0.42, 0.3, 1.12), Vector3(0.28, 0.7, 0.35), Kit.STONE, Kit.Stuff.ROCK, 0.1, 4, 7)
		k.blob(Vector3(0, 0.72, 1.10), Vector3(1.0, 0.26, 0.36), Kit.STONE, Kit.Stuff.ROCK, 0.1, 4, 7)
		k.mark("smoke", Vector3(0, 2.6, 0), [0.7])
		k.mark("glow", Vector3(0, 0.7, 2.2), [5.5, 1.7]))
	for r in 2:
		k.box(Vector3(-0.7, 0.55 + r * 0.6, -2.9), Vector3(3.2, 0.05, 0.42), Kit.OLD)
		for i in 7:
			C.pot(k, Vector3(-2.1 + i * 0.46, 0.58 + r * 0.6, -2.9), 0.13 + 0.05 * (i % 3) * 0.5, 0.24 + 0.06 * (i % 2))
	for i in 6:
		C.pot(k, Vector3(-2.3 + (i % 3) * 0.48, 0, 1.6 + (i / 3) * 0.5), 0.2, 0.36 + 0.06 * (i % 2))
	k.lathe(Vector3(-0.9, 0, -0.9), [Vector2(0.10, 0), Vector2(0.10, 0.5), Vector2(0.36, 0.52), Vector2(0.36, 0.58), Vector2(0, 0.58)], Kit.OLD, Kit.Stuff.PLANK, 11)
	C.pot(k, Vector3(-0.9, 0.58, -0.9), 0.14, 0.26, Color(0.50, 0.40, 0.33))
	k.mark("work", Vector3(-0.9, 0, -0.2))


static func claypit(k: Kit, _v: int) -> void:
	for i in 13:       # a hole with a soft rim
		var a := TAU * i / 13.0
		k.blob(Vector3(cos(a) * 2.7, -0.10, sin(a) * 2.2 - 0.4), Vector3(1.6, 0.75, 1.3) * k.rng.randf_range(0.8, 1.15), k.tint(Color(0.55, 0.38, 0.25)), Kit.Stuff.CLAY, 0.14, 4, 8)
	k.box(Vector3(0, 0.03, -0.4), Vector3(4.6, 0.05, 3.6), Color(0.42, 0.28, 0.18), Kit.Stuff.CLAY)
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 1.0 - 0.7, 0, -2.4), Vector3(0, 3.0, -0.6), 0.09, k.tint(Kit.OLD), 6)
	k.beam(Vector3(0.4, 0, 1.6), Vector3(0, 3.0, -0.6), 0.09, k.tint(Kit.OLD), 6)
	k.beam(Vector3(0, 2.95, -0.6), Vector3(0, 1.0, -0.6), 0.015, Color(0.66, 0.56, 0.40), 4, Kit.Stuff.WICKER, -1.0, false)
	C.basket(k, Vector3(0, 0.6, -0.6), 0.32, 0.36, Color(0.52, 0.36, 0.24), Kit.Stuff.CLAY)
	k.blob(Vector3(2.5, 0.25, 2.6), Vector3(1.7, 0.95, 1.3), Color(0.55, 0.38, 0.25), Kit.Stuff.CLAY, 0.12, 5, 10)
	C.basket(k, Vector3(1.2, 0, 3.0), 0.32, 0.38, Color(0.52, 0.36, 0.24), Kit.Stuff.CLAY)
	k.beam(Vector3(1.0, 0.1, 2.2), Vector3(1.5, 1.3, 2.4), 0.03, Kit.CUT, 5, Kit.Stuff.PLANK)
	k.mark("work", Vector3(0.6, 0, 0.8))


static func bogpit(k: Kit, _v: int) -> void:
	for i in 6:
		k.beam(Vector3(-2.6 + i * 0.52, 0.10, -2.4), Vector3(-2.6 + i * 0.52, 0.10, 0.9), 0.14, k.tint(Kit.DARK), 7)
	k.box(Vector3(1.5, 0.02, -0.9), Vector3(2.6, 0.04, 3.0), Color(0.10, 0.07, 0.05), Kit.Stuff.IRON)
	for i in 9:
		var a := TAU * i / 9.0
		k.blob(Vector3(1.5 + cos(a) * 1.55, 0, -0.9 + sin(a) * 1.75), Vector3(0.95, 0.42, 0.85) * k.rng.randf_range(0.8, 1.2), k.tint(Color(0.30, 0.34, 0.14)), Kit.Stuff.MOSS, 0.15, 4, 8)
	k.blob(Vector3(-1.7, 0.25, 1.9), Vector3(1.6, 1.0, 1.2), Color(0.46, 0.24, 0.13), Kit.Stuff.CLAY, 0.18, 5, 9)
	C.basket(k, Vector3(-0.4, 0, 2.0), 0.32, 0.40, Color(0.48, 0.25, 0.14))
	C.basket(k, Vector3(0.3, 0, 2.3), 0.32, 0.40, Color(0.48, 0.25, 0.14))
	k.inside(C.turned(Vector3(-1.4, 0, -1.6), 0.3), func() -> void: shed(k, 2.0, 1.5, 1.5, 2.1, {"posts": 2, "back": false, "roof": Kit.Stuff.THATCH, "shade": Kit.STRAW * 0.75}))
	for i in 3:
		k.beam(Vector3(2.4 - i * 0.2, 0, 1.6), Vector3(2.7 - i * 0.12, 1.7, 1.9), 0.03, Kit.CUT, 5, Kit.Stuff.PLANK)
	k.mark("work", Vector3(0.2, 0, 0.9))


static func bloomery(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -1.4)), func() -> void: shed(k, 4.6, 2.2, 2.7, 3.5, {"paint": RED, "strip": 3, "back": false}))
	for x: float in [-1.1, 1.0]:
		k.inside(C.turned(Vector3(x, 0, -1.2)), func() -> void:
			k.lathe(Vector3.ZERO, [Vector2(0.72, -0.2), Vector2(0.70, 0.4), Vector2(0.52, 1.1), Vector2(0.38, 1.75), Vector2(0.40, 1.9), Vector2(0.25, 1.9)], Color(0.52, 0.34, 0.24), Kit.Stuff.CLAY, 13)
			k.plate(Vector3(0, 0.26, 0.74), X * 0.42, Y * 0.40, Color.BLACK, Kit.Stuff.EMBER)
			k.blob(Vector3(0, 1.88, 0), Vector3(0.5, 0.12, 0.5), Color.BLACK, Kit.Stuff.EMBER, 0.05, 3, 8)
			k.mark("smoke", Vector3(0, 2.4, 0.9), [0.6]))
	k.mark("glow", Vector3(0, 1.0, 0.6), [8.0, 2.2])
	k.inside(C.turned(Vector3(-0.05, 0, 0.2), PI / 2), func() -> void: bellows(k))
	k.blob(Vector3(-2.2, 0.15, 1.7), Vector3(1.3, 0.8, 1.0), Color(0.46, 0.24, 0.13), Kit.Stuff.CLAY, 0.18, 4, 9)
	k.blob(Vector3(2.1, 0.15, 1.6), Vector3(1.4, 0.75, 1.1), Color(0.12, 0.11, 0.11), Kit.Stuff.ROCK, 0.18, 4, 9)
	for i in 4:
		k.blob(Vector3(0.2 + (i % 2) * 0.45, 0.14, 2.1 + (i / 2) * 0.4), Vector3(0.42, 0.28, 0.38), Color(0.26, 0.22, 0.21), Kit.Stuff.IRON, 0.18, 4, 7)
	k.mark("work", Vector3(0.0, 0, 1.3))


static func bellows(k: Kit) -> void:
	for y: float in [0.45, 0.78]:
		k.carve_flat(Vector3(0, y, 0), [Vector2(-0.55, 0.05), Vector2(-0.2, 0.32), Vector2(0.5, 0.30), Vector2(0.62, 0.0), Vector2(0.5, -0.30), Vector2(-0.2, -0.32)], 0.05, Kit.HONEY)
	k.blob(Vector3(0.12, 0.62, 0), Vector3(1.0, 0.34, 0.56), Color(0.36, 0.23, 0.15), Kit.Stuff.FUR, 0.03, 4, 10)
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.4, 0, 0.28), Vector3(s * 0.4, 0.45, 0.2), 0.05, Kit.DARK, 5)
		k.beam(Vector3(s * 0.4, 0, -0.28), Vector3(s * 0.4, 0.45, -0.2), 0.05, Kit.DARK, 5)


static func anvil(k: Kit, at: Vector3) -> void:
	k.beam(at, at + Y * 0.58, 0.28, Kit.OLD, 11, Kit.Stuff.BARK)
	k.box(at + Y * 0.68, Vector3(0.24, 0.22, 0.18), Kit.IRON, Kit.Stuff.IRON)
	k.box(at + Y * 0.84, Vector3(0.62, 0.13, 0.22), Kit.IRON * 1.3, Kit.Stuff.IRON)
	k.beam(at + Vector3(0.30, 0.85, 0), at + Vector3(0.62, 0.87, 0), 0.07, Kit.IRON * 1.3, 8, Kit.Stuff.IRON, 0.015)


static func smithy(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -0.6)), func() -> void:
		k.body = {"at": k.at, "w": 7.0, "d": 4.2, "h": 2.4, "ridge": 2.4, "base": 0.18, "paint": RED, "second": BLUE, "logs": Kit.LOGWOOD}
		C.plinth(k, 7.0, 4.2, 0.18)
		k.box(Vector3(-2.2, 1.25, -1.55), Vector3(2.6, 2.4, 0.6), Kit.STONE, Kit.Stuff.WALL)
		k.box(Vector3(-2.2, 0.62, -0.75), Vector3(1.8, 1.0, 1.3), Kit.STONE, Kit.Stuff.WALL)
		k.blob(Vector3(-2.2, 1.14, -0.7), Vector3(1.3, 0.24, 0.9), Color.BLACK, Kit.Stuff.EMBER, 0.12, 4, 10)
		k.box(Vector3(-2.2, 4.4, -1.35), Vector3(1.0, 4.3, 0.95), Kit.STONE * 0.95, Kit.Stuff.WALL)
		k.box(Vector3(-2.2, 6.6, -1.35), Vector3(1.25, 0.2, 1.2), Kit.STONE * 0.8, Kit.Stuff.ROCK)
		k.mark("smoke", Vector3(-2.2, 6.9, -1.35), [0.6])
		k.mark("glow", Vector3(-1.9, 1.7, 0.4), [8.5, 2.6])
		for x: float in [-3.3, -0.2, 3.3]:
			k.beam(Vector3(x, 0, 1.75), Vector3(x, 2.6, 1.75), 0.17, k.tint(Kit.LOGWOOD), 8)
			k.beam(Vector3(x, 0, -1.8), Vector3(x, 2.6, -1.8), 0.15, k.tint(Kit.LOGWOOD), 7)
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(-3.9, 2.62, s * 1.75), Vector3(3.9, 2.62, s * 1.75), 0.16, k.tint(Kit.LOGWOOD))
		k.inside(C.turned(Vector3(2.0, 0, -0.1)), func() -> void: C.walls(k, 2.7, 3.4, 2.4, 0.15))
		C.door(k, Vector3(2.0, 0.18, 1.76), BLUE, 0.95, 1.75, RED)
		k.inside(Transform3D(Basis(Y, PI / 2), Vector3.ZERO), func() -> void:
			for s: float in [-1.0, 1.0]:
				C.gable(k, 2.0, 2.75, 5.0, s * 3.4, s)
			var line := C.saddle(k, 2.75, 2.15, 5.15, -4.1, 4.1)
			C.trim(k, line, 4.14, RED, 1, 0.28, 0)
			C.finial(k, Vector3(0, 5.2, 4.1), "horse", 0.8, RED)
			k.inside(Transform3D(Basis(Y, PI), Vector3.ZERO), func() -> void:
				C.trim(k, line, 4.14, RED, 1, 0.28, 0)
				C.finial(k, Vector3(0, 5.2, 4.1), "horse", 0.8, RED))))
	anvil(k, Vector3(-0.7, 0.15, 0.2))
	trough(k, Vector3(0.5, 0.15, 1.8), 1.3)
	for i in 5:
		k.beam(Vector3(2.9 + i * 0.16, 0.1, 2.1), Vector3(2.9 + i * 0.16, 2.3, 1.75), 0.022, Kit.CUT, 5, Kit.Stuff.PLANK)
		k.beam(Vector3(2.9 + i * 0.16, 2.3, 1.75), Vector3(2.9 + i * 0.16, 2.62, 1.70), 0.045, Kit.IRON * 1.7, 4, Kit.Stuff.IRON, 0.005)
	k.inside(C.turned(Vector3(-3.3, 0.1, 0.5), 0.6), func() -> void: bellows(k))
	k.mark("work", Vector3(-0.7, 0.15, 0.95))


static func bowyer(k: Kit, _v: int) -> void:
	small_hut(k, Vector3(-0.8, 0, -0.9), {"paint": BLUE, "second": RED, "head": "horse", "medal": 0, "window": 1.0, "door": -0.6})
	k.inside(C.turned(Vector3(1.9, 0, 1.4), -0.4), func() -> void:       # bows on a stand
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 0.9, 0, 0), Vector3(s * 0.9, 1.7, 0), 0.05, Kit.DARK, 6)
		k.beam(Vector3(-1.0, 1.55, 0), Vector3(1.0, 1.55, 0), 0.045, Kit.DARK, 6)
		for i in 5:
			bow(k, Vector3(-0.72 + i * 0.36, 0.85, 0.08), 0.72))
	C.table(k, Vector3(-1.2, 0, 2.0), 2.0)
	for i in 9:
		arrow(k, Vector3(-1.95 + i * 0.09, 0.80, 1.72), Vector3(-1.95 + i * 0.09, 0.80, 2.30))
	C.woodpile(k, Vector3(1.6, 0, -1.2), 5, 4, 1.3)
	k.mark("work", Vector3(-1.2, 0, 2.7))


static func bow(k: Kit, at: Vector3, size: float) -> void:
	var before := Vector3.ZERO
	for i in 9:
		var t := i / 4.0 - 1.0
		var p := at + Vector3(0, t * size, 0.22 * (1.0 - t * t) * size)
		if i > 0:
			k.beam(before, p, 0.018 * (1.6 - absf(t)), Color(0.56, 0.36, 0.20), 5, Kit.Stuff.PLANK, -1.0, false)
		before = p
	k.beam(at + Y * size, at - Y * size, 0.004, Color(0.85, 0.80, 0.70), 3, Kit.Stuff.CLOTH, -1.0, false)


static func arrow(k: Kit, tail: Vector3, tip: Vector3) -> void:
	k.beam(tail, tip, 0.010, Kit.CUT, 4, Kit.Stuff.PLANK, -1.0, false)
	k.beam(tip, tip + (tip - tail).normalized() * 0.07, 0.022, Kit.IRON * 1.6, 4, Kit.Stuff.IRON, 0.002, false)
	k.box(tail.lerp(tip, 0.12), Vector3(0.05, 0.012, 0.13), Color(0.80, 0.78, 0.74), Kit.Stuff.FUR)


## Shields, chests and doors.
static func carpenter(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -1.2)), func() -> void:
		shed(k, 4.6, 2.6, 2.3, 3.2, {"paint": BLUE, "strip": 1})
		C.table(k, Vector3(-0.8, 0, 0.1), 2.4, 0.7, 0.85)
		for i in 5:
			k.box(Vector3(1.55 + i * 0.09, 1.0, -0.9), Vector3(0.05, 2.0, 0.34), k.tint(Kit.HONEY, 0.12), Kit.Stuff.PLANK, Basis(Z, 0.10)))
	for i in 4:
		k.inside(Transform3D(Basis(X, -0.28), Vector3(-2.3 + i * 1.05, 0.50, 1.9)), func() -> void: shield(k, [RED, BLUE, GOLD, RED][i], i))
	k.box(Vector3(2.2, 0.32, 1.7), Vector3(0.95, 0.58, 0.55), k.tint(Kit.HONEY), Kit.Stuff.PLANK)
	k.frieze(Vector3(1.73, 0.32, 1.98), Vector3(2.67, 0.32, 1.98), 0.34, Z, RED, 1, 0.02)
	k.mark("work", Vector3(-0.8, 0, -0.3))


static func shield(k: Kit, paint: Color, which: int) -> void:
	C.disc(k, Vector3(0, 0, 0), 0.46, paint, which % 4, 0.05)
	k.blob(Vector3(0, 0, 0.07), Vector3(0.20, 0.20, 0.12), Kit.IRON * 1.4, Kit.Stuff.IRON, 0.0, 4, 9)


static func store(k: Kit, _v: int) -> void:
	for x: float in [-1.9, 0.0, 1.9]:       # on legs, so neither mice nor meltwater get in
		for z: float in [-2.6, 0.0, 2.2]:
			k.lathe(Vector3(x, -0.4, z), [Vector2(0.27, 0), Vector2(0.24, 0.6), Vector2(0.15, 1.25), Vector2(0.38, 1.32), Vector2(0.38, 1.44), Vector2(0, 1.44)], k.tint(Kit.DARK), Kit.Stuff.LOG, 9)
	for z: float in [-2.6, 0.0, 2.2]:
		k.beam(Vector3(-2.4, 1.18, z), Vector3(2.4, 1.18, z), 0.16, k.tint(Kit.DARK))
	var up := 1.5 if "u" in k.look else 0.0       # a second floor under the roof, with a beam to haul things up
	k.inside(C.turned(Vector3(0, 1.30, -0.4)), func() -> void:
		k.box(Vector3(0, 0.05, 0.35), Vector3(4.6, 0.12, 6.0), Kit.OLD, Kit.Stuff.BOARDS)
		C.hut(k, 3.9, 4.2, 2.3 + up, 5.9 + up * 1.15, {"paint": RED, "second": BLUE, "head": "crane", "strip": 2, "medal": 3, "base": 0.1, "plinth": false, "over": 1.5})
		if up > 0.0:
			C.door(k, Vector3(0, 3.05, 2.27), Kit.GOLD, 0.95, 1.35, RED)
			k.frieze(Vector3(-2.2, 2.62, 2.36), Vector3(2.2, 2.62, 2.36), 0.30, Z, RED, 0)
			k.beam(Vector3(0, 5.15, 1.6), Vector3(0, 5.15, 4.15), 0.10, Kit.DARK, 7)
			k.beam(Vector3(0, 5.10, 4.0), Vector3(0, 2.65, 4.0), 0.025, Kit.HONEY, 5, Kit.Stuff.CLOTH)
			C.sack(k, Vector3(0, 2.0, 4.0), 0.55)
		C.door(k, Vector3(0, 0.12, 2.27), BLUE, 1.2, 1.75, RED)
		if up == 0.0:
			C.window(k, Vector3(0, 3.2, 2.25), BLUE, 0.5, 0.5, false, false)
		for x: float in [-1.9, 1.9]:
			C.post(k, Vector3(x, 0.1, 3.2), 2.2, RED)
		C.railing(k, Vector3(-2.2, 0.1, 3.28), Vector3(-0.7, 0.1, 3.28), RED)
		C.railing(k, Vector3(0.7, 0.1, 3.28), Vector3(2.2, 0.1, 3.28), RED))
	C.steps(k, Vector3(0, 0, 2.95), 1.3, 1.35)
	for i in 5:
		C.sack(k, Vector3(-2.6 + (i % 3) * 0.55, 0, 3.05 + (i / 3) * 0.5), 0.55)
	C.barrel(k, Vector3(1.9, 0, 3.1))
	C.barrel(k, Vector3(2.5, 0, 3.4), 0.26, 0.7)
	k.mark("work", Vector3(-1.4, 0, 3.7))


static func awning(k: Kit, at: Vector3, w: float, d: float, h: float, a: Color, b: Color) -> void:
	k.inside(C.turned(at), func() -> void:
		for s: float in [-1.0, 1.0]:
			C.post(k, Vector3(s * w * 0.5, 0, -d * 0.5), h + 0.55, RED, 0.07)
			C.post(k, Vector3(s * w * 0.5, 0, d * 0.5), h, RED, 0.07)
		var n := 2 if k.far else 8
		for i in n:
			var x0 := lerpf(-w * 0.5 - 0.2, w * 0.5 + 0.2, float(i) / n)
			var x1 := lerpf(-w * 0.5 - 0.2, w * 0.5 + 0.2, float(i + 1) / n)
			var c := a if i % 2 else b
			var p := Vector3(0, h - 0.10, d * 0.5 + 0.4)
			var q := Vector3(0, h + 0.62, -d * 0.5 - 0.3)
			var m := (p + q) * 0.5 - Y * 0.14
			for f: Array in [[p, m], [m, q]]:
				k.quad(f[0] + X * x0, f[1] + X * x0, f[1] + X * x1, f[0] + X * x1, c, Kit.Stuff.CLOTH)
				k.quad(f[0] + X * x1 - Y * 0.01, f[1] + X * x1 - Y * 0.01, f[1] + X * x0 - Y * 0.01, f[0] + X * x0 - Y * 0.01, c * 0.7, Kit.Stuff.CLOTH)
			k.quad(p + X * x0, p + X * x1, p + X * x1 - Y * 0.22, p + X * x0 - Y * 0.22, c, Kit.Stuff.CLOTH))


static func crate(k: Kit, at: Vector3, size := 0.7, angle := 0.0) -> void:
	k.box(at + Y * size * 0.5, Vector3(size, size, size), k.tint(Kit.HONEY, 0.15), Kit.Stuff.BOARDS, Basis(Y, angle))
	if not k.far:
		for s: float in [-1.0, 1.0]:
			k.box(at + Basis(Y, angle) * Vector3(s * size * 0.45, size * 0.5, 0), Vector3(0.07, size * 1.03, size * 1.05), Kit.DARK, Kit.Stuff.PLANK, Basis(Y, angle))


static func landing(k: Kit, _v: int) -> void:
	C.deck(k, 4.6, -5.0, 4.8)
	for z: float in [-4.2, -0.6]:
		for x: float in [-2.0, 2.0]:
			k.beam(Vector3(x, 0, z), Vector3(x, 0.75, z), 0.17, k.tint(Kit.DARK), 9)
	k.beam(Vector3(1.6, 0, -2.6), Vector3(1.6, 3.6, -2.6), 0.16, k.tint(Kit.LOGWOOD), 8)       # lifting beam
	k.beam(Vector3(1.6, 3.4, -2.6), Vector3(3.6, 4.1, -3.4), 0.11, k.tint(Kit.LOGWOOD), 7)
	k.beam(Vector3(1.6, 1.9, -2.6), Vector3(2.8, 3.75, -3.1), 0.07, k.tint(Kit.LOGWOOD), 6)
	k.beam(Vector3(3.5, 4.05, -3.38), Vector3(3.5, 1.5, -3.38), 0.02, Color(0.66, 0.56, 0.40), 4, Kit.Stuff.WICKER, -1.0, false)
	C.sack(k, Vector3(3.5, 0.85, -3.38), 0.55)
	C.post(k, Vector3(-1.9, 0, -4.7), 3.0, RED, 0.16)
	k.inside(Transform3D(Basis(Y, 0.35), Vector3(-1.9, 3.0, -4.7)), func() -> void: C._head(k, Vector3.ZERO, "crane", 1.35, BLUE, 1.0))
	C.disc(k, Vector3(-1.9, 2.2, -4.52), 0.30, RED, 0)
	awning(k, Vector3(0, 0, 2.9), 4.0, 2.6, 2.1, RED, Color(0.86, 0.80, 0.66))
	for i in 3:
		crate(k, Vector3(-1.4 + i * 0.92, 0, 3.1), 0.7, 0.1 * i)
	crate(k, Vector3(-0.9, 0.7, 3.1), 0.6, 0.35)
	C.barrel(k, Vector3(1.5, 0, 2.6))
	C.barrel(k, Vector3(1.4, 0, 3.4), 0.26, 0.7)
	k.mark("work", Vector3(0, 0, 0.5))


static func tower(k: Kit, _v: int) -> void:
	C.plinth(k, 3.3, 3.3, 0.55)
	var top := Models.TOWER_TOP - 0.1
	C.walls(k, 2.5, 2.5, 3.0, 0.5, Kit.LOGWOOD, 0.15)
	C.skirt(k, 4.1, 4.1, 3.35, 2.3, 2.3, 4.5)
	C.walls(k, 2.05, 2.05, top - 4.3, 3.9, Kit.LOGWOOD, 0.14)
	C.door(k, Vector3(0, 0.55, 1.42), RED, 0.8, 1.55, BLUE)
	for q in 4:
		k.inside(Transform3D(Basis(Y, q * PI / 2), Vector3.ZERO), func() -> void:
			C.window(k, Vector3(0, 6.3, 1.18), RED, 0.32, 0.6, false, false)
			for s: float in [-1.0, 1.0]:      # struts under the platform
				k.beam(Vector3(s * 0.9, top - 1.2, 1.05), Vector3(s * 1.25, top - 0.1, 1.65), 0.09, Kit.DARK, 6)
			k.frieze(Vector3(-1.75, top + 0.42, 1.68), Vector3(1.75, top + 0.42, 1.68), 0.62, Z, RED, q % 4)
			k.box(Vector3(0, top + 0.78, 1.68), Vector3(3.5, 0.10, 0.16), Kit.DARK)
			C.post(k, Vector3(1.55, top, 1.55), 2.25, BLUE, 0.10))
	k.box(Vector3(0, top - 0.05, 0), Vector3(3.5, 0.14, 3.5), Kit.OLD, Kit.Stuff.BOARDS)
	k.inside(Transform3D(Basis(Y, 0.0), Vector3(0, top + 2.15, 0)), func() -> void:
		C.skirt(k, 4.5, 4.5, 0.0, 2.3, 2.3, 1.1)
		C.skirt(k, 2.3, 2.3, 1.1, 0.08, 0.08, 4.4))
	C.spear(k, Vector3(0, top + 6.4, 0), 1.1, RED)
	k.beam(Vector3(1.2, top + 1.0, 1.2), Vector3(2.35, top + 1.25, 2.35), 0.09, Kit.DARK, 6)
	for i in 7:
		var a := TAU * i / 7.0
		k.beam(Vector3(2.35 + cos(a) * 0.18, top + 1.2, 2.35 + sin(a) * 0.18), Vector3(2.35 + cos(a) * 0.36, top + 1.72, 2.35 + sin(a) * 0.36), 0.03, Kit.IRON, 4, Kit.Stuff.IRON)
	k.mark("fire", Vector3(2.35, top + 1.5, 2.35), [0.95, 22.0, 4.0])
	k.mark("top", Vector3(0, 9.4, 0))


static func well(k: Kit, _v: int) -> void:
	k.lathe(Vector3.ZERO, [Vector2(0.95, -0.3), Vector2(0.92, 0.75), Vector2(0.62, 0.78), Vector2(0.60, 0.1), Vector2(0, 0.1)], Kit.STONE, Kit.Stuff.WALL, 14)
	if not k.far:
		for i in 12:
			var a := TAU * i / 12.0
			k.blob(Vector3(cos(a) * 0.78, 0.76, sin(a) * 0.78), Vector3(0.44, 0.22, 0.40), k.tint(Kit.STONE, 0.15), Kit.Stuff.ROCK, 0.12, 3, 6)
	for s: float in [-1.0, 1.0]:
		C.post(k, Vector3(s * 0.98, 0, 0), 2.3, RED, 0.12)
	k.beam(Vector3(-1.1, 1.65, 0), Vector3(1.1, 1.65, 0), 0.10, Kit.LOGWOOD, 8)
	k.beam(Vector3(0, 1.6, 0.09), Vector3(0, 0.95, 0.09), 0.014, Color(0.66, 0.56, 0.40), 4, Kit.Stuff.WICKER, -1.0, false)
	C.barrel(k, Vector3(0, 0.72, 0.1), 0.16, 0.28, true)
	k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void:
		var line := C.saddle(k, 1.05, 2.15, 3.6, -1.35, 1.35)
		C.trim(k, line, 1.40, RED, 0, 0.20, 0)
		k.inside(Transform3D(Basis(Y, PI), Vector3.ZERO), func() -> void: C.trim(k, line, 1.40, RED, 0, 0.20, 0)))
	trough(k, Vector3(0, 0, 1.55), 1.5)
	k.mark("work", Vector3(0.9, 0, 1.4))


## Only for the sign in the building bar: a piece of meadow with a path through it.
static func road(k: Kit, _v: int) -> void:
	k.box(Vector3(0, -0.14, 0), Vector3(3.6, 0.28, 4.0), Color(0.46, 0.62, 0.28), Kit.Stuff.MOSS)
	var at := func(i: int, s: float) -> Vector3: return Vector3(0.55 * sin(i * 0.5 + 0.4) + s * 0.66, 0.02, i * 0.4 - 2.0)
	for i in 10:
		k.quad(at.call(i, -1.0), at.call(i, 1.0), at.call(i + 1, 1.0), at.call(i + 1, -1.0), Color(0.86, 0.64, 0.42), Kit.Stuff.CLAY)
	for i in range(1, 10, 2):
		for s: float in [-1.3, 1.3]:
			k.blob(at.call(i, s * k.rng.randf_range(0.95, 1.15)) + Vector3(0, 0.03, 0), Vector3(0.34, 0.24, 0.30) * k.rng.randf_range(0.7, 1.2), k.tint(Kit.STONE, 0.15))


## Six gods, one post each. The first looks at whoever enters.
static func idol(k: Kit, _v: int) -> void:
	for i in 14:
		var a := TAU * i / 14.0
		if absf(wrapf(a - PI / 2, -PI, PI)) > 0.3:
			k.blob(Vector3(cos(a) * 2.6, 0.02, sin(a) * 2.6), Vector3(0.62, 0.52, 0.5) * k.rng.randf_range(0.8, 1.3), k.tint(Kit.STONE, 0.15), Kit.Stuff.SCRATCHED if i % 3 == 0 else Kit.Stuff.ROCK, 0.14, 4, 7)
	C.idol(k, Vector3(0, 0, -1.2), 4.2, 0.34, RED)
	for s: float in [-1.0, 1.0]:
		C.idol(k, Vector3(s * 1.45, 0, -0.75), 2.7, 0.23, BLUE if s > 0.0 else GOLD, "owl" if s > 0.0 else "god")
	k.box(Vector3(0, 0.32, 0.35), Vector3(1.3, 0.62, 0.8), Kit.STONE, Kit.Stuff.SCRATCHED)
	k.blob(Vector3(0, 0.66, 0.35), Vector3(0.6, 0.14, 0.45), Color.BLACK, Kit.Stuff.EMBER, 0.1, 3, 8)
	k.mark("fire", Vector3(0, 0.66, 0.35), [0.42, 8.0, 1.8])
	C.pot(k, Vector3(-0.95, 0, 0.6), 0.17, 0.30)
	C.basket(k, Vector3(0.95, 0, 0.7), 0.24, 0.26, Color(0.70, 0.45, 0.20))


## Where everybody has a say: benches round a fire, a carved seat, a post with a wheel of straight rays.
static func thing(k: Kit, _v: int) -> void:
	hearth(k, 0)
	k.mark("fire", Vector3(0, 0.12, 0), [1.0, 10.0, 2.4])
	for ring in 2:
		var r := 2.9 + ring * 1.15
		for i in 7 + ring * 2:
			var a := lerpf(-0.35, PI + 0.35, float(i) / (6 + ring * 2))
			k.inside(C.turned(Vector3(cos(a) * r, 0, sin(a) * r), -a + PI / 2), func() -> void:
				k.beam(Vector3(-0.72, 0.30 + ring * 0.1, 0), Vector3(0.72, 0.30 + ring * 0.1, 0), 0.19, k.tint(Kit.OLD), 9))
	k.inside(C.turned(Vector3(0, 0, -3.3)), func() -> void:       # the elders' roofed bench
		k.box(Vector3(0, 0.25, 0), Vector3(5.4, 0.5, 1.7), Kit.STONE, Kit.Stuff.WALL)
		for i in 4:
			C.post(k, Vector3(-2.4 + i * 1.6, 0.5, 0.65), 2.2, RED if i % 2 else BLUE, 0.13)
		for i in 7:
			k.beam(Vector3(-2.5, 0.65 + i * 0.27, -0.7), Vector3(2.5, 0.65 + i * 0.27, -0.7), 0.14, k.tint(Kit.LOGWOOD), 7)
		k.box(Vector3(0, 0.95, -0.25), Vector3(4.6, 0.10, 0.6), Kit.HONEY, Kit.Stuff.BOARDS)
		k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void:
			var line := C.saddle(k, 1.45, 2.55, 4.6, -3.0, 3.0)
			C.trim(k, line, 3.04, RED, 0, 0.26, 0)
			k.inside(Transform3D(Basis(Y, PI), Vector3.ZERO), func() -> void: C.trim(k, line, 3.04, RED, 0, 0.26, 0)))
		k.frieze(Vector3(-2.7, 2.62, 1.0), Vector3(2.7, 2.62, 1.0), 0.36, Z, RED, 2)
		k.inside(C.turned(Vector3(0, 0.5, 1.05)), func() -> void: C.dormer(k, Vector3(0, 2.4, 0), 1.1, 0.7, 1.0, RED, "antler")))
	for s: float in [-1.0, 1.0]:
		C.idol(k, Vector3(s * 3.9, 0, -2.6), 3.4, 0.26, RED, "god" if s > 0.0 else "owl")


static func bath(k: Kit, _v: int) -> void:
	small_hut(k, Vector3(-0.5, 0, -0.9), {"logs": Kit.DARK, "paint": BLUE, "second": Kit.OLD, "head": "horse", "medal": 1, "h": 1.7, "ridge": 4.4, "smokes": 0.7, "door": 0.6, "window": -0.9, "roof": Kit.Stuff.THATCH, "shade": Color(0.42, 0.42, 0.24), "sweep": 0.0})
	C.barrel(k, Vector3(1.9, 0, 0.9), 0.42, 0.9, true)
	C.woodpile(k, Vector3(1.55, 0, -1.5), 5, 5, 0.8)
	C.bench(k, Vector3(-1.4, 0, 1.6), 1.4)
	for i in 4:
		k.lathe(Vector3(-2.4 + i * 0.16, 1.5, 0.92), [Vector2(0.02, 0.0), Vector2(0.10, -0.12), Vector2(0.13, -0.42), Vector2(0.0, -0.46)], Color(0.36, 0.42, 0.20), Kit.Stuff.MOSS, 6)
	k.mark("work", Vector3(1.4, 0, 1.6))


## A boat on the slip; the river lies at -z.
static func boatyard(k: Kit, _v: int) -> void:
	for x: float in [-0.9, 0.9]:
		k.beam(Vector3(x, 0.35, 3.8), Vector3(x, -1.3, -4.8), 0.16, k.tint(Kit.DARK), 8)
	for i in 6:
		k.beam(Vector3(-1.5, 0.45 - i * 0.24, 3.0 - i * 1.4), Vector3(1.5, 0.45 - i * 0.24, 3.0 - i * 1.4), 0.12, k.tint(Kit.OLD), 7)
	k.inside(Transform3D(Basis(X, -0.17), Vector3(0, 1.0, 0.6)), func() -> void: C.hull(k, 6.4, 1.9, 1.05, Kit.HONEY, 0.7))
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.6]:
			k.beam(Vector3(s * 1.9, -0.6, z), Vector3(s * 1.0, 1.4, z), 0.07, Kit.OLD, 5)
	k.inside(C.turned(Vector3(0, 0.55, 3.9), 0.0), func() -> void:
		for i in 5:
			k.box(Vector3(-1.5 + i * 0.04, 0.05 + i * 0.07, 0.3), Vector3(2.6, 0.05, 0.3), k.tint(Kit.HONEY, 0.12))
		C.barrel(k, Vector3(1.7, 0, 0.3), 0.26, 0.6, true))
	k.mark("work", Vector3(1.6, 0.4, 2.6))


static func herbalist(k: Kit, _v: int) -> void:
	small_hut(k, Vector3(-0.7, 0, -1.0), {"w": 3.0, "paint": Color(0.30, 0.42, 0.20), "second": GOLD, "head": "owl", "medal": 1, "roof": Kit.Stuff.THATCH, "shade": Color(0.44, 0.44, 0.24), "sweep": 0.0, "h": 1.6, "ridge": 4.5, "smokes": 0.4, "window": 0.95, "door": -0.5})
	C.rack(k, Vector3(1.9, 0, -0.6), 2.4, "herb", 1.35)
	C.rack(k, Vector3(-0.9, 0, 2.4), 2.2, "herb", 0.1, 1.5)
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(1.9 + s * 0.6, 0, 1.7), Vector3(1.9, 1.3, 1.6), 0.04, Kit.OLD, 5)
	k.lathe(Vector3(1.9, 0.35, 1.62), [Vector2(0.0, 0), Vector2(0.26, 0.06), Vector2(0.32, 0.28), Vector2(0.27, 0.42), Vector2(0.22, 0.42), Vector2(0, 0.34)], Kit.IRON, Kit.Stuff.IRON, 11)
	k.blob(Vector3(1.9, 0.06, 1.62), Vector3(0.7, 0.16, 0.7), Color.BLACK, Kit.Stuff.EMBER, 0.1, 3, 8)
	C.idol(k, Vector3(-2.6, 0, 1.3), 2.0, 0.18, Color(0.30, 0.42, 0.20), "owl")
	k.mark("work", Vector3(1.1, 0, 2.1))


static func feasthall(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0, 0, -0.9)), func() -> void:
		C.hut(k, 7.4, 8.6, 2.9, 9.4, {"paint": RED, "head": "deer", "size": 1.4, "strip": 2, "medal": 2, "wide": 0.42, "base": 0.6, "hang": 1.2, "over": 1.4, "comb": true, "r": 0.2})
		C.porch(k, Vector3(0, 0, 4.5), 2.8, 1.9, 0.6, RED, GOLD, 0, 2.5)
		C.door(k, Vector3(0, 0.6, 4.5), BLUE, 1.6, 2.2, RED)
		for x: float in [-2.55, 2.55]:
			C.window(k, Vector3(x, 2.2, 4.5), BLUE, 0.8, 0.95)
		for x: float in [-1.0, 1.0]:
			C.window(k, Vector3(x, 5.0, 4.5), GOLD, 0.6, 0.8, false)
		for s: float in [-1.0, 1.0]:
			for i in 3:
				k.inside(C.turned(Vector3(s * 3.9, 0, -2.6 + i * 2.6), s * PI / 2), func() -> void: C.window(k, Vector3(0, 2.1, 0), RED, 0.7, 0.8))
			for i in 2:
				k.inside(C.turned(Vector3(s * 2.55, 4.9, -2.0 + i * 3.4), s * PI / 2), func() -> void: C.dormer(k, Vector3.ZERO, 1.3, 0.9, 2.2, RED, "antler"))
		for z: float in [-2.2, 1.2]:
			C.chimney(k, Vector3(0, 8.8, z), 1.0, RED, 0.6)
			k.mark("smoke", Vector3(0, 10.6, z), [0.6])
		k.mark("glow", Vector3(0, 2.4, 7.4), [12.0, 2.2]))
	C.table(k, Vector3(-3.4, 0, 4.9), 2.2, 0.8, 0.78, 0.15)
	C.bench(k, Vector3(-3.4, 0, 5.6), 2.0, 0.15)
	for i in 3:
		C.barrel(k, Vector3(2.6 + i * 0.66, 0, 4.9), 0.3, 0.8)
	k.mark("work", Vector3(2.0, 0, 5.6))


static func tarkiln(k: Kit, _v: int) -> void:
	k.lathe(Vector3(-0.4, 0, -0.6), [Vector2(1.9, -0.2), Vector2(1.75, 0.45), Vector2(1.25, 0.95), Vector2(1.10, 0.80), Vector2(0.2, 0.35), Vector2(0, 0.35)], Color(0.40, 0.32, 0.22), Kit.Stuff.CLAY, 15)
	for i in 14:
		var a := TAU * i / 14.0
		k.beam(Vector3(-0.4 + cos(a) * 0.95, 0.75, -0.6 + sin(a) * 0.95), Vector3(-0.4 + cos(a) * 0.12, 1.9, -0.6 + sin(a) * 0.12), 0.10, k.tint(Color(0.62, 0.55, 0.48)), 6, Kit.Stuff.BIRCH)
	k.mark("smoke", Vector3(-0.4, 2.2, -0.6), [0.85])
	k.beam(Vector3(0.9, 0.42, 0.2), Vector3(2.0, 0.22, 1.1), 0.12, Kit.DARK, 7)
	C.barrel(k, Vector3(2.2, 0, 1.35), 0.32, 0.42, true)
	for i in 3:
		C.barrel(k, Vector3(-2.2 + i * 0.62, 0, 2.2), 0.26, 0.66)
	C.woodpile(k, Vector3(0.6, 0, 2.2), 6, 4, 0.8)
	k.mark("work", Vector3(1.4, 0, 1.9))


## Ropes and nets.
static func ropewalk(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-3.0, 0, -0.2)), func() -> void: shed(k, 3.0, 2.4, 2.1, 2.9, {"paint": GOLD, "strip": 0, "posts": 2}))
	for x: float in [-1.0, 1.4, 3.9]:
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(x, 0, s * 0.65), Vector3(x, 1.25, s * 0.08), 0.055, Kit.OLD, 6)
	for i in 3:
		k.beam(Vector3(-3.0, 1.15, -0.25 + i * 0.25), Vector3(4.0, 1.18, -0.25 + i * 0.25), 0.030, Color(0.70, 0.60, 0.42), 6, Kit.Stuff.WICKER, -1.0, false)
	k.inside(C.turned(Vector3(4.2, 0, 0)), func() -> void:
		k.beam(Vector3(0, 0, 0), Vector3(0, 1.5, 0), 0.10, Kit.DARK, 7)
		wheel(k, Vector3(0, 1.15, 0), 0.38))
	C.rack(k, Vector3(1.0, 0, 1.4), 3.2, "yarn", 0.0, 1.5)
	for i in 3:
		k.lathe(Vector3(-2.2 + i * 0.75, 0, 1.4), [Vector2(0.30, 0), Vector2(0.32, 0.16), Vector2(0.28, 0.30), Vector2(0.12, 0.30), Vector2(0.10, 0.05)], Color(0.70, 0.60, 0.42), Kit.Stuff.WICKER, 12)
	k.mark("work", Vector3(0.4, 0, 1.0))


static func basketmaker(k: Kit, _v: int) -> void:
	small_hut(k, Vector3(-0.8, 0, -1.0), {"paint": GOLD, "second": BLUE, "head": "crane", "medal": 1, "roof": Kit.Stuff.THATCH, "shade": Kit.STRAW * 0.8, "sweep": 0.0, "h": 1.6, "ridge": 4.4})
	for i in 7:
		C.basket(k, Vector3(-2.3 + (i % 4) * 0.72, 0, 1.6 + (i / 4) * 0.66), 0.22 + 0.05 * (i % 3), 0.28 + 0.07 * (i % 2))
	C.basket(k, Vector3(1.4, 0, 1.8), 0.42, 0.85)
	for i in 16:
		k.beam(Vector3(2.0 + k.rng.randf_range(-0.16, 0.16), 0, -0.6 + k.rng.randf_range(-0.16, 0.16)), Vector3(2.0 + k.rng.randf_range(-0.4, 0.4), 2.0, -0.6 + k.rng.randf_range(-0.4, 0.4)), 0.014, k.tint(Color(0.52, 0.42, 0.26)), 3, Kit.Stuff.WICKER, -1.0, false)
	k.lathe(Vector3(2.0, 0, -0.6), [Vector2(0.21, 0.7), Vector2(0.21, 0.8)], Color(0.40, 0.30, 0.20), Kit.Stuff.WICKER, 9)
	k.mark("work", Vector3(0.6, 0, 2.5))


## Combs, needles, spoons and bowls.
static func carver(k: Kit, _v: int) -> void:
	small_hut(k, Vector3(-0.8, 0, -1.0), {"paint": RED, "second": BLUE, "head": "deer", "medal": 3, "window": -1.0, "door": 0.55})
	k.inside(C.turned(Vector3(1.9, 0.0, 1.5), -0.5), func() -> void:
		C.table(k, Vector3.ZERO, 1.6)
		for i in 4:
			k.lathe(Vector3(-0.5 + i * 0.34, 0.78, 0.05 * (i % 2)), [Vector2(0.06, 0), Vector2(0.13, 0.10), Vector2(0.11, 0.10), Vector2(0, 0.03)], k.tint(Kit.HONEY), Kit.Stuff.PLANK, 9))
	k.inside(C.turned(Vector3(-1.9, 0.12, 2.0), 0.4), func() -> void: antler_rack(k, 0.8))
	k.inside(C.turned(Vector3(-0.9, 0.12, 2.3), -0.7), func() -> void: antler_rack(k, 0.65))
	C.idol(k, Vector3(2.4, 0, -1.4), 2.6, 0.24, RED, "owl")
	C.bench(k, Vector3(1.4, 0, 2.4), 1.1, -0.5)
	k.mark("work", Vector3(0.9, 0, 2.2))


static func wheel(k: Kit, at: Vector3, r: float, axis := X) -> void:
	var u := Y
	var v := axis.cross(Y)
	var n := 7 if k.far else 14
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		k.beam(at + (u * cos(a) + v * sin(a)) * r, at + (u * cos(b) + v * sin(b)) * r, 0.055, Kit.OLD, 5, Kit.Stuff.PLANK, -1.0, false)
		if i % 2 == 0:
			k.beam(at, at + (u * cos(a) + v * sin(a)) * r, 0.032, Kit.OLD, 5, Kit.Stuff.PLANK, -1.0, false)
	k.beam(at - axis * 0.14, at + axis * 0.14, 0.11, Kit.DARK, 9)


static func cart(k: Kit, at: Vector3, angle := 0.0, load := "") -> void:
	k.inside(C.turned(at, angle), func() -> void:
		match load:
			"hay": k.blob(Vector3(0, 1.35, 0), Vector3(1.6, 1.3, 2.5), Color(0.66, 0.60, 0.34), Kit.Stuff.THATCH, 0.08, 6, 11)
			"sacks":
				for i in 4:
					C.sack(k, Vector3(-0.28 + (i % 2) * 0.56, 0.75, -0.6 + (i / 2) * 0.8), 0.55)
		k.box(Vector3(0, 0.72, 0), Vector3(1.2, 0.07, 2.3), Kit.HONEY, Kit.Stuff.BOARDS)
		k.beam(Vector3(-0.8, 0.52, 0.1), Vector3(0.8, 0.52, 0.1), 0.06, Kit.DARK, 6)
		for s: float in [-1.0, 1.0]:
			wheel(k, Vector3(s * 0.80, 0.52, 0.1), 0.50)
			k.box(Vector3(s * 0.60, 0.98, 0), Vector3(0.05, 0.42, 2.3), k.tint(RED), Kit.Stuff.PAINT)
			k.beam(Vector3(s * 0.42, 0.68, -1.1), Vector3(s * 0.34, 0.55, -3.0), 0.05, Kit.OLD, 6))


static func cartwright(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.8, 0, -1.2)), func() -> void:
		shed(k, 5.6, 2.6, 2.4, 3.3, {"paint": RED, "strip": 1, "posts": 4})
		for i in 3:
			wheel(k, Vector3(-2.2 + i * 0.35, 0.55, -1.05), 0.52, Vector3(0.3, 0, 1).normalized()))
	cart(k, Vector3(1.9, 0, 1.2), 0.5)
	k.inside(C.turned(Vector3(-2.2, 0, 1.4), 1.3), func() -> void: sleigh(k))
	k.mark("work", Vector3(0.0, 0, 1.6))


static func sleigh(k: Kit) -> void:
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.45, 0.08, 1.1), Vector3(s * 0.45, 0.08, -0.8), 0.045, Kit.HONEY, 6, Kit.Stuff.PLANK)
		k.beam(Vector3(s * 0.45, 0.08, -0.8), Vector3(s * 0.45, 0.60, -1.35), 0.045, Kit.HONEY, 6, Kit.Stuff.PLANK)
		for z: float in [-0.6, 0.2, 0.95]:
			k.beam(Vector3(s * 0.45, 0.08, z), Vector3(s * 0.42, 0.42, z), 0.035, Kit.DARK, 5)
		k.box(Vector3(s * 0.50, 0.66, 0.2), Vector3(0.05, 0.40, 1.9), BLUE, Kit.Stuff.PAINT, Basis(Z, -s * 0.2))
	k.box(Vector3(0, 0.45, 0.2), Vector3(0.95, 0.06, 1.9), Kit.HONEY, Kit.Stuff.BOARDS)
	k.box(Vector3(0, 0.85, 1.15), Vector3(1.05, 0.8, 0.06), RED, Kit.Stuff.PAINT)


static func market(k: Kit, _v: int) -> void:
	awning(k, Vector3(-2.9, 0, -2.4), 2.8, 1.9, 1.95, RED, Color(0.86, 0.80, 0.66))
	awning(k, Vector3(1.0, 0, -2.9), 3.0, 1.9, 1.95, Color(0.86, 0.80, 0.66), BLUE)
	k.inside(C.turned(Vector3(3.4, 0, 0.8), -PI / 2), func() -> void: awning(k, Vector3.ZERO, 2.8, 1.9, 1.95, GOLD, Color(0.86, 0.80, 0.66)))
	k.inside(C.turned(Vector3(-3.4, 0, 1.6), PI / 2), func() -> void: awning(k, Vector3.ZERO, 2.6, 1.9, 1.95, RED, GOLD))
	C.table(k, Vector3(-2.9, 0, -1.9), 2.3)
	C.table(k, Vector3(1.0, 0, -2.4), 2.5)
	C.table(k, Vector3(2.9, 0, 0.8), 2.3, 0.75, 0.78, PI / 2)
	C.table(k, Vector3(-2.9, 0, 1.6), 2.1, 0.75, 0.78, PI / 2)
	for i in 5:
		C.pot(k, Vector3(-3.8 + i * 0.45, 0.78, -1.9), 0.14, 0.26 + 0.05 * (i % 2))
		C.basket(k, Vector3(0.1 + i * 0.46, 0.78, -2.4), 0.19, 0.20, [Color(0.66, 0.16, 0.10), Color(0.62, 0.70, 0.40), Color(0.70, 0.45, 0.20), Color(0.52, 0.42, 0.30), Color(0.30, 0.13, 0.32)][i])
	for i in 4:
		k.box(Vector3(2.9, 0.84, 0.0 + i * 0.48), Vector3(0.6, 0.10 + 0.06 * (i % 2), 0.36), [Color(0.52, 0.32, 0.18), RED, Color(0.34, 0.42, 0.52), Color(0.60, 0.57, 0.53)][i], Kit.Stuff.FUR if i % 3 == 0 else Kit.Stuff.CLOTH)
		k.blob(Vector3(-2.9, 0.88, 0.95 + i * 0.42), Vector3(0.40, 0.24, 0.30), k.tint(Color(0.70, 0.42, 0.20)), Kit.Stuff.CLAY, 0.04, 5, 8)
	C.idol(k, Vector3(0, 0, 0.3), 3.6, 0.27, GOLD)
	cart(k, Vector3(-0.6, 0, 3.4), 1.4, "sacks")
	C.barrel(k, Vector3(3.9, 0, 2.9))
	C.barrel(k, Vector3(3.3, 0, 3.4), 0.27, 0.7)
	k.mark("work", Vector3(1.0, 0, -1.6))
	k.mark("work", Vector3(-2.0, 0, 1.6))


## The fire the first families brought with them, and logs to sit on.
static func hearth(k: Kit, _v: int) -> void:
	for i in 13:
		var a := TAU * i / 13.0
		k.blob(Vector3(cos(a) * 0.95, 0.08, sin(a) * 0.95), Vector3(0.48, 0.40, 0.42) * k.rng.randf_range(0.85, 1.25), k.tint(Kit.STONE * 0.85, 0.15), Kit.Stuff.ROCK, 0.14, 4, 7)
	k.blob(Vector3(0, 0.03, 0), Vector3(1.5, 0.3, 1.5), Color.BLACK, Kit.Stuff.EMBER, 0.1, 3, 9)
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		k.beam(Vector3(cos(a) * 0.72, 0.08, sin(a) * 0.72), Vector3(-cos(a) * 0.10, 0.72, -sin(a) * 0.10), 0.08, k.tint(Color(0.22, 0.16, 0.13), 0.2), 7, Kit.Stuff.BARK)
	for i in 4:
		var a := TAU * i / 4.0 + 0.75
		var p := Vector3(cos(a), 0, sin(a)) * 2.7
		var side := Vector3(-sin(a), 0, cos(a)) * 1.0
		k.beam(p - side + Y * 0.22, p + side + Y * 0.22, 0.22, k.tint(Kit.OLD), 9, Kit.Stuff.BARK)


## The merchant's boat, bow at -z. The second look is the ship of raiders: a dark sail, no cargo, shields all along.
static func ship(k: Kit, look: int) -> void:
	C.hull(k, 11.0, 3.0, 1.7, Kit.HONEY, 1.0)
	for i in 9:
		k.box(Vector3(0, 0.12, -3.6 + i * 0.9), Vector3(2.3 - absf(i - 4) * 0.22, 0.07, 0.85), k.tint(Kit.OLD, 0.1), Kit.Stuff.BOARDS)
	k.beam(Vector3(0, 0, -0.4), Vector3(0, 7.2, -0.4), 0.13, k.tint(Kit.LOGWOOD), 8, Kit.Stuff.LOG, 0.08)
	k.beam(Vector3(-2.7, 6.4, -0.5), Vector3(2.7, 6.4, -0.5), 0.08, k.tint(Kit.DARK), 7)
	for i in 8:       # a full sail in stripes
		k._part += 1
		var c: Color = (RED if i % 2 else Color(0.86, 0.80, 0.68)) if look == 0 else (Color(0.20, 0.21, 0.24) if i % 2 else Color(0.62, 0.55, 0.42))
		for j in 5:
			var p := func(a: int, b: int) -> Vector3:
				var u := a / 8.0 * 2.0 - 1.0
				var v := b / 5.0
				return Vector3(u * (2.6 - v * 0.25), 6.3 - v * 4.4, -0.62 - 1.25 * sin(v * PI * 0.85 + 0.15) * (1.0 - u * u * 0.55))
			var q := [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1)]
			k.quad(q[0], q[1], q[2], q[3], c, Kit.Stuff.CLOTH)
			k.quad(q[1], q[0], q[3], q[2], c * 0.85, Kit.Stuff.CLOTH)
	k.inside(Transform3D(Basis(Y, PI / 2), Vector3(0, 1.55, -5.2)), func() -> void: C._head(k, Vector3.ZERO, "crane" if look == 0 else "horse", 1.7, BLUE if look == 0 else Kit.DARK, 1.0))
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0, 7.0, -0.4), Vector3(s * 1.4, 0.75, 1.6), 0.02, Color(0.66, 0.56, 0.40), 4, Kit.Stuff.WICKER, -1.0, false)
		for i in 4:
			k.inside(Transform3D(Basis(Y, s * PI / 2), Vector3(s * (1.50 - 0.05 * i * i), 0.80, 1.4 - i * 1.0 + 0.4)), func() -> void: shield(k, [RED, GOLD, BLUE, RED][i] if look == 0 else [Kit.DARK, GOLD, Kit.DARK, RED][i], i))
	if look == 1:
		return
	crate(k, Vector3(0.45, 0.15, 2.0), 0.75)
	C.sack(k, Vector3(-0.5, 0.15, 1.9), 0.6)
	C.barrel(k, Vector3(0.2, 0.15, 3.0), 0.3, 0.75)
	k.beam(Vector3(0.5, 1.6, 4.6), Vector3(0.75, -0.7, 5.6), 0.06, Kit.DARK, 6)


## A sled piled with trunks; runs towards -z.
static func sled(k: Kit, _v: int) -> void:
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.8, 0.10, 2.6), Vector3(s * 0.8, 0.10, -2.2), 0.08, Kit.HONEY, 7)
		k.beam(Vector3(s * 0.8, 0.10, -2.2), Vector3(s * 0.8, 0.75, -3.1), 0.08, Kit.HONEY, 7)
		for z: float in [-1.7, 0.2, 2.1]:
			k.beam(Vector3(s * 0.8, 0.1, z), Vector3(s * 0.7, 0.62, z), 0.06, Kit.DARK, 6)
			k.beam(Vector3(s * 1.0, 0.6, z), Vector3(s * 1.15, 1.7, z), 0.06, Kit.DARK, 6)
	for z: float in [-1.7, 0.2, 2.1]:
		k.beam(Vector3(-1.1, 0.62, z), Vector3(1.1, 0.62, z), 0.09, Kit.HONEY, 7)
	k.beam(Vector3(-0.8, 0.75, -3.1), Vector3(0.8, 0.75, -3.1), 0.06, Kit.HONEY, 6)
	for r in 3:
		for i in 4 - r:
			var x := (i - (3 - r) * 0.5) * 0.52
			var y := 0.95 + r * 0.44
			k.beam(Vector3(x, y, -2.4 + k.rng.randf_range(-0.3, 0.3)), Vector3(x, y, 3.3 + k.rng.randf_range(-0.4, 0.4)), 0.25, k.tint(Color(0.60, 0.52, 0.46), 0.1), 10, Kit.Stuff.BARK if (i + r) % 3 else Kit.Stuff.BIRCH)
	k.snow(Vector3(-0.55, 1.95, 3.0), Vector3(0.55, 1.95, 3.0), Vector3(0.55, 1.95, -2.0), Vector3(-0.55, 1.95, -2.0), 0.14)


# --- what lies about in the forest -------------------------------------------

static func stump(k: Kit, _v: int) -> void:
	k.lathe(Vector3(0, -0.2, 0), [Vector2(0.44, 0.0), Vector2(0.30, 0.22), Vector2(0.25, 0.62)], k.tint(Kit.DARK), Kit.Stuff.BARK, 9)
	k.beam(Vector3(0, 0.40, 0), Vector3(0.01, 0.43, 0), 0.25, Kit.CUT, 9, Kit.Stuff.LOG)


## A round stone from the ice age: a lump with a few faces cut flat.
static func boulder(k: Kit, v: int) -> void:
	k.crook = 0.0
	var cuts: Array[Vector4] = []
	for i in 9:
		var n := Vector3(k.rng.randfn(), k.rng.randfn() * 0.8, k.rng.randfn()).normalized()
		cuts.append(Vector4(n.x, n.y, n.z, k.rng.randf_range(0.66, 0.90)))
	var wave := FastNoiseLite.new()
	wave.seed = v + 4
	wave.frequency = 0.9
	const RINGS := 7
	const SIDES := 12
	var points: Array[Vector3] = []
	for r in RINGS + 1:
		for s in SIDES + 1:
			var t := PI * r / RINGS
			var a := TAU * (s % SIDES) / SIDES
			var p := Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a)) * 0.62
			p *= 1.0 + 0.30 * wave.get_noise_3dv(p * 1.7)
			for c in cuts:
				var over := p.dot(Vector3(c.x, c.y, c.z)) - c.w * 0.60
				if over > 0.0:
					p -= Vector3(c.x, c.y, c.z) * over * 0.92
			points.append(p * Vector3(1.0, [0.72, 0.55, 0.95][v], [0.85, 1.25, 0.8][v]) + Vector3(0, 0.12, 0))
	var normals: Array[Vector3] = []
	normals.resize(points.size())
	normals.fill(Vector3.ZERO)
	for r in RINGS:
		for s in SIDES:
			var q := r * (SIDES + 1) + s
			for f: Array in [[q, q + SIDES + 2, q + 1], [q, q + SIDES + 1, q + SIDES + 2]]:
				var n := (points[f[2]] - points[f[0]]).cross(points[f[1]] - points[f[0]])
				for i: int in f:
					normals[i] += n
	var first := -1
	for r in RINGS + 1:
		for s in SIDES + 1:
			var i := r * (SIDES + 1) + s
			var n := normals[i] + (normals[i - SIDES] if s == SIDES else (normals[i + SIDES] if s == 0 else Vector3.ZERO))
			var p := points[i]
			var id := k.vert(p, n.normalized() if n.length_squared() > 0.0 else p.normalized(), k.tint(Kit.STONE * Color(1.02, 1.0, 0.95), 0.03), Vector2(float(s) / SIDES * 3.6, p.y * 1.2 + r * 0.25), Kit.Stuff.ROCK)
			first = id if first < 0 else first
	for r in RINGS:
		for s in SIDES:
			var q := first + r * (SIDES + 1) + s
			k.link(q, q + SIDES + 2, q + 1)
			k.link(q, q + SIDES + 1, q + SIDES + 2)


static func deadwood(k: Kit, _v: int) -> void:
	k.beam(Vector3(-2.6, 0.16, 0.1), Vector3(2.4, 0.24, -0.15), 0.22, k.tint(Kit.DARK * 1.2), 9, Kit.Stuff.BARK, 0.13)
	for i in 5:
		var x := -1.2 + i * 0.75
		var side := 1.0 if i % 2 else -1.0
		k.beam(Vector3(x, 0.22, 0.05), Vector3(x + 0.35, 0.55 + 0.25 * (i % 3), side * (0.5 + 0.2 * (i % 2))), 0.045, k.tint(Kit.OLD), 5, Kit.Stuff.BARK, 0.015)
	k.blob(Vector3(-2.7, 0.35, 0.1), Vector3(0.7, 1.2, 1.3), k.tint(Kit.DARK), Kit.Stuff.MOSS, 0.25, 5, 8)
	k.blob(Vector3(0.6, 0.34, 0.0), Vector3(1.7, 0.26, 0.40), k.tint(Color(0.45, 0.50, 0.28)), Kit.Stuff.MOSS, 0.15, 4, 8)
