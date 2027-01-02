class_name Carpenter extends RefCounted
## The parts every building is put together from: log walls, steep roofs with sweeping eaves, dormers, tent towers,
## porches, galleries, carved gables, posts with faces. Fronts look along +z, y = 0 is the ground.

const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK


static func turned(at: Vector3, angle := 0.0) -> Transform3D:
	return Transform3D(Basis(Y, angle), at)


# --- walls -------------------------------------------------------------------

## Four log walls with crossing corners. w and d are measured between the crossings. Returns where the gable goes on.
static func walls(k: Kit, w: float, d: float, h: float, base := 0.0, color := Kit.LOGWOOD, r := 0.17) -> float:
	var a := Vector3(w * 0.5, 0, d * 0.5)
	if k.far:
		k._part += 1
		var o := Vector3(0, base, 0)
		var u := Vector3(0, h, 0)
		for f: Array in [[-1, 1, 1, 1], [1, 1, 1, -1], [1, -1, -1, -1], [-1, -1, -1, 1]]:
			var p := Vector3(a.x * f[0] * 1.03, 0, a.z * f[1] * 1.03) + o
			var q := Vector3(a.x * f[2] * 1.03, 0, a.z * f[3] * 1.03) + o
			k.quad(p + u, q + u, q, p, color, Kit.Stuff.LOGS)
		return base + h
	var step := r * 1.84
	var y := base + r
	while y < base + h:
		var c := k.tint(color, 0.13)
		for s: float in [-1.0, 1.0]:
			var over := 0.34 + k.rng.randf_range(-0.07, 0.07)
			k.beam(Vector3(-a.x - over, y, s * a.z), Vector3(a.x + over, y, s * a.z), r, k.tint(c, 0.07), 8, Kit.Stuff.LOG, -1.0, true, Vector3(0, 0, -s))
			k.beam(Vector3(s * a.x, y + step * 0.5, -a.z - over), Vector3(s * a.x, y + step * 0.5, a.z + over), r, k.tint(c, 0.07), 8, Kit.Stuff.LOG, -1.0, true, Vector3(-s, 0, 0))
		y += step
	return y - r


## The log triangle under a roof. outline runs from the eave (x, y) to the ridge (0, y), wall is where it starts.
static func gable(k: Kit, half: float, y0: float, y1: float, z: float, out: float, color := Kit.LOGWOOD, r := 0.17) -> void:
	if k.far:
		k._part += 1
		var l := Vector3(-half * out, y0 - 0.1, z)
		var t := Vector3(0, y1, z)
		var e := Vector3(half * out, y0 - 0.1, z)
		k.quad(l, t, t, e, color, Kit.Stuff.LOGS, [], [Vector2(-half, 0), Vector2(0, y0 - y1), Vector2(0, y0 - y1), Vector2(half, 0)])
		return
	var y := y0 + r
	while y < y1 - 0.25:
		var x := half * (y1 - y) / (y1 - y0) - 0.10
		k.beam(Vector3(-x, y, z), Vector3(x, y, z), r, k.tint(color, 0.13), 8, Kit.Stuff.LOG, -1.0, false, Vector3(0, 0, -out))
		y += r * 1.84


## Log walls with six or eight corners, for towers.
static func drum(k: Kit, sides: int, r: float, y0: float, y1: float, color := Kit.LOGWOOD, log_r := 0.16) -> void:
	var y := y0 + log_r
	var row := 0
	if k.far:
		k._part += 1
	for i in sides if k.far else 0:
		var a := _corner(sides, i + 1, r)
		var b := _corner(sides, i, r)
		k.quad(a + Y * y1, b + Y * y1, b + Y * y0, a + Y * y0, color, Kit.Stuff.LOGS)
	while y < y1 and not k.far:
		var c := k.tint(color, 0.13)
		for i in sides:
			var a := _corner(sides, i + 1, r)
			var b := _corner(sides, i, r)
			var over := (b - a).normalized() * k.rng.randf_range(0.16, 0.26)
			var mid := (a + b) * 0.5
			var up := Y * (y + (log_r * 0.92 if i % 2 else 0.0))
			k.beam(a - over + up, b + over + up, log_r, k.tint(c, 0.06), 7, Kit.Stuff.LOG, -1.0, true, -mid.normalized())
		y += log_r * 1.84
		row += 1


static func _corner(sides: int, i: int, r: float) -> Vector3:
	var a := TAU * (i + 0.5) / sides
	return Vector3(cos(a), 0, sin(a)) * r


## A foot of field stones; it reaches into the ground so houses do not float on a slope.
static func plinth(k: Kit, w: float, d: float, h := 0.35, color := Kit.STONE, deep := 1.4) -> void:
	k._part += 1
	var a := Vector2(w * 0.5, d * 0.5)
	var b := a + Vector2(0.10, 0.10) * (1.0 + h)
	for f: Array in [[-1, 1, 1, 1], [1, 1, 1, -1], [1, -1, -1, -1], [-1, -1, -1, 1]]:
		var p := Vector2(f[0], f[1])
		var q := Vector2(f[2], f[3])
		var tp := Vector3(a.x * p.x, h, a.y * p.y)
		var tq := Vector3(a.x * q.x, h, a.y * q.y)
		k.quad(tp, tq, Vector3(b.x * q.x, -deep, b.y * q.y), Vector3(b.x * p.x, -deep, b.y * p.y), color, Kit.Stuff.WALL)
		if not k.far:
			var n := maxi(int(tp.distance_to(tq) / 0.62), 1)
			for i in n:
				var m := tp.lerp(tq, (i + 0.5) / n)
				k.blob(Vector3(m.x, h - 0.10, m.z), Vector3(0.62, 0.34, 0.50) * k.rng.randf_range(0.75, 1.15), k.tint(color, 0.16), Kit.Stuff.ROCK, 0.14, 3, 6)
	k.quad(Vector3(-a.x, h, -a.y), Vector3(a.x, h, -a.y), Vector3(a.x, h, a.y), Vector3(-a.x, h, a.y), color * 0.8, Kit.Stuff.WALL)


# --- roofs -------------------------------------------------------------------

## A saddle roof with its ridge along z. The eaves sweep out. Returns the outline from the eave to the ridge, for the trim.
static func saddle(k: Kit, half: float, eave: float, ridge: float, z0: float, z1: float, color := Kit.SHINGLE, stuff := Kit.Stuff.SHINGLE, sweep := 0.07, snowed := true) -> Array[Vector2]:
	var line: Array[Vector2] = [Vector2(half, eave), Vector2(half * 0.66, eave + (ridge - eave) * (0.34 - sweep)), Vector2(0, ridge)]
	for s: float in [-1.0, 1.0]:
		var za := z1 if s > 0.0 else z0
		var zb := z0 if s > 0.0 else z1
		for i in 2:
			var p := line[i]
			var q := line[i + 1]
			var a := Vector3(s * p.x, p.y, za)
			var b := Vector3(s * p.x, p.y, zb)
			var c := Vector3(s * q.x, q.y, zb)
			var d := Vector3(s * q.x, q.y, za)
			k.slope(a, b, c, d, color, stuff)
			var under := Vector3(0, -0.07, 0)
			k.quad(b + under, a + under, d + under, c + under, Kit.DARK * 0.8, Kit.Stuff.BOARDS)
			if snowed:
				k.snow(a, b, c, d)
		k.icicles(Vector3(s * half, eave - 0.03, z0), Vector3(s * half, eave - 0.03, z1))
		if not k.far:
			for p: Vector2 in [line[0] * Vector2(0.93, 1) + Vector2(0, 0.10), line[1] + Vector2(0, -0.06)]:
				k.beam(Vector3(s * p.x, p.y - 0.12, z1 - 1.0), Vector3(s * p.x, p.y - 0.12, z1 + 0.06), 0.09, k.tint(Kit.DARK), 6)
	if stuff == Kit.Stuff.THATCH:
		k.beam(Vector3(0, ridge + 0.12, z0 + 0.05), Vector3(0, ridge + 0.12, z1 - 0.05), 0.24, color, 7, stuff)
	else:
		var laid := stuff in [Kit.Stuff.TILE, Kit.Stuff.IRON]       # tiles and sheets go over the ridge, no log lies on it
		k.beam(Vector3(0, ridge + 0.05, z0 - 0.12), Vector3(0, ridge + 0.05, z1 + (0.02 if laid else 0.16)), 0.13, color * 0.92 if laid else k.tint(Kit.DARK), 7, stuff if laid else Kit.Stuff.LOG)
	return line


## A roof that leans on a wall: a, b the eave from left to right seen from outside, up the way to the wall.
static func lean_to(k: Kit, a: Vector3, b: Vector3, up: Vector3, color := Kit.SHINGLE, stuff := Kit.Stuff.SHINGLE) -> void:
	k.slope(a, b, b + up, a + up, color, stuff)
	var under := Vector3(0, -0.07, 0)
	k.quad(b + under, a + under, a + up + under, b + up + under, Kit.DARK * 0.8, Kit.Stuff.BOARDS)
	k.snow(a, b, b + up, a + up, 0.30)
	k.icicles(a, b)


## A roof round a body with four sides, from the wide rim to the narrow one.
static func skirt(k: Kit, w0: float, d0: float, y0: float, w1: float, d1: float, y1: float, color := Kit.SHINGLE, stuff := Kit.Stuff.SHINGLE) -> void:
	for f: Array in [[-1, 1, 1, 1], [1, 1, 1, -1], [1, -1, -1, -1], [-1, -1, -1, 1]]:
		var a := Vector3(w0 * 0.5 * f[0], y0, d0 * 0.5 * f[1])
		var b := Vector3(w0 * 0.5 * f[2], y0, d0 * 0.5 * f[3])
		var c := Vector3(w1 * 0.5 * f[2], y1, d1 * 0.5 * f[3])
		var d := Vector3(w1 * 0.5 * f[0], y1, d1 * 0.5 * f[1])
		k.slope(a, b, c, d, color, stuff)
		k.quad(b - Y * 0.07, a - Y * 0.07, d - Y * 0.07, c - Y * 0.07, Kit.DARK * 0.8, Kit.Stuff.BOARDS)
		k.snow(a, b, c, d, 0.32)
		k.icicles(a, b)


## A tent roof over any number of corners, drawn in at the waist. r1 leaves room for a lantern on top.
static func tent(k: Kit, sides: int, r: float, y0: float, y1: float, color := Kit.SHINGLE, stuff := Kit.Stuff.SHINGLE, r1 := 0.05) -> void:
	var line: Array[Vector2] = [Vector2(r, y0), Vector2(lerpf(r1, r, 0.66), y0 + (y1 - y0) * 0.20), Vector2(r1, y1)]
	for j in 2:
		for i in sides:
			var a := _corner(sides, i + 1, line[j].x) + Y * line[j].y
			var b := _corner(sides, i, line[j].x) + Y * line[j].y
			var c := _corner(sides, i, line[j + 1].x) + Y * line[j + 1].y
			var d := _corner(sides, i + 1, line[j + 1].x) + Y * line[j + 1].y
			k.slope(a, b, c, d, color, stuff)
			k.snow(a, b, c, d, 0.26)
			if j == 0:
				k.quad(b - Y * 0.07, a - Y * 0.07, d - Y * 0.07, c - Y * 0.07, Kit.DARK * 0.8, Kit.Stuff.BOARDS)
				k.icicles(a, b)


## A small steep gable standing out of a roof, with a window in it. The front looks along +z.
static func dormer(k: Kit, at: Vector3, w: float, h: float, deep: float, paint: Color, head := "") -> void:
	k.inside(turned(at), func() -> void:
		var x := w * 0.5
		var top := h + w * 0.95
		k._part += 1
		for s: float in [-1.0, 1.0]:
			var p := Vector3(s * x, 0, 0)
			var q := p - Z * deep
			if s > 0.0:
				k.quad(p + Y * h, q + Y * h, q, p, Kit.LOGWOOD, Kit.Stuff.LOGS)
			else:
				k.quad(q + Y * h, p + Y * h, p, q, Kit.LOGWOOD, Kit.Stuff.LOGS)
		k.quad(Vector3(-x, h, 0), Vector3(x, h, 0), Vector3(x, -0.3, 0), Vector3(-x, -0.3, 0), Kit.LOGWOOD, Kit.Stuff.LOGS)
		k.quad(Vector3(-x, h, 0), Vector3(0, top, 0), Vector3(0, top, 0), Vector3(x, h, 0), Kit.LOGWOOD, Kit.Stuff.LOGS, [], [Vector2(-x, 0), Vector2(0, h - top), Vector2(0, h - top), Vector2(x, 0)])
		var line := saddle(k, x + 0.32, h - 0.42, top + 0.12, -deep, 0.34, Kit.SHINGLE, Kit.Stuff.SHINGLE, 0.03)
		trim(k, line, 0.36, paint, 0, 0.20)
		window(k, Vector3(0, h * 0.52, 0.02), paint, w * 0.34, h * 0.5, false)
		if head != "":
			finial(k, Vector3(0, top + 0.12, 0.30), head, 0.62, paint))


# --- carvings ----------------------------------------------------------------

## Carved boards along a gable, a sun hanging from the peak.
static func trim(k: Kit, line: Array[Vector2], z: float, paint: Color, strip := 0, wide := 0.30, medal := -1) -> void:
	for i in line.size() - 1:
		var p := line[i]
		var q := line[i + 1]
		var down := Vector3(0, -wide * 0.12, 0)
		k.frieze(Vector3(-p.x, p.y, z) + down, Vector3(-q.x, q.y, z) + down, wide, Z, paint, strip, 0.07)
		k.frieze(Vector3(q.x, q.y, z) + down, Vector3(p.x, p.y, z) + down, wide, Z, paint, strip, 0.07)
	var peak: Vector2 = line[-1]
	if medal >= 0:
		k.box(Vector3(0, peak.y - wide * 1.1, z + 0.05), Vector3(wide * 0.8, wide * 2.2, 0.06), paint, Kit.Stuff.PAINT)
		disc(k, Vector3(0, peak.y - wide * 2.3, z + 0.06), wide * 1.35, paint, medal)
	if not k.far:
		for s: float in [-1.0, 1.0]:       # the lower ends curl up
			var e := line[0]
			for j in 4:
				var a0 := -0.9 + j * 0.75
				var c := Vector3(s * (e.x + 0.02), e.y + wide * 0.35, z)
				var r := wide * 0.52
				k.beam(c + Vector3(s * sin(a0) * r, -cos(a0) * r, 0), c + Vector3(s * sin(a0 + 0.75) * r, -cos(a0 + 0.75) * r, 0), wide * 0.13, paint, 5, Kit.Stuff.PAINT, -1.0, false)


## A round carved picture. which: 0 sun face, 1 cranes, 2 stag, 3 mammoth.
static func disc(k: Kit, at: Vector3, r: float, paint: Color, which := 0, deep := 0.08) -> void:
	k._part += 1
	if k.far and r < 0.35:
		return
	var n := 6 if k.far else 18
	var mid := Vector2(which % 2, which / 2) * 0.5 + Vector2(0.25, 0.25)
	var m := k.vert(at + Z * deep, Z, paint, mid, Kit.Stuff.MEDAL)
	for i in n + 1:
		var u := Vector2.from_angle(TAU * i / n)
		k.vert(at + Vector3(u.x, u.y, 0) * r + Z * deep, Z, paint, mid + Vector2(u.x, -u.y) * 0.243, Kit.Stuff.MEDAL)
		if i > 0:
			k.link(m, m + 1 + i, m + i)
	if not k.far:
		k.beam(at, at + Z * (deep - 0.004), r * 1.03, paint, 16, Kit.Stuff.PAINT, -1.0, false)


const HEADS := {
	"horse": [-0.28, -0.15, 0.10, -0.15, 0.24, 0.22, 0.34, 0.46, 0.60, 0.36, 0.72, 0.46, 0.68, 0.62, 0.46, 0.80, 0.40, 0.98, 0.32, 0.86, 0.22, 1.00, 0.14, 0.82, 0.02, 0.86, -0.02, 0.68, -0.14, 0.66, -0.12, 0.46, -0.24, 0.40, -0.18, 0.20],
	"deer": [-0.20, -0.15, 0.12, -0.15, 0.24, 0.35, 0.50, 0.36, 0.60, 0.46, 0.52, 0.58, 0.32, 0.68, 0.40, 0.90, 0.62, 0.98, 0.72, 1.20, 0.56, 1.06, 0.44, 1.02, 0.50, 1.34, 0.36, 1.08, 0.22, 0.74, 0.12, 1.02, 0.10, 1.36, 0.00, 1.10, -0.16, 1.22, -0.06, 0.98, 0.06, 0.62, -0.10, 0.30],
	"crane": [-0.18, -0.15, 0.10, -0.15, 0.08, 0.40, 0.24, 0.78, 0.98, 0.66, 0.32, 0.96, 0.14, 1.04, -0.02, 0.94, -0.10, 0.60, -0.14, 0.30],
	"cock": [-0.05, -0.15, 0.09, -0.15, 0.09, 0.08, 0.24, 0.16, 0.36, 0.34, 0.38, 0.56, 0.36, 0.66, 0.44, 0.58, 0.48, 0.68, 0.46, 0.74, 0.62, 0.76, 0.48, 0.84, 0.48, 0.92, 0.54, 1.04, 0.42, 0.99, 0.38, 1.10, 0.31, 0.99, 0.22, 1.06, 0.22, 0.93, 0.16, 0.84, 0.10, 0.62, -0.04, 0.48, -0.16, 0.52, -0.20, 0.76, -0.34, 0.98, -0.52, 1.04, -0.42, 0.92, -0.62, 0.90, -0.72, 0.76, -0.54, 0.78, -0.72, 0.60, -0.70, 0.44, -0.54, 0.54, -0.56, 0.34, -0.40, 0.34, -0.28, 0.16, -0.05, 0.08],
	"owl": [-0.14, -0.15, 0.14, -0.15, 0.16, 0.0, 0.34, 0.06, 0.44, 0.34, 0.40, 0.62, 0.34, 0.78, 0.42, 1.04, 0.20, 0.94, 0.0, 0.98, -0.20, 0.94, -0.42, 1.04, -0.34, 0.78, -0.40, 0.62, -0.44, 0.34, -0.34, 0.06, -0.16, 0.0]}


## What stands on a roof: a pair of heads, antlers, a spear leaf or a bird.
static func finial(k: Kit, at: Vector3, kind: String, size: float, paint: Color) -> void:
	match kind:
		"": pass
		"antler": antlers(k, at, size, paint)
		"spear": spear(k, at, size, paint)
		"cock", "owl": _head(k, at, kind, size, paint, 1.0)
		_:
			for s: float in [-1.0, 1.0]:
				_head(k, at + Vector3(s * 0.06 * size, 0, s * 0.04), kind, size, paint, s)


static func _head(k: Kit, at: Vector3, kind: String, size: float, paint: Color, s: float) -> void:
	var o := PackedVector2Array()
	var p: Array = HEADS[kind]
	for i in range(0, p.size(), 2):
		o.append(Vector2(p[i], p[i + 1]) * size)
	k.inside(Transform3D(Basis.from_scale(Vector3(s, 1, 1)), at), func() -> void: k.carve(o, 0.11 * size + 0.02, paint, 0.0, Kit.Stuff.PAINT, true))
	if kind == "owl" and not k.far:       # an owl without eyes is only a box with ears
		var z := (0.055 * size + 0.012)
		for x: float in [-0.17, 0.17]:
			var eye := at + Vector3(x, 0.72, 0) * size
			k.beam(eye - Z * z, eye + Z * z, 0.145 * size, Color(0.90, 0.85, 0.72), 14, Kit.Stuff.PAINT)
			k.beam(eye - Z * (z + 0.01), eye + Z * (z + 0.01), 0.065 * size, Color(0.07, 0.05, 0.04), 10, Kit.Stuff.PAINT)


static func antlers(k: Kit, at: Vector3, size: float, paint: Color) -> void:
	k.beam(at - Y * 0.1, at + Y * size * 0.75, 0.06 * size + 0.015, paint, 6, Kit.Stuff.PAINT, 0.03 * size, false)
	for s: float in [-1.0, 1.0]:
		for j in 3:
			var foot := at + Y * size * (0.10 + 0.25 * j)
			var bend := foot + Vector3(s * (0.42 - 0.09 * j), 0.13, 0) * size
			var tip := bend + Vector3(s * 0.10, 0.36 - 0.05 * j, 0) * size
			k.beam(foot, bend, 0.045 * size, paint, 5, Kit.Stuff.PAINT, 0.036 * size, false)
			k.beam(bend, tip, 0.036 * size, paint, 5, Kit.Stuff.PAINT, 0.008, false)
			k.beam(foot.lerp(bend, 0.55), foot.lerp(bend, 0.55) + Vector3(s * 0.05, 0.24, 0) * size, 0.028 * size, paint, 4, Kit.Stuff.PAINT, 0.006, false)


static func spear(k: Kit, at: Vector3, size: float, paint: Color) -> void:
	k.lathe(at, [Vector2(0.05, -0.2) * size, Vector2(0.05, 0.10) * size, Vector2(0.13, 0.18) * size, Vector2(0.05, 0.28) * size, Vector2(0.04, 0.55) * size, Vector2(0.10, 0.64) * size, Vector2(0.09, 0.78) * size, Vector2(0.0, 1.25) * size], paint, Kit.Stuff.PAINT, 7)
	for i in 4:
		var d := Vector3.RIGHT.rotated(Y, TAU * i / 4.0 + 0.4)
		k.beam(at + Y * size * 0.34, at + (d * 0.24 + Y * 0.52) * size, 0.03 * size, paint, 4, Kit.Stuff.PAINT, 0.022 * size, false)
		k.beam(at + (d * 0.24 + Y * 0.52) * size, at + (d * 0.16 + Y * 0.72) * size, 0.022 * size, paint, 4, Kit.Stuff.PAINT, 0.005, false)


## A row of small carved flames along a ridge.
static func comb(k: Kit, y: float, z0: float, z1: float, paint: Color, size := 0.34) -> void:
	k._part += 1
	var n := maxi(int((z1 - z0) / (size * 1.05)), 1)
	k.inside(turned(Vector3(0, y, 0), -PI / 2), func() -> void:
		if k.far:
			k.quad(Vector3(z0, size * 0.7, 0), Vector3(z1, size * 0.7, 0), Vector3(z1, 0, 0), Vector3(z0, 0, 0), paint, Kit.Stuff.PAINT)
			k.quad(Vector3(z1, size * 0.7, 0), Vector3(z0, size * 0.7, 0), Vector3(z0, 0, 0), Vector3(z1, 0, 0), paint, Kit.Stuff.PAINT)
			return
		for i in n:
			var x := z0 + (i + 0.5) * (z1 - z0) / n
			k.carve(PackedVector2Array([Vector2(x - 0.48 * size, -0.06), Vector2(x + 0.48 * size, -0.06), Vector2(x + 0.34 * size, 0.28 * size), Vector2(x + 0.50 * size, 0.62 * size), Vector2(x + 0.16 * size, 0.50 * size), Vector2(x, size), Vector2(x - 0.16 * size, 0.50 * size), Vector2(x - 0.50 * size, 0.62 * size), Vector2(x - 0.34 * size, 0.28 * size)]), 0.06, paint, 0.0, Kit.Stuff.PAINT, true))


# --- windows, doors, porches -------------------------------------------------

## A window in a wall that looks along +z, with a carved frame.
static func window(k: Kit, at: Vector3, paint: Color, w := 0.62, h := 0.78, shutters := true, crown := true) -> void:
	k.plate(at + Z * 0.05, X * w, Y * h, Color(0.85, 0.62, 0.32), Kit.Stuff.GLASS, Rect2(at.x, at.y, w, h))
	if k.far:
		k.plate(at + Z * 0.035, X * (w + (0.9 if shutters else 0.3)), Y * (h + 0.34), paint, Kit.Stuff.PAINT, Rect2(0, 0, w, h))
		return
	k.box(at + Z * 0.08, Vector3(0.045, h, 0.05), Kit.CUT)
	k.box(at + Vector3(0, h * 0.08, 0.08), Vector3(w, 0.045, 0.05), Kit.CUT)
	for s: float in [-1.0, 1.0]:
		k.box(at + Vector3(s * (w * 0.5 + 0.05), 0, 0.09), Vector3(0.12, h + 0.10, 0.12), paint, Kit.Stuff.PAINT)
		if shutters:
			var c := at + Vector3(s * (w * 0.5 + 0.32), 0, 0.06)
			k.box(c, Vector3(0.40, h, 0.05), k.tint(paint, 0.05) * 0.9, Kit.Stuff.PAINT)
			k.plate(c + Z * 0.032, X * 0.38, Y * (h * 0.9), paint, Kit.Stuff.FRIEZE, Rect2(0.0, 0.254, 0.125, 0.242))
	k.box(at + Vector3(0, -h * 0.5 - 0.07, 0.12), Vector3(w + 0.40, 0.11, 0.20), k.tint(paint, 0.05), Kit.Stuff.PAINT)
	if crown:
		var y := at.y + h * 0.5
		var x := at.x
		var o := PackedVector2Array([Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.56, 0.16), Vector2(0.40, 0.22), Vector2(0.34, 0.12), Vector2(0.20, 0.22), Vector2(0.12, 0.42), Vector2(0.0, 0.56), Vector2(-0.12, 0.42), Vector2(-0.20, 0.22), Vector2(-0.34, 0.12), Vector2(-0.40, 0.22), Vector2(-0.56, 0.16)])
		for i in o.size():
			o[i] = Vector2(x + o[i].x * (w + 0.30), y + 0.02 + o[i].y * (0.45 + w * 0.5))
		k.carve(o, 0.07, paint, at.z + 0.11)
		disc(k, Vector3(x, y + 0.02 + 0.24 * (0.45 + w * 0.5), at.z + 0.10), 0.085, paint, 0, 0.06)


static func door(k: Kit, at: Vector3, paint: Color, w := 0.95, h := 1.9, second := Kit.OXBLOOD) -> void:
	k.quad(at + Vector3(-w * 0.5, h, 0.05), at + Vector3(w * 0.5, h, 0.05), at + Vector3(w * 0.5, 0, 0.05), at + Vector3(-w * 0.5, 0, 0.05), paint, Kit.Stuff.BOARDS, [], [Vector2(0, 0), Vector2(0, w), Vector2(h, w), Vector2(h, 0)])
	if k.far:
		return
	for y: float in [0.32, h - 0.42]:
		k.box(at + Vector3(0, y, 0.075), Vector3(w * 0.92, 0.08, 0.03), Kit.IRON, Kit.Stuff.IRON)
	k.plate(at + Vector3(0, h * 0.52, 0.062), X * w * 0.72, Y * 0.36, second, Kit.Stuff.FRIEZE, Rect2(0.125, 0.254, 0.25, 0.242))
	k.beam(at + Vector3(w * 0.34, h * 0.36, 0.07), at + Vector3(w * 0.34, h * 0.36, 0.13), 0.05, Kit.IRON, 8, Kit.Stuff.IRON)
	for s: float in [-1.0, 1.0]:
		var c := at + Vector3(s * (w * 0.5 + 0.10), h * 0.5 + 0.03, 0.08)
		k.box(c, Vector3(0.20, h + 0.08, 0.16), second, Kit.Stuff.PAINT)
		k.plate(c + Z * 0.085, X * 0.19, Y * (h + 0.05), second, Kit.Stuff.BRAID, Rect2(0, 0, 1, h * 1.3))
	k.box(at + Vector3(0, h + 0.13, 0.09), Vector3(w + 0.56, 0.20, 0.20), second, Kit.Stuff.PAINT)
	k.frieze(at + Vector3(-w * 0.5 - 0.27, h + 0.13, 0.17), at + Vector3(w * 0.5 + 0.27, h + 0.13, 0.17), 0.19, Z, second, 3, 0.03)


## Wooden steps going down along +z from height rise.
static func steps(k: Kit, at: Vector3, w: float, rise: float) -> float:
	var n := maxi(ceili(rise / 0.19), 1)
	for i in n:
		k.box(at + Vector3(0, rise - i * rise / n - 0.05, i * 0.27 + 0.14), Vector3(w, 0.08, 0.32), k.tint(Kit.OLD))
	for s: float in [-1.0, 1.0]:
		k.beam(at + Vector3(s * (w * 0.5 - 0.06), rise - 0.12, 0), at + Vector3(s * (w * 0.5 - 0.06), -0.1, n * 0.27), 0.08, Kit.DARK, 5, Kit.Stuff.LOG, -1.0, false)
	return n * 0.27


## A turned post.
static func post(k: Kit, foot: Vector3, h: float, paint: Color, r := 0.10) -> void:
	k.lathe(foot, [Vector2(r * 1.3, 0), Vector2(r * 1.3, h * 0.10), Vector2(r * 0.8, h * 0.14), Vector2(r * 1.15, h * 0.32), Vector2(r * 0.75, h * 0.48), Vector2(r * 1.15, h * 0.66), Vector2(r * 0.8, h * 0.84), Vector2(r * 1.3, h * 0.88), Vector2(r * 1.3, h)], paint, Kit.Stuff.PAINT, 8)


static func railing(k: Kit, a: Vector3, b: Vector3, paint: Color, h := 0.80) -> void:
	k.box((a + b) * 0.5 + Y * h, Vector3(a.distance_to(b), 0.09, 0.11), paint, Kit.Stuff.PAINT, Basis(Y, -atan2(b.z - a.z, b.x - a.x)))
	if k.far:
		return
	var n := maxi(int(a.distance_to(b) / 0.21), 1)
	var turn := Basis(Y, -atan2(b.z - a.z, b.x - a.x))
	for i in n + 1:
		k.box(a.lerp(b, float(i) / n) + Y * h * 0.5, Vector3(0.095, h, 0.035), k.tint(Kit.HONEY, 0.1), Kit.Stuff.PLANK, turn)


## A covered landing before a door: deck at height rise, two or four posts, a gable of its own, steps down to the front.
static func porch(k: Kit, at: Vector3, w: float, deep: float, rise: float, paint: Color, second: Color, medal := 0, roof_h := 2.35) -> void:
	k.inside(turned(at), func() -> void:
		var x := w * 0.5
		k.box(Vector3(0, rise - 0.06, deep * 0.5), Vector3(w, 0.12, deep), Kit.OLD, Kit.Stuff.BOARDS)
		if rise > 0.45:
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(s * (x - 0.1), -0.6, deep - 0.12), Vector3(s * (x - 0.1), rise, deep - 0.12), 0.13, Kit.DARK, 7)
				railing(k, Vector3(s * x, rise, 0.1), Vector3(s * x, rise, deep - 0.1), second)
		for s: float in [-1.0, 1.0]:
			post(k, Vector3(s * (x - 0.10), rise, deep - 0.12), roof_h, second)
		k.beam(Vector3(-x - 0.15, rise + roof_h, deep - 0.12), Vector3(x + 0.15, rise + roof_h, deep - 0.12), 0.10, Kit.DARK, 6)
		var top := rise + roof_h + w * 0.52
		var line := saddle(k, x + 0.42, rise + roof_h - 0.12, top, -0.3, deep + 0.30, Kit.SHINGLE, Kit.Stuff.SHINGLE, 0.04)
		k.carve(PackedVector2Array([Vector2(-x - 0.2, rise + roof_h + 0.05), Vector2(x + 0.2, rise + roof_h + 0.05), Vector2(0, top - 0.10)]), 0.05, paint, deep + 0.10)
		disc(k, Vector3(0, rise + roof_h + w * 0.20, deep + 0.10), w * 0.155, second, medal)
		trim(k, line, deep + 0.33, paint, 0, 0.22)
		steps(k, Vector3(0, 0, deep), w * 0.8, rise))


## A gallery along a wall that looks along +z: deck, carved front, posts up to a roof. from and to are x.
static func gallery(k: Kit, from: float, to: float, y: float, z: float, deep: float, h: float, paint: Color, second: Color, strip := 1) -> void:
	k.box(Vector3((from + to) * 0.5, y - 0.06, z + deep * 0.5), Vector3(to - from, 0.12, deep), Kit.OLD, Kit.Stuff.BOARDS)
	var n := maxi(int((to - from) / 1.5), 1)
	for i in n + 1:
		var x := lerpf(from + 0.08, to - 0.08, float(i) / n)
		k.beam(Vector3(x, y - 0.75, z), Vector3(x, y - 0.10, z + deep - 0.1), 0.07, Kit.DARK, 5, Kit.Stuff.LOG, -1.0, false)
		post(k, Vector3(x, y, z + deep - 0.08), h, second, 0.075)
	k.frieze(Vector3(from, y + 0.30, z + deep), Vector3(to, y + 0.30, z + deep), 0.52, Z, paint, strip, 0.06)
	k.box(Vector3((from + to) * 0.5, y + 0.64, z + deep), Vector3(to - from + 0.1, 0.08, 0.13), second, Kit.Stuff.PAINT)


## A steep-roofed log house, the body of most buildings. Options: paint, second, head, strip, medal, logs, roof, over, back, sweep, base, comb.
static func hut(k: Kit, w: float, d: float, h: float, ridge: float, o := {}) -> Array[Vector2]:
	var paint: Color = o.get("paint", Kit.OXBLOOD)
	var logs: Color = o.get("logs", Kit.LOGWOOD)
	var base: float = o.get("base", 0.25)
	var over: float = o.get("over", 0.85)
	var hang: float = o.get("hang", 0.80)
	var r: float = o.get("r", 0.17)
	var first := k.body.is_empty()
	if first:
		k.body = o.merged({"at": k.at, "w": w, "d": d, "h": h, "ridge": ridge, "base": base, "paint": paint, "logs": logs}, true)
	if o.get("plinth", true):
		plinth(k, w + 0.30, d + 0.30, base)
	var on := walls(k, w, d, h, base, logs, r)
	var top := base + h
	var slope := (ridge - top) / (w * 0.5)
	for s: float in [-1.0, 1.0]:
		gable(k, w * 0.5 + 0.06, on, ridge - 0.12, s * d * 0.5, s, logs, r)
	var line := saddle(k, w * 0.5 + hang, top - hang * slope * 0.62, ridge, -d * 0.5 - o.get("back", 0.55), d * 0.5 + over, o.get("shade", Kit.SHINGLE), o.get("roof", Kit.Stuff.SHINGLE), o.get("sweep", 0.06))
	var signed := first and "g" in k.look       # its owner has the front carved anew, see AnnexPlans
	if first:
		k.body.line = line
	trim(k, line, d * 0.5 + over + 0.04, paint, o.get("strip", 0), o.get("wide", 0.30), -1 if signed else o.get("medal", 0))
	k.inside(Transform3D(Basis(Y, PI), Vector3.ZERO), func() -> void: trim(k, line, d * 0.5 + o.get("back", 0.55) + 0.04, paint, 0, 0.24))
	finial(k, Vector3(0, ridge + 0.08, d * 0.5 + over + 0.06), "" if signed else o.get("head", "horse"), o.get("size", 0.9), paint)
	if o.get("comb", false):
		comb(k, ridge + 0.14, -d * 0.5 - 0.3, d * 0.5 + over - 0.3, paint)
	return line


## A smoke hood on a roof.
static func chimney(k: Kit, at: Vector3, h := 1.0, paint := Kit.OXBLOOD, w := 0.52) -> void:
	k.box(at + Y * h * 0.5, Vector3(w, h, w), Kit.OLD, Kit.Stuff.BOARDS)
	k.box(at + Y * (h + 0.04), Vector3(w + 0.18, 0.08, w + 0.18), paint, Kit.Stuff.PAINT)
	k.inside(turned(at + Y * (h + 0.30)), func() -> void:
		for s: float in [-1.0, 1.0]:
			for q: float in [-1.0, 1.0]:
				k.box(Vector3(s * w * 0.42, -0.10, q * w * 0.42), Vector3(0.07, 0.32, 0.07), Kit.DARK)
		skirt(k, w + 0.34, w + 0.34, 0.02, 0.06, 0.06, 0.42))


# --- things in the yard ------------------------------------------------------

static func woodpile(k: Kit, at: Vector3, columns: int, rows: int, length := 0.9, angle := 0.0) -> void:
	if k.taken(at):
		return
	k.inside(turned(at, angle), func() -> void:
		if k.far:
			k.box(Vector3(columns * 0.13, rows * 0.11, 0), Vector3(columns * 0.27, rows * 0.22, length), Kit.OLD, Kit.Stuff.LOGS)
			return
		for r in rows:
			for c in columns - (r % 2):
				var l := length * k.rng.randf_range(0.88, 1.06)
				var p := Vector3((c + 0.5 * (r % 2)) * 0.25 + 0.12, 0.12 + r * 0.205, k.rng.randf_range(-0.04, 0.04))
				k.beam(p - Z * l * 0.5, p + Z * l * 0.5, k.rng.randf_range(0.10, 0.125), k.tint(Color(0.66, 0.58, 0.50), 0.16), 6, [Kit.Stuff.BIRCH, Kit.Stuff.BARK, Kit.Stuff.LOG][k.rng.randi() % 3]))


static func barrel(k: Kit, at: Vector3, r := 0.30, h := 0.8, open := false) -> void:
	if k.taken(at):
		return
	k.lathe(at, [Vector2(r * 0.80, 0), Vector2(r * 0.95, h * 0.25), Vector2(r, h * 0.5), Vector2(r * 0.95, h * 0.75), Vector2(r * 0.80, h)] + ([Vector2(r * 0.74, h), Vector2(r * 0.74, h * 0.8), Vector2(0, h * 0.8)] if open else [Vector2(r * 0.76, h * 0.96), Vector2(0, h * 0.96)]), k.tint(Kit.HONEY), Kit.Stuff.PLANK, 11)
	if k.far:
		return
	for y: float in [0.12, 0.30, 0.70, 0.88]:
		var q := r * (0.80 + 0.20 * sin(y * PI)) + 0.012
		k.lathe(at, [Vector2(q, h * y - 0.03), Vector2(q, h * y + 0.03)], Kit.IRON, Kit.Stuff.IRON, 11)


static func basket(k: Kit, at: Vector3, r := 0.28, h := 0.36, full := Color(0, 0, 0, 0), stuff := Kit.Stuff.ROCK) -> void:
	if k.taken(at):
		return
	k.lathe(at, [Vector2(r * 0.7, 0), Vector2(r * 0.95, h * 0.6), Vector2(r, h), Vector2(r * 0.9, h), Vector2(r * 0.85, h * 0.7), Vector2(0, h * 0.7)], k.tint(Color(0.66, 0.50, 0.33)), Kit.Stuff.WICKER, 9)
	if full.a > 0.0 and not k.far:
		for i in 9:
			var a := TAU * i / 7.0
			var q := r * (0.55 if i < 7 else 0.15)
			k.blob(at + Vector3(cos(a) * q, h * (0.92 if i < 7 else 1.12), sin(a) * q), Vector3.ONE * r * 0.62, k.tint(full, 0.12), stuff, 0.06, 3, 6)


static func sack(k: Kit, at: Vector3, size := 0.55, color := Color(0.72, 0.62, 0.46)) -> void:
	if k.taken(at):
		return
	k.blob(at + Y * size * 0.52, Vector3(size, size * 1.25, size * 0.85), k.tint(color), Kit.Stuff.CLOTH, 0.05, 5, 8)
	k.lathe(at + Y * size * 1.05, [Vector2(size * 0.16, 0), Vector2(size * 0.10, size * 0.08), Vector2(size * 0.20, size * 0.22)], color, Kit.Stuff.CLOTH, 7)


static func pot(k: Kit, at: Vector3, r := 0.2, h := 0.36, color := Color(0.62, 0.38, 0.25)) -> void:
	if k.taken(at):
		return
	k.lathe(at, [Vector2(r * 0.55, 0), Vector2(r * 0.95, h * 0.35), Vector2(r, h * 0.55), Vector2(r * 0.66, h * 0.85), Vector2(r * 0.80, h), Vector2(r * 0.66, h * 0.97), Vector2(0, h * 0.7)], k.tint(color, 0.12), Kit.Stuff.CLAY, 10)


static func table(k: Kit, at: Vector3, w := 1.5, d := 0.75, h := 0.78, angle := 0.0) -> void:
	if k.taken(at):
		return
	k.inside(turned(at, angle), func() -> void:
		k.box(Vector3(0, h - 0.04, 0), Vector3(w, 0.07, d), k.tint(Kit.HONEY), Kit.Stuff.BOARDS)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * w * 0.38, h * 0.5 - 0.04, 0), Vector3(0.08, h, d * 0.8), Kit.DARK))


static func bench(k: Kit, at: Vector3, w := 1.4, angle := 0.0) -> void:
	if k.taken(at):
		return
	k.inside(turned(at, angle), func() -> void:
		k.beam(Vector3(-w * 0.5, 0.40, 0), Vector3(w * 0.5, 0.40, 0), 0.13, k.tint(Kit.OLD), 7)
		for s: float in [-0.35, 0.35]:
			k.beam(Vector3(s * w, 0, 0), Vector3(s * w, 0.36, 0), 0.10, Kit.DARK, 6))


## A frame of poles with things hanging from it. what: fish, pelt, yarn, cloth, herb.
static func rack(k: Kit, at: Vector3, length: float, what: String, angle := 0.0, h := 1.75) -> void:
	if k.taken(at):
		return
	k.inside(turned(at, angle), func() -> void:
		for x: float in [-length * 0.5, length * 0.5]:
			for s: float in [-0.32, 0.32]:
				k.beam(Vector3(x, 0, s), Vector3(x, h + 0.12, -s * 0.15), 0.045, Kit.OLD, 5)
		k.beam(Vector3(-length * 0.5 - 0.2, h, 0), Vector3(length * 0.5 + 0.2, h, 0), 0.045, Kit.OLD, 5)
		if k.far:
			k.quad(Vector3(-length * 0.5, h, 0), Vector3(length * 0.5, h, 0), Vector3(length * 0.5, h * 0.55, 0), Vector3(-length * 0.5, h * 0.55, 0), Kit.OLD, Kit.Stuff.CLOTH)
			return
		var x := -length * 0.5 + 0.18
		while x < length * 0.5 - 0.08:
			x += 0.02
			match what:
				"fish":
					k.carve(_moved([-0.075, -0.42, 0, -0.62, 0.075, -0.42, 0.03, -0.14, 0.085, -0.02, -0.085, -0.02, -0.03, -0.14], Vector2(x, h)), 0.05, k.tint(Color(0.60, 0.60, 0.58), 0.15), k.rng.randf_range(-0.04, 0.04), Kit.Stuff.FUR, true)
					x += 0.20
				"pelt":
					k.carve(_moved([-0.40, 0.0, -0.13, -0.10, 0.13, -0.10, 0.40, 0.0, 0.30, -0.50, 0.42, -1.05, 0.14, -0.95, 0.0, -1.25, -0.14, -0.95, -0.42, -1.05, -0.30, -0.50], Vector2(x + 0.35, h - 0.04)), 0.05, k.tint([Color(0.52, 0.32, 0.18), Color(0.60, 0.57, 0.53), Color(0.34, 0.24, 0.18), Color(0.70, 0.45, 0.24)][k.rng.randi() % 4], 0.1), 0.0, Kit.Stuff.FUR, true)
					x += 0.98
				"yarn", "herb":
					var c: Color = [Color(0.78, 0.72, 0.60), Kit.OXBLOOD, Color(0.36, 0.44, 0.52), Kit.GOLD][k.rng.randi() % 4] if what == "yarn" else Color(0.36, 0.42, 0.20)
					k.lathe(Vector3(x, h - 0.62, 0), [Vector2(0.03, 0), Vector2(0.10, 0.08), Vector2(0.07, 0.45), Vector2(0.03, 0.62)], k.tint(c), Kit.Stuff.CLOTH, 6)
					x += 0.24
				_:
					var c: Color = [Color(0.88, 0.84, 0.74), Color(0.88, 0.84, 0.74), Kit.OXBLOOD, Color(0.34, 0.42, 0.52)][k.rng.randi() % 4]
					var w := k.rng.randf_range(0.6, 0.9)
					var drop := k.rng.randf_range(0.9, 1.35)
					var bulge := k.rng.randf_range(0.03, 0.09)
					for back: float in [1.0, -1.0]:
						var l := Vector3(x + (0.0 if back > 0.0 else w), h + 0.02, 0)
						var r := Vector3(x + (w if back > 0.0 else 0.0), h + 0.02, 0)
						var out := Vector3(0, 0, bulge)
						k.quad(l, r, r - Y * drop + out, l - Y * drop + out, c, Kit.Stuff.WOVEN if c.r > 0.8 else Kit.Stuff.CLOTH, [Z * back, Z * back, Z * back, Z * back], [Vector2(l.x, 0), Vector2(r.x, 0), Vector2(r.x, drop), Vector2(l.x, drop)])
					x += w + 0.12
		k.box(Vector3(0, 0.02, 0), Vector3(length, 0.04, 0.05), Kit.OLD))


static func _moved(p: Array, by: Vector2) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in range(0, p.size(), 2):
		o.append(Vector2(p[i], p[i + 1]) + by)
	return o


## A wattle hurdle from a to b.
static func hurdle(k: Kit, a: Vector3, b: Vector3, h := 0.95, posts := true) -> void:
	k._part += 1
	var side := (b - a).normalized().cross(Y) * 0.04
	var l := a.distance_to(b)
	k.quad(a + Y * h + side, b + Y * h + side, b + side, a + side, Color(0.52, 0.42, 0.32), Kit.Stuff.WICKER)
	k.quad(b + Y * h - side, a + Y * h - side, a - side, b - side, Color(0.52, 0.42, 0.32), Kit.Stuff.WICKER)
	if k.far or not posts:
		return
	var n := maxi(roundi(l / 0.75), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		k.beam(p - Y * 0.3, p + Y * (h + k.rng.randf_range(0.06, 0.28)), 0.05, k.tint(Kit.OLD, 0.12), 5)


## A rail fence of split poles.
static func rails(k: Kit, a: Vector3, b: Vector3, h := 1.05) -> void:
	var n := maxi(roundi(a.distance_to(b) / 2.0), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		k.beam(p - Y * 0.4, p + Y * h, 0.075, k.tint(Kit.OLD, 0.14), 6)
	for y: float in [0.34, 0.66, 0.94]:
		for i in n:
			k.beam(a.lerp(b, float(i) / n) + Y * (y * h + k.rng.randf_range(-0.05, 0.05)), a.lerp(b, float(i + 1) / n) + Y * (y * h + k.rng.randf_range(-0.05, 0.05)), 0.05, k.tint(Kit.OLD, 0.14), 5)


## Pointed stakes from a to b.
static func stakes(k: Kit, a: Vector3, b: Vector3, h := 2.2, r := 0.13) -> void:
	if k.far:
		k._part += 1
		k.quad(a + Y * h, b + Y * h, b, a, Kit.OLD, Kit.Stuff.LOGS, [], [Vector2(0, 0), Vector2(0, a.distance_to(b)), Vector2(h, a.distance_to(b)), Vector2(h, 0)])
		k.quad(b + Y * h, a + Y * h, a, b, Kit.OLD, Kit.Stuff.LOGS, [], [Vector2(0, 0), Vector2(0, a.distance_to(b)), Vector2(h, a.distance_to(b)), Vector2(h, 0)])
		return
	var n := maxi(roundi(a.distance_to(b) / (r * 1.9)), 1)
	for i in n:
		k.stake(a.lerp(b, (i + 0.5) / n) - Y * 0.4, h * k.rng.randf_range(0.92, 1.08) + 0.4, r * k.rng.randf_range(0.88, 1.1), k.tint(Kit.OLD, 0.15), 6)


## A post with a carved face: a bearded god, an owl or a plain pointed hat. Looks along +z.
static func idol(k: Kit, at: Vector3, h: float, r: float, paint: Color, kind := "god") -> void:
	k.inside(turned(at), func() -> void:
		k.beam(Vector3(0, -0.5, 0), Vector3(0, h * 0.62, 0), r, Kit.OLD, 10, Kit.Stuff.LOG, r * 0.94, false)
		k.lathe(Vector3(0, h * 0.30, 0), [Vector2(r * 1.02, 0), Vector2(r * 1.10, 0.05), Vector2(r * 1.10, h * 0.10), Vector2(r * 1.02, h * 0.10 + 0.05)], paint, Kit.Stuff.PAINT, 10)
		if not k.far:
			k.plate(Vector3(0, h * 0.18, r * 1.01), X * r * 1.2, Y * h * 0.22, paint, Kit.Stuff.FRIEZE, Rect2(0.125, 0.254, 0.125, 0.242))
		k.lathe(Vector3(0, h * 0.62, 0), [Vector2(r * 0.94, 0), Vector2(r * 1.05, h * 0.05), Vector2(r * 1.08, h * 0.16), Vector2(r * 0.98, h * 0.22), Vector2(r * 1.25, h * 0.235), Vector2(r * 1.20, h * 0.26), Vector2(r * 0.75, h * 0.33), Vector2(0.0, h * 0.40)], Kit.OLD, Kit.Stuff.LOG, 10)
		if k.far:
			return
		var y := h * 0.76
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * r * 0.40, y + r * 0.42, r * 0.98), Vector3(r * 0.60, r * 0.17, r * 0.28), Kit.OLD * 0.95, Kit.Stuff.LOG, Basis(Z, s * -0.18))
			if kind == "owl":
				disc(k, Vector3(s * r * 0.42, y + r * 0.12, r * 0.92), r * 0.32, paint, 0, 0.06)
			else:
				k.blob(Vector3(s * r * 0.38, y + r * 0.14, r * 0.98), Vector3(r * 0.32, r * 0.18, r * 0.18), Color(0.10, 0.08, 0.07), Kit.Stuff.LOG, 0.0, 3, 6)
		k.carve(_moved([-r * 0.13, 0, r * 0.13, 0, r * 0.07, r * 0.52, -r * 0.07, r * 0.52], Vector2(0, y - r * 0.35)), r * 0.35, Kit.OLD, r * 1.05, Kit.Stuff.LOG)
		if kind == "god":
			var o := [-r * 0.62, r * 0.10, 0, -r * 0.05, r * 0.62, r * 0.10, r * 0.55, -r * 0.7, r * 0.28, -r * 1.25, 0, -r * 1.7, -r * 0.28, -r * 1.25, -r * 0.55, -r * 0.7]
			k.carve(_moved(o, Vector2(0, y - r * 0.45)), r * 0.28, Kit.OLD * 1.1, r * 0.98, Kit.Stuff.LOG)
			k.box(Vector3(0, y - r * 0.72, r * 1.14), Vector3(r * 0.42, r * 0.10, r * 0.06), Color(0.16, 0.10, 0.08)))


## A clinker hull along z, bow at -z. Water line at y = 0.
static func hull(k: Kit, length: float, w: float, depth: float, color: Color, rise: float) -> void:
	var n := 5 if k.far else 12
	var strakes := 2 if k.far else 5
	var ring := func(i: int, s: int) -> Vector3:
		var t := float(i) / n * 2.0 - 1.0
		var slim := pow(maxf(1.0 - pow(absf(t), 2.6), 0.0), 0.7)
		var a := float(s) / strakes
		return Vector3(w * 0.5 * slim * sin(a * PI * 0.5), -depth * 0.45 + depth * pow(a, 1.2) + rise * t * t * (0.4 + a), t * length * 0.5)
	for s in strakes:
		var c := k.tint(color, 0.12)
		k._part += 1
		for i in n:
			for side: float in [-1.0, 1.0]:
				var flip := Vector3(side, 1, 1)
				var lap := Vector3(side * 0.025, 0, 0)
				var a: Vector3 = ring.call(i, s) * flip + lap
				var b: Vector3 = ring.call(i + 1, s) * flip + lap
				var d: Vector3 = ring.call(i, s + 1) * flip
				var e: Vector3 = ring.call(i + 1, s + 1) * flip
				var o := i * length / n
				var uv := [Vector2(o, s * 0.3), Vector2(o + length / n, s * 0.3), Vector2(o + length / n, s * 0.3 + 0.28), Vector2(o, s * 0.3 + 0.28)]
				if side > 0.0:
					k.quad(a, b, e, d, c, Kit.Stuff.PLANK, [], uv)
					k.quad(b, a, d, e, c * 0.7, Kit.Stuff.PLANK, [], uv)
				else:
					k.quad(b, a, d, e, c, Kit.Stuff.PLANK, [], uv)
					k.quad(a, b, e, d, c * 0.7, Kit.Stuff.PLANK, [], uv)
	k._part += 1
	for i in n:
		for side: float in [-1.0, 1.0]:
			k.beam(ring.call(i, strakes) * Vector3(side, 1, 1), ring.call(i + 1, strakes) * Vector3(side, 1, 1), 0.05, Kit.HONEY, 5, Kit.Stuff.PLANK, -1.0, false)
			k._part -= 1


## Planks on piles. y = 0 is the deck.
static func deck(k: Kit, w: float, z0: float, z1: float, deep := 4.0) -> void:
	var z := z0 + 0.6
	while z < z1:
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * w * 0.5, -deep, z), Vector3(s * w * 0.5, 0.45 + k.rng.randf_range(-0.12, 0.25), z), 0.14, k.tint(Kit.OLD, 0.14), 7)
		k.beam(Vector3(-w * 0.5 - 0.2, -0.2, z), Vector3(w * 0.5 + 0.2, -0.2, z), 0.11, k.tint(Kit.DARK), 6)
		z += 2.2
	if k.far:
		k.box(Vector3(0, -0.05, (z0 + z1) * 0.5), Vector3(w, 0.1, z1 - z0), Kit.OLD, Kit.Stuff.BOARDS)
		return
	z = z0
	while z < z1:
		var b := k.rng.randf_range(0.20, 0.30)
		k.box(Vector3(k.rng.randf_range(-0.06, 0.06), -0.05 + k.rng.randf_range(-0.012, 0.012), z + b * 0.5), Vector3(w + k.rng.randf_range(-0.05, 0.25), 0.07, b - 0.022), k.tint(Kit.OLD, 0.16))
		z += b
