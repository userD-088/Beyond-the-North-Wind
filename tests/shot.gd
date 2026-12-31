extends Node3D
## Takes pictures of the game for looking at, not for judging:
##   godot --path . res://tests/shot.tscn -- gallery out=/tmp/a.png

var opts := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if "=" in a:
			opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var what := OS.get_cmdline_user_args()[0]
	get_window().size = Vector2i(int(opts.get("w", "1600")), int(opts.get("h", "900")))
	await call(what)
	get_tree().quit()


func snap(suffix := "", frames := 4) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path: String = opts.get("out", "/tmp/shot.png")
	path = path.get_basename() + suffix + ".png"
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path, "  prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), "  calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func put(mesh: Mesh, shader: String, at: Vector3, turn := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/%s.gdshader" % shader)
	if shader == "plant":
		mat.set_shader_parameter("sheet", load("res://assets/leaves.png"))
	m.material_override = mat
	m.position = at
	m.rotation.y = turn
	add_child(m)
	return m


## Every model side by side.
func gallery() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.55, 0.65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.7, 0.9)
	env.environment.ambient_light_energy = 0.5
	env.environment.ssao_enabled = true
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 40, 0)
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 1.9
	sun.shadow_enabled = true
	add_child(sun)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(300, 300)
	var ground := MeshInstance3D.new()
	ground.mesh = floor_mesh
	ground.material_override = StandardMaterial3D.new()
	ground.material_override.albedo_color = Color(0.42, 0.45, 0.28)
	add_child(ground)
	var snow := float(opts.get("snow", "0"))
	RenderingServer.global_shader_parameter_set("snow_amount", snow)
	RenderingServer.global_shader_parameter_set("lamp_amount", float(opts.get("lamp", "0")))
	RenderingServer.global_shader_parameter_set("leaf_amount", 0.0 if snow > 0.5 else 1.0)
	RenderingServer.global_shader_parameter_set("autumn_amount", float(opts.get("autumn", "0")))
	var list: Array = opts.get("list", "house,woodcutter,hunter,bakery,store,smithy,tower,landing,pier,field,hearth,ship").split(",")
	var per := int(opts.get("per", "4"))
	var gap := float(opts.get("gap", "12"))
	for i in list.size():
		var at := Vector3((i % per - (per - 1) * 0.5) * gap, 0, -int(i / float(per)) * gap)
		if list[i].begins_with("tree"):
			put(Models.tree(int(list[i].substr(4, 1)), list[i].ends_with("f")), "plant", at)
		elif list[i] in ["grass", "reed", "rye", "fireweed", "stone", "stump"]:
			put(Models.small(list[i]), "plant", at)
		elif list[i] == "palisade":
			for j in 5:
				put(Models.palisade(), "wood", at + Vector3(j * 2.0 - 4.0, 0, 0))
		else:
			var name: String = list[i].rstrip("0123456789")
			var m := put(Models.building(name, int(list[i].trim_prefix(name))), "wood", at)
			m.set_instance_shader_parameter("built", float(opts.get("built", "1")))
			if i < 1 or opts.has("count"):
				print(list[i], " tris ", m.mesh.surface_get_array_index_len(0) / 3)
	var cam := Camera3D.new()
	cam.fov = 35
	add_child(cam)
	var depth := int((list.size() - 1) / float(per)) * gap
	var dist := float(opts.get("dist", "0"))
	if dist == 0.0:
		dist = per * gap * 1.15 + depth * 0.6
	var pitch := deg_to_rad(float(opts.get("pitch", "33")))
	var look := Vector3(0, float(opts.get("up", "2")), -depth * 0.5)
	cam.position = look + Vector3(0, sin(pitch), cos(pitch)) * dist
	cam.look_at(look)
	await snap()


## The valley at some minute of the year:  valley minute=9.8 x=0 z=8 dist=70 pitch=38 turn=0
func valley() -> void:
	var land := Land.new(int(opts.get("seed", "5")))
	var t := Time.get_ticks_msec()
	add_child(Scenery.new(land))
	print("scenery ", Time.get_ticks_msec() - t, " ms")
	var light := Daylight.new()
	add_child(light)
	_houses(land)
	light.show_minute(float(opts.get("minute", "9.8")))
	add_child(eye())
	await snap("", int(opts.get("frames", "10")))


func _houses(land: Land) -> void:
	for h: Array in [["house0", -12, 0, 0.1], ["house1", 9, -4, -0.2], ["house2", -3, -11, 0.0], ["house3", 14, 9, -0.6], ["house1", -17, 14, 0.5], ["tower0", 3, -13, 0.0], ["bakery0", -1, 18, 0.2], ["hearth0", 1, 7, 0.0]]:
		var name: String = h[0].left(-1)
		put(Models.building(name, int(h[0].right(1))), "wood", land.ground(Vector2(h[1], h[2])), h[3])
	for i in 24:
		var p := Vector2(-24 + i * 2, -18 + 1.5 * sin(i * 0.3))
		put(Models.palisade(), "wood", land.ground(p))


func eye() -> Camera3D:
	var cam := Camera3D.new()
	cam.fov = float(opts.get("fov", "34"))
	cam.far = 900.0
	var pitch := deg_to_rad(float(opts.get("pitch", "36")))
	var turn := deg_to_rad(float(opts.get("turn", "0")))
	var look := Vector3(float(opts.get("x", "0")), float(opts.get("up", "1.5")), float(opts.get("z", "0")))
	cam.position = look + Vector3(sin(turn) * cos(pitch), sin(pitch), cos(turn) * cos(pitch)) * float(opts.get("dist", "75"))
	cam.look_at_from_position(cam.position, look)
	return cam


## Everyone who walks through the game, in a row.
func people() -> void:
	opts.list = "hearth"
	opts.merge({"dist": "13", "pitch": "20", "up": "1.2"})
	var crowd := Crowd.new()
	add_child(crowd)
	crowd.begin()
	var i := 0
	for e: Array in [[Crowd.Act.STAND, 0], [Crowd.Act.WALK, 3], [Crowd.Act.RUN, 0], [Crowd.Act.STRIKE, 2], [Crowd.Act.BRACE, 1], [Crowd.Act.STRIKE, 1], [Crowd.Act.STAND, 1], [Crowd.Act.SHOOT, 4], [Crowd.Act.WALK, 5], [Crowd.Act.WORK, 0], [Crowd.Act.SIT, 0], [Crowd.Act.FALLEN, 0]]:
		crowd.add("person", Vector3(-5.0 + i * 0.9, 0, 2.0), Vector2(0.4, 1), 0.2, e[0], e[1], i, 0.6 if e[0] == Crowd.Act.STRIKE and e[1] == 1 else 0.35)
		i += 1
	crowd.add("rider", Vector3(-3.5, 0, -1.5), Vector2(1, 0.5), 0.1, Crowd.Act.RUN, 0, 8)
	crowd.add("rider", Vector3(-1.0, 0, -2.5), Vector2(1, 0.8), 0.3, Crowd.Act.WALK, 0, 10)
	crowd.add("rider", Vector3(2.0, 0, -2.5), Vector2(1, 0.3), 0.4, Crowd.Act.RUN, Crowd.Hand.NO_RIDER, 9)
	crowd.add("elk", Vector3(4.5, 0, -1.5), Vector2(-1, 0.6), 0.2, Crowd.Act.WALK, Crowd.Hand.COLLAR, 0)
	crowd.add("wolf", Vector3(2.0, 0, 0.3), Vector2(1, 0.5), 0.2, Crowd.Act.WALK, 0, 12)
	crowd.add("wolf", Vector3(4.0, 0, 0.5), Vector2(-1, 0.5), 0.2, Crowd.Act.RUN, 0, 13)
	crowd.finish()
	await gallery()


## A village played by the test plan up to some minute, as the game shows it:  village minute=12 level=1
func village() -> void:
	var tests: Node = load("res://tests/run.gd").new()
	var v := Village.new(int(opts.get("seed", "5")))
	tests.play_year(v, 3, float(opts.get("minute", "12")) * 60.0)
	var w := World.new(v)
	add_child(w)
	if not opts.has("look"):
		add_child(eye())
	for i in int(opts.get("lead", "300")):       # let the people find their work
		if v.over == "":
			v.tick(0.05)
		w.folk.move(0.05, w.light.stars > 0.35)
	for i in 5:
		w.show_frame(0.05, 0.05)
		await get_tree().process_frame
	w.show_frame(0.05, 0.0)
	if opts.has("who"):
		for s in w.folk.souls:
			print(s.family, s.role, " ", s.pos, " act ", s.act, " inside ", s.inside, " way ", s.way.size(), " left ", s.left)
	await snap("", int(opts.get("frames", "4")))
	tests.free()
