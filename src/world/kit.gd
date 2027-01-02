class_name Kit extends RefCounted
## Builds meshes from logs, boards, shingles, stones and carvings.
## Every part remembers its turn, so a building site can show it going up piece by piece.
## With far = true the same plan gives a few large faces for the distance.

## The first ones are pictures on the sheet made by tools/photos.py, in the same order. The rest is painted by the shader.
enum Stuff { LOG, PLANK, BOARDS, SHINGLE, SCALE, END, PAINT, FRIEZE, MEDAL, WALL, ROCK, CLAY, THATCH, IRON, CLOTH, FUR, BARK, WICKER, BIRCH, MOSS, LOGS, WOVEN, BRAID, SCRATCHED, BRICK, ASHLAR, TILE, FRESCO, HEWN, SLABS, GLASS, SNOW, EMBER, ICE, WATER }

const HONEY := Color(0.76, 0.57, 0.37)
const DARK := Color(0.44, 0.33, 0.25)
const CUT := Color(0.90, 0.73, 0.50)
const OLD := Color(0.60, 0.53, 0.45)
const LOGWOOD := Color(0.64, 0.48, 0.33)
const SHINGLE := Color(0.50, 0.42, 0.35)
const OXBLOOD := Color(0.60, 0.13, 0.09)
const PAINTS: Array[Color] = [OXBLOOD, TURQUOISE, GOLD, Color(0.84, 0.80, 0.70), Color(0.42, 0.50, 0.22), Color(0.62, 0.20, 0.42)]       # what an owner can choose from
const TURQUOISE := Color(0.13, 0.50, 0.50)
const GOLD := Color(0.86, 0.60, 0.20)
const STONE := Color(0.56, 0.54, 0.51)
const STRAW := Color(0.66, 0.56, 0.36)
const IRON := Color(0.30, 0.29, 0.30)
const ROW := 0.34                 # height of a row of shingles

var at := Transform3D.IDENTITY:   # where the next parts go
	set(v):
		at = v
		_mirror = v.basis.determinant() < 0.0
var far := false
var crook := 0.018                # nothing built by hand is quite straight
var marks := {}                   # kind -> [[place, ...]]: where smoke rises, a lamp glows, somebody works
var rng := RandomNumberGenerator.new()
var _mirror := false
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _i := PackedInt32Array()
var _part := 0
var look := ""                    # what has been built on: l and r beside it, u a loft, g a carved gable
var body := {}                    # the first hut or shed of the plan: at, w, d and what it was built with
var half := Vector2.ZERO           # metres from the middle of the plot to its edges
var staged := false               # a great work: all stone first, then all logs, all roofs and in the end the ornament
var stone := false                # ... but one of stone simply grows from below


func _init(from_seed := 1, for_distance := false) -> void:
	rng.seed = from_seed
	far = for_distance


func tint(c: Color, by := 0.08) -> Color:
	var f := 1.0 + rng.randf_range(-by, by)
	return Color(c.r * f, c.g * f * (1.0 + rng.randf_range(-by, by) * 0.3), c.b * f, c.a)


## Runs a piece of the plan in a frame of its own.
func inside(frame: Transform3D, plan: Callable) -> void:
	var old := at
	at = old * frame
	plan.call()
	at = old


func mark(kind: String, p: Vector3, more := []) -> void:
	if not marks.has(kind):
		marks[kind] = []
	marks[kind].append([at * p] + more)


## The ground under the walls of the body, as the whole building sees it.
func ground() -> Rect2:
	var r := Rect2()
	for i in 4:
		var p: Vector3 = body.at * Vector3(body.w * (0.5 if i % 2 else -0.5), 0, body.d * (0.5 if i / 2 else -0.5))
		r = Rect2(p.x, p.z, 0, 0) if i == 0 else r.expand(Vector2(p.x, p.z))
	return r


## Is this place in the yard needed for something that was built on beside the body?
func taken(p: Vector3) -> bool:
	if look == "" or body.is_empty():
		return false
	var g := ground()
	var q := at * p
	return q.z < g.end.y and ("l" in look and q.x < g.position.x or "r" in look and q.x > g.end.x)


func vert(p: Vector3, n: Vector3, color: Color, uv: Vector2, stuff: int) -> int:
	_v.append(at * p)
	_n.append((at.basis * n).normalized())
	_c.append(color)
	_uv.append(uv)
	_uv2.append(Vector2(stuff, _part))
	return _v.size() - 1


## Three corners, clockwise as seen from outside.
func link(a: int, b: int, c: int) -> void:
	_i.append(a)
	_i.append(c if _mirror else b)
	_i.append(b if _mirror else c)


## Corners run clockwise as seen from outside. uv belongs to the corners; without it the grain follows a -> b, in metres.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, stuff := Stuff.PLANK, normals := [], uv := []) -> void:
	var n := (c - a).cross(b - d)
	if n.length_squared() < 1e-12:
		return
	if uv.is_empty():
		var o := Vector2(rng.randf(), rng.randf()) * 9.0
		var l := a.distance_to(b)
		var w := b.distance_to(c)
		uv = [o, o + Vector2(l, 0), o + Vector2(l, w), o + Vector2(0, w)]
	if normals.is_empty():
		normals = [n, n, n, n]
	var i := vert(a, normals[0], color, uv[0], stuff)
	vert(b, normals[1], color, uv[1], stuff)
	vert(c, normals[2], color, uv[2], stuff)
	vert(d, normals[3], color, uv[3], stuff)
	link(i, i + 1, i + 2)
	link(i, i + 2, i + 3)


## A panel seen from outside, right x up points at the viewer. rect is the part of the picture it shows.
func plate(centre: Vector3, right: Vector3, up: Vector3, color: Color, stuff: int, rect := Rect2(0, 0, 1, 1)) -> void:
	_part += 1
	var r := right * 0.5
	var u := up * 0.5
	quad(centre - r + u, centre + r + u, centre + r - u, centre - r - u, color, stuff, [],
		[rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])


## A carved board from a to b (left to right seen from outside). strip: 0 waves, 1 sown fields, 2 deer and cranes, 3 suns.
func frieze(a: Vector3, b: Vector3, height: float, out: Vector3, color: Color, strip := 0, thick := 0.06) -> void:
	var along := b - a
	var up := out.cross(along).normalized() * height
	var o := rng.randi() % 4 * 0.25
	var mid := (a + b) * 0.5
	if not far:
		box(mid, Vector3(along.length(), height, thick), color, Stuff.PAINT, Basis(along.normalized(), up.normalized(), out))
	plate(mid + out * (thick * 0.5 + 0.006), along, up * 0.98, color, Stuff.FRIEZE, Rect2(o, strip * 0.25 + 0.004, along.length() / height * 0.25, 0.242))


## A beam or board, the grain follows the longest side.
func box(centre: Vector3, size: Vector3, color: Color, stuff := Stuff.PLANK, turn := Basis.IDENTITY) -> void:
	_part += 1
	var least := minf(size.x, minf(size.y, size.z))
	var most := maxf(size.x, maxf(size.y, size.z))
	if far and (most < 0.75 or size.x + size.y + size.z - least - most < 0.11):
		return
	var h := size * 0.5
	var p: Array[Vector3] = []
	for i in 8:
		p.append(centre + turn * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	for f: Array in [[2, 3, 7, 6], [1, 0, 4, 5], [6, 7, 5, 4], [3, 2, 0, 1], [2, 6, 4, 0], [7, 3, 1, 5]]:
		var a := p[f[0]]
		var b := p[f[1]]
		var c := p[f[2]]
		var d := p[f[3]]
		if a.distance_squared_to(b) >= b.distance_squared_to(c):
			quad(a, b, c, d, color, stuff)
		else:
			quad(b, c, d, a, color, stuff)


## A round beam from a to b with its year rings at the ends. Faces looking along hide are left out, nobody sees them.
func beam(a: Vector3, b: Vector3, r: float, color: Color, sides := 7, stuff := Stuff.LOG, r2 := -1.0, caps := true, hide := Vector3.ZERO) -> void:
	_part += 1
	if r2 < 0.0:
		r2 = r
	var l := a.distance_to(b)
	if far:
		if maxf(r, r2) < 0.07 or l < 0.8:
			return
		sides = mini(sides, 4)
		caps = false
	var dir := (b - a) / maxf(l, 1e-4)
	var x := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := x.cross(dir)
	var o := rng.randf() * 9.0
	var turn := rng.randf() * TAU
	var k := _v.size()
	var u: Array[Vector3] = []
	for i in sides + 1:
		u.append(x * cos(turn + TAU * i / sides) + y * sin(turn + TAU * i / sides))
		var v := o + r * TAU * i / sides
		vert(a + u[i] * r, u[i], color, Vector2(o, v), stuff)
		vert(b + u[i] * r2, u[i], color, Vector2(o + l, v), stuff)
	for i in sides:
		if hide != Vector3.ZERO and (u[i] + u[i + 1]).dot(hide) > 0.7:
			continue
		var j := k + i * 2
		link(j, j + 2, j + 3)
		link(j, j + 3, j + 1)
	if caps:
		var cut := color.lerp(CUT, 0.45) if stuff in [Stuff.LOG, Stuff.BARK, Stuff.BIRCH, Stuff.PLANK] else color
		var face := Stuff.END if stuff in [Stuff.LOG, Stuff.BARK, Stuff.BIRCH, Stuff.PLANK] else stuff
		for e: Array in [[a, -dir, r], [b, dir, r2]]:
			if e[2] < 0.03:
				continue
			var m := vert(e[0], e[1], cut, Vector2(0.5, 0.5), face)
			for i in sides:
				vert(e[0] + u[i] * e[2], e[1], cut, Vector2(0.5, 0.5) + Vector2.from_angle(TAU * i / sides) * 0.5, face)
			for i in sides:
				var p := m + 1 + i
				var q := m + 1 + (i + 1) % sides
				if e[1] == dir:
					link(m, p, q)
				else:
					link(m, q, p)


## A stake with a sharpened tip.
func stake(foot: Vector3, height: float, r: float, color: Color, sides := 6) -> void:
	var lean := Vector3(rng.randf_range(-0.03, 0.03), 1, rng.randf_range(-0.03, 0.03)) * height
	beam(foot, foot + lean * 0.84, r, color, sides, Stuff.LOG, r * 0.94, false)
	_part -= 1
	beam(foot + lean * 0.84, foot + lean, r * 0.94, color.lerp(CUT, 0.5), sides, Stuff.LOG, 0.01, false)


## Something turned: barrels, pots, columns, domes. Every point of the outline is (radius, height).
func lathe(foot: Vector3, outline: Array, color: Color, stuff := Stuff.PLANK, sides := 10) -> void:
	_part += 1
	if far:
		sides = mini(sides, 5 if outline.all(func(p: Vector2) -> bool: return p.x < 1.3) else 10)      # domes stay round
	var k := _v.size()
	var o := rng.randf() * 9.0
	var way := 0.0
	for j in outline.size():
		var p: Vector2 = outline[j]
		var before: Vector2 = outline[maxi(j - 1, 0)]
		var after: Vector2 = outline[mini(j + 1, outline.size() - 1)]
		var slope := (after - before).normalized()
		way += p.distance_to(before)
		for i in sides + 1:
			var a := TAU * i / sides
			var d := Vector3(cos(a), 0, sin(a))
			vert(foot + d * p.x + Vector3(0, p.y, 0), d * slope.y - Vector3(0, slope.x, 0), color, Vector2(o + way, o + a * 0.35), stuff)
	for j in outline.size() - 1:
		for i in sides:
			var q := k + j * (sides + 1) + i
			link(q, q + 1, q + sides + 2)
			link(q, q + sides + 2, q + sides + 1)


## A round body that bends along points, each with a radius of its own: necks, tails, horns. side stays across the whole way along;
## under is the colour of the belly, if it has one.
func tube(points: Array[Vector3], radii: Array[float], color: Color, stuff := Stuff.LOG, sides := 10, under := Color(0, 0, 0, 0), side := Vector3.RIGHT) -> void:
	_part += 1
	if far:
		sides = mini(sides, 5)
	var k := _v.size()
	var way := 0.0
	for j in points.size():
		var along := (points[mini(j + 1, points.size() - 1)] - points[maxi(j - 1, 0)]).normalized()
		var x := (side - along * side.dot(along)).normalized()
		var y := along.cross(x)       # the back; the belly lies opposite
		way += points[j].distance_to(points[maxi(j - 1, 0)])
		var steep := (radii[mini(j + 1, points.size() - 1)] - radii[maxi(j - 1, 0)]) / maxf(points[mini(j + 1, points.size() - 1)].distance_to(points[maxi(j - 1, 0)]), 0.01)
		for i in sides + 1:
			var a := TAU * i / sides
			var d := x * cos(a) + y * sin(a)
			var c := color if under.a == 0.0 else color.lerp(under, smoothstep(0.25, 0.75, -sin(a)))
			vert(points[j] + d * radii[j], d - along * steep, c, Vector2(way, a * radii[j]) if stuff != Stuff.SCALE else Vector2(a * radii[0] * 0.5, -way * 0.6), stuff)
	for j in points.size() - 1:
		for i in sides:
			var q := k + j * (sides + 1) + i
			link(q, q + sides + 2, q + 1)
			link(q, q + sides + 1, q + sides + 2)


## A board cut to an outline (x right, y up) standing at depth z. back also shows it from behind.
func carve(outline: PackedVector2Array, depth: float, color: Color, z := 0.0, stuff := Stuff.PAINT, back := false) -> void:
	_part += 1
	var o := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(o):
		o.reverse()
	var idx := Geometry2D.triangulate_polygon(o)
	var h := depth * 0.5
	var shift := Vector2(rng.randf(), rng.randf()) * 5.0
	for side: float in [1.0, -1.0]:
		if side < 0.0 and not back:
			break
		var k := _v.size()
		for p in o:
			vert(Vector3(p.x, p.y, z + h * side), Vector3(0, 0, side), color, Vector2(p.x, -p.y) + shift, stuff)
		for i in range(0, idx.size(), 3):
			var a := idx[i]
			var b := idx[i + 1]
			var c := idx[i + 2]
			if ((o[b] - o[a]).cross(o[c] - o[a]) > 0.0) == (side > 0.0):
				link(k + a, k + c, k + b)
			else:
				link(k + a, k + b, k + c)
	if far or depth < 0.03:
		return
	for i in o.size():
		var a := o[i]
		var b := o[(i + 1) % o.size()]
		quad(Vector3(a.x, a.y, z + h), Vector3(b.x, b.y, z + h), Vector3(b.x, b.y, z - h), Vector3(a.x, a.y, z - h), color * 0.8, stuff)


## The same lying flat: outline in x and z.
func carve_flat(centre: Vector3, outline: PackedVector2Array, depth: float, color: Color, stuff := Stuff.PLANK) -> void:
	var old := at
	at = old * Transform3D(Basis(Vector3.RIGHT, -PI / 2), centre)
	carve(outline, depth, color, 0.0, stuff, true)
	at = old


## A rounded lump: boulders, heaps, loaves, clay ovens. rough dents it.
func blob(centre: Vector3, size: Vector3, color: Color, stuff := Stuff.ROCK, rough := 0.12, rings := 4, sides := 7) -> void:
	_part += 1
	if far:
		if maxf(size.x, size.z) < 0.8:
			return
		rings = 3
		sides = 5
	var k := _v.size()
	var shift := Vector2(rng.randf(), rng.randf()) * 5.0
	for r in rings + 1:
		var t := PI * r / rings
		var first := 1.0
		for s in sides + 1:
			var f := first if s == sides else 1.0 + (rng.randf_range(-rough, rough) if r > 0 and r < rings else 0.0)
			if s == 0:
				first = f
			var d := Vector3(sin(t) * cos(TAU * s / sides), cos(t), sin(t) * sin(TAU * s / sides))
			vert(centre + d * f * size * 0.5, d / size, color, shift + Vector2(float(s) / sides * PI * size.x, float(r) / rings * PI * size.y) * 0.5, stuff)
	for r in rings:
		for s in sides:
			var q := k + r * (sides + 1) + s
			link(q, q + sides + 2, q + 1)
			link(q, q + sides + 1, q + sides + 2)


## A shape out of a file, as it is. The stuff is laid on from the side a face looks to. Whatever looks up more than mossy has grown over.
func graft(shape: Mesh, color: Color, stuff := Stuff.ROCK, mossy := 2.0) -> void:
	_part += 1
	var data := shape.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var shades: Variant = data[Mesh.ARRAY_COLOR]
	for i in range(0, index.size(), 3):
		var out := (normals[index[i]] + normals[index[i + 1]] + normals[index[i + 2]]).abs()
		var k := _v.size()
		for j in 3:
			var p := points[index[i + j]]
			var green := normals[index[i + j]].y > mossy
			vert(p, normals[index[i + j]], (Color(0.42, 0.50, 0.24) if green else color) * (shades[index[i + j]] if shades else Color.WHITE), Vector2(p.z, p.y) if out.x > maxf(out.y, out.z) else (Vector2(p.x, p.z) if out.y > out.z else Vector2(p.x, p.y)), Stuff.MOSS if out.y > mossy * 3.0 else stuff)
		link(k, k + 1, k + 2)


## Lapped rows on a sloping face: a, b the eave from left to right seen from outside, c, d the upper edge from right to left (c == d for a gore).
func slope(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color := SHINGLE, stuff := Stuff.SHINGLE) -> void:
	var thatch := stuff == Stuff.THATCH or stuff == Stuff.TILE
	var row := 1.3 if stuff == Stuff.TILE else 0.95 if thatch else (ROW * 0.8 if stuff == Stuff.SCALE else ROW)
	var per_tile := 8.0 if stuff == Stuff.SCALE else 6.0
	var long := ((d - a).length() + (c - b).length()) * 0.5
	var rows := maxi(roundi(long / row), 1)
	var along := (b - a).normalized() if a.distance_squared_to(b) > 0.01 else (c - d).normalized()
	var out := along.cross((d + c) * 0.5 - (a + b) * 0.5).normalized()
	var tile := 1.0 if thatch else 0.5
	var shade := tint(color, 0.05)
	if far:
		_part += 1
		var w0 := a.distance_to(b)
		var w1 := d.distance_to(c)
		var s := (w0 - w1) * 0.5
		var v := long if thatch else float(rows) / per_tile
		var lift := out * (0.16 if stuff == Stuff.THATCH else 0.05)
		quad(a + lift, d + lift, c + lift, b + lift, shade, stuff, [], [Vector2(0, v), Vector2(s * tile, 0), Vector2((s + w1) * tile, 0), Vector2(w0 * tile, v)])
		return
	var skip := rng.randi() % 6
	for r in rows:
		_part += 1
		var t0 := float(r) / rows
		var t1 := minf((r + (1.25 if thatch else 1.12)) / rows, 1.0)
		var l0 := a.lerp(d, t0)
		var r0 := b.lerp(c, t0)
		var l1 := a.lerp(d, t1)
		var r1 := b.lerp(c, t1)
		var n := maxi(int(l0.distance_to(r0) / 1.7), 1)
		var u0 := rng.randf() if not thatch else rng.randf() * 5.0
		var foot_v := 1.0 - fposmod(r + skip, per_tile) / per_tile
		var head_v := foot_v - (t1 - t0) * rows / per_tile
		if thatch:
			foot_v = t1 * long
			head_v = t0 * long
		var col := tint(shade, 0.07)
		var thick := 0.20 if stuff == Stuff.THATCH else 0.045
		var feet: Array[Vector3] = []
		for i in n + 1:
			feet.append(l0.lerp(r0, float(i) / n) + out * (thick + rng.randf_range(0.0, 0.05 if stuff == Stuff.THATCH else 0.022)) + (l0 - l1).normalized() * rng.randf_range(-0.02, 0.05))
		for i in n:
			var f0 := float(i) / n
			var f1 := float(i + 1) / n
			var h0 := l1.lerp(r1, f0) + out * 0.012
			var h1 := l1.lerp(r1, f1) + out * 0.012
			var base := l0.distance_to(r0)
			var top := l1.distance_to(r1)
			var s := (base - top) * 0.5
			quad(feet[i], h0, h1, feet[i + 1], col, stuff, [], [Vector2(u0 + base * f0 * tile, foot_v), Vector2(u0 + (s + top * f0) * tile, head_v), Vector2(u0 + (s + top * f1) * tile, head_v), Vector2(u0 + base * f1 * tile, foot_v)])
			var drop := out * thick * 1.15
			quad(feet[i], feet[i + 1], feet[i + 1] - drop, feet[i] - drop, col * 0.6, stuff, [], [Vector2(u0 + base * f0 * tile, foot_v), Vector2(u0 + base * f1 * tile, foot_v), Vector2(u0 + base * f1 * tile, foot_v + 0.02), Vector2(u0 + base * f0 * tile, foot_v + 0.02)])


## A blanket of snow on a slope; it swells with the winter. Corners like slope().
func snow(a: Vector3, b: Vector3, c: Vector3, d: Vector3, thick := 0.38) -> void:
	_part += 1
	var wide := maxf(a.distance_to(b), d.distance_to(c))
	var tall := maxf(a.distance_to(d), b.distance_to(c))
	var nx := 1 if far else maxi(int(wide / 0.85), 2)
	var ny := 1 if far else maxi(int(tall / 0.95), 2)
	var along := (b - a).normalized() if a.distance_squared_to(b) > 0.01 else (c - d).normalized()
	var up := (d + c) * 0.5 - (a + b) * 0.5
	var out := along.cross(up).normalized()
	var k := _v.size()
	for j in ny + 1:
		for i in nx + 1:
			var fx := float(i) / nx
			var fy := float(j) / ny
			var rim := minf(minf(fx, 1.0 - fx) * nx, float(j))
			var wave := 0.0 if far else rng.randf_range(-0.12, 0.12)
			var y := clampf(fy + (wave * 0.4 - 0.03 if j == 0 else 0.0), -0.08, 1.0)
			vert(a.lerp(b, fx).lerp(d.lerp(c, fx), y) + out * 0.08, out + Vector3(rng.randf_range(-0.1, 0.1), 0.15, rng.randf_range(-0.1, 0.1)) * (0.0 if far else 1.0),
				Color(1, 1, 1, thick * (1.0 if far else (0.5 if rim < 0.5 else 1.0) * (1.0 + wave))), Vector2.ZERO, Stuff.SNOW)
	for j in ny:
		for i in nx:
			var q := k + j * (nx + 1) + i
			link(q, q + nx + 2, q + 1)
			link(q, q + nx + 1, q + nx + 2)
	for i in nx:       # the thick edge over the eave
		var q := k + i
		var n := -up.normalized() + out * 0.3
		var p := at.affine_inverse()
		var one := vert(p * _v[q], n, _c[q], Vector2.ZERO, Stuff.SNOW)
		var two := vert(p * _v[q + 1], n, _c[q + 1], Vector2.ZERO, Stuff.SNOW)
		var three := vert(p * _v[q + 1] - Vector3(0, 0.06, 0) - out * 0.05, n, Color(1, 1, 1, 0), Vector2.ZERO, Stuff.SNOW)
		var four := vert(p * _v[q] - Vector3(0, 0.06, 0) - out * 0.05, n, Color(1, 1, 1, 0), Vector2.ZERO, Stuff.SNOW)
		link(one, two, three)
		link(one, three, four)


func icicles(a: Vector3, b: Vector3) -> void:
	if far:
		return
	var x := 0.3
	while x < a.distance_to(b):
		var top := a.lerp(b, x / a.distance_to(b))
		beam(top, top - Vector3(0, rng.randf_range(0.2, 0.75), 0), 0.045, Color(1, 1, 1, rng.randf_range(0.5, 1.0)), 4, Stuff.ICE, 0.005, false)
		x += rng.randf_range(0.2, 0.8)


## When every part of a great work has its turn, from 0 to 1: four stages, each of them from below.
func _turns() -> PackedFloat32Array:
	const GROUND := [Stuff.WALL, Stuff.ROCK, Stuff.CLAY]
	const ROOF := [Stuff.SHINGLE, Stuff.SCALE, Stuff.SNOW, Stuff.ICE]
	const JEWELS := [Stuff.PAINT, Stuff.FRIEZE, Stuff.MEDAL, Stuff.GLASS, Stuff.CLOTH, Stuff.IRON]
	var low := PackedFloat32Array()
	low.resize(_part + 1)
	low.fill(INF)
	var stage := PackedByteArray()
	stage.resize(_part + 1)
	var top := 0.1
	for i in _v.size():
		var p := int(_uv2[i].y)
		var stuff := int(_uv2[i].x)
		low[p] = minf(low[p], maxf(_v[i].y, 0.0))
		stage[p] = maxi(stage[p], 0 if stuff in GROUND else (2 if stuff in ROOF else (3 if stuff in JEWELS else 1)))
		top = maxf(top, _v[i].y)
	for p in low.size():
		if stone:
			low[p] = clampf(low[p] / top * 0.93 + [0.0, 0.01, 0.02, 0.05][stage[p]], 0.0, 0.99) if low[p] < INF else 0.0
			continue
		if stage[p] == 1 and low[p] > top * 0.4:       # what rides on the ridge cannot be there before the roof
			stage[p] = 2
		low[p] = (stage[p] + low[p] / top * 0.99) / 4.0 if low[p] < INF else 0.0
	return low


func mesh() -> ArrayMesh:
	var wild := Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
	var turns := _turns() if staged else PackedFloat32Array()
	for i in _v.size():
		_uv2[i].y = turns[int(_uv2[i].y)] if staged else (_uv2[i].y - 1.0) / maxf(_part, 1.0)
		if crook > 0.0:
			var p := _v[i]
			_v[i] = p + Vector3(sin(p.y * 1.7 + p.z * 0.9 + wild.x), sin(p.x * 0.8 + wild.y) * sin(p.z * 0.7 + wild.z) * 1.6 * clampf(p.y, 0.0, 1.0), sin(p.y * 1.3 + p.x * 1.1 + wild.z)) * crook
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2
	arrays[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m
