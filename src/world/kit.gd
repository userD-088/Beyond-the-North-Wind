class_name Kit extends RefCounted
## Builds meshes from beams, boards, shingles and carved heads.
## Every part remembers its turn, so a building site can show it going up piece by piece.

enum Stuff { WOOD, GLASS, SNOW, STONE, CLOTH, EMBER, STRAW, IRON, ICE }

const HONEY := Color(0.80, 0.58, 0.34)
const DARK := Color(0.50, 0.34, 0.21)
const CUT := Color(0.93, 0.76, 0.52)
const OLD := Color(0.62, 0.52, 0.42)
const SHINGLE := Color(0.56, 0.43, 0.32)
const OXBLOOD := Color(0.62, 0.16, 0.12)
const TURQUOISE := Color(0.20, 0.62, 0.60)
const STONE := Color(0.55, 0.53, 0.50)

var at := Transform3D.IDENTITY    # where the next parts go
var rng := RandomNumberGenerator.new()
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _part := 0


func _init(from_seed := 1) -> void:
	rng.seed = from_seed


func tint(c: Color, by := 0.08) -> Color:
	var f := 1.0 + rng.randf_range(-by, by)
	return Color(c.r * f, c.g * f * (1.0 + rng.randf_range(-by, by) * 0.3), c.b * f, c.a)


func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, stuff: int, uv: Array, normals := []) -> void:
	var flat := (c - a).cross(b - a).normalized()
	for i in 3:
		_v.append(at * ([a, b, c][i] as Vector3))
		_n.append((at.basis * (normals[i] if normals.size() else flat)).normalized())
		_c.append(color)
		_uv.append(uv[i])
		_uv2.append(Vector2(stuff, _part))


## Corners run clockwise as seen from outside. The grain follows a -> b.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, stuff := Stuff.WOOD, normals := []) -> void:
	var o := Vector2(rng.randf(), rng.randf()) * 9.0
	var l := a.distance_to(b)
	var w := b.distance_to(c)
	var some := normals.size() > 0
	tri(a, b, c, color, stuff, [o, o + Vector2(l, 0), o + Vector2(l, w)], [normals[0], normals[1], normals[2]] if some else [])
	tri(a, c, d, color, stuff, [o, o + Vector2(l, w), o + Vector2(0, w)], [normals[0], normals[2], normals[3]] if some else [])


## A beam or board. skip_bottom saves faces nobody sees.
func box(centre: Vector3, size: Vector3, color: Color, stuff := Stuff.WOOD, turn := Basis.IDENTITY) -> void:
	_part += 1
	var h := size * 0.5
	var p: Array[Vector3] = []
	for i in 8:
		p.append(centre + turn * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	# the grain follows the longest side
	for f: Array in [[2, 3, 7, 6], [1, 0, 4, 5], [6, 7, 5, 4], [3, 2, 0, 1], [2, 6, 4, 0], [7, 3, 1, 5]]:
		var a := p[f[0]]
		var b := p[f[1]]
		var c := p[f[2]]
		var d := p[f[3]]
		if a.distance_squared_to(b) >= b.distance_squared_to(c):
			quad(a, b, c, d, color, stuff)
		else:
			quad(b, c, d, a, color, stuff)


## A round beam from a to b with pale cut ends.
func beam(a: Vector3, b: Vector3, r: float, color: Color, sides := 7, stuff := Stuff.WOOD, r2 := -1.0, caps := true) -> void:
	_part += 1
	if r2 < 0.0:
		r2 = r
	var dir := (b - a).normalized()
	var x := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := x.cross(dir)
	var l := a.distance_to(b)
	var o := rng.randf() * 9.0
	var turn := rng.randf() * TAU
	for i in sides:
		var u0 := x * cos(turn + TAU * i / sides) + y * sin(turn + TAU * i / sides)
		var u1 := x * cos(turn + TAU * (i + 1) / sides) + y * sin(turn + TAU * (i + 1) / sides)
		var v0 := o + r * TAU * i / sides
		var v1 := o + r * TAU * (i + 1) / sides
		tri(a + u0 * r, a + u1 * r, b + u1 * r2, color, stuff, [Vector2(o, v0), Vector2(o, v1), Vector2(o + l, v1)], [u0, u1, u1])
		tri(a + u0 * r, b + u1 * r2, b + u0 * r2, color, stuff, [Vector2(o, v0), Vector2(o + l, v1), Vector2(o + l, v0)], [u0, u1, u0])
		if caps:
			var cut := color.lerp(CUT, 0.75) if stuff == Stuff.WOOD else color
			tri(a, a + u1 * r, a + u0 * r, cut, stuff, [Vector2(o, 0), Vector2(o + 0.04, r), Vector2(o + 0.04, r)])
			tri(b, b + u0 * r2, b + u1 * r2, cut, stuff, [Vector2(o, 0), Vector2(o + 0.04, r2), Vector2(o + 0.04, r2)])


## A stake with a sharpened tip.
func stake(foot: Vector3, height: float, r: float, color: Color, sides := 6) -> void:
	var lean := Vector3(rng.randf_range(-0.03, 0.03), 1, rng.randf_range(-0.03, 0.03)) * height
	beam(foot, foot + lean * 0.84, r, color, sides, Stuff.WOOD, r * 0.94, false)
	_part -= 1
	beam(foot + lean * 0.84, foot + lean, r * 0.94, color.lerp(CUT, 0.6), sides, Stuff.WOOD, 0.01, false)


## A board cut to an outline (x right, y up), clockwise or not, depth along z.
func carve(outline: PackedVector2Array, depth: float, color: Color, stuff := Stuff.WOOD) -> void:
	_part += 1
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	var idx := Geometry2D.triangulate_polygon(outline)
	var z := depth * 0.5
	for i in range(0, idx.size(), 3):
		var a := outline[idx[i]]
		var b := outline[idx[i + 1]]
		var c := outline[idx[i + 2]]
		if (b - a).cross(c - a) < 0.0:
			var swap := b
			b = c
			c = swap
		tri(Vector3(a.x, a.y, z), Vector3(c.x, c.y, z), Vector3(b.x, b.y, z), color, stuff, [a, c, b])
		tri(Vector3(a.x, a.y, -z), Vector3(b.x, b.y, -z), Vector3(c.x, c.y, -z), color, stuff, [a, b, c])
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		quad(Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(b.x, b.y, -z), Vector3(a.x, a.y, -z), color * 0.85, stuff)


## A rounded lump: boulders, heaps, loaves, clay ovens. squash scales it, rough dents it.
func blob(centre: Vector3, size: Vector3, color: Color, stuff := Stuff.STONE, rough := 0.12, rings := 4, sides := 7) -> void:
	_part += 1
	var rows: Array[PackedVector3Array] = []
	for r in rings + 1:
		var row := PackedVector3Array()
		var t := PI * r / rings
		for s in sides:
			var p := Vector3(sin(t) * cos(TAU * s / sides), cos(t), sin(t) * sin(TAU * s / sides))
			row.append(p * (1.0 + (rng.randf_range(-rough, rough) if r > 0 and r < rings else 0.0)))
		row.append(row[0])
		rows.append(row)
	for r in rings:
		for s in sides:
			var p: Array[Vector3] = [rows[r][s + 1], rows[r][s], rows[r + 1][s], rows[r + 1][s + 1]]
			var n := []
			for q in p:
				n.append((q / size).normalized())
			for i in 4:
				p[i] = centre + p[i] * size * 0.5
			quad(p[0], p[1], p[2], p[3], color, stuff, n)


## Rows of shingles on a slope. a -> b is the eave from left to right seen from outside, up points to the ridge.
func shingles(a: Vector3, b: Vector3, up: Vector3, color: Color, row := 0.62, wide := 0.52) -> void:
	var rows := maxi(int(up.length() / row), 1)
	var along := (b - a).normalized()
	var length := a.distance_to(b)
	var slope := up / rows
	var out := along.cross(up).normalized()
	for r in rows:
		_part += 1
		var x := rng.randf_range(-0.2, 0.0)
		while x < length - 0.05:
			var w := wide * rng.randf_range(0.8, 1.25)
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + w - 0.03, length)
			var foot := a + slope * (r - 0.12 + rng.randf_range(-0.06, 0.03)) + out * 0.13
			var head := a + slope * (r + 1.0) + out * 0.04
			var c := tint(color, 0.16)
			quad(foot + along * x0, head + along * x0, head + along * x1, foot + along * x1, c)
			quad(foot + along * x0, foot + along * x1, foot + along * x1 - out * 0.10, foot + along * x0 - out * 0.10, c * 0.75)
			quad(foot + along * x1, head + along * x1, head + along * x1 - out * 0.02, foot + along * x1 - out * 0.10, c * 0.8)
			x += w


## A blanket of snow on a slope; it swells with the winter.
func snow(a: Vector3, b: Vector3, up: Vector3, thick := 0.42) -> void:
	_part += 1
	var nx := maxi(int(a.distance_to(b) / 0.9), 2)
	var ny := maxi(int(up.length() / 1.0), 2)
	var out := (b - a).cross(up).normalized()
	var p: Array[Vector3] = []
	var t: PackedFloat32Array = []
	for j in ny + 1:
		for i in nx + 1:
			var fx := float(i) / nx
			var fy := float(j) / ny
			var rim := minf(minf(fx, 1.0 - fx) * nx, float(j)) * 1.0
			var wave := rng.randf_range(-0.10, 0.10)
			p.append(a.lerp(b, fx) + up * clampf(fy + (wave * 0.4 if j == 0 else 0.0), -0.1, 1.0) + out * 0.10)
			t.append(thick * (0.55 if rim < 0.5 else 1.0) * (1.0 + wave))
	for j in ny:
		for i in nx:
			var k := j * (nx + 1) + i
			for tr: Array in [[k, k + nx + 2, k + 1], [k, k + nx + 1, k + nx + 2]]:
				for q: int in tr:
					_v.append(at * p[q])
					_n.append((at.basis * (out + Vector3(rng.randf_range(-0.08, 0.08), 0.15, rng.randf_range(-0.08, 0.08)))).normalized())
					_c.append(Color(1, 1, 1, t[q]))
					_uv.append(Vector2.ZERO)
					_uv2.append(Vector2(Stuff.SNOW, _part))
	# the thick edge over the eave
	for i in nx:
		for tr: Array in [[i, i + 1, i + 1, 0, 0, 1], [i, i + 1, i, 0, 1, 1]]:
			for q in 3:
				_v.append(at * (p[tr[q]] - (Vector3.UP * 0.05 if tr[q + 3] == 1 else Vector3.ZERO)))
				_n.append((at.basis * (-up.normalized() + out * 0.4)).normalized())
				_c.append(Color(1, 1, 1, 0.0 if tr[q + 3] == 1 else t[tr[q]]))
				_uv.append(Vector2.ZERO)
				_uv2.append(Vector2(Stuff.SNOW, _part))


func icicles(a: Vector3, b: Vector3) -> void:
	var x := 0.3
	while x < a.distance_to(b):
		var top := a.lerp(b, x / a.distance_to(b))
		beam(top, top - Vector3(0, rng.randf_range(0.2, 0.75), 0), 0.05, Color(1, 1, 1, rng.randf_range(0.5, 1.0)), 4, Stuff.ICE, 0.005, false)
		x += rng.randf_range(0.2, 0.8)


func mesh(lods := true) -> ArrayMesh:
	for i in _uv2.size():
		_uv2[i].y = (_uv2[i].y - 1.0) / maxf(_part, 1.0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.index()
	arrays = st.commit_to_arrays()
	if lods:
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		im.generate_lods(25.0, 60.0, [])
		return im.get_mesh()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m
