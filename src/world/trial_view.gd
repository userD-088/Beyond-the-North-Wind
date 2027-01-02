class_name TrialView extends Node3D
## What an old place that asks something of us looks like: the stone head with its water and seven fires, or the beast in the swamp
## with the nets on it and the warbands at the ropes.

const LIP := Vector3(4.33, 5.42, 0.05)       # where the water leaves the rock, in the frame of the stone
const FALL := 1.02                           # seconds down to the pool

var world: World
var trial: Trial
var stone: MeshInstance3D                    # the stone head
var dragon: Dragon

var _fires: Array[MeshInstance3D] = []
var _brands: Array[Node3D] = []              # the fire each of the keepers carries
var _strides: Array[float] = []
var _nets: Array[MeshInstance3D] = []        # one for each warband
var _ropes: Array[MeshInstance3D] = []
var _gone := 0.0                             # how deep it has gone back into the bog
var _flares := PackedFloat32Array()          # how much each fire still leaps up from the last note


func _init(of: World) -> void:
	world = of
	trial = of.village.trial
	match trial.kind:
		"watch", "song": _raise_stone()
		"hunt": _let_loose()
	if trial is Song:
		_flares.resize(_fires.size())
		trial.sounded.connect(func(note: int, _ours: bool) -> void: _flares[note] = 1.0)


# --- the stone head ----------------------------------------------------------

func _raise_stone() -> void:
	var land := world.village.land
	var out := (world.village.foot_of_hill() - land.hill).normalized()
	stone = world._building("stonehead", 0, land.hill, atan2(out.x, out.y))
	world.ear.water = _out_of(Vector2(4.35, 1.75))
	world._glow(stone, Vector3(0.6, 1.0, 7.2), 13.0, 3.4)       # what all the fires together throw on the face
	stone.set_meta("glow", stone.get_child(-1))
	for t: Array in [[Vector3(-1.5, 6.6, -3.0), 0.40, 2], [Vector3(0.9, 6.9, -3.7), 0.52, 4], [Vector3(-3.6, 4.4, -2.7), 0.34, 7]]:      # young birches have found a hold up there
		var tree := MeshInstance3D.new()
		tree.mesh = Plants.tree(Plants.look(Land.Plant.BIRCH, t[2] / 10.0))
		tree.material_override = world.scenery.plants
		tree.transform = Transform3D(Basis(Vector3.UP, t[2]).scaled(Vector3.ONE * t[1]), t[0])
		stone.add_child(tree)
	for i in int(trial.rules.fires):
		var bowl := world._building("firebowl", 0, trial.on_ring(trial.turn_of(i)), -trial.turn_of(i))
		world._burn(bowl, Vector3(0, 0.84, 0), 0.92, 12.0, 2.7, i % 3 == 0)
		_fires.append(bowl)
	for i in int(trial.rules.keepers):
		var brand := Node3D.new()
		add_child(brand)
		world._burn(brand, Vector3.ZERO, 0.30, 7.0, 1.3, false)
		_brands.append(brand)
		_strides.append(i * 0.7)
	var water := ShaderMaterial.new()
	water.shader = preload("res://shaders/falls.gdshader")
	for part: ArrayMesh in [_falling(), _pool(), _running()]:
		var node := MeshInstance3D.new()
		node.mesh = part
		node.material_override = water
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_strew()


## Out of the cleft, over the lip and down.
func _falling() -> ArrayMesh:
	var line: Array[Vector3] = [Vector3(4.2, 5.62, -2.6), Vector3(4.28, 5.50, -1.3)]
	var times: Array[float] = [-1.6, -0.8]
	for i in 15:
		var t := FALL * i / 14.0
		line.append(LIP + Vector3(0.05 * sin(t * 4.0), -4.95 * t * t, 1.25 * t))
		times.append(t * 0.9)
	var side: Array[Vector3] = []
	var wide: Array[float] = []
	var white: Array[float] = []
	for i in line.size():
		var t := maxf(times[i], 0.0)
		side.append(stone.basis * Vector3.RIGHT)
		wide.append(0.72 + 0.42 * t)
		white.append(0.25 + 0.75 * smoothstep(0.0, 0.7, t))
		line[i] = stone.transform * line[i]
	return _strip(line, side, wide, times, white, 0.10)


func _pool() -> ArrayMesh:
	var line: Array[Vector3] = []
	var side: Array[Vector3] = []
	var wide: Array[float] = []
	var times: Array[float] = []
	var white: Array[float] = []
	var level := world.village.land.ground(_out_of(Vector2(4.35, 1.9))).y + 0.16
	for i in 9:
		var a := lerpf(-1.45, 1.45, i / 8.0)
		var p := stone.transform * Vector3(4.35, 0, 1.75 + 1.75 * sin(a))
		line.append(Vector3(p.x, level, p.z))
		side.append(stone.basis * Vector3.RIGHT)
		wide.append(4.1 * cos(a) + 0.2)
		times.append(i * 0.5)
		white.append(0.85 * maxf(1.0 - absf(i - 3.4) / 3.0, 0.0))
	return _strip(line, side, wide, times, white, 0.0)


## The brook: slow and dark on the flat, white where it is steep.
func _running() -> ArrayMesh:
	var land := world.village.land
	var brook := trial.brook()
	var line: Array[Vector3] = []
	var side: Array[Vector3] = []
	var wide: Array[float] = []
	var times: Array[float] = []
	var white: Array[float] = []
	var t := 0.0
	for i in brook.size():
		var p := brook[i]
		var way := brook[mini(i + 1, brook.size() - 1)] - brook[maxi(i - 1, 0)]
		var falls := (land.ground(brook[maxi(i - 1, 0)]).y - land.ground(brook[mini(i + 1, brook.size() - 1)]).y) / maxf(way.length(), 0.1)
		t += 0.8 / clampf(1.1 + 7.0 * falls, 0.9, 4.0)
		line.append(land.ground(p) + Vector3(0, 0.09, 0))
		side.append(Vector3(-way.y, 0, way.x).normalized())
		wide.append((1.25 + 0.35 * sin(i * 0.9)) * smoothstep(0.0, 6.0, brook.size() - 1.0 - i))
		times.append(t)
		white.append(clampf(falls * 2.6, 0.05, 0.9))
	return _strip(line, side, wide, times, white, 0.0)


## A band of water along a line. bulge lifts its middle towards the viewer.
func _strip(line: Array[Vector3], side: Array[Vector3], wide: Array[float], times: Array[float], white: Array[float], bulge: float) -> ArrayMesh:
	const ACROSS := 4
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var index := PackedInt32Array()
	for i in line.size():
		var ahead := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var up := side[i].cross(ahead).normalized()
		if up.y < 0.0:
			up = -up
		for j in ACROSS + 1:
			var u := float(j) / ACROSS
			v.append(line[i] + side[i] * (u - 0.5) * wide[i] + up * bulge * sin(u * PI))
			n.append(up)
			uv.append(Vector2(u, times[i]))
			c.append(Color(white[i], 0, 0, 1.0))
			if i > 0 and j > 0:
				var k := v.size() - 1
				index.append_array([k - ACROSS - 2, k - ACROSS - 1, k, k - ACROSS - 2, k, k - 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## A place in the frame of the stone, seen from above.
func _out_of(p: Vector2) -> Vector2:
	var q := stone.transform * Vector3(p.x, 0, p.y)
	return Vector2(q.x, q.z)


## Stones along the water, willow herb between them.
func _strew() -> void:
	var land := world.village.land
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var stones := [[], [], []]
	var herbs: Array[Transform3D] = []
	var brook := trial.brook()
	for i in brook.size():
		var way := (brook[mini(i + 1, brook.size() - 1)] - brook[maxi(i - 1, 0)]).normalized()
		for s: float in [-1.0, 1.0]:
			var p := brook[i] + way.orthogonal() * s * rng.randf_range(0.62, 1.0) + way * rng.randf_range(-0.4, 0.4)
			if rng.randf() < 0.75:
				var size := rng.randf_range(0.18, 0.55)
				stones[rng.randi() % 3].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * 0.8, size)), land.ground(p)))
			if rng.randf() < 0.30 and trial.kind != "song":
				p += way.orthogonal() * s * rng.randf_range(0.5, 1.8)
				herbs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), land.ground(p)))
	for i in 34:       # round the pool
		var a := rng.randf_range(-0.6, PI + 0.6)
		var p := _out_of(Vector2(4.35 + cos(a) * 2.25, 1.75 + sin(a) * 1.95))
		if p.distance_to(brook[0]) > 0.9:
			var size := rng.randf_range(0.25, 0.75)
			stones[rng.randi() % 3].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * 0.8, size)), land.ground(p)))
	for i in 46:       # at the foot of the rock
		var a := rng.randf_range(0.0, TAU)
		var p := _out_of(Vector2(cos(a) * rng.randf_range(6.4, 8.6), sin(a) * rng.randf_range(5.6, 7.6) - 0.6))
		if sin(a) < 0.55 and trial.kind != "song":       # nothing flowers in the longest night
			herbs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.35)), land.ground(p)))
	for i in 3:
		_many(Models.building("boulder", i), stones[i], world.wood)
	_many(Plants.small("fireweed"), herbs, world.scenery.plants)


func _many(mesh: Mesh, where: Array, material: Material) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = where.size()
	for i in where.size():
		node.multimesh.set_instance_transform(i, where[i])
	node.material_override = material
	add_child(node)


# --- the beast ---------------------------------------------------------------

func _let_loose() -> void:
	dragon = Dragon.new(world.wood)
	add_child(dragon)
	world._building("netsled", 0, trial.sled(), 0.5)
	world._burn(world._building("hearth", 0, trial.sled() + Vector2(7, 4), 0.0), Vector3(0, 0.12, 0), 1.1, 13.0, 2.6, true)
	for b in int(trial.rules.bands):
		var net := MeshInstance3D.new()
		net.mesh = Models.building("net")
		net.material_override = world.wood
		net.visible = trial.nets.has(b)
		dragon.add_child(net)
		net.position = Vector3(0, 0, -1.3 + 0.62 * b)
		net.rotation.y = [0.3, -0.35, 0.12, -0.2][b % 4]
		net.scale = Vector3.ONE * (1.0 + 0.03 * b)
		_nets.append(net)
		for i in 3:
			_ropes.append(_rope())
	trial.netted.connect(func(b: int) -> void: _throw(b, true))
	trial.torn.connect(func(b: int) -> void: _throw(b, false))
	trial.bitten.connect(func(at: Vector2) -> void:
		dragon.bite()
		Sound.at(world, "roar", world.village.land.ground(at)))


func _rope() -> MeshInstance3D:
	var rope := MeshInstance3D.new()
	rope.mesh = CylinderMesh.new()
	rope.mesh.top_radius = 0.028
	rope.mesh.bottom_radius = 0.028
	rope.mesh.height = 1.0
	rope.mesh.radial_segments = 5
	rope.material_override = StandardMaterial3D.new()
	rope.material_override.albedo_color = Color(0.60, 0.48, 0.30)
	add_child(rope)
	return rope


static func _stretch(rope: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var way := to - from
	var up := way.normalized()
	var x := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	rope.global_transform = Transform3D(Basis(x, up * way.length(), x.cross(up)), from + way * 0.5)


## The net flies from its warband over the beast, or falls beside it and stays there.
func _throw(b: int, holds: bool) -> void:
	var land := world.village.land
	var flying := MeshInstance3D.new()
	flying.mesh = Models.building("net")
	flying.material_override = world.wood
	add_child(flying)
	var from := land.ground(Trial.middle(trial.band(b))) + Vector3(0, 1.3, 0)
	var to := land.ground(trial.pos + (Vector2.ZERO if holds else (Trial.middle(trial.band(b)) - trial.pos).limit_length(3.4)))
	flying.rotation.y = randf() * TAU
	var fly := func(t: float) -> void:
		flying.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 2.4, 0)
		flying.scale = Vector3(1, 1.0 if holds else lerpf(1.0, 0.12, smoothstep(0.7, 1.0, t)), 1) * lerpf(0.2, 1.0, t)
	var run := create_tween()
	run.tween_method(fly, 0.0, 1.0, 0.55)
	run.tween_callback(func() -> void: Sound.at(world, "build" if holds else "creak", to))
	if not holds:
		run.tween_interval(9.0)
		run.tween_property(flying, "position:y", to.y - 0.6, 2.0)
	run.tween_callback(flying.queue_free)


# --- every frame -------------------------------------------------------------

func show_frame(live: float) -> void:
	match trial.kind:
		"watch": _show_watch(live)
		"song": _show_song(live)
		"hunt": _show_hunt(live)


func _show_watch(live: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	var all := stone.get_meta("glow") as OmniLight3D
	all.light_energy = all.get_meta("energy") * (0.15 + 0.85 * trial.burning() / trial.fires.size()) * (0.90 + 0.10 * sin(now * 7.3) * sin(now * 4.1))
	for i in _fires.size():
		var left := trial.fires[i]
		var low := 1.0 - clampf(left / float(trial.rules.flickers), 0.0, 1.0)
		var flicker := 0.90 + 0.10 * sin(now * 11.0 + i * 2.0) * sin(now * 6.7 + i) - low * 0.35 * absf(sin(now * 9.0 + i))
		var burns := 0.0 if left <= 0.0 else lerpf(1.0, 0.30, low) * flicker
		World.tell(_fires[i], "hearth", snappedf(burns, 0.02))
		world._tend(_fires[i], burns, 1.0, 1.0)
	for i in _brands.size():
		var k: Dictionary = trial.keepers[i]
		var at := world.village.land.ground(trial.on_ring(k.turn, 1.25))
		var along := Vector2.from_angle(k.turn).orthogonal() * -signf(k.speed)
		var face: Vector2 = along if k.speed != 0.0 else -Vector2.from_angle(k.turn)
		_strides[i] += absf(k.speed) * live
		world.crowd.add("man", at, face, _strides[i], Crowd.Act.RUN if k.speed != 0.0 else (Crowd.Act.WORK if k.goes >= 0 else Crowd.Act.STAND), Crowd.Hand.TORCH, 3 + i * 7)
		var side := face.orthogonal()
		_brands[i].position = at + Vector3(-side.x * 0.30 + face.x * 0.34, 1.62, -side.y * 0.30 + face.y * 0.34)


## With every note one of the fires leaps up, and the face in the rock is lit from that side.
func _show_song(live: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	var loud := 0.0
	for i in _fires.size():
		_flares[i] = move_toward(_flares[i], 1.0 if trial.state == "won" else 0.0, live * 1.1)
		loud = maxf(loud, _flares[i])
		var burns := (0.24 + 0.14 * trial.fires[i] + 0.90 * _flares[i]) * (0.94 + 0.06 * sin(now * 9.0 + i * 2.0))
		World.tell(_fires[i], "hearth", snappedf(minf(burns, 1.0), 0.02))
		world._tend(_fires[i], burns, 1.0, 1.0)
	var all := stone.get_meta("glow") as OmniLight3D
	all.light_energy = all.get_meta("energy") * (0.25 + 0.20 * trial.verse + 0.45 * loud)
	var land := world.village.land
	var out := (world.village.foot_of_hill() - land.hill).normalized()
	for i in 3:       # those who have come along; the first one plays
		var p: Vector2 = land.hill + out * (float(trial.rules.metres) - 2.2 + i * 0.6) + out.orthogonal() * [0.0, -2.4, 2.1][i]
		world.crowd.add(["man", "woman", "man"][i], land.ground(p), -out, 0.0, Crowd.Act.CHEER if trial.state == "won" and i else Crowd.Act.STAND, Crowd.Hand.NOTHING, [4, 9, 2][i])


func _show_hunt(live: float) -> void:
	var land := world.village.land
	_gone = move_toward(_gone, 1.0 if trial.state == "lost" else 0.0, live * 0.25)
	var at := land.ground(trial.pos)
	dragon.position = dragon.position.lerp(at, 1.0 - exp(-live * 12.0)) if dragon.position != Vector3.ZERO else at
	dragon.position.y = at.y - 3.4 * _gone
	dragon.rotation.y = lerp_angle(dragon.rotation.y, atan2(trial.face.x, trial.face.y), 1.0 - exp(-live * 10.0)) if live > 0.0 else atan2(trial.face.x, trial.face.y)
	dragon.live(live, {"": 0.62 + 0.10 * trial.nets.size(), "won": 0.05, "lost": 0.25}[trial.state], trial.speed)
	for b in _nets.size():
		_nets[b].visible = trial.nets.has(b)
		var men := trial.band(b)
		men.sort_custom(func(x: Battle.Fighter, y: Battle.Fighter) -> bool: return x.pos.distance_squared_to(trial.pos) < y.pos.distance_squared_to(trial.pos))
		for i in 3:
			var rope := _ropes[b * 3 + i]
			rope.visible = trial.nets.has(b) and i < men.size()
			if not rope.visible:
				continue
			var hand := land.ground(world.shown(men[i])) + Vector3(0, 1.05, 0)
			var hem := _nets[b].global_transform * Vector3(1.62 * (1.0 if (hand - dragon.position).dot(dragon.basis.x) > 0.0 else -1.0), 0.95, -1.2 + i * 1.2)
			_stretch(rope, hem, hand)
