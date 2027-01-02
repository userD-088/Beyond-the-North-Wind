class_name NorthPlans extends RefCounted
## Plans of what stands in the far north, and of the small things the land gives back.

const C := preload("res://src/world/carpenter.gd")
const G := preload("res://src/world/great_plans.gd")
const RED := Kit.OXBLOOD
const BLUE := Kit.TURQUOISE
const GOLD := Kit.GOLD
const PALE := Color(0.84, 0.87, 0.90)       # stone no moss has ever grown on
const ICE := Color(0.5, 0.8, 0.9, 0.4)      # blocks of it; icicles are white
const ROPE := Color(0.62, 0.50, 0.33)
const IVORY := Color(0.98, 0.90, 0.74)
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

static var PLANS := {"sungate": sungate, "bluegate": bluegate, "stairhill": stairhill, "supplysled": supplysled, "tusk": tusk, "skyiron": skyiron, "waymark": waymark, "gatewing": gatewing, "supplies": supplies, "swan": swan, "runestone": runestone, "stonebird": stonebird, "birdslab": birdslab, "windstones": windstones, "windpole": windpole}


## Four walls that lean in a little, as large as half at the foot and as half - lean above.
static func _block(k: Kit, half: Vector2, lean: float, y0: float, y1: float, color: Color, stuff := Kit.Stuff.WALL) -> void:
	k._part += 1
	var top := half - Vector2(lean, lean)
	for f: Array in [[-1, 1, 1, 1], [1, 1, 1, -1], [1, -1, -1, -1], [-1, -1, -1, 1]]:
		k.quad(Vector3(top.x * f[0], y1, top.y * f[1]), Vector3(top.x * f[2], y1, top.y * f[3]), Vector3(half.x * f[2], y0, half.y * f[3]), Vector3(half.x * f[0], y0, half.y * f[1]), color, stuff)
	k.quad(Vector3(-top.x, y1, -top.y), Vector3(top.x, y1, -top.y), Vector3(top.x, y1, top.y), Vector3(-top.x, y1, top.y), color, stuff)


## A hill of pale stone and ice in six steps with a carved bird on every corner, a long ramp up its front and a small house on top.
static func stairhill(k: Kit, _v: int) -> void:
	const STEPS := 6
	const RISE := 3.3
	k.crook = 0.0
	for i in STEPS:
		var half := 21.0 - i * 2.9
		var y := i * RISE
		_block(k, Vector2(half, half), 0.55, y - (2.0 if i == 0 else 0.0), y + RISE - 0.9, k.tint(PALE, 0.04))
		_block(k, Vector2(half - 0.40, half - 0.40), 0.10, y + RISE - 0.9, y + RISE, ICE, Kit.Stuff.ICE)
		var edge := half - 0.5
		for turn in 4:
			k.inside(C.turned(Vector3.ZERO, turn * PI / 2), func() -> void:
				k.snow(Vector3(-edge, y + RISE, edge), Vector3(edge, y + RISE, edge), Vector3(edge - 2.5, y + RISE + 0.02, edge - 2.5), Vector3(-edge + 2.5, y + RISE + 0.02, edge - 2.5), 0.30)
				k.icicles(Vector3(-edge, y + RISE - 0.85, edge + 0.12), Vector3(edge, y + RISE - 0.85, edge + 0.12))
				k.inside(Transform3D(Basis(Y, -PI / 4), Vector3(edge - 0.5, y + RISE, edge - 0.5)), func() -> void:
					k.beam(Y * -0.2, Y * 0.7, 0.16, Kit.OLD, 7)
					C._head(k, Y * 0.7, ["owl", "crane", "cock"][i % 3], 1.9 - i * 0.12, [BLUE, GOLD, RED][(i + turn) % 3], 1.0)))
	var high := STEPS * RISE
	var foot := 21.0 + 11.0
	var wide := 2.7
	var head := 21.0 - (STEPS - 1) * 2.9 - 0.6
	k._part += 1
	for s: float in [-1.0, 1.0]:       # the ramp: its cheeks, its bed, a rail with fires
		var a := Vector3(s * wide, high, head)
		var b := Vector3(s * wide, 0.0, foot)
		var c := Vector3(s * (wide + 0.5), -2.0, foot + 1.0)
		var d := Vector3(s * (wide + 0.5), -2.0, head)
		if s > 0.0:
			k.quad(b, a, d, c, k.tint(PALE, 0.04), Kit.Stuff.WALL)
		else:
			k.quad(a, b, c, d, k.tint(PALE, 0.04), Kit.Stuff.WALL)
		k.beam(a + Vector3(s * 0.05, 0.25, 0), b + Vector3(s * 0.05, 0.25, 0), 0.34, ICE, 7, Kit.Stuff.ICE)
		for i in 6:
			var p := b.lerp(a, (i + 0.5) / 6.0) + Vector3(s * 0.05, 0.4, 0)
			k.lathe(p, [Vector2(0.10, 0.0), Vector2(0.08, 0.5), Vector2(0.42, 0.78), Vector2(0.36, 0.78), Vector2(0.0, 0.66)], Kit.IRON, Kit.Stuff.IRON, 9)
			k.blob(p + Y * 0.80, Vector3(0.66, 0.30, 0.66), Color.BLACK, Kit.Stuff.EMBER, 0.15, 3, 7)
	k.quad(Vector3(-wide, high, head), Vector3(wide, high, head), Vector3(wide, 0, foot), Vector3(-wide, 0, foot), PALE, Kit.Stuff.WALL)
	k.snow(Vector3(-wide + 0.3, 0.05, foot), Vector3(wide - 0.3, 0.05, foot), Vector3(wide - 0.3, high + 0.05, head), Vector3(-wide + 0.3, high + 0.05, head), 0.10)
	k.inside(C.turned(Vector3(0, high, 0)), func() -> void:
		C.drum(k, 8, 2.9, 0.0, 3.6, Kit.LOGWOOD, 0.17)
		C.tent(k, 8, 4.3, 3.3, 10.5)
		C.finial(k, Vector3(0, 10.4, 0), "spear", 1.6, GOLD)
		G.sun(k, Vector3(0, 2.3, 3.5), 0.95))


## High as a tower, blue, and between its legs the bowl in which a whole town keeps its fire. The way through runs along z.
static func bluegate(k: Kit, _v: int) -> void:
	k.crook = 0.01
	for s: float in [-1.0, 1.0]:
		k.inside(C.turned(Vector3(s * 8.2, 0, 0)), func() -> void:
			_block(k, Vector2(4.4, 4.9), 0.35, -2.0, 2.2, PALE)
			_block(k, Vector2(4.0, 4.5), 0.15, 2.2, 3.0, ICE, Kit.Stuff.ICE)
			for n in 3:       # three rooms on top of each other, each with its own roof round it
				var half := 3.1 - n * 0.55
				var low := 3.0 + n * 5.6
				_block(k, Vector2(half, half + 0.3), 0.12, low, low + 5.4, BLUE * (1.25 - 0.08 * n), Kit.Stuff.BOARDS)
				for turn in 4:
					k.inside(C.turned(Vector3.ZERO, turn * PI / 2), func() -> void:
						var out := (half + 0.3 if turn % 2 == 0 else half) + 0.06
						var across := half if turn % 2 == 0 else half + 0.3
						for e: float in [-1.0, 1.0]:
							C.post(k, Vector3(e * across, low, out), 5.3, GOLD if n % 2 else RED, 0.20)
						k.frieze(Vector3(-across, low + 0.55, out), Vector3(across, low + 0.55, out), 0.95, Z, RED if n % 2 else BLUE, (n + turn) % 4)
						C.window(k, Vector3(0, low + 2.9, out - 0.04), GOLD, 0.95 - n * 0.1, 1.7, false, true)
						k.frieze(Vector3(-across, low + 4.75, out), Vector3(across, low + 4.75, out), 0.75, Z, GOLD, (n + turn + 2) % 4))
				C.skirt(k, half * 2.0 + 2.6, half * 2.0 + 3.2, low + 5.1, half * 2.0 - 0.9, half * 2.0 - 0.3, low + 6.9, Kit.SHINGLE, Kit.Stuff.SCALE)
			C.tent(k, 8, 2.9, 19.8, 29.0, Kit.SHINGLE, Kit.Stuff.SCALE)
			C._head(k, Vector3(0, 28.9, 0), "cock", 2.0, GOLD, s)
			for z: float in [-1.0, 1.0]:
				k.inside(C.turned(Vector3(-s * 3.0, 2.2, z * 5.6), 0.0 if z > 0.0 else PI), func() -> void:
					C.idol(k, Vector3(0, -2.2, 0), 6.4, 0.55, BLUE if z > 0.0 else RED, "owl" if s > 0.0 else "god"))
				G.flag(k, Vector3(s * 0.4, 13.2, z * 3.9), 1.5, 5.6, RED if s > 0.0 else GOLD, GOLD if s > 0.0 else RED))
	# what joins them: a bridge with carvings, its roof, and under it the face of the sun
	k.box(Vector3(0, 14.3, 0), Vector3(11.6, 1.0, 3.8), k.tint(Kit.DARK))
	for turn: float in [0.0, PI]:
		k.inside(C.turned(Vector3.ZERO, turn), func() -> void:
			k.frieze(Vector3(-5.6, 15.6, 1.9), Vector3(5.6, 15.6, 1.9), 1.5, Z, BLUE, 2)
			k.frieze(Vector3(-5.6, 14.3, 2.0), Vector3(5.6, 14.3, 2.0), 0.9, Z, RED, 3)
			k.box(Vector3(0, 14.78, 2.75), Vector3(9.6, 0.16, 1.5), Kit.OLD, Kit.Stuff.BOARDS)       # from here they see who comes
			C.railing(k, Vector3(-4.8, 14.86, 3.45), Vector3(4.8, 14.86, 3.45), GOLD, 0.95)
			G.sun(k, Vector3(0, 11.5, 0.35), 1.6)
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(s * 5.4, 9.0, 1.2), Vector3(s * 2.2, 13.9, 1.2), 0.24, k.tint(Kit.DARK), 8)
				k.beam(Vector3(s * 1.1, 12.7, 0.3), Vector3(s * 1.1, 14.0, 0.3), 0.10, Kit.IRON, 6, Kit.Stuff.IRON))
	k.inside(C.turned(Vector3(0, 16.3, 0), PI / 2), func() -> void:
		C.saddle(k, 3.1, 0.0, 5.0, -5.8, 5.8, Kit.SHINGLE, Kit.Stuff.SCALE)
		C.comb(k, 5.1, -5.0, 5.0, GOLD, 0.6))
	k.lathe(Vector3.ZERO, [Vector2(3.2, -0.6), Vector2(3.1, 0.45), Vector2(2.5, 0.5), Vector2(2.4, 0.95), Vector2(1.7, 1.0), Vector2(0.0, 1.0)], PALE, Kit.Stuff.WALL, 16)
	k.lathe(Vector3(0, 1.0, 0), [Vector2(0.55, 0.0), Vector2(0.50, 0.4), Vector2(1.45, 0.75), Vector2(1.95, 1.35), Vector2(2.05, 1.40), Vector2(1.80, 1.28), Vector2(1.0, 0.95), Vector2(0.0, 0.90)], Kit.IRON * 1.4, Kit.Stuff.IRON, 20)
	k.blob(Vector3(0, 2.05, 0), Vector3(2.9, 0.55, 2.9), Color.BLACK, Kit.Stuff.EMBER, 0.12, 4, 12)


## The same made small: one blue gate for one street. The way through runs along z.
static func sungate(k: Kit, _v: int) -> void:
	C.plinth(k, 7.0, 2.6, 0.22, PALE * 0.9)
	k.body = {"at": k.at, "w": 7.0, "d": 2.6, "h": 4.6, "ridge": 7.4, "base": 0.22, "paint": BLUE, "second": GOLD, "logs": Kit.LOGWOOD}
	for s: float in [-1.0, 1.0]:
		k.inside(C.turned(Vector3(s * 2.7, 0, 0)), func() -> void:
			_block(k, Vector2(0.78, 0.98), 0.08, -0.6, 0.9, PALE)
			_block(k, Vector2(0.56, 0.74), 0.05, 0.9, 4.6, BLUE * 1.15, Kit.Stuff.BOARDS)
			for turn: float in [0.0, PI]:
				k.inside(C.turned(Vector3.ZERO, turn), func() -> void:
					k.plate(Vector3(0, 2.0, 0.78), X * 0.86, Y * 1.7, RED, Kit.Stuff.FRIEZE, Rect2(0.125, 0.254, 0.125, 0.242))
					C.disc(k, Vector3(0, 3.5, 0.72), 0.42, GOLD, 1 if s > 0.0 else 2, 0.10)
					for e: float in [-1.0, 1.0]:
						C.post(k, Vector3(e * 0.56, 0.9, 0.72), 3.7, GOLD, 0.085)))
		k.beam(Vector3(s * 2.2, 3.4, 0), Vector3(s * 1.1, 4.5, 0), 0.12, k.tint(Kit.DARK), 7)
		k.lathe(Vector3(s * 1.35, 0.2, 1.15), [Vector2(0.20, 0.0), Vector2(0.10, 0.12), Vector2(0.08, 0.80), Vector2(0.36, 1.02), Vector2(0.31, 1.02), Vector2(0.0, 0.90)], Kit.IRON, Kit.Stuff.IRON, 10)
		k.mark("fire", Vector3(s * 1.35, 1.14, 1.15), [0.42, 8.5, 1.7])
	k.box(Vector3(0, 4.72, 0), Vector3(7.0, 0.34, 1.5), k.tint(Kit.DARK))
	for turn: float in [0.0, PI]:
		k.inside(C.turned(Vector3.ZERO, turn), func() -> void:
			k.frieze(Vector3(-3.4, 5.12, 0.66), Vector3(3.4, 5.12, 0.66), 0.62, Z, BLUE, 2)
			G.sun(k, Vector3(0, 3.42, 0.08), 0.62))
	k.beam(Vector3(0, 4.1, 0), Vector3(0, 4.7, 0), 0.05, Kit.IRON, 6, Kit.Stuff.IRON)
	k.inside(C.turned(Vector3(0, 5.35, 0), PI / 2), func() -> void:
		var line := C.saddle(k, 1.55, 0.0, 2.2, -3.9, 3.9)
		for turn: float in [0.0, PI]:
			k.inside(C.turned(Vector3.ZERO, turn), func() -> void:
				C.trim(k, line, 3.95, BLUE, 3, 0.26, 0)
				C.finial(k, Vector3(0, 2.2, 3.9), "crane", 0.95, GOLD))
		C.comb(k, 2.28, -3.0, 3.0, RED, 0.36))
	for i in 5:       # the path through it
		k.blob(Vector3(k.rng.randf_range(-0.3, 0.3), 0.20, 2.5 - i * 1.25), Vector3(1.9, 0.20, 1.05), k.tint(PALE * 0.85, 0.1), Kit.Stuff.ROCK, 0.1, 3, 8)


## Runs towards -z like the other sled. 0 hay and sacks, 1 firewood under hides, 2 the embers from home in an iron pot.
static func supplysled(k: Kit, v: int) -> void:
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.75, 0.10, 2.2), Vector3(s * 0.75, 0.10, -1.9), 0.075, Kit.HONEY, 7)
		k.beam(Vector3(s * 0.75, 0.10, -1.9), Vector3(s * 0.70, 0.95, -2.9), 0.075, Kit.HONEY, 7)
		for z: float in [-1.5, 0.2, 1.9]:
			k.beam(Vector3(s * 0.75, 0.1, z), Vector3(s * 0.68, 0.55, z), 0.055, Kit.DARK, 6)
		k.box(Vector3(s * 0.92, 0.86, 0.1), Vector3(0.06, 0.44, 4.2), [BLUE, RED, GOLD][v], Kit.Stuff.PAINT)
		k.frieze(Vector3(s * 0.97, 0.86, 2.1 * s), Vector3(s * 0.97, 0.86, -2.0 * s), 0.38, X * s, [RED, GOLD, BLUE][v], v)
	k.box(Vector3(0, 0.60, 0.1), Vector3(1.9, 0.08, 4.3), Kit.OLD, Kit.Stuff.BOARDS)
	k.beam(Vector3(-0.72, 0.95, -2.9), Vector3(0.72, 0.95, -2.9), 0.06, Kit.HONEY, 6)
	match v:
		0:
			for i in 3:
				k.blob(Vector3(0, 1.12, 1.45 - i * 1.15), Vector3(1.75, 1.15, 1.25), k.tint(Kit.STRAW * 1.1), Kit.Stuff.THATCH, 0.12, 5, 9)
				k.beam(Vector3(-0.9, 1.10, 1.45 - i * 1.15), Vector3(0.9, 1.10, 1.45 - i * 1.15), 0.60, Kit.STRAW, 9, Kit.Stuff.THATCH)
			for i in 3:
				C.sack(k, Vector3(-0.55 + i * 0.55, 0.62, -1.45 + 0.1 * (i % 2)), 0.62, [Color(0.72, 0.62, 0.46), Color(0.62, 0.54, 0.44), Color(0.74, 0.60, 0.40)][i])
		1:
			for r in 3:
				for i in 5 - r:
					k.beam(Vector3((i - (4 - r) * 0.5) * 0.36, 0.84 + r * 0.31, -1.0 + k.rng.randf_range(-0.15, 0.15)), Vector3((i - (4 - r) * 0.5) * 0.36, 0.84 + r * 0.31, 1.9 + k.rng.randf_range(-0.15, 0.15)), 0.175, k.tint(Color(0.62, 0.55, 0.50), 0.14), 8, Kit.Stuff.BIRCH if (i + r) % 3 else Kit.Stuff.BARK)
			k.blob(Vector3(0, 1.45, 0.3), Vector3(1.9, 0.75, 1.5), Color(0.36, 0.25, 0.17), Kit.Stuff.FUR, 0.10, 5, 10)
			C.barrel(k, Vector3(0, 0.64, -1.55), 0.34, 0.75)
		2:
			k.blob(Vector3(0, 0.95, 1.1), Vector3(1.8, 0.95, 1.9), Color(0.40, 0.28, 0.19), Kit.Stuff.FUR, 0.10, 5, 10)
			k.lathe(Vector3(0, 0.66, -0.75), [Vector2(0.34, 0.0), Vector2(0.55, 0.22), Vector2(0.60, 0.55), Vector2(0.48, 0.78), Vector2(0.52, 0.84), Vector2(0.40, 0.80), Vector2(0.44, 0.60), Vector2(0.0, 0.55)], Kit.IRON * 1.4, Kit.Stuff.IRON, 14)
			k.blob(Vector3(0, 1.30, -0.75), Vector3(0.85, 0.30, 0.85), Color.BLACK, Kit.Stuff.EMBER, 0.12, 4, 9)
			k.mark("fire", Vector3(0, 1.36, -0.75), [0.5, 9.0, 2.0])
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(s * 0.85, 0.62, 2.15), Vector3(s * 0.85, 1.9, 2.15), 0.05, GOLD, 6)
	for z: float in [-0.35, 1.0] if v < 2 else []:       # tied down
		k.tube([Vector3(-0.95, 0.72, z), Vector3(-0.90, 1.35, z), Vector3(-0.45, 1.86, z), Vector3(0.45, 1.86, z), Vector3(0.90, 1.35, z), Vector3(0.95, 0.72, z)] as Array[Vector3], [0.03, 0.03, 0.03, 0.03, 0.03, 0.03] as Array[float], ROPE, Kit.Stuff.BRAID, 5, Color(0, 0, 0, 0), Z)


## What the thaw washes out of the bank: longer than a man, and curved like nothing that lives here now.
static func tusk(k: Kit, _v: int) -> void:
	k.crook = 0.0
	var points: Array[Vector3] = []
	var radii: Array[float] = []
	for i in 13:
		var t := i / 12.0
		var a := lerpf(-0.45, 2.55, t)
		points.append(Vector3(1.25 - cos(a) * 1.35 + 0.45 * t, sin(a) * 1.15 + 0.15, 0.55 * t * t))
		radii.append(lerpf(0.20, 0.035, pow(t, 1.4)))
	k.tube(points, radii, IVORY, Kit.Stuff.PLANK, 12, Color(0.74, 0.58, 0.38), Z)
	for i in 9:
		var a := k.rng.randf() * TAU
		k.blob(Vector3(0.2 + cos(a) * k.rng.randf_range(0.5, 1.5), 0.02, sin(a) * k.rng.randf_range(0.4, 1.1)), Vector3(0.7, 0.34, 0.6) * k.rng.randf_range(0.5, 1.2), k.tint(Color(0.34, 0.27, 0.20), 0.1), Kit.Stuff.CLAY if i % 2 else Kit.Stuff.ROCK, 0.2, 4, 8)


## A black lump with a skin like molten wax, still hot, in the hole it has made.
static func skyiron(k: Kit, _v: int) -> void:
	k.crook = 0.0
	k.lathe(Vector3.ZERO, [Vector2(3.1, -0.15), Vector2(2.5, 0.12), Vector2(1.9, 0.42), Vector2(1.5, 0.34), Vector2(0.9, 0.08), Vector2(0.0, 0.05)], Color(0.24, 0.19, 0.15), Kit.Stuff.CLAY, 18)
	for i in 16:
		var a := TAU * i / 16.0 + k.rng.randf_range(-0.15, 0.15)
		k.blob(Vector3(cos(a), 0.0, sin(a)) * k.rng.randf_range(1.7, 2.7) + Y * 0.25, Vector3(0.6, 0.4, 0.5) * k.rng.randf_range(0.5, 1.3), k.tint(Color(0.25, 0.20, 0.17), 0.15), Kit.Stuff.ROCK, 0.2, 4, 7)
	k.blob(Vector3(0, 0.36, 0), Vector3(1.28, 0.80, 0.98), Color.BLACK, Kit.Stuff.EMBER, 0.10, 6, 11)
	k.blob(Vector3(0, 0.44, 0), Vector3(1.30, 0.80, 1.00), Color(0.22, 0.20, 0.21), Kit.Stuff.IRON, 0.16, 7, 12)
	for i in 4:       # young trees it has knocked over
		var a := k.rng.randf() * TAU
		k.beam(Vector3(cos(a) * 2.0, 0.35, sin(a) * 2.0), Vector3(cos(a) * 5.2, 0.15, sin(a) * 5.2), 0.10, Color(0.20, 0.16, 0.14), 7, Kit.Stuff.BARK, 0.04)


## Somebody was here before: a pole in the snow with white feathers and a red ribbon.
static func waymark(k: Kit, _v: int) -> void:
	k.beam(Vector3(0, -0.6, 0), Vector3(0.10, 4.3, 0), 0.07, Kit.OLD, 7)
	for i in 3:
		k.inside(Transform3D(Basis(Z, [-0.9, 0.15, 1.05][i]), Vector3(0.10, 4.15, 0)), func() -> void:
			k.carve(PackedVector2Array([Vector2(0, 0), Vector2(0.10, 0.18), Vector2(0.15, 0.55), Vector2(0.10, 0.92), Vector2(0.0, 1.05), Vector2(-0.08, 0.90), Vector2(-0.10, 0.50), Vector2(-0.05, 0.16)]), 0.02, Color(1.0, 1.0, 1.0), 0.0, Kit.Stuff.CLOTH, true))
	k.carve(PackedVector2Array([Vector2(0.1, 3.9), Vector2(1.3, 3.75), Vector2(1.0, 3.62), Vector2(1.35, 3.5), Vector2(0.1, 3.55)]), 0.02, RED, 0.0, Kit.Stuff.CLOTH, true)
	k.lathe(Vector3(0.09, 3.45, 0), [Vector2(0.09, 0.0), Vector2(0.10, 0.5)], GOLD, Kit.Stuff.BRAID, 8)


## One half of the door in the blue gate. Hangs on its left side, the front looks along +z.
static func gatewing(k: Kit, _v: int) -> void:
	k.crook = 0.0
	k.box(Vector3(2.05, 4.3, 0), Vector3(4.1, 8.6, 0.30), BLUE * 0.95, Kit.Stuff.BOARDS)
	for side: float in [1.0, -1.0]:
		for y: float in [0.5, 4.3, 8.1]:
			k.box(Vector3(2.05, y, side * 0.20), Vector3(4.1, 0.34, 0.14), Kit.IRON, Kit.Stuff.IRON)
	for y: float in [2.4, 6.2]:
		k.frieze(Vector3(0.2, y, 0.17), Vector3(3.9, y, 0.17), 1.5, Z, GOLD if y > 3.0 else RED, 2)
		k.frieze(Vector3(3.9, y, -0.17), Vector3(0.2, y, -0.17), 1.5, -Z, GOLD if y > 3.0 else RED, 1)


## Loads that stay behind in the snow.
static func supplies(k: Kit, _v: int) -> void:
	for i in 4:
		k.blob(Vector3(cos(i * 2.1) * 0.7, 0.35, sin(i * 2.1) * 0.6), Vector3(1.0, 0.8, 0.9), k.tint(Color(0.42, 0.20, 0.15) if i % 2 else Color(0.36, 0.25, 0.17), 0.12), Kit.Stuff.FUR, 0.14, 5, 9)
	C.sack(k, Vector3(0.1, 0.45, 0.1), 0.6)


## Flies towards -z; its wings are moved by shaders/swan.gdshader.
static func swan(k: Kit, _v: int) -> void:
	k.crook = 0.0
	var white := Color(0.97, 0.96, 0.94)
	k.tube([Vector3(0, 0, 0.62), Vector3(0, 0.01, 0.42), Vector3(0, 0.0, 0.10), Vector3(0, 0.0, -0.22), Vector3(0, 0.03, -0.42), Vector3(0, 0.05, -0.80), Vector3(0, 0.06, -1.12)] as Array[Vector3], [0.02, 0.10, 0.17, 0.15, 0.07, 0.035, 0.035] as Array[float], white, Kit.Stuff.CLOTH, 8)
	k.blob(Vector3(0, 0.07, -1.17), Vector3(0.10, 0.10, 0.17), white, Kit.Stuff.CLOTH, 0.0, 4, 6)
	k.beam(Vector3(0, 0.06, -1.23), Vector3(0, 0.04, -1.37), 0.028, Color(0.20, 0.16, 0.10), 5, Kit.Stuff.CLOTH, 0.01, false)
	for s: float in [-1.0, 1.0]:
		var line := [Vector3(s * 0.10, 0.06, -0.30), Vector3(s * 0.55, 0.08, -0.42), Vector3(s * 1.05, 0.06, -0.22), Vector3(s * 1.28, 0.05, 0.10)]
		var back := [Vector3(s * 0.10, 0.04, 0.24), Vector3(s * 0.55, 0.04, 0.16), Vector3(s * 0.98, 0.04, 0.16), Vector3(s * 1.20, 0.05, 0.16)]
		for i in 3:
			k.quad(line[i], line[i + 1], back[i + 1], back[i], white, Kit.Stuff.CLOTH, [Y, Y, Y, Y])


## Taller than a man and written all over, by people who had time.
static func runestone(k: Kit, _v: int) -> void:
	k.crook = 0.0
	k.inside(Transform3D(Basis(Z, 0.07), Vector3.ZERO), func() -> void:
		k.blob(Vector3(0, 1.75, 0), Vector3(2.1, 4.7, 0.95), Kit.STONE * 1.05, Kit.Stuff.SCRATCHED, 0.05, 9, 12)
		C.disc(k, Vector3(0, 2.9, 0.40), 0.52, GOLD, 0, 0.10))
	for i in 6:
		var a := i * 1.1
		k.blob(Vector3(cos(a) * 1.5, 0.05, sin(a) * 1.0), Vector3(0.9, 0.6, 0.8) * k.rng.randf_range(0.6, 1.2), k.tint(Kit.STONE * 0.95), Kit.Stuff.ROCK, 0.15, 4, 8)


## The bird that sings when the wind blows into its breast, see tools/stone_bird.py.
static func stonebird(k: Kit, _v: int) -> void:
	k.graft(preload("res://assets/stone_bird.obj"), Kit.STONE * Color(1.10, 1.08, 1.02), Kit.Stuff.ROCK, 0.955)


## The round slab it is turned on.
static func birdslab(k: Kit, _v: int) -> void:
	k.lathe(Vector3(0, -1.2, 0), [Vector2(5.3, 0), Vector2(5.2, 1.22), Vector2(5.0, 1.30), Vector2(3.5, 1.34), Vector2(3.4, 1.56), Vector2(3.2, 1.62), Vector2(0, 1.64)], Kit.STONE * 1.04, Kit.Stuff.SLABS, 36)
	k.lathe(Vector3(0, 0.10, 0), [Vector2(4.55, 0), Vector2(4.45, 0.045), Vector2(4.05, 0.045), Vector2(3.95, 0)], Kit.STONE * 0.72, Kit.Stuff.SCRATCHED, 36)
	for i in 8:             # holes for the ropes, bound with iron
		var a := TAU * (i + 0.5) / 8.0
		k.beam(Vector3(sin(a) * 4.9, 0.34, cos(a) * 4.9), Vector3(sin(a) * 5.34, 0.34, cos(a) * 5.34), 0.13, Kit.IRON, 8, Kit.Stuff.IRON)


## A stone for each of the sixteen winds, in a ring round the slab.
static func windstones(k: Kit, _v: int) -> void:
	for i in 16:
		var a := TAU * i / 16.0
		var tall := 1.5 if i % 4 == 0 else (0.95 if i % 2 == 0 else 0.6)
		k.inside(C.turned(Vector3(sin(a) * 8.6, 0, cos(a) * 8.6), a), func() -> void:
			k.carve(PackedVector2Array([Vector2(-0.34, -0.9), Vector2(0.36, -0.9), Vector2(0.30, tall * 0.7), Vector2(0.05, tall), Vector2(-0.26, tall * 0.86)]), 0.30, k.tint(Kit.STONE, 0.10), -0.15, Kit.Stuff.ROCK, true))


## A pole for ribbons, painted in rings, with a carved head on top.
static func windpole(k: Kit, v: int) -> void:
	k.beam(Vector3(0, -0.8, 0), Vector3(0, 5.7, 0), 0.105, k.tint(Kit.OLD), 9, Kit.Stuff.LOG, 0.08)
	for i in 3:
		var y: float = [1.3, 3.0, 5.25][i]
		k.beam(Vector3(0, y, 0), Vector3(0, y + 0.22, 0), 0.125, [RED, BLUE, GOLD][(i + v) % 3], 10, Kit.Stuff.PAINT)
	C._head(k, Vector3(0, 5.75, 0), ["crane", "horse", "deer"][v % 3], 0.85, [RED, BLUE, RED][v % 3], 1.0)
	for i in 4:
		k.blob(Vector3(cos(i * 1.7) * 0.28, 0.06, sin(i * 1.7) * 0.28), Vector3(0.34, 0.26, 0.30), k.tint(Kit.STONE, 0.12))
