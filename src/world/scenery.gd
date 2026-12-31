class_name Scenery extends Node3D
## Ground, river, forest and undergrowth of one valley.

const REACH := 330.0          # metres shown in every direction
const NEAR := 95.0            # closer than this trees show all their leaves

var land: Land
var plants := ShaderMaterial.new()
var ground := ShaderMaterial.new()
var river := ShaderMaterial.new()

var _mask: Image              # r trodden, g forest, b tilled, a scorched; one pixel per metre
var _woods: Image             # the same with nothing but the forest in it
var _holes: Image
var _trees := {}              # cell -> {where: Transform3D, kind: int, at: [[MultiMesh, index], ...]}
var _tufts := {}              # cell -> [[MultiMesh, index], ...]
var _stumps := MultiMesh.new()


func _init(of: Land) -> void:
	land = of
	plants.shader = preload("res://shaders/plant.gdshader")
	plants.set_shader_parameter("sheet", preload("res://assets/leaves.png"))
	ground.shader = preload("res://shaders/ground.gdshader")
	river.shader = preload("res://shaders/river.gdshader")
	river.set_shader_parameter("elk", preload("res://assets/elk.png"))
	_mask = Image.create(240, 240, false, Image.FORMAT_RGBA8)
	_mask.fill(Color(0, 0, 0, 0))
	for y in Land.N:
		for x in Land.N:
			_shade(Vector2i(x, y))
	_woods = _mask.duplicate()
	ground.set_shader_parameter("mask", ImageTexture.create_from_image(_mask))
	_holes = Image.create(Land.N, Land.N, false, Image.FORMAT_R8)
	river.set_shader_parameter("holes", ImageTexture.create_from_image(_holes))
	_lay_ground()
	_lay_river()
	_plant_forest()
	_plant_small()


# --- ground ------------------------------------------------------------------

## Fine where the village is, coarse towards the horizon.
static func _ruler() -> PackedFloat32Array:
	var marks := PackedFloat32Array()
	var x := 0.0
	while x < REACH:
		marks.append(x)
		x += 2.0 if x < 124.0 else (5.0 if x < 180.0 else 11.0)
	marks.append(REACH)
	var both := PackedFloat32Array()
	for i in range(marks.size() - 1, 0, -1):
		both.append(-marks[i])
	both.append_array(marks)
	return both


func _lay_ground() -> void:
	var marks := _ruler()
	var n := marks.size()
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for z in marks:
		for x in marks:
			v.append(Vector3(x, land.height(x, z), z))
			uv.append(Vector2(clampf(land.shore(x, z), -20.0, 60.0), land.density(Vector2(x, z)) if maxf(absf(x), absf(z)) > 119.0 else 0.0))
	var normal := PackedVector3Array()
	var index := PackedInt32Array()
	for j in n:
		for i in n:
			var k := j * n + i
			var l := v[k - 1 if i > 0 else k]
			var r := v[k + 1 if i < n - 1 else k]
			var b := v[k - n if j > 0 else k]
			var f := v[k + n if j < n - 1 else k]
			normal.append(Vector3(-(r.y - l.y) / (r.x - l.x), 1.0, -(f.y - b.y) / (f.z - b.z)).normalized())
			if i < n - 1 and j < n - 1:
				index.append_array([k, k + 1, k + n + 1, k, k + n + 1, k + n])
	_add("Ground", _surface(v, normal, uv, index), ground)


func _lay_river() -> void:
	const ROWS := 14
	var v := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	var x := -REACH
	var i := 0
	while x <= REACH:
		for r in ROWS + 1:
			var z := land.river_z(x) + (r * 2.0 / ROWS - 1.0) * (land.river_half(x) * 1.12 + 3.0)
			v.append(Vector3(x, Land.WATER_Y, z))
			normal.append(Vector3.UP)
			uv.append(Vector2(x, land.shore(x, z)))
			if r < ROWS and x + 2.0 <= REACH:
				var k := i * (ROWS + 1) + r
				index.append_array([k, k + ROWS + 1, k + ROWS + 2, k, k + ROWS + 2, k + 1])
		x += 2.0
		i += 1
	_add("River", _surface(v, normal, uv, index), river).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _surface(v: PackedVector3Array, normal: PackedVector3Array, uv: PackedVector2Array, index: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = normal
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


func _add(title: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = title
	m.mesh = mesh
	m.material_override = material
	add_child(m)
	return m


# --- plants ------------------------------------------------------------------

## A quiet random number that belongs to a place.
static func luck(c: Vector2i, salt := 0) -> float:
	return (hash(Vector3i(c.x, c.y, salt)) & 0xffff) / 65535.0


func _stand(p: Vector2, turn: float, size: float, wide := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(size * wide, size, size * wide)), Vector3(p.x, land.height(p.x, p.y), p.y))


## One field of copies round a common middle, seen only between two distances.
func _scatter(mesh: Mesh, where: Array, from := 0.0, to := 0.0, shadow := true) -> MultiMesh:
	var middle := Vector3.ZERO
	for t: Transform3D in where:
		middle += t.origin / where.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = where.size()
	for i in where.size():
		var t: Transform3D = where[i]
		t.origin -= middle
		mm.set_instance_transform(i, t)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = plants
	node.position = middle
	node.visibility_range_begin = from
	node.visibility_range_begin_margin = 4.0 if from > 0.0 else 0.0
	node.visibility_range_end = to
	node.visibility_range_end_margin = 4.0 if to > 0.0 else 0.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm


func _plant_forest() -> void:
	var chunks := {}
	for y in Land.N:
		for x in Land.N:
			var c := Vector2i(x, y)
			if land.tree(c) != Land.Plant.NONE:
				var p := Land.centre(c) + Vector2(luck(c, 1) - 0.5, luck(c, 2) - 0.5) * 1.5
				var t := _stand(p, luck(c, 3) * TAU, 0.72 + 0.5 * luck(c, 4), 0.9 + 0.2 * luck(c, 5))
				_trees[c] = {"where": t, "kind": land.tree(c), "at": []}
				chunks.get_or_add(Vector3i(x / 20, y / 20, land.tree(c)), []).append(c)
	for key: Vector3i in chunks:
		var where: Array = chunks[key].map(func(c: Vector2i) -> Transform3D: return _trees[c].where)
		var near := _scatter(Models.tree(key.z), where, 0.0, NEAR)
		var far := _scatter(Models.tree(key.z, true), where, NEAR)
		for i in chunks[key].size():
			_trees[chunks[key][i]].at = [[near, i], [far, i]]
	# beyond the map: scenery only
	var rng := RandomNumberGenerator.new()
	rng.seed = land.rng_seed + 3
	var outside := {}
	var z := -REACH + 2.0
	while z < REACH:
		var x := -REACH + 2.0
		while x < REACH:
			var p := Vector2(x + rng.randf_range(-1.8, 1.8), z + rng.randf_range(-1.8, 1.8))
			if maxf(absf(p.x), absf(p.y)) > Land.HALF:
				var kind := land.plant(p, rng, 0.75)
				if kind != Land.Plant.NONE:
					outside.get_or_add(Vector3i(floori(x / 66.0), floori(z / 66.0), kind), []).append(_stand(p, rng.randf() * TAU, rng.randf_range(0.8, 1.3), 1.1))
			x += 4.0
		z += 4.0
	for key: Vector3i in outside:
		_scatter(Models.tree(key.z, true), outside[key])
	_stumps.transform_format = MultiMesh.TRANSFORM_3D
	_stumps.mesh = Models.small("stump")
	_stumps.instance_count = 600
	_stumps.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _stumps
	node.material_override = plants
	node.custom_aabb = AABB(Vector3(-130, -5, -130), Vector3(260, 40, 260))
	add_child(node)


func _plant_small() -> void:
	var chunks := {}
	var add := func(c: Vector2i, what: String, t: Transform3D) -> void:
		chunks.get_or_add([c.x / 15, c.y / 15, what], []).append([c, t])
	for y in Land.N:
		for x in Land.N:
			var c := Vector2i(x, y)
			var p := Land.centre(c)
			var d := land.shore(p.x, p.y)
			var woods := land.forest(c)
			var patch := luck(c / 4, 9) * 0.5 + luck(c / 2, 10) * 0.5
			if d < 0.1:
				continue
			for i in 3:
				var q := p + Vector2(luck(c, 20 + i) - 0.5, luck(c, 30 + i) - 0.5) * 2.0
				if land.shore(q.x, q.y) > 1.6 and luck(c, 40 + i) < 0.62 - woods * 0.25:
					add.call(c, "grass", _stand(q, luck(c, 50 + i) * TAU, 0.6 + 0.8 * luck(c, 60 + i)))
			if d < 2.6 and patch > 0.42 and luck(c, 11) < 0.75:
				for i in 2:
					var q := p + Vector2(luck(c, 12 + i) - 0.5, luck(c, 14 + i) - 0.5) * 2.0
					add.call(c, "reed", _stand(q, luck(c, 16 + i) * TAU, 0.75 + 0.5 * luck(c, 18 + i)))
			elif woods > 0.0 and woods < 0.9 and patch > 0.55 and luck(c, 21) < 0.8:
				for i in 2:
					var q := p + Vector2(luck(c, 22 + i) - 0.5, luck(c, 24 + i) - 0.5) * 2.0
					add.call(c, "fireweed", _stand(q, luck(c, 26 + i) * TAU, 0.7 + 0.5 * luck(c, 28 + i)))
			if luck(c, 31) < (0.10 if d < 3.0 else 0.012):
				var size := 0.5 + 1.6 * luck(c, 32) * luck(c, 33)
				add.call(c, "stone", _stand(p, luck(c, 34) * TAU, size, 1.2))
	for key: Array in chunks:
		var list: Array = chunks[key]
		var mm := _scatter(Models.small(key[2]), list.map(func(e: Array) -> Transform3D: return e[1]), 0.0, 260.0 if key[2] == "stone" else 85.0, key[2] == "stone")
		for i in list.size():
			_tufts.get_or_add(list[i][0], []).append([mm, i])


static func _hide(places: Array) -> void:
	for at: Array in places:
		var t: Transform3D = at[0].get_instance_transform(at[1])
		at[0].set_instance_transform(at[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.origin))


# --- changes -----------------------------------------------------------------

## Takes a tree away. Returns where it stood and its kind, so it can be shown falling.
func fell(c: Vector2i, stump := true) -> Dictionary:
	var t: Dictionary = _trees.get(c, {})
	if t.is_empty():
		return t
	_hide(t.at)
	_trees.erase(c)
	if stump and _stumps.visible_instance_count < _stumps.instance_count:
		_stumps.set_instance_transform(_stumps.visible_instance_count, t.where)
		_stumps.visible_instance_count += 1
	for y in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			if Land.inside(Vector2i(x, y)):
				_shade(Vector2i(x, y))
	return t


## Forest floor under one cell, written straight into the mask.
func _shade(c: Vector2i) -> void:
	var g := land.forest(c)
	for i in 4:
		var x := c.x * 2 + i % 2
		var y := c.y * 2 + i / 2
		for image: Image in [_mask, _woods]:
			if image:
				var was := image.get_pixel(x, y)
				image.set_pixel(x, y, Color(was.r, g, was.b, was.a))


## Paths from every door to the fire, soil in the fields, no grass under houses.
func tread(village: Village) -> void:
	_mask.copy_from(_woods)
	_dab(Village.FIRE, 5.5, 1.0, 0)
	_dab(Village.FIRE, 1.9, 1.0, 3)
	for s in village.sites:
		var a := Village.area(s)
		if s.type == "field":
			for y in range(a.position.y * 2 + 1, a.end.y * 2 - 1):
				for x in range(a.position.x * 2 + 1, a.end.x * 2 - 1):
					var was := _mask.get_pixel(x, y)
					_mask.set_pixel(x, y, Color(was.r, was.g, 1.0, was.a))
		var door := village.door(s)
		_dab(door, 2.2, 0.9, 0)
		var last := door
		for p in village.land.way(village.land.walkers, door, Village.FIRE + Vector2(0, 3)):
			_dab(last.lerp(p, 0.5), 1.3, 0.75, 0)
			_dab(p, 1.3, 0.75, 0)
			last = p
		for y in range(a.position.y, a.end.y):
			for x in range(a.position.x, a.end.x):
				_hide(_tufts.get(Vector2i(x, y), []))
				_tufts.erase(Vector2i(x, y))
	(ground.get_shader_parameter("mask") as ImageTexture).update(_mask)


func _dab(p: Vector2, radius: float, strength: float, channel: int) -> void:
	var m := p + Vector2(120, 120)
	for y in range(maxi(int(m.y - radius), 0), mini(int(m.y + radius) + 2, 240)):
		for x in range(maxi(int(m.x - radius), 0), mini(int(m.x + radius) + 2, 240)):
			var k := (1.0 - Vector2(x + 0.5, y + 0.5).distance_to(m) / radius) * 1.6
			if k > 0.0:
				var c := _mask.get_pixel(x, y)
				c[channel] = maxf(c[channel], minf(k, 1.0) * strength)
				_mask.set_pixel(x, y, c)


func show_holes() -> void:
	_holes.fill(Color.BLACK)
	for c in land.holes:
		_holes.set_pixelv(c, Color.WHITE)
	(river.get_shader_parameter("holes") as ImageTexture).update(_holes)
