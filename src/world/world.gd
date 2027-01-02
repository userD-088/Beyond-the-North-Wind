class_name World extends Node3D
## Shows a village: houses, fences, fires, boats and people, wherever the rules say they are.

const DECK := 0.55               # height of piers above the water line
const FADE := 9.0                # seconds a fallen fighter stays in sight
const FULL := 95.0               # metres up to which buildings show every carving
const WHOLE := AABB(Vector3(Land.CORNER.x, -10, Land.CORNER.y), Vector3(Land.SIDE, 90, Land.SIDE))

var village: Village
var scenery: Scenery
var light := Daylight.new()
var crowd := Crowd.new({"man": 420, "woman": 90, "child": 90, "horse": 150, "elk": 24, "mammoth": 8, "wolf": 16, "dog": 16, "cow": 24, "sheep": 40, "pig": 20, "goose": 24, "hen": 48, "crane": 10, "camel": 8})
var folk: Folk
var ways: Ways
var ear: Ear
var wood := ShaderMaterial.new()

var show_at := -1.0              # shows this minute of the year whatever the village's clock says
var wolves := false              # when the last fire is out
var trial: TrialView             # what an old place asks of us, or the way north
var blaze := 1.0                 # how high the great fire burns tonight

var _fire := ShaderMaterial.new()
var _dirty := true
var _nodes := {}                 # site id -> Node3D
var _walls: Array[MultiMeshInstance3D] = []      # palisades, ramparts, banks of earth, caltrops, split logs on a road, walls of stone and their corners
var _laid := 0                   # the plan of the town for which the ways were trodden
var _wheels: Array[Array] = []   # [water wheel or sails, site, whether ice stops it]
var _dragons := {}               # site id -> Dragon
var _smoke := MultiMeshInstance3D.new()
var _ship: MeshInstance3D
var _convoy: Array[MeshInstance3D] = []     # sleds of merchants, in winter
var _fleet: Array[MeshInstance3D] = []      # ships of raiders
var _parted := INF               # seconds since the raiders pushed off again
var _hearth: Node3D
var altar: MeshInstance3D       # the old sanctuary, while some of us are there
var _omens: OmenView
var _torches: Array[Node3D] = []
var _seen := {}                  # fighter id -> [shown position, stride]
var _loose: Array[Array] = []    # riderless horses: [position, direction, seconds]
var _perch := {}                 # fighter id -> where they stand up on a tower
var _rams := {}                  # fighter id -> Node3D, rams and engines
var _wings: Node3D               # somebody up there on wings
var _camp: Array[Node3D] = []    # tents of those who lie before the walls
var _pack: Array[Array] = []     # wolves: [position, face, way, stride, pace]


func _init(v: Village, laid: Scenery = null) -> void:
	village = v
	wood.shader = preload("res://shaders/wood.gdshader")
	_fire.shader = preload("res://shaders/flame.gdshader")
	scenery = laid
	if laid == null:
		scenery = Scenery.new(v.land)
		scenery.lay()
	ways = Ways.new(v)
	ways.changed.connect(func() -> void: scenery.wear(ways.worn()))
	add_child(ways)
	folk = Folk.new(v, ways)
	add_child(scenery)
	add_child(light)
	light.bank.position.z = v.land.river_z(0.0)
	light.bank.size.z = v.land.river_half(0.0) * 2.0 + 48.0
	add_child(crowd)
	ear = Ear.new(v.land, light)
	ear.fire = Village.FIRE
	add_child(ear)
	_hearth = _building("hearth", 0, Village.FIRE, 0.0)
	_burn(_hearth, Vector3(0, 0.12, 0), 1.35, 13.0, 3.4, true)
	for shape: Mesh in [Models.palisade(), Models.rampart(), Models.earthwall(), Models.caltrops(), Models.planks(), Models.stonewall(), Models.stonecorner()]:
		var node := MultiMeshInstance3D.new()
		node.multimesh = MultiMesh.new()
		node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		node.multimesh.mesh = shape
		node.material_override = wood
		_walls.append(node)
		add_child(node)
	_smoke.multimesh = MultiMesh.new()
	_smoke.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_smoke.multimesh.use_custom_data = true
	var puff := QuadMesh.new()
	_smoke.multimesh.mesh = puff
	_smoke.material_override = ShaderMaterial.new()
	_smoke.material_override.shader = preload("res://shaders/smoke.gdshader")
	_smoke.custom_aabb = WHOLE
	add_child(_smoke)
	_ship = _building("ship", 0, Vector2.ZERO, 0.0)
	_ship.visible = false
	for i in 4:
		var t := Node3D.new()
		add_child(t)
		_burn(t, Vector3.ZERO, 0.34, 9.0, 2.2, false)
		t.visible = false
		_torches.append(t)
	if v.trial:
		trial = TrekView.new(self) if v.trial is Trek else PeakView.new(self) if v.trial.kind == "torch" else WindView.new(self) if v.trial is Wind else TrialView.new(self)
		add_child(trial)
	elif v.quest != "":
		_uncover()
	elif v.realm and v.realm.field != v:
		_omens = OmenView.new(self)
		add_child(_omens)
	v.site_changed.connect(_on_change)
	v.site_gone.connect(_on_change)
	v.ways_changed.connect(_on_change)
	v.tree_felled.connect(_on_tree)
	v.tree_grew.connect(scenery.grow)
	v.battle.fell.connect(_on_fell)
	v.battle.loosed.connect(_on_loosed)
	v.battle.struck.connect(func(_by: Battle.Fighter, foe: Battle.Fighter, hit: bool) -> void: Sound.at(self, "hit" if hit else "clash", v.land.ground(foe.pos)))
	v.battle.fence_struck.connect(_on_fence_struck)
	v.battle.hurled.connect(_on_hurled)
	v.battle.crashed.connect(_on_crashed)


func _on_change(_what: Variant = null) -> void:
	_dirty = true


# --- building things up ------------------------------------------------------

func _building(type: String, variant: int, at: Vector2, turn: float, add := [], own := Vector2i.ZERO) -> MeshInstance3D:
	var m := stand(type, variant, wood, add, own)
	m.position = village.land.ground(at)
	m.rotation.y = turn
	add_child(m)
	return m


## The old sanctuary with its ring of stones, the lion at the foot of the hill, the slabs of the way up and the fire of those who came.
func _uncover() -> void:
	var foot := village.foot_of_hill()
	var out := (foot - village.land.hill).normalized()
	var aside := out.orthogonal()
	var turn := atan2(out.x, out.y)
	altar = _building("shoreshrine", 0, village.land.hill, turn)
	for f: Array in Models.marks("shoreshrine", "fire"):
		_burn(altar, f[0], f[1], f[2], f[3], false)
	for i in 2:
		_building("lion", i, foot - out * 3.5 + aside * (2.7 - 5.4 * i), turn)
	for i in int((foot.distance_to(village.land.hill) - 9.0) / 1.7):
		_building("slab", i % 3, foot - out * i * 1.7 + aside * 0.5 * sin(i * 2.1), turn + 0.25 * sin(i * 3.7))
	_burn(_building("hearth", 0, foot + out * 5.0 - aside * 4.5, turn), Vector3(0, 0.12, 0), 1.35, 13.0, 3.4, true)


## A building with everything that was built on to it. What is added stands on its own, so houses can still share their shapes.
static func stand(type: String, variant: int, material: Material, add := [], own := Vector2i.ZERO) -> MeshInstance3D:
	var look := Models.look(add, own)
	var m := _twins(Models.building(type, variant, false, look), Models.building(type, variant, true, look), material)
	for a: Dictionary in add:
		var shape := Models.annex(type, variant, look, a.id, a.at)
		if shape:
			var part := _twins(shape, Models.annex(type, variant, look, a.id, a.at, true), material)
			part.name = a.at
			m.add_child(part)
	return m


## Everything on this building that has the one colour gets the other.
static func _dye(node: MeshInstance3D, from: Color, to: Color) -> void:
	node.set_instance_shader_parameter("was", Vector4(from.r, from.g, from.b, 1.0))       # a Color would arrive changed
	node.set_instance_shader_parameter("paint", Vector4(to.r, to.g, to.b, 1.0))
	for part in node.get_children():
		if part is MeshInstance3D and part.material_override == node.material_override:
			_dye(part, from, to)


## A shape with a simpler twin that takes its place in the distance, if there is one.
static func _twins(near: Mesh, far: Mesh, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = near
	m.material_override = material
	m.visibility_range_end = FULL
	if far:
		var twin := MeshInstance3D.new()
		twin.name = "Twin"
		twin.mesh = far
		twin.material_override = material
		twin.visibility_range_begin = FULL - 1.0       # a little sooner: their middles are not quite the same, and nothing may vanish in between
		m.add_child(twin)
	return m


static func tell(building: MeshInstance3D, key: String, value: Variant) -> void:
	if building.get_meta(key, -1.0) == value:
		return
	building.set_meta(key, value)
	building.set_instance_shader_parameter(key, value)
	if building.has_node("Twin"):
		(building.get_node("Twin") as MeshInstance3D).set_instance_shader_parameter(key, value)


## Metres from the ground to the tip of the roof, for the mouse.
func height_of(s: Dictionary) -> float:
	return maxf((_nodes[s.id] as MeshInstance3D).mesh.get_aabb().end.y, 1.2) if _nodes.has(s.id) else 5.5


## Puts a flame and its light on something.
func _burn(on: Node3D, at: Vector3, size: float, reach: float, energy: float, shadow: bool) -> void:
	var f := MeshInstance3D.new()
	f.name = "Flame%d" % on.get_child_count()
	f.mesh = Models.flame()
	f.material_override = _fire
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.position = at
	f.scale = Vector3(size, size, size)
	on.add_child(f)
	_glow(on, at + Vector3(0, 0.9 * size, 0), reach, energy, shadow)


func _glow(on: Node3D, at: Vector3, reach: float, energy: float, shadow := false) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.56, 0.24)
	l.omni_range = reach
	l.omni_attenuation = 1.3
	l.light_energy = energy
	l.shadow_enabled = shadow
	l.distance_fade_enabled = true
	l.distance_fade_begin = 130.0
	l.distance_fade_length = 40.0
	l.position = at
	l.set_meta("energy", energy)
	on.add_child(l)


func _refresh() -> void:
	_dirty = false
	var alive := {}
	for s in village.sites:
		alive[s.id] = true
		var place := [s.cell, s.rot, s.get("add", []).map(func(a: Dictionary) -> String: return a.id + a.at), s.get("paint", -1)]
		if _nodes.has(s.id) and _nodes[s.id].get_meta("place") != place:      # it has moved, was painted, or something was built on
			_nodes[s.id].queue_free()
			_nodes.erase(s.id)
		if not _nodes.has(s.id):
			_nodes[s.id] = _raise(s)
			_nodes[s.id].set_meta("place", place)
	for id: int in _nodes.keys():
		if not alive.has(id):
			_nodes[id].queue_free()
			_nodes.erase(id)
	_wheels = _wheels.filter(func(w: Array) -> bool: return is_instance_valid(w[0]) and not w[0].is_queued_for_deletion() and not w[0].get_parent().is_queued_for_deletion())
	for id: int in _dragons.keys():
		if not is_instance_valid(_dragons[id]) or not alive.has(id):
			_dragons.erase(id)
	_set_fences()
	_set_smoke()
	scenery.tread(village)
	scenery.show_holes()
	if village.camp:
		return
	var plan := hash([village.sites.map(func(s: Dictionary) -> Array: return [s.id, Village.area(s), s.rot]), village.land.roads, village.land.fences.keys(), village.land.gates])
	if _laid != plan:
		_laid = plan
		ways.renew()


func _raise(s: Dictionary) -> MeshInstance3D:
	var m := Village.middle(s)
	var variant := Models.variant(s.type, s.id)
	var add: Array = s.get("add", [])
	var look := Models.look_of(s)
	var def: Dictionary = Data.buildings[s.type]
	var node := _building(s.type, variant, m, -s.rot * PI / 2 + _lean(s, def), add, s.get("size", Vector2i.ZERO))
	if def.get("shore", false):
		node.position.y = DECK
	else:
		scenery.reshape(Village.area(s))
		if def.has("crops"):
			_lay_down(node, s)
	for g: Array in Models.marks(s.type, "glow", variant, look):
		_glow(node, g[0], g[1], g[2])
		node.set_meta("lit", true)
	for f: Array in Models.marks(s.type, "fire", variant, look):
		_burn(node, f[0], f[1], f[2], f[3], false)
		node.set_meta("lit", true)
	for a: Dictionary in add:
		var beds := Models.annex_marks(s.type, variant, look, a.id, a.at, "bed")
		if not beds.is_empty():
			node.get_node(a.at).add_child(_plant_beds(beds, 0.0 if a.at == "back" else PI / 2))
	for w: Array in Models.marks(s.type, "wheel", variant, look):
		var wheel := _twins(Models.building("millwheel"), null, wood)
		wheel.position = w[0]
		node.add_child(wheel)
		_wheels.append([wheel, s, true])
	for w: Array in Models.marks(s.type, "sails", variant, look):
		var sails := _twins(Models.building("sails"), null, wood)
		sails.position = w[0]
		sails.visibility_range_end = 0.0
		node.add_child(sails)
		_wheels.append([sails, s, false])
	for b: Array in Models.marks(s.type, "beast", variant, look):
		_dragons[s.id] = Dragon.new(wood)
		_dragons[s.id].position = b[0]
		node.add_child(_dragons[s.id])
	if s.has("paint"):
		_dye(node, Models.paint(s.type, variant, look), Kit.PAINTS[s.paint])
	if s.has("stage") and s.built < 1.0:
		var poles := MeshInstance3D.new()
		poles.name = "Scaffold"
		poles.mesh = Models.scaffold(s.type)
		poles.material_override = wood
		node.add_child(poles)
	if def.has("crops") and not def.has("trees"):
		node.add_child(_sow(s, m, node))
	elif def.has("trees"):
		node.add_child(fruit_trees(scenery.plants, Vector2(Village.core(s).size if s.rot % 2 == 0 else Village.size_of(s.type, 0)) * Land.CELL * 0.5))
	return node


## Nobody measures out a village with a cord: houses and huts stand a few degrees askew. Walls, water and large works keep the line.
static func _lean(s: Dictionary, def: Dictionary) -> float:
	if def.has("joins") or def.has("shore") or def.has("stages") or def.has("crops") or not (def.has("homes") or def.has("work")):
		return 0.0
	return (hash(s.id * 7 + 3) % 1000 / 999.0 - 0.5) * 0.13


## A field is not levelled, it lies on the slope as it is.
func _lay_down(node: Node3D, s: Dictionary) -> void:
	var land := village.land
	var m := Village.middle(s)
	var half := Vector2(Village.core(s).size) * Land.CELL * 0.4
	var west := land.height(m.x - half.x, m.y)
	var east := land.height(m.x + half.x, m.y)
	var north := land.height(m.x, m.y - half.y)
	var south := land.height(m.x, m.y + half.y)
	var along := Vector3(half.x * 2.0, east - west, 0).normalized()
	var down := Vector3(0, south - north, half.y * 2.0).normalized()
	node.basis = Basis(along, down.cross(along), down).orthonormalized() * node.basis
	node.position.y = (west + east + north + south) * 0.25


## Small trees in rows, one of them where the ladder leans.
static func fruit_trees(material: Material, half := Vector2(5, 4)) -> MultiMeshInstance3D:
	var spots := Models.grove(half)
	var trees := MultiMeshInstance3D.new()
	trees.multimesh = MultiMesh.new()
	trees.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	trees.multimesh.mesh = Plants.tree(6, true)
	trees.multimesh.instance_count = spots.size()
	for i in spots.size():
		trees.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * (0.56 + 0.05 * sin(i * 5.0))), Vector3(spots[i].x, 0, spots[i].y)))
	trees.material_override = material
	trees.set_instance_shader_parameter("grown", 0.0)      # low enough not to step aside before the camera
	return trees


## What grows in the beds beside a house: every bed is a place, how long it is and the plant.
func _plant_beds(beds: Array, turn: float) -> MultiMeshInstance3D:
	const EVERY := 0.52
	var crop := MultiMeshInstance3D.new()
	crop.name = "Crop"
	crop.multimesh = MultiMesh.new()
	crop.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	crop.multimesh.mesh = Plants.small(beds[0][2])
	var n := int(beds[0][1] / EVERY)
	crop.multimesh.instance_count = beds.size() * n
	for i in beds.size() * n:
		var along := Vector3((i % n - (n - 1) * 0.5) * EVERY, 0, folk.rng.randf_range(-0.08, 0.08)).rotated(Vector3.UP, turn)
		crop.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, folk.rng.randf() * TAU).scaled(Vector3.ONE * folk.rng.randf_range(0.8, 1.05)), (beds[i / n][0] as Vector3) + along))
	crop.material_override = scenery.plants
	return crop


## Plants in rows over a whole field or garden. Which ones is decided once something is sown.
func _sow(s: Dictionary, m: Vector2, node: Node3D) -> MultiMeshInstance3D:
	var half := Vector2(Village.size_of(s.type, 0, s.get("size", Vector2i.ZERO))) - Vector2(0.7, 0.7)
	var wide := clampf(sqrt(half.x * half.y / 90.0), 1.0, 1.35)      # on a large field every plant stands for a few more
	var across := int(half.x * 2.0 / (0.53 * wide)) + 1
	var along := int(half.y * 2.0 / (0.54 * wide)) + 1
	var back := node.transform.affine_inverse()
	var crop := MultiMeshInstance3D.new()
	crop.name = "Crop"
	crop.multimesh = MultiMesh.new()
	crop.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	crop.multimesh.mesh = ArrayMesh.new()        # the plants come once something is sown
	crop.multimesh.instance_count = across * along
	for i in across * along:
		var p := Vector2(i / along * 0.53, i % along * 0.54) * wide - half + Vector2(folk.rng.randf_range(-0.14, 0.14), folk.rng.randf_range(-0.14, 0.14))
		var w := m + p.rotated(s.rot * PI / 2)
		crop.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, folk.rng.randf() * TAU).scaled(Vector3.ONE * folk.rng.randf_range(0.85, 1.1) * sqrt(wide)), back * Vector3(w.x, village.land.height(w.x, w.y), w.y)))
	crop.material_override = scenery.plants
	crop.visible = false
	return crop


## Stakes run between the middles of shared cell edges, so a staircase of cells still looks like a straight wall.
func _set_fences() -> void:
	var lists: Array[Array] = [[], [], [], [], [], [], []]
	var land := village.land
	for c in land.fences:
		if land.gates.has(c):
			continue
		var mid := Land.centre(c)
		var ends: Array[Vector2] = []
		var into: Array = []
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if land.fences.has(c + d):
				ends.append(mid + Vector2(d))
			elif Data.buildings.get(village.site_at(c + d).get("type", ""), {}).has("joins"):
				ends.append(mid + Vector2(d))
				into.append([mid + Vector2(d), _inside(village.site_at(c + d), mid + Vector2(d))])
		if ends.size() == 1 and into.is_empty():      # the end of a wall leans on the house that stands there
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var house := village.site_at(c + d)
				if ends.size() == 1 and house and not house.has("crop") and not Data.buildings[house.type].has("shore"):
					ends.append(mid + Vector2(d))
					into.append([mid + Vector2(d), _inside(house, mid + Vector2(d))])
		var parts: Array = []
		match ends.size():
			0: parts = [[mid + Vector2.LEFT, mid + Vector2.RIGHT]]
			1: parts = [[ends[0], mid * 2.0 - ends[0]]]
			2: parts = [ends]
			_: parts = ends.map(func(e: Vector2) -> Array: return [e, mid])
		parts.append_array(into)
		var kind: int = [2, 1, 5][land.ramparts[c]] if land.ramparts.has(c) else 0
		var hurt := 1.0 - land.fences[c] / float(Data.buildings[{0: "fence", 1: "rampart", 2: "earthwall", 5: "stonewall"}[kind]].blows)
		if kind == 5:       # thick walls leave a gap where they turn
			for e: Vector2 in ends if ends.size() == 2 and ends[0] + ends[1] != mid * 2.0 else ([mid] if ends.size() > 2 else []):
				lists[6].append(Transform3D(Basis.IDENTITY, land.ground(e) - Vector3(0, hurt * 1.6, 0)))
		for p: Array in parts:
			var a: Vector2 = p[0]
			var b: Vector2 = p[1]
			var m := (a + b) * 0.5
			if (b - a).orthogonal().dot(m - Village.FIRE) > 0.0:      # the smooth side looks at the enemy
				var swap := a
				a = b
				b = swap
			var along := (b - a).normalized()
			var ha := land.height(a.x, a.y)
			var hb := land.height(b.x, b.y)
			var long := a.distance_to(b)
			var right := Vector3(along.x, (hb - ha) / long, along.y) * long * 0.5
			var up := (Vector3.UP + Vector3(-along.y, 0, along.x) * hurt * ([0.45, 0.12, 0.12, 0, 0, 0.05][kind] as float) * (1.0 if hash(c) % 2 else -1.0)).normalized()
			lists[kind].append(Transform3D(Basis(right, up, Vector3(-along.y, 0, along.x)), Vector3(m.x, (ha + hb) * 0.5 - hurt * ([0.0, 0.5, 0.5, 0, 0, 1.6][kind] as float), m.y)))
	for c in land.traps:
		lists[3].append(Transform3D(Basis(Vector3.UP, hash(c) % 4 * PI / 2), land.ground(Land.centre(c))))
	for c in land.roads:
		if land.roads[c] < 2:
			continue
		var mid := Land.centre(c)
		var ends := Ways.links(land.roads, c, true)
		match ends.size():
			0: lists[4].append(_boards(mid + Vector2.LEFT, mid + Vector2.RIGHT))
			1: lists[4].append(_boards(mid + Vector2(ends[0]), mid - Vector2(ends[0])))
			2: lists[4].append(_boards(mid + Vector2(ends[0]), mid + Vector2(ends[1])))
			_:
				for i in ends.size():      # where roads meet one of them lies on top
					lists[4].append(_boards(mid, mid + Vector2(ends[i])).translated(Vector3(0, 0.012 * i, 0)))
	for i in _walls.size():
		var mm := _walls[i].multimesh
		mm.instance_count = lists[i].size()
		for j in lists[i].size():
			mm.set_instance_transform(j, lists[i][j])


## A piece of plank road from a to b. It lies on the ground as it is, and runs over a brook as a small bridge.
func _boards(a: Vector2, b: Vector2) -> Transform3D:
	var height := func(p: Vector2) -> float: return maxf(village.land.height(p.x, p.y), DECK - Folk.PLANKS)
	var along := (b - a) * 0.5
	var side := along.orthogonal().normalized() * -1.0
	var m := (a + b) * 0.5
	var x := Vector3(along.x, (height.call(b) - height.call(a)) * 0.5, along.y)
	var z := Vector3(side.x, (height.call(m + side) - height.call(m - side)) * 0.5, side.y)
	return Transform3D(Basis(x, z.cross(x).normalized(), z), Vector3(m.x, (height.call(a) + height.call(b)) * 0.5, m.y))


## Where a wall that comes to the edge of a plot meets the building itself.
static func _inside(s: Dictionary, edge: Vector2) -> Vector2:
	var half := Vector2(Village.area(s).size) * Land.CELL * 0.5
	var m := Land.CORNER + Vector2(Village.area(s).position) * Land.CELL + half
	var least := minf(half.x, half.y)
	var spine := m + (edge - m).clamp(Vector2(least, least) - half, half - Vector2(least, least))      # a long house has a long middle
	return spine + (edge - spine).limit_length(least * 0.6)


func _set_smoke() -> void:
	const PUFFS := 9
	var spots: Array = [[village.land.ground(Village.FIRE) + Vector3(0, 1.5, 0), 0.55]] if village.hearth > 0.0 else []
	for s in village.sites:
		if s.built >= 1.0 and s.get("fire", float(s.staffed)) > 0.0:
			for m: Array in Models.marks(s.type, "smoke", Models.variant(s.type, s.id), Models.look_of(s)):
				spots.append([_nodes[s.id].transform * (m[0] as Vector3), m[1]])
	var mm := _smoke.multimesh
	mm.instance_count = spots.size() * PUFFS
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i / PUFFS][0]))
		mm.set_instance_custom_data(i, Color(float(i % PUFFS) / PUFFS + (i / PUFFS) * 0.137, 7.0, 1.9, spots[i / PUFFS][1]))


# --- every frame -------------------------------------------------------------

## dt is real time, live is how much time passed in the village.
func show_frame(dt: float, live: float) -> void:
	if _dirty:
		_refresh()
	light.after_winter = village.year() > 0
	light.show_minute(show_at if show_at >= 0.0 else village.clock() / 60.0)
	var lamps: float = light.lamps
	var flicker := 0.88 + 0.12 * sin(Time.get_ticks_msec() * 0.011) * sin(Time.get_ticks_msec() * 0.0067)
	_tend(_hearth, village.hearth * minf(blaze, 1.0), flicker * maxf(blaze, 1.0), 1.0)
	for part in _hearth.get_children():
		if part.name.begins_with("Flame"):
			part.scale = Vector3.ONE * 1.35 * maxf(blaze, 1.0)
	ear.burning = village.hearth
	if altar:
		tell(altar, "hearth", float(village.done.has("offered")))
		_tend(altar, float(village.done.has("offered")), flicker, 1.0)
	for s in village.sites:
		var node: MeshInstance3D = _nodes[s.id]
		var stands: float = s.built
		for a: Dictionary in s.get("add", []):
			var part := node.get_node_or_null(a.at as String)
			if part:
				tell(part, "built", minf(a.built, s.built))
				if s.has("fire"):
					tell(part, "hearth", s.fire)
				if part.has_node("Crop"):
					_show_bed(part.get_node("Crop"), a.built)
			else:                # a loft: the roof comes off, and the house grows on from there
				stands = minf(stands, lerpf(0.35, 1.0, a.built))
		tell(node, "built", stands)
		if s.has("stage") and node.has_node("Scaffold"):
			(node.get_node("Scaffold") as MeshInstance3D).set_instance_shader_parameter("built", Models.scaffolding(s.built))
			if s.built >= 1.0:
				node.get_node("Scaffold").free()
		if s.has("fire"):
			tell(node, "hearth", s.fire)
			_tend(node, s.fire, flicker, lamps)
		elif s.has("crop"):
			if s.type != "orchard":
				_show_crop(s, node.get_node("Crop"))
		elif node.has_meta("lit"):
			if s.type in ["tower", "bastion", "stonetower"]:
				_tend(node, 1.0 if s.built >= 1.0 and village.under_arms() and village.done.has("alarm") else 0.0, flicker, 1.0)
			else:
				var works: bool = Data.buildings[s.type].get("work", false)
				var busy := 0.0 if s.built < 1.0 or wolves else (1.0 if not works or s.staffed and s.note == "" else 0.12)
				tell(node, "hearth", busy)
				_tend(node, busy, flicker, 0.35 + 0.65 * lamps if works else lamps)
	for w in _wheels:
		var turns: bool = w[1].built >= 1.0 and w[1].staffed and not (w[2] and village.land.frozen)
		w[0].visible = w[1].built >= 0.9
		if turns:
			w[0].rotation.z += live * 0.55
	for id: int in _dragons:
		_dragons[id].visible = village.site(id).built >= 1.0
		_dragons[id].live(live, 0.25 if village.clock() > 0.0 and light.stars < 0.35 else 0.0)
	_sail(live)
	_sail_raiders(live)
	_pitch_camp()
	crowd.cold = light.snow > 0.3
	crowd.begin(live)
	if wolves:
		_run_wolves(dt)
	else:
		folk.move(live, light.stars > 0.35)
		folk.draw(crowd, village.land)
		for b in folk.blows:
			Sound.at(self, b[0], b[1])
		_draw_fighters(dt, live)
		_soar()
	if trial:
		trial.show_frame(live)
	if _omens:
		_omens.show_frame(live)
	crowd.finish()


func _tend(node: Node3D, fire: float, flicker: float, share: float) -> void:
	for part in node.get_children():
		if part is OmniLight3D:
			part.light_energy = part.get_meta("energy") * fire * flicker * share
			part.visible = part.light_energy > 0.03
		elif part.name.begins_with("Flame"):
			part.visible = fire > 0.02
			part.set_instance_shader_parameter("hearth", fire)


## What stands in the beds beside a house: a little more every week, cut in autumn.
func _show_bed(crop: MultiMeshInstance3D, built: float) -> void:
	crop.visible = built >= 1.0 and village.season() < Village.AUTUMN
	crop.set_instance_shader_parameter("grown", clampf(village.clock() / Village.season_start(Village.AUTUMN), 0.1, 1.0))


func _show_crop(s: Dictionary, crop: MultiMeshInstance3D) -> void:
	var stands: bool = s.sown >= 0.0
	crop.visible = stands
	if stands:
		if crop.get_meta("kind", "") != s.crop:
			crop.set_meta("kind", s.crop)
			crop.multimesh.mesh = Plants.small(s.crop)
		crop.set_instance_shader_parameter("grown", s.ripe)
		var cut: float = s.work / village.bears(s, s.crop) if village.season() >= Village.AUTUMN else 0.0
		crop.multimesh.visible_instance_count = int(crop.multimesh.instance_count * (1.0 - cut))


## A sled behind its animals: a pair of elks or one mammoth.
func team(sled: Node3D, beast: String, at: Vector2, way: Vector2, metres: float, act: Crowd.Act, dress: int, size := 1.0) -> void:
	var land := village.land
	var big := beast == "mammoth"
	for s: float in [0.0] if big else [-0.85, 0.85]:
		crowd.add(beast, land.ground(at + way.orthogonal() * s), way, metres + dress * 1.7 + s, act, Crowd.Hand.COLLAR, dress, 0.0, size)
	sled.position = land.ground(at - way * (6.6 if big else 5.3)) + Vector3(0, 0.03, 0)
	sled.rotation.y = atan2(-way.x, -way.y)


## The merchant comes down the river from the east, lands if he can, and goes on west. Once it is frozen he comes on runners.
func _sail(_live: float) -> void:
	var t := village.trader_time()
	var sails := float(Data.rules.trader.sails_seconds)
	var stays := village.trader_stays() if village.done.has("docked") else 0.0
	var comes := t > 0.0 and t < sails * 2.0 + stays
	_ship.visible = comes and not village.land.frozen
	if comes and village.land.frozen:
		if _convoy.is_empty():
			for i in 3:
				_convoy.append(_building("supplysled", 0, Vector2.ZERO, 0.0))
		convoy(_convoy, ["elk", "elk", "elk"], village.on_ice(), t, sails, stays)
	for s in _convoy:
		s.visible = comes and village.land.frozen
	if not _ship.visible:
		return
	var land := village.land
	var stop := Vector2(6.0, land.river_z(6.0))
	var dock := village.dock()
	if dock:
		stop = Village.middle(dock) + Vector2(0.0, -Village.size_of(dock.type, 0).y * Land.CELL * 0.5 - 3.6).rotated(dock.rot * PI / 2)
	var x := stop.x
	var near := 1.0
	if t < sails:
		var k := 1.0 - t / sails
		x += (Land.HALF + 20.0 - stop.x) * k * (2.0 * k if k < 0.5 else 1.0)
		near = smoothstep(0.35, 0.0, k)
	elif t > sails + stays:
		var k := (t - sails - stays) / sails
		x -= (Land.HALF + 20.0 + stop.x) * k * k
		near = smoothstep(0.35, 0.0, k)
	var p := Vector2(x, lerpf(land.river_z(x) - 2.0, stop.y, near))
	var ahead := Vector2(-1.0, land.river_z(x - 1.0) - land.river_z(x)).normalized()
	_ship.position = Vector3(p.x, Land.WATER_Y + 0.16 + 0.05 * sin(Time.get_ticks_msec() * 0.0013), p.y)
	_ship.rotation = Vector3(0.012 * sin(Time.get_ticks_msec() * 0.0011), atan2(-ahead.x, -ahead.y), 0.02 * sin(Time.get_ticks_msec() * 0.0009))


## Sleds from elsewhere drive up over the ice, stop at a place and go on west. t: seconds since they came into sight.
func convoy(sleds: Array[MeshInstance3D], beasts: Array, stop: Vector2, t: float, drives: float, stays: float) -> void:
	var land := village.land
	var k := clampf(t / drives, 0.0, 1.0)
	for i in sleds.size():
		var on := clampf((t - drives - stays - i * 1.5) / drives, 0.0, 1.0)
		var way := (Land.HALF + 20.0) * (1.0 - k * (2.0 - k)) - (Land.HALF + 40.0) * on * on      # metres left, and then metres gone
		var x := stop.x + 13.0 * i + way
		var at := Vector2(x, land.river_z(x) + (stop.y - land.river_z(stop.x)) * smoothstep(60.0, 0.0, absf(way)))
		var ahead := Vector2(-1.0, land.river_z(x - 1.0) - land.river_z(x)).normalized()
		var moves := k < 0.98 or on > 0.0
		var act := Crowd.Act.WALK if moves else Crowd.Act.STAND
		team(sleds[i], beasts[i], at, ahead, -way, act, i, 1.0 - 0.07 * i if beasts[i] == "mammoth" else 0.76)
		crowd.add("stranger", land.ground(at + (Vector2(0.6, 2.1) if moves else Vector2(1.0, 3.8))), ahead if moves else Vector2(0.1, 1.0), -way + i,
			act if moves or i != 1 else Crowd.Act.TALK, Crowd.Hand.NOTHING, 2 + i * 2)


## Raiders from the sea row up to the bank, leave their ships there and push off when all is over.
func _sail_raiders(live: float) -> void:
	var battle := village.battle
	if battle.raiding() and village.raid.get("way", "") == "ship":
		_parted = 0.0
	elif _parted < Battle.SAIL_SECONDS + 4.0:
		_parted += live
	var out := _parted < Battle.SAIL_SECONDS + 4.0
	if out and _fleet.is_empty():
		for i in clampi(ceili(village.raid.get("band", {}).get("raider", 10) / 10.0), 1, 4):
			_fleet.append(_building("ship", 1, Vector2.ZERO, 0.0))
	for i in _fleet.size():
		_fleet[i].visible = out
		if not out:
			continue
		var side := float(village.raid_from)
		var k := 1.0 - battle.clock / Battle.SAIL_SECONDS if battle.phase == "sail" else clampf(_parted / Battle.SAIL_SECONDS, 0.0, 1.0)
		k = clampf(k + i * 0.05 * minf(k * 8.0, 1.0), 0.0, 1.0)
		var x := side * (62.0 + 8.5 * (i - _fleet.size() * 0.5) + (Land.HALF - 30.0) * k * lerpf(k, 1.0, 0.5))
		var land := village.land
		var p := Vector2(x, land.river_z(x) + (land.river_half(x) - 4.5) * smoothstep(0.30, 0.0, k))
		var ahead := Vector2(-side if battle.raiding() else side, 0.0).rotated(side * 0.5 * smoothstep(0.2, 0.0, k))
		_fleet[i].position = Vector3(p.x, Land.WATER_Y + 0.14 + 0.05 * sin(Time.get_ticks_msec() * 0.0013 + i), p.y)
		_fleet[i].rotation = Vector3(0.012 * sin(Time.get_ticks_msec() * 0.0011 + i), atan2(-ahead.x, -ahead.y), 0.02 * sin(Time.get_ticks_msec() * 0.0009 + i * 2.0))
	if not out and not _fleet.is_empty():
		for s in _fleet:
			s.queue_free()
		_fleet.clear()


# --- the fight ---------------------------------------------------------------

func shown(f: Battle.Fighter) -> Vector2:
	return _seen[f.id][0] if _seen.has(f.id) else f.pos


## Who is drawn for a fighter, on foot and in the saddle, and what they carry.
const LOOK := {
	"spear": ["warrior", "", Crowd.Hand.PIKE], "shield": ["warrior", "", Crowd.Hand.SPEAR], "guard": ["guard", "", Crowd.Hand.SWORD], "bow": ["man", "", Crowd.Hand.BOW], "archer": ["man", "", Crowd.Hand.BOW],
	"horseman": ["warrior", "horseman", Crowd.Hand.NOTHING], "rider": ["stranger", "rider", Crowd.Hand.NOTHING], "bowrider": ["stranger", "rider", Crowd.Hand.BOW], "raider": ["raider", "", Crowd.Hand.SWORD],
	"mailed": ["mailed", "", Crowd.Hand.SWORD], "lancer": ["lancer", "lancer", Crowd.Hand.NOTHING], "horsebow": ["warrior", "horseman", Crowd.Hand.BOW], "axeman": ["guard", "", Crowd.Hand.BATTLE_AXE], "ram": ["man", "", Crowd.Hand.NOTHING],
	"cataphract": ["cataphract", "cataphract", Crowd.Hand.NOTHING], "orderknight": ["orderknight", "orderknight", Crowd.Hand.NOTHING], "volgarider": ["volgarider", "volgarider", Crowd.Hand.BOW], "wolf": ["wolfman", "", Crowd.Hand.AXE], "manyguard": ["manyguard", "", Crowd.Hand.SPEAR],
	"crossbow": ["warrior", "", Crowd.Hand.CROSSBOW], "fireman": ["mailed", "", Crowd.Hand.SIPHON], "engine": ["man", "", Crowd.Hand.NOTHING], "cuman": ["cuman", "cuman", Crowd.Hand.BOW], "cumanlancer": ["cuman", "cuman", Crowd.Hand.NOTHING], "order": ["order", "order", Crowd.Hand.NOTHING],
	"crossfoe": ["footman", "", Crowd.Hand.CROSSBOW], "foeengine": ["footman", "", Crowd.Hand.NOTHING],
	"knight": ["knight", "knight", Crowd.Hand.NOTHING], "footman": ["footman", "", Crowd.Hand.SPEAR], "foeram": ["footman", "", Crowd.Hand.NOTHING], "tribesman": ["tribesman", "", Crowd.Hand.SPEAR], "watcher": ["tribesman", "", Crowd.Hand.BOW]}


## Every place for archers on a building and on what was built on to it, in the world.
func _tops(s: Dictionary) -> Array[Vector3]:
	var variant := Models.variant(s.type, s.id)
	var add: Array = s.get("add", [])
	var look := Models.look_of(s)
	var spots := Models.marks(s.type, "top", variant, look)
	for a: Dictionary in add:
		if a.built >= 1.0:
			spots = spots + Models.annex_marks(s.type, variant, look, a.id, a.at, "top")
	var out: Array[Vector3] = []
	out.assign(spots.map(func(m: Array) -> Vector3: return _nodes[s.id].transform * (m[0] as Vector3)))
	return out


## A ram rolls with those who push it under its roof.
func _show_ram(f: Battle.Fighter, at: Vector3, stride: float, blow: float) -> void:
	if not _rams.has(f.id):
		_rams[f.id] = stand("ram", 0, wood)
		add_child(_rams[f.id])
	var ram: Node3D = _rams[f.id]
	var back := f.face * (0.7 * maxf(sin(blow * TAU), 0.0) - 2.4)      # its head is where the fighter is
	ram.position = at + Vector3(back.x, 0, back.y)
	ram.rotation.y = atan2(-f.face.x, -f.face.y)
	var side := f.face.orthogonal()
	for i in 4:
		var p := f.pos + side * (0.55 if i % 2 else -0.55) + f.face * (0.9 if i < 2 else -0.9) + back
		crowd.add(LOOK[f.kind][0], village.land.ground(p), f.face, stride, Crowd.Act.WALK if f.speed > 0.2 else Crowd.Act.KNEAD, Crowd.Hand.NOTHING, f.id * 5 + i)


## An engine and its crew: the arm flies up, and it takes a while to draw it down again.
func _show_engine(f: Battle.Fighter, at: Vector3, stride: float, live: float) -> void:
	if not _rams.has(f.id):
		var frame := stand("engineframe", 0, wood)
		var arm := stand("enginearm", 0, wood)
		arm.name = "Arm"
		arm.position = StonePlans.PIVOT
		var box := stand("enginebox", 0, wood)
		box.name = "Box"
		box.position = Vector3(0, 0, 1.3)
		arm.add_child(box)
		frame.add_child(arm)
		add_child(frame)
		_rams[f.id] = frame
	var engine: Node3D = _rams[f.id]
	engine.position = at
	engine.rotation.y = atan2(f.face.x, f.face.y)
	var since: float = engine.get_meta("since", 99.0) + live
	if f.cool > float(engine.get_meta("cool", f.cool)) + 0.1:
		since = 0.0
	engine.set_meta("since", since)
	engine.set_meta("cool", f.cool)
	var up := smoothstep(0.0, 0.40, since) * smoothstep(float(f.unit.seconds) * 0.85, 1.6, since)
	var arm: Node3D = engine.get_node("Arm")
	arm.rotation.x = lerpf(StonePlans.DRAWN, StonePlans.THROWN, up)
	(arm.get_node("Box") as Node3D).rotation.x = -arm.rotation.x
	var side := f.face.orthogonal()
	for i in 4:
		var p := f.pos + side * (1.7 if i % 2 else -1.7) + f.face * (0.9 if i < 2 else -1.6)
		crowd.add(LOOK[f.kind][0], village.land.ground(p), f.face if f.speed > 0.2 else (f.pos - p).normalized(), stride, Crowd.Act.WALK if f.speed > 0.2 else (Crowd.Act.KNEAD if since > 1.6 and since < float(f.unit.seconds) * 0.85 else Crowd.Act.STAND), Crowd.Hand.NOTHING, f.id * 5 + i)


## From the leap of the wind tower in a wide round over town and field, and down again on the meadow behind it.
func _soar() -> void:
	if village.flight <= 0.0:
		if _wings:
			_wings.queue_free()
			_wings = null
		return
	var towers := village.sites.filter(func(s: Dictionary) -> bool: return s.type == "windtower" and _nodes.has(s.id))
	if towers.is_empty():
		return
	var tower: Node3D = _nodes[towers[0].id]
	var leap: Vector3 = tower.transform * (Models.marks("windtower", "leap")[0][0] as Vector3)
	if _wings == null:
		_wings = stand("glider", 0, wood)
		add_child(_wings)
	var all := float(Data.crown.flight.seconds)
	var place := func(t: float) -> Vector3:       # t runs from 0 to 1
		var ahead := Vector3(tower.basis.z.x, 0, tower.basis.z.z).normalized()
		var aside := ahead.cross(Vector3.UP)
		var turn := TAU * 1.5 * t
		var wide := 95.0 * smoothstep(0.0, 0.35, t) * smoothstep(1.06, 0.55, t) + 16.0 * t
		var p := leap + ahead * (sin(turn) * wide + 26.0 * smoothstep(0.0, 0.08, t)) + aside * (1.0 - cos(turn)) * wide * 0.8
		var ground := village.land.height(p.x, p.z)
		p.y = maxf(lerpf(leap.y + 24.0 * sin(PI * minf(t * 1.25, 1.0)), ground + 2.1, smoothstep(0.72, 1.0, t)), ground + 2.1)
		return p
	var t := 1.0 - village.flight / all
	var here: Vector3 = place.call(t)
	var way: Vector3 = place.call(minf(t + 0.004, 1.003)) - here
	var later: Vector3 = place.call(minf(t + 0.012, 1.011)) - place.call(minf(t + 0.008, 1.007))
	if way.length() < 0.01:
		return
	_wings.position = here
	_wings.basis = Basis.looking_at(way.normalized(), Vector3.UP, true) * Basis(Vector3.FORWARD, clampf(Vector2(way.x, way.z).angle_to(Vector2(later.x, later.z)) * 9.0, -0.7, 0.7))
	crowd.add("man", here - Vector3(0, 2.02, 0), Vector2(way.x, way.z).normalized(), 0.0, Crowd.Act.CHEER, Crowd.Hand.NOTHING, 3)


## Those who mean to stay put up their tents.
func _pitch_camp() -> void:
	var battle := village.battle
	var lies := battle.phase in ["camp", "hold"] or not _camp.is_empty() and battle.phase != ""
	if lies and _camp.is_empty():
		var men := battle.men() if battle.phase == "hold" else battle.foes()       # at a fort of others it is us
		var mid: Vector2 = men.reduce(func(sum: Vector2, f: Battle.Fighter) -> Vector2: return sum + f.pos, Vector2.ZERO) / maxf(men.size(), 1.0)
		var out := (mid - Village.FIRE).normalized()
		for i in 7:
			var p := mid + out * (15.0 + i / 4 * 7.0) + out.orthogonal() * ((i % 4) - 1.5 + 0.5 * (i / 4)) * 8.0
			var tent := _building("wartent", i % 2, p, atan2(-out.x, -out.y) + sin(i * 3.1) * 0.35)
			_camp.append(tent)
			if i in [1, 5]:
				var fire := _building("hearth", 0, p - out * 5.0, 0.0)
				_burn(fire, Vector3(0, 0.12, 0), 0.8, 10.0, 2.2, false)
				_camp.append(fire)
	elif not lies and not _camp.is_empty():
		for n in _camp:
			n.queue_free()
		_camp.clear()


func _draw_fighters(dt: float, live: float) -> void:
	var land := village.land
	var torch := 0
	var tops := {}           # site id -> places for archers, how many are taken
	for f in village.battle.fighters:
		var seen: Array = _seen.get_or_add(f.id, [f.pos, f.id * 0.37])
		var was: Vector2 = seen[0]
		seen[0] = was.lerp(f.pos, 1.0 - exp(-dt * 11.0)) if was.distance_to(f.pos) < 8.0 else f.pos
		seen[1] += was.distance_to(seen[0])
		var at := land.ground(seen[0])
		var look: Array = LOOK[f.kind]
		var blow := 1.0 - f.cool / float(f.unit.seconds) if f.foe else 0.0
		if not f.up():
			if f.down > FADE:
				continue
			if _rams.has(f.id):          # it breaks down where it stands
				(_rams[f.id] as Node3D).rotation.z = 0.16 * smoothstep(0.0, 0.6, f.down)
				(_rams[f.id] as Node3D).position.y = at.y - 0.35 * smoothstep(0.0, 0.6, f.down)
				continue
			# some only limp off
			if f.id % 3 == 0:
				var way := ((village.battle.gate if f.theirs else Village.FIRE) - f.pos).normalized()
				var p: Vector2 = f.pos + way * maxf(f.down - 1.2, 0.0) * 0.9
				crowd.add(look[0], land.ground(p), way, f.down * 0.9, Crowd.Act.KNEEL if f.down < 1.2 else Crowd.Act.WALK, 0, f.id * 5)
			else:
				at.y -= smoothstep(0.6, 1.0, f.down / FADE) * 0.6      # the ground takes them
				crowd.add(look[0], at, f.face, 0.0, Crowd.Act.FALLEN, 0, f.id * 5, f.down / 9.0)
			continue
		var shoots: bool = f.unit.has("shoots") and (not f.theirs or f.arrows > 0)
		if f.unit.has("hack"):
			_show_ram(f, at, seen[1], blow if f.foe or f.speed < 0.2 else 0.0)
		elif f.unit.has("breaks"):
			_show_engine(f, at, seen[1], live)
		elif f.post >= 0:
			if _nodes.has(f.post):
				if not tops.has(f.post):
					tops[f.post] = [_tops(village.site(f.post)), 0]
				var spots: Array[Vector3] = tops[f.post][0]
				var n: int = tops[f.post][1]
				if not spots.is_empty():
					at = spots[n % spots.size()]
					n /= spots.size()
					if n > 0 or spots.size() == 1:       # more than one to a place: side by side
						at += Vector3(n % 2 * 1.2 - 0.6, 0, n / 2 % 2 * 1.2 - 0.6)
					tops[f.post][1] += 1
			_perch[f.id] = at
			crowd.add(look[0], at, f.face, 0.0, Crowd.Act.SHOOT if f.foe else Crowd.Act.STAND, look[2], f.id * 5, blow)
		elif look[1] != "":
			var act := Crowd.Act.STAND
			if shoots and f.foe and blow < 0.6:
				act = Crowd.Act.SHOOT
			elif f.speed > 4.2:
				act = Crowd.Act.RUN
			elif f.speed > 0.2:
				act = Crowd.Act.WALK
			elif f.foe or blow > 0.0:
				act = Crowd.Act.STRIKE
			crowd.add(look[1], at, f.face, seen[1], act, look[2], f.id if f.theirs else f.id * 5, blow)
			if f.theirs and light.stars > 0.3 and f.id % 3 == 0 and torch < _torches.size():
				var side := f.face.orthogonal()
				_torches[torch].position = at + Vector3(side.x * 0.45 + f.face.x * 0.35, 2.05, side.y * 0.45 + f.face.y * 0.35)
				_torches[torch].visible = true
				torch += 1
		else:
			var act := Crowd.Act.STAND
			if f.speed > 0.3:
				act = Crowd.Act.RUN if f.order in [Battle.Order.FLEE, Battle.Order.RETREAT] or f.speed > 3.0 else Crowd.Act.WALK
			elif f.foe:
				act = Crowd.Act.SHOOT if shoots else Crowd.Act.STRIKE
			elif f.order == Battle.Order.HOLD and not shoots and f.kind != "guard":
				act = Crowd.Act.BRACE
			crowd.add(look[0], at, f.face, seen[1], act, look[2], f.id * 5, blow)
	for i in range(torch, _torches.size()):
		_torches[i].visible = false
	var fast := village.battle.fighters.filter(func(f: Battle.Fighter) -> bool: return f.unit.has("mounted") and f.up() and f.speed > 1.0)
	ear.galloping = minf(fast.size() / 6.0, 1.0) if live > 0.0 else 0.0
	if not fast.is_empty():
		ear.riders = fast.reduce(func(sum: Vector2, f: Battle.Fighter) -> Vector2: return sum + f.pos, Vector2.ZERO) / fast.size()
	for h in _loose:
		h[2] += live
		h[0] += h[1] * 7.5 * live
		crowd.add("rider", land.ground(h[0]), h[1], h[2] * 7.5, Crowd.Act.RUN, Crowd.Hand.NO_RIDER, h[3])
	_loose = _loose.filter(func(h: Array) -> bool: return h[2] < 14.0)
	for id: int in _rams.keys():
		if not village.battle.fighters.any(func(f: Battle.Fighter) -> bool: return f.id == id and f.down < FADE):
			_rams[id].queue_free()
			_rams.erase(id)
	if village.battle.fighters.is_empty():
		_seen.clear()
		_perch.clear()


func _on_fell(f: Battle.Fighter) -> void:
	if f.unit.has("mounted"):
		_loose.append([f.pos, (village.battle.gate - f.pos).normalized(), 0.0, f.id])


## A stone goes up in a high arc.
func _on_hurled(from: Vector2, to: Vector2, seconds: float) -> void:
	var a := village.land.ground(from) + Vector3(0, 6.5, 0)
	var b := village.land.ground(to) + Vector3(0, 1.0, 0)
	Sound.at(self, "creak", a)
	var stone := MeshInstance3D.new()
	stone.mesh = Models.building("shot")
	stone.material_override = wood
	add_child(stone)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		stone.position = a.lerp(b, t) + Vector3(0, sin(t * PI) * a.distance_to(b) * 0.20, 0)
		stone.rotation = Vector3(t * 7.0, t * 3.0, 0), 0.0, 1.0, seconds)
	tw.tween_callback(stone.queue_free)


## Splinters and earth fly where it comes down.
func _on_crashed(at: Vector2) -> void:
	var middle := village.land.ground(at)
	Sound.at(self, "crash", middle)
	for i in 9:
		var bit := MeshInstance3D.new()
		bit.mesh = Models.building("shot")
		bit.material_override = wood
		bit.scale = Vector3.ONE * randf_range(0.15, 0.5)
		add_child(bit)
		var out := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 5.0
		var high := randf_range(1.5, 4.5)
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void: bit.position = middle + out * t + Vector3(0, 0.6 + 4.0 * high * t * (1.0 - t) - 0.5 * t, 0), 0.0, 1.0, randf_range(0.7, 1.1))
		tw.tween_interval(2.0)
		tw.tween_callback(bit.queue_free)


## A tongue of fire leaps from the pipe to whoever stands before it.
func _spout(from: Vector3, to: Vector3) -> void:
	Sound.at(self, "blaze", from)
	for i in 7:
		var flame := MeshInstance3D.new()
		flame.mesh = Models.flame()
		flame.material_override = _fire
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.position = from.lerp(to, (i + 0.5) / 7.0) + Vector3(0, 0.4 * sin(i * 0.5), 0)
		flame.scale = Vector3.ONE * 0.01
		add_child(flame)
		flame.set_instance_shader_parameter("hearth", 1.0)
		var tw := create_tween()
		tw.tween_interval(i * 0.05)
		tw.tween_property(flame, "scale", Vector3.ONE * (0.25 + 0.10 * i), 0.15)
		tw.tween_interval(0.5 + (0.8 if i == 6 else 0.0))
		tw.tween_property(flame, "scale", Vector3.ONE * 0.01, 0.35)
		tw.tween_callback(flame.queue_free)


func _on_loosed(by: Battle.Fighter, foe: Battle.Fighter, hit: bool) -> void:
	var from: Vector3 = _perch.get(by.id, village.land.ground(by.pos)) + Vector3(0, 1.3 if by.post >= 0 else (2.3 if by.unit.has("mounted") else 1.45), 0)
	var aim := village.land.ground(foe.pos + foe.face * foe.speed * 0.6) + Vector3(0, 1.5 if hit else 0.1, 0)
	if by.unit.has("burns"):
		_spout(from - Vector3(0, 0.35, 0), aim)
		return
	Sound.at(self, "arrow", from)
	if not hit:
		aim += Vector3(randf_range(-2.0, 2.0), 0, randf_range(-2.0, 2.0))
	var arrow := MeshInstance3D.new()
	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.05, 0.05, 1.0)
	arrow.mesh = shaft
	arrow.material_override = StandardMaterial3D.new()
	arrow.material_override.albedo_color = Color(0.85, 0.75, 0.55)
	add_child(arrow)
	var time := from.distance_to(aim) / 42.0
	var fly := func(t: float) -> void:
		var arc := Vector3(0, sin(t * PI) * from.distance_to(aim) * 0.07, 0)
		var next := from.lerp(aim, minf(t + 0.02, 1.02)) + Vector3(0, sin(minf(t + 0.02, 1.02) * PI) * from.distance_to(aim) * 0.07, 0)
		arrow.position = from.lerp(aim, t) + arc
		if not arrow.position.is_equal_approx(next):
			arrow.look_at(next)
	var tw := create_tween()
	tw.tween_method(fly, 0.0, 1.0, time)
	tw.tween_interval(0.05 if hit else 4.0)
	tw.tween_callback(arrow.queue_free)


func _on_fence_struck(c: Vector2i, broken: bool) -> void:
	var p := Land.centre(c)
	Sound.at(self, "crash" if broken else "chop", village.land.ground(p))
	if broken or village.land.fences[c] % 5 == 0:
		_set_fences()


## The tree tips over away from the hut, lies for a while and is hauled off.
func _on_tree(c: Vector2i) -> void:
	var t := scenery.fell(c)
	if t.is_empty():
		return
	var m := MeshInstance3D.new()
	var shape := scenery.felled_shape(t.look)
	m.mesh = shape[0]
	m.material_override = shape[1]
	var pivot := Node3D.new()
	pivot.position = t.where.origin
	m.transform = Transform3D(t.where.basis, Vector3.ZERO)
	pivot.add_child(m)
	add_child(pivot)
	var axis := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var tw := create_tween()
	tw.tween_method(func(a: float) -> void: pivot.basis = Basis(axis, a), 0.0, 1.48, 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Sound.at(self, "creak", pivot.position)
	tw.tween_callback(func() -> void: Sound.at(self, "crash", pivot.position))
	tw.tween_interval(3.0)
	tw.tween_property(pivot, "position:y", pivot.position.y - 3.0, 2.5)
	tw.tween_callback(pivot.queue_free)


## They come out of the forest and trot through the lanes from house to house, in ones and twos.
func _run_wolves(dt: float) -> void:
	var land := village.land
	while _pack.size() < 9:
		var i := _pack.size()
		_pack.append([Village.FIRE + Vector2.from_angle(0.7 + i * 0.35) * (34.0 + i * 3.5), Vector2.UP, PackedVector2Array(), i * 0.3, 3.4 + (i % 3) * 0.5])
	for w in _pack:
		var way: PackedVector2Array = w[2]
		if way.is_empty():
			var goal := Village.FIRE + Vector2.from_angle(randf() * TAU) * randf_range(3.0, 24.0)
			if not village.sites.is_empty() and randf() < 0.6:
				goal = village.door(village.sites[randi() % village.sites.size()]) + Vector2(randf_range(-1, 1), randf_range(0, 2))
			way = land.way(land.walkers, w[0], goal)
			w[2] = way
			continue
		var to := way[0] - (w[0] as Vector2)
		var step: float = w[4] * dt
		if to.length() < step + 0.3:
			way.remove_at(0)
			w[2] = way
			continue
		w[1] = (w[1] as Vector2).lerp(to.normalized(), 1.0 - exp(-dt * 6.0))
		w[0] += to.normalized() * step
		w[3] += step
		crowd.add("wolf", land.ground(w[0]), w[1], w[3], Crowd.Act.RUN, 0, int(w[4] * 2.0) % 2)
