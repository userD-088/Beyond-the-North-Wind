class_name PeakView extends TrialView
## The golden mountain behind the woods in the north, those who carry the fire of their own hearth up to its top, and the bowl that waits there.

const MIDDLE := Vector2(12, -470)
const WIDE := 290.0        # metres from its middle to its foot
const HIGH := 230.0
const TOP := 7.5           # from the middle to where it falls away
const ROUND := 220         # pieces round it
const STEPS := 90          # and from the top down to the foot
const TURNS := 7.0         # of the way up
const PEOPLE := 150
const WAITING := 60        # of them fit round the fire
const GAP := 0.0045        # of the way between one and the next

var climb := 0.0           # how far the first of them has come: 0 as long as all stand round the fire, 1 on the top
var fire := 0.0            # how high it burns up there

var _heights := PackedFloat32Array()       # rings of points, from the top down
var _bench := {}                           # square of 16 m -> places on the way with their height
var _bowl: MeshInstance3D
var _sparks := MultiMeshInstance3D.new()   # all of their torches from afar
var _flames := MultiMeshInstance3D.new()   # and from near by
var _rock := ShaderMaterial.new()
var _long := 0.0                           # metres of the way


func _init(of: World) -> void:
	super(of)
	if trial.state == "won":
		climb = 1.0
		fire = 1.0
	for i in 500:
		var p := _trail(i / 499.0)
		_bench.get_or_add(Vector2i((p / 16.0).floor()), []).append(Vector3(p.x, _slope(p.length()), p.y))
	_raise()
	for i in 200:
		_long += spot(i / 200.0).distance_to(spot((i + 1) / 200.0))
	for i in 11:             # broken rock round the top
		var turn := i * 2.4
		var stone := World.stand("boulder", i % 3, world.wood)
		stone.transform = Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * (0.55 + 0.35 * sin(i * 2.9))), spot(1.0, Vector2.from_angle(turn) * (6.2 + 0.25 * i)) - Vector3(0, 0.25, 0))
		add_child(stone)
	for c: MultiMeshInstance3D in world.crowd.get_children():      # the people are seen far beyond the edge of the land
		c.custom_aabb = c.custom_aabb.expand(Vector3(0, HIGH, MIDDLE.y - 20.0))
	_bowl = World.stand("firebowl", 0, world.wood)
	_bowl.position = spot(1.0, Vector2.ZERO)
	_bowl.scale = Vector3.ONE * 1.5
	add_child(_bowl)
	world._burn(_bowl, Vector3(0, 0.84, 0), 1.9, 60.0, 9.0, false)
	for i in 10:             # some of them throw a light
		var brand := Node3D.new()
		add_child(brand)
		world._glow(brand, Vector3(0, 0.3, 0), 9.0, 1.6)
		_brands.append(brand)
	var dot := QuadMesh.new()
	dot.size = Vector2(1.5, 1.5)
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	shine.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	shine.billboard_keep_scale = true
	shine.albedo_color = Color(4.0, 1.9, 0.6)
	shine.disable_fog = true
	shine.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # from near by one sees the torch itself
	shine.distance_fade_min_distance = 30.0
	shine.distance_fade_max_distance = 90.0
	var round := GradientTexture2D.new()
	round.fill = GradientTexture2D.FILL_RADIAL
	round.fill_from = Vector2(0.5, 0.5)
	round.fill_to = Vector2(0.5, 0.0)
	round.gradient = Gradient.new()
	round.gradient.colors = [Color(1, 1, 1, 1), Color(1, 1, 1, 0)]
	shine.albedo_texture = round
	for all: Array in [[_sparks, dot, shine], [_flames, Models.flame(), world._fire]]:
		var node: MultiMeshInstance3D = all[0]
		node.multimesh = MultiMesh.new()
		node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		node.multimesh.mesh = all[1]
		node.multimesh.instance_count = PEOPLE
		node.material_override = all[2]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = World.WHOLE.expand(Vector3(0, HIGH + 20.0, MIDDLE.y - 20.0))
		add_child(node)


static func _out(ring: float) -> float:
	return WIDE * pow(ring / STEPS, 1.6)


## How high it is so far from the middle, without all that time has done to it.
static func _slope(away: float, arms := 0.0) -> float:
	var far := clampf((away - TOP) / (WIDE - TOP), 0.0, 1.0)
	var near := clampf(far * (1.0 - arms * smoothstep(0.0, 0.35, far) * (1.0 - far * 0.6)), 0.0, 1.0)
	return HIGH * (0.62 * pow(1.0 - near, 1.9) + 0.38 * pow(1.0 - near, 1.1)) - 10.0 * far


## The way up in turns, seen from above, from the middle of the mountain.
static func _trail(way: float) -> Vector2:
	return Vector2.from_angle(PI / 2 + sin(way * TURNS * PI) * 0.46 * (1.0 - way * way)) * lerpf(WIDE * 0.72, 4.2, pow(way, 0.85))


func _raise() -> void:
	var rough := FastNoiseLite.new()
	rough.seed = 11
	rough.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	rough.fractal_octaves = 4
	rough.frequency = 0.0075
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in STEPS + 1:
		for i in ROUND:
			var turn := TAU * i / ROUND
			var p := Vector2.from_angle(turn) * _out(ring)
			var far := clampf((p.length() - TOP) / (WIDE - TOP), 0.0, 1.0)
			var arms := 0.16 * cos(turn * 3.0 - 0.9) + 0.10 * cos(turn * 5.0 + 0.7) + 0.06 * cos(turn * 11.0 + 2.0)      # shoulders run down from the top, with gullies between them
			var h := _slope(p.length(), arms)
			var bumps := smoothstep(0.0, 0.16, far) * (1.0 - far)
			h += (58.0 * rough.get_noise_2d(p.x, p.y) - 12.0) * bumps + 0.5 * rough.get_noise_2d(p.x * 40.0, p.y * 40.0) * smoothstep(2.0, 6.0, p.length())
			h = lerpf(h, (floorf(h / 23.0) + smoothstep(0.25, 0.75, fposmod(h / 23.0, 1.0))) * 23.0, 0.5 * bumps)       # cliffs with ledges between them
			_heights.append(_levelled(p, h))
			tool.add_vertex(Vector3(MIDDLE.x + p.x, _heights[-1], MIDDLE.y + p.y))
	for ring in STEPS:
		for i in ROUND:
			var a := ring * ROUND + i
			var b := ring * ROUND + (i + 1) % ROUND
			for k: int in [a, a + ROUND, b, b, a + ROUND, b + ROUND]:
				tool.add_index(k)
	tool.generate_normals()
	var hill := MeshInstance3D.new()
	hill.mesh = tool.commit()
	_rock.shader = preload("res://shaders/peak.gdshader")
	_rock.set_shader_parameter("high", HIGH)
	hill.material_override = _rock
	add_child(hill)


## Where the way runs the rock makes room for it.
func _levelled(p: Vector2, h: float) -> float:
	var square := Vector2i((p / 16.0).floor())
	var least := 15.0
	var bench := h
	for y in range(-1, 2):
		for x in range(-1, 2):
			for b: Vector3 in _bench.get(square + Vector2i(x, y), []):
				var d := Vector2(b.x - p.x, b.z - p.y).length()
				if d < least:
					least = d
					bench = b.y
	return lerpf(bench, h, smoothstep(2.5, 15.0, least))


## The ground of the mountain at so much of the way up, or so far from its middle.
func spot(way: float, off := Vector2.INF) -> Vector3:
	var p := off if off != Vector2.INF else _trail(way)
	var ring := clampf(STEPS * pow(p.length() / WIDE, 1.0 / 1.6), 0.0, STEPS - 0.001)
	var turn := fposmod(p.angle() / TAU, 1.0) * ROUND
	var i := int(turn) % ROUND
	var j := (i + 1) % ROUND
	var row := int(ring) * ROUND
	var inner := lerpf(_heights[row + i], _heights[row + j], turn - int(turn))
	var outer := lerpf(_heights[row + ROUND + i], _heights[row + ROUND + j], turn - int(turn))
	return Vector3(MIDDLE.x + p.x, lerpf(inner, outer, ring - int(ring)), MIDDLE.y + p.y)


func show_frame(_live: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	_rock.set_shader_parameter("awake", fire)
	World.tell(_bowl, "hearth", snappedf(fire, 0.02))
	world._tend(_bowl, fire, 0.92 + 0.08 * sin(now * 9.0) * sin(now * 5.3), 1.0)
	for i in PEOPLE:
		var way := climb * (1.0 + 36 * GAP) - i * GAP        # the last ones are still on their way when the first stand on the top
		if climb <= 0.0 and i < WAITING:
			_wait(i, now)
			continue
		var there := way >= 1.0
		var at := spot(clampf(way, 0.0, 1.0)) if not there else spot(1.0, Vector2.from_angle(PI / 2 + (i % 21 - 10) * 0.23) * (4.4 + 0.9 * (i / 21)))
		_sparks.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.0 if way <= 0.0 else 0.85 + 0.15 * sin(now * 8.0 + i * 2.1))), at + Vector3(0, 1.7, 0)))
		if way <= 0.0:
			_flames.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), at))
			continue
		var on := spot(minf(way + 0.004, 1.0)) if not there else spot(1.0, Vector2.ZERO)
		var face := Vector2(on.x - at.x, on.z - at.z).normalized()
		world.crowd.add("woman" if i % 3 == 1 else "man", at, face, maxf(way, 0.0) * _long, Crowd.Act.STAND if there else Crowd.Act.WALK, Crowd.Hand.TORCH, 3 + i * 7)
		_hold(i, at, face)


## Before they set out they stand round the fire and look over to the mountain.
func _wait(i: int, now: float) -> void:
	var p := Village.FIRE + Vector2.from_angle(i * 2.4) * (3.6 + 0.19 * i)
	var at := world.village.land.ground(p)
	var face := (MIDDLE - p).normalized().rotated(0.5 * sin(i * 5.1))
	world.crowd.add("woman" if i % 3 == 1 else "man", at, face, 0.0, Crowd.Act.STAND, Crowd.Hand.TORCH, 3 + i * 7, now + i)
	_hold(i, at, face)
	_sparks.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), at))


## The flame on the torch in somebody's right hand.
func _hold(i: int, at: Vector3, face: Vector2) -> void:
	var side := face.orthogonal()
	var tip := at + Vector3(-side.x * 0.30 + face.x * 0.34, 1.72, -side.y * 0.30 + face.y * 0.34)
	_flames.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.26 + 0.05 * sin(i * 3.7))), tip))
	if i < _brands.size():
		_brands[i].position = tip
