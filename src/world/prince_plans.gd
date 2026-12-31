class_name PrincePlans extends RefCounted
## Plans of the third age: houses of several floors with red painted gables, a harbour, the prince's castle and what the old gods are owed.

const C := preload("res://src/world/carpenter.gd")
const V := preload("res://src/world/village_plans.gd")
const F := preload("res://src/world/fort_plans.gd")
const RED := Kit.OXBLOOD
const BLUE := Kit.TURQUOISE
const GOLD := Kit.GOLD
const CREAM := Color(0.86, 0.80, 0.68)
const WOAD := Color(0.13, 0.24, 0.46)
const MADDER := Color(0.62, 0.12, 0.10)
const ROPE := Color(0.66, 0.56, 0.40)
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

static var PLANS := {
	"tallhouse": tallhouse, "pilehouse": pilehouse, "boyarcourt": boyarcourt, "watermill": watermill, "millwheel": millwheel, "sturgeon": sturgeon, "falconer": falconer,
	"elkyard": elkyard, "ashburner": ashburner, "dyer": dyer, "soapmaker": soapmaker, "locksmith": locksmith, "harbour": harbour, "tollhouse": tollhouse,
	"chancery": chancery, "ramyard": ramyard, "ram": ram, "wartent": wartent }


# --- parts of tall houses ------------------------------------------------------

## A house of several floors: a belt of carving and a row of windows on each. o as for Carpenter.hut, and: each (height of a floor),
## walks (floors with a gallery in front), belt (the carving), blind (sides without windows: 0 front, 1 right, 2 back, 3 left).
static func storeys(k: Kit, w: float, d: float, floors: int, ridge: float, o := {}) -> void:
	var paint: Color = o.paint
	var second: Color = o.second
	var base: float = o.get("base", 0.9)
	var each: float = o.get("each", 2.5)
	C.hut(k, w, d, floors * each, ridge, {"base": base, "hang": 0.9, "over": 1.0, "wide": 0.36, "medal": -1}.merged(o, true))
	for side in 4:
		if side in o.get("blind", []):
			continue
		var long := w if side % 2 == 0 else d
		var n := maxi(int(long / 2.1), 1)
		k.inside(C.turned(Vector3(0, base, 0), side * PI / 2) * C.turned(Vector3(0, 0, (d if side % 2 == 0 else w) * 0.5 + 0.17)), func() -> void:
			for i in floors:
				if i > 0:
					k.frieze(Vector3(-long * 0.5 - 0.28, i * each - 0.12, 0.10), Vector3(long * 0.5 + 0.28, i * each - 0.12, 0.10), 0.30, Z, paint if i % 2 else second, o.get("belt", 1))
				for j in n:
					var x := (j - (n - 1) * 0.5) * long / n
					if i > 0 or side != 0 or absf(x) > 1.0:
						C.window(k, Vector3(x, i * each + 1.40, 0), second if (i + j) % 2 else paint, 0.54, 0.74, i == 0 and long / n > 2.0, i < 2))
	for i: int in o.get("walks", []):
		C.gallery(k, -w * 0.5 + 0.1, w * 0.5 - 0.1, base + i * each + 0.08, d * 0.5 + 0.12, 0.85, 1.75, paint, second, 1)


## The gables of this age are boarded over and painted, with a picture in the middle. half is the width at the foot, z the wall.
static func painted(k: Kit, half: float, y0: float, y1: float, z: float, paint: Color, second: Color, which := 0) -> void:
	var tall := y1 - y0
	k.carve(PackedVector2Array([Vector2(-half, y0), Vector2(half, y0), Vector2(0, y1)]), 0.06, paint, z + 0.22)
	for step: Array in [[0.05, 0.34, 2], [0.56, 0.26, 0]]:
		var x: float = half * (1.0 - step[0]) - 0.16
		k.frieze(Vector3(-x, y0 + tall * step[0] + 0.12, z + 0.27), Vector3(x, y0 + tall * step[0] + 0.12, z + 0.27), step[1], Z, second, step[2])
	C.disc(k, Vector3(0, y0 + tall * 0.33, z + 0.26), minf(half * 0.30, tall * 0.15), second, which, 0.12)


## A roofed stair along a wall that looks along +z, from the ground at x = from to height y at x = to.
static func stairway(k: Kit, from: float, to: float, y: float, z: float, paint: Color, second: Color) -> void:
	const WIDE := 1.05
	var n := maxi(ceili(y / 0.21), 1)
	var a := Vector3(from, 0, z)
	var b := Vector3(to, y, z)
	for i in n:
		k.box(Vector3(lerpf(from, to, (i + 0.5) / n), y * (i + 1) / n - 0.05, z + WIDE * 0.5), Vector3(absf(to - from) / n + 0.08, 0.08, WIDE), k.tint(Kit.OLD))
	for q: float in [0.08, WIDE - 0.06]:
		k.beam(a + Z * q - Y * 0.14, b + Z * q - Y * 0.14, 0.11, k.tint(Kit.DARK), 6)
	var l := a if from < to else b
	var r := b if from < to else a
	k.frieze(l + Vector3(0, 0.55, WIDE), r + Vector3(0, 0.55, WIDE), 0.58, Z, paint, 1)
	for t: float in [0.03, 0.5, 0.97]:
		var foot := l.lerp(r, t) + Z * (WIDE - 0.04)
		k.beam(Vector3(foot.x, -0.4, foot.z), foot, 0.10, k.tint(Kit.DARK), 6)
		C.post(k, foot, 1.95, second, 0.07)
	C.lean_to(k, l + Vector3(-0.3, 1.86, WIDE + 0.35), r + Vector3(0.3, 1.86, WIDE + 0.35), Vector3(0, 0.80, -WIDE - 0.30))


## A log tower with four corners that rides on a roof, to let light in and to look out of.
static func lantern(k: Kit, at: Vector3, w: float, h: float, tip: float, paint: Color, second: Color, head := "cock") -> void:
	k.inside(C.turned(at), func() -> void:
		C.walls(k, w, w, h, 0.0, Kit.LOGWOOD, 0.13)
		F.round_about(k, w * 0.5 + 0.13, func() -> void:
			C.window(k, Vector3(0, h - 0.75, 0), second, w * 0.26, 0.74, false, false)
			k.frieze(Vector3(-w * 0.5 - 0.1, h - 1.45, 0.05), Vector3(w * 0.5 + 0.1, h - 1.45, 0.05), 0.30, Z, paint, 3))
		C.skirt(k, w + 1.5, w + 1.5, h - 0.25, w * 0.55, w * 0.55, h + (tip - h) * 0.34, Kit.SHINGLE, Kit.Stuff.SCALE)
		C.skirt(k, w * 0.55, w * 0.55, h + (tip - h) * 0.34, 0.08, 0.08, tip, Kit.SHINGLE, Kit.Stuff.SCALE)
		C.finial(k, Vector3(0, tip, 0), head, 0.9, second))


static func side_dormers(k: Kit, w: float, top: float, ridge: float, at: Array, paint: Color, second: Color) -> void:
	for s: float in [-1.0, 1.0]:
		for i in at.size():
			k.inside(C.turned(Vector3(s * w * 0.35, top + (ridge - top) * 0.20, at[i]), s * PI / 2), func() -> void: C.dormer(k, Vector3.ZERO, 1.05, 0.85, 1.9, paint if i % 2 == 0 else second, "antler" if i % 2 == 0 else "spear"))


# --- homes -------------------------------------------------------------------

## Three looks of a house as high as the old firs: with a stair up the side, with a floor that juts out, with a stair tower in the corner.
static func tallhouse(k: Kit, v: int) -> void:
	var paint: Color = [RED, BLUE, RED][v]
	var second: Color = [BLUE, RED, GOLD][v]
	match v:
		0:
			k.inside(C.turned(Vector3(0.65, 0, -1.0)), func() -> void:
				storeys(k, 5.2, 5.8, 3, 14.6, {"paint": paint, "second": second, "base": 0.9, "head": "deer", "size": 1.2, "strip": 2, "walks": [1, 2], "comb": true})
				painted(k, 2.62, 8.7, 13.6, 2.9, paint, second, 1)
				side_dormers(k, 5.2, 8.4, 14.6, [-1.6, 1.1], paint, second)
				C.door(k, Vector3(0, 0.9, 3.07), second, 1.0, 1.85, paint)
				C.porch(k, Vector3(0, 0, 3.07), 2.0, 1.35, 0.9, paint, second, 0, 1.55)
				if "l" not in k.look:
					k.inside(C.turned(Vector3(-2.77, 0, 0), -PI / 2), func() -> void:
						stairway(k, -2.9, 1.9, 3.4, 0.0, paint, second)
						k.box(Vector3(2.75, 3.36, 0.52), Vector3(1.9, 0.12, 1.05), Kit.OLD, Kit.Stuff.BOARDS)
						C.railing(k, Vector3(1.9, 3.4, 1.0), Vector3(3.7, 3.4, 1.0), second))
				for z: float in [-1.7, 1.1]:
					C.chimney(k, Vector3(0, 14.1, z), 0.95, paint)
				k.mark("smoke", Vector3(0, 15.8, -1.7), [0.5])
				k.mark("glow", Vector3(0, 2.8, 6.0), [9.5, 1.7])
				k.mark("door", Vector3(0, 0, 6.0)))
			C.woodpile(k, Vector3(2.0, 0, 3.6), 7, 5, 0.9)
			C.barrel(k, Vector3(-2.6, 0, 3.4), 0.3, 0.8, true)
		1:
			k.inside(C.turned(Vector3(0, 0, -1.0)), func() -> void:
				storeys(k, 4.7, 5.0, 2, 9.6, {"paint": paint, "second": second, "base": 0.8, "each": 2.6, "head": "", "strip": 0, "belt": 3})
				k.box(Vector3(0, 6.06, 0), Vector3(6.1, 0.2, 6.5), Kit.DARK, Kit.Stuff.BOARDS)
				k.inside(C.turned(Vector3(0, 6.16, 0)), func() -> void:
					storeys(k, 5.5, 5.8, 1, 8.4, {"paint": paint, "second": second, "base": 0.0, "each": 2.5, "plinth": false, "head": "horse", "size": 1.1, "strip": 1, "comb": true})
					painted(k, 2.75, 2.6, 7.5, 2.9, second, paint, 0)
					side_dormers(k, 5.5, 2.5, 8.4, [-0.4], second, paint)
					F.round_about(k, 3.0, func() -> void:
						k.frieze(Vector3(-3.0, 0.0, 0.08), Vector3(3.0, 0.0, 0.08), 0.42, Z, second, 0)
						for x: float in [-2.1, 0.0, 2.1]:       # what the floor rests on
							k.beam(Vector3(x, -1.25, -0.52), Vector3(x, -0.12, 0.02), 0.09, Kit.DARK, 6))
					lantern(k, Vector3(0, 7.5, -0.4), 1.5, 2.3, 5.2, paint, second))
				C.door(k, Vector3(0, 0.8, 2.67), second, 1.0, 1.85, paint)
				C.porch(k, Vector3(0, 0, 2.67), 2.0, 1.4, 0.8, paint, second, 2, 2.1)
				if "r" not in k.look:
					k.inside(C.turned(Vector3(2.52, 0, 0), PI / 2), func() -> void: stairway(k, 2.4, -1.4, 3.4, 0.0, paint, second))
				C.chimney(k, Vector3(0, 13.9, 1.7), 1.0, paint)
				k.mark("smoke", Vector3(0, 15.6, 1.7), [0.5])
				k.mark("glow", Vector3(0, 2.7, 5.7), [9.5, 1.7])
				k.mark("door", Vector3(0, 0, 5.8)))
			C.rack(k, Vector3(-3.1, 0, 3.4), 2.2, "cloth", 0.15)
			C.barrel(k, Vector3(2.7, 0, 3.4), 0.3, 0.8, true)
		_:
			k.inside(C.turned(Vector3(-1.15, 0, -0.9)), func() -> void:
				storeys(k, 4.7, 6.2, 3, 14.0, {"paint": paint, "second": second, "base": 1.0, "each": 2.6, "head": "crane", "size": 1.2, "strip": 3, "belt": 2, "walks": [2], "comb": true, "blind": [1]})
				painted(k, 2.38, 8.9, 13.0, 3.1, paint, second, 3)
				side_dormers(k, 4.7, 8.8, 14.0, [-1.4], paint, second)
				C.door(k, Vector3(0, 1.0, 3.27), second, 1.0, 1.85, paint)
				C.porch(k, Vector3(0, 0, 3.27), 1.9, 1.3, 1.0, paint, second, 0, 2.1)
				k.mark("glow", Vector3(0, 2.8, 6.1), [9.5, 1.7])
				k.mark("door", Vector3(0, 0, 6.1))
				C.chimney(k, Vector3(0, 13.5, 1.2), 0.95, paint)
				k.mark("smoke", Vector3(0, 15.2, 1.2), [0.5]))
			var body := k.body
			k.inside(C.turned(Vector3(2.7, 0, -2.0), PI / 2), func() -> void:       # the lower half, with a gable of its own
				storeys(k, 4.0, 3.0, 2, 9.8, {"paint": second, "second": paint, "base": 1.0, "each": 2.6, "head": "spear", "back": 0.0, "blind": [2, 3], "strip": 1})
				painted(k, 2.0, 6.3, 8.9, 1.5, second, paint, 2))
			k.body = body
			k.inside(C.turned(Vector3(2.15, 0, 1.15)), func() -> void: F.roundel(k, 1.15, 7.3, 9.2, 14.8, second, paint))
			C.woodpile(k, Vector3(-4.3, 0, 2.9), 5, 5, 0.9)
			C.bench(k, Vector3(3.2, 0, 3.6), 1.5)


## On piles in the river, where nobody else can build: a deck all round, nets on the rail, the boat beneath.
static func pilehouse(k: Kit, v: int) -> void:
	var paint: Color = [BLUE, RED][v]
	var second: Color = [RED, GOLD][v]
	C.deck(k, 6.6, -5.4, 1.8)
	for z: float in [-4.0, -1.0]:
		k.beam(Vector3(0, -4.0, z), Vector3(0, -0.1, z), 0.16, k.tint(Kit.OLD), 7)
	C.deck(k, 1.7, 1.8, 5.6)
	k.inside(C.turned(Vector3(-0.2, 0, -2.0)), func() -> void:
		C.hut(k, 4.3, 4.4, 2.2 if v == 0 else 3.6, 6.8 if v == 0 else 8.0, {"paint": paint, "second": second, "base": 0.10, "plinth": false, "head": "crane", "strip": 0, "medal": 1, "size": 1.0, "hang": 0.9, "roof": Kit.Stuff.THATCH if v == 0 else Kit.Stuff.SHINGLE, "shade": Kit.STRAW * 0.8 if v == 0 else Kit.SHINGLE, "sweep": 0.0 if v == 0 else 0.06})
		C.door(k, Vector3(0.9, 0.10, 2.37), second, 0.95, 1.75, paint)
		C.window(k, Vector3(-0.95, 1.40, 2.37), second, 0.6, 0.7)
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * 2.32, 0, 0), s * PI / 2), func() -> void:
				for x: float in [-1.1, 1.1]:
					C.window(k, Vector3(x, 1.40, 0), paint, 0.52, 0.66, false))
		if v == 1:
			C.gallery(k, -2.0, 2.0, 2.45, 2.32, 0.8, 1.6, paint, second, 0)
			C.window(k, Vector3(0, 3.6, 2.37), paint, 0.7, 0.8, false)
		C.chimney(k, Vector3(0, 6.3 if v == 0 else 7.5, -0.9), 0.85, paint)
		k.mark("smoke", Vector3(0, 7.9 if v == 0 else 9.1, -0.9), [0.42])
		k.mark("glow", Vector3(0.9, 1.9, 4.4), [8.0, 1.5])
		k.mark("door", Vector3(0.6, 0, 5.4)))
	for s: float in [-1.0, 1.0]:
		C.railing(k, Vector3(s * 3.25, 0, -5.3), Vector3(s * 3.25, 0, 1.7), second, 0.85)
	C.railing(k, Vector3(-3.25, 0, -5.3), Vector3(3.25, 0, -5.3), second, 0.85)
	net(k, Vector3(3.36, 0.82, -3.6), 2.6, 1.15, PI / 2)
	C.rack(k, Vector3(-2.6, 0, 1.15), 1.2, "fish")
	C.barrel(k, Vector3(2.6, 0, 1.1), 0.27, 0.7, true)
	V.boat(k, Vector3(-2.2, -0.62, 3.2), 3.6, 1.1, 0.25)
	k.beam(Vector3(3.35, -1.6, -0.6), Vector3(3.05, 0.6, -0.6), 0.05, Kit.OLD, 5)       # the ladder down to the water
	k.beam(Vector3(3.35, -1.6, 0.0), Vector3(3.05, 0.6, 0.0), 0.05, Kit.OLD, 5)
	for i in 6:
		k.beam(Vector3(3.32 - i * 0.045, -1.35 + i * 0.32, -0.6), Vector3(3.32 - i * 0.045, -1.35 + i * 0.32, 0.0), 0.035, Kit.OLD, 5)


## A fishing net that hangs from a pole along x: cords this way and that, with cork along the top.
static func net(k: Kit, at: Vector3, w: float, h: float, angle := 0.0) -> void:
	if k.far:
		return
	k.inside(C.turned(at, angle), func() -> void:
		var n := int(w / 0.22)
		for i in n + 1:
			var x := -w * 0.5 + i * 0.22
			var sag := 0.12 * sin(i * 1.7)
			for s: float in [-1.0, 1.0]:
				if absf(x + s * 0.45) < w * 0.5 + 0.1:
					k.beam(Vector3(x, 0, 0.03), Vector3(x + s * 0.45, -h - sag, 0.05), 0.011, ROPE, 3, Kit.Stuff.WICKER, -1.0, false)
			k.blob(Vector3(x, 0.02, 0.04), Vector3(0.10, 0.07, 0.07), k.tint(Kit.CUT), Kit.Stuff.BARK, 0.0, 3, 5))


## The court of a family that counts for something: a tall house with a red gable, a wing across, a fence with a gate of its own.
static func boyarcourt(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-2.5, 0, -1.9)), func() -> void:
		storeys(k, 6.0, 6.4, 2, 13.0, {"paint": RED, "second": BLUE, "base": 1.1, "each": 2.9, "head": "horse", "size": 1.35, "strip": 2, "wide": 0.44, "walks": [1], "comb": true, "over": 1.2})
		painted(k, 3.0, 7.1, 12.0, 3.2, RED, GOLD, 2)
		side_dormers(k, 6.0, 6.9, 13.0, [-1.7, 1.2], RED, BLUE)
		C.window(k, Vector3(0, 11.2, 3.46), BLUE, 0.4, 0.5, false, false)
		C.door(k, Vector3(0, 1.1, 3.37), BLUE, 1.25, 2.1, RED)
		C.porch(k, Vector3(0, 0, 3.37), 2.6, 1.6, 1.1, RED, BLUE, 0, 2.15)
		for z: float in [-1.8, 1.4]:
			C.chimney(k, Vector3(0, 12.5, z), 1.0, RED, 0.62)
		k.mark("smoke", Vector3(0, 14.4, -1.8), [0.55])
		k.mark("glow", Vector3(0, 3.0, 6.6), [11.0, 1.9])
		k.mark("door", Vector3(0, 0, 6.8)))
	var body := k.body
	k.inside(C.turned(Vector3(3.4, 0, -3.0), PI / 2), func() -> void:       # where guests and kin live
		storeys(k, 4.6, 4.6, 2, 9.8, {"paint": BLUE, "second": RED, "base": 0.8, "each": 2.5, "head": "crane", "size": 0.95, "back": 0.0, "strip": 1, "blind": [2]})
		painted(k, 2.3, 5.9, 8.9, 2.3, BLUE, GOLD, 1)
		C.chimney(k, Vector3(0, 9.4, 0.3), 0.8, RED))
	k.body = body
	C.stakes(k, Vector3(-6.7, 0, 1.2), Vector3(-6.7, 0, 5.5), 1.7)
	C.stakes(k, Vector3(-6.7, 0, 5.5), Vector3(1.3, 0, 5.5), 1.7)
	C.stakes(k, Vector3(5.1, 0, 5.5), Vector3(6.7, 0, 5.5), 1.7)
	C.stakes(k, Vector3(6.7, 0, 5.5), Vector3(6.7, 0, -0.4), 1.7)
	k.inside(C.turned(Vector3(3.2, 0, 5.5)), func() -> void:       # the gate, wide enough for a cart
		for s: float in [-1.0, 1.0]:
			C.post(k, Vector3(s * 1.7, 0, 0), 3.0, RED, 0.17)
			k.inside(C.turned(Vector3(s * 1.55, 0, -0.1), s * 1.2), func() -> void: k.box(Vector3(-s * 0.75, 1.15, 0), Vector3(1.5, 2.1, 0.10), RED, Kit.Stuff.BOARDS))
		k.frieze(Vector3(-2.0, 2.95, 0.18), Vector3(2.0, 2.95, 0.18), 0.40, Z, RED, 3)
		k.inside(C.turned(Vector3.ZERO, PI / 2), func() -> void:
			var line := C.saddle(k, 0.95, 3.0, 4.25, -2.35, 2.35)
			for turn: float in [0.0, PI]:
				k.inside(C.turned(Vector3.ZERO, turn), func() -> void:
					C.trim(k, line, 2.38, RED, 0, 0.20)
					C.finial(k, Vector3(0, 4.3, 2.35), "horse", 0.7, RED))))
	V.trough(k, Vector3(5.2, 0, 2.6), 1.9, PI / 2)
	V.cart(k, Vector3(4.4, 0, 0.9), 1.35, "")
	C.barrel(k, Vector3(-5.6, 0, 3.0), 0.32, 0.85, true)
	C.idol(k, Vector3(0.4, 0, 4.3), 2.4, 0.2, RED, "owl")


# --- works at the river --------------------------------------------------------

## The river turns the stone. The wheel itself is a part of its own, see millwheel.
static func watermill(k: Kit, _v: int) -> void:
	C.deck(k, 6.4, -1.9, 5.4)
	k.inside(C.turned(Vector3(-0.2, 0, 1.0)), func() -> void:
		C.hut(k, 4.4, 4.8, 3.4, 8.8, {"paint": BLUE, "second": GOLD, "base": 0.12, "plinth": false, "head": "crane", "size": 1.0, "strip": 0, "medal": 3, "comb": true})
		k.inside(C.turned(Vector3.ZERO, PI), func() -> void:       # towards the river: stone up to the shaft
			k.box(Vector3(0, -0.9, 2.45), Vector3(4.8, 3.4, 0.5), Kit.STONE, Kit.Stuff.WALL)
			C.window(k, Vector3(-1.2, 2.6, 2.57), GOLD, 0.5, 0.6, false)
			C.window(k, Vector3(1.2, 2.6, 2.57), GOLD, 0.5, 0.6, false))
		C.door(k, Vector3(0.8, 0.12, 2.57), GOLD, 1.0, 1.8, BLUE)
		C.window(k, Vector3(-1.1, 1.5, 2.57), GOLD, 0.6, 0.7)
		C.gallery(k, -2.0, 2.0, 2.55, 2.50, 0.8, 1.55, BLUE, GOLD, 1)
		C.door(k, Vector3(0, 2.6, 2.57), GOLD, 0.8, 1.4, BLUE)
		for s: float in [-1.0, 1.0]:
			k.inside(C.turned(Vector3(s * 2.37, 0, 0), s * PI / 2), func() -> void:
				C.window(k, Vector3(0, 1.5, 0), GOLD, 0.55, 0.66)
				C.window(k, Vector3(0, 2.9, 0), BLUE, 0.45, 0.5, false, false))
			k.inside(C.turned(Vector3(s * 1.55, 5.0, -0.2), s * PI / 2), func() -> void: C.dormer(k, Vector3.ZERO, 1.0, 0.8, 1.7, BLUE, "spear")))
	k.mark("glow", Vector3(0.6, 1.9, 5.6), [8.0, 1.5])
	k.mark("wheel", Vector3(-0.2, 0.75, -2.85))
	k.beam(Vector3(-0.2, 0.75, -1.5), Vector3(-0.2, 0.75, -3.9), 0.17, k.tint(Kit.DARK), 9)
	for s: float in [-1.0, 1.0]:       # the bearing, and the race that leads the water
		k.beam(Vector3(-0.2 + s * 0.55, -3.0, -3.75), Vector3(-0.2 + s * 0.12, 1.25, -3.75), 0.15, k.tint(Kit.DARK), 7)
		for i in 9:
			k.stake(Vector3(-0.2 + s * 2.75, -3.2, -2.2 - i * 0.34), 3.0 + k.rng.randf_range(-0.15, 0.15), 0.14, k.tint(Kit.OLD, 0.15), 7)
	for i in 2:       # worn stones
		k.inside(Transform3D(Basis(X, 1.35 - i * 0.12), Vector3(2.5, 0.55, 3.0 + i * 0.42)), func() -> void:
			k.lathe(Vector3.ZERO, [Vector2(0.10, 0), Vector2(0.62, 0), Vector2(0.62, 0.2), Vector2(0.10, 0.2)], k.tint(Kit.STONE), Kit.Stuff.ROCK, 14))
	for i in 5:
		C.sack(k, Vector3(-2.5 + (i % 3) * 0.5, 0, 4.2 + (i / 3) * 0.5), 0.55)
	k.mark("work", Vector3(-1.4, 0, 4.4))


## Two rims with boards between them, turning about z.
static func millwheel(k: Kit, _v: int) -> void:
	const R := 2.05
	k.crook = 0.0
	for z: float in [-0.42, 0.42]:
		V.wheel(k, Vector3(0, 0, z), R, Z)
		V.wheel(k, Vector3(0, 0, z), R - 0.42, Z)
	for i in 14:
		k.inside(Transform3D(Basis(Z, TAU * i / 14.0), Vector3.ZERO), func() -> void: k.box(Vector3(0, R - 0.16, 0), Vector3(0.05, 0.62, 0.96), k.tint(Kit.OLD, 0.14), Kit.Stuff.PLANK))
	k.beam(Vector3(0, 0, -0.55), Vector3(0, 0, 0.55), 0.24, Kit.DARK, 10)


## A long fish with a pointed snout; hangs head up from where at is.
static func big_fish(k: Kit, at: Vector3, long: float) -> void:
	var c := Color(0.40, 0.42, 0.42)
	k.lathe(at - Y * long, [Vector2(0.02, 0.0) * long, Vector2(0.035, 0.10) * long, Vector2(0.075, 0.35) * long, Vector2(0.09, 0.62) * long, Vector2(0.07, 0.82) * long, Vector2(0.035, 0.94) * long, Vector2(0.006, 1.0) * long], c, Kit.Stuff.FUR, 9)
	k.inside(C.turned(at - Y * long), func() -> void:
		k.carve(PackedVector2Array([Vector2(0, 0.10) * long, Vector2(-0.12, -0.10) * long, Vector2(-0.02, -0.02) * long, Vector2(0.06, -0.05) * long]), 0.02, c, 0.0, Kit.Stuff.FUR, true)
		for s: float in [-1.0, 1.0]:
			k.carve(PackedVector2Array([Vector2(s * 0.06, 0.70) * long, Vector2(s * 0.17, 0.55) * long, Vector2(s * 0.08, 0.60) * long]), 0.015, c * 0.8, 0.0, Kit.Stuff.FUR, true))


## A weir of stakes and wicker leads the great fish into the net.
static func sturgeon(k: Kit, _v: int) -> void:
	C.deck(k, 1.7, -5.7, 3.0)
	k.inside(C.turned(Vector3(0, 0.02, 3.6)), func() -> void:
		C.hut(k, 2.8, 2.6, 2.0, 4.9, {"paint": GOLD, "second": BLUE, "head": "horse", "base": 0.05, "plinth": false, "r": 0.14, "hang": 0.55, "over": 0.6, "wide": 0.22, "size": 0.7, "medal": 0})
		C.door(k, Vector3(0.45, 0.05, 1.45), BLUE, 0.8, 1.5, GOLD)
		C.window(k, Vector3(-0.75, 1.2, 1.45), BLUE, 0.42, 0.46, false, false)
		k.inside(C.turned(Vector3(0, 0, -1.45), PI), func() -> void: C.door(k, Vector3(0, 0.05, 0), BLUE, 0.8, 1.5, GOLD))
		k.mark("glow", Vector3(0.4, 1.5, 3.0), [6.0, 1.2]))
	for s: float in [-1.0, 1.0]:
		C.hurdle(k, Vector3(s * 0.95, -1.7, -2.2), Vector3(s * 2.8, -1.7, -5.9), 2.0, false)
		for i in 7:
			var p := Vector3(s * 0.95, 0, -2.2).lerp(Vector3(s * 2.8, 0, -5.9), i / 6.0)
			k.stake(p - Y * 3.0, 3.8 + k.rng.randf_range(-0.2, 0.3), 0.10, k.tint(Kit.OLD, 0.15), 6)
	for s: float in [-1.0, 1.0]:       # the great fish hang here until they are cut open
		k.beam(Vector3(s * 0.75, 0, 0.3), Vector3(s * 0.75, 2.6, 0.3), 0.08, k.tint(Kit.DARK), 6)
	k.beam(Vector3(-1.0, 2.5, 0.3), Vector3(1.0, 2.5, 0.3), 0.08, k.tint(Kit.DARK), 6)
	for i in 3:
		big_fish(k, Vector3(-0.52 + i * 0.52, 2.42, 0.3), 1.75 - 0.2 * (i % 2))
	k.beam(Vector3(0, 0, -4.4), Vector3(0, 3.4, -5.4), 0.09, k.tint(Kit.LOGWOOD), 7)       # a net on a pole that swings over the water
	k.beam(Vector3(0, 3.3, -5.3), Vector3(0, 3.5, -7.2), 0.07, k.tint(Kit.LOGWOOD), 6)
	for s: float in [-1.0, 1.0]:
		for q: float in [-1.0, 1.0]:
			k.beam(Vector3(0, 3.45, -7.0), Vector3(s * 1.1, 1.2, -7.0 + q * 1.1), 0.02, ROPE, 4, Kit.Stuff.WICKER, -1.0, false)
	k.inside(Transform3D(Basis(X, PI / 2), Vector3(0, 1.2, -8.0)), func() -> void: net(k, Vector3.ZERO, 2.2, 2.1))
	C.barrel(k, Vector3(-0.5, 0, -1.4), 0.28, 0.7, true)
	C.barrel(k, Vector3(0.5, 0, -1.9), 0.26, 0.62)
	C.basket(k, Vector3(0.45, 0, -0.9), 0.28, 0.30, Color(0.10, 0.09, 0.09), Kit.Stuff.FUR)
	V.boat(k, Vector3(-1.75, -0.62, 0.4), 3.6, 1.05)
	k.mark("work", Vector3(0.1, 0, -3.2))


# --- works in the woods ----------------------------------------------------------

## A hunting falcon with folded wings; at is where it sits.
static func falcon(k: Kit, at: Vector3, size := 1.0, angle := 0.0) -> void:
	const BACK := Color(0.32, 0.34, 0.38)
	const BREAST := Color(0.82, 0.76, 0.66)
	k.inside(Transform3D(Basis(Y, angle) * Basis(X, -0.22) * Basis.from_scale(Vector3.ONE * size), at), func() -> void:
		k.blob(Vector3(0, 0.30, 0.02), Vector3(0.24, 0.44, 0.24), BREAST, Kit.Stuff.FUR, 0.03, 6, 10)
		k.blob(Vector3(0, 0.56, 0.05), Vector3(0.17, 0.17, 0.19), BACK, Kit.Stuff.FUR, 0.0, 6, 9)
		k.beam(Vector3(0, 0.56, 0.13), Vector3(0, 0.52, 0.19), 0.03, Color(0.20, 0.18, 0.16), 6, Kit.Stuff.IRON, 0.006, false)
		for s: float in [-1.0, 1.0]:
			k.blob(Vector3(s * 0.05, 0.585, 0.115), Vector3(0.035, 0.035, 0.03), Color(0.05, 0.04, 0.03), Kit.Stuff.IRON, 0.0, 3, 6)
			k.inside(Transform3D(Basis(Z, s * -0.10), Vector3(s * 0.12, 0.30, -0.04)), func() -> void: k.blob(Vector3(0, -0.02, 0), Vector3(0.08, 0.52, 0.24), BACK, Kit.Stuff.FUR, 0.03, 5, 8))
			k.beam(Vector3(s * 0.05, 0.12, 0.03), Vector3(s * 0.05, -0.02, 0.05), 0.022, Kit.GOLD, 5, Kit.Stuff.CLAY, -1.0, false)
		k.box(Vector3(0, 0.02, -0.15), Vector3(0.13, 0.36, 0.03), BACK * 0.85, Kit.Stuff.FUR, Basis(X, 0.35)))


static func falconer(k: Kit, _v: int) -> void:
	V.small_hut(k, Vector3(-0.8, 0, -1.0), {"w": 3.0, "d": 2.6, "h": 2.4, "ridge": 6.0, "paint": BLUE, "second": GOLD, "head": "owl", "size": 0.9, "medal": 1, "smokes": 0.3, "window": -0.95, "door": 0.6, "strip": 2})
	for i in 3:       # blocks on which they sit, each on a leash
		var at := Vector3(-1.8 + i * 1.6, 0, 1.9 + (i % 2) * 0.45)
		k.lathe(at, [Vector2(0.10, -0.1), Vector2(0.09, 0.45), Vector2(0.17, 0.62), Vector2(0.19, 0.70), Vector2(0, 0.70)], k.tint(Kit.OLD), Kit.Stuff.LOG, 9)
		falcon(k, at + Y * 0.72, 1.25, -0.4 + i * 0.5)
	for s: float in [-1.0, 1.0]:       # a perch under a roof of its own
		k.beam(Vector3(1.9 + s * 0.75, 0, -1.2), Vector3(1.9 + s * 0.75, 2.3, -1.2), 0.08, k.tint(Kit.DARK), 7)
	k.beam(Vector3(1.0, 1.35, -1.2), Vector3(2.8, 1.35, -1.2), 0.06, Kit.OLD, 6)
	k.inside(C.turned(Vector3(1.9, 0, -1.2), PI / 2), func() -> void: C.saddle(k, 0.8, 2.25, 3.0, -1.15, 1.15))
	for i in 2:
		falcon(k, Vector3(1.55 + i * 0.7, 1.42, -1.2), 1.1, 0.2 - i * 0.3)
	C.basket(k, Vector3(2.4, 0, 0.4), 0.26, 0.3, Color(0.50, 0.14, 0.10), Kit.Stuff.FUR)
	k.mark("work", Vector3(0.2, 0, 1.4))


## Young elk get used to people and to the harness.
static func elkyard(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(0.6, 0, -3.2)), func() -> void:
		V.shed(k, 8.6, 2.6, 2.5, 3.7, {"paint": RED, "second": BLUE, "strip": 2, "posts": 5})
		for i in 3:       # hay behind bars
			k.blob(Vector3(-2.9 + i * 2.6, 1.15, -0.75), Vector3(1.7, 0.9, 0.7), k.tint(Color(0.66, 0.60, 0.34)), Kit.Stuff.THATCH, 0.12, 4, 9)
			for j in 7:
				k.beam(Vector3(-3.6 + i * 2.6 + j * 0.24, 0.6, -0.5), Vector3(-3.6 + i * 2.6 + j * 0.24, 1.6, -0.2), 0.025, Kit.OLD, 4))
	k.inside(C.turned(Vector3(0.6, 3.9, -1.8)), func() -> void: V.antler_rack(k, 1.6))
	for f: Array in [[Vector3(-5.7, 0, 4.6), Vector3(-1.6, 0, 4.6)], [Vector3(1.0, 0, 4.6), Vector3(5.7, 0, 4.6)], [Vector3(5.7, 0, 4.6), Vector3(5.7, 0, -4.6)], [Vector3(5.7, 0, -4.6), Vector3(-5.7, 0, -4.6)], [Vector3(-5.7, 0, -4.6), Vector3(-5.7, 0, 4.6)]]:
		C.rails(k, f[0], f[1], 1.55)
	for x: float in [-1.6, 1.0]:
		C.post(k, Vector3(x, 0, 4.6), 2.7, RED, 0.15)
	k.frieze(Vector3(-1.9, 2.75, 4.62), Vector3(1.3, 2.75, 4.62), 0.34, Z, RED, 2)
	C.finial(k, Vector3(-0.3, 2.95, 4.62), "antler", 0.95, BLUE)
	V.trough(k, Vector3(3.9, 0, 0.4), 2.4, 0.4)
	k.inside(C.turned(Vector3(-4.3, 0, 2.6), 2.5), func() -> void: V.sleigh(k))
	V.haystack(k, Vector3(-4.3, 0, -3.0), 1.0, 2.4)
	k.beam(Vector3(-2.3, 0, 0.8), Vector3(-2.3, 1.0, 0.8), 0.09, k.tint(Kit.OLD), 7)       # a stone of salt to lick
	k.blob(Vector3(-2.3, 1.1, 0.8), Vector3(0.36, 0.3, 0.34), Color(0.88, 0.86, 0.84), Kit.Stuff.ROCK, 0.1, 4, 7)
	k.mark("work", Vector3(1.2, 0, 1.6))


# --- workshops ---------------------------------------------------------------------

## A flat iron kettle on a ring of stones with a fire under it. full is what boils in it.
static func kettle(k: Kit, at: Vector3, r: float, full: Color, smokes := 0.45) -> void:
	k.inside(C.turned(at), func() -> void:
		for i in 7:
			var a := TAU * (i + 0.5) / 7.0 + PI / 2
			if i == 3:
				continue
			k.blob(Vector3(cos(a) * r, 0.18, sin(a) * r), Vector3(0.46, 0.44, 0.42), k.tint(Kit.STONE, 0.14), Kit.Stuff.ROCK, 0.14, 4, 7)
		k.blob(Vector3(0, 0.10, 0), Vector3(r * 1.6, 0.3, r * 1.6), Color.BLACK, Kit.Stuff.EMBER, 0.12, 4, 10)
		k.lathe(Vector3(0, 0.36, 0), [Vector2(0.0, 0.0), Vector2(r * 0.75, 0.05), Vector2(r * 1.0, 0.26), Vector2(r * 1.04, 0.50), Vector2(r * 0.97, 0.50), Vector2(r * 0.92, 0.36)], Kit.IRON, Kit.Stuff.IRON, 14)
		k.lathe(Vector3(0, 0.72, 0), [Vector2(r * 0.95, 0.0), Vector2(0.0, 0.02)], full, Kit.Stuff.CLAY, 14)
		k.mark("smoke", Vector3(0, 1.0, 0), [smokes])
		k.mark("glow", Vector3(0, 0.8, r + 0.9), [6.0, 1.7]))


## Lye runs out of tubs full of wood ash and is boiled down until the salt is left.
static func ashburner(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.2, 0, -1.6)), func() -> void:
		V.shed(k, 4.4, 1.9, 2.0, 2.9, {"paint": GOLD, "second": RED, "strip": 0, "posts": 3})
		k.box(Vector3(0, 0.80, 0), Vector3(3.9, 0.10, 0.9), Kit.OLD, Kit.Stuff.BOARDS)
		for x: float in [-1.8, 0.0, 1.8]:
			k.beam(Vector3(x, 0, 0.35), Vector3(x, 0.8, 0.35), 0.09, Kit.DARK, 6)
		for i in 3:
			C.barrel(k, Vector3(-1.25 + i * 1.25, 0.85, 0), 0.38, 0.85, true)
			k.blob(Vector3(-1.25 + i * 1.25, 1.62, 0), Vector3(0.56, 0.24, 0.56), k.tint(Color(0.66, 0.65, 0.63)), Kit.Stuff.CLAY, 0.1, 4, 9)
			k.beam(Vector3(-1.25 + i * 1.25, 0.98, 0.36), Vector3(-1.25 + i * 1.25, 0.90, 0.72), 0.035, Kit.HONEY, 5)
			C.basket(k, Vector3(-1.25 + i * 1.25, 0, 0.75), 0.24, 0.42))
	kettle(k, Vector3(0.9, 0, 1.2), 0.72, Color(0.70, 0.69, 0.66), 0.7)
	k.blob(Vector3(-1.9, 0.12, 1.5), Vector3(1.7, 0.9, 1.4), Color(0.60, 0.59, 0.57), Kit.Stuff.CLAY, 0.10, 5, 11)
	k.beam(Vector3(-1.5, 0.35, 1.9), Vector3(-0.8, 1.5, 2.0), 0.035, Kit.HONEY, 6)
	k.box(Vector3(-1.62, 0.22, 1.88), Vector3(0.26, 0.34, 0.05), Kit.IRON, Kit.Stuff.IRON, Basis(Z, -0.55))
	C.woodpile(k, Vector3(1.6, 0, 2.5), 5, 3, 0.8)
	k.mark("work", Vector3(-0.3, 0, 1.6))


## Long lengths of cloth on a high frame, one colour after the other.
static func lengths(k: Kit, at: Vector3, n: int, h: float, angle := 0.0) -> void:
	k.inside(C.turned(at, angle), func() -> void:
		var w := n * 0.74
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * (w * 0.5 + 0.15), -0.2, 0), Vector3(s * (w * 0.5 + 0.15), h + 0.25, 0), 0.08, k.tint(Kit.DARK), 7)
			k.beam(Vector3(s * (w * 0.5 + 0.15), h - 0.6, 0), Vector3(s * (w * 0.5 - 0.35), h, 0), 0.05, Kit.DARK, 5)
		k.beam(Vector3(-w * 0.5 - 0.5, h, 0), Vector3(w * 0.5 + 0.5, h, 0), 0.07, k.tint(Kit.DARK), 7)
		for i in n:
			var c: Color = [WOAD, MADDER, CREAM, WOAD * 1.6, MADDER][i % 5]
			var x0 := -w * 0.5 + i * 0.74 + 0.05
			var drop := h - 0.45 - k.rng.randf_range(0.0, 0.3)
			for back: float in [1.0, -1.0]:
				var a := Vector3(x0 if back > 0.0 else x0 + 0.62, h + 0.08, back * 0.05)
				var b := Vector3(x0 + 0.62 if back > 0.0 else x0, h + 0.08, back * 0.05)
				var m := Vector3(0, -drop * 0.55, 0.12)
				var e := Vector3(0, -drop, 0.02)
				k.quad(a, b, b + m, a + m, k.tint(c, 0.04), Kit.Stuff.CLOTH, [Z * back, Z * back, Z * back, Z * back])
				k.quad(a + m, b + m, b + e, a + e, k.tint(c, 0.04), Kit.Stuff.CLOTH, [Z * back, Z * back, Z * back, Z * back]))


static func dyer(k: Kit, _v: int) -> void:
	V.small_hut(k, Vector3(-2.0, 0, -1.0), {"w": 3.2, "d": 2.8, "ridge": 5.4, "paint": BLUE, "second": RED, "head": "crane", "medal": 1, "smokes": 0.4, "window": -0.95, "door": 0.7, "strip": 1})
	lengths(k, Vector3(1.75, 0, -1.7), 5, 3.3)
	lengths(k, Vector3(2.1, 0, -0.2), 4, 2.7)
	for i in 3:       # the vats
		var at := Vector3(-1.5 + i * 1.15, 0, 1.5 + (i % 2) * 0.3)
		C.barrel(k, at, 0.46, 0.72, true)
		k.lathe(at + Y * 0.60, [Vector2(0.36, 0), Vector2(0, 0.01)], [WOAD, MADDER, Color(0.72, 0.52, 0.16)][i], Kit.Stuff.CLAY, 12)
		k.beam(at + Vector3(0.1, 0.4, 0), at + Vector3(0.35, 1.35, 0.1), 0.03, Kit.HONEY, 5)
	C.basket(k, Vector3(2.7, 0, 1.6), 0.28, 0.34, Color(0.30, 0.40, 0.26), Kit.Stuff.MOSS)
	C.basket(k, Vector3(3.3, 0, 1.3), 0.28, 0.34, Color(0.56, 0.20, 0.12), Kit.Stuff.WICKER)
	k.mark("work", Vector3(0.4, 0, 2.2))


static func soapmaker(k: Kit, _v: int) -> void:
	V.small_hut(k, Vector3(-0.9, 0, -1.1), {"w": 3.0, "d": 2.6, "ridge": 5.2, "paint": GOLD, "second": BLUE, "head": "horse", "medal": 0, "smokes": 0.35, "window": -0.9, "door": 0.65, "strip": 3})
	kettle(k, Vector3(0.6, 0, 1.5), 0.62, Color(0.86, 0.82, 0.68), 0.5)
	k.beam(Vector3(0.75, 0.8, 1.5), Vector3(1.25, 1.9, 1.7), 0.035, Kit.HONEY, 6)
	for y in 3:       # the pieces harden on boards
		k.box(Vector3(2.15, 0.35 + y * 0.5, -0.5), Vector3(0.62, 0.05, 2.1), k.tint(Kit.HONEY), Kit.Stuff.BOARDS)
		for i in 7:
			for j in 2:
				k.box(Vector3(2.02 + j * 0.27, 0.44 + y * 0.5, -1.35 + i * 0.28), Vector3(0.20, 0.13, 0.20), k.tint(Color(0.90, 0.85, 0.70) if (i + y) % 3 else Color(0.70, 0.72, 0.52), 0.05), Kit.Stuff.CLAY)
	for q: Array in [[1.88, -1.5], [2.42, -1.5], [1.88, 0.5], [2.42, 0.5]]:
		k.beam(Vector3(q[0], 0, q[1]), Vector3(q[0], 1.6, q[1]), 0.045, Kit.DARK, 6)
	C.lean_to(k, Vector3(2.65, 1.65, 0.75), Vector3(2.65, 1.65, -1.75), Vector3(-1.0, 0.35, 0))
	C.barrel(k, Vector3(-1.3, 0, 1.5), 0.32, 0.8, true)
	C.barrel(k, Vector3(-2.0, 0, 1.7), 0.28, 0.7)
	k.mark("work", Vector3(-0.4, 0, 1.9))


## The sign over the door: a key as long as an arm.
static func key(k: Kit, at: Vector3, size: float, color := GOLD) -> void:
	k.inside(Transform3D(Basis.from_scale(Vector3.ONE * size), at), func() -> void:
		for i in 14:
			var a := TAU * i / 14.0
			var b := TAU * (i + 1) / 14.0
			k.beam(Vector3(cos(a) * 0.24, 0.74 + sin(a) * 0.24, 0), Vector3(cos(b) * 0.24, 0.74 + sin(b) * 0.24, 0), 0.055, color, 6, Kit.Stuff.IRON, -1.0, false)
		k.beam(Vector3(0, 0.52, 0), Vector3(0, -0.42, 0), 0.052, color, 8, Kit.Stuff.IRON)
		for y: Array in [[-0.36, 0.30], [-0.18, 0.22], [-0.27, 0.13]]:
			k.box(Vector3(y[1] * 0.5, y[0], 0), Vector3(y[1], 0.075, 0.06), color, Kit.Stuff.IRON))


static func lock(k: Kit, at: Vector3, size: float) -> void:
	k.inside(Transform3D(Basis.from_scale(Vector3.ONE * size), at), func() -> void:
		k.box(Vector3(0, 0.17, 0), Vector3(0.40, 0.34, 0.14), Kit.IRON * 1.5, Kit.Stuff.IRON)
		k.box(Vector3(0, 0.17, 0.075), Vector3(0.12, 0.18, 0.02), GOLD, Kit.Stuff.IRON)
		for i in 6:
			var a := PI * i / 6.0
			var b := PI * (i + 1) / 6.0
			k.beam(Vector3(cos(a) * 0.14, 0.34 + sin(a) * 0.20, 0), Vector3(cos(b) * 0.14, 0.34 + sin(b) * 0.20, 0), 0.032, Kit.IRON * 1.7, 6, Kit.Stuff.IRON, -1.0, false))


static func locksmith(k: Kit, _v: int) -> void:
	V.small_hut(k, Vector3(-0.8, 0, -1.0), {"w": 3.2, "d": 2.8, "h": 2.1, "ridge": 5.6, "paint": RED, "second": BLUE, "head": "horse", "medal": 3, "window": -1.0, "door": 0.65, "strip": 0})
	k.box(Vector3(-1.75, 3.6, -1.9), Vector3(0.8, 4.0, 0.75), Kit.STONE, Kit.Stuff.WALL)
	k.mark("smoke", Vector3(-1.75, 5.8, -1.9), [0.5])
	k.mark("glow", Vector3(0.2, 1.5, 1.9), [7.0, 1.6])
	k.beam(Vector3(0.95, 2.75, 0.5), Vector3(1.0, 2.85, 1.5), 0.05, Kit.IRON, 6, Kit.Stuff.IRON)
	k.inside(C.turned(Vector3(1.0, 1.75, 1.35), 0.35), func() -> void: key(k, Vector3.ZERO, 0.85))
	V.anvil(k, Vector3(-1.3, 0, 1.7))
	C.table(k, Vector3(1.6, 0, 0.7), 1.7, 0.7, 0.78, -0.15)
	for i in 4:
		lock(k, Vector3(1.05 + i * 0.38, 0.80, 0.72 - i * 0.05), 0.72)
	for x: float in [0.1, 2.5]:       # wire is drawn from post to post
		k.beam(Vector3(x, -0.2, 2.3), Vector3(x, 1.25, 2.3), 0.10, k.tint(Kit.DARK), 7)
	for i in 5:
		k.beam(Vector3(0.1, 0.45 + i * 0.17, 2.3), Vector3(2.5, 0.45 + i * 0.17, 2.3), 0.012, Color(0.80, 0.72, 0.52), 4, Kit.Stuff.IRON, -1.0, false)
	k.mark("work", Vector3(-0.6, 0, 2.2))


## A ram on wheels under a roof of hides: ropes hold the trunk, the head is iron. Rolls towards -z.
static func ram(k: Kit, _v: int) -> void:
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.85, 0.62, 2.1), Vector3(s * 0.85, 0.62, -2.1), 0.12, k.tint(Kit.LOGWOOD), 7)
		for z: float in [-1.5, 1.5]:
			V.wheel(k, Vector3(s * 1.08, 0.55, z), 0.52)
			k.beam(Vector3(s * 0.85, 0.62, z), Vector3(s * 0.30, 2.55, z), 0.09, k.tint(Kit.LOGWOOD), 6)
			k.beam(Vector3(0, 2.2, z), Vector3(s * 0.04, 1.35, z), 0.025, ROPE, 4, Kit.Stuff.WICKER, -1.0, false)
	for z: float in [-1.5, 1.5]:
		k.beam(Vector3(-1.0, 0.62, z), Vector3(1.0, 0.62, z), 0.10, k.tint(Kit.DARK), 6)
	k.beam(Vector3(0, 2.5, -2.0), Vector3(0, 2.5, 2.0), 0.10, k.tint(Kit.DARK), 7)
	var line := C.saddle(k, 1.35, 1.75, 2.85, -2.3, 2.3, Color(0.46, 0.33, 0.23), Kit.Stuff.FUR, 0.0)
	k.inside(C.turned(Vector3.ZERO, PI), func() -> void: C.trim(k, line, 2.32, RED, 1, 0.22))
	k.beam(Vector3(0, 1.25, 2.6), Vector3(0, 1.25, -3.1), 0.27, k.tint(Kit.OLD), 11, Kit.Stuff.BARK)
	k.lathe(Vector3(0, 1.25, -3.0), [Vector2(0, 0)], Kit.IRON, Kit.Stuff.IRON)
	k.beam(Vector3(0, 1.25, -2.7), Vector3(0, 1.25, -3.35), 0.31, Kit.IRON * 1.2, 11, Kit.Stuff.IRON)
	k.beam(Vector3(0, 1.25, -3.3), Vector3(0, 1.20, -3.75), 0.28, Kit.IRON * 1.3, 9, Kit.Stuff.IRON, 0.14)
	for s: float in [-1.0, 1.0]:       # and it has horns
		var before := Vector3(s * 0.24, 1.42, -3.2)
		for i in 7:
			var a := 0.4 + i * 0.72
			var next := Vector3(s * (0.38 + i * 0.03), 1.32 + cos(a) * (0.27 - i * 0.018), -3.15 + sin(a) * (0.27 - i * 0.018))
			k.beam(before, next, 0.075 - i * 0.008, Kit.IRON * 1.5, 6, Kit.Stuff.IRON, 0.067 - i * 0.008, false)
			before = next


## Tents of cloth, as an army carries them along: one with a ridge, one round with a pole.
static func wartent(k: Kit, v: int) -> void:
	var cloth := Color(0.80, 0.72, 0.58)
	if v == 0:
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(-0.35, 0, s * 2.0), Vector3(0.06, 2.75, s * 1.9), 0.06, k.tint(Kit.LOGWOOD), 6)
			k.beam(Vector3(0.35, 0, s * 2.0), Vector3(-0.06, 2.75, s * 1.9), 0.06, k.tint(Kit.LOGWOOD), 6)
			for z: float in [-1.6, 0.0, 1.6]:
				k.beam(Vector3(s * 1.45, 0.55, z), Vector3(s * 2.4, 0.0, z), 0.018, ROPE, 4, Kit.Stuff.WICKER, -1.0, false)
				k.stake(Vector3(s * 2.4, -0.1, z), 0.35, 0.04, Kit.OLD, 5)
		k.beam(Vector3(0, 2.52, -2.1), Vector3(0, 2.52, 2.1), 0.05, k.tint(Kit.DARK), 6)
		var line := C.saddle(k, 1.65, 0.25, 2.55, -1.9, 1.9, cloth, Kit.Stuff.CLOTH, 0.25)
		for turn: float in [0.0, PI]:
			k.inside(C.turned(Vector3.ZERO, turn), func() -> void: C.trim(k, line, 1.92, RED, 1, 0.18))
		k.quad(Vector3(0, 2.4, -1.8), Vector3(-1.5, 0.1, -1.8), Vector3(1.5, 0.1, -1.8), Vector3(0, 2.4, -1.8), cloth * 0.8, Kit.Stuff.CLOTH, [-Z, -Z, -Z, -Z])
	else:
		C.tent(k, 10, 2.5, 1.25, 3.9, cloth, Kit.Stuff.CLOTH)
		k.lathe(Vector3.ZERO, [Vector2(2.35, 0.0), Vector2(2.30, 1.35)], cloth * 0.92, Kit.Stuff.CLOTH, 10)
		k.beam(Vector3(0, 3.6, 0), Vector3(0, 5.2, 0), 0.05, k.tint(Kit.DARK), 6)
		k.carve(PackedVector2Array([Vector2(0, 5.1), Vector2(0, 4.5), Vector2(1.3, 4.65), Vector2(0.9, 4.8), Vector2(1.3, 4.95)]), 0.02, RED, 0.0, Kit.Stuff.CLOTH, true)
		k.box(Vector3(0, 0.75, 2.27), Vector3(0.95, 1.5, 0.05), Color(0.10, 0.08, 0.06), Kit.Stuff.CLOTH)


static func ramyard(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.3, 0, -1.6)), func() -> void:
		V.shed(k, 8.0, 3.6, 2.9, 4.3, {"paint": RED, "second": GOLD, "strip": 1, "posts": 4}))
	k.inside(C.turned(Vector3(-0.6, 0, -0.5), -PI / 2 + 0.06), func() -> void: ram(k, 0))
	for r in 2:
		for i in 3 - r:
			k.beam(Vector3(-4.2, 0.26 + r * 0.44, 2.2 + (i + r * 0.5) * 0.54), Vector3(-0.4, 0.26 + r * 0.44, 2.2 + (i + r * 0.5) * 0.54), 0.25, k.tint(Color(0.62, 0.55, 0.50), 0.14), 9, Kit.Stuff.BARK)
	V.anvil(k, Vector3(1.6, 0, 2.5))
	for i in 3:
		k.lathe(Vector3(3.4 + (i % 2) * 0.5, i / 2 * 0.2, 2.0 + i * 0.45), [Vector2(0.14, 0.0), Vector2(0.34, 0.0), Vector2(0.38, 0.09), Vector2(0.34, 0.18), Vector2(0.14, 0.18)], ROPE, Kit.Stuff.WICKER, 14)
	k.lathe(Vector3(2.8, 0.3, 2.9), [Vector2(0, 0), Vector2(0.28, 0.02), Vector2(0.30, 0.55), Vector2(0.22, 0.62), Vector2(0, 0.62)], Kit.IRON * 1.3, Kit.Stuff.IRON, 11)
	k.mark("work", Vector3(0.8, 0, 1.7))


# --- trade and court -----------------------------------------------------------------

## A quay as wide as two ships are long, a storehouse with a hoist and a crane with a wheel to walk in.
static func harbour(k: Kit, _v: int) -> void:
	C.deck(k, 11.4, -6.7, 6.4)
	for z: float in [-6.1, -3.9, -1.7, 0.5, 2.7, 4.9]:
		for x: float in [-2.0, 2.0]:
			k.beam(Vector3(x, -4.0, z), Vector3(x, -0.1, z), 0.16, k.tint(Kit.OLD), 7)
	k.inside(C.turned(Vector3(-2.9, 0, 2.5)), func() -> void:
		storeys(k, 4.8, 5.8, 2, 9.6, {"paint": RED, "second": BLUE, "base": 0.10, "each": 2.6, "plinth": false, "head": "crane", "size": 1.2, "strip": 0, "belt": 0, "comb": true, "over": 1.5, "blind": [0]})
		painted(k, 2.4, 5.5, 8.7, 2.9, RED, GOLD, 1)
		C.door(k, Vector3(0, 0.10, 3.07), BLUE, 1.7, 2.0, RED)
		C.door(k, Vector3(0, 2.9, 3.07), GOLD, 1.2, 1.6, RED)
		for s: float in [-1.0, 1.0]:
			C.window(k, Vector3(s * 1.55, 1.5, 3.07), BLUE, 0.45, 0.6, false)
			C.window(k, Vector3(s * 1.55, 4.0, 3.07), BLUE, 0.45, 0.6, false)
		k.beam(Vector3(0, 7.2, 2.6), Vector3(0, 7.2, 4.9), 0.12, k.tint(Kit.DARK), 7)
		k.beam(Vector3(0, 7.1, 4.7), Vector3(0, 3.6, 4.7), 0.02, ROPE, 4, Kit.Stuff.WICKER, -1.0, false)
		C.sack(k, Vector3(0, 2.9, 4.7), 0.62)
		k.mark("glow", Vector3(0, 2.4, 5.4), [10.0, 1.7]))
	k.inside(C.turned(Vector3(3.3, 0, -3.4)), func() -> void:       # the crane
		for q: Array in [[-1.0, -1.0], [1.0, -1.0], [-1.0, 1.0], [1.0, 1.0]]:
			k.beam(Vector3(q[0] * 1.05, 0, q[1] * 1.05), Vector3(q[0] * 0.55, 4.6, q[1] * 0.55), 0.14, k.tint(Kit.LOGWOOD), 8)
			k.beam(Vector3(q[0] * 1.0, 0.5, q[1] * 1.0), Vector3(-q[0] * 0.75, 2.8, q[1] * 0.75), 0.07, k.tint(Kit.DARK), 6)
		k.box(Vector3(0, 4.65, 0), Vector3(1.6, 0.16, 1.6), Kit.OLD, Kit.Stuff.BOARDS)
		k.beam(Vector3(0, 4.6, 0), Vector3(0, 6.6, 0), 0.17, k.tint(Kit.LOGWOOD), 8)
		k.inside(C.turned(Vector3.ZERO, 0.35), func() -> void:
			k.beam(Vector3(0, 5.3, 1.8), Vector3(0, 7.6, -5.0), 0.15, k.tint(Kit.LOGWOOD), 8)
			k.beam(Vector3(0, 4.9, 0.0), Vector3(0, 6.7, -2.6), 0.10, k.tint(Kit.LOGWOOD), 7)
			k.beam(Vector3(0, 7.5, -4.9), Vector3(0, 3.0, -4.9), 0.025, ROPE, 4, Kit.Stuff.WICKER, -1.0, false)
			V.crate(k, Vector3(0, 1.9, -4.9), 0.95, 0.3)
			for z: float in [-0.35, 0.35]:
				V.wheel(k, Vector3(z, 2.35, 0.2), 1.35))
		k.inside(C.turned(Vector3(0, 0, 0), PI / 2), func() -> void: C.saddle(k, 1.4, 6.4, 7.5, -1.1, 1.1)))
	for s: float in [-1.0, 1.0]:       # carved heads to tie up ships to
		C.post(k, Vector3(s * 5.4, 0, -6.4), 2.8, RED, 0.18)
		k.inside(C.turned(Vector3(s * 5.4, 2.8, -6.4), 0.4 * s), func() -> void: C._head(k, Vector3.ZERO, "crane" if s < 0.0 else "cock", 1.4, BLUE if s < 0.0 else GOLD, s))
	k.mark("fire", Vector3(-5.2, 1.35, -3.6), [0.45, 11.0, 2.0])
	k.lathe(Vector3(-5.2, 0, -3.6), [Vector2(0.09, 0), Vector2(0.07, 1.0), Vector2(0.36, 1.25), Vector2(0.30, 1.25), Vector2(0, 1.14)], Kit.IRON, Kit.Stuff.IRON, 10)
	k.inside(C.turned(Vector3(3.1, 0, 4.3)), func() -> void: V.shed(k, 4.4, 2.6, 2.2, 3.2, {"paint": BLUE, "strip": 0, "posts": 3}))
	for i in 4:
		C.barrel(k, Vector3(1.6 + i * 0.68, 0, 3.7 + (i % 2) * 0.5), 0.31, 0.82)
	for i in 5:
		V.crate(k, Vector3(-4.6 + (i % 3) * 0.92, i / 3 * 0.75, -1.6 + (i % 2) * 0.12), 0.75, 0.1 * i)
	for i in 4:
		C.sack(k, Vector3(0.6 + (i % 2) * 0.6, 0, 0.6 + (i / 2) * 0.6), 0.6)
	k.box(Vector3(4.4, 0.2, 0.6), Vector3(1.5, 0.36, 0.55), Color(0.46, 0.14, 0.11), Kit.Stuff.WOVEN)
	k.box(Vector3(4.4, 0.52, 0.6), Vector3(1.4, 0.30, 0.5), Color(0.20, 0.30, 0.44), Kit.Stuff.WOVEN)
	V.boat(k, Vector3(-4.6, -0.62, -7.4), 4.4, 1.2, PI / 2 + 0.1)
	k.mark("work", Vector3(0.4, 0, -2.6))


## Whoever goes by pays: a house with a look-out and a pole across the road.
static func tollhouse(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-1.75, 0, -0.9)), func() -> void:
		storeys(k, 3.5, 4.4, 2, 9.0, {"paint": RED, "second": GOLD, "base": 0.6, "each": 2.4, "head": "owl", "size": 0.95, "strip": 3, "belt": 3, "walks": [1], "hang": 0.75})
		painted(k, 1.75, 5.5, 8.1, 2.2, RED, GOLD, 0)
		C.door(k, Vector3(0, 0.6, 2.37), GOLD, 0.95, 1.75, RED)
		C.steps(k, Vector3(0, 0, 2.42), 1.3, 0.6)
		C.chimney(k, Vector3(0, 8.5, -0.9), 0.85, RED)
		k.mark("smoke", Vector3(0, 10.1, -0.9), [0.4])
		k.mark("glow", Vector3(0, 2.2, 4.2), [8.0, 1.6]))
	k.inside(C.turned(Vector3(0.6, 0, 2.5)), func() -> void:       # the pole, striped so that nobody can say they had not seen it
		for s: float in [-0.22, 0.22]:
			k.beam(Vector3(0, -0.3, s), Vector3(0, 1.45, s), 0.12, k.tint(Kit.DARK), 7)
		var a := Vector3(-0.75, 1.0, 0)
		var b := Vector3(3.2, 1.9, 0)
		for i in 7:
			k.beam(a.lerp(b, i / 7.0), a.lerp(b, (i + 1) / 7.0), 0.085, RED if i % 2 else CREAM, 8, Kit.Stuff.PAINT, -1.0, false)
		k.blob(a - Y * 0.35, Vector3(0.62, 0.62, 0.52), Kit.STONE, Kit.Stuff.ROCK, 0.1, 5, 8))
	V.awning(k, Vector3(2.0, 0, -1.2), 2.6, 1.9, 2.0, RED, CREAM)
	C.table(k, Vector3(2.0, 0, -1.1), 1.9, 0.8)
	scales(k, Vector3(1.7, 0.78, -1.1), 0.62)
	V.crate(k, Vector3(2.75, 0.78, -1.1), 0.34)
	V.crate(k, Vector3(3.2, 0, 0.3), 0.7, 0.2)
	C.barrel(k, Vector3(3.3, 0, -0.6), 0.3, 0.8)
	k.mark("work", Vector3(2.0, 0, 0.4))


static func scales(k: Kit, at: Vector3, h: float) -> void:
	k.lathe(at, [Vector2(0.14, 0), Vector2(0.03, 0.05), Vector2(0.025, h), Vector2(0, h + 0.05)], GOLD, Kit.Stuff.IRON, 9)
	k.beam(at + Vector3(-0.34, h - 0.06, 0), at + Vector3(0.34, h, 0), 0.018, GOLD, 5, Kit.Stuff.IRON)
	for s: float in [-1.0, 1.0]:
		var hook := at + Vector3(s * 0.33, h - 0.03 + s * 0.03, 0)
		for q: float in [-1.0, 1.0]:
			k.beam(hook, hook + Vector3(q * 0.11, -0.32, 0), 0.006, GOLD, 3, Kit.Stuff.IRON, -1.0, false)
		k.lathe(hook - Y * 0.36, [Vector2(0, 0), Vector2(0.10, 0.015), Vector2(0.13, 0.05)], GOLD, Kit.Stuff.IRON, 10)


## The finest hand in the land writes here. A seal as large as a shield hangs beside the door.
static func chancery(k: Kit, _v: int) -> void:
	k.inside(C.turned(Vector3(-0.55, 0, -1.1)), func() -> void:
		storeys(k, 4.8, 4.6, 2, 10.0, {"paint": BLUE, "second": GOLD, "base": 0.9, "each": 2.5, "head": "crane", "size": 1.1, "strip": 2, "belt": 2, "comb": true, "wide": 0.38})
		painted(k, 2.4, 6.2, 9.1, 2.3, BLUE, GOLD, 1)
		side_dormers(k, 4.8, 5.9, 10.0, [-0.4], BLUE, GOLD)
		C.door(k, Vector3(0, 0.9, 2.47), GOLD, 1.05, 1.9, BLUE)
		C.porch(k, Vector3(0, 0, 2.47), 2.3, 1.6, 0.9, BLUE, GOLD, 0, 2.1)
		C.chimney(k, Vector3(0, 9.5, -0.9), 0.85, BLUE)
		k.mark("smoke", Vector3(0, 11.2, -0.9), [0.4])
		k.mark("glow", Vector3(0, 2.5, 4.9), [8.5, 1.7]))
	k.inside(C.turned(Vector3(2.55, 0, 0.75)), func() -> void: F.roundel(k, 1.05, 5.4, 7.2, 12.2, GOLD, BLUE))
	k.inside(C.turned(Vector3(-3.0, 0, 2.7), 0.25), func() -> void:       # the seal
		C.post(k, Vector3(-0.75, 0, 0), 2.7, BLUE, 0.10)
		k.beam(Vector3(-0.95, 2.55, 0), Vector3(0.45, 2.55, 0), 0.06, Kit.DARK, 6)
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 0.2, 2.5, 0), Vector3(s * 0.2, 1.95, 0), 0.018, MADDER, 4, Kit.Stuff.CLOTH, -1.0, false)
		k.beam(Vector3(0, 1.5, -0.05), Vector3(0, 1.5, 0.05), 0.56, MADDER, 18, Kit.Stuff.CLAY)
		C.disc(k, Vector3(0, 1.5, 0.04), 0.47, MADDER * 1.25, 1, 0.05))
	C.bench(k, Vector3(1.9, 0, 2.9), 1.5)
	k.mark("work", Vector3(0.4, 0, 3.4))
