class_name Mason extends RefCounted
## What houses of stone are put together from: walls in level courses, round arches, blind arcades, domes on drums,
## roofs of tiles and painted pictures. Fronts look along +z and y = 0 is the ground, like in Carpenter.

const C := preload("res://src/world/carpenter.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const LIME := Color(0.88, 0.83, 0.72)
const CHALK := Color(0.93, 0.90, 0.83)       # whitewash
const GREY := Color(0.64, 0.62, 0.58)
const BRICK := Color(0.70, 0.37, 0.26)
const TILE := Color(0.76, 0.37, 0.22)
const LEAD := Color(0.40, 0.43, 0.46)
const COPPER := Color(0.34, 0.56, 0.49)
const LEAF := Color(0.97, 0.70, 0.26)        # gold, beaten thin
const GLAZE := Color(0.15, 0.50, 0.55)
const WATER := Color(0.16, 0.27, 0.27)
const HEWN := Kit.Stuff.HEWN
const PLASTER := Kit.Stuff.CLAY
const METAL := Kit.Stuff.IRON


# --- walls -------------------------------------------------------------------

## One face of a wall from a to b (left to right seen from outside), h high. The courses run on level round every corner.
static func face(k: Kit, a: Vector3, b: Vector3, h: float, color := LIME, stuff := HEWN) -> void:
	k._part += 1
	var l := a.distance_to(b)
	k.quad(a + Y * h, b + Y * h, b, a, color, stuff, [], [Vector2(0, -a.y - h), Vector2(l, -a.y - h), Vector2(l, -a.y), Vector2(0, -a.y)])


## Four walls round the origin and a lid, if anyone can look down on it.
static func block(k: Kit, w: float, d: float, y0: float, y1: float, color := LIME, stuff := HEWN, lid := false) -> void:
	var a := Vector2(w, d) * 0.5
	for f: Array in [[-1, 1, 1, 1], [1, 1, 1, -1], [1, -1, -1, -1], [-1, -1, -1, 1]]:
		face(k, Vector3(a.x * f[0], y0, a.y * f[1]), Vector3(a.x * f[2], y0, a.y * f[3]), y1 - y0, color, stuff)
	if lid:
		k.quad(Vector3(-a.x, y1, -a.y), Vector3(a.x, y1, -a.y), Vector3(a.x, y1, a.y), Vector3(-a.x, y1, a.y), color * 0.9, Kit.Stuff.SLABS)


## A wall that goes round: r at the foot, r1 at the top.
static func round_wall(k: Kit, at: Vector3, r: float, h: float, color := LIME, stuff := HEWN, sides := 16, r1 := -1.0, part := TAU, lid := false) -> void:
	k._part += 1
	r1 = r if r1 < 0.0 else r1
	if k.far:
		sides = mini(sides, 8)
	var i0 := k._v.size()
	for i in sides + 1:
		var a := part * i / sides
		var d := Vector3(cos(a), 0, sin(a))
		k.vert(at + d * r1 + Y * h, d + Y * (r - r1) / h, color, Vector2(-a * r, -at.y - h), stuff)
		k.vert(at + d * r, d + Y * (r - r1) / h, color, Vector2(-a * r, -at.y), stuff)
	for i in sides:
		var q := i0 + i * 2
		k.link(q, q + 1, q + 3)
		k.link(q, q + 3, q + 2)
	if lid:
		k.lathe(at + Y * h, [Vector2(r1, 0), Vector2(0, 0.01)], color * 0.9, Kit.Stuff.SLABS, sides)


## Places something on each of the four walls of a body: plan(side, length of the wall), z = 0 is its face. 0 front, 1 right, 2 back, 3 left.
static func on_walls(k: Kit, w: float, d: float, plan: Callable, from := 0, to := 3) -> void:
	for q in range(from, to + 1):
		k.inside(C.turned(Vector3.ZERO, q * PI / 2) * C.turned(Vector3(0, 0, (d if q % 2 == 0 else w) * 0.5)), plan.bind(q, w if q % 2 == 0 else d))


## A course of stone that juts out all round a body: between two floors, under the eaves.
static func course(k: Kit, w: float, d: float, y: float, h := 0.20, out := 0.14, color := LIME, stuff := Kit.Stuff.SLABS) -> void:
	on_walls(k, w, d, func(q: int, long: float) -> void: k.box(Vector3(0, y, 0), Vector3(long + (out * 2.0 if q % 2 == 0 else 0.0), h, out * 2.0), color, stuff))


## Large stones at the corners, long and short in turn.
static func quoins(k: Kit, w: float, d: float, y0: float, y1: float, color := LIME) -> void:
	if k.far:
		return
	var n := maxi(roundi((y1 - y0) / 0.46), 1)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for i in n:
				var long := Vector2(0.62, 0.36) if i % 2 else Vector2(0.36, 0.62)
				k.box(Vector3(sx * (w * 0.5 + 0.045 - long.x * 0.5), lerpf(y0, y1, (i + 0.5) / n), sz * (d * 0.5 + 0.045 - long.y * 0.5)), Vector3(long.x, (y1 - y0) / n - 0.035, long.y), k.tint(color, 0.07), HEWN)


static func buttress(k: Kit, at: Vector3, w: float, deep: float, h: float, color := LIME, stuff := HEWN) -> void:
	k.inside(C.turned(at), func() -> void:
		for step: Array in [[0.0, 0.58, 1.0], [0.58, 1.0, 0.62]]:
			var out: float = deep * step[2]
			k.inside(C.turned(Vector3(0, 0, out * 0.5)), func() -> void: block(k, w, out, h * step[0], h * step[1], color, stuff))
			var y: float = h * step[1]
			var x := w * 0.5 + 0.05
			k.quad(Vector3(-x, y + out * 0.55, 0), Vector3(x, y + out * 0.55, 0), Vector3(x, y - 0.03, out + 0.07), Vector3(-x, y - 0.03, out + 0.07), LEAD, METAL))


## What an archer hides behind: square teeth on top of a wall from a to b, standing at the height of a.
static func merlons(k: Kit, a: Vector3, b: Vector3, thick := 0.42, color := LIME, stuff := HEWN, each := 1.35, h := 0.85) -> void:
	var n := maxi(roundi(a.distance_to(b) / each), 1)
	var turn := Basis(Y, -atan2(b.z - a.z, b.x - a.x))
	k.box((a + b) * 0.5 + Y * 0.18, Vector3(a.distance_to(b), 0.40, thick), color, stuff, turn)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		k.box(p + Y * (0.36 + h * 0.5), Vector3(each * 0.58, h, thick), k.tint(color, 0.06), stuff, turn)
		k.box(p + Y * (0.38 + h), Vector3(each * 0.64, 0.09, thick + 0.10), color * 0.92, Kit.Stuff.SLABS, turn)


# --- arches ------------------------------------------------------------------

## The outline of an opening with a round head, its foot at the origin; point > 0 draws the head up to a tip.
## First the left and the right foot, then over the top from right to left.
static func arch(w: float, h: float, point := 0.0, n := 10) -> PackedVector2Array:
	var r := w * 0.5
	var o := PackedVector2Array([Vector2(-r, 0), Vector2(r, 0)])
	for i in n + 1:
		var c := cos(PI * i / n)
		o.append(Vector2(c * r, h - r * (1.0 + point) + r * (1.0 + point) * (sqrt(1.0 - c * c) if point == 0.0 else pow(1.0 - pow(absf(c), 1.5), 0.66))))
	return o


## The ring of stones round such an opening. wide is how broad it is, deep how far it stands out of the wall.
static func ring(k: Kit, w: float, h: float, wide := 0.16, deep := 0.14, color := LIME, point := 0.0, stuff := HEWN, z := 0.0) -> void:
	k._part += 1
	var n := 5 if k.far else 10
	var i := arch(w, h, point, n)
	var o := arch(w + wide * 2.0, h + wide, point, n)
	var f := Z * (z + deep)
	var b := Z * z
	for j in range(1, i.size() - 1):
		var p := Vector3(i[j].x, i[j].y, 0)
		var q := Vector3(i[j + 1].x, i[j + 1].y, 0)
		var r := Vector3(o[j].x, o[j].y, 0)
		var s := Vector3(o[j + 1].x, o[j + 1].y, 0)
		var c := k.tint(color, 0.05)
		k.quad(p + f, q + f, s + f, r + f, c, stuff)
		if not k.far:
			k.quad(r + f, s + f, s + b, r + b, c, stuff)
			k.quad(p + b, q + b, q + f, p + f, c * 0.72, stuff)
	if not k.far:      # the left foot goes straight down
		var l := Vector3(i[0].x, 0, 0)
		var m := Vector3(o[0].x, 0, 0)
		var t := Vector3(i[-1].x, i[-1].y, 0)
		var u := Vector3(o[-1].x, o[-1].y, 0)
		k.quad(u + b, u + f, m + f, m + b, color, stuff)
		k.quad(t + f, t + b, l + b, l + f, color * 0.72, stuff)
	k.quad(Vector3(o[-1].x, o[-1].y, 0) + f, Vector3(i[-1].x, i[-1].y, 0) + f, Vector3(i[0].x, 0, 0) + f, Vector3(o[0].x, 0, 0) + f, color, stuff)


## A window with a round head. at is the middle of the sill.
static func window(k: Kit, at: Vector3, w := 0.5, h := 1.3, frame := LIME, point := 0.0, sill := true) -> void:
	k.inside(C.turned(at), func() -> void:
		k.carve(arch(w, h, point, 4 if k.far else 8), 0.0, Color(0.85, 0.62, 0.32), 0.035, Kit.Stuff.GLASS)
		ring(k, w, h, 0.13 + w * 0.06, 0.12, frame, point)
		if sill and not k.far:
			k.box(Vector3(0, -0.06, 0.10), Vector3(w + 0.46, 0.13, 0.24), frame, Kit.Stuff.SLABS))


## Two windows under one arch, parted by a small column.
static func twin(k: Kit, at: Vector3, w := 1.1, h := 1.6, frame := LIME, point := 0.0) -> void:
	k.inside(C.turned(at), func() -> void:
		ring(k, w, h, 0.17, 0.13, frame, point)
		k.carve(arch(w, h, point, 4 if k.far else 8), 0.0, frame * 0.86, 0.02, PLASTER)
		for s: float in [-1.0, 1.0]:
			k.carve(PackedVector2Array(Array(arch(w * 0.40, h * 0.78, point, 4 if k.far else 7)).map(func(p: Vector2) -> Vector2: return p + Vector2(s * w * 0.25, 0))), 0.0, Color(0.85, 0.62, 0.32), 0.035, Kit.Stuff.GLASS)
		column(k, Vector3(0, 0, 0.09), h * 0.60, 0.055, frame)
		k.box(Vector3(0, -0.07, 0.11), Vector3(w + 0.5, 0.14, 0.26), frame, Kit.Stuff.SLABS))


## A doorway that steps back into the wall; w and h belong to the leaf. over: what is painted above it, see picture().
static func portal(k: Kit, at: Vector3, w: float, h: float, paint: Color, frame := LIME, steps := 3, point := 0.0, over := -1) -> void:
	k.inside(C.turned(at), func() -> void:
		k.carve(arch(w, h, point, 5 if k.far else 10), 0.0, paint, 0.03, Kit.Stuff.BOARDS)
		if over >= 0:
			var r := w * 0.5
			k.carve(PackedVector2Array(Array(arch(w, h, point, 5 if k.far else 10)).slice(2)), 0.0, Color(0.16, 0.24, 0.44), 0.05, Kit.Stuff.PAINT)
			k.box(Vector3(0, h - r * (1.0 + point), 0.06), Vector3(w, 0.14, 0.10), frame, Kit.Stuff.SLABS)
			picture(k, Vector3(0, h - r * (1.0 + point) * 0.52, 0.07), r * 0.84, over)
		if not k.far:
			k.box(Vector3(0, (h - w * 0.5) * 0.5, 0.05), Vector3(0.05, h - w * 0.5, 0.06), Kit.DARK)
			for y: float in [0.2, 0.52, 0.84]:
				for s: float in [-1.0, 1.0]:
					k.box(Vector3(s * w * 0.25, (h - w * 0.5) * y, 0.05), Vector3(w * 0.42, 0.08, 0.05), Kit.IRON, METAL)
		for i in steps:
			ring(k, w + i * 0.44, h + i * 0.22, 0.24, 0.16 + i * 0.16, k.tint(frame, 0.05), point, HEWN)
			if i > 0 and not k.far:
				for s: float in [-1.0, 1.0]:
					column(k, Vector3(s * (w * 0.5 + i * 0.22 - 0.02), 0, 0.08 + i * 0.16), h - w * 0.5 * (1.0 + point), 0.07, frame))


static func column(k: Kit, foot: Vector3, h: float, r := 0.16, color := LIME, stuff := Kit.Stuff.SLABS) -> void:
	k.lathe(foot, [Vector2(r * 1.7, 0), Vector2(r * 1.7, r * 0.7), Vector2(r * 1.1, r * 1.2), Vector2(r, r * 1.8), Vector2(r * 0.92, h - r * 3.2), Vector2(r * 1.1, h - r * 2.8), Vector2(r * 1.75, h - r * 0.9), Vector2(r * 1.75, h)], color, stuff, 8 if r < 0.12 else 10)


## A row of n open arches on columns along x, from y up to y + h. What is above the arches is a wall, deep metres thick.
static func arcade(k: Kit, from: float, to: float, y: float, h: float, z: float, n: int, color := LIME, stuff := HEWN, point := 0.0, deep := 0.44, r := 0.17) -> void:
	var b := (to - from) / n
	var w := b - r * 2.4
	var spring := h - w * 0.5 * (1.0 + point) - 0.34
	for i in n + 1:
		column(k, Vector3(from + i * b, y, z), spring, r, LIME if stuff == Kit.Stuff.BRICK else color)
	for i in n:
		var head := Array(arch(w, h - 0.34, point, 4 if k.far else 8)).slice(2)
		head.reverse()
		var o := PackedVector2Array([Vector2(-b * 0.5, h), Vector2(-b * 0.5, spring)] + head + [Vector2(b * 0.5, spring), Vector2(b * 0.5, h)])
		k.inside(C.turned(Vector3(from + (i + 0.5) * b, y, z)), func() -> void: k.carve(o, deep, k.tint(color, 0.03), 0.0, stuff, true))


## A belt of small blind arches, as the builders of stone churches love them.
static func blind_belt(k: Kit, from: float, to: float, y: float, h := 1.2, each := 0.62, color := LIME) -> void:
	k.box(Vector3((from + to) * 0.5, y + h + 0.07, 0.10), Vector3(to - from, 0.13, 0.24), color, Kit.Stuff.SLABS)
	if k.far:
		return
	var n := maxi(roundi((to - from) / each), 1)
	var b := (to - from) / n
	for i in n + 1:
		k.beam(Vector3(from + i * b, y, 0.07), Vector3(from + i * b, y + h - b * 0.5, 0.07), 0.055, color, 6, Kit.Stuff.SLABS, -1.0, false)
		k.box(Vector3(from + i * b, y - 0.06, 0.09), Vector3(0.18, 0.14, 0.18), color, Kit.Stuff.SLABS)
	for i in n:
		k.inside(C.turned(Vector3(from + (i + 0.5) * b, y + h - b * 0.5 - 0.02, 0)), func() -> void: ring(k, b - 0.12, b * 0.5 - 0.06, 0.07, 0.13, color, 0.0, Kit.Stuff.SLABS))


## The half round gable that ends a vault, with a ring round it. y is where it springs.
static func lunette(k: Kit, x: float, y: float, w: float, z: float, color := LIME, stuff := HEWN, wide := 0.24, point := 0.0) -> void:
	k.inside(C.turned(Vector3(x, y, z)), func() -> void:
		k.carve(arch(w, w * 0.5 * (1.0 + point), point, 6 if k.far else 12), 0.0, color, 0.0, stuff)
		ring(k, w - wide * 2.0, w * 0.5 * (1.0 + point) - wide, wide, 0.16, color, point, Kit.Stuff.SLABS))


## The end of a saddle roof: kind plain, or steps that climb above the tiles.
static func gable(k: Kit, half: float, y0: float, y1: float, z: float, color := LIME, stuff := HEWN, kind := "plain") -> void:
	if kind == "plain":
		k.carve(PackedVector2Array([Vector2(-half, y0), Vector2(half, y0), Vector2(0, y1)]), 0.0, color, z, stuff)
		return
	var n := maxi(roundi((y1 - y0) / 1.05), 2)
	var right: Array[Vector2] = []
	for i in n:
		var x := half * (1.0 - float(i) / n) + 0.10
		right.append(Vector2(x, y0 + (y1 - y0) * i / n + (0.0 if i == 0 else 0.55)))
		right.append(Vector2(x, y0 + (y1 - y0) * (i + 1) / n + 0.55))
	var o := PackedVector2Array([Vector2(-half - 0.10, y0), Vector2(half + 0.10, y0)] + right.slice(1))
	for i in range(right.size() - 1, 0, -1):
		o.append(right[i] * Vector2(-1, 1))
	k.carve(o, 0.40, color, z - 0.16, stuff, true)
	for i in range(1, right.size(), 2):
		for s: float in ([-1.0, 1.0] if i < right.size() - 1 else [0.0]):
			var inner := right[i + 1].x if i + 1 < right.size() else 0.0
			var wide := right[i].x - inner if s != 0.0 else right[i].x * 2.0
			k.box(Vector3(s * (right[i].x + inner) * 0.5, right[i].y + 0.05, z - 0.16), Vector3(wide + 0.14, 0.12, 0.56), LIME, Kit.Stuff.SLABS)


# --- roofs and domes -----------------------------------------------------------

const SHAPES := {
	"helm": [1.0, 0.0, 1.07, 0.10, 1.06, 0.34, 0.95, 0.62, 0.72, 0.88, 0.44, 1.10, 0.18, 1.32, 0.04, 1.54],
	"onion": [0.80, 0.0, 0.98, 0.10, 1.17, 0.36, 1.22, 0.62, 1.10, 0.92, 0.82, 1.20, 0.48, 1.44, 0.21, 1.70, 0.07, 1.98, 0.03, 2.20],
	"bowl": [1.05, 0.0, 1.03, 0.18, 0.96, 0.40, 0.83, 0.61, 0.63, 0.80, 0.37, 0.93, 0.05, 1.0],
	"pear": [0.93, 0.0, 1.03, 0.16, 1.07, 0.40, 1.02, 0.66, 0.87, 0.92, 0.62, 1.16, 0.31, 1.38, 0.04, 1.58],
	"cone": [1.07, -0.04, 0.55, 0.40, 0.03, 0.85],
	"spire": [1.22, -0.05, 0.86, 0.50, 0.46, 1.90, 0.05, 3.60]}


## A roof that turns round its middle, one of SHAPES on a radius of r. Scales and shingles lie in level rows.
static func cap(k: Kit, at: Vector3, r: float, shape: String, color := LEAD, stuff := METAL, sides := 20, tall := 1.0, ribs := 0) -> float:
	k._part += 1
	var o: Array = SHAPES[shape]
	if k.far:
		sides = mini(sides, 5 if r < 0.8 else 8)
	var n := o.size() / 2
	var unit := 1.0 / 2.1 if stuff in [Kit.Stuff.SCALE, Kit.Stuff.SHINGLE] else 1.0
	var i0 := k._v.size()
	var way := 0.0
	for j in n:
		var p := Vector2(o[j * 2], o[j * 2 + 1] * tall) * r
		var before := Vector2(o[maxi(j - 1, 0) * 2], o[maxi(j - 1, 0) * 2 + 1] * tall) * r
		var after := Vector2(o[mini(j + 1, n - 1) * 2], o[mini(j + 1, n - 1) * 2 + 1] * tall) * r
		var steep := (after - before).normalized()
		way += p.distance_to(before)
		for i in sides + 1:
			var a := TAU * i / sides
			var d := Vector3(cos(a), 0, sin(a))
			k.vert(at + d * p.x + Y * p.y, d * steep.y - Y * steep.x, color, Vector2(-a * r, -way) * unit, stuff)
	for j in n - 1:
		for i in sides:
			var q := i0 + j * (sides + 1) + i
			k.link(q, q + 1, q + sides + 2)
			k.link(q, q + sides + 2, q + sides + 1)
	if not k.far:
		for i in ribs:
			var d := Vector3(cos(TAU * (i + 0.5) / ribs), 0, sin(TAU * (i + 0.5) / ribs))
			for j in n - 1:
				k.beam(at + (d * o[j * 2] + Y * o[j * 2 + 1] * tall) * r, at + (d * o[j * 2 + 2] + Y * o[j * 2 + 3] * tall) * r, 0.022 + r * 0.012, color, 4, stuff, -1.0, false)
		for i in sides:       # snow stays where a dome is flat enough
			for j in n - 1:
				if (o[j * 2] - o[j * 2 + 2]) > absf(o[j * 2 + 3] - o[j * 2 + 1]) * tall * 0.75 and r > 0.7:
					var u := Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides))
					var v := Vector3(cos(TAU * (i + 1) / sides), 0, sin(TAU * (i + 1) / sides))
					var low: Vector3 = Y * o[j * 2 + 1] * tall * r
					var high: Vector3 = Y * o[j * 2 + 3] * tall * r
					k.quad(at + v * o[j * 2] * r + low, at + u * o[j * 2] * r + low, at + u * o[j * 2 + 2] * r + high, at + v * o[j * 2 + 2] * r + high, Color(1, 1, 1, 0.16), Kit.Stuff.SNOW, [v, u, u, v])
	return at.y + o[-1] * r * tall


## A dome on a drum with narrow windows. o: wall, stuff (of the drum), roof, metal, head, size of the head, slits, belt (small arches), tall, ribs.
static func dome(k: Kit, at: Vector3, r: float, h: float, shape := "helm", o := {}) -> float:
	var wall: Color = o.get("wall", LIME)
	round_wall(k, at, r, h, wall, o.get("stuff", HEWN), 18 if r > 1.0 else 12)
	var slits: int = o.get("slits", 8)
	for i in slits:
		k.inside(C.turned(at, TAU * i / slits) * C.turned(Vector3(0, 0, r * 0.985)), func() -> void:
			window(k, Vector3(0, h * 0.20, 0), minf(r * 0.24, 0.62), h * 0.58, wall * 1.04, o.get("point", 0.0), false)
			if k.far:
				return
			k.inside(C.turned(Vector3.ZERO, PI / slits) * C.turned(Vector3(0, 0, 0.02 + r * (1.0 - cos(PI / slits)))), func() -> void:
				k.beam(Vector3(0, 0, -0.02), Vector3(0, h * 0.86, -0.02), 0.05 + r * 0.03, wall, 6, Kit.Stuff.SLABS, -1.0, false)))
	k.lathe(at + Y * h * 0.86, [Vector2(r * 1.01, 0), Vector2(r * 1.07, h * 0.03), Vector2(r * 1.07, h * 0.08), Vector2(r * 1.14, h * 0.11), Vector2(r * 1.14, h * 0.14), Vector2(r, h * 0.15)], wall, Kit.Stuff.SLABS, 18 if r > 1.0 else 12)
	var top := cap(k, at + Y * h, r * 1.03, shape, o.get("roof", LEAF), o.get("metal", METAL), 22 if r > 1.0 else 14, o.get("tall", 1.0), o.get("ribs", 0))
	crown_piece(k, Vector3(at.x, top - 0.06, at.z), o.get("head", "cross"), o.get("size", 0.75 + r * 0.42))
	return top


## What stands on top of a dome or a spire: a cross with one, two or three bars, a crescent, a ball, a bird or a spear leaf.
static func crown_piece(k: Kit, at: Vector3, kind: String, h: float, color := LEAF) -> void:
	if kind == "":
		return
	k.lathe(at, [Vector2(h * 0.05, 0), Vector2(h * 0.13, h * 0.08), Vector2(h * 0.13, h * 0.14), Vector2(h * 0.03, h * 0.22)], color, METAL, 8)
	var foot := at + Y * h * 0.20
	match kind:
		"cross", "cross2", "cross3":
			var t := h * 0.072
			k.box(foot + Y * h * 0.5, Vector3(t, h, t), color, METAL)
			k.box(foot + Y * h * 0.66, Vector3(h * 0.56, t, t), color, METAL)
			if kind != "cross":
				k.box(foot + Y * h * 0.84, Vector3(h * 0.28, t, t), color, METAL)
			if kind == "cross3":
				k.box(foot + Y * h * 0.32, Vector3(h * 0.34, t, t), color, METAL, Basis(Z, -0.32))
		"crescent":
			k.beam(foot, foot + Y * h * 0.34, h * 0.028, color, 6, METAL, -1.0, false)
			var o := PackedVector2Array()
			for i in 13:
				var a := lerpf(-PI * 1.30, PI * 0.30, i / 12.0)
				o.append(Vector2(cos(a), sin(a)) * h * 0.27)
			for i in range(12, -1, -1):
				var a := lerpf(-PI * 1.30, PI * 0.30, i / 12.0)
				o.append(Vector2(cos(a), sin(a)) * h * 0.205 + Vector2(0, h * 0.075))
			k.inside(C.turned(foot + Y * h * 0.58), func() -> void: k.carve(o, h * 0.05, color, 0.0, METAL, true))
		"ball":
			for i in 3:
				k.blob(foot + Y * h * [0.10, 0.36, 0.56][i], Vector3.ONE * h * [0.30, 0.22, 0.14][i], color, METAL, 0.0, 6, 10)
			k.beam(foot, foot + Y * h * 0.86, h * 0.022, color, 5, METAL, h * 0.006, false)
		"spear":
			C.spear(k, foot - Y * 0.1, h, color)
		_:
			C.finial(k, foot, kind, h, color)


## A barrel roof with its axis along z: half its width, y where it springs. rise > 1 makes it steep, seams show the sheets it is made of.
static func vault(k: Kit, half: float, y: float, z0: float, z1: float, color := LEAD, stuff := METAL, rise := 1.0, n := 12) -> void:
	k._part += 1
	if k.far:
		n = 6
	for i in n:
		var p: Array[Vector3] = []
		var out: Array[Vector3] = []
		for j in 2:
			var a := PI * (i + j) / n
			p.append(Vector3(cos(a) * half, y + sin(a) * half * rise, 0))
			out.append(Vector3(cos(a) * rise, sin(a), 0))
		var u := half * PI * i / n
		var v := half * PI * (i + 1) / n
		k.quad(p[0] + Z * z1, p[1] + Z * z1, p[1] + Z * z0, p[0] + Z * z0, color, stuff, [out[0], out[1], out[1], out[0]], [Vector2(z1, -u), Vector2(z1, -v), Vector2(z0, -v), Vector2(z0, -u)])
		if i >= n * 0.22 and i < n * 0.78:
			k.snow(p[0] + Z * z1, p[0] + Z * z0, p[1] + Z * z0, p[1] + Z * z1, 0.22)
	if k.far:
		return
	var rolls := maxi(roundi((z1 - z0) / 0.9), 1)
	for r in rolls + 1:
		for i in n:
			var a := PI * i / n
			var b := PI * (i + 1) / n
			var z := lerpf(z0, z1, float(r) / rolls)
			k.beam(Vector3(cos(a) * half, y + sin(a) * half * rise, z), Vector3(cos(b) * half, y + sin(b) * half * rise, z), 0.035, color, 4, stuff, -1.0, false)


## The same with a back like the keel of a ship turned over, the way the old carpenters roofed a fine room; its front is a painted shield.
const KEEL := [1.0, 0.0, 1.13, 0.22, 1.08, 0.52, 0.80, 0.84, 0.46, 1.08, 0.18, 1.34, 0.0, 1.66]
static func keel(k: Kit, half: float, y: float, z0: float, z1: float, color := Kit.SHINGLE, stuff := Kit.Stuff.SCALE, front := Kit.OXBLOOD, which := 0, second := Kit.GOLD) -> void:
	var line: Array[Vector2] = []
	for i in KEEL.size() / 2:
		line.append(Vector2(KEEL[i * 2] * half, y + KEEL[i * 2 + 1] * half))
	for s: float in [-1.0, 1.0]:
		for i in line.size() - 1:
			var a := Vector3(s * line[i].x, line[i].y, z1 if s > 0.0 else z0)
			var b := Vector3(a.x, a.y, z0 if s > 0.0 else z1)
			var d := Vector3(s * line[i + 1].x, line[i + 1].y, a.z)
			var c := Vector3(d.x, d.y, b.z)
			k.slope(a, b, c, d, color, stuff)
			if i >= 2:
				k.snow(a, b, c, d, 0.24)
	var o := PackedVector2Array()
	for p in line:
		o.append(p * Vector2(0.97, 1) - Vector2(0, 0.08))
	for i in range(line.size() - 2, -1, -1):
		o.append(line[i] * Vector2(-0.97, 1) - Vector2(0, 0.08))
	for q: float in [0.0, PI]:
		k.inside(C.turned(Vector3.ZERO, q), func() -> void:
			var z := (z1 if q == 0.0 else -z0) - 0.14
			k.carve(o, 0.0, front, z, Kit.Stuff.PAINT)
			if which >= 0 and q == 0.0:
				C.disc(k, Vector3(0, y + half * 0.55, z + 0.02), half * 0.48, second, which, 0.06)
			for s: float in [-1.0, 1.0]:
				for i in line.size() - 1:
					var a := Vector3(s * line[i].x, line[i].y, z + 0.16)
					var b := Vector3(s * line[i + 1].x, line[i + 1].y, z + 0.16)
					k.beam(a, b, 0.07 + half * 0.016, second, 6, Kit.Stuff.PAINT, -1.0, false))
	k.beam(Vector3(0, line[-1].y, z0 - 0.05), Vector3(0, line[-1].y, z1 + 0.1), 0.09, Kit.DARK, 6)


## A chimney of masonry from y up to y + h.
static func stack(k: Kit, at: Vector3, h: float, w := 0.62, color := BRICK, stuff := Kit.Stuff.BRICK, smokes := 0.45) -> void:
	k.inside(C.turned(at), func() -> void:
		block(k, w, w, 0.0, h, color, stuff)
		k.box(Vector3(0, h + 0.05, 0), Vector3(w + 0.20, 0.14, w + 0.20), LIME, Kit.Stuff.SLABS)
		for s: float in [-1.0, 1.0]:
			k.lathe(Vector3(s * w * 0.22, h + 0.12, 0), [Vector2(0.11, 0), Vector2(0.14, 0.34), Vector2(0.10, 0.34)], TILE, PLASTER, 7)
		if smokes > 0.0:
			k.mark("smoke", Vector3(0, h + 0.5, 0), [smokes]))


## Windows on every floor of a body of stone, none where the door is. o: kind (twin in front), w, h, every (metres from one to the next),
## frame, point, skip (sides without), door (false: the front has windows on the ground floor too), sill (height above the floor).
static func rows(k: Kit, w: float, d: float, base: float, each: float, floors: int, o := {}) -> void:
	on_walls(k, w, d, func(q: int, long: float) -> void:
		if q in o.get("skip", []):
			return
		var n := maxi(int(long / o.get("every", 2.2)), 1)
		for i in floors:
			for j in n:
				var x := (j - (n - 1) * 0.5) * long / n
				if i == 0 and q == 0 and o.get("door", true) and absf(x) < 1.35:
					continue
				var at := Vector3(x, base + i * each + o.get("sill", 0.85), 0)
				if o.get("kind", "") == "twin" and q == 0 and i > 0:
					twin(k, at, 1.0, each * 0.56, o.get("frame", LIME), o.get("point", 0.0))
				else:
					window(k, at, o.get("w", 0.5), o.get("h", 1.2) * (0.8 if i == 0 else 1.0), o.get("frame", LIME), o.get("point", 0.0)))


## A house with walls of stone and a steep roof of tiles, its gable to the front. o: wall, stuff, roof, tiles (the stuff), base, hang, over,
## gable (plain or steps), paint (boards along the gable), quoins, foot. Returns the outline of the roof.
static func house(k: Kit, w: float, d: float, h: float, ridge: float, o := {}) -> Array[Vector2]:
	var wall: Color = o.get("wall", CHALK)
	var stuff: int = o.get("stuff", PLASTER)
	var base: float = o.get("base", 0.6)
	var top := base + h
	var steps: bool = o.get("gable", "plain") == "steps"
	if k.body.is_empty():
		k.body = {"at": k.at, "w": w, "d": d, "h": h, "ridge": ridge, "base": base, "paint": o.get("paint", Kit.OXBLOOD), "second": o.get("second", Kit.TURQUOISE), "logs": wall, "stone": stuff}
	if o.get("plinth", true):
		C.plinth(k, w + 0.24, d + 0.24, base, o.get("foot", Kit.STONE))
	block(k, w, d, base, top, wall, stuff)
	for q in 2:
		k.inside(C.turned(Vector3.ZERO, q * PI), func() -> void: gable(k, w * 0.5, top, ridge - 0.08, d * 0.5, wall, stuff, o.get("gable", "plain")))
	if o.get("quoins", false):
		quoins(k, w, d, base, top, o.get("trim", LIME))
	var hang: float = o.get("hang", 0.45)
	var over: float = -0.30 if steps else o.get("over", 0.45)
	var line := C.saddle(k, w * 0.5 + hang, top - hang * (ridge - top) / (w * 0.5), ridge, -d * 0.5 - over, d * 0.5 + over, o.get("roof", TILE), o.get("tiles", Kit.Stuff.TILE), 0.0)
	if o.has("paint") and not steps:
		for q in 2:
			k.inside(C.turned(Vector3.ZERO, q * PI), func() -> void: C.trim(k, line, d * 0.5 + over + 0.04, o.paint, o.get("strip", 0), 0.26, -1))
	return line


# --- pictures ------------------------------------------------------------------

## What is painted on the sheet: 0-3 people under an arch, 4 tiles of stars, 5 a lampstand, 6 a rosette, 7 scales of gold.
const PAINTED := [Rect2(0.018, 0.010, 0.214, 0.475), Rect2(0.268, 0.010, 0.214, 0.475), Rect2(0.518, 0.010, 0.214, 0.475), Rect2(0.768, 0.010, 0.214, 0.475),
	Rect2(0.002, 0.752, 0.246, 0.246), Rect2(0.2535, 0.7535, 0.243, 0.243), Rect2(0.512, 0.762, 0.226, 0.226), Rect2(0.752, 0.757, 0.246, 0.241)]


## One of them, h high, in the middle of at, looking along +z.
static func picture(k: Kit, at: Vector3, h: float, which: int) -> void:
	var r: Rect2 = PAINTED[which]
	if which == 6:       # the rosette is round
		k._part += 1
		var n := 8 if k.far else 20
		var mid := k.vert(at, Z, Color.WHITE, r.get_center(), Kit.Stuff.FRESCO)
		for i in n + 1:
			var u := Vector2.from_angle(TAU * i / n)
			k.vert(at + Vector3(u.x, u.y, 0) * h * 0.5, Z, Color.WHITE, r.get_center() + Vector2(u.x, -u.y) * r.size.x * 0.5, Kit.Stuff.FRESCO)
			if i > 0:
				k.link(mid, mid + 1 + i, mid + i)
		return
	k.plate(at, X * h * r.size.x / r.size.y, Y * h, Color.WHITE, Kit.Stuff.FRESCO, r)


## A painted band from a to b, left to right seen from outside. which: 0 vines with birds, 1 a plait.
static func band(k: Kit, a: Vector3, b: Vector3, h: float, out: Vector3, which := 0) -> void:
	var along := b - a
	k.plate((a + b) * 0.5 + out * 0.02, along, out.cross(along).normalized() * h, Color.WHITE, Kit.Stuff.FRESCO, Rect2(k.rng.randi() % 4 * 0.25, 0.5015 + which * 0.125, along.length() / h * 0.122, 0.122))


## A wall of glazed tiles, w by h, in the middle of at. size is how large one field of stars is.
static func tiled(k: Kit, at: Vector3, w: float, h: float, size := 1.5) -> void:
	var nx := maxi(roundi(w / size), 1)
	var ny := maxi(roundi(h / size), 1)
	for i in nx:
		for j in ny:
			k.plate(at + Vector3(((i + 0.5) / nx - 0.5) * w, ((j + 0.5) / ny - 0.5) * h, 0), X * w / nx, Y * h / ny, Color.WHITE, Kit.Stuff.FRESCO, PAINTED[4])


## Steps of stone going down along +z from height rise.
static func steps(k: Kit, at: Vector3, w: float, rise: float, color := GREY) -> float:
	var n := maxi(ceili(rise / 0.18), 1)
	for i in n:
		var y := rise * (n - i) / n
		k.box(at + Vector3(0, y * 0.5 - 0.2, i * 0.32 + 0.16), Vector3(w + i * 0.02, y + 0.4, 0.34), k.tint(color, 0.05), Kit.Stuff.SLABS)
	return n * 0.32
