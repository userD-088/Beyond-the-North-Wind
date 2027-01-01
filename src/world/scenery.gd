class_name Scenery extends Node3D
## Ground, water, forest and undergrowth of one valley.

const BEYOND := 760.0         # metres shown past the edge of the map
const SHARES := [[0.4, 0.5], [0.7, 0.8], [1.0, 1.0]]      # by quality: how far trees show every twig, how far they are models at all
const TWIGS := 72.0
const MODELS := 140.0
const CHUNK := 32             # cells
const GROVE := 24

var land: Land
var plants := ShaderMaterial.new()            # trees close by, and rye
var ground := ShaderMaterial.new()
var water := ShaderMaterial.new()

var _middle := ShaderMaterial.new()           # trees a little further off
var bare: Array[Vector2] = []                  # where the bank has come down
var _holed := false
var _distant := ShaderMaterial.new()          # pictures of trees
var _tufts: Array[ShaderMaterial] = [ShaderMaterial.new(), ShaderMaterial.new()]
var _carpets: Array[MultiMeshInstance3D] = []
var _stone := ShaderMaterial.new()
var _mask: Image                              # r trodden, g built over, b tilled, a scorched; one pixel per metre
var _lie: Image                               # at the corners of the cells: height, metres from the water, bog (stone below 0), forest
var _holes: Image
var _felled := {}
var _trees := {}                              # cell -> {where: Transform3D, look: int, at: [[MultiMesh, index], ...]}
var _chunks := {}                             # Vector2i -> MeshInstance3D of the ground
var _paths := {}                              # site id -> the way its people have trodden
var _shapes := [[], []]                       # the nodes of the close and of the middle trees
var _stumps := MultiMesh.new()


func _init(of: Land) -> void:
	land = of
	var map := Vector4(Land.CORNER.x, Land.CORNER.y, 1.0 / Land.SIDE, 1.0 / Land.SIDE)
	_mask = Image.create(Land.N * 2, Land.N * 2, false, Image.FORMAT_RGBA8)
	_mask.fill(Color(0, 0, 0, 0))
	var mask := ImageTexture.create_from_image(_mask)
	_survey()
	var lie := ImageTexture.create_from_image(_lie)
	_holes = Image.create(Land.N, Land.N, false, Image.FORMAT_R8)
	water.shader = preload("res://shaders/river.gdshader")
	water.set_shader_parameter("elk", preload("res://assets/elk.png"))
	water.set_shader_parameter("holes", ImageTexture.create_from_image(_holes))
	water.set_shader_parameter("map", map)
	ground.shader = preload("res://shaders/ground.gdshader")
	plants.shader = preload("res://shaders/plant.gdshader")
	_middle.shader = plants.shader
	_distant.shader = preload("res://shaders/far_tree.gdshader")
	_stone.shader = preload("res://shaders/wood.gdshader")
	for material: ShaderMaterial in [ground] + _tufts:
		if material != ground:
			material.shader = preload("res://shaders/meadow.gdshader")
		material.set_shader_parameter("mask", mask)
		material.set_shader_parameter("lie", lie)
		material.set_shader_parameter("map", map)
		var looks: Array = Land.GROUNDS[land.ground_kind].get("looks", [0.0, 0.0, 0.0, 0.0])
		material.set_shader_parameter("looks", Vector4(looks[0], looks[1], looks[2], looks[3]))
	ground.set_shader_parameter("beach", 3.2 if land.ground_kind == "coast" else 1.0)
	water.set_shader_parameter("swell", 1.0 if land.ground_kind == "coast" else 0.0)
	_lay_ground()
	_lay_river()
	_lay_lake()
	_plant_forest()
	_plant_beyond()
	_strew_stones()
	_lay_carpets()
	add_to_group("quality")
	set_quality(Game.quality())


func set_quality(level: int) -> void:
	var near: float = TWIGS * SHARES[level][0]
	var far: float = MODELS * SHARES[level][1]
	plants.set_shader_parameter("span", Vector2(0.0, near))
	_middle.set_shader_parameter("span", Vector2(near, far))
	_distant.set_shader_parameter("from", far)
	var reach := GROVE * Land.CELL * 0.75 + 8.0
	for m: MultiMeshInstance3D in _shapes[0]:
		m.visibility_range_end = near + reach
	for m: MultiMeshInstance3D in _shapes[1]:
		m.visibility_range_begin = maxf(near - reach, 0.0)
		m.visibility_range_end = far + reach
	for i in _carpets.size():
		_carpets[i].multimesh.visible_instance_count = int(_carpets[i].multimesh.instance_count * [0.25, 0.6, 1.0][level])


# --- ground ------------------------------------------------------------------

## Runs job(row) for many rows on all cores.
static func _spread(rows: int, job: Callable) -> void:
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(job, rows, -1, true))


## Writes down what the shaders need to know about every corner.
func _survey() -> void:
	const W := Land.N + 1
	var rows := []
	rows.resize(W)
	_spread(W, func(j: int) -> void:
		var row := PackedFloat32Array()
		row.resize(W * 4)
		var z := j * Land.CELL + Land.CORNER.y
		for i in W:
			var x := i * Land.CELL + Land.CORNER.x
			row[i * 4] = land.heights[j * W + i]
			row[i * 4 + 1] = clampf(land.banks[j * W + i], -20.0, 60.0)
			row[i * 4 + 2] = land.wet(x, z) - land.stony(x, z)
			row[i * 4 + 3] = _shade(i, j)
		rows[j] = row.to_byte_array())
	var all := PackedByteArray()
	for row: PackedByteArray in rows:
		all.append_array(row)
	_lie = Image.create_from_data(W, W, false, Image.FORMAT_RGBAF, all)
	_lie.convert(Image.FORMAT_RGBAH)


## Forest floor at one corner.
func _shade(i: int, j: int) -> float:
	var sum := 0.0
	for c: Vector2i in [Vector2i(i - 1, j - 1), Vector2i(i, j - 1), Vector2i(i - 1, j), Vector2i(i, j)]:
		if Land.inside(c):
			sum += land.forest(c) * 0.25
	return sum


func _lay_ground() -> void:
	for cy in Land.N / CHUNK:
		for cx in Land.N / CHUNK:
			var c := Vector2i(cx, cy)
			_chunks[c] = _add("Ground", _chunk(c), ground)
	# beyond the map: coarse, but its edge has the same corners
	var xs := _ruler(Land.CORNER.x)
	var zs := _ruler(Land.CORNER.y)
	var rows := []
	rows.resize(zs.size())
	_spread(zs.size(), func(j: int) -> void:
		var row := []
		for x in xs:
			var z := zs[j]
			var outside := x < Land.CORNER.x or z < Land.CORNER.y or x > Land.CORNER.x + Land.SIDE or z > Land.CORNER.y + Land.SIDE
			var edge: bool = is_equal_approx(x, Land.CORNER.x) or is_equal_approx(z, Land.CORNER.y) or is_equal_approx(x, Land.CORNER.x + Land.SIDE) or is_equal_approx(z, Land.CORNER.y + Land.SIDE)
			if outside or edge:
				var d := land.shore(x, z)
				row.append([land.shape(x, z, d), clampf(d, -20.0, 60.0), land.density(Vector2(x, z)) if outside else 0.0, outside])
			else:
				row.append(null)
		rows[j] = row)
	var n := xs.size()
	var v := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var index := PackedInt32Array()
	var at := func(i: int, j: int) -> float:
		var e: Variant = rows[clampi(j, 0, zs.size() - 1)][clampi(i, 0, n - 1)]
		return e[0] if e else land.height(xs[clampi(i, 0, n - 1)], zs[clampi(j, 0, zs.size() - 1)])
	for j in zs.size():
		for i in n:
			var e: Variant = rows[j][i]
			v.append(Vector3(xs[i], e[0] if e else -50.0, zs[j]))
			uv.append(Vector2(e[1], 0.0) if e else Vector2.ZERO)
			uv2.append(Vector2(e[2], 0.0) if e else Vector2.ZERO)
			var dx := (at.call(i + 1, j) as float) - (at.call(i - 1, j) as float) if e else 0.0
			var dz := (at.call(i, j + 1) as float) - (at.call(i, j - 1) as float) if e else 0.0
			normal.append(Vector3(-dx / (xs[mini(i + 1, n - 1)] - xs[maxi(i - 1, 0)]), 1.0, -dz / (zs[mini(j + 1, zs.size() - 1)] - zs[maxi(j - 1, 0)])).normalized())
			if i < n - 1 and j < zs.size() - 1 and e and rows[j][i + 1] and rows[j + 1][i] and rows[j + 1][i + 1]:
				var mx := (xs[i] + xs[i + 1]) * 0.5
				var mz := (zs[j] + zs[j + 1]) * 0.5
				if mx < Land.CORNER.x or mz < Land.CORNER.y or mx > Land.CORNER.x + Land.SIDE or mz > Land.CORNER.y + Land.SIDE:
					var k := j * n + i
					index.append_array([k, k + 1, k + n + 1, k, k + n + 1, k + n])
	_add("Hills", _surface(v, normal, uv, index, uv2), ground).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Where the lines of the ground run along one side: every cell on the map, wider and wider beyond.
static func _ruler(corner: float) -> PackedFloat32Array:
	var beyond := PackedFloat32Array()
	var d := 0.0
	while d < BEYOND:
		d += 5.0 + d * 0.11
		beyond.append(d)
	var marks := PackedFloat32Array()
	for i in range(beyond.size() - 1, -1, -1):
		marks.append(corner - beyond[i])
	for i in Land.N + 1:
		marks.append(corner + i * Land.CELL)
	for b in beyond:
		marks.append(corner + Land.SIDE + b)
	return marks


func _chunk(c: Vector2i) -> ArrayMesh:
	const W := Land.N + 1
	var v := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	var h := land.heights
	for j in CHUNK + 1:
		for i in CHUNK + 1:
			var x := c.x * CHUNK + i
			var y := c.y * CHUNK + j
			var k := y * W + x
			v.append(Vector3(x * Land.CELL + Land.CORNER.x, h[k], y * Land.CELL + Land.CORNER.y))
			var dx := h[k + (1 if x < Land.N else 0)] - h[k - (1 if x > 0 else 0)]
			var dz := h[k + (W if y < Land.N else 0)] - h[k - (W if y > 0 else 0)]
			normal.append(Vector3(-dx, Land.CELL * 2.0, -dz).normalized())
			uv.append(Vector2.ZERO)
			if i < CHUNK and j < CHUNK:
				var a := j * (CHUNK + 1) + i
				index.append_array([a, a + 1, a + CHUNK + 2, a, a + CHUNK + 2, a + CHUNK + 1])
	return _surface(v, normal, uv, index, uv)


## The ground under a building has been cut and filled.
func reshape(a: Rect2i) -> void:
	for y in range(a.position.y, a.end.y + 1):
		for x in range(a.position.x, a.end.x + 1):
			var c := _lie.get_pixel(x, y)
			_lie.set_pixel(x, y, Color(land.heights[y * (Land.N + 1) + x], c.g, c.b, c.a))
	(ground.get_shader_parameter("lie") as ImageTexture).update(_lie)
	for cy in range(maxi((a.position.y - 1) / CHUNK, 0), mini((a.end.y + 1) / CHUNK, Land.N / CHUNK - 1) + 1):
		for cx in range(maxi((a.position.x - 1) / CHUNK, 0), mini((a.end.x + 1) / CHUNK, Land.N / CHUNK - 1) + 1):
			_chunks[Vector2i(cx, cy)].mesh = _chunk(Vector2i(cx, cy))


# --- water -------------------------------------------------------------------

func _lay_river() -> void:
	const ROWS := 14
	var v := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var index := PackedInt32Array()
	var x := -Land.HALF - BEYOND
	var i := 0
	while x <= Land.HALF + BEYOND:
		for r in ROWS + 1:
			var wide := land.river_half(x) * 1.12 + 3.0
			var z := land.river_z(x) + (r * 2.0 / ROWS - 1.0) * wide
			if land.ground_kind == "coast":        # the sea goes on to the horizon
				z = land.river_z(x) + wide - pow(1.0 - r / float(ROWS), 2.2) * (BEYOND + 60.0)
			v.append(Vector3(x, Land.WATER_Y, z))
			normal.append(Vector3.UP)
			uv.append(Vector2(x, land.shore(x, z)))
			uv2.append(Vector2(0.2 if land.ground_kind == "coast" else 1.0, 0.0))
			if r < ROWS and x + 2.0 <= Land.HALF + BEYOND:
				var k := i * (ROWS + 1) + r
				index.append_array([k, k + ROWS + 1, k + ROWS + 2, k, k + ROWS + 2, k + 1])
		x += 2.0 if absf(x) < Land.HALF else 8.0
		i += 1
	_add("River", _surface(v, normal, uv, index, uv2), water).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Lake and brook, a hair lower than the river they run into.
func _lay_lake() -> void:
	const W := Land.N + 1
	var v := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var index := PackedInt32Array()
	var known := {}
	var corner := func(i: int, j: int) -> int:
		var key := j * W + i
		if not known.has(key):
			known[key] = v.size()
			var p := Vector2(i, j) * Land.CELL + Land.CORNER
			v.append(Vector3(p.x, Land.WATER_Y - 0.02, p.y))
			normal.append(Vector3.UP)
			var flows := land.is_brook(p)
			uv.append(Vector2(-p.y if flows else p.x, land.banks[key]))
			uv2.append(Vector2(0.55 if flows else 0.12, 0.0))
		return known[key]
	for j in Land.N:
		for i in Land.N:
			var least := minf(minf(land.banks[j * W + i], land.banks[j * W + i + 1]), minf(land.banks[(j + 1) * W + i], land.banks[(j + 1) * W + i + 1]))
			var p := Land.centre(Vector2i(i, j))
			if least < 1.4 and absf(p.y - land.river_z(p.x)) > land.river_half(p.x) + 1.0 and p.y > land.river_z(p.x):
				var a: int = corner.call(i, j)
				var b: int = corner.call(i + 1, j)
				var c: int = corner.call(i + 1, j + 1)
				var d: int = corner.call(i, j + 1)
				index.append_array([a, b, c, a, c, d])
	_add("Lake", _surface(v, normal, uv, index, uv2), water).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _surface(v: PackedVector3Array, normal: PackedVector3Array, uv: PackedVector2Array, index: PackedInt32Array, uv2: PackedVector2Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = normal
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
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


func _scatter(mesh: Mesh, where: Array, material: Material, looks := PackedByteArray()) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not looks.is_empty()
	mm.mesh = mesh
	mm.instance_count = where.size()
	for i in where.size():
		mm.set_instance_transform(i, where[i])
		if not looks.is_empty():
			mm.set_instance_custom_data(i, Color(looks[i], 0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	add_child(node)
	return node


func _plant_forest() -> void:
	var groves := {}
	var regions := {}
	var bushes := {}
	for y in Land.N:
		for x in Land.N:
			var c := Vector2i(x, y)
			var kind := land.tree(c)
			if kind >= Land.Plant.HAZEL:
				_trees[c] = {"where": _stand(Land.centre(c), luck(c, 3) * TAU, 0.95 + 0.5 * luck(c, 4), 1.15), "look": -kind, "at": []}
				bushes.get_or_add(kind, []).append(c)
			elif kind != Land.Plant.NONE:
				var p := Land.centre(c) + Vector2(luck(c, 1) - 0.5, luck(c, 2) - 0.5) * 1.5
				var look := Plants.look(kind, luck(c, 6))
				_trees[c] = {"where": _stand(p, luck(c, 3) * TAU, 0.66 + 0.52 * luck(c, 4), 0.9 + 0.2 * luck(c, 5)), "look": look, "at": []}
				groves.get_or_add(Vector3i(x / GROVE, y / GROVE, look), []).append(c)
				regions.get_or_add(Vector2i(x / 64, y / 64), []).append(c)
	for key: Vector3i in groves:
		var where: Array = groves[key].map(func(c: Vector2i) -> Transform3D: return _trees[c].where)
		for far in 2:
			var node := _scatter(Plants.tree(key.z, far == 1), where, _middle if far else plants)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # their pictures do that
			_shapes[far].append(node)
			for i in where.size():
				_trees[groves[key][i]].at.append([node.multimesh, i])
	for kind: int in bushes:
		var node := _scatter(Plants.small(_bush(-kind)), bushes[kind].map(func(c: Vector2i) -> Transform3D: return _trees[c].where), _bushes())
		for i in bushes[kind].size():
			_trees[bushes[kind][i]].at.append([node.multimesh, i])
	_show_distant()
	for key: Vector2i in regions:
		var looks := PackedByteArray(regions[key].map(func(c: Vector2i) -> int: return _trees[c].look))
		var node := _scatter(_card(), regions[key].map(func(c: Vector2i) -> Transform3D: return _trees[c].where), _distant, looks)
		node.custom_aabb = node.multimesh.get_aabb().grow(9.0)
		for i in looks.size():
			_trees[regions[key][i]].at.append([node.multimesh, i])
	_stumps.transform_format = MultiMesh.TRANSFORM_3D
	_stumps.mesh = Models.building("stump")
	_stumps.instance_count = 1500
	_stumps.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _stumps
	node.material_override = _stone
	node.custom_aabb = AABB(Vector3(Land.CORNER.x, -5, Land.CORNER.y), Vector3(Land.SIDE, 60, Land.SIDE))
	add_child(node)


static func _bush(look: int) -> String:
	return "hazel" if look == -Land.Plant.HAZEL else "juniper"


## The mesh of something that fell() has taken away, and what it is made of.
func felled_shape(look: int) -> Array:
	return [Plants.tree(look), plants] if look >= 0 else [Plants.small(_bush(look)), _bushes()]


static func _card() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	return quad


## Tells the shader what the pictures of the trees show.
func _show_distant() -> void:
	var sizes := PackedVector4Array()
	var layer := 0
	for i in Plants.LOOKS.size():
		var leaf: int = Plants.leaf_of(i)
		sizes.append(Vector4(Plants.TALL[i] * 0.75, Plants.TALL[i], layer, leaf))
		layer += 1 if leaf == 0 else 2
	_distant.set_shader_parameter("sizes", sizes)
	_distant.set_shader_parameter("looks", preload("res://assets/photo/trees.webp"))
	_distant.set_shader_parameter("forms", preload("res://assets/photo/trees_shape.webp"))


## Beyond the map there are only pictures of trees, thinner and larger the further away.
func _plant_beyond() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = land.rng_seed + 3
	var regions := {}
	for ring: Array in [[0.0, 110.0, 5.0, 1.0], [110.0, 330.0, 9.0, 1.15], [330.0, BEYOND, 17.0, 1.5]]:
		var step: float = ring[2]
		var z: float = Land.CORNER.y - ring[1]
		while z < Land.CORNER.y + Land.SIDE + ring[1]:
			var x: float = Land.CORNER.x - ring[1]
			while x < Land.CORNER.x + Land.SIDE + ring[1]:
				var away := maxf(maxf(Land.CORNER.x - x, x - Land.CORNER.x - Land.SIDE), maxf(Land.CORNER.y - z, z - Land.CORNER.y - Land.SIDE))
				if away <= ring[0]:
					x += step if away > -step * 2.0 else -away - step      # nothing to do over the map
					continue
				var p := Vector2(x, z) + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)) * step
				var kind := land.plant(p, rng, 0.9)
				if kind != Land.Plant.NONE:
					var size := rng.randf_range(0.75, 1.2) * (ring[3] as float)
					regions.get_or_add(Vector2i(floori(x / 190.0), floori(z / 190.0)), [[], PackedByteArray()])
					var r: Array = regions[Vector2i(floori(x / 190.0), floori(z / 190.0))]
					r[0].append(_stand(p, rng.randf() * TAU, size, 1.1))
					r[1].append(Plants.look(kind, rng.randf()))
				x += step
			z += step
	for key: Vector2i in regions:
		var node := _scatter(_card(), regions[key][0], _distant, regions[key][1])
		node.custom_aabb = node.multimesh.get_aabb().grow(14.0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Boulders along the banks, on the rocks and here and there in the forest; dead wood and bushes under the trees.
func _strew_stones() -> void:
	var lists := {}
	for y in Land.N:
		for x in Land.N:
			var c := Vector2i(x, y)
			var roll := luck(c, 31)
			var p := Land.centre(c)
			var d := land.banks[y * (Land.N + 1) + x]
			var woods := land.forest(c) if roll < 0.12 and land.tree(c) < Land.Plant.HAZEL else 0.0
			var stony := _lie.get_pixel(x, y).b < -0.04
			var what := ""
			var size := 0.5 + 1.5 * luck(c, 32) * luck(c, 33)
			if roll < (0.07 if stony else (0.055 if absf(d) < 2.6 else 0.006)) and not (absf(p.x) < 60.0 and p.y > 0.0 and p.y < 60.0):
				what = "boulder%d" % (int(luck(c, 35) * 2.99))
				size *= 1.7 if stony else 1.0
			elif woods > 0.6 and roll > 0.06 and roll < 0.075:
				what = "deadwood0"
				size = 0.8 + 0.4 * luck(c, 33)
			elif woods > 0.0 and roll > 0.08 and roll < 0.12 and d > 3.0:
				what = "hazel" if luck(c, 36) < 0.62 else "juniper"
				size = 0.7 + 0.6 * luck(c, 33)
			if what != "":
				lists.get_or_add([what, x / 64, y / 64], []).append(_stand(p, luck(c, 34) * TAU, size, 1.1))
	for key: Array in lists:
		var bush: bool = key[0] in ["hazel", "juniper"]
		var name: String = key[0]
		var node := _scatter(Plants.small(name) if bush else Models.building(name.rstrip("0123456789"), int(name.right(1))), lists[key], _bushes() if bush else _stone)
		node.visibility_range_end = 230.0


func _bushes() -> ShaderMaterial:
	if not has_meta("bushes"):
		var m := ShaderMaterial.new()
		m.shader = plants.shader
		set_meta("bushes", m)
	return get_meta("bushes")


## Two carpets of tufts: a thick one close by, a thin one further out.
func _lay_carpets() -> void:
	const KINDS := {"grass0": 0.55, "grass1": 0.62, "grass2": 0.62, "drygrass": 0.62, "sedge": 0.75, "reed0": 1.75, "reed1": 1.9, "fern0": 0.85, "fern1": 0.80, "fireweed0": 1.45, "fireweed1": 1.35,
		"daisy": 0.62, "butter": 0.60, "bluet": 0.62, "heather": 0.42, "berry": 0.40, "dock": 0.42}
	var cards := PackedVector4Array()
	var sizes := PackedVector2Array()
	for name: String in KINDS:
		var r: Array = Plants.cards[name]
		cards.append(Vector4(r[0], r[1], r[2], r[3]))
		sizes.append(Vector2(KINDS[name] * r[2] * 4096.0 / (r[3] * 3072.0), KINDS[name]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for ring in 2:
		var side: float = [64.0, 168.0][ring]
		var per: int = [150, 176][ring]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _tuft(3 if ring == 0 else 2)
		mm.instance_count = per * per
		var order := range(per * per)       # so that leaving some out thins them evenly
		for i in range(order.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var swap: int = order[i]
			order[i] = order[j]
			order[j] = swap
		for i in per * per:
			var p := (Vector2(i % per, i / per) + Vector2(rng.randf(), rng.randf())) * side / per
			mm.set_instance_transform(order[i], Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, 0, p.y)))
			mm.set_instance_custom_data(order[i], Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = _tufts[ring]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-2000, -50, -2000), Vector3(4000, 200, 4000))
		_tufts[ring].set_shader_parameter("side", side)
		_tufts[ring].set_shader_parameter("fade", [Vector2(62.0, 78.0), Vector2(88.0, 124.0)][ring])
		_tufts[ring].set_shader_parameter("cards", cards)
		_tufts[ring].set_shader_parameter("sizes", sizes)
		add_child(node)
		_carpets.append(node)


## Crossed cards one metre wide and tall; the shader gives them their size.
static func _tuft(blades: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	for b in blades:
		var a := PI * b / blades
		var x := Vector3(cos(a), 0, sin(a)) * 0.5
		var k := v.size()
		for row in 3:
			for s: float in [-1.0, 1.0]:
				v.append(x * s + Vector3(0, row * 0.5, 0) + Vector3(-x.z, 0, x.x) * (0.18 * row * row * 0.5))
				normal.append(Vector3.UP)
				uv.append(Vector2(s * 0.5 + 0.5, 1.0 - row * 0.5))
		for row in 2:
			index.append_array([k + row * 2, k + row * 2 + 2, k + row * 2 + 3, k + row * 2, k + row * 2 + 3, k + row * 2 + 1])
	return _surface(v, normal, uv, index, uv)


static func _hide(places: Array) -> void:
	for at: Array in places:
		var t: Transform3D = at[0].get_instance_transform(at[1])
		at[0].set_instance_transform(at[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.origin - Vector3(0, 30, 0)))


# --- changes -----------------------------------------------------------------

## Takes a tree away. Returns where it stood and its look, so it can be shown falling.
func fell(c: Vector2i, stump := true) -> Dictionary:
	var t: Dictionary = _trees.get(c, {})
	if t.is_empty():
		return t
	_hide(t.at)
	_trees.erase(c)
	_felled[c] = t
	if stump and _stumps.visible_instance_count < _stumps.instance_count:
		_stumps.set_instance_transform(_stumps.visible_instance_count, t.where)
		_stumps.visible_instance_count += 1
	for y in range(c.y - 1, c.y + 3):
		for x in range(c.x - 1, c.x + 3):
			if x >= 0 and y >= 0 and x <= Land.N and y <= Land.N:
				var was := _lie.get_pixel(x, y)
				_lie.set_pixel(x, y, Color(was.r, was.g, was.b, _shade(x, y)))
	(ground.get_shader_parameter("lie") as ImageTexture).update(_lie)
	return t


## A tree that was felled comes back.
## shortcut: trees felled before this place came onto the screen only show again the next time it does.
func grow(c: Vector2i) -> void:
	var t: Dictionary = _felled.get(c, {})
	if not t.is_empty():
		_felled.erase(c)
		_trees[c] = t
		for at: Array in t.at:
			at[0].set_instance_transform(at[1], t.where)


## Paths from every door to the fire, soil in the fields, no grass under houses.
func tread(village: Village) -> void:
	_mask.fill(Color(0, 0, 0, 0))
	_dab(Village.FIRE, 5.5, 1.0, 0)
	_dab(Village.FIRE, 1.9, 1.0, 3)
	for p in bare:
		_dab(p, 4.5, 0.9, 0)
	var ways := {}
	for s in village.sites:
		var a := Village.area(s)
		var field: bool = s.has("crop") and s.type != "orchard"
		_mask.fill_rect(Rect2i(a.position * 2, a.size * 2).grow(-int(field)), Color(0, 0, 1, 0) if field else Color(0, 1, 0, 0))
		var way: PackedVector2Array = _paths.get(s.id, PackedVector2Array())
		if way.is_empty() or Array(way).any(func(p: Vector2) -> bool: return village.land.walkers.is_point_solid(Land.cell(p))):
			var door := village.door(s)
			way = PackedVector2Array([door]) + village.land.way(village.land.walkers, door, Village.FIRE + Vector2(0, 3))
		ways[s.id] = way
	_paths = ways
	var trodden := {}      # near the fire most ways are the same
	for id: int in ways:
		var last: Vector2 = ways[id][0]
		_dab(last, 2.2, 0.9, 0)
		for p: Vector2 in ways[id]:
			for at: Vector2 in [last.lerp(p, 0.5), p]:
				if not trodden.has(at):
					trodden[at] = true
					_dab(at, 1.3, 0.75, 0)
			last = p
	for c in village.cleared:
		_dab(Land.centre(c), 1.9, 0.8, 0)
	(ground.get_shader_parameter("mask") as ImageTexture).update(_mask)


func _dab(p: Vector2, radius: float, strength: float, channel: int) -> void:
	var m := p - Land.CORNER
	for y in range(maxi(int(m.y - radius), 0), mini(int(m.y + radius) + 2, Land.N * 2)):
		for x in range(maxi(int(m.x - radius), 0), mini(int(m.x + radius) + 2, Land.N * 2)):
			var k := (1.0 - Vector2(x + 0.5, y + 0.5).distance_to(m) / radius) * 1.6
			if k > 0.0:
				var c := _mask.get_pixel(x, y)
				c[channel] = maxf(c[channel], minf(k, 1.0) * strength)
				_mask.set_pixel(x, y, c)


## Nothing but ice as far as one sees, and no shore anywhere.
func drown() -> void:
	for c: Node3D in get_children():
		c.visible = c.name == "River"
	var wide := Land.HALF + BEYOND
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for p: Vector2 in [Vector2(-1, -60), Vector2(1, -60), Vector2(1, wide), Vector2(-1, wide)]:
		v.append(Vector3(p.x * wide, Land.WATER_Y, p.y))
		uv.append(Vector2(p.x * wide, -50.0))
	var flow := PackedVector2Array([Vector2(0.2, 0), Vector2(0.2, 0), Vector2(0.2, 0), Vector2(0.2, 0)])
	_add("Ice", _surface(v, PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]), uv, PackedInt32Array([0, 1, 2, 0, 2, 3]), flow), water).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func show_holes() -> void:
	if land.holes.is_empty() and not _holed:      # the trek has put something else there
		return
	_holed = not land.holes.is_empty()
	_holes.fill(Color.BLACK)
	for c in land.holes:
		_holes.set_pixelv(c, Color.WHITE)
	(water.get_shader_parameter("holes") as ImageTexture).update(_holes)
