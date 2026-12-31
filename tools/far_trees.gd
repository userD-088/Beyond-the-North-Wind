extends SceneTree
## Photographs every tree of the game from eight sides and three heights; far_trees.py makes the sheets of it.
##   for mode in 0 1 2: godot --path . -s tools/far_trees.gd -- <folder> <mode>     (needs a graphics driver)

const FRAME := Vector2i(192, 256)
const FINE := 2


func _init() -> void:
	run.call_deferred()


func run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var mode := int(OS.get_cmdline_user_args()[1])     # 0 colours, 1 forms, 2 how much light gets in
	preload("res://tests/soft.gd").unpack()
	var plain := FileAccess.get_file_as_string("res://shaders/plant.gdshader").replace("#include \"", "#include \"res://shaders/").replace("alpha_to_coverage, diffuse_lambert_wrap, specular_schlick_ggx", "unshaded")
	plain = plain.replace("c = turned(c, what.y, own, twig);", "").replace("c = needles(c, own, twig);", "").replace("ALPHA_ANTIALIASING_EDGE = 0.13;", "").replace("ALPHA_TEXTURE_COORDINATE = vec2(0.0);", "")
	var end := plain.rfind("}")
	var colours := Shader.new()
	colours.code = plain
	var forms := Shader.new()
	# stored as it is: undo the curve that the screen will put on it
	forms.code = plain.left(end) + "\n\tvec3 seen = vec3(NORMAL.xy * 0.5 + 0.5, what.x > 1 ? 1.0 : 0.0);\n\tif (deep_out) { seen = vec3(COLOR.a); }\n\tALBEDO = mix(seen / 12.92, pow((seen + 0.055) / 1.055, vec3(2.4)), step(0.04045, seen));\n}"
	forms.code = forms.code.replace("uniform vec2 span", "uniform bool deep_out = false;\nuniform vec2 span")
	var view := SubViewport.new()
	view.size = Vector2i(FRAME.x * 8, FRAME.y) * FINE
	view.transparent_bg = true
	view.anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 200.0
	view.add_child(camera)
	var material := ShaderMaterial.new()
	material.shader = colours if mode == 0 else forms
	material.set_shader_parameter("deep_out", mode == 2)
	var layer := 0
	for which in Plants.LOOKS.size():
		var tall: float = Plants.TALL[which]
		var trees: Array[MeshInstance3D] = []
		for i in 8:
			var m := MeshInstance3D.new()
			m.mesh = Plants.tree(which)
			m.material_override = material
			view.add_child(m)
			trees.append(m)
		camera.size = tall
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		for state in 1 if Plants.leaf_of(which) == Plants.Leaf.NONE else 2:
			RenderingServer.global_shader_parameter_set("leaf_amount", 1.0 - state)
			for high in 3:
				var pitch := deg_to_rad(8.0 + 24.0 * high)
				var back := Vector3(0, sin(pitch), cos(pitch))
				for i in 8:
					trees[i].transform = Transform3D(Basis(Vector3.UP, -i * TAU / 8.0), Vector3((i - 3.5) * tall * 0.75, 0, 0))
				var middle := Vector3(0, tall * 0.5 - 0.5, 0)
				camera.transform = Transform3D(Basis.looking_at(-back), middle + back * 80.0)
				view.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
				view.get_texture().get_image().save_png("%s/t_%d_%d_%d.png" % [out, layer, high, mode])
			layer += 1
		for m in trees:
			m.queue_free()
	print("layers ", layer)
	quit()
