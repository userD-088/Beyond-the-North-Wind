class_name Models extends RefCounted
## All the shapes of the game, put together from the Kit. The front of a building looks south (+z), y = 0 is the ground.

const TOWER_TOP := 8.6
## Where smoke rises from a building, if it does.
const SMOKE := {"house": Vector3(0.0, 7.3, -1.6), "bakery": Vector3(1.55, 5.0, 1.0), "smithy": Vector3(-2.3, 6.1, -0.9)}
const HOUSES := 4

static var _made := {}


static func building(type: String, variant := 0) -> ArrayMesh:
	var key := "%s%d" % [type, variant]
	if not _made.has(key):
		var k := Kit.new(hash(key))
		match type:
			"house": _house(k, variant)
			"woodcutter": _woodcutter(k)
			"pier": _pier(k)
			"field": _field(k)
			"bakery": _bakery(k)
			"hunter": _hunter(k)
			"store": _store(k)
			"landing": _landing(k)
			"smithy": _smithy(k)
			"tower": _tower(k)
			"hearth": _hearth(k)
			"hall": _hall(k)
			"ship": _ship(k)
			"sled": _sled(k)
			_: _good(k, type)
		_made[key] = k.mesh()
	return _made[key]


# --- parts of a house --------------------------------------------------------

## Log walls with crossing corners. w and d are measured between the corner crossings.
static func _walls(k: Kit, w: float, d: float, h: float, base := 0.0, r := 0.19, color := Kit.HONEY) -> void:
	var step := r * 1.86
	var y := base + r
	var i := 0
	while y < base + h:
		var c := k.tint(color, 0.10)
		for side: float in [-1.0, 1.0]:
			var over := 0.42 + k.rng.randf_range(-0.05, 0.05)
			k.beam(Vector3(-w * 0.5 - over, y, side * d * 0.5), Vector3(w * 0.5 + over, y, side * d * 0.5), r, k.tint(c, 0.05))
			k.beam(Vector3(side * w * 0.5, y + step * 0.5, -d * 0.5 - over), Vector3(side * w * 0.5, y + step * 0.5, d * 0.5 + over), r, k.tint(c, 0.05))
		y += step
		i += 1


## The log triangle under the roof, at both ends or only the front.
static func _gable(k: Kit, half: float, y0: float, y1: float, z: float, r := 0.19, color := Kit.HONEY) -> void:
	var y := y0
	while y < y1 - 0.45:
		var x := half * (y1 - y) / (y1 - y0) - 0.12
		k.beam(Vector3(-x, y, z), Vector3(x, y, z), r, k.tint(color, 0.10))
		y += r * 1.86


## Two slopes with the ridge along z. half: eave distance from the middle.
static func _roof(k: Kit, half: float, eave: float, ridge: float, z0: float, z1: float, color := Kit.SHINGLE) -> void:
	for x: float in [-0.62, 0.62]:
		for z: float in [z0 + 0.1, z1 - 0.1]:
			k.beam(Vector3(x * half * 1.55, eave + (ridge - eave) * 0.03, z), Vector3(0, ridge - 0.12, z), 0.10, k.tint(Kit.DARK), 5)
	k.shingles(Vector3(-half, eave, z0), Vector3(-half, eave, z1), Vector3(half, ridge - eave, 0), color)
	k.shingles(Vector3(half, eave, z1), Vector3(half, eave, z0), Vector3(-half, ridge - eave, 0), color)
	k.beam(Vector3(0, ridge + 0.10, z0 - 0.15), Vector3(0, ridge + 0.10, z1 + 0.25), 0.17, k.tint(Kit.DARK))
	k.snow(Vector3(-half, eave, z0), Vector3(-half, eave, z1), Vector3(half, ridge - eave + 0.1, 0))
	k.snow(Vector3(half, eave, z1), Vector3(half, eave, z0), Vector3(-half, ridge - eave + 0.1, 0))
	k.icicles(Vector3(-half, eave - 0.05, z0), Vector3(-half, eave - 0.05, z1))
	k.icicles(Vector3(half, eave - 0.05, z1), Vector3(half, eave - 0.05, z0))


## Painted boards along the gable, crossed heads on top and a sun hanging from the peak.
static func _crest(k: Kit, half: float, eave: float, ridge: float, z: float, color: Color, head := "horse", sun := true) -> void:
	var slope := Vector2(half, ridge - eave)
	var a := atan2(slope.y, slope.x)
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(-side * half * 0.5, (eave + ridge) * 0.5 + 0.02, z)
		k.box(middle, Vector3(slope.length() + 0.5, 0.34, 0.09), k.tint(color, 0.05), Kit.Stuff.WOOD, Basis(Vector3.BACK, a * side))
		# a carved wave along the lower edge
		for i in 7:
			var t := (i + 0.5) / 7.0
			var p := Vector3(-side * half * (1.0 - t), lerpf(eave, ridge, t) - 0.25, z + 0.01)
			k.box(p, Vector3(0.20, 0.20, 0.06), Kit.CUT, Kit.Stuff.WOOD, Basis(Vector3.BACK, a * side + PI / 4))
		var old := k.at
		k.at = old * Transform3D(Basis(Vector3.BACK, 0.0).scaled(Vector3(side, 1, 1)), Vector3(side * 0.08, ridge + 0.02, z + 0.05 * side))
		_head(k, head, 1.0, color, side < 0.0)
		k.at = old
	if sun:
		k.box(Vector3(0, ridge - 0.62, z + 0.08), Vector3(0.26, 1.0, 0.06), k.tint(color, 0.05))
		_sun(k, Vector3(0, ridge - 1.25, z + 0.12), 0.34)


## A round face with straight rays, the sign of the sun.
static func _sun(k: Kit, at: Vector3, r: float) -> void:
	for i in 12:
		var a := TAU * i / 12.0
		k.box(at + Vector3(cos(a), sin(a), 0) * r * 1.15, Vector3(r * 0.62, r * 0.15, 0.05), Kit.CUT, Kit.Stuff.WOOD, Basis(Vector3.BACK, a))
	k.beam(at - Vector3(0, 0, 0.03), at + Vector3(0, 0, 0.05), r * 0.72, Color(0.95, 0.72, 0.30), 12)
	for x: float in [-0.28, 0.28]:
		k.box(at + Vector3(x * r, r * 0.12, 0.06), Vector3(r * 0.16, r * 0.12, 0.03), Kit.DARK)
	k.box(at + Vector3(0, -r * 0.26, 0.06), Vector3(r * 0.42, r * 0.09, 0.03), Kit.DARK)


## Carved animal heads, looking right (+x) and growing out of the ridge.
static func _head(k: Kit, kind: String, size: float, color: Color, flip := false) -> void:
	var o: PackedVector2Array
	match kind:
		"horse":
			o = [Vector2(-0.28, -0.15), Vector2(0.10, -0.15), Vector2(0.26, 0.25), Vector2(0.36, 0.50), Vector2(0.62, 0.42), Vector2(0.72, 0.52),
				Vector2(0.66, 0.68), Vector2(0.42, 0.86), Vector2(0.34, 1.06), Vector2(0.24, 0.90), Vector2(0.02, 0.76), Vector2(-0.14, 0.40)]
		"deer":
			o = [Vector2(-0.20, -0.15), Vector2(0.12, -0.15), Vector2(0.24, 0.35), Vector2(0.50, 0.36), Vector2(0.60, 0.46), Vector2(0.52, 0.58),
				Vector2(0.32, 0.68), Vector2(0.44, 0.92), Vector2(0.70, 1.02), Vector2(0.46, 1.04), Vector2(0.50, 1.30), Vector2(0.34, 1.06),
				Vector2(0.20, 0.72), Vector2(0.10, 1.08), Vector2(-0.08, 1.28), Vector2(0.00, 1.02), Vector2(-0.18, 1.00), Vector2(0.04, 0.88), Vector2(0.06, 0.60), Vector2(-0.10, 0.30)]
		"crane":
			o = [Vector2(-0.18, -0.15), Vector2(0.10, -0.15), Vector2(0.10, 0.45), Vector2(0.24, 0.80), Vector2(0.98, 0.70), Vector2(0.30, 0.98),
				Vector2(0.14, 1.04), Vector2(-0.02, 0.94), Vector2(-0.10, 0.60), Vector2(-0.14, 0.30)]
	for i in o.size():
		o[i] *= size
	if flip:   # the frame is mirrored, so the winding has to be as well
		var old := k.at
		k.at = old * Transform3D(Basis.IDENTITY.scaled(Vector3(-1, 1, 1)), Vector3.ZERO)
		for i in o.size():
			o[i].x *= -1.0
		k.carve(o, 0.13, color)
		k.at = old
	else:
		k.carve(o, 0.13, color)


## A window in a wall that looks along +z.
static func _window(k: Kit, at: Vector3, color: Color, w := 0.72, h := 0.80, shutters := true) -> void:
	k.box(at + Vector3(0, 0, 0.02), Vector3(w, h, 0.10), Color(0.85, 0.62, 0.32), Kit.Stuff.GLASS)
	k.box(at + Vector3(0, 0, 0.09), Vector3(0.06, h, 0.05), Kit.CUT)
	k.box(at + Vector3(0, 0.05, 0.09), Vector3(w, 0.06, 0.05), Kit.CUT)
	for x: float in [-1.0, 1.0]:
		k.box(at + Vector3(x * (w * 0.5 + 0.06), 0, 0.10), Vector3(0.14, h + 0.12, 0.10), color)
		if shutters:
			k.box(at + Vector3(x * (w * 0.5 + 0.34), 0, 0.07), Vector3(0.38, h, 0.06), k.tint(color, 0.05) * 0.9)
			k.box(at + Vector3(x * (w * 0.5 + 0.34), 0, 0.11), Vector3(0.16, 0.16, 0.04), Kit.CUT, Kit.Stuff.WOOD, Basis(Vector3.BACK, PI / 4))
	k.box(at + Vector3(0, -h * 0.5 - 0.08, 0.13), Vector3(w + 0.44, 0.13, 0.18), Kit.CUT)
	k.carve(PackedVector2Array([at_2d(at, -w * 0.5 - 0.24, h * 0.5 + 0.02), at_2d(at, w * 0.5 + 0.24, h * 0.5 + 0.02), at_2d(at, w * 0.5 + 0.18, h * 0.5 + 0.20),
		at_2d(at, 0.12, h * 0.5 + 0.44), at_2d(at, 0, h * 0.5 + 0.54), at_2d(at, -0.12, h * 0.5 + 0.44), at_2d(at, -w * 0.5 - 0.18, h * 0.5 + 0.20)]), 0.0, color)
	_shift_last_carve(k, at.z + 0.12)


static func at_2d(p: Vector3, x: float, y: float) -> Vector2:
	return Vector2(p.x + x, p.y + y)


## carve() works around z = 0; this pushes its last board out to the wall.
static func _shift_last_carve(k: Kit, z: float) -> void:
	var i := k._v.size() - 1
	while i >= 0 and k._uv2[i].y == k._part:
		k._v[i] += k.at.basis * Vector3(0, 0, z)
		i -= 1


static func _door(k: Kit, at: Vector3, color: Color, w := 1.0, h := 1.95) -> void:
	for i in 4:
		k.box(at + Vector3((i - 1.5) * w / 4.0, h * 0.5, 0.05), Vector3(w / 4.0 - 0.02, h, 0.10), k.tint(color, 0.08))
	for y: float in [0.35, 1.5]:
		k.box(at + Vector3(0, y, 0.12), Vector3(w * 0.94, 0.09, 0.04), Color(0.20, 0.19, 0.20), Kit.Stuff.IRON)
	for x: float in [-1.0, 1.0]:
		k.box(at + Vector3(x * (w * 0.5 + 0.09), h * 0.5, 0.08), Vector3(0.18, h + 0.1, 0.18), Kit.CUT)
	k.box(at + Vector3(0, h + 0.10, 0.10), Vector3(w + 0.5, 0.20, 0.22), Kit.CUT)


static func _stones(k: Kit, w: float, d: float) -> void:
	k.box(Vector3(0, -0.72, 0), Vector3(w, 1.5, d), Kit.STONE * 0.6, Kit.Stuff.STONE)   # keeps houses on a slope from floating
	for side: float in [-1.0, 1.0]:
		var x := -w * 0.5
		while x <= w * 0.5 + 0.1:
			k.blob(Vector3(x, 0.02, side * d * 0.5), Vector3(1.0, 0.55, 0.62) * k.rng.randf_range(0.8, 1.15), k.tint(Kit.STONE, 0.15), Kit.Stuff.STONE, 0.12, 3, 6)
			x += 0.95
		var z := -d * 0.5 + 0.9
		while z < d * 0.5 - 0.4:
			k.blob(Vector3(side * w * 0.5, 0.02, z), Vector3(0.62, 0.55, 1.0) * k.rng.randf_range(0.8, 1.15), k.tint(Kit.STONE, 0.15), Kit.Stuff.STONE, 0.12, 3, 6)
			z += 0.95


static func _woodpile(k: Kit, at: Vector3, columns: int, rows: int, length := 0.9) -> void:
	for r in rows:
		for c in columns - (r % 2):
			var p := at + Vector3((c + 0.5 * (r % 2)) * 0.27, 0.13 + r * 0.22, 0)
			var l := length * k.rng.randf_range(0.9, 1.05)
			k.beam(p - Vector3(0, 0, l * 0.5), p + Vector3(0, 0, l * 0.5), 0.125, k.tint(Color(0.72, 0.64, 0.54), 0.15), 5)


static func _barrel(k: Kit, at: Vector3, r := 0.32, h := 0.8) -> void:
	k.beam(at, at + Vector3(0, h * 0.5, 0), r * 0.86, k.tint(Kit.HONEY), 9, Kit.Stuff.WOOD, r, false)
	k.beam(at + Vector3(0, h * 0.5, 0), at + Vector3(0, h, 0), r, k.tint(Kit.HONEY), 9, Kit.Stuff.WOOD, r * 0.86)
	for y: float in [0.2, 0.8]:
		k.beam(at + Vector3(0, h * y - 0.04, 0), at + Vector3(0, h * y + 0.04, 0), r * 0.97, Color(0.25, 0.23, 0.22), 9, Kit.Stuff.IRON, -1.0, false)


# --- the buildings -----------------------------------------------------------

static func _house(k: Kit, variant: int) -> void:
	var paint: Color = [Kit.TURQUOISE, Kit.OXBLOOD, Color(0.85, 0.62, 0.22), Kit.TURQUOISE][variant % 4]
	var second: Color = [Kit.OXBLOOD, Kit.TURQUOISE, Kit.OXBLOOD, Color(0.85, 0.62, 0.22)][variant % 4]
	var head: String = ["horse", "deer", "horse", "crane"][variant % 4]
	var m := 1.0 if variant % 2 == 0 else -1.0
	var w := 5.8
	var d := 5.6
	var z := -0.75
	var h := 2.75
	var ridge := 6.7 + 0.25 * (variant % 3)
	k.at = Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
	_stones(k, w, d)
	_walls(k, w, d, h, 0.22)
	_gable(k, w * 0.5 + 0.1, h + 0.28, ridge - 0.15, d * 0.5)
	_gable(k, w * 0.5 + 0.1, h + 0.28, ridge - 0.15, -d * 0.5)
	_roof(k, w * 0.5 + 0.95, h - 0.62, ridge, -d * 0.5 - 0.75, d * 0.5 + 0.95)
	_crest(k, w * 0.5 + 0.95, h - 0.62, ridge, d * 0.5 + 0.98, paint, head)
	# smoke hood
	k.box(Vector3(0, ridge + 0.25, -0.85), Vector3(0.55, 0.9, 0.55), Kit.OLD)
	k.box(Vector3(0, ridge + 0.78, -0.85), Vector3(0.80, 0.12, 0.80), Kit.DARK)
	# front: door under a small porch, one window, one under the gable
	_window(k, Vector3(-1.45 * m, 1.75, d * 0.5 + 0.16), paint)
	_window(k, Vector3(0, 4.05, d * 0.5 + 0.18), second, 0.46, 0.5, false)
	_door(k, Vector3(1.25 * m, 0.35, d * 0.5 + 0.16), second)
	for i in 3:
		k.box(Vector3(1.25 * m, 0.30 - i * 0.11, d * 0.5 + 0.75 + i * 0.36), Vector3(1.5, 0.10, 0.42), k.tint(Kit.HONEY))
	for x: float in [-0.85, 0.85]:
		k.beam(Vector3(1.25 * m + x, 0, d * 0.5 + 1.35), Vector3(1.25 * m + x, 2.35, d * 0.5 + 1.35), 0.10, k.tint(paint, 0.05), 6)
	var porch := k.at
	k.at = porch * Transform3D(Basis.IDENTITY, Vector3(1.25 * m, 0, 0))
	k.shingles(Vector3(-1.2, 2.25, d * 0.5 + 0.1), Vector3(-1.2, 2.25, d * 0.5 + 1.75), Vector3(1.2, 0.85, 0), Kit.SHINGLE, 0.5, 0.42)
	k.shingles(Vector3(1.2, 2.25, d * 0.5 + 1.75), Vector3(1.2, 2.25, d * 0.5 + 0.1), Vector3(-1.2, 0.85, 0), Kit.SHINGLE, 0.5, 0.42)
	k.snow(Vector3(-1.2, 2.25, d * 0.5 + 0.1), Vector3(-1.2, 2.25, d * 0.5 + 1.75), Vector3(1.2, 0.9, 0), 0.26)
	k.snow(Vector3(1.2, 2.25, d * 0.5 + 1.75), Vector3(1.2, 2.25, d * 0.5 + 0.1), Vector3(-1.2, 0.9, 0), 0.26)
	k.carve(PackedVector2Array([Vector2(-1.1, 2.18), Vector2(1.1, 2.18), Vector2(0, 2.98)]), 0.07, paint)
	_shift_last_carve(k, d * 0.5 + 1.74)
	k.at = porch
	# side windows
	for side: float in [-1.0, 1.0]:
		k.at = porch * Transform3D(Basis(Vector3.UP, side * PI / 2), Vector3(side * (w * 0.5 + 0.16), 0, 0))
		_window(k, Vector3(-0.2, 1.75, 0), paint)
	k.at = porch
	_woodpile(k, Vector3(-m * (w * 0.5 + 0.75) - 0.6, 0, -1.2), 5, 5)
	_barrel(k, Vector3(-m * 2.6, 0, d * 0.5 + 0.75))


static func _woodcutter(k: Kit) -> void:
	# an open shed with one slope, its back to the forest
	for x: float in [-2.1, 0.0, 2.1]:
		k.beam(Vector3(x, 0, -2.3), Vector3(x, 2.1, -2.3), 0.13, k.tint(Kit.HONEY), 6)
		k.beam(Vector3(x, 0, 0.2), Vector3(x, 2.9, 0.2), 0.13, k.tint(Kit.HONEY), 6)
	k.beam(Vector3(-2.5, 2.15, -2.3), Vector3(2.5, 2.15, -2.3), 0.13, k.tint(Kit.HONEY))
	k.beam(Vector3(-2.5, 2.95, 0.2), Vector3(2.5, 2.95, 0.2), 0.13, k.tint(Kit.HONEY))
	for i in 6:
		k.beam(Vector3(-2.2, 0.35 + i * 0.32, -2.35), Vector3(2.2, 0.35 + i * 0.32, -2.35), 0.16, k.tint(Kit.HONEY, 0.12), 6)
	k.shingles(Vector3(2.8, 2.02, -2.9), Vector3(-2.8, 2.02, -2.9), Vector3(0, 1.25, 3.75), Kit.SHINGLE)
	k.shingles(Vector3(-2.8, 3.0, 1.05), Vector3(2.8, 3.0, 1.05), Vector3(0, 0.32, -0.3), Kit.SHINGLE)
	k.snow(Vector3(2.8, 2.02, -2.9), Vector3(-2.8, 2.02, -2.9), Vector3(0, 1.3, 3.8), 0.36)
	_woodpile(k, Vector3(-1.9, 0, -1.7), 8, 6, 1.0)
	_woodpile(k, Vector3(0.5, 0, -1.7), 6, 5, 1.0)
	# trunks waiting for the saw
	for r in 3:
		for i in 4 - r:
			var y := 0.24 + r * 0.40
			var z := 1.5 + (i + r * 0.5) * 0.48
			k.beam(Vector3(-2.7 + k.rng.randf_range(-0.15, 0.15), y, z), Vector3(0.5 + k.rng.randf_range(-0.2, 0.2), y, z), 0.24, k.tint(Kit.DARK if i % 2 else Color(0.86, 0.83, 0.76), 0.10), 8)
	# chopping block with its axe
	k.beam(Vector3(1.7, 0, 1.9), Vector3(1.7, 0.55, 1.9), 0.36, k.tint(Kit.OLD), 9)
	k.beam(Vector3(1.75, 0.62, 1.9), Vector3(2.25, 1.15, 1.8), 0.035, Kit.CUT, 5)
	k.box(Vector3(1.72, 0.66, 1.9), Vector3(0.26, 0.20, 0.05), Color(0.45, 0.46, 0.48), Kit.Stuff.IRON, Basis(Vector3.BACK, -0.8))
	for i in 9:
		var a := k.rng.randf() * TAU
		var p := Vector3(1.8, 0.08, 1.9) + Vector3(cos(a), 0, sin(a)) * k.rng.randf_range(0.55, 1.1)
		k.beam(p, p + Vector3(cos(a * 3.0), 0, sin(a * 3.0)) * 0.5, 0.08, Kit.CUT, 4)


## Planks on piles. y = 0 is the deck.
static func _deck(k: Kit, w: float, z0: float, z1: float) -> void:
	var z := z0 + 0.6
	while z < z1:
		for side: float in [-1.0, 1.0]:
			k.beam(Vector3(side * w * 0.5, -4.0, z), Vector3(side * w * 0.5, 0.5 + k.rng.randf_range(-0.1, 0.25), z), 0.15, k.tint(Kit.DARK, 0.12), 6)
		k.beam(Vector3(-w * 0.5 - 0.2, -0.2, z), Vector3(w * 0.5 + 0.2, -0.2, z), 0.11, k.tint(Kit.DARK), 5)
		z += 2.2
	z = z0
	while z < z1:
		var b := k.rng.randf_range(0.26, 0.36)
		k.box(Vector3(k.rng.randf_range(-0.06, 0.06), -0.05, z + b * 0.5), Vector3(w + k.rng.randf_range(-0.05, 0.25), 0.09, b - 0.03), k.tint(Kit.OLD, 0.14))
		z += b


static func _fish_rack(k: Kit, at: Vector3, length: float) -> void:
	for x: float in [0.0, length]:
		for s: float in [-0.3, 0.3]:
			k.beam(at + Vector3(x, 0, s), at + Vector3(x, 1.75, -s * 0.15), 0.045, Kit.OLD, 5)
	k.beam(at + Vector3(-0.2, 1.65, 0), at + Vector3(length + 0.2, 1.65, 0), 0.045, Kit.OLD, 5)
	var x := 0.18
	while x < length - 0.1:
		k.carve(PackedVector2Array([Vector2(at.x + x - 0.09, at.y + 1.25), Vector2(at.x + x, at.y + 1.05), Vector2(at.x + x + 0.09, at.y + 1.25), Vector2(at.x + x + 0.03, at.y + 1.52),
			Vector2(at.x + x + 0.09, at.y + 1.64), Vector2(at.x + x - 0.09, at.y + 1.64), Vector2(at.x + x - 0.03, at.y + 1.52)]), 0.05, k.tint(Color(0.66, 0.68, 0.68), 0.12), Kit.Stuff.CLOTH)
		_shift_last_carve(k, at.z)
		x += 0.26


static func _boat(k: Kit, at: Vector3, length: float, w: float) -> void:
	var old := k.at
	k.at = old * Transform3D(Basis.IDENTITY, at)
	_hull(k, length, w, 0.62, Kit.DARK, 0.35)
	k.box(Vector3(0, 0.30, -length * 0.15), Vector3(w * 0.8, 0.06, 0.28), Kit.HONEY)
	k.box(Vector3(0, 0.30, length * 0.18), Vector3(w * 0.8, 0.06, 0.28), Kit.HONEY)
	k.beam(Vector3(-0.2, 0.36, -length * 0.3), Vector3(0.15, 0.42, length * 0.38), 0.035, Kit.CUT, 5)
	k.at = old


## A clinker hull along z, bow at -z. Water line at y = 0.
static func _hull(k: Kit, length: float, w: float, depth: float, color: Color, rise: float) -> void:
	var n := 10
	var strakes := 4
	var ring := func(i: int, s: int) -> Vector3:
		var t := float(i) / n * 2.0 - 1.0
		var slim := pow(maxf(1.0 - pow(absf(t), 2.6), 0.0), 0.7)
		var a := float(s) / strakes
		var y := -depth * 0.45 + depth * pow(a, 1.2) + rise * t * t * (0.4 + a)
		return Vector3(w * 0.5 * slim * sin(a * PI * 0.5), y, t * length * 0.5)
	for s in strakes:
		var c := k.tint(color, 0.12)
		k._part += 1
		for i in n:
			for side: float in [-1.0, 1.0]:
				var flip := Vector3(side, 1, 1)
				var a: Vector3 = ring.call(i, s) * flip
				var b: Vector3 = ring.call(i + 1, s) * flip
				var d: Vector3 = ring.call(i, s + 1) * flip
				var e: Vector3 = ring.call(i + 1, s + 1) * flip
				for f: Array in [[a, b, e, d], [b, a, d, e]] if side > 0.0 else [[b, a, d, e], [a, b, e, d]]:
					k.quad(f[0], f[1], f[2], f[3], c)
	k._part += 1
	for i in n:
		for side: float in [-1.0, 1.0]:
			k.beam(ring.call(i, strakes) * Vector3(side, 1, 1), ring.call(i + 1, strakes) * Vector3(side, 1, 1), 0.05, Kit.HONEY, 4, Kit.Stuff.WOOD, -1.0, false)
			k._part -= 1


static func _pier(k: Kit) -> void:
	_deck(k, 2.0, -5.0, 3.4)
	var old := k.at
	k.at = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 3.1))
	_walls(k, 2.5, 2.1, 1.75, 0.0, 0.14)
	_gable(k, 1.35, 1.9, 3.15, 1.05, 0.14)
	_gable(k, 1.35, 1.9, 3.15, -1.05, 0.14)
	_roof(k, 1.75, 1.55, 3.3, -1.5, 1.55)
	_crest(k, 1.75, 1.55, 3.3, 1.58, Kit.TURQUOISE, "crane", false)
	_door(k, Vector3(0, 0.05, 1.2), Kit.OXBLOOD, 0.8, 1.55)
	k.at = old
	_fish_rack(k, Vector3(-0.85, 0.0, -0.4), 1.7)
	_fish_rack(k, Vector3(-0.85, 0.0, 0.8), 1.7)
	_barrel(k, Vector3(0.7, 0.0, -2.1), 0.26, 0.6)
	k.blob(Vector3(-0.55, 0.12, -2.6), Vector3(0.9, 0.35, 0.8), Color(0.55, 0.50, 0.40), Kit.Stuff.CLOTH)
	_boat(k, Vector3(1.85, -0.72, -2.6), 4.2, 1.15)


static func _field(k: Kit) -> void:
	# a low wattle fence, open at the front
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var x := -5.8 + i * 11.6 / 6.0
			if side < 0.0 or absf(x) > 1.5:
				k.beam(Vector3(x, 0, side * 4.8), Vector3(x, 0.95, side * 4.8), 0.06, k.tint(Kit.OLD, 0.12), 5)
		for i in 6:
			var z := -4.8 + i * 9.6 / 5.0
			k.beam(Vector3(side * 5.8, 0, z), Vector3(side * 5.8, 0.95, z), 0.06, k.tint(Kit.OLD, 0.12), 5)
	for y: float in [0.38, 0.74]:
		k.beam(Vector3(-5.9, y, -4.8), Vector3(5.9, y + 0.05, -4.8), 0.045, Kit.OLD, 4)
		k.beam(Vector3(-5.9, y, 4.8), Vector3(-1.8, y, 4.8), 0.045, Kit.OLD, 4)
		k.beam(Vector3(1.8, y, 4.8), Vector3(5.9, y, 4.8), 0.045, Kit.OLD, 4)
		for side: float in [-1.0, 1.0]:
			k.beam(Vector3(side * 5.8, y, -4.9), Vector3(side * 5.8, y + 0.04, 4.9), 0.045, Kit.OLD, 4)
	# scarecrow
	k.beam(Vector3(3.2, 0, -2.2), Vector3(3.2, 1.9, -2.2), 0.05, Kit.OLD, 5)
	k.beam(Vector3(2.4, 1.45, -2.2), Vector3(4.0, 1.5, -2.2), 0.04, Kit.OLD, 5)
	k.carve(PackedVector2Array([Vector2(2.5, 1.55), Vector2(3.9, 1.58), Vector2(3.85, 1.25), Vector2(3.5, 1.2), Vector2(3.65, 0.6), Vector2(2.8, 0.55), Vector2(2.9, 1.2), Vector2(2.5, 1.2)]), 0.12, Kit.OXBLOOD, Kit.Stuff.CLOTH)
	_shift_last_carve(k, -2.2)
	k.blob(Vector3(3.2, 1.85, -2.2), Vector3(0.36, 0.42, 0.36), Color(0.86, 0.74, 0.45), Kit.Stuff.STRAW)


static func _bakery(k: Kit) -> void:
	var old := k.at
	k.at = Transform3D(Basis.IDENTITY, Vector3(-0.35, 0, -1.6))
	_stones(k, 4.0, 3.8)
	_walls(k, 4.0, 3.8, 2.2, 0.2, 0.17)
	_gable(k, 2.1, 2.45, 5.0, 1.9, 0.17)
	_gable(k, 2.1, 2.45, 5.0, -1.9, 0.17)
	_roof(k, 2.85, 1.85, 5.2, -2.55, 2.7)
	_crest(k, 2.85, 1.85, 5.2, 2.72, Color(0.85, 0.62, 0.22), "horse")
	_window(k, Vector3(-0.95, 1.45, 2.05), Kit.OXBLOOD, 0.62, 0.66)
	_door(k, Vector3(0.75, 0.25, 2.05), Kit.TURQUOISE, 0.85, 1.7)
	k.at = old
	# the clay oven in the yard, whitewashed, with its chimney
	k.box(Vector3(1.55, 0.35, 1.9), Vector3(2.0, 0.7, 2.0), Kit.STONE, Kit.Stuff.STONE)
	k.blob(Vector3(1.55, 0.95, 1.9), Vector3(2.0, 1.9, 2.0), Color(0.93, 0.88, 0.78), Kit.Stuff.STONE, 0.03, 6, 10)
	k.box(Vector3(1.55, 2.2, 1.35), Vector3(0.5, 1.9, 0.5), Color(0.90, 0.84, 0.74), Kit.Stuff.STONE)
	k.box(Vector3(1.55, 3.2, 1.35), Vector3(0.66, 0.16, 0.66), Kit.OXBLOOD)
	k.box(Vector3(1.55, 1.02, 2.84), Vector3(0.72, 0.56, 0.14), Color(0.05, 0.03, 0.03), Kit.Stuff.EMBER)
	k.box(Vector3(1.55, 0.72, 2.95), Vector3(1.0, 0.09, 0.34), Kit.STONE, Kit.Stuff.STONE)
	k.beam(Vector3(2.75, 0.0, 2.9), Vector3(2.62, 2.0, 2.6), 0.03, Kit.CUT, 5)
	# loaves cooling on a table
	k.box(Vector3(-1.3, 0.78, 2.7), Vector3(1.7, 0.08, 0.8), k.tint(Kit.HONEY))
	for x: float in [-2.0, -0.6]:
		k.box(Vector3(x, 0.38, 2.7), Vector3(0.10, 0.76, 0.7), Kit.DARK)
	for i in 6:
		k.blob(Vector3(-1.95 + (i % 3) * 0.62, 0.90, 2.52 + (i / 3) * 0.38), Vector3(0.42, 0.26, 0.32), k.tint(Color(0.80, 0.52, 0.24)), Kit.Stuff.STRAW, 0.05)


static func _hunter(k: Kit) -> void:
	var old := k.at
	k.at = Transform3D(Basis.IDENTITY, Vector3(-0.7, 0, -0.9))
	_stones(k, 3.2, 3.2)
	_walls(k, 3.2, 3.2, 1.7, 0.2, 0.16, Kit.DARK)
	_gable(k, 1.7, 1.95, 4.5, 1.6, 0.16, Kit.DARK)
	_gable(k, 1.7, 1.95, 4.5, -1.6, 0.16, Kit.DARK)
	_roof(k, 2.3, 1.35, 4.7, -2.1, 2.3)
	_crest(k, 2.3, 1.35, 4.7, 2.33, Kit.OXBLOOD, "deer", false)
	_door(k, Vector3(0, 0.25, 1.75), Kit.HONEY, 0.85, 1.6)
	# antlers above the door
	for s: float in [-1.0, 1.0]:
		var p := Vector3(0, 2.45, 1.95)
		k.beam(p, p + Vector3(s * 0.55, 0.25, 0.1), 0.045, Kit.CUT, 5, Kit.Stuff.WOOD, 0.035)
		k.beam(p + Vector3(s * 0.55, 0.25, 0.1), p + Vector3(s * 0.85, 0.75, 0.15), 0.035, Kit.CUT, 5, Kit.Stuff.WOOD, 0.01)
		k.beam(p + Vector3(s * 0.4, 0.18, 0.1), p + Vector3(s * 0.42, 0.62, 0.2), 0.03, Kit.CUT, 5, Kit.Stuff.WOOD, 0.01)
	k.at = old
	# pelts stretched on frames
	for i in 3:
		k.at = Transform3D(Basis(Vector3.UP, -0.5 + i * 0.35), Vector3(1.9 - i * 0.2, 0, 2.2 - i * 1.75))
		for x: float in [-0.65, 0.65]:
			k.beam(Vector3(x, 0, 0), Vector3(x, 1.9, -0.25), 0.045, Kit.OLD, 5)
		k.beam(Vector3(-0.8, 1.75, -0.23), Vector3(0.8, 1.75, -0.23), 0.045, Kit.OLD, 5)
		k.beam(Vector3(-0.8, 0.35, -0.05), Vector3(0.8, 0.35, -0.05), 0.04, Kit.OLD, 5)
		k.carve(PackedVector2Array([Vector2(-0.5, 1.65), Vector2(-0.15, 1.45), Vector2(0.15, 1.45), Vector2(0.5, 1.65), Vector2(0.38, 1.1), Vector2(0.52, 0.5), Vector2(0.2, 0.62),
			Vector2(0.0, 0.4), Vector2(-0.2, 0.62), Vector2(-0.52, 0.5), Vector2(-0.38, 1.1)]), 0.05, [Color(0.58, 0.36, 0.20), Color(0.70, 0.68, 0.66), Color(0.34, 0.24, 0.18)][i], Kit.Stuff.CLOTH)
		_shift_last_carve(k, -0.14)
	k.at = old
	_woodpile(k, Vector3(-2.6, 0, 2.2), 4, 3, 0.7)


static func _store(k: Kit) -> void:
	# a granary on legs, so neither mice nor meltwater get in
	for x: float in [-1.9, 0.0, 1.9]:
		for z: float in [-2.6, 0.0, 2.2]:
			k.beam(Vector3(x, 0, z), Vector3(x, 0.95, z), 0.24, k.tint(Kit.DARK), 8, Kit.Stuff.WOOD, 0.15)
			k.beam(Vector3(x, 0.95, z), Vector3(x, 1.08, z), 0.36, k.tint(Kit.OLD), 9)
	for z: float in [-2.6, 0.0, 2.2]:
		k.beam(Vector3(-2.4, 1.2, z), Vector3(2.4, 1.2, z), 0.15, k.tint(Kit.HONEY))
	k.at = Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.4))
	k.box(Vector3(0, 1.38, 0.35), Vector3(4.6, 0.12, 6.0), k.tint(Kit.HONEY))
	_walls(k, 3.9, 4.2, 2.3, 1.4, 0.18)
	_gable(k, 2.0, 3.85, 6.6, 2.1, 0.18)
	_gable(k, 2.0, 3.85, 6.6, -2.1, 0.18)
	_roof(k, 2.95, 3.0, 6.8, -2.9, 3.7)
	_crest(k, 2.95, 3.0, 6.8, 3.73, Kit.OXBLOOD, "crane")
	_door(k, Vector3(0, 1.46, 2.28), Kit.TURQUOISE, 1.2, 1.8)
	for x: float in [-1.9, 1.9]:
		k.beam(Vector3(x, 1.4, 3.2), Vector3(x, 3.5, 3.2), 0.10, k.tint(Kit.OXBLOOD), 6)
	k.at = Transform3D.IDENTITY
	# a log with steps cut into it
	k.beam(Vector3(0, 0.0, 4.0), Vector3(0, 1.4, 2.8), 0.20, Kit.OLD, 6)
	for i in 4:
		k.box(Vector3(0, 0.25 + i * 0.32, 3.86 - i * 0.28), Vector3(0.62, 0.08, 0.24), Kit.CUT)
	for i in 4:
		k.blob(Vector3(-1.9 + (i % 2) * 0.62, 0.32, 3.1 + (i / 2) * 0.55), Vector3(0.62, 0.72, 0.52), k.tint(Color(0.78, 0.68, 0.48)), Kit.Stuff.CLOTH, 0.06)
	_barrel(k, Vector3(1.75, 0, 3.0))
	_barrel(k, Vector3(2.35, 0, 3.4), 0.28, 0.7)


static func _landing(k: Kit) -> void:
	_deck(k, 4.6, -5.0, 4.8)
	for z: float in [-4.2, -0.6]:
		for x: float in [-2.0, 2.0]:
			k.beam(Vector3(x, 0, z), Vector3(x, 0.75, z), 0.17, k.tint(Kit.DARK), 7)
	# lifting beam
	k.beam(Vector3(1.6, 0, -2.6), Vector3(1.6, 3.6, -2.6), 0.16, k.tint(Kit.HONEY), 7)
	k.beam(Vector3(1.6, 3.4, -2.6), Vector3(3.6, 4.1, -3.4), 0.11, k.tint(Kit.HONEY), 6)
	k.beam(Vector3(1.6, 1.9, -2.6), Vector3(2.8, 3.75, -3.1), 0.07, k.tint(Kit.HONEY), 5)
	k.beam(Vector3(3.5, 4.05, -3.38), Vector3(3.5, 1.5, -3.38), 0.02, Color(0.75, 0.66, 0.48), 4)
	k.blob(Vector3(3.5, 1.25, -3.38), Vector3(0.7, 0.7, 0.7), Color(0.72, 0.60, 0.40), Kit.Stuff.CLOTH)
	# the crane that greets the ships
	k.beam(Vector3(-1.9, 0, -4.7), Vector3(-1.9, 3.0, -4.7), 0.17, Kit.OXBLOOD, 7)
	var old := k.at
	k.at = Transform3D(Basis(Vector3.UP, 0.35), Vector3(-1.9, 3.05, -4.7))
	_head(k, "crane", 1.35, Kit.TURQUOISE)
	k.at = old
	_sun(k, Vector3(-1.9, 2.2, -4.5), 0.3)
	# goods under an awning
	for x: float in [-1.9, 1.9]:
		k.beam(Vector3(x, 0, 1.6), Vector3(x, 2.5, 1.6), 0.09, Kit.HONEY, 6)
		k.beam(Vector3(x, 0, 4.2), Vector3(x, 2.0, 4.2), 0.09, Kit.HONEY, 6)
	for i in 8:
		var x := -2.1 + i * 0.525
		k.quad(Vector3(x, 2.05, 4.6), Vector3(x, 2.65, 1.2), Vector3(x + 0.525, 2.65, 1.2), Vector3(x + 0.525, 2.05, 4.6), Kit.OXBLOOD if i % 2 else Color(0.92, 0.86, 0.72), Kit.Stuff.CLOTH)
		k.quad(Vector3(x + 0.525, 2.0, 4.6), Vector3(x + 0.525, 2.6, 1.2), Vector3(x, 2.6, 1.2), Vector3(x, 2.0, 4.6), Kit.OXBLOOD * 0.7 if i % 2 else Color(0.7, 0.65, 0.55), Kit.Stuff.CLOTH)
	for i in 3:
		k.box(Vector3(-1.2 + i * 0.95, 0.35, 3.1), Vector3(0.75, 0.7, 0.7), k.tint(Kit.HONEY, 0.15))
	k.box(Vector3(-0.8, 1.0, 3.1), Vector3(0.7, 0.6, 0.6), k.tint(Kit.HONEY, 0.15), Kit.Stuff.WOOD, Basis(Vector3.UP, 0.3))
	_barrel(k, Vector3(1.6, 0, 2.6))


static func _smithy(k: Kit) -> void:
	k.at = Transform3D(Basis.IDENTITY, Vector3(0.0, 0, -0.5))
	# stone back wall and forge
	for r in 4:
		for i in 8:
			k.blob(Vector3(-3.3 + i * 0.94 + (r % 2) * 0.3, 0.3 + r * 0.52, -1.8), Vector3(1.1, 0.68, 0.7), k.tint(Kit.STONE, 0.16), Kit.Stuff.STONE, 0.08, 3, 6)
	k.box(Vector3(-2.3, 0.55, -0.9), Vector3(1.7, 1.1, 1.4), Kit.STONE, Kit.Stuff.STONE)
	k.box(Vector3(-2.3, 1.13, -0.75), Vector3(1.2, 0.12, 0.8), Color.BLACK, Kit.Stuff.EMBER)
	k.box(Vector3(-2.3, 1.75, -1.35), Vector3(1.6, 1.2, 0.5), Kit.STONE * 0.85, Kit.Stuff.STONE)
	k.box(Vector3(-2.3, 4.0, -0.9), Vector3(0.95, 3.6, 0.95), Kit.STONE * 0.95, Kit.Stuff.STONE)
	k.box(Vector3(-2.3, 5.85, -0.9), Vector3(1.2, 0.2, 1.2), Kit.STONE * 0.8, Kit.Stuff.STONE)
	for x: float in [-3.3, 0.0, 3.3]:
		k.beam(Vector3(x, 0, 1.7), Vector3(x, 2.5, 1.7), 0.17, k.tint(Kit.HONEY), 7)
		k.beam(Vector3(x, 0, -1.9), Vector3(x, 2.5, -1.9), 0.15, k.tint(Kit.HONEY), 7)
	k.beam(Vector3(-3.9, 2.5, 1.7), Vector3(3.9, 2.5, 1.7), 0.16, k.tint(Kit.HONEY))
	k.beam(Vector3(-3.9, 2.5, -1.9), Vector3(3.9, 2.5, -1.9), 0.16, k.tint(Kit.HONEY))
	for i in 6:
		k.beam(Vector3(3.3, 0.25 + i * 0.36, -2.2), Vector3(3.3, 0.25 + i * 0.36, 2.0), 0.18, k.tint(Kit.HONEY, 0.12))
	# the ridge runs along the front here
	var old := k.at
	k.at = old * Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)
	_gable(k, 2.0, 2.75, 4.6, 3.5, 0.17)
	_gable(k, 2.0, 2.75, 4.6, -3.5, 0.17)
	_roof(k, 2.75, 2.1, 4.85, -4.1, 4.1)
	_crest(k, 2.75, 2.1, 4.85, 4.13, Kit.OXBLOOD, "horse", false)
	k.at = old
	# anvil, trough, hammer and the first spears
	k.beam(Vector3(-0.6, 0, 0.5), Vector3(-0.6, 0.6, 0.5), 0.30, Kit.OLD, 8)
	k.box(Vector3(-0.6, 0.72, 0.5), Vector3(0.34, 0.22, 0.24), Color(0.30, 0.31, 0.33), Kit.Stuff.IRON)
	k.box(Vector3(-0.6, 0.88, 0.5), Vector3(0.85, 0.14, 0.26), Color(0.38, 0.39, 0.42), Kit.Stuff.IRON)
	k.box(Vector3(1.2, 0.32, 0.9), Vector3(1.4, 0.6, 0.6), Kit.DARK)
	for i in 5:
		k.beam(Vector3(2.0 + i * 0.22, 0, 1.75), Vector3(2.0 + i * 0.22, 2.3, 1.5), 0.025, Kit.CUT, 4)
		k.beam(Vector3(2.0 + i * 0.22, 2.3, 1.5), Vector3(2.0 + i * 0.22, 2.62, 1.46), 0.05, Color(0.62, 0.64, 0.68), 4, Kit.Stuff.IRON, 0.005)
	k.at = Transform3D.IDENTITY


static func _tower(k: Kit) -> void:
	_stones(k, 2.7, 2.7)
	var top := TOWER_TOP - 0.1
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.beam(Vector3(x * 1.45, 0, z * 1.45), Vector3(x * 1.05, top + 2.1, z * 1.05), 0.17, k.tint(Kit.HONEY), 7)
	for i in 3:
		var y0 := 0.5 + i * 2.65
		var y1 := y0 + 2.5
		var s0 := lerpf(1.45, 1.05, y0 / 10.6)
		var s1 := lerpf(1.45, 1.05, y1 / 10.6)
		for q in 4:
			k.at = Transform3D(Basis(Vector3.UP, q * PI / 2), Vector3.ZERO)
			k.beam(Vector3(-s0, y0, s0), Vector3(s1, y1, s1), 0.085, k.tint(Kit.DARK), 5)
			k.beam(Vector3(s0, y0, s0), Vector3(-s1, y1, s1), 0.085, k.tint(Kit.DARK), 5)
			k.beam(Vector3(-s1 - 0.15, y1, s1), Vector3(s1 + 0.15, y1, s1), 0.11, k.tint(Kit.HONEY), 6)
	k.at = Transform3D.IDENTITY
	for i in 8:
		k.box(Vector3(-1.4 + i * 0.4, top, 0), Vector3(0.37, 0.12, 3.3), k.tint(Kit.OLD, 0.12))
	for q in 4:
		k.at = Transform3D(Basis(Vector3.UP, q * PI / 2), Vector3.ZERO)
		for i in 3:
			k.beam(Vector3(-1.75, top + 0.25 + i * 0.27, 1.5), Vector3(1.75, top + 0.25 + i * 0.27, 1.5), 0.14, k.tint(Kit.HONEY), 6)
	k.at = Transform3D.IDENTITY
	# a steep tent roof
	var e := top + 2.15
	var p := top + 5.0
	for q in 4:
		k.at = Transform3D(Basis(Vector3.UP, q * PI / 2), Vector3.ZERO)
		var rows := 6
		for r in rows:
			k._part += 1
			var t0 := float(r) / rows
			var t1 := float(r + 1) / rows
			var w0 := 1.95 * (1.0 - t0) + 0.05
			var w1 := 1.95 * (1.0 - t1) + 0.03
			var n := maxi(int(w0 * 2.0 / 0.5), 1)
			for i in n:
				var a0 := lerpf(-w0, w0, float(i) / n)
				var a1 := lerpf(-w0, w0, float(i + 1) / n) - 0.03
				var c := k.tint(Kit.SHINGLE, 0.15)
				var y0 := lerpf(e, p, t0) - 0.08
				var y1 := lerpf(e, p, t1)
				k.quad(Vector3(a0, y0, w0 + 0.08), Vector3(a0 * w1 / w0, y1, w1), Vector3(a1 * w1 / w0, y1, w1), Vector3(a1, y0, w0 + 0.08), c)
				k.quad(Vector3(a0, y0, w0 + 0.08), Vector3(a1, y0, w0 + 0.08), Vector3(a1, y0 - 0.05, w0), Vector3(a0, y0 - 0.05, w0), c * 0.7)
		k._part += 1
		for r in 3:
			var t0 := r / 3.0
			var t1 := (r + 1) / 3.0
			for f: Array in [[-1, t0, 1, t1, 1, t0], [-1, t0, -1, t1, 1, t1]]:
				for j in 3:
					var t: float = f[j * 2 + 1]
					var w := 2.0 * (1.0 - t) + 0.04
					k._v.append(k.at * Vector3(f[j * 2] * w, lerpf(e, p, t) + 0.02, w + 0.10))
					k._n.append(k.at.basis * Vector3(0, 0.55, 0.83))
					k._c.append(Color(1, 1, 1, 0.30))
					k._uv.append(Vector2.ZERO)
					k._uv2.append(Vector2(Kit.Stuff.SNOW, k._part))
	k.at = Transform3D.IDENTITY
	k.stake(Vector3(0, p - 0.1, 0), 0.9, 0.07, Kit.OXBLOOD)
	k.quad(Vector3(0.05, p + 0.35, 0), Vector3(0.05, p + 0.75, 0), Vector3(0.95, p + 0.62, 0), Vector3(0.95, p + 0.42, 0), Kit.OXBLOOD, Kit.Stuff.CLOTH)
	k.quad(Vector3(0.95, p + 0.42, 0), Vector3(0.95, p + 0.62, 0), Vector3(0.05, p + 0.75, 0), Vector3(0.05, p + 0.35, 0), Kit.OXBLOOD, Kit.Stuff.CLOTH)
	# the beacon basket on its arm
	k.beam(Vector3(1.2, top + 1.0, 1.2), Vector3(2.15, top + 1.25, 2.15), 0.09, Kit.DARK, 5)
	for i in 6:
		var a := TAU * i / 6.0
		k.beam(Vector3(2.15 + cos(a) * 0.18, top + 1.2, 2.15 + sin(a) * 0.18), Vector3(2.15 + cos(a) * 0.36, top + 1.75, 2.15 + sin(a) * 0.36), 0.03, Color(0.2, 0.19, 0.2), 4, Kit.Stuff.IRON)
	# ladder
	for x: float in [-0.25, 0.25]:
		k.beam(Vector3(x, 0, 2.2), Vector3(x, top, 1.35), 0.05, Kit.OLD, 5)
	for i in 18:
		var t := (i + 0.7) / 19.0
		k.box(Vector3(0, top * t, lerpf(2.2, 1.35, t)), Vector3(0.52, 0.05, 0.07), Kit.CUT)


## The fire the five families brought with them, and logs to sit on.
static func _hearth(k: Kit) -> void:
	for i in 11:
		var a := TAU * i / 11.0
		k.blob(Vector3(cos(a) * 0.95, 0.10, sin(a) * 0.95), Vector3(0.52, 0.42, 0.46) * k.rng.randf_range(0.85, 1.2), k.tint(Kit.STONE * 0.85, 0.15), Kit.Stuff.STONE, 0.12, 3, 6)
	k.blob(Vector3(0, 0.03, 0), Vector3(1.5, 0.3, 1.5), Color.BLACK, Kit.Stuff.EMBER, 0.1, 3, 9)
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		k.beam(Vector3(cos(a) * 0.72, 0.08, sin(a) * 0.72), Vector3(-cos(a) * 0.10, 0.72, -sin(a) * 0.10), 0.085, k.tint(Color(0.25, 0.17, 0.12), 0.2), 6)
	for i in 4:
		var a := TAU * i / 4.0 + 0.75
		var p := Vector3(cos(a), 0, sin(a)) * 2.7
		var side := Vector3(-sin(a), 0, cos(a)) * 1.0
		k.beam(p - side + Vector3.UP * 0.24, p + side + Vector3.UP * 0.24, 0.23, k.tint(Kit.OLD), 8)


## The merchant's boat, bow at -z.
static func _ship(k: Kit) -> void:
	_hull(k, 11.0, 3.0, 1.7, Kit.HONEY, 1.0)
	for i in 9:
		k.box(Vector3(0, 0.12, -3.6 + i * 0.9), Vector3(2.3 - absf(i - 4) * 0.22, 0.07, 0.85), k.tint(Kit.OLD, 0.1))
	k.beam(Vector3(0, 0, -0.4), Vector3(0, 7.2, -0.4), 0.13, k.tint(Kit.HONEY), 7, Kit.Stuff.WOOD, 0.08)
	k.beam(Vector3(-2.7, 6.4, -0.5), Vector3(2.7, 6.4, -0.5), 0.08, k.tint(Kit.DARK), 6)
	# a full sail in stripes
	for i in 8:
		k._part += 1
		var c: Color = Kit.OXBLOOD if i % 2 else Color(0.93, 0.87, 0.74)
		for j in 5:
			var p := func(a: int, b: int) -> Vector3:
				var u := a / 8.0 * 2.0 - 1.0
				var v := b / 5.0
				return Vector3(u * (2.6 - v * 0.25), 6.3 - v * 4.4, -0.62 - 1.25 * sin(v * PI * 0.85 + 0.15) * (1.0 - u * u * 0.55))
			var q := [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1)]
			k.quad(q[0], q[1], q[2], q[3], c, Kit.Stuff.CLOTH)
			k.quad(q[1], q[0], q[3], q[2], c * 0.85, Kit.Stuff.CLOTH)
	# the crane at the bow
	k.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 1.55, -5.2))
	_head(k, "crane", 1.7, Kit.TURQUOISE)
	k.at = Transform3D.IDENTITY
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0, 7.0, -0.4), Vector3(s * 1.4, 0.75, 1.6), 0.02, Color(0.75, 0.66, 0.48), 4)
	k.box(Vector3(0.45, 0.5, 2.0), Vector3(0.9, 0.7, 0.8), k.tint(Kit.HONEY))
	k.blob(Vector3(-0.5, 0.45, 1.9), Vector3(0.8, 0.7, 0.8), Color(0.75, 0.62, 0.42), Kit.Stuff.CLOTH)
	_barrel(k, Vector3(0.2, 0.15, 3.0), 0.3, 0.75)
	k.beam(Vector3(0.5, 1.6, 4.6), Vector3(0.75, -0.7, 5.6), 0.06, Kit.DARK, 5)


## A sled piled with trunks; runs towards -z.
static func _sled(k: Kit) -> void:
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.8, 0.10, 2.6), Vector3(s * 0.8, 0.10, -2.2), 0.08, Kit.HONEY, 6)
		k.beam(Vector3(s * 0.8, 0.10, -2.2), Vector3(s * 0.8, 0.75, -3.1), 0.08, Kit.HONEY, 6)
		for z: float in [-1.7, 0.2, 2.1]:
			k.beam(Vector3(s * 0.8, 0.1, z), Vector3(s * 0.7, 0.62, z), 0.06, Kit.DARK, 5)
			k.beam(Vector3(s * 1.0, 0.6, z), Vector3(s * 1.15, 1.7, z), 0.06, Kit.DARK, 5)
	for z: float in [-1.7, 0.2, 2.1]:
		k.beam(Vector3(-1.1, 0.62, z), Vector3(1.1, 0.62, z), 0.09, Kit.HONEY, 6)
	k.beam(Vector3(-0.8, 0.75, -3.1), Vector3(0.8, 0.75, -3.1), 0.06, Kit.HONEY, 6)
	for r in 3:
		for i in 4 - r:
			var x := (i - (3 - r) * 0.5) * 0.52
			var y := 0.95 + r * 0.44
			k.beam(Vector3(x, y, -2.4 + k.rng.randf_range(-0.3, 0.3)), Vector3(x, y, 3.3 + k.rng.randf_range(-0.4, 0.4)), 0.25, k.tint(Kit.DARK if (i + r) % 3 else Color(0.82, 0.79, 0.72), 0.1), 8)
	k.snow(Vector3(-0.55, 1.95, 3.0), Vector3(0.55, 1.95, 3.0), Vector3(0, 0, -5.0), 0.14)


## The great log hall of the title picture.
static func _hall(k: Kit) -> void:
	_stones(k, 13.0, 16.0)
	_walls(k, 13.0, 16.0, 5.6, 0.3, 0.30)
	_gable(k, 6.7, 6.2, 17.0, 8.0, 0.30)
	_gable(k, 6.7, 6.2, 17.0, -8.0, 0.30)
	_roof(k, 8.6, 4.2, 17.4, -9.6, 10.2)
	_crest(k, 8.6, 4.2, 17.4, 10.25, Kit.OXBLOOD, "deer", false)
	_sun(k, Vector3(0, 13.4, 8.6), 1.1)
	for x: float in [-4.2, 4.2]:
		_window(k, Vector3(x, 3.4, 8.32), Kit.TURQUOISE, 1.5, 1.7)
	for x: float in [-1.9, 1.9]:
		_window(k, Vector3(x, 8.6, 8.34), Kit.TURQUOISE, 1.1, 1.3, false)
	_door(k, Vector3(0, 0.6, 8.32), Kit.OXBLOOD, 2.4, 3.4)
	for x: float in [-2.2, 2.2]:
		k.beam(Vector3(x, 0, 11.2), Vector3(x, 4.6, 11.2), 0.24, Kit.TURQUOISE, 8)
	var old := k.at
	k.shingles(Vector3(-3.1, 4.3, 8.2), Vector3(-3.1, 4.3, 12.0), Vector3(3.1, 2.4, 0), Kit.SHINGLE)
	k.shingles(Vector3(3.1, 4.3, 12.0), Vector3(3.1, 4.3, 8.2), Vector3(-3.1, 2.4, 0), Kit.SHINGLE)
	k.snow(Vector3(-3.1, 4.3, 8.2), Vector3(-3.1, 4.3, 12.0), Vector3(3.1, 2.5, 0))
	k.snow(Vector3(3.1, 4.3, 12.0), Vector3(3.1, 4.3, 8.2), Vector3(-3.1, 2.5, 0))
	k.at = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0))
	_crest(k, 3.1, 4.3, 6.7, 12.05, Kit.OXBLOOD, "horse", false)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			k.at = old * Transform3D(Basis(Vector3.UP, side * PI / 2), Vector3(side * 6.85, 0, -4.8 + i * 4.8))
			_window(k, Vector3(0, 3.4, 0), Kit.TURQUOISE, 1.4, 1.6)
	k.at = old


## Small pictures of goods and ideas, only ever seen as icons. About one metre in size.
static func _good(k: Kit, what: String) -> void:
	match what:
		"wood":
			for p: Vector2 in [Vector2(-0.27, 0.24), Vector2(0.27, 0.24), Vector2(0.0, 0.70)]:
				k.beam(Vector3(p.x, p.y, 0.55), Vector3(p.x, p.y, -0.55), 0.25, k.tint(Kit.DARK, 0.15), 10)
		"fish":
			k.at = Transform3D(Basis(Vector3.BACK, 0.35), Vector3(0, 0.5, 0))
			k.carve(PackedVector2Array([Vector2(0.72, 0.02), Vector2(0.52, 0.20), Vector2(0.15, 0.29), Vector2(-0.22, 0.20), Vector2(-0.46, 0.05), Vector2(-0.74, 0.28), Vector2(-0.66, 0.0),
				Vector2(-0.74, -0.28), Vector2(-0.46, -0.05), Vector2(-0.22, -0.18), Vector2(0.15, -0.25), Vector2(0.52, -0.16)]), 0.2, Color(0.56, 0.68, 0.72), Kit.Stuff.CLOTH)
			k.beam(Vector3(0.48, 0.05, 0.08), Vector3(0.48, 0.05, 0.13), 0.05, Color(0.1, 0.1, 0.12), 8)
			k.carve(PackedVector2Array([Vector2(0.10, 0.26), Vector2(-0.12, 0.44), Vector2(-0.24, 0.20)]), 0.08, Kit.OXBLOOD)
		"rye":
			for i in 26:
				var a := i * 2.4
				var r := 0.16 * sqrt(i / 26.0)
				var foot := Vector3(cos(a) * r * 1.7, 0, sin(a) * r * 1.7)
				var neck := Vector3(cos(a) * r * 0.8, 0.52, sin(a) * r * 0.8)
				var top := Vector3(cos(a) * r * 3.0, 1.0 + 0.1 * cos(i), sin(a) * r * 3.0)
				k.beam(foot, neck, 0.02, Color(0.86, 0.68, 0.34), 4, Kit.Stuff.STRAW)
				k.beam(neck, top, 0.02, Color(0.86, 0.68, 0.34), 4, Kit.Stuff.STRAW)
				k.beam(top, top + (top - neck) * 0.38, 0.05, Color(0.95, 0.76, 0.36), 5, Kit.Stuff.STRAW, 0.015)
			k.beam(Vector3(0, 0.47, 0), Vector3(0, 0.58, 0), 0.19, Kit.OXBLOOD, 10, Kit.Stuff.CLOTH)
		"bread":
			k.blob(Vector3(0, 0.36, 0), Vector3(1.35, 0.78, 0.95), Color(0.80, 0.50, 0.22), Kit.Stuff.STRAW, 0.03, 8, 14)
			for i in 3:
				k.blob(Vector3(-0.33 + i * 0.33, 0.68 - absf(i - 1) * 0.06, 0.06), Vector3(0.11, 0.17, 0.62), Color(0.98, 0.88, 0.66), Kit.Stuff.STRAW, 0.0, 5, 8)
		"fur":
			k.at = Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, 0.5, 0))
			k.carve(PackedVector2Array([Vector2(-0.55, 0.55), Vector2(-0.18, 0.38), Vector2(-0.10, 0.60), Vector2(0.10, 0.60), Vector2(0.18, 0.38), Vector2(0.55, 0.55), Vector2(0.40, 0.05), Vector2(0.58, -0.45),
				Vector2(0.22, -0.32), Vector2(0.06, -0.38), Vector2(0.0, -0.75), Vector2(-0.06, -0.38), Vector2(-0.22, -0.32), Vector2(-0.58, -0.45), Vector2(-0.40, 0.05)]), 0.12, Color(0.55, 0.34, 0.19), Kit.Stuff.CLOTH)
			k.at = k.at * Transform3D(Basis.IDENTITY.scaled(Vector3(0.62, 0.62, 1)), Vector3(0, 0.02, 0.05))
			k.carve(PackedVector2Array([Vector2(-0.4, 0.4), Vector2(0.4, 0.4), Vector2(0.32, 0), Vector2(0.4, -0.35), Vector2(-0.4, -0.35), Vector2(-0.32, 0)]), 0.08, Color(0.78, 0.60, 0.42), Kit.Stuff.CLOTH)
		"iron":
			for e: Array in [[Vector3(-0.32, 0.17, 0.05), 0.2], [Vector3(0.34, 0.17, -0.05), -0.15], [Vector3(0.0, 0.50, 0.0), 0.7]]:
				k.box(e[0], Vector3(0.52, 0.30, 0.92), k.tint(Color(0.58, 0.62, 0.70), 0.1), Kit.Stuff.CLOTH, Basis(Vector3.UP, e[1]))
		"spear":
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(-s * 0.55, 0, s * 0.06), Vector3(s * 0.38, 0.95, s * 0.06), 0.045, Kit.HONEY, 7)
				k.beam(Vector3(s * 0.36, 0.93, s * 0.06), Vector3(s * 0.62, 1.20, s * 0.06), 0.12, Color(0.72, 0.76, 0.83), 4, Kit.Stuff.CLOTH, 0.01)
				k.beam(Vector3(s * 0.30, 0.87, s * 0.06), Vector3(s * 0.36, 0.93, s * 0.06), 0.075, Kit.OXBLOOD, 7, Kit.Stuff.CLOTH)
		"loyalty":
			_sun(k, Vector3(0, 0.55, 0), 0.62)
		"axe":
			k.beam(Vector3(-0.42, 0, 0), Vector3(0.36, 1.02, 0), 0.05, Kit.HONEY, 8)
			k.at = Transform3D(Basis(Vector3.BACK, -0.65), Vector3(0.28, 0.90, 0))
			k.carve(PackedVector2Array([Vector2(-0.10, 0.10), Vector2(0.12, 0.12), Vector2(0.46, 0.30), Vector2(0.52, 0.0), Vector2(0.44, -0.32), Vector2(0.12, -0.10), Vector2(-0.10, -0.10)]), 0.12, Color(0.70, 0.74, 0.82), Kit.Stuff.CLOTH)
		"ice":
			for e: Array in [[Vector3(-0.42, 0.10, 0.18), 0.3, 0.8], [Vector3(0.44, 0.10, 0.10), -0.5, 0.75], [Vector3(-0.02, 0.10, -0.55), 0.1, 0.8]]:
				k.box(e[0], Vector3(e[2], 0.20, 0.62), Color(0.74, 0.90, 0.98), Kit.Stuff.CLOTH, Basis(Vector3.UP, e[1]) * Basis(Vector3.RIGHT, 0.10))
			k.beam(Vector3(-0.30, 0.16, 0.30), Vector3(0.40, 1.02, 0.30), 0.045, Kit.HONEY, 8)
			k.beam(Vector3(-0.44, -0.02, 0.30), Vector3(-0.28, 0.18, 0.30), 0.08, Color(0.62, 0.66, 0.74), 6, Kit.Stuff.CLOTH, 0.0)
		"palisade":
			for i in 4:
				k.stake(Vector3(-0.51 + i * 0.34, 0, 0), 1.25 - absf(i - 1.4) * 0.09, 0.17, k.tint(Kit.HONEY, 0.1), 9)
			k.beam(Vector3(-0.75, 0.42, 0.17), Vector3(0.75, 0.42, 0.17), 0.055, Kit.DARK, 6)


# --- plants ------------------------------------------------------------------

## Collects leaf cards and trunks for one tree and turns them into a mesh.
class Shoot:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var off := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()

	func put(p: Vector3, normal: Vector3, color: Color, at_uv: Vector2, stuff: float, luck := 0.0, offset := Vector3.ZERO) -> void:
		v.append(p)
		n.append(normal)
		c.append(color)
		uv.append(at_uv)
		uv2.append(Vector2(stuff, luck))
		off.append_array([offset.x, offset.y, offset.z])

	func trunk(a: Vector3, b: Vector3, r: float, r2: float, color: Color, stuff: int, sides := 5) -> void:
		var dir := (b - a).normalized()
		var x := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.8 else Vector3.UP).normalized()
		var y := x.cross(dir)
		for i in sides:
			var u0 := x * cos(TAU * i / sides) + y * sin(TAU * i / sides)
			var u1 := x * cos(TAU * (i + 1) / sides) + y * sin(TAU * (i + 1) / sides)
			var t0 := float(i) / sides
			var t1 := float(i + 1) / sides
			for q: Array in [[a, u0, r, t0], [a, u1, r, t1], [b, u1, r2, t1], [a, u0, r, t0], [b, u1, r2, t1], [b, u0, r2, t0]]:
				put(q[0] + q[1] * q[2], q[1], color, Vector2(q[3], 0), stuff)

	## A bunch of leaf cards; the normals point away from its heart so it takes the light as one soft shape.
	func bunch(heart: Vector3, size: Vector3, cards: int, card: float, color: Color, stuff: int) -> void:
		for i in cards:
			var dir := Vector3(rng.randfn(), rng.randfn() * 0.8, rng.randfn()).normalized()
			var p := heart + dir * size * rng.randf_range(0.45, 1.0)
			var face := (dir + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.45).normalized()
			var x := face.cross(Vector3.UP if absf(face.y) < 0.9 else Vector3.RIGHT).normalized().rotated(face, rng.randf() * TAU)
			var y := face.cross(x)
			var s := card * rng.randf_range(0.8, 1.2)
			var luck := rng.randf()
			var shade := color * rng.randf_range(0.82, 1.15)
			for q: Array in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
				var o: Vector3 = (x * q[0] + y * q[1]) * s * 0.5
				put(p + o, (dir + Vector3.UP * 0.35 + o * 0.25).normalized(), shade, Vector2(q[0] * 0.5 + 0.5, q[1] * 0.5 + 0.5), stuff, luck, o)

	## Fine twigs hanging from a limb, two crossed cards.
	func twigs(from: Vector3, card: float, turn: float) -> void:
		for i in 2:
			var x := Vector3(cos(turn + i * PI / 2), 0, sin(turn + i * PI / 2)) * card * 0.5
			var low := Vector3(0, -card, 0)
			for q: Array in [[-x, 0.0, 0.0], [x, 1.0, 0.0], [x + low, 1.0, 1.0], [-x, 0.0, 0.0], [x + low, 1.0, 1.0], [-x + low, 0.0, 1.0]]:
				put(from + q[0], Vector3(x.x, card * 0.5, x.z).normalized(), Color(0.42, 0.30, 0.27), Vector2(q[1], q[2]), 10)

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		arrays[Mesh.ARRAY_CUSTOM0] = off
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m


## kind is a Land.Plant. far = the light version for the distance.
static func tree(kind: int, far := false) -> ArrayMesh:
	var key := "tree%d%s" % [kind, far]
	if not _made.has(key):
		var s := Shoot.new()
		s.rng.seed = kind * 31 + 5
		match kind:
			Land.Plant.SPRUCE: _spruce(s, far)
			Land.Plant.BIRCH: _birch(s, far)
			Land.Plant.PINE: _pine(s, far)
			Land.Plant.ROWAN: _rowan(s, far)
		_made[key] = s.mesh()
	return _made[key]


static func _spruce(s: Shoot, far: bool) -> void:
	var h := 10.5
	var layers := 4 if far else 8
	var points := 6 if far else 10
	if not far:
		s.trunk(Vector3(0, -0.3, 0), Vector3(0, 2.4, 0), 0.24, 0.17, Color(0.36, 0.27, 0.20), 0)
	for i in layers:
		var t := float(i) / layers
		var y := lerpf(1.1, h - 1.7, pow(t, 0.92))
		var r := lerpf(2.55, 0.62, t) * s.rng.randf_range(0.93, 1.07)
		var tall := (h - 1.0) / layers * 1.55
		var turn := s.rng.randf() * TAU
		var dark := Color(0.10, 0.17, 0.10)
		var tip := Color(0.23, 0.35, 0.17)
		var top := Vector3(0, y + tall, 0)
		for p in points:
			var a := turn + TAU * p / points
			var step := TAU / points
			var long := r * s.rng.randf_range(0.86, 1.14)
			var droop := -0.20 * r * s.rng.randf_range(0.6, 1.4)
			var out := Vector3(cos(a), 0, sin(a))
			var end := out * long + Vector3(0, y + droop, 0)
			var left := Vector3(cos(a - step * 0.5), 0, sin(a - step * 0.5)) * r * 0.70 + Vector3(0, y + 0.34 * r * 0.5, 0)
			var right := Vector3(cos(a + step * 0.5), 0, sin(a + step * 0.5)) * r * 0.70 + Vector3(0, y + 0.34 * r * 0.5, 0)
			var u := p * 0.37
			var nl := (Vector3(cos(a - step * 0.45), 0.75, sin(a - step * 0.45))).normalized()
			var nr := (Vector3(cos(a + step * 0.45), 0.75, sin(a + step * 0.45))).normalized()
			var ne := (out + Vector3.UP * 0.9).normalized()
			for q: Array in [[top, ne, dark, 0.0], [end, ne, tip, 1.0], [left, nl, dark.lerp(tip, 0.25), 0.55], [top, ne, dark, 0.0], [right, nr, dark.lerp(tip, 0.25), 0.55], [end, ne, tip, 1.0]]:
				s.put(q[0], q[1], q[2], Vector2(u + q[3] * 0.2, 1.0 - q[3]), 2)


static func _birch(s: Shoot, far: bool) -> void:
	var leaf := Color(0.44, 0.54, 0.20)
	var p := Vector3(0, -0.3, 0)
	var lean := Vector3(0.10, 1.0, 0.05)
	var r := 0.17
	var knots: Array[Vector3] = []
	for i in 5:
		var q := p + (lean + Vector3(s.rng.randf_range(-0.10, 0.10), 0, s.rng.randf_range(-0.10, 0.10))) * 1.95
		s.trunk(p, q, r, r * 0.80, Color.WHITE, 1, 4 if far else 6)
		r *= 0.80
		p = q
		knots.append(q)
	if far:
		for i in 3:
			s.bunch(knots[1 + i] + Vector3(0, 0.7 + i * 0.5, 0), Vector3(1.9 - i * 0.35, 1.5, 1.9 - i * 0.35), 7, 2.3, leaf, 3)
			s.twigs(knots[1 + i] + Vector3(0, 2.6 - i * 0.2, 0), 3.4 - i * 0.6, i * 1.1)
		return
	for i in 9:
		var t := i / 8.0
		var from := knots[1].lerp(knots[4], t)
		var a := i * 2.4
		var to := from + Vector3(cos(a), 0.75 + 0.6 * t, sin(a)) * lerpf(1.65, 0.75, t)
		var half := from.lerp(to, 0.55) + Vector3(0, -0.10, 0)      # limbs rise in a bow
		s.trunk(from, half, 0.055, 0.034, Color(0.6, 0.5, 0.45), 1 if i < 4 else 0, 3)
		s.trunk(half, to, 0.034, 0.012, Color(0.45, 0.34, 0.30), 0, 3)
		s.twigs(half + Vector3(0, 0.05, 0), lerpf(1.25, 0.9, t), a)
		s.twigs(to + Vector3(0, 0.12, 0), lerpf(1.7, 1.2, t), a + 0.8)
		s.bunch(to + Vector3(0, -0.10, 0), Vector3(1.05, 0.85, 1.05) * lerpf(1.1, 0.8, t), 12, 1.05, leaf, 3)
	s.bunch(knots[4] + Vector3(0, 0.3, 0), Vector3(0.8, 0.9, 0.8), 10, 0.95, leaf, 3)
	s.twigs(knots[4] + Vector3(0, 0.75, 0), 1.3, 0.4)


static func _pine(s: Shoot, far: bool) -> void:
	var bark := Color(0.62, 0.38, 0.24)
	var green := Color(0.20, 0.31, 0.17)
	s.trunk(Vector3(0, -0.3, 0), Vector3(0.2, 5.2, 0.1), 0.24, 0.18, Color(0.42, 0.32, 0.26), 0, 5)
	s.trunk(Vector3(0.2, 5.2, 0.1), Vector3(0.05, 10.6, 0.0), 0.18, 0.07, bark, 0, 5)
	for i in 4 if far else 8:
		var t := i / (3.0 if far else 7.0)
		var a := i * 2.1
		var from := Vector3(0.1, lerpf(6.2, 10.6, t), 0.05)
		var to := from + Vector3(cos(a), 0.30, sin(a)) * lerpf(2.1, 0.5, t)
		if not far:
			s.trunk(from, to, 0.06, 0.03, bark, 0, 3)
		s.bunch(to + Vector3(0, 0.15, 0), Vector3(1.15, 0.55, 1.15) * lerpf(1.1, 0.8, t) * (1.35 if far else 1.0), 7 if far else 12, 1.9 if far else 1.15, green, 4)


static func _rowan(s: Shoot, far: bool) -> void:
	var leaf := Color(0.36, 0.47, 0.20)
	s.trunk(Vector3(0, -0.3, 0), Vector3(0.1, 2.0, 0.0), 0.12, 0.09, Color(0.48, 0.42, 0.38), 0, 5)
	for i in 3 if far else 6:
		var a := i * 2.4
		var to := Vector3(cos(a) * 1.0, 3.2 + (i % 3) * 0.55, sin(a) * 1.0)
		s.trunk(Vector3(0.1, 1.9, 0), to, 0.055, 0.02, Color(0.45, 0.38, 0.34), 0, 3)
		s.bunch(to, Vector3(0.95, 0.75, 0.95) * (1.3 if far else 1.0), 6 if far else 11, 1.7 if far else 0.95, leaf, 3)
		s.twigs(to + Vector3(0, 0.5, 0), 1.6, a)
		if not far:
			for b in 5:
				var p := to + Vector3(s.rng.randf_range(-0.9, 0.9), s.rng.randf_range(-0.5, 0.4), s.rng.randf_range(-0.9, 0.9))
				for f in 4:
					var x := Vector3(cos(f * TAU / 4), 0, sin(f * TAU / 4)) * 0.13
					var y := Vector3(cos((f + 1) * TAU / 4), 0, sin((f + 1) * TAU / 4)) * 0.13
					for tip: float in [0.13, -0.13]:
						for q: Vector3 in [x, y, Vector3(0, tip, 0)]:
							s.put(p + q, q.normalized(), Color.WHITE, Vector2.ZERO, 8, 0.0, q)


## Small things: tufts, flowers, reeds, rye, stones and stumps.
static func small(what: String) -> ArrayMesh:
	if not _made.has(what):
		var s := Shoot.new()
		s.rng.seed = hash(what)
		match what:
			"grass", "reed", "rye", "fireweed":
				var stuff: int = {"grass": 5, "reed": 5, "rye": 9, "fireweed": 6}[what]
				var h: float = {"grass": 0.42, "reed": 1.5, "rye": 1.25, "fireweed": 1.5}[what]
				var w: float = {"grass": 0.75, "reed": 1.0, "rye": 0.95, "fireweed": 1.0}[what]
				var color: Color = {"grass": Color(0.68, 0.68, 0.62), "reed": Color(0.80, 0.74, 0.55), "rye": Color.WHITE, "fireweed": Color(0.34, 0.48, 0.20)}[what]
				for i in 3:
					var x := Vector3(cos(i * PI / 3), 0, sin(i * PI / 3)) * w * 0.5
					for q: Array in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
						var p: Vector3 = x * q[0] + Vector3(0, h * q[1] - 0.04, 0)
						s.put(p, (Vector3.UP + x * q[0] * 0.5).normalized(), color, Vector2(q[0] * 0.5 + 0.5, 1.0 - q[1]), stuff, i / 3.0, p)
			"stone":
				var rows: Array[PackedVector3Array] = []
				for r in 4:
					var row := PackedVector3Array()
					for i in 7:
						var t := PI * r / 3.0
						row.append(Vector3(sin(t) * cos(TAU * i / 7), cos(t) * 0.62, sin(t) * sin(TAU * i / 7)) * s.rng.randf_range(0.42, 0.56))
					row.append(row[0])
					rows.append(row)
				for r in 3:
					for i in 7:
						for q: Vector3 in [rows[r][i], rows[r + 1][i + 1], rows[r + 1][i], rows[r][i], rows[r][i + 1], rows[r + 1][i + 1]]:
							s.put(q, q.normalized(), Color(0.52, 0.51, 0.49), Vector2.ZERO, 7)
			"stump":
				s.trunk(Vector3(0, -0.2, 0), Vector3(0, 0.42, 0), 0.27, 0.22, Color(0.40, 0.31, 0.24), 0, 7)
				for i in 7:
					for q: Vector3 in [Vector3.ZERO, Vector3(cos(TAU * i / 7), 0, sin(TAU * i / 7)) * 0.22, Vector3(cos(TAU * (i + 1) / 7), 0, sin(TAU * (i + 1) / 7)) * 0.22]:
						s.put(q + Vector3(0, 0.42, 0), Vector3.UP, Color(0.90, 0.72, 0.48), Vector2.ZERO, 0)
		_made[what] = s.mesh()
	return _made[what]


## Tongues of flame, unit size; the shader keeps them upright and turned to the viewer.
static func flame() -> ArrayMesh:
	if not _made.has("flame"):
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var index := PackedInt32Array()
		for i in 4:
			var w: float = [0.62, 0.42, 0.42, 0.30][i]
			var x: float = [0.0, -0.26, 0.24, 0.05][i]
			var h: float = [1.0, 0.72, 0.64, 1.25][i]
			v.append_array([Vector3(x - w, 0, 0), Vector3(x + w, 0, 0), Vector3(x + w, h, 0), Vector3(x - w, h, 0)])
			uv.append_array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
			index.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_INDEX] = index
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_made.flame = m
	return _made.flame


## A handful of palisade stakes, two metres wide, standing on the line z = 0.
static func palisade() -> ArrayMesh:
	if not _made.has("palisade"):
		var k := Kit.new(77)
		for i in 5:
			k.stake(Vector3(-0.8 + i * 0.4, -0.4, k.rng.randf_range(-0.04, 0.04)), 3.2 * k.rng.randf_range(0.92, 1.06), 0.19 * k.rng.randf_range(0.92, 1.08), k.tint(Color(0.60, 0.45, 0.30), 0.14))
		k.beam(Vector3(-1.0, 0.8, -0.22), Vector3(1.0, 0.8, -0.22), 0.07, Kit.DARK, 5)
		k.beam(Vector3(-1.0, 1.9, -0.22), Vector3(1.0, 1.9, -0.22), 0.07, Kit.DARK, 5)
		_made.palisade = k.mesh()
	return _made.palisade
