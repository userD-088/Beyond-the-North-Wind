class_name Scenery extends Node3D
## Ground, water, forest and undergrowth of one valley.

const BEYOND := 760.0         # metres shown past the edge of the map
const SHARES := [[0.4, 0.5], [0.7, 0.8], [1.0, 1.0]]      # by quality: how far trees show every twig, how far they are models at all
const TWIGS := 72.0
const MODELS := 140.0
const CHUNK := 64             # cells
const WIDE := 8               # cells between two lines of the hills beyond the map
const GROVE := 24
const REGION := 64
const BUSH := 200             # looks from here on are kinds of bushes

## Many things that look alike, drawn in one go. It keeps its own list: asking the graphics card for it would hold up the game.
class Heap:
	var cells := PackedInt32Array()       # whose they are, in rising order
	var list := PackedFloat32Array()      # twelve numbers for where each of them stands, four more if it has to say what it is
	var drawn: Array[MultiMesh] = []

	func add(numbers: PackedFloat32Array, look := -1, cell := -1) -> void:
		list.append_array(numbers)
		if look >= 0:
			list.append_array([look, 0.0, 0.0, 0.0])
		cells.append(cell)

	func put(cell: int, numbers: PackedFloat32Array) -> void:
		var i := cells.bsearch(cell)
		if i == cells.size() or cells[i] != cell:
			return
		i *= list.size() / cells.size()
		for k in numbers.size():
			list[i + k] = numbers[k]
		for mm in drawn:
			mm.buffer = list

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
var _looks := PackedByteArray()               # what stands in each cell: 0 nothing, 1 + look of a tree, BUSH + kind
var _felled := {}                             # those that are not to be seen for now
var _groves := {}                             # Vector3i(x, y, look) -> Heap of models
var _regions := {}                            # Vector3i(x, y, 0) -> Heap of pictures
var _chunks := {}                             # Vector2i -> MeshInstance3D of the ground
var _shapes := [[], []]                       # the nodes of the close and of the middle trees
var _stumps := MultiMesh.new()


func _init(of: Land) -> void:
	land = of


## All that stands on the land. At once, or step by step as long as a loading screen is up, so that it keeps moving.
func lay() -> void:
	var parts := [[_prepare, 0.34, "ground"], [_lay_ground, 0.52, "river"], [_lay_river, 0.55, "river"], [_lay_lake, 0.58, "forest"], [_plant_forest, 0.67, "forest"],
		[_plant_beyond, 0.79, "stones"], [_strew_stones, 0.83, "stones"], [_lay_carpets, 0.86, "houses"]]
	for part: Array in parts:
		part[0].call()
		if Game.cover:
			await Game.cover.step(part[1], part[2])
	add_to_group("quality")
	set_quality(Game.quality())


func _prepare() -> void:
	var map := Vector4(Land.CORNER.x, Land.CORNER.y, 1.0 / Land.SIDE, 1.0 / Land.SIDE)
	_mask = Image.create(Land.N * 2, Land.N * 2, false, Image.FORMAT_RGBA8)
	_mask.fill(Color(0, 0, 0, 0))
	var mask := ImageTexture.create_from_image(_mask)
	var worn := ImageTexture.create_from_image(Image.create(Land.N * 2, Land.N * 2, false, Image.FORMAT_R8))
	_survey()
	var lie := ImageTexture.create_from_image(_lie)
	_holes = Image.create(Land.N, Land.N, false, Image.FORMAT_R8)
	water.shader = preload("res://shaders/river.gdshader")
	water.render_priority = -1      # plants first, because of their soft edges, then the river, then flames and smoke: or the later would paint over the nearer
	water.set_shader_parameter("elk", preload("res://assets/elk.png"))
	water.set_shader_parameter("holes", ImageTexture.create_from_image(_holes))
	water.set_shader_parameter("map", map)
	ground.shader = preload("res://shaders/ground.gdshader")
	plants.shader = preload("res://shaders/plant.gdshader")
	_middle.shader = plants.shader
	_distant.shader = preload("res://shaders/far_tree.gdshader")
	_stone.shader = preload("res://shaders/wood.gdshader")
	for material: ShaderMaterial in [plants, _middle, _distant] + _tufts:
		material.render_priority = -2
	for material: ShaderMaterial in [ground] + _tufts:
		if material != ground:
			material.shader = preload("res://shaders/meadow.gdshader")
		material.set_shader_parameter("mask", mask)
		material.set_shader_parameter("worn", worn)
		material.set_shader_parameter("lie", lie)
		material.set_shader_parameter("map", map)
		var looks: Array = Land.GROUNDS[land.ground_kind].get("looks", [0.0, 0.0, 0.0, 0.0])
		material.set_shader_parameter("looks", Vector4(looks[0], looks[1], looks[2], looks[3]))
	ground.set_shader_parameter("beach", 3.2 if land.ground_kind == "coast" else 1.0)
	water.set_shader_parameter("swell", 1.0 if land.ground_kind == "coast" else 0.0)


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

## Writes down what the shaders need to know about every corner.
func _survey() -> void:
	const W := Land.N + 1
	var thick := []           # how dense the forest is in every cell
	thick.resize(Land.N)
	Land.spread(Land.N, func(y: int) -> void:
		var row := PackedFloat32Array()
		row.resize(Land.N)
		for x in Land.N:
			row[x] = land.forest(Vector2i(x, y)) * 0.25
		thick[y] = row)
	var rows := []
	rows.resize(W)
	Land.spread(W, func(j: int) -> void:
		var row := PackedFloat32Array()
		row.resize(W * 4)
		var z := j * Land.CELL + Land.CORNER.y
		for i in W:
			var x := i * Land.CELL + Land.CORNER.x
			row[i * 4] = land.heights[j * W + i]
			row[i * 4 + 1] = clampf(land.banks[j * W + i], -20.0, 60.0)
			row[i * 4 + 2] = land.wet(x, z) - land.stony(x, z)
		for y in [j - 1, j]:
			if y >= 0 and y < Land.N:
				var here: PackedFloat32Array = thick[y]
				for x in Land.N:
					row[x * 4 + 3] += here[x]
					row[x * 4 + 7] += here[x]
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
	const ROW := Land.N / CHUNK
	var sheets := []
	sheets.resize(ROW * ROW)
	Land.spread(ROW * ROW, func(i: int) -> void: sheets[i] = _simpler(_chunk(Vector2i(i % ROW, i / ROW))))
	for i in sheets.size():
		var node := _add("Ground", sheets[i].get_mesh(), ground)
		node.lod_bias = 0.4
		if node.get_aabb().size.y < 5.0:           # so flat that it shades nothing
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_chunks[Vector2i(i % ROW, i / ROW)] = node
	_add("Hills", _surface(_hills()), ground).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The hills beyond the map: a wide grid that has every corner of the ground only where it touches the map.
## They have to bring along what the shader reads from pictures elsewhere.
func _hills() -> Array:
	var xs := _ruler(Land.CORNER.x)
	var zs := _ruler(Land.CORNER.y)
	var n := xs.size()
	var k := (n - 1 - Land.N / WIDE) / 2          # lines past each side
	var off := func(i: int) -> bool: return i < k or i >= n - 1 - k      # this strip lies beyond the map
	var rows := []
	rows.resize(n)
	Land.spread(n, func(j: int) -> void:
		var row := PackedVector3Array()
		for i in n:
			row.append(_far_corner(xs[i], zs[j]) if i <= k or i >= n - 1 - k or j <= k or j >= n - 1 - k else Vector3.ZERO)
		rows[j] = row)
	var v := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var index := PackedInt32Array()
	var corner := func(x: float, z: float, r: Vector3, up: Vector3) -> int:
		v.append(Vector3(x, r.x, z))
		normal.append(up)
		uv.append(Vector2(r.y, 0.0))
		uv2.append(Vector2(r.z, 0.0))
		return v.size() - 1
	for j in n:
		for i in n:
			var a := Vector2i(maxi(i - 1, 0), maxi(j - 1, 0))
			var b := Vector2i(mini(i + 1, n - 1), mini(j + 1, n - 1))
			corner.call(xs[i], zs[j], rows[j][i], Vector3((rows[j][a.x].x - rows[j][b.x].x) / (xs[b.x] - xs[a.x]), 1.0, (rows[a.y][i].x - rows[b.y][i].x) / (zs[b.y] - zs[a.y])).normalized())
	for j in n - 1:
		for i in n - 1:
			if not off.call(i) and not off.call(j):
				continue
			var square := [j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i]
			var side := -1               # of the square where the map begins
			if not off.call(i):
				side = 2 if j == k - 1 else (0 if j == n - 1 - k else -1)
			elif not off.call(j):
				side = 1 if i == k - 1 else (3 if i == n - 1 - k else -1)
			var ring := [square[(side + 2) % 4], square[(side + 3) % 4], square[side % 4]]
			if side >= 0:
				var from: int = square[side]
				var to: int = square[(side + 1) % 4]
				for s in range(1, WIDE):
					var at := v[from].lerp(v[to], float(s) / WIDE)
					ring.append(corner.call(at.x, at.z, _far_corner(at.x, at.z), normal[from].lerp(normal[to], float(s) / WIDE).normalized()))
			ring.append(square[(side + 1) % 4])
			for s in range(1, ring.size() - 1):
				index.append_array([ring[0], ring[s], ring[s + 1]])
	return _arrays(v, normal, uv, index, uv2)


## Height, metres from the water, and how thick the forest is.
func _far_corner(x: float, z: float) -> Vector3:
	return Vector3(land.shape(x, z), clampf(land.shore(x, z), -20.0, 60.0), land.density(Vector2(x, z)))


## Where the lines of the hills run along one side: evenly beside the map, further and further apart beyond.
static func _ruler(corner: float) -> PackedFloat32Array:
	var beyond := PackedFloat32Array()
	var d := 0.0
	while d < BEYOND:
		d += 5.0 + d * 0.11
		beyond.append(d)
	var marks := PackedFloat32Array()
	for i in range(beyond.size() - 1, -1, -1):
		marks.append(corner - beyond[i])
	for i in range(0, Land.N + 1, WIDE):
		marks.append(corner + i * Land.CELL)
	for b in beyond:
		marks.append(corner + Land.SIDE + b)
	return marks


func _chunk(c: Vector2i) -> Array:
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
	return _arrays(v, normal, uv, index, uv)


## The ground under a building has been cut and filled.
func reshape(a: Rect2i) -> void:
	for y in range(a.position.y, a.end.y + 1):
		for x in range(a.position.x, a.end.x + 1):
			var c := _lie.get_pixel(x, y)
			_lie.set_pixel(x, y, Color(land.heights[y * (Land.N + 1) + x], c.g, c.b, c.a))
	(ground.get_shader_parameter("lie") as ImageTexture).update(_lie)
	for cy in range(maxi((a.position.y - 1) / CHUNK, 0), mini((a.end.y + 1) / CHUNK, Land.N / CHUNK - 1) + 1):
		for cx in range(maxi((a.position.x - 1) / CHUNK, 0), mini((a.end.x + 1) / CHUNK, Land.N / CHUNK - 1) + 1):
			_chunks[Vector2i(cx, cy)].mesh = _surface(_chunk(Vector2i(cx, cy)))


# --- water -------------------------------------------------------------------

func _lay_river() -> void:
	const ROWS := 20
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
	_add("River", _surface(_arrays(v, normal, uv, index, uv2)), water).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
			if land.banks[j * W + i] > 5.0:
				continue
			var least := minf(minf(land.banks[j * W + i], land.banks[j * W + i + 1]), minf(land.banks[(j + 1) * W + i], land.banks[(j + 1) * W + i + 1]))
			var p := Land.centre(Vector2i(i, j))
			if least < 1.4 and absf(p.y - land.river_z(p.x)) > land.river_half(p.x) + 1.0 and p.y > land.river_z(p.x):
				var a: int = corner.call(i, j)
				var b: int = corner.call(i + 1, j)
				var c: int = corner.call(i + 1, j + 1)
				var d: int = corner.call(i, j + 1)
				index.append_array([a, b, c, a, c, d])
	_add("Lake", _surface(_arrays(v, normal, uv, index, uv2)), water).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _arrays(v: PackedVector3Array, normal: PackedVector3Array, uv: PackedVector2Array, index: PackedInt32Array, uv2: PackedVector2Array) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = normal
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = index
	return arrays


## Ground that loses corners with distance, never along its edges: small triangles far away cost the most and show the least.
static func _simpler(arrays: Array) -> ImporterMesh:
	var m := ImporterMesh.new()
	m.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.generate_lods(60.0, 25.0, [])
	return m


static func _surface(arrays: Array) -> ArrayMesh:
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


## How something stands at a place, as the twelve numbers the graphics card wants.
func _numbers(p: Vector2, turn: float, size: float, wide := 1.0) -> PackedFloat32Array:
	var s := sin(turn) * size * wide
	var c := cos(turn) * size * wide
	return PackedFloat32Array([c, 0.0, s, p.x, 0.0, size, 0.0, land.height(p.x, p.y), -s, 0.0, c, p.y])


func _tree_at(c: Vector2i, look: int) -> PackedFloat32Array:
	if look >= BUSH:
		return _numbers(Land.centre(c), luck(c, 3) * TAU, 0.95 + 0.5 * luck(c, 4), 1.15)
	var p := Land.centre(c) + Vector2(luck(c, 1) - 0.5, luck(c, 2) - 0.5) * 1.5
	return _numbers(p, luck(c, 3) * TAU, 0.66 + 0.52 * luck(c, 4), 0.9 + 0.2 * luck(c, 5))


func _show(heap: Heap, mesh: Mesh, material: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = heap.list.size() > heap.cells.size() * 12
	mm.mesh = mesh
	mm.instance_count = heap.cells.size()
	mm.buffer = heap.list
	heap.drawn.append(mm)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	add_child(node)
	return node


## Every tree as a model in its grove, sorted by what it looks like, or as a picture in its region.
func _gather(wide: int, models: bool) -> Dictionary:
	var rows := []
	rows.resize(ceili(Land.N / float(wide)))
	Land.spread(rows.size(), func(gy: int) -> void:
		var heaps := {}
		for y in range(gy * wide, mini(gy * wide + wide, Land.N)):
			for x in Land.N:
				var look := _looks[y * Land.N + x]
				if look == 0 or look >= BUSH and not models:
					continue
				var heap: Heap = heaps.get_or_add(Vector3i(x / wide, gy, look if models else 0), null)
				if heap == null:
					heap = Heap.new()
					heaps[Vector3i(x / wide, gy, look if models else 0)] = heap
				heap.add(_tree_at(Vector2i(x, y), look), -1 if models else look - 1, y * Land.N + x)
		rows[gy] = heaps)
	var all := {}
	for row: Dictionary in rows:
		all.merge(row)
	return all


func _plant_forest() -> void:
	var rows := []
	rows.resize(Land.N)
	Land.spread(Land.N, func(y: int) -> void:
		var row := PackedByteArray()
		row.resize(Land.N)
		for x in Land.N:
			var kind := land.trees[y * Land.N + x]
			if kind != Land.Plant.NONE:
				row[x] = BUSH + kind if kind >= Land.Plant.HAZEL else 1 + Plants.look(kind, luck(Vector2i(x, y), 6))
		rows[y] = row)
	for row: PackedByteArray in rows:
		_looks.append_array(row)
	_groves = _gather(GROVE, true)
	_regions = _gather(REGION, false)
	for key: Vector3i in _groves:
		if key.z >= BUSH:
			_show(_groves[key], Plants.small(_bush(key.z)), _bushes())
			continue
		for far in 2:
			var node := _show(_groves[key], Plants.tree(key.z - 1, far == 1), _middle if far else plants)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # their pictures do that
			_shapes[far].append(node)
	_show_distant()
	for key: Vector3i in _regions:
		var node := _show(_regions[key], _card(), _distant)
		node.custom_aabb = node.multimesh.get_aabb().grow(9.0)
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
	return "hazel" if look == BUSH + Land.Plant.HAZEL else "juniper"


## The mesh of something that fell() has taken away, and what it is made of.
func felled_shape(look: int) -> Array:
	return [Plants.tree(look - 1), plants] if look < BUSH else [Plants.small(_bush(look)), _bushes()]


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
	const WIDE := 320.0
	for ring: Array in [[0.0, 110.0, 5.0, 1.0], [110.0, 330.0, 9.0, 1.15], [330.0, BEYOND, 17.0, 1.5]]:
		var step: float = ring[2]
		var rows := []
		rows.resize(ceili((Land.SIDE + 2.0 * ring[1]) / step))
		Land.spread(rows.size(), func(j: int) -> void:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([land.rng_seed + 3, step, j])
			var heaps := {}
			var z: float = Land.CORNER.y - ring[1] + j * step
			var x: float = Land.CORNER.x - ring[1]
			while x < Land.CORNER.x + Land.SIDE + ring[1]:
				var away := maxf(maxf(Land.CORNER.x - x, x - Land.CORNER.x - Land.SIDE), maxf(Land.CORNER.y - z, z - Land.CORNER.y - Land.SIDE))
				if away <= ring[0]:
					x += step if away > -step * 2.0 else -away - step      # nothing to do over the map
					continue
				var p := Vector2(x, z) + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)) * step
				var kind := land.plant(p, rng, 0.9)
				if kind != Land.Plant.NONE:
					var key := Vector2i(floori(x / WIDE), floori(z / WIDE))
					if not heaps.has(key):
						heaps[key] = Heap.new()
					var size := rng.randf_range(0.75, 1.2) * (ring[3] as float)
					(heaps[key] as Heap).add(_numbers(p, rng.randf() * TAU, size, 1.1), Plants.look(kind, rng.randf()))
				x += step
			rows[j] = heaps)
		var all := _merge(rows)
		for key: Vector2i in all:
			var node := _show(all[key], _card(), _distant)
			node.custom_aabb = node.multimesh.get_aabb().grow(14.0)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Puts together what several rows have found for the same key.
static func _merge(rows: Array) -> Dictionary:
	var all := {}
	for row: Dictionary in rows:
		for key: Variant in row:
			if all.has(key):
				(all[key] as Heap).list.append_array((row[key] as Heap).list)
				(all[key] as Heap).cells.append_array((row[key] as Heap).cells)
			else:
				all[key] = row[key]
	return all


## Boulders along the banks, on the rocks and here and there in the forest; dead wood and bushes under the trees.
func _strew_stones() -> void:
	var rows := []
	rows.resize(Land.N)
	Land.spread(Land.N, func(y: int) -> void:
		var heaps := {}
		for x in Land.N:
			var c := Vector2i(x, y)
			var roll := luck(c, 31)
			if roll >= 0.12:
				continue
			var p := Land.centre(c)
			var d := land.banks[y * (Land.N + 1) + x]
			var woods := land.forest(c) if land.tree(c) < Land.Plant.HAZEL else 0.0
			var stony := _lie.get_pixel(x, y).b < -0.04
			var what := ""
			var size := 0.5 + 1.5 * luck(c, 32) * luck(c, 33)
			if roll < (0.07 if stony else (0.055 if absf(d) < 2.6 else 0.006)) and not (absf(p.x) < 60.0 and p.y > 0.0 and p.y < 60.0):
				what = "boulder%d" % (int(luck(c, 35) * 2.99))
				size *= 1.7 if stony else 1.0
			elif woods > 0.6 and roll > 0.06 and roll < 0.075:
				what = "deadwood0"
				size = 0.8 + 0.4 * luck(c, 33)
			elif woods > 0.0 and roll > 0.08 and d > 3.0:
				what = "hazel" if luck(c, 36) < 0.62 else "juniper"
				size = 0.7 + 0.6 * luck(c, 33)
			if what != "":
				var key := [what, x / REGION, y / REGION]
				if not heaps.has(key):
					heaps[key] = Heap.new()
				(heaps[key] as Heap).add(_numbers(p, luck(c, 34) * TAU, size, 1.1))
		rows[y] = heaps)
	var all := _merge(rows)
	for key: Array in all:
		var bush: bool = key[0] in ["hazel", "juniper"]
		var name: String = key[0]
		var node := _show(all[key], Plants.small(name) if bush else Models.building(name.rstrip("0123456789"), int(name.right(1))), _bushes() if bush else _stone)
		node.visibility_range_end = 230.0


func _bushes() -> ShaderMaterial:
	if not has_meta("bushes"):
		var m := ShaderMaterial.new()
		m.shader = plants.shader
		m.render_priority = plants.render_priority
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
	return _surface(_arrays(v, normal, uv, index, uv))


# --- changes -----------------------------------------------------------------

## Takes a tree away. Returns where it stood and its look, so it can be shown falling.
func fell(c: Vector2i, stump := true) -> Dictionary:
	var look := _looks[c.y * Land.N + c.x]
	if look == 0 or _felled.has(c):
		return {}
	_felled[c] = true
	_set_tree(c, look, false)
	var n := _tree_at(c, look)
	var where := Transform3D(Vector3(n[0], n[4], n[8]), Vector3(n[1], n[5], n[9]), Vector3(n[2], n[6], n[10]), Vector3(n[3], n[7], n[11]))
	if stump and _stumps.visible_instance_count < _stumps.instance_count:
		_stumps.set_instance_transform(_stumps.visible_instance_count, where)
		_stumps.visible_instance_count += 1
	for y in range(c.y - 1, c.y + 3):
		for x in range(c.x - 1, c.x + 3):
			if x >= 0 and y >= 0 and x <= Land.N and y <= Land.N:
				var was := _lie.get_pixel(x, y)
				_lie.set_pixel(x, y, Color(was.r, was.g, was.b, _shade(x, y)))
	(ground.get_shader_parameter("lie") as ImageTexture).update(_lie)
	return {"where": where, "look": look}


## A tree that was felled comes back.
## shortcut: trees felled before this place came onto the screen only show again the next time it does.
func grow(c: Vector2i) -> void:
	if _felled.erase(c):
		_set_tree(c, _looks[c.y * Land.N + c.x], true)


func _set_tree(c: Vector2i, look: int, shown: bool) -> void:
	var n := _tree_at(c, look)
	if not shown:           # a speck under the ground
		for k: int in [0, 2, 5, 8, 10]:
			n[k] *= 0.0001
		n[7] -= 30.0
	for heap: Heap in [_groves.get(Vector3i(c.x / GROVE, c.y / GROVE, look)), _regions.get(Vector3i(c.x / REGION, c.y / REGION, 0))]:
		if heap:
			heap.put(c.y * Land.N + c.x, n)


## Soil in the fields, no grass under houses, ash at the fire.
func tread(village: Village) -> void:
	_mask.fill(Color(0, 0, 0, 0))
	_dab(Village.FIRE, 5.5, 1.0, 0)
	_dab(Village.FIRE, 1.9, 1.0, 3)
	for p in bare:
		_dab(p, 4.5, 0.9, 0)
	for s in village.sites:
		var a := Village.area(s)
		var field: bool = s.has("crop") and s.type != "orchard"
		_mask.fill_rect(Rect2i(a.position * 2, a.size * 2).grow(-int(field)), Color(0, 0, 1, 0) if field else Color(0, 1, 0, 0))
	for c in village.cleared:
		_dab(Land.centre(c), 1.9, 0.8, 0)
	(ground.get_shader_parameter("mask") as ImageTexture).update(_mask)


## Where people walk again and again, see Ways.
func wear(metres: PackedByteArray) -> void:
	(ground.get_shader_parameter("worn") as ImageTexture).update(Image.create_from_data(Land.N * 2, Land.N * 2, false, Image.FORMAT_R8, metres))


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
	_add("Ice", _surface(_arrays(v, PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]), uv, PackedInt32Array([0, 1, 2, 0, 2, 3]), flow)), water).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func show_holes() -> void:
	if land.holes.is_empty() and not _holed:      # the trek has put something else there
		return
	_holed = not land.holes.is_empty()
	_holes.fill(Color.BLACK)
	for c in land.holes:
		_holes.set_pixelv(c, Color.WHITE)
	(water.get_shader_parameter("holes") as ImageTexture).update(_holes)
