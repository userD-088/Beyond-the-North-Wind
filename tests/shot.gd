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
	if not opts.has("fine"):
		preload("res://tests/soft.gd").unpack()
		get_viewport().anisotropic_filtering_level = Viewport.ANISOTROPY_2X
	await call(what)
	get_tree().quit()


func snap(suffix := "", frames := 4) -> void:
	for i in frames:
		var t := Time.get_ticks_msec()
		await get_tree().process_frame
		if opts.has("slow"):
			print("    frame ", i, ": ", Time.get_ticks_msec() - t, " ms, at ", Time.get_ticks_msec())
	await RenderingServer.frame_post_draw
	var path: String = opts.get("out", "/tmp/shot.png")
	path = path.get_basename() + suffix + ".png"
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path, "  prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), "  calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


## What each part of the picture costs in triangles, all shadow maps included: hides one after the other.
func weigh(root: Node) -> void:
	var count := func() -> Vector2i:
		for i in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var groups := {}
	for n: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		var top: Node = n
		while top.get_parent() != root and not (top.get_parent() is Scenery) and not (top.get_parent() is Crowd):
			top = top.get_parent()
		var key: String = ("Scenery " + top.name if top.get_parent() is Scenery else ("Crowd " + top.name if top.get_parent() is Crowd else (n.name if n.name in ["Twin", "Crop"] else top.get_class())))
		key = key.rstrip("0123456789").get_slice("@", 0) + (" " + key.get_slice("@", 1) if "@" in key else "")
		if not groups.has(key):
			groups[key] = []
		groups[key].append(n)
	var all: Vector2i = await count.call()
	print("all %.2f M, %d calls" % [all.x / 1e6, all.y])
	var list := []
	for key: String in groups:
		var layers: Array = groups[key].map(func(n: GeometryInstance3D) -> int: return n.layers)
		for n: GeometryInstance3D in groups[key]:
			n.layers = 0
		var less: Vector2i = await count.call()
		for i in layers.size():
			groups[key][i].layers = layers[i]
		list.append([(all.x - less.x) / 1e6, all.y - less.y, groups[key].size(), key])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for e: Array in list:
		if e[0] > 0.005 or e[1] > 5:
			print("  %.3f M  %d calls  %d nodes  %s" % e)


func put(mesh: Mesh, shader: String, at: Vector3, turn := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/%s.gdshader" % shader)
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
		if list[i] == "":
			continue
		var at := Vector3((i % per - (per - 1) * 0.5) * gap, 0, -int(i / float(per)) * gap)
		if list[i].begins_with("tree"):
			var m := put(Plants.tree(int(list[i].substr(4, 1)), list[i].ends_with("f")), "plant", at)
			print(list[i], " tris ", m.mesh.surface_get_array_index_len(0) / 3)
		elif list[i] in ["rye", "hazel", "juniper"]:
			put(Plants.small(list[i]), "plant", at)
		elif list[i] == "palisade":
			for j in 5:
				put(Models.palisade(), "wood", at + Vector3(j * 2.0 - 4.0, 0, 0))
		elif "+" in list[i]:         # with what was built on:  house0+wing@left+loft@roof
			var parts: PackedStringArray = list[i].split("+")
			var name: String = parts[0].rstrip("0123456789")
			var add := Array(parts.slice(1)).map(func(p: String) -> Dictionary: return {"id": p.get_slice("@", 0), "at": p.get_slice("@", 1)})
			var mat := ShaderMaterial.new()
			mat.shader = load("res://shaders/wood.gdshader")
			var m := World.stand(name, int(parts[0].trim_prefix(name)), mat, add)
			m.position = at
			m.rotation.y = deg_to_rad(float(opts.get("turn", "0")))
			add_child(m)
			if opts.has("paint"):
				World._dye(m, Models.paint(name, int(parts[0].trim_prefix(name)), Models.look(add)), Kit.PAINTS[(int(opts.paint) + i) % Kit.PAINTS.size()])
		else:
			var name: String = list[i].rstrip("0123456789")
			var m := put(Models.building(name, int(list[i].trim_prefix(name)), opts.has("far")), "wood", at + Vector3(0, 1.6 if Data.buildings.get(name, {}).get("shore", false) else 0.0, 0))
			m.set_instance_shader_parameter("built", float(opts.get("built", "1")))
			m.rotation.y = deg_to_rad(float(opts.get("turn", "0")))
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
	var land := Land.new(int(opts.get("seed", "5")), opts.get("ground", "river"))
	var t := Time.get_ticks_msec()
	var scenery := Scenery.new(land)
	scenery.lay()
	add_child(scenery)
	print("scenery ", Time.get_ticks_msec() - t, " ms")
	var light := Daylight.new()
	add_child(light)
	if not opts.has("bare"):
		_houses(land)
	light.show_minute(float(opts.get("minute", "9.8")))
	# several pictures in one go: views=x:z:dist:pitch:turn:minute;...
	var i := 0
	for view: String in opts.get("views", "").split(";"):
		if view != "":
			var part := view.split(":")
			for k in part.size():
				opts[["x", "z", "dist", "pitch", "turn", "minute"][k]] = part[k]
		light.show_minute(float(opts.get("minute", "9.8")))
		var cam := eye(land)
		add_child(cam)
		cam.make_current()
		await snap("" if view == "" else "_%d" % i, int(opts.get("frames", "2")))
		print("  ", view, " after ", Time.get_ticks_msec() - t, " ms")
		cam.queue_free()
		i += 1


func _houses(land: Land) -> void:
	for h: Array in [["house0", -12, 0, 0.1], ["house1", 9, -4, -0.2], ["house2", -3, -11, 0.0], ["house3", 14, 9, -0.6], ["house1", -17, 14, 0.5], ["tower0", 3, -13, 0.0], ["bakery0", -1, 18, 0.2], ["hearth0", 1, 7, 0.0]]:
		var name: String = h[0].left(-1)
		put(Models.building(name, int(h[0].right(1))), "wood", land.ground(Vector2(h[1], h[2])), h[3])
	for i in 24:
		var p := Vector2(-24 + i * 2, -18 + 1.5 * sin(i * 0.3))
		put(Models.palisade(), "wood", land.ground(p))


func eye(land: Land) -> Camera3D:
	var cam := Camera3D.new()
	cam.fov = float(opts.get("fov", "34"))
	cam.far = 1500.0
	var pitch := deg_to_rad(float(opts.get("pitch", "36")))
	var turn := deg_to_rad(float(opts.get("turn", "0")))
	var look := land.ground(Vector2(float(opts.get("x", "0")), float(opts.get("z", "0")))) + Vector3(0, float(opts.get("up", "1.5")), 0)
	cam.position = look + Vector3(sin(turn) * cos(pitch), sin(pitch), cos(turn) * cos(pitch)) * float(opts.get("dist", "75"))
	cam.position.y = maxf(cam.position.y, land.height(cam.position.x, cam.position.z) + 2.0)
	cam.look_at_from_position(cam.position, look)
	RenderingServer.global_shader_parameter_set("eye_spot", look)
	return cam


## Everyone who walks through the game, in rows:  people set=folk|fighters|princes|kings|beasts cold=1 t=0.4
func people() -> void:
	opts.merge({"list": "", "dist": "13", "pitch": "14", "up": "1.0", "snow": "1" if opts.has("cold") else "0"})
	var crowd := Crowd.new()
	add_child(crowd)
	crowd.cold = opts.has("cold")
	var t := float(opts.get("t", "0.4"))
	crowd.begin(t * 5.0)
	var front := Vector2(0.35, 1)
	var a := Crowd.Act
	var h := Crowd.Hand
	var rows: Array = {
		"folk": [[["man", a.STAND, 0], ["woman", a.STAND, 0], ["child", a.STAND, 0], ["man", a.TALK, 0], ["woman", a.TALK, 0], ["man", a.WALK, 0], ["woman", a.WALK, h.SACK], ["child", a.RUN, 0], ["man", a.WALK, h.TORCH], ["man", a.SIT, 0], ["woman", a.SIT, 0], ["child", a.SIT, 0]],
			[["man", a.STRIKE, h.AXE], ["man", a.STRIKE, h.HAMMER], ["woman", a.KNEAD, 0], ["woman", a.WORK, h.HOE], ["man", a.WORK, 0], ["man", a.CHEER, 0], ["woman", a.CHEER, 0], ["child", a.CHEER, 0], ["man", a.KNEEL, 0], ["woman", a.KNEEL, 0], ["man", a.WALK, h.SACK], ["man", a.RUN, 0]]],
		"fighters": [[["warrior", a.STAND, h.SPEAR], ["warrior", a.WALK, h.SPEAR], ["warrior", a.RUN, h.SPEAR], ["warrior", a.STRIKE, h.SPEAR], ["warrior", a.BRACE, h.SPEAR], ["warrior", a.STRIKE, h.SWORD], ["man", a.SHOOT, h.BOW], ["man", a.STAND, h.BOW], ["stranger", a.STAND, h.SWORD], ["stranger", a.WALK, 0], ["warrior", a.FALLEN, 0]],
			[["rider", a.STAND, 0], ["", 0, 0], ["rider", a.WALK, 0], ["", 0, 0], ["rider", a.RUN, 0], ["", 0, 0], ["rider", a.STRIKE, 0], ["", 0, 0], ["rider", a.RUN, h.BOW], ["", 0, 0], ["rider", a.RUN, h.NO_RIDER]]],
		"princes": [[["mailed", a.STAND, h.SWORD], ["mailed", a.WALK, h.SWORD], ["mailed", a.STRIKE, h.SWORD], ["guard", a.STAND, h.BATTLE_AXE], ["guard", a.STRIKE, h.BATTLE_AXE], ["footman", a.STAND, h.SPEAR], ["footman", a.BRACE, h.SPEAR], ["tribesman", a.STAND, h.SPEAR], ["tribesman", a.RUN, h.SPEAR], ["tribesman", a.SHOOT, h.BOW], ["footman", a.WALK, 0]],
			[["lancer", a.STAND, 0], ["", 0, 0], ["lancer", a.RUN, 0], ["", 0, 0], ["knight", a.STAND, 0], ["", 0, 0], ["knight", a.RUN, 0], ["", 0, 0], ["horseman", a.RUN, h.BOW], ["", 0, 0], ["knight", a.STRIKE, 0]]],
		"kings": [[["manyguard", a.STAND, h.SPEAR], ["manyguard", a.STRIKE, h.SPEAR], ["wolfman", a.STAND, h.AXE], ["wolfman", a.RUN, h.AXE], ["warrior", a.SHOOT, h.CROSSBOW], ["footman", a.STAND, h.CROSSBOW], ["footman", a.WALK, h.CROSSBOW], ["mailed", a.SHOOT, h.SIPHON], ["mailed", a.WALK, h.SIPHON], ["order", a.STAND, h.SWORD], ["orderknight", a.STAND, h.SWORD], ["cataphract", a.STAND, h.SWORD]],
			[["cataphract", a.STAND, 0], ["", 0, 0], ["orderknight", a.STAND, 0], ["", 0, 0], ["order", a.RUN, 0], ["", 0, 0], ["cataphract", a.RUN, 0], ["", 0, 0], ["volgarider", a.RUN, h.BOW], ["", 0, 0], ["cuman", a.STAND, h.BOW], ["", 0, 0], ["cuman", a.RUN, 0]],
			[["camel", a.STAND, h.COLLAR], ["", 0, 0], ["camel", a.WALK, 0], ["", 0, 0], ["camel", a.RUN, h.COLLAR], ["", 0, 0], ["orderknight", a.RUN, 0], ["", 0, 0], ["cataphract", a.STRIKE, 0], ["", 0, 0], ["camel", a.GRAZE, 0]]],
		"beasts": [[["dog", a.STAND, 0], ["dog", a.WALK, 0], ["wolf", a.STAND, 0], ["wolf", a.RUN, 0], ["sheep", a.GRAZE, 0], ["sheep", a.STAND, 0], ["pig", a.WALK, 0], ["pig", a.GRAZE, 0], ["goose", a.WALK, 0], ["goose", a.GRAZE, 0], ["hen", a.WALK, 0], ["hen", a.GRAZE, 0]],
			[["elk", a.WALK, h.COLLAR], ["", 0, 0], ["elk", a.GRAZE, 0], ["", 0, 0], ["cow", a.GRAZE, 0], ["", 0, 0], ["cow", a.STAND, 0], ["", 0, 0], ["crane", a.STAND, 0], ["crane", a.WALK, 0], ["crane", a.GRAZE, 0]]]}[opts.get("set", "folk")]
	for z in rows.size():
		for i: int in rows[z].size():
			var e: Array = rows[z][i]
			if e[0]:
				var at := Vector2(-5.4 + i * 0.98, 2.2 - z * 2.6)
				crowd.add(e[0], Vector3(at.x, 0, at.y), front, 0.3 + i * 0.21, e[1], e[2], i * 5 + z + int(opts.get("dress", "0")), t)
	crowd.finish()
	await gallery()


## A village played by the test plan up to some minute, as the game shows it:  village minute=12 level=1
func village() -> void:
	var tests: Node = load("res://tests/run.gd").new()
	var v := Village.new(int(opts.get("seed", "5")))
	if opts.has("great"):       # the finished hillfort, its great hall so far:  great=1.5 of four stages
		Showcase.fill(v)
		v.time = float(opts.get("minute", "6")) * 60.0
		for s in v.sites:
			if s.has("stage"):
				s.stage = int(float(opts.great))
				s.built = float(opts.great) / 4.0
				s.staffed = s.stage < 4
	else:
		tests.play_year(v, 3, float(opts.get("minute", "12")) * 60.0)
	var w := World.new(v)
	add_child(w)
	if not opts.has("look"):
		add_child(eye(v.land))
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


## Things one looks at from the front; everything else is seen a little from above.
const UPRIGHT := ["fish", "smoked", "fur", "hide", "clothes", "coat", "comb", "bow", "shield", "sword", "spear", "tools", "axe", "banner", "horn", "horse", "idea", "map", "loyalty", "fence", "family", "herbs", "candle", "ermine", "seal", "lock", "hornbow", "sabre", "mail", "lamellar", "horseshoe", "wine", "oil", "skis", "stars", "scythe", "helmet", "lyre", "tally", "sail", "bucket", "warmth", "mantle", "crossbow", "damask", "lance", "icon", "bell", "enamel"]


## Renders the pictures for the buttons from the models of the game into assets/icons:  icons list=fish,bread part=0/4 w=480 h=480
func icons() -> void:
	get_viewport().transparent_bg = true
	get_viewport().msaa_3d = Viewport.MSAA_8X
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.72, 0.76, 0.92)
	env.environment.ambient_light_energy = 0.75
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment.tonemap_exposure = 1.25
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 38, 0)
	sun.light_color = Color(1.0, 0.88, 0.70)
	sun.light_energy = 2.4
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	var names: Array = Data.goods.keys() + Data.buildings.keys() + ["family", "loyalty", "axe", "ice", "idea", "horn", "map", "sled", "cow", "dog", "plough", "skis", "stars", "cradle", "bucket", "scythe", "quern", "helmet", "shoes", "lyre", "tally", "sail", "bridge", "net", "warmth", "crown", "dome", "lance", "crane_wheel", "stonebird"]
	if opts.has("list"):
		names = opts.list.split(",")
	var part: String = opts.get("part", "0/1")
	for n in names.size():
		if n % int(part.get_slice("/", 1)) != int(part.get_slice("/", 0)):
			continue
		var name: String = names[n]
		var things: Array[Node3D] = []
		var box := AABB(Vector3(-0.8, 0.0, -0.4), Vector3(1.6, 1.75, 0.8))
		if name in ["family", "horse", "elk", "cow", "dog", "camel"]:
			var crowd := Crowd.new()
			add_child(crowd)
			crowd.begin(0.0)
			if name != "family":
				crowd.add(name, Vector3.ZERO, Vector2(1.0, 0.55), 0.3, Crowd.Act.WALK, Crowd.Hand.COLLAR if name == "elk" else Crowd.Hand.NOTHING)
				box = AABB(Vector3(-1.3, 0, -0.9), Vector3(2.6, {"horse": 2.1, "cow": 1.9, "elk": 2.9, "camel": 2.6}.get(name, 1.0), 1.8)) if name != "dog" else AABB(Vector3(-0.6, 0, -0.4), Vector3(1.2, 0.9, 0.8))
			else:
				crowd.add("man", Vector3(-0.40, 0, 0), Vector2(0.25, 1), 0, 0, 0, 1)
				crowd.add("woman", Vector3(0.36, 0, 0), Vector2(-0.25, 1), 0, 0, 0, 5)
				crowd.add("child", Vector3(0.0, 0, 0.5), Vector2(0, 1), 0, 0, 0, 2)
			crowd.finish()
			things.append(crowd)
		elif Data.annexes.has(name):
			var k := Kit.new(1)
			var beast := name.trim_prefix("gable_")
			if beast != name:           # its sign, large enough to be seen
				k.beam(Vector3.ZERO, Vector3(0, 0, 0.10), 0.62, Kit.OXBLOOD, 24, Kit.Stuff.PAINT)
				k.beam(Vector3.ZERO, Vector3(0, 0, 0.13), 0.53, Kit.TURQUOISE, 24, Kit.Stuff.PAINT)
				Carpenter.finial(k, Vector3(0, -0.42, 0.18), beast, 0.62, Kit.GOLD)
			var on: String = Data.annexes[name].on[0]
			var shape := k.mesh() if beast != name else Models.annex(on, 1 if name == "turret" else 0, "", name, Data.annexes[name].at[-1])
			var m := put(_above(shape if shape else Models.building(on, 2 if on == "house" else 0, false, "u")) if beast == name else shape, "wood", Vector3.ZERO)
			things.append(m)
			box = m.mesh.get_aabb()
			if name in ["patch", "hives"]:
				for bed: Array in Models.annex_marks(on, 0, "", name, "back", "bed"):
					for i in int(bed[1] / 0.52):
						things.append(put(Plants.small(bed[2]), "plant", bed[0] + Vector3((i - bed[1] / 1.04 + 0.5) * 0.52, 0, 0), i * 1.3))
				box = box.merge(AABB(box.position, Vector3(1, 1.5, 1)))
			elif name == "pen":
				var crowd := Crowd.new()
				add_child(crowd)
				crowd.begin(0.0)
				crowd.add("pig", Vector3(0.9, 0, -4.0), Vector2(-1, -0.4), 0)
				crowd.add("hen", Vector3(-0.4, 0, -4.4), Vector2(1, 0.2), 0)
				crowd.add("hen", Vector3(-1.0, 0, -3.6), Vector2(-1, -0.6), 0)
				crowd.finish()
				things.append(crowd)
		else:
			var m := put(Models.rampart() if name == "rampart" else (Models.building(name) if Data.buildings.get(name, {"shore": true}).get("shore", false) else _above(Models.building(name))), "wood", Vector3.ZERO)
			things.append(m)
			if name == "glider":       # seen in a turn, so that its wings show
				m.basis = Basis(Vector3.BACK, 0.45) * Basis(Vector3.RIGHT, 0.75) * Basis(Vector3.UP, 0.35)
			box = m.transform * m.mesh.get_aabb()
			if name in ["rampart", "earthwall", "plankroad"]:       # three stretches of it
				for x: float in [-2.0, 2.0]:
					things.append(put(m.mesh, "wood", Vector3(x, 0, 0)))
				box = AABB(Vector3(-2.6, 0, -1), Vector3(5.2, {"rampart": 3.4, "earthwall": 2.2, "plankroad": 0.4}[name], 2))
			elif Data.buildings.get(name, {}).get("shore", false):      # without the posts under water
				box = box.intersection(AABB(Vector3(-20, -1.4, -20), Vector3(40, 40, 40)))
			elif name == "orchard":
				var green := ShaderMaterial.new()
				green.shader = preload("res://shaders/plant.gdshader")
				things.append(World.fruit_trees(green))
				add_child(things[-1])
				box.size.y = 4.0
			elif name in ["field", "garden"]:
				for i in 120 if name == "field" else 40:
					var p := Vector3(-5.0 + (i % 12) * 0.9, 0, -4.0 + (i / 12) * 0.9) if name == "field" else Vector3(-2.7 + (i % 8) * 0.65, 0.12, -2.0 + (i / 8) * 0.95)
					things.append(put(Plants.small("rye" if name == "field" else "cabbage"), "plant", p, i * 1.3))
		var look := box.get_center()
		var front := name in UPRIGHT or name.begins_with("gable_")
		var behind := 180.0 if Data.annexes.get(name, {}).get("at", [""])[-1] == "back" and name not in ["patch", "pen", "hives"] else 0.0       # its front looks away from the house
		sun.rotation_degrees.y = 38.0 + behind
		var turn := deg_to_rad((6.0 if front else 28.0) + behind)
		var pitch := deg_to_rad(8.0 if front else 27.0)
		cam.position = look + Vector3(sin(turn) * cos(pitch), sin(pitch), cos(turn) * cos(pitch)) * 40.0
		cam.look_at(look)
		# as large as it goes: the corners of the box are farther out than the thing itself, so the picture is cut to size afterwards
		var reach := 0.0
		for i in 8:
			var p := cam.global_transform.affine_inverse() * box.get_endpoint(i)
			reach = maxf(reach, maxf(absf(p.x), absf(p.y)))
		cam.size = reach * 2.06
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		var used := image.get_used_rect()
		var side := maxi(used.size.x, used.size.y) + 6
		var cut := Image.create(side, side, false, Image.FORMAT_RGBA8)
		cut.blit_rect(image, used, (Vector2i(side, side) - used.size) / 2)
		cut.resize(160, 160, Image.INTERPOLATE_LANCZOS)
		cut.save_png("res://assets/icons/%s.png" % name)
		for t in things:
			t.queue_free()


## The same without what goes deep into the ground.
func _above(mesh: Mesh) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	for i in a[Mesh.ARRAY_VERTEX].size():
		a[Mesh.ARRAY_VERTEX][i].y = maxf(a[Mesh.ARRAY_VERTEX][i].y, -0.10)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _held(at: Vector2) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.position = at
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	return e


## The game with its surface:  game minute=12 do=tower|fence|chop|pick:store|muster|menu:settings|page:learn lang=en
## At an old place:  game visit=60 place=shore|stone_head|dragon_swamp
## Either played by the test plan up to some minute, or a saved realm:  game load=file
func game() -> void:
	Game.settings.language = opts.get("lang", "de")
	Game.settings.size = float(opts.get("size", "1"))
	Game.settings.quality = opts.get("quality", "high")
	Game.settings.cozy = opts.has("cozy")
	Game.apply()
	var r: Realm = load("res://tests/run.gd").opened(opts.load) if opts.has("load") else Realm.begin(int(opts.get("seed", "5")), opts.has("cozy"), opts.has("settled"))
	if opts.has("town"):
		r.visit_town(opts.town)
	var tests: Node = load("res://tests/run.gd").new()
	if opts.has("prince"):     # a whole town of the third age, with so many families and all its great works
		r = Realm.begin(int(opts.get("seed", "8")))
		r.age = 3
		for id: String in Data.inventions:
			r.known[id] = true
		var town := r.home()
		town.time = 5.0 * 1200.0 + float(opts.get("clock", "7")) * 60.0
		town.visit = {}
		town.raid = {}
		Steward.raise(town, 2, ["store", "sawpit", "carpenter", "highfort", "greathall", "suntower", "dragonyard", "birdship", "harbour"])
		Steward.raise(town, int(opts.prince), ["thing", "temple", "market", "tallhouse", "stable", "smithy", "weaver", "boyarcourt", "barracks", "falconer", "elkyard", "chancery", "tollhouse", "ramyard", "dyer", "potter", "pilehouse", "pier", "sturgeon", "woodcutter", "field", "field", "garden", "orchard", "tower", "idol", "well"])
		for s in town.sites.filter(func(o: Dictionary) -> bool: return o.has("stage")):
			s.stage = 4
			s.staffed = false
			s.waiting = false
		tests.stock_up(r)
		Showcase.extend(town)
		for i in 16:            # and what it puts in the way of riders, out in the west
			town.build("earthwall", Land.cell(Vector2(-58, -6)) + Vector2i(0, i))
			for k in 3:
				town.build("caltrops", Land.cell(Vector2(-66, -6)) + Vector2i(k, i))
		for o in town.sites:
			o.built = 1.0
		if opts.has("list"):
			print(town.sites.map(func(s: Dictionary) -> String: return "%s %s" % [s.type, Village.middle(s)] if s.type != "house" else "").filter(func(t: String) -> bool: return t != ""))
	if opts.has("king"):       # a whole town of the fourth age behind walls of stone:  king=60 faith=greek|old|rome|islam|jewish siege=30
		r = _kingdom(tests)
	var v := r.place()
	if opts.has("siege"):      # knights have come out of the south so many seconds ago
		Showcase._clear(v, Rect2i(Land.cell(Village.FIRE) + Vector2i(-34, 36), Vector2i(68, 44)))
		v.raid = {"side": 1, "by": "franks", "band": {"order": 16, "footman": 24, "crossfoe": 16, "foeram": 2, "foeengine": 2}, "way": "land", "at": v.clock() + 46.0, "from": Vector2(float(opts.get("fx", "12")), float(opts.get("fz", "190")))}
		v.stock.merge({"crossbow": 8, "mail": 20, "sword": 12, "horse": 12, "lance": 4, "lamellar": 8, "greekfire": 6, "engine": 1, "glider": 1}, true)
		for i in int((46.0 + float(opts.siege)) * 10.0):
			if i == 500:
				v.battle.let_captain_lead()
			r.tick(0.1)
	if float(opts.get("minute", "0")) > 0.0:
		tests.play_year(v, 3, float(opts.minute) * 60.0)
	elif opts.has("march"):     # in the open field against these people, so many seconds into the battle
		if not Data.peoples.has(opts.march):      # or before the fort of a tribe:  march=owl
			r = tests.prince(8)
			v = r.home()
			v.time = 5.0 * 1200.0 + float(opts.get("clock", "7")) * 60.0
			v.families = int(opts.get("families", "40"))
			v.raid = {}
			tests.stock_up(r)
			v.stock.merge({"ram": 2, "lamellar": 4, "mail": 4, "hornbow": 4, "sword": 4, "axe": 8, "horse": 12}, true)
		v.stock.spear = v.stock.get("spear", 0) + 30
		v.stock.shield = v.stock.get("shield", 0) + 30
		r.march(v, opts.march)
		v = r.place()
		while not v.battle.raiding():
			r.tick(0.1)
		v.battle.let_captain_lead()
		for i in int(float(opts.get("raid", "20")) * 10.0):
			r.tick(0.1)
	elif opts.has("visit"):     # at the old sanctuary, so many seconds after the first cut; offer=1 with the offering brought
		v.time = float(opts.get("clock", "8")) * 60.0
		var at: String = opts.get("place", "shore")      # or seconds into the watch at stone_head, into the hunt in the dragon_swamp
		r.parties.append({"kind": "explorers", "to": at, "there": true, "left": 0.0, "whole": 1.0, "load": {}, "from": "home", "families": 0})
		if not opts.has("film") or opts.has("gift"):
			r.deeds["seen." + at] = true
		r.go_along()
		v = r.place()
		if v.trial:
			v.trial.led = not opts.has("idle")
		else:
			v.order_chop(Play.trail(Land.cell(v.foot_of_hill()), Land.cell(v.land.hill)))
		for i in int(float(opts.visit) * 10.0):
			r.tick(0.1)
		if opts.has("offer"):
			v.bring_offering()
			for i in 90:
				r.tick(0.1)
	elif opts.has("raid"):      # so many seconds into the attack
		tests.play_year(v, 3, v.raid_at + float(opts.raid))
	elif opts.has("trek"):      # far from home:  trek=march way=0.4 sleds=5 at=camp|wolves|ice|stranger|gate|sunrise storm=1 clock=seconds
		r = tests.trek(int(opts.get("sleds", "5")), 1)
		var t: Trek = r.field.trial
		t.march = int(opts.trek)
		t.night = t.march + 2
		for i: int in Trek.MEETS:
			if i < t.march or i == t.march and opts.has("met"):
				t.gave[Trek.MEETS[i]] = opts.get("met", "1") == "1"
		if t.stage() > 0:
			r.omens._next_land(t.stage(), t.save())
			t = r.field.trial
		t.way = float(opts.get("way", "0"))
		t.storm = opts.has("storm")
		t.phase = opts.get("at", "march" if t.way > 0.0 else "camp")
		if t.phase == "sunrise":
			t.phase = "gate"
			t.decide(true)
			t.clock = float(opts.get("clock", "20"))
		t._set_sun()
		opts.erase("clock")
		v = r.place()
	elif opts.has("song"):
		r = tests.prince(8)
		r.omens._show("stone", r.home())
		r.omens.answer("give")
		v = r.place()
	tests.free()
	if opts.has("clock") and not opts.has("visit"):      # shows a saved town at another minute of its year
		v.time = v.year() * 1200.0 + float(opts.clock) * 60.0
	if opts.has("stars"):
		for id: String in Omens.SIGNS.slice(0, int(opts.stars)):
			r.omens.wake(id)
	if opts.has("omen"):
		r.omens._show(opts.omen, v)
		r.omens.now.until -= float(opts.get("since", "0"))       # seconds it has been there
	if opts.has("trader"):     # somebody came to trade so many seconds ago:  trader=finns since=40
		v.visit = {"by": opts.trader, "minute": (v.clock() - float(opts.get("since", "40"))) / 60.0, "sells": r._wares(v, opts.trader)}
		v.done.merge({"trader": true, "trader_here": true, "docked": true}, true)
	# buildings more, turned so many quarters, with a size of their own, or walls from here to there:  put=sungate,12,30,1;field:12x9,-20,40;fence,-20,30,20,30
	for order: String in opts.get("put", "").split(";", false):
		var w := order.split(",")
		var type := w[0].get_slice(":", 0)
		var at := Land.cell(Vector2(float(w[1]), float(w[2])))
		r.known[Data.buildings[type].get("needs", "clearing")] = true
		v.stock.merge({"wood": 400, "planks": 400, "iron": 40, "clay": 200, "tools": 20}, true)
		if Village.is_wall(type):
			var to := Land.cell(Vector2(float(w[3]), float(w[4])))
			var line := Play.trail(at, to)
			if Village.is_road(type):      # round whatever stands there
				line = v.land.walkers.get_id_path(v.land.open_cell(v.land.walkers, at), v.land.open_cell(v.land.walkers, to))
			print("put ", type, " ", line.map(func(c: Vector2i) -> bool: return v.build(type, c)).count(true))
			continue
		var place := [at, int(w[3]) if w.size() > 3 else 0]
		if Data.buildings[type].has("joins") and v.wall_place(type, Land.centre(at)):
			place = v.wall_place(type, Land.centre(at))
		if ":" in w[0]:
			var own := w[0].get_slice(":", 1).split("x")
			place.append(Vector2i(int(own[0]), int(own[1])))
		for c in v.land.trees_near(Land.cell(Land.centre(place[0]) + Vector2(Village.size_of(type, place[1], place[2] if place.size() > 2 else Vector2i.ZERO))), 24.0):
			v.land.fell(c)
		print("put ", type, " ", place, " ", v.why_not.callv([type] + place))
		if v.build.callv([type] + place):
			v.sites[-1].built = 1.0
	if opts.has("fate"):       # a fort of others has fallen
		r.abroad.fate = opts.fate
	if opts.has("request"):    # somebody stands in the hall
		r.court.request = {"id": opts.request, "who": "Vesna", "until": r.now() + 200.0}
	if opts.has("rapids"):     # the ships are stopped on their way
		v.time = v.year() * 1200.0 + 300.0
		v.stock.merge({"honey": 60, "fur": 30, "amber": 12}, true)
		r.known.merge({"ships": true})
		r.abroad.sail({"honey": 20, "fur": 12, "amber": 8}, 8)
		r.demand = {"by": "pechenegs", "town": v.plot, "takes": {"honey": 7, "fur": 4, "amber": 3}, "until": r.now() + 110.0, "bargained": true, "voyage": true}
	if opts.has("flight"):     # somebody is up there on wings and has so many seconds left
		v.flight = float(opts.flight)
	if opts.has("feast"):      # the people dance
		v.feasting = 60.0
	if opts.has("crop"):       # every field bears this:  crop=woad ripe=1
		for s in v.sites.filter(func(o: Dictionary) -> bool: return o.type == "field"):
			s.merge({"crop": opts.crop, "sown": v.time - float(opts.get("ripe", "1")) * float(Data.buildings.field.ripens_minutes) * 60.0}, true)
	if opts.has("grown"):      # every house has something built on
		Showcase.extend(v)
	var p := Play.new(r)
	add_child(p)
	p.world.ways.at_once = true
	if opts.has("bare"):       # without the surface
		p.hud.hide()
	if opts.has("flat"):       # nothing but the surface, which is quick
		get_viewport().disable_3d = true
	if opts.get("at", "") == "sunrise":
		p.see_it_rise()
	elif opts.has("omen"):
		p.look_at_it()
	for key: String in ["far", "turn", "tilt"]:
		if opts.has(key):
			p.eye.set(key, float(opts[key]))
	if opts.has("top"):        # up by the old stones
		p.eye.spot = v.land.hill
	if opts.has("x"):
		p.eye.spot = Vector2(float(opts.x), float(opts.z))
	p.eye.place()
	if opts.has("climb"):      # so far up the golden mountain
		p.world.trial.climb = float(opts.climb)
		p.world.trial.fire = float(opts.get("fire", "1"))
	if opts.has("stand"):      # the camera anywhere, looking anywhere:  stand=x,y,z,x,y,z
		var n := Array(opts.stand.split(",")).map(func(f: String) -> float: return float(f))
		p.eye.set_process(false)
		p.eye.stand(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]))
	for i in int(opts.get("lead", "0")):
		if v.over == "":
			v.tick(0.05)
		p.world.folk.move(0.05, p.world.light.stars > 0.35)
	var mouse := Vector2(float(opts.get("mx", "960")), float(opts.get("my", "420")))
	var what: String = opts.get("do", "")
	if what in Data.buildings:
		p.take_building(what)
	elif what == "chop":
		p.take_tool(Play.Tool.CHOP)
	elif what.begins_with("pick:"):
		p.pick(v.sites.filter(func(s: Dictionary) -> bool: return s.type == what.get_slice(":", 1))[0] if what != "pick:hearth" else Play.FIRE_SITE)
		if what.get_slice_count(":") > 2:       # with something to build on in the hand:  do=pick:house:wing
			p.add_to(what.get_slice(":", 2))
	elif what == "muster":
		p.muster()
	elif what == "work":
		p.hud._work.show()
	elif what.begins_with("menu:"):
		p.open_menu()
		p.menu.open(what.get_slice(":", 1))
	elif what.begins_with("page:"):
		p.open_page(what.get_slice(":", 1))
	if opts.has("film"):       # the film at an old place, after so many seconds:  film=3,10,18 gift=1
		if p.film == null:
			p.show_film(Film.gift(p) if opts.has("gift") else Film.arrival(p))
		p.film.set_process(false)
		for second: String in opts.film.split(","):
			p.film._at = 0
			p.film._time = float(second)
			while p.film._time > float(p.film.shots[p.film._at].s):
				p.film._time -= float(p.film.shots[p.film._at].s)
				p.film._at += 1
			p.film._show()
			await snap("_" + second, 4)
		return
	get_viewport().warp_mouse(mouse)
	if opts.has("drag"):       # drag=x1,y1 to mx,my on the screen, button still held
		p._left = true
		var from: PackedStringArray = opts.drag.split(",")
		p._left_from = Vector2(float(from[0]), float(from[1])) * get_window().content_scale_factor
		p._left_ground = p.eye.ground_at(p._left_from)
		Input.parse_input_event(_held(p._left_from))
	if opts.has("news"):
		for key: String in opts.news.split(","):
			p._on_said(key, {"n": 6, "side": "east", "furs": 8, "iron": 10, "left": 3, "by": "people.avars", "what": "inv.bows", "law": "law.fair_day"}, Vector2.ZERO)
	if opts.has("end"):
		v.battle.disband()
		v.battle.phase = ""
		v.stock.wood = 200
		if opts.end == "lost":
			v.hearth = 0.0
			for h in v.sites:
				if h.type == "house":
					h.fire = 0.0
		if opts.end == "won":
			p._show_ending(true)
		else:
			v._fall()
	Engine.time_scale = float(opts.get("haste", "1"))
	RenderingServer.render_loop_enabled = false     # waiting needs no pictures
	await get_tree().create_timer(float(opts.get("wait", "1.0"))).timeout
	if opts.has("follow"):
		p.eye.go(p._centre(v.battle.alive(opts.follow)) if opts.follow != "dragon" else v.trial.pos)
		p.eye.place()
	if opts.has("flight"):     # seen from behind and above
		p.eye.set_process(false)
		p.eye.stand(p.world._wings.position + p.world._wings.basis * Vector3(3.0, 3.5, -9.0), p.world._wings.position)
	if opts.has("bare"):
		p.selected.clear()
	RenderingServer.render_loop_enabled = true
	InventionTree._zoom = float(opts.get("zoom", "0.9"))
	for page: String in opts.get("pages", "").split(",", false):       # several of them in one go:  pages=goals,learn:bows,stores:_flowing:_good.rye
		p.open_page(page.get_slice(":", 0))
		for part: String in page.split(":").slice(1):
			if part.begins_with("_"):
				p.menu.set(part.get_slice(".", 0), part.get_slice(".", 1) if "." in part else true)
			else:
				p.menu._chosen = part
		p.menu.open(page.get_slice(":", 0))
		await snap("_" + page.replace(":", "-"), 3)
	if not opts.has("pages"):
		await snap("", 3)


func _kingdom(tests: Node) -> Realm:
	var r := Realm.begin(int(opts.get("seed", "8")))
	r.age = 4
	r.crown.faith = opts.get("faith", "greek")
	for id: String in Data.inventions:
		if Data.inventions[id].get("faith", r.crown.faith) == r.crown.faith:
			r.known[id] = true
	var town := r.home()
	town.time = 5.0 * 1200.0 + 7.0 * 60.0       # no stone is laid in winter, so the clock asked for is set afterwards
	town.visit = {}
	town.raid = {}
	tests.stock_up(r)
	for good: String in town.stock:
		town.stock[good] = 9999
	Showcase.ring(town)
	var great: Array = [{"greek": "cathedral", "old": "greattemple", "rome": "minster", "islam": "grandmosque", "jewish": "academy"}[r.crown.faith], "goldpalace", "stoneharbour", "citadel", "observatory"]
	var house: String = {"greek": "church", "old": "temple", "rome": "kirk", "islam": "mosque", "jewish": "synagogue"}[r.crown.faith]
	Steward.raise(town, 2, ["store", "sawpit", "carpenter", "greathall"] + great, false)
	Steward.raise(town, int(opts.king) * 3 / 5, ["fountain", "market", house] + ["stonehouse", "stonehouse", "tallhouse"].duplicate() + ["mint", "school", "hospital", "windtower", "tradehouse", "caravanserai", "scribe", "stonehouse", "stonehouse", "bellfounder", "glassworks", "courttailor", "enameller", "barracks", "firehouse", "lodge", "stonehouse", house,
		"picklecellar", "wingmaker", "stable", "brickyard", "limekiln", "quarry", "sandpit", "windmill", "fishpond", "mine", "hammermill", "fullingmill", "pier", "pier", "field", "field", "field", "field", "garden", "orchard"] + (["monastery", "iconpainter"] if r.crown.faith == "greek" else []), false)
	for s in town.sites.filter(func(o: Dictionary) -> bool: return o.has("stage")):
		s.stage = 4
		s.staffed = false
		s.waiting = false
	Showcase.extend(town)
	tests.stock_up(r)
	if opts.has("unchosen"):        # the envoys are still waiting
		r.crown.faith = ""
	if opts.has("form"):            # crowned three years ago:  form=republic taxes=usual volga=trade
		r.crown.form = opts.form
		r.crown.crowned = r.year() - 3
		r.crown.judged = r.crown.crowned
		r.crown.level = opts.get("taxes", "usual")
		r.crown.volga = opts.get("volga", "")
		r.crown.piety = 62.0
	r._sum()
	if opts.has("list"):
		print(town.sites.map(func(s: Dictionary) -> String: return "%s %s" % [s.type, Village.middle(s)] if s.type != "house" else "").filter(func(t: String) -> bool: return t != ""))
	return r


## The outline of an elk as a soft white shape, for the sky and the ice.
func elk() -> void:
	get_viewport().transparent_bg = true
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(20, 1.62, -0.25)
	cam.rotation.y = PI / 2
	cam.size = 3.9
	add_child(cam)
	var crowd := Crowd.new()
	add_child(crowd)
	crowd.begin(0.0)
	crowd.add("elk", Vector3.ZERO, Vector2(0, -1), 0.6, Crowd.Act.STAND)
	crowd.finish()
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(opts.out)


## The loading screen on its way, or a page of the title menu in front of it:  loading share=0.6 step=forest title=town.home n=2 · loading page=controls press=pause
func loading() -> void:
	Game.settings.language = opts.get("lang", "de")
	Game.settings.size = float(opts.get("size", "1.0"))
	Game.apply()
	Loading._last = int(opts.get("n", "0"))
	var screen := Loading.new(opts.get("title", ""))
	if opts.has("n"):
		screen._picture.texture = load("res://assets/loading/%s.webp" % Loading.PICTURES[int(opts.n)])
	add_child(screen)
	screen.step(float(opts.get("share", "0.6")), opts.get("step", "forest"))
	if opts.has("page"):
		var front := CanvasLayer.new()
		front.layer = 101
		var menu := Menu.new()
		add_child(front)
		front.add_child(menu)
		menu._waiting = opts.get("press", "")
		menu.open(opts.page)
	await get_tree().create_timer(1.5).timeout
	await snap()


## A scene of its own:  scene file=title wait=2 page=new
func scene() -> void:
	Game.settings.language = opts.get("lang", "de")
	Game.apply()
	var n: Node = load("res://src/%s.gd" % opts.file).new()
	for key: String in opts:
		if key in n:
			n.set(key, float(opts[key]) if opts[key].is_valid_float() else opts[key])
	add_child(n)
	if opts.has("bare"):
		for layer: CanvasLayer in n.find_children("*", "CanvasLayer", true, false):
			layer.hide()
	Engine.time_scale = float(opts.get("haste", "1"))
	if opts.has("page"):
		(n.find_children("*", "Menu", true, false)[0] as Menu).open(opts.page)
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(float(opts.get("wait", "1.0"))).timeout
	RenderingServer.render_loop_enabled = true
	if opts.has("weigh"):
		Engine.time_scale = 0.0
		await weigh(n)
	await snap("", 4)
