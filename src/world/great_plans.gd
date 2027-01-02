class_name GreatPlans extends RefCounted
## Plans of the Great Works of the third age, and of the dragon they are built with.

const C := preload("res://src/world/carpenter.gd")
const V := preload("res://src/world/village_plans.gd")
const F := preload("res://src/world/fort_plans.gd")
const P := preload("res://src/world/prince_plans.gd")
const RED := Kit.OXBLOOD
const BLUE := Kit.TURQUOISE
const GOLD := Kit.GOLD
const CREAM := Color(0.86, 0.80, 0.68)
const HIDE := Color(0.38, 0.47, 0.25)       # of the dragon
const BELLY := Color(0.80, 0.68, 0.36)
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

static var PLANS := {
	"highfort": highfort, "suntower": suntower, "dragonyard": dragonyard, "birdship": birdship, "dragon_body": dragon_body, "dragon_neck": dragon_neck, "dragon_leg": dragon_leg, "dragon": dragon, "net": net, "netsled": netsled }


## A long cloth with a border, hanging from where at is.
static func flag(k: Kit, at: Vector3, w: float, h: float, color: Color, second := GOLD) -> void:
	for back: float in [1.0, -1.0]:
		var x := X * w * 0.5 * back
		var n := [Z * back, Z * back, Z * back, Z * back]
		var m := at - Y * h * 0.5 + Z * 0.16
		var e := at - Y * h + Z * 0.05
		var o := Z * back * 0.012
		k.quad(at - x + o, at + x + o, m + x + o, m - x + o, color, Kit.Stuff.CLOTH, n)
		k.quad(m - x + o, m + x + o, e + x + o, e - x + o, color, Kit.Stuff.CLOTH, n)
		k.quad(e - x + o + Y * 0.42, e + x + o + Y * 0.42, e + x + o * 2.0 + Y * 0.12, e - x + o * 2.0 + Y * 0.12, second, Kit.Stuff.FRIEZE, n, [Vector2(0, 0.004), Vector2(w * 0.6, 0.004), Vector2(w * 0.6, 0.246), Vector2(0, 0.246)])
	if not k.far:
		C.disc(k, at - Y * h * 0.42 + Z * 0.16, w * 0.34, second, 0, 0.02)
	k.beam(at - X * (w * 0.5 + 0.15), at + X * (w * 0.5 + 0.15), 0.045, Kit.DARK, 6)


## A log wall with a covered walk on top, from x = -long / 2 to long / 2; looks along +z.
static func curtain(k: Kit, long: float, h: float, paint: Color, second: Color) -> void:
	C.walls(k, long, 1.1, h, 0.0, Kit.LOGWOOD, 0.19)
	k.box(Vector3(0, h + 0.02, 0.15), Vector3(long, 0.14, 1.9), Kit.OLD, Kit.Stuff.BOARDS)
	k.frieze(Vector3(-long * 0.5, h + 0.42, 1.08), Vector3(long * 0.5, h + 0.42, 1.08), 0.66, Z, paint, 1)
	var n := maxi(int(long / 1.6), 1)
	for i in n + 1:
		C.post(k, Vector3(lerpf(-long * 0.5 + 0.1, long * 0.5 - 0.1, float(i) / n), h + 0.08, 1.0), 1.95, second, 0.09)
	k.inside(C.turned(Vector3(0, 0, 0.1), PI / 2), func() -> void: C.saddle(k, 1.6, h + 1.95, h + 3.1, -long * 0.5, long * 0.5))


## Where the prince lives: a keep of five floors, two halls, four towers and a gate, close together on one foot of stone.
static func highfort(k: Kit, _v: int) -> void:
	C.plinth(k, 25.0, 25.0, 0.9)
	C.plinth(k, 22.6, 22.6, 2.4)
	k.inside(C.turned(Vector3(0, 2.4, 0)), func() -> void:
		k.inside(C.turned(Vector3(0.5, 0, -2.4)), func() -> void:       # the keep
			P.storeys(k, 7.4, 8.4, 5, 26.5, {"paint": RED, "second": BLUE, "base": 0.3, "each": 3.1, "plinth": false, "head": "deer", "size": 2.4, "strip": 2, "belt": 2, "wide": 0.62, "walks": [2, 4], "over": 1.6, "hang": 1.3, "r": 0.21, "comb": true})
			P.painted(k, 3.7, 16.1, 24.9, 4.2, RED, GOLD, 0)
			P.side_dormers(k, 7.4, 15.9, 26.5, [-2.7, 0.0, 2.6], RED, BLUE)
			C.window(k, Vector3(0, 23.6, 4.5), BLUE, 0.6, 0.8, false)
			P.lantern(k, Vector3(0, 24.2, -1.8), 2.7, 4.6, 13.0, RED, GOLD)
			for z: float in [1.0, 2.6]:
				C.chimney(k, Vector3(0, 25.9, z), 1.3, RED, 0.7)
			k.mark("smoke", Vector3(0, 28.2, 1.0), [0.7]))
		k.inside(C.turned(Vector3(-6.9, 0, 0.2)), func() -> void:       # the hall of the warriors
			P.storeys(k, 5.6, 10.6, 3, 18.2, {"paint": BLUE, "second": RED, "base": 0.3, "each": 3.0, "plinth": false, "head": "horse", "size": 1.7, "strip": 1, "belt": 3, "wide": 0.48, "walks": [2], "over": 1.3, "hang": 1.0, "comb": true, "blind": [1]})
			P.painted(k, 2.8, 9.5, 17.0, 5.3, BLUE, GOLD, 2)
			P.side_dormers(k, 5.6, 9.3, 18.2, [-3.4, 0.0, 3.2], BLUE, RED)
			C.chimney(k, Vector3(0, 17.7, -2.0), 1.1, BLUE, 0.62)
			k.mark("smoke", Vector3(0, 19.7, -2.0), [0.6]))
		k.inside(C.turned(Vector3(6.5, 0, -4.4), PI / 2), func() -> void:       # and that of the guests, turned to the side
			P.storeys(k, 6.2, 6.8, 3, 16.6, {"paint": GOLD, "second": RED, "base": 0.3, "each": 2.8, "plinth": false, "head": "crane", "size": 1.5, "strip": 0, "belt": 0, "wide": 0.44, "walks": [1, 2], "back": 0.0, "blind": [2], "comb": true})
			P.painted(k, 3.1, 8.9, 15.4, 3.4, RED, GOLD, 1)
			C.chimney(k, Vector3(0, 16.1, 0.4), 1.0, RED, 0.6))
		k.inside(C.turned(Vector3(7.5, 0, 6.9)), func() -> void: F.roundel(k, 2.3, 10.4, 13.4, 24.0, RED, GOLD, 0.5))
		k.inside(C.turned(Vector3(-4.2, 0, -8.4)), func() -> void: F.roundel(k, 2.0, 14.6, 17.4, 29.0, BLUE, GOLD, 0.5))
		k.inside(C.turned(Vector3(-8.6, 0, 8.5)), func() -> void: F.turret(k, 3.0, 8.4, 11.2, 19.0, RED, BLUE, 0.4))
		k.inside(C.turned(Vector3(7.6, 0, -9.0)), func() -> void: F.turret(k, 2.5, 7.0, 9.4, 15.6, BLUE, GOLD, 0.4))
		k.inside(C.turned(Vector3(0, 0, 7.6)), func() -> void:       # the gate, with a room over it
			P.storeys(k, 6.6, 4.4, 3, 15.8, {"paint": RED, "second": GOLD, "base": 0.3, "each": 2.9, "plinth": false, "head": "cock", "size": 1.8, "strip": 3, "belt": 1, "wide": 0.50, "walks": [2], "over": 1.4, "hang": 1.1, "comb": true, "blind": [0, 1, 3]})
			P.painted(k, 3.3, 9.2, 14.6, 2.2, RED, GOLD, 3)
			C.door(k, Vector3(0, 0.1, 2.40), BLUE, 2.5, 3.5, RED)
			for s: float in [-1.0, 1.0]:
				C.window(k, Vector3(s * 2.35, 4.8, 2.40), BLUE, 0.6, 0.9, false)
				C.window(k, Vector3(s * 1.7, 7.6, 2.40), BLUE, 0.62, 0.95, false)
				flag(k, Vector3(s * 2.45, 5.9, 3.35), 0.95, 3.4, RED)
			C.window(k, Vector3(0, 4.9, 2.40), GOLD, 0.8, 1.0)
			k.mark("glow", Vector3(0, 3.0, 5.8), [17.0, 2.8]))
		k.inside(C.turned(Vector3(-5.2, 0, 8.9)), func() -> void: curtain(k, 3.6, 5.2, RED, BLUE))
		k.inside(C.turned(Vector3(4.6, 0, 8.9)), func() -> void: curtain(k, 2.6, 5.2, RED, BLUE))
		k.inside(C.turned(Vector3(9.4, 0, 1.9), PI / 2), func() -> void: curtain(k, 6.0, 5.2, RED, BLUE))
		k.inside(C.turned(Vector3(1.8, 0, -9.7), PI), func() -> void: curtain(k, 9.0, 5.8, RED, BLUE))
		k.inside(C.turned(Vector3(-9.2, 0, -7.6), -PI / 2), func() -> void: curtain(k, 4.6, 5.2, RED, BLUE))
		for i in 3:       # where the archers stand: on both round towers and along the walks on the walls
			var a := (i - 1) * 0.8
			k.mark("top", Vector3(7.5 + sin(a) * 2.75, 10.45, 6.9 + cos(a) * 2.75))
			k.mark("top", Vector3(-4.2 - sin(a) * 2.45, 14.65, -8.4 - cos(a) * 2.45))
		for p: Vector3 in [Vector3(-6.1, 5.3, 9.4), Vector3(4.6, 5.3, 9.4), Vector3(9.9, 5.3, 0.4), Vector3(9.9, 5.3, 3.4), Vector3(3.4, 5.9, -10.2), Vector3(-9.7, 5.3, -7.6)]:
			k.mark("top", p)
		k.mark("glow", Vector3(-6.9, 7.6, 8.4), [10.0, 1.6])
		k.mark("glow", Vector3(11.8, 5.6, -4.4), [10.0, 1.6]))
	k.body = {"at": k.at, "w": 22.8, "d": 22.8, "h": 9.0, "ridge": 18.0, "base": 2.4, "paint": RED, "second": BLUE, "logs": Kit.LOGWOOD}
	C.steps(k, Vector3(0, 0, 10.1), 4.6, 2.4)
	for s: float in [-1.0, 1.0]:
		C.idol(k, Vector3(s * 3.4, 0.9, 11.6), 4.6, 0.34, RED if s > 0.0 else BLUE, "god" if s > 0.0 else "owl")
		k.mark("fire", Vector3(s * 5.4, 2.25, 11.7), [0.55, 12.0, 2.2])
		k.lathe(Vector3(s * 5.4, 0.9, 11.7), [Vector2(0.10, 0), Vector2(0.08, 1.0), Vector2(0.42, 1.25), Vector2(0.36, 1.25), Vector2(0, 1.12)], Kit.IRON, Kit.Stuff.IRON, 11)


## Four tiers of logs, heads of beasts at every corner and a face of gold that looks to the noonday sun.
static func suntower(k: Kit, _v: int) -> void:
	C.plinth(k, 11.4, 11.4, 0.8)
	C.plinth(k, 9.4, 9.4, 1.8)
	k.body = {"at": k.at, "w": 11.4, "d": 11.4, "h": 6.0, "ridge": 9.0, "base": 0.8, "paint": RED, "second": GOLD, "logs": Kit.LOGWOOD}
	var tiers := [[3.9, 1.8, 7.8], [3.1, 9.0, 14.6], [2.35, 15.8, 21.6]]
	for n in 3:
		var r: float = tiers[n][0]
		var low: float = tiers[n][1]
		var high: float = tiers[n][2]
		C.drum(k, 8, r, low, high, Kit.LOGWOOD, 0.19)
		for i in 8:
			k.inside(C.turned(Vector3.ZERO, i * PI / 4 + PI / 8), func() -> void:
				var inner := r * cos(PI / 8) + 0.14
				var wide := (inner + 1.0) * 2.0 * tan(PI / 8)
				if n > 0:       # a walk all round on the shoulders of the tier below
					k.box(Vector3(0, low - 0.05, inner + 0.5), Vector3(wide, 0.14, 1.15), Kit.OLD, Kit.Stuff.BOARDS)
					k.frieze(Vector3(-wide * 0.5, low + 0.40, inner + 1.02), Vector3(wide * 0.5, low + 0.40, inner + 1.02), 0.64, Z, RED, (i + n) % 4)
					C.post(k, Vector3(wide * 0.5, low, inner + 1.0), high - low - 0.12, GOLD if i % 2 else BLUE, 0.10)
				C.window(k, Vector3(0, low + (high - low) * 0.42, inner + 0.06), BLUE if i % 2 else GOLD, 0.62, 1.0, false, false) if i % 2 == 0 and not (i == 0 and n == 0) else null
				k.beam(Vector3(0, high - 0.7, inner - 0.4), Vector3(0, high - 0.45, inner + 2.0 - n * 0.35), 0.17, k.tint(Kit.DARK), 7)       # a head looks out from every side
				k.inside(Transform3D(Basis(Y, -PI / 2), Vector3(0, high - 0.45, inner + 1.7 - n * 0.35)), func() -> void: C._head(k, Vector3.ZERO, ["horse", "crane", "cock"][n], 1.45 - n * 0.2, RED if i % 2 else BLUE, 1.0)))
		C.tent(k, 8, r + 1.7, high - 0.2, high + (1.9 if n < 2 else 2.4), Kit.SHINGLE, Kit.Stuff.SCALE, [2.9, 2.15, 1.35][n])
	C.drum(k, 8, 1.3, 23.6, 26.0, Kit.LOGWOOD, 0.13)
	F.round_about(k, 1.32, func() -> void: C.window(k, Vector3(0, 24.9, 0), GOLD, 0.6, 1.0, false, false))
	C.tent(k, 8, 2.5, 25.7, 32.5, Kit.SHINGLE, Kit.Stuff.SCALE)
	C.finial(k, Vector3(0, 32.4, 0), "cock", 1.7, GOLD)
	for turn: float in [0.0, PI]:
		k.inside(C.turned(Vector3.ZERO, turn), func() -> void:
			sun(k, Vector3(0, 18.4, 3.75), 1.9 if turn == 0.0 else 1.3)
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(s * 0.9, 17.4, 2.0), Vector3(s * 0.9, 18.0, 3.8), 0.13, Kit.DARK, 7)
				flag(k, Vector3(s * 1.55, 13.9, 4.05), 0.9, 3.6, RED if s > 0.0 else BLUE))
	C.door(k, Vector3(0, 1.8, 3.75), BLUE, 1.5, 2.5, RED)
	C.porch(k, Vector3(0, 0, 3.75), 3.0, 1.6, 1.8, RED, GOLD, 0, 2.7)
	k.mark("glow", Vector3(0, 3.6, 7.0), [12.0, 2.2])
	k.mark("glow", Vector3(0, 18.4, 7.5), [10.0, 1.8])
	for s: float in [-1.0, 1.0]:
		k.mark("fire", Vector3(s * 4.3, 2.15, 4.3), [0.6, 13.0, 2.4])
		k.lathe(Vector3(s * 4.3, 0.8, 4.3), [Vector2(0.10, 0), Vector2(0.08, 1.0), Vector2(0.44, 1.28), Vector2(0.38, 1.28), Vector2(0, 1.12)], Kit.IRON, Kit.Stuff.IRON, 11)
		C.idol(k, Vector3(s * 4.6, 0, 5.4), 3.4, 0.27, RED if s > 0.0 else GOLD, "god" if s > 0.0 else "owl")
		C.idol(k, Vector3(s * 5.0, 0, -5.0), 2.9, 0.24, BLUE, "owl")


## A face of gold with straight rays, long and short by turns.
static func sun(k: Kit, at: Vector3, r: float) -> void:
	k.inside(C.turned(at), func() -> void:
		for i in 24:
			var long := 0.72 if i % 2 == 0 else 0.42
			k.inside(Transform3D(Basis(Z, TAU * i / 24.0), Vector3.ZERO), func() -> void:
				k.carve(PackedVector2Array([Vector2(-r * 0.085, r * 0.95), Vector2(r * 0.085, r * 0.95), Vector2(r * 0.03, r * (1.0 + long)), Vector2(-r * 0.03, r * (1.0 + long))]), 0.10, GOLD * (1.15 if i % 2 == 0 else 0.95), 0.08, Kit.Stuff.PAINT, true))
		k.beam(Vector3.ZERO, Z * 0.18, r, GOLD, 28, Kit.Stuff.PAINT)
		C.disc(k, Vector3(0, 0, 0.10), r * 0.94, GOLD * 1.25, 0, 0.22))


# --- the dragon ------------------------------------------------------------------------

## The heavy body of the beast from the swamp: short legs, a thick tail, no wings, moss and reeds on its back. Looks along +z.
static func dragon_body(k: Kit, _v: int) -> void:
	k.crook = 0.0
	k.tube([Vector3(2.9, 0.12, -5.2), Vector3(2.5, 0.20, -4.6), Vector3(1.6, 0.34, -3.9), Vector3(0.75, 0.55, -3.1), Vector3(0.25, 0.82, -2.2), Vector3(0.05, 1.05, -1.3), Vector3(0, 1.18, -0.3), Vector3(0, 1.22, 0.7), Vector3(0, 1.20, 1.5), Vector3(0, 1.12, 2.0)] as Array[Vector3],
		[0.0, 0.14, 0.27, 0.45, 0.72, 0.98, 1.12, 1.10, 0.92, 0.55] as Array[float], HIDE, Kit.Stuff.SCALE, 16, BELLY)
	for i in 13:       # a crest of horn from the shoulders to the tail
		var t := i / 12.0
		var at := Vector3(0, 2.28, 0.9).lerp(Vector3(0.25, 1.50, -2.2), minf(t * 1.6, 1.0)).lerp(Vector3(2.2, 0.55, -4.3), clampf(t * 2.2 - 1.2, 0.0, 1.0))
		k.inside(Transform3D(Basis(Y, PI / 2 + clampf(t * 2.2 - 1.2, 0.0, 1.0) * 0.9), at), func() -> void:
			var h := 0.62 * sin(PI * (0.2 + t * 0.75))
			k.carve(PackedVector2Array([Vector2(-0.24, -0.16), Vector2(0.24, -0.16), Vector2(0.34, h * 0.75), Vector2(0.12, h * 0.55), Vector2(0.02, h)]), 0.07, Color(0.16, 0.36, 0.33), 0.0, Kit.Stuff.FUR, true))
	for i in 9:       # what grows on it in the swamp
		var a := k.rng.randf_range(-0.9, 0.9)
		var z := k.rng.randf_range(-2.0, 1.2)
		k.blob(Vector3(sin(a) * 1.0, 1.25 + cos(a) * 0.98, z), Vector3(0.62, 0.18, 0.7) * k.rng.randf_range(0.6, 1.2), k.tint(Color(0.34, 0.44, 0.20), 0.15), Kit.Stuff.MOSS, 0.2, 4, 7)


## One of its legs, the shoulder is the origin. v: left and right in front, left and right behind.
static func dragon_leg(k: Kit, v: int) -> void:
	k.crook = 0.0
	var s := -1.0 if v % 2 == 0 else 1.0
	var g := 1.0 if v < 2 else 0.9
	k.tube([Vector3(0, 0.16, 0), Vector3(s * 0.34, 0, 0), Vector3(s * 0.78, -0.23, 0.12), Vector3(s * 1.02, -0.66, 0.02), Vector3(s * 1.06, -1.0, 0.18), Vector3(s * 1.08, -1.09, 0.42)] as Array[Vector3], [0.05, 0.46 * g, 0.46 * g, 0.29 * g, 0.24 * g, 0.20 * g] as Array[float], HIDE, Kit.Stuff.SCALE, 10, Color(0, 0, 0, 0), Z)
	for j in 4:
		var to := Vector3(s * (0.90 + j * 0.13), -1.13, 0.86 - absf(j - 1.5) * 0.10)
		k.beam(Vector3(s * (1.0 + j * 0.05), -1.06, 0.42), to, 0.085, HIDE * 0.9, 6, Kit.Stuff.SCALE, 0.055, false)
		k.beam(to, to + Vector3(0, -0.01, 0.15), 0.045, Color(0.16, 0.13, 0.10), 5, Kit.Stuff.IRON, 0.006, false)


## One of its three heads with the neck; the foot of the neck is the origin. v bends it left, straight or right.
static func dragon_neck(k: Kit, v: int) -> void:
	k.crook = 0.0
	var lean := (v - 1) * 0.55
	var line: Array[Vector3] = [Vector3(0, -0.35, -0.55), Vector3(lean * 0.18, 0.15, 0.12), Vector3(lean * 0.55, 0.85, 0.55), Vector3(lean * 0.95, 1.62, 0.66), Vector3(lean * 1.22, 2.28, 0.72), Vector3(lean * 1.34, 2.72, 1.02)]
	k.tube(line, [0.62, 0.55, 0.40, 0.33, 0.30, 0.29] as Array[float], HIDE, Kit.Stuff.SCALE, 12, BELLY)
	for i in 6:
		var p := line[1].lerp(line[2], i / 2.0) if i < 2 else (line[2].lerp(line[3], (i - 2) / 2.0) if i < 4 else line[3].lerp(line[4], (i - 4) / 2.0))
		k.inside(Transform3D(Basis(Y, PI / 2), p + Vector3(0, 0.16, -0.36 + i * 0.012)), func() -> void:
			k.carve(PackedVector2Array([Vector2(-0.10, -0.16), Vector2(0.18, -0.10), Vector2(0.40, 0.16), Vector2(0.14, 0.14)]), 0.05, Color(0.16, 0.36, 0.33), 0.0, Kit.Stuff.FUR, true))
	k.inside(Transform3D(Basis(Y, lean * 0.55) * Basis(X, 0.12), line[5]), func() -> void:
		# upper jaw and skull, a broad snout like that of a pike
		k.tube([Vector3(0, 0.0, -0.44), Vector3(0, 0.02, -0.36), Vector3(0, 0.05, -0.20), Vector3(0, 0.10, 0.02), Vector3(0, 0.12, 0.28), Vector3(0, 0.06, 0.62), Vector3(0, 0.03, 0.96), Vector3(0, 0.02, 1.07), Vector3(0, 0.02, 1.12)] as Array[Vector3], [0.02, 0.19, 0.29, 0.33, 0.31, 0.21, 0.18, 0.12, 0.0] as Array[float], HIDE, Kit.Stuff.SCALE, 12)
		k.inside(Transform3D(Basis(X, 0.34), Vector3(0, -0.14, 0.10)), func() -> void:       # the lower one hangs a little open
			k.tube([Vector3(0, 0, -0.18), Vector3(0, 0, -0.10), Vector3(0, -0.02, 0.25), Vector3(0, 0.0, 0.62), Vector3(0, 0.02, 0.89), Vector3(0, 0.02, 0.92)] as Array[Vector3], [0.02, 0.20, 0.17, 0.13, 0.06, 0.0] as Array[float], BELLY, Kit.Stuff.SCALE, 10)
			k.box(Vector3(0, 0.12, 0.45), Vector3(0.16, 0.03, 0.62), Color(0.55, 0.16, 0.14), Kit.Stuff.CLAY)
			for s: float in [-1.0, 1.0]:
				for i in 4:
					k.beam(Vector3(s * (0.12 - i * 0.012), 0.10, 0.34 + i * 0.14), Vector3(s * (0.13 - i * 0.012), 0.22, 0.36 + i * 0.14), 0.024, Color(0.90, 0.86, 0.72), 5, Kit.Stuff.CLAY, 0.003, false))
		for s: float in [-1.0, 1.0]:
			k.blob(Vector3(s * 0.205, 0.30, 0.26), Vector3(0.17, 0.17, 0.20), HIDE * 0.8, Kit.Stuff.SCALE, 0.0, 5, 8)
			k.blob(Vector3(s * 0.262, 0.305, 0.30), Vector3(0.10, 0.11, 0.12), Color(0.95, 0.62, 0.12), Kit.Stuff.CLAY, 0.0, 5, 8)
			k.blob(Vector3(s * 0.300, 0.305, 0.325), Vector3(0.05, 0.09, 0.05), Color(0.03, 0.02, 0.02), Kit.Stuff.IRON, 0.0, 4, 6)
			k.blob(Vector3(s * 0.085, 0.155, 0.99), Vector3(0.07, 0.05, 0.08), Color(0.08, 0.07, 0.05), Kit.Stuff.IRON, 0.0, 3, 6)
			k.tube([Vector3(s * 0.16, 0.34, -0.02), Vector3(s * 0.30, 0.55, -0.20), Vector3(s * 0.36, 0.78, -0.46), Vector3(s * 0.30, 0.98, -0.72)] as Array[Vector3], [0.085, 0.07, 0.045, 0.008] as Array[float], Color(0.62, 0.54, 0.40), Kit.Stuff.LOG, 7)
			for i in 3:       # fringes behind the jaw
				k.inside(Transform3D(Basis(Y, s * (1.9 - i * 0.12)) * Basis(Z, -0.5 + i * 0.45), Vector3(s * 0.24, 0.02 + i * 0.09, -0.08)), func() -> void:
					k.carve(PackedVector2Array([Vector2(0, -0.07), Vector2(0.44, -0.03), Vector2(0.52, 0.02), Vector2(0.40, 0.05), Vector2(0, 0.07)]), 0.02, Color(0.55, 0.20, 0.16), 0.0, Kit.Stuff.CLOTH, true))
			for i in 5:
				k.beam(Vector3(s * (0.17 - i * 0.008), 0.0, 0.42 + i * 0.13), Vector3(s * (0.18 - i * 0.008), -0.13, 0.43 + i * 0.13), 0.026, Color(0.90, 0.86, 0.72), 5, Kit.Stuff.CLAY, 0.003, false))


const NECKS: Array[Vector3] = [Vector3(-0.52, 1.35, 1.45), Vector3(0, 1.55, 1.55), Vector3(0.52, 1.35, 1.45)]
const LEGS: Array[Vector3] = [Vector3(-0.40, 1.18, 1.25), Vector3(0.40, 1.18, 1.25), Vector3(-0.40, 1.18, -1.55), Vector3(0.40, 1.18, -1.55)]

## The whole beast in one piece, for signs and pictures.
static func dragon(k: Kit, _v: int) -> void:
	dragon_body(k, 0)
	for i in 4:
		k.inside(C.turned(LEGS[i], 0.0), func() -> void: dragon_leg(k, i))
	for i in 3:
		k.inside(C.turned(NECKS[i], (i - 1) * 0.42), func() -> void: dragon_neck(k, i))


## A net of tarred rope as it lies over the back of the beast, stones at its hem.
static func net(k: Kit, _v: int) -> void:
	k.crook = 0.0
	const ROPE := Color(0.72, 0.60, 0.38)
	var at := func(a: float, z: float) -> Vector3:       # a from one flank over the back to the other
		var r := 1.0 - 0.10 * z * z
		return Vector3(sin(a) * 1.72 * r, 1.05 + cos(a) * 1.42 * r - 0.16 * absf(z), z * 1.15)
	for i in 9:
		var line: Array[Vector3] = []
		for j in 7:
			line.append(at.call(-1.95 + 3.9 * i / 8.0, -1.5 + 0.5 * j))
		k.tube(line, [0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032] as Array[float], k.tint(ROPE), Kit.Stuff.CLOTH, 4)
	for j in 7:
		var line: Array[Vector3] = []
		for i in 13:
			line.append(at.call(-1.95 + 3.9 * i / 12.0, -1.5 + 0.5 * j))
		k.tube(line, [0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032, 0.032] as Array[float], k.tint(ROPE), Kit.Stuff.CLOTH, 4)
		for s: float in [-1.95, 1.95]:
			k.blob(at.call(s, -1.5 + 0.5 * j), Vector3(0.17, 0.13, 0.17), k.tint(Kit.STONE), Kit.Stuff.ROCK, 0.1, 3, 6)


## The sled they came with: nets in heaps, coils of rope, stakes.
static func netsled(k: Kit, _v: int) -> void:
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.8, 0.10, 2.2), Vector3(s * 0.8, 0.10, -1.9), 0.08, Kit.HONEY, 7)
		k.beam(Vector3(s * 0.8, 0.10, -1.9), Vector3(s * 0.8, 0.75, -2.7), 0.08, Kit.HONEY, 7)
		for z: float in [-1.4, 0.2, 1.8]:
			k.beam(Vector3(s * 0.8, 0.1, z), Vector3(s * 0.7, 0.62, z), 0.06, Kit.DARK, 6)
	k.box(Vector3(0, 0.66, 0.2), Vector3(1.9, 0.08, 4.2), Kit.OLD, Kit.Stuff.BOARDS)
	k.beam(Vector3(-0.8, 0.75, -2.7), Vector3(0.8, 0.75, -2.7), 0.06, Kit.HONEY, 6)
	for i in 5:
		k.blob(Vector3(k.rng.randf_range(-0.35, 0.35), 0.92 + i % 2 * 0.22, -1.2 + i * 0.68), Vector3(1.15, 0.62, 0.95), k.tint(Color(0.66, 0.55, 0.35), 0.12), Kit.Stuff.WICKER, 0.22, 5, 9)
	for i in 4:
		k.lathe(Vector3(-1.5 - 0.1 * i, 0.02, -0.6 + i * 0.62), [Vector2(0.30, 0.0), Vector2(0.40, 0.09), Vector2(0.34, 0.20), Vector2(0.16, 0.20), Vector2(0.14, 0.05)], k.tint(Color(0.72, 0.60, 0.38), 0.1), Kit.Stuff.WICKER, 10)
	for i in 6:
		k.beam(Vector3(1.25 + i * 0.09, 0.0, 2.1 - i * 0.15), Vector3(1.0 + i * 0.05, 2.1, 1.4 - i * 0.12), 0.05, k.tint(Kit.HONEY), 6, Kit.Stuff.LOG, 0.02)


## A pen of oak and iron; what is kept in it draws the plough that throws up the wall in the south.
static func dragonyard(k: Kit, _v: int) -> void:
	k.body = {"at": k.at, "w": 15.0, "d": 15.0, "h": 4.0, "ridge": 7.0, "base": 0.3, "paint": RED, "second": GOLD, "logs": Kit.LOGWOOD}
	for f: Array in [[Vector3(-7.4, 0, -7.4), Vector3(-7.4, 0, 7.2)], [Vector3(7.4, 0, 7.2), Vector3(7.4, 0, -7.4)], [Vector3(7.4, 0, -7.4), Vector3(-7.4, 0, -7.4)], [Vector3(-7.4, 0, 7.2), Vector3(-2.3, 0, 7.2)], [Vector3(2.3, 0, 7.2), Vector3(7.4, 0, 7.2)]]:
		C.stakes(k, f[0], f[1], 3.9, 0.24)
		var along: Vector3 = (f[1] - f[0]).normalized()
		for y: float in [1.1, 2.7]:       # bands of iron hold them together
			k.box((f[0] + f[1]) * 0.5 + Y * y + along.cross(Y) * 0.27, Vector3((f[0] as Vector3).distance_to(f[1]), 0.24, 0.08), Kit.IRON * 1.1, Kit.Stuff.IRON, Basis(Y, -atan2(along.z, along.x)))
	for s: float in [-1.0, 1.0]:       # the gate: two towers and a grille that is drawn up
		k.inside(C.turned(Vector3(s * 3.1, 0, 7.0)), func() -> void: F.turret(k, 1.7, 4.4, 6.3, 10.2, RED, GOLD, 0.4))
	k.beam(Vector3(-2.4, 5.2, 7.0), Vector3(2.4, 5.2, 7.0), 0.22, k.tint(Kit.DARK), 9)
	k.frieze(Vector3(-2.3, 5.75, 7.15), Vector3(2.3, 5.75, 7.15), 0.62, Z, RED, 2)
	for i in 9:
		k.beam(Vector3(-2.0 + i * 0.5, 3.2, 7.0), Vector3(-2.0 + i * 0.5, 5.1, 7.0), 0.055, Kit.IRON, 6, Kit.Stuff.IRON)
		k.beam(Vector3(-2.0 + i * 0.5, 3.2, 7.0), Vector3(-2.0 + i * 0.5, 2.9, 7.0), 0.075, Kit.IRON, 6, Kit.Stuff.IRON, 0.005, false)
	for y: float in [3.6, 4.5]:
		k.box(Vector3(0, y, 7.0), Vector3(4.3, 0.10, 0.12), Kit.IRON, Kit.Stuff.IRON)
	k.inside(C.turned(Vector3(0, 0, -5.0)), func() -> void:       # where it sleeps
		V.shed(k, 12.6, 3.8, 3.4, 5.6, {"paint": RED, "second": GOLD, "strip": 1, "posts": 5, "roof": Kit.Stuff.THATCH, "shade": Kit.STRAW * 0.8})
		k.blob(Vector3(0, 0.0, 0.1), Vector3(9.5, 0.5, 3.4), Kit.STRAW, Kit.Stuff.THATCH, 0.12, 4, 14)
		C.disc(k, Vector3(0, 6.3, 2.7), 0.85, GOLD, 0, 0.12))
	for i in 5:       # ribs of oak over the whole yard, so that it does not climb out
		var z := -2.6 + i * 2.1
		for s: float in [-1.0, 1.0]:
			k.tube([Vector3(s * 7.3, 0, z), Vector3(s * 7.1, 3.4, z), Vector3(s * 5.6, 5.9, z), Vector3(s * 3.0, 7.3, z), Vector3(0, 7.7, z)] as Array[Vector3], [0.24, 0.22, 0.20, 0.18, 0.17] as Array[float], k.tint(Kit.DARK), Kit.Stuff.LOG, 8, Color(0, 0, 0, 0), Z)
	k.beam(Vector3(0, 7.8, -3.0), Vector3(0, 7.8, 6.2), 0.20, k.tint(Kit.DARK), 8)
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 5.4, 6.05, -3.0), Vector3(s * 5.4, 6.05, 6.2), 0.15, k.tint(Kit.DARK), 7)
		k.beam(Vector3(s * 5.2, 0.0, 1.6), Vector3(s * 5.2, 1.0, 1.6), 0.24, Kit.IRON, 9, Kit.Stuff.IRON)
		chain(k, Vector3(s * 5.2, 0.8, 1.6), Vector3(s * 1.5, 0.75, 0.6))
	V.trough(k, Vector3(3.9, 0, 4.4), 3.2, 0.15)
	for i in 4:
		k.blob(Vector3(3.0 + i * 0.6, 0.62, 4.45 - i * 0.09), Vector3(0.55, 0.32, 0.38), k.tint(Color(0.52, 0.16, 0.11)), Kit.Stuff.FUR, 0.12, 4, 8)
	k.inside(C.turned(Vector3(-4.7, 0, 4.0), 0.5), func() -> void: plough(k))
	k.mark("work", Vector3(-1.0, 0, 5.2))
	k.mark("beast", Vector3(0, 0, 0.2))
	k.mark("glow", Vector3(0, 3.0, 8.6), [10.0, 1.6])
	for s: float in [-1.0, 1.0]:
		k.mark("fire", Vector3(s * 3.1, 2.6, 8.2), [0.35, 8.0, 1.8])


static func chain(k: Kit, a: Vector3, b: Vector3, color := Kit.IRON * 1.2) -> void:
	if k.far:
		return
	var n := int(a.distance_to(b) / 0.22)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n) - Y * sin(PI * (i + 0.5) / n) * 0.55
		k.box(p, Vector3(0.24, 0.09 if i % 2 else 0.025, 0.025 if i % 2 else 0.09), color, Kit.Stuff.IRON, Basis(Y, -atan2(b.z - a.z, b.x - a.x)))


## A plough as long as a boat, with a share of iron.
static func plough(k: Kit) -> void:
	k.beam(Vector3(0, 1.0, 1.8), Vector3(0, 0.85, -3.0), 0.19, k.tint(Kit.LOGWOOD), 9)
	for s: float in [-1.0, 1.0]:
		V.wheel(k, Vector3(s * 0.75, 0.6, -2.2), 0.58)
		k.beam(Vector3(s * 0.15, 1.0, 1.6), Vector3(s * 0.55, 1.75, 2.6), 0.08, k.tint(Kit.LOGWOOD), 7)
	k.beam(Vector3(-0.8, 0.6, -2.2), Vector3(0.8, 0.6, -2.2), 0.08, Kit.DARK, 7)
	k.inside(Transform3D(Basis(Y, PI / 2), Vector3(0, 0, 0.9)), func() -> void:
		k.carve(PackedVector2Array([Vector2(-0.55, 0.95), Vector2(0.55, 0.95), Vector2(1.0, 0.05), Vector2(0.35, -0.15), Vector2(-0.45, 0.10)]), 0.10, Kit.IRON * 1.4, 0.0, Kit.Stuff.IRON, true))
	k.inside(Transform3D(Basis(Y, PI / 2 + 0.35), Vector3(0.32, 0, 1.25)), func() -> void:
		k.carve(PackedVector2Array([Vector2(-0.8, 0.1), Vector2(0.5, 0.0), Vector2(0.8, 0.75), Vector2(-0.6, 1.15)]), 0.07, Kit.IRON * 1.2, 0.0, Kit.Stuff.IRON, true))


# --- the ship ----------------------------------------------------------------------------

## The largest ship on the river: a bird's neck as high as a house, a sail that is seen a day away. The quay lies to its left.
static func birdship(k: Kit, _v: int) -> void:
	k.body = {"at": k.at, "w": 7.0, "d": 15.0, "h": 2.0, "ridge": 6.0, "base": 0.0, "paint": RED, "second": GOLD, "logs": Kit.LOGWOOD}
	k.inside(C.turned(Vector3(-3.1, 0, 0)), func() -> void: C.deck(k, 1.7, -6.4, 7.6))
	for z: float in [-4.6, 0.6, 5.4]:
		C.post(k, Vector3(-3.7, 0, z), 1.5, RED, 0.15)
	k.box(Vector3(-1.75, 0.55, 1.4), Vector3(2.0, 0.09, 0.95), k.tint(Kit.OLD), Kit.Stuff.BOARDS, Basis(Z, 0.34))       # the gangway
	for i in 3:
		V.crate(k, Vector3(-3.4 + (i % 2) * 0.75, 0, 3.0 + i * 0.7), 0.68, 0.1 * i)
	C.barrel(k, Vector3(-2.7, 0, 6.3), 0.32, 0.85)
	k.inside(C.turned(Vector3(0.85, -0.70, -0.2)), func() -> void: big_ship(k))
	k.mark("work", Vector3(-2.9, 0, 1.4))
	k.mark("glow", Vector3(0.85, 3.6, 8.6), [10.0, 1.6])


static func big_ship(k: Kit) -> void:
	const L := 16.0
	const W := 4.3
	const D := 2.5
	const RISE := 1.7
	C.hull(k, L, W, D, Kit.HONEY, RISE)
	var rim := func(t: float, a: float, side: float) -> Vector3:       # a point on the hull, see Carpenter.hull
		return Vector3(side * W * 0.5 * pow(maxf(1.0 - pow(absf(t), 2.6), 0.0), 0.7) * sin(a * PI * 0.5), -D * 0.45 + D * pow(a, 1.2) + RISE * t * t * (0.4 + a), t * L * 0.5)
	for s: float in [-1.0, 1.0]:       # a painted strake, and shields hung over the rail
		for i in 12:
			var t0 := -0.88 + i * 0.147
			var a: Vector3 = rim.call(t0, 0.90, s)
			var b: Vector3 = rim.call(t0 + 0.147, 0.90, s)
			var out := (b - a).cross(Y).normalized() * s * -1.0
			if out.x * s < 0.0:
				out = -out
			var l := a if s < 0.0 else b
			var r := b if s < 0.0 else a
			k.frieze(l + out * 0.05, r + out * 0.05, 0.46, out, RED, 0, 0.05)
		for i in 9:
			var at: Vector3 = rim.call(-0.56 + i * 0.13, 1.0, s)
			k.inside(Transform3D(Basis(Y, s * PI / 2), at + Vector3(s * 0.12, 0.10, 0)), func() -> void: V.shield(k, [RED, GOLD, BLUE][i % 3], i))
	for i in 15:
		var z := -6.2 + i * 0.86
		var t := z / (L * 0.5)
		k.box(Vector3(0, 0.55 + RISE * t * t * 0.8, z), Vector3(maxf(W * 0.92 * pow(maxf(1.0 - pow(absf(t), 2.6), 0.0), 0.7), 0.4), 0.09, 0.82), k.tint(Kit.OLD, 0.1), Kit.Stuff.BOARDS)
	# the neck and the head at the bow
	k.tube([Vector3(0, 0.6, -6.6), Vector3(0, 2.2, -7.9), Vector3(0, 4.0, -8.6), Vector3(0, 5.7, -8.5), Vector3(0, 7.0, -8.0), Vector3(0, 7.9, -7.9), Vector3(0, 8.4, -8.4)] as Array[Vector3], [0.55, 0.66, 0.58, 0.48, 0.44, 0.47, 0.42] as Array[float], Kit.HONEY * 0.95, Kit.Stuff.SCALE, 14, GOLD)
	for b: Array in [[Vector3(0, 2.55, -8.06), Vector3(0, 2.95, -8.22), 0.69], [Vector3(0, 5.5, -8.56), Vector3(0, 5.85, -8.46), 0.54], [Vector3(0, 6.85, -8.07), Vector3(0, 7.15, -7.95), 0.50]]:
		k.beam(b[0], b[1], b[2], RED, 16, Kit.Stuff.PAINT)
	k.inside(C.turned(Vector3(0, 8.5, -8.5)), func() -> void:
		k.tube([Vector3(0, -0.05, 0.42), Vector3(0, 0.12, 0.05), Vector3(0, 0.12, -0.45), Vector3(0, 0.02, -0.90)] as Array[Vector3], [0.36, 0.56, 0.52, 0.34] as Array[float], Kit.HONEY, Kit.Stuff.SCALE, 14)
		k.tube([Vector3(0, 0.10, -0.70), Vector3(0, 0.16, -1.25), Vector3(0, 0.00, -1.80), Vector3(0, -0.34, -2.10)] as Array[Vector3], [0.33, 0.27, 0.17, 0.03] as Array[float], GOLD, Kit.Stuff.PAINT, 12)       # the beak
		k.tube([Vector3(0, -0.20, -0.62), Vector3(0, -0.36, -1.10), Vector3(0, -0.46, -1.50)] as Array[Vector3], [0.24, 0.16, 0.03] as Array[float], GOLD * 0.9, Kit.Stuff.PAINT, 10)
		for s: float in [-1.0, 1.0]:
			k.inside(Transform3D(Basis(Y, s * PI / 2 + s * 0.15), Vector3(s * 0.48, 0.20, -0.42)), func() -> void:
				k.beam(Vector3.ZERO, Z * 0.10, 0.24, CREAM, 16, Kit.Stuff.PAINT)
				k.beam(Vector3.ZERO, Z * 0.13, 0.13, Color(0.06, 0.05, 0.05), 12, Kit.Stuff.PAINT))
		for i in 6:       # the crest, and a mane down the neck
			k.inside(Transform3D(Basis(Y, PI / 2) * Basis(Z, 0.35 + i * 0.32), Vector3(0, 0.42 - i * 0.10, 0.12 + i * 0.12)), func() -> void:
				k.carve(PackedVector2Array([Vector2(-0.18, -0.05), Vector2(0.18, -0.05), Vector2(0.10, 0.85), Vector2(0.24, 1.15), Vector2(0.0, 1.32), Vector2(-0.12, 0.80)]), 0.08, RED if i % 2 == 0 else BLUE, 0.0, Kit.Stuff.PAINT, true)))
	for i in 7:
		var y := 6.9 - i * 0.62
		k.inside(Transform3D(Basis(Y, PI / 2), Vector3(0, y, -7.50 - sin(i * 0.42) * 0.42)), func() -> void:
			k.carve(PackedVector2Array([Vector2(-0.05, -0.30), Vector2(-0.08, 0.30), Vector2(-0.62, 0.42), Vector2(-0.80, 0.16), Vector2(-0.48, 0.0)]), 0.07, RED if i % 2 else BLUE, 0.0, Kit.Stuff.PAINT, true))
	# the tail at the stern
	for i in 5:
		k.inside(Transform3D(Basis(Y, -PI / 2) * Basis(Z, 0.10 + i * 0.22), Vector3(0, 3.0, 7.5)), func() -> void:
			k.carve(PackedVector2Array([Vector2(-0.22, 0.0), Vector2(0.22, 0.0), Vector2(0.34, 2.3), Vector2(0.0, 2.9), Vector2(-0.34, 2.3)]), 0.10, [RED, GOLD, BLUE, GOLD, RED][i], (i - 2) * 0.12, Kit.Stuff.PAINT, true))
	k.inside(C.turned(Vector3(0, 1.0, 4.4), 0.0), func() -> void:       # the prince's cabin
		C.hut(k, 2.5, 2.4, 1.6, 4.1, {"paint": RED, "second": GOLD, "base": 0.10, "plinth": false, "head": "crane", "size": 0.8, "r": 0.12, "hang": 0.4, "over": 0.5, "back": 0.4, "wide": 0.24, "medal": 0})
		k.inside(C.turned(Vector3.ZERO, PI), func() -> void: C.door(k, Vector3(0, 0.1, 1.33), BLUE, 0.8, 1.35, GOLD)))
	# mast, yard and sail
	k.beam(Vector3(0, 0.2, -0.8), Vector3(0, 12.6, -0.8), 0.19, k.tint(Kit.LOGWOOD), 10, Kit.Stuff.LOG, 0.10)
	k.beam(Vector3(-4.0, 11.0, -0.95), Vector3(4.0, 11.0, -0.95), 0.11, k.tint(Kit.DARK), 8)
	var sail := func(i: int, j: int) -> Vector3:
		var u := i / 9.0 * 2.0 - 1.0
		var v := j / 6.0
		return Vector3(u * (3.8 - v * 0.35), 10.85 - v * 7.2, -1.08 - 2.0 * sin(v * PI * 0.85 + 0.15) * (1.0 - u * u * 0.55))
	for i in 9:
		k._part += 1
		var c: Color = RED if i % 2 == 0 else GOLD * 0.95
		for j in 6:
			var q := [sail.call(i, j), sail.call(i + 1, j), sail.call(i + 1, j + 1), sail.call(i, j + 1)]
			var hem := j == 5
			var uv := [Vector2(i * 0.25, 0.504), Vector2(i * 0.25 + 0.25, 0.504), Vector2(i * 0.25 + 0.25, 0.746), Vector2(i * 0.25, 0.746)] if hem else []
			k.quad(q[0], q[1], q[2], q[3], GOLD if hem else c, Kit.Stuff.FRIEZE if hem else Kit.Stuff.CLOTH, [], uv)
			k.quad(q[1], q[0], q[3], q[2], (GOLD if hem else c) * 0.85, Kit.Stuff.CLOTH)
	k.inside(Transform3D(Basis(Y, PI), Vector3(0, 7.4, -3.12)), func() -> void: C.disc(k, Vector3.ZERO, 1.25, GOLD * 1.2, 0, 0.03))
	for s: float in [-1.0, 1.0]:
		for z: float in [-3.4, 1.4]:
			k.beam(Vector3(0, 12.0, -0.8), Vector3(s * 1.95, 1.5, z), 0.028, P.ROPE, 4, Kit.Stuff.WICKER, -1.0, false)
	k.beam(Vector3(0, 12.2, -0.8), Vector3(0, 8.2, -8.0), 0.028, P.ROPE, 4, Kit.Stuff.WICKER, -1.0, false)
	k.beam(Vector3(0, 12.2, -0.8), Vector3(0, 4.6, 7.4), 0.028, P.ROPE, 4, Kit.Stuff.WICKER, -1.0, false)
	k.inside(C.turned(Vector3(0, 12.6, -0.8), PI / 2), func() -> void:       # a pennant
		k.carve(PackedVector2Array([Vector2(0, 0.0), Vector2(0, -0.5), Vector2(-1.9, -0.30), Vector2(-1.3, -0.22), Vector2(-1.9, -0.05)]), 0.02, BLUE, 0.0, Kit.Stuff.CLOTH, true))
	k.beam(Vector3(1.2, 1.4, 7.0), Vector3(1.5, -1.4, 7.6), 0.09, Kit.DARK, 6)       # the rudder
	k.box(Vector3(1.5, -0.8, 7.62), Vector3(0.10, 1.3, 0.6), k.tint(Kit.DARK), Kit.Stuff.BOARDS)
	V.crate(k, Vector3(0.6, 0.65, 1.6), 0.8, 0.2)
	C.barrel(k, Vector3(-0.8, 0.65, 1.9), 0.32, 0.85)
	C.sack(k, Vector3(0.0, 0.65, 2.4), 0.65)
