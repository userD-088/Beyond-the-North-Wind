extends Node3D
## The title picture: elks haul timber over the ice to the great hall while the sun goes down. And its menu.

const PACE := 1.15
const GAP := 23.0

var land := Land.new(3, "river", true)
var light := Daylight.new()
var crowd := Crowd.new({"man": 16, "woman": 8, "elk": 8})
var wood := ShaderMaterial.new()
var camera := Camera3D.new()

var _sleds: Array[MeshInstance3D] = []
var _path := Curve2D.new()
var _time := 0.0
var _chapter: Label
var _menu: Menu
var _smoke := MultiMeshInstance3D.new()
var _fire := ShaderMaterial.new()


func _ready() -> void:
	if Game.cover == null:
		build()


func build() -> void:
	wood.shader = preload("res://shaders/wood.gdshader")
	_fire.shader = preload("res://shaders/flame.gdshader")
	var bank := func(x: float) -> float: return land.river_z(x) - land.river_half(x)
	var hall := Vector2(-20, bank.call(-20.0) - 17.0)
	# a clearing for the hall and a free view
	for y in Land.N:
		for x in Land.N:
			var p := Land.centre(Vector2i(x, y))
			if p.distance_to(hall) < 25.0 and p.y > hall.y - 15.0 or p.distance_to(hall + Vector2(36, 2)) < 19.0 or p.x > 14.0 and p.y > land.river_z(p.x) and p.y < land.river_z(p.x) + 46.0:
				land.trees[y * Land.N + x] = Land.Plant.NONE
	var scenery := Scenery.new(land)
	await scenery.lay()
	add_child(scenery)
	add_child(light)
	add_child(crowd)
	add_child(Ear.new(land, light))
	light.sun_from = 291.0
	light.show_minute(16.47)
	light.show_snowfall(0.35)
	var sky: ShaderMaterial = light.env.sky.sky_material
	sky.set_shader_parameter("shape", preload("res://assets/elk.png"))
	sky.set_shader_parameter("shape_at", Vector4(deg_to_rad(319.0 - 360.0), deg_to_rad(14.5), deg_to_rad(17.5), 0.8))
	var smokes: Array[Vector3] = []
	for b: Array in [["hall", hall, 0.0, 0], ["tower", hall + Vector2(15, 5), 0.0, 0], ["house", hall + Vector2(27, 3), -0.12, 1], ["house", hall + Vector2(38, -3), 0.1, 0], ["house", hall + Vector2(48, 3), -0.2, 2], ["store", hall + Vector2(-17, 4), 0.2, 0], ["woodcutter", hall + Vector2(33, 12), 0.0, 0]]:
		var m := _stand(Models.building(b[0], b[3]), b[1], b[2])
		m.set_instance_shader_parameter("hearth", 1.0)
		for g: Array in Models.marks(b[0], "glow", b[3]):
			_lamp(m, g[0], g[1], g[2] * 1.4)
		for f: Array in Models.marks(b[0], "fire", b[3]):
			_lamp(m, f[0] + Vector3(0, 0.5, 0), f[2], f[3])
			var flame := MeshInstance3D.new()
			flame.mesh = Models.flame()
			flame.material_override = _fire
			flame.position = f[0]
			flame.scale = Vector3.ONE * (f[1] as float)
			m.add_child(flame)
		for s: Array in Models.marks(b[0], "smoke", b[3]):
			smokes.append(m.transform * (s[0] as Vector3))
	for x in range(-12, 34):
		var p := Vector2(hall.x + 14 + x * 2.0, bank.call(hall.x + 14 + x * 2.0) - 3.2)
		if x not in [-1, 0, 1, 2]:
			_stand(Models.palisade(), p, 0.0)
	_make_smoke(smokes)
	# up the river, over the bank and round behind the hall
	for p: Vector2 in [Vector2(84, land.river_z(84) + 3), Vector2(50, land.river_z(50) + 1.5), Vector2(20, land.river_z(20)), Vector2(4, land.river_z(4) - 1), Vector2(-5, bank.call(-5.0) + 2), Vector2(-6, bank.call(-6.0) - 6),
			hall + Vector2(11.0, 2), hall + Vector2(11.5, -10), hall + Vector2(4, -22)]:
		_path.add_point(p)
	for i in _path.point_count:
		var a := _path.get_point_position(maxi(i - 1, 0))
		var b := _path.get_point_position(mini(i + 1, _path.point_count - 1))
		_path.set_point_in(i, (a - b) * 0.17)
		_path.set_point_out(i, (b - a) * 0.17)
	for i in int(_path.get_baked_length() / GAP):
		_sleds.append(_stand(Models.building("sled"), Vector2.ZERO, 0.0))
	camera.fov = 42.0
	camera.far = 1500.0
	add_child(camera)
	camera.make_current()
	_process(0.0)
	_make_words()


func _stand(mesh: Mesh, p: Vector2, turn: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = wood
	m.position = land.ground(p)
	m.rotation.y = turn
	add_child(m)
	return m


func _lamp(on: Node3D, at: Vector3, reach: float, energy: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.56, 0.24)
	l.omni_range = reach
	l.light_energy = energy
	l.position = at
	on.add_child(l)


func _make_smoke(spots: Array[Vector3]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = spots.size() * 9
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i / 9]))
		mm.set_instance_custom_data(i, Color(float(i % 9) / 9.0 + (i / 9) * 0.137, 9.0, 2.4, 0.55))
	_smoke.multimesh = mm
	_smoke.material_override = ShaderMaterial.new()
	_smoke.material_override.shader = preload("res://shaders/smoke.gdshader")
	_smoke.custom_aabb = World.WHOLE
	add_child(_smoke)


func _process(dt: float) -> void:
	_time += dt
	if _menu:       # not yet while the valley is being built
		_chapter.visible = _menu.page == "main"      # a page reaches up to this line
	var sway := Vector3(sin(_time * 0.07) * 1.6, sin(_time * 0.05) * 0.4, 0)
	var from := Vector2(38, land.river_z(38) + land.river_half(38) + 5.0)
	var at := Vector3(from.x, 7.4, from.y) + sway
	camera.transform = Transform3D(Basis.looking_at(Vector3(-13, 12.6, land.river_z(-13) - 13.0) - at), at)
	RenderingServer.global_shader_parameter_set("eye_spot", at + Vector3(-22, 0, -22))
	var whole := _path.get_baked_length()
	crowd.begin(dt)
	for i in _sleds.size():
		var far := fmod(_time * PACE + i * GAP, whole)
		var stride := _time * PACE + i * 1.2
		var elk := _path.sample_baked(far, true)
		var face := (_path.sample_baked(far + 0.6, true) - _path.sample_baked(maxf(far - 0.6, 0.0), true)).normalized()
		crowd.add("elk", land.ground(elk), face, stride, Crowd.Act.WALK, Crowd.Hand.COLLAR)
		var back := _path.sample_baked(maxf(far - 5.4, 0.0), true)
		var turn := (_path.sample_baked(maxf(far - 4.0, 0.1), true) - _path.sample_baked(maxf(far - 6.8, 0.0), true)).normalized()
		_sleds[i].visible = far > 7.0
		_sleds[i].position = land.ground(back) + Vector3(0, 0.03, 0)
		_sleds[i].rotation.y = atan2(-turn.x, -turn.y)
		var side := face.orthogonal() * (1.35 if i % 2 else -1.35)
		crowd.add("man", land.ground(elk + side + face * 0.7), face, stride, Crowd.Act.WALK, Crowd.Hand.TORCH if i % 2 else Crowd.Hand.NOTHING, i * 3)
		if i % 3 == 0:
			crowd.add("woman", land.ground(back - turn * 3.4 + side * 0.4), turn, stride + 0.5, Crowd.Act.WALK, Crowd.Hand.NOTHING, i * 5 + 2)
	crowd.finish()


func _make_words() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	# the picture grows darker behind the menu
	var shade := TextureRect.new()
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(0.03, 0.04, 0.09, 0.72))
	fade.gradient.set_color(1, Color(0.03, 0.04, 0.09, 0.0))
	shade.texture = fade
	shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	shade.anchor_right = 0.5
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	var words := Look.column([Look.title("title", 66, Look.CREAM), Look.title("subtitle", 27), Look.label("chapter", 23, Look.DIM)], 2)
	for l: Label in words.get_children():
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 3)
		l.add_theme_constant_override("shadow_outline_size", 10)
	words.theme = Look.theme()
	words.position = Vector2(108, 84)
	layer.add_child(words)
	_chapter = words.get_child(2)
	_menu = Menu.new()
	layer.add_child(_menu)
