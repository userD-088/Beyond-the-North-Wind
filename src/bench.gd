extends Node3D
## The stress test: 500 houses and 800 figures at once, and the same town once more as the seat of a king. Flies over them and
## measures how fast the pictures come.
## It measures the drawing, not the rules: a battle of 800 is still to be written.

const HOUSES := 500
const FIGURES := 800
const SECONDS := 15.0
const SCENES := [["summer", 10.2, 60], ["battle", 17.8, 30], ["far", 10.2, 60], ["kingdom", 10.2, 60]]   # name, minute of the year, pictures per second wanted
## What stands in the town of the king, mixed up, and his great works with the place they take up.
const STONE := ["stonehouse", "tallhouse", "stonehouse", "clanhouse", "house", "stonehouse", "tallhouse", "scribe", "stonehouse", "house", "stonehouse", "tallhouse", "mint", "stonehouse", "clanhouse", "courttailor", "stonehouse", "tallhouse", "glassworks", "church"]
const GREAT := [["cathedral", Vector2(0, 4)], ["goldpalace", Vector2(-56, 30)], ["citadel", Vector2(52, 2)]]

var seconds := SECONDS
var auto := 0.0                  # starts by itself, for checks
var _land := Land.new(3)
var _light: Daylight
var _towns: Array[Node3D] = []       # of a prince, of a king
var _crowd: Crowd
var _camera := Camera3D.new()
var _scene := -1
var _time := 0.0
var _frames: Array[PackedFloat32Array] = []
var _costs: Array[Vector3] = []      # of every scene, sums: ms of the graphics card, ms of the processor, million triangles
var _last := 0
var _box := PanelContainer.new()
var _count := Look.label("", 22, Look.CREAM, true)
var _walkers: Array[Array] = []
var _report := ""


func _ready() -> void:
	_camera.fov = 40.0
	_camera.far = 2600.0
	add_child(_camera)
	_camera.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	_box.theme = Look.theme()
	layer.add_child(_box)
	_say([Look.title("menu.bench", 34), Look.note("bench.text", 560, 21), Look.row([Look.button("bench.start", _start), Look.button("menu.back", Game.open_title)], 10)])
	if auto > 0.0:
		_start()


func _say(what: Array) -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_box.add_child(Look.column(what, 14))
	_box.size = Vector2.ZERO
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER if _scene < 0 else Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 20)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BOTH if _scene < 0 else Control.GROW_DIRECTION_END


func _start() -> void:
	_say([Look.label("bench.building", 24)])
	for i in 3:
		await get_tree().process_frame
	if _light == null:
		_build()
	_frames.assign(SCENES.map(func(_s: Array) -> PackedFloat32Array: return PackedFloat32Array()))
	_costs.assign(SCENES.map(func(_s: Array) -> Vector3: return Vector3.ZERO))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_scene = 0
	_time = -1.5             # the first pictures still compile shaders
	_say([_count])


func _exit_tree() -> void:
	Daylight.reach = Daylight.USUAL
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)


# --- the town ----------------------------------------------------------------

func _build() -> void:
	for i in Land.N * Land.N:      # the town stands in a clearing, with a tree here and there
		if _land.trees[i] != Land.Plant.NONE and i % 23 != 0 and Land.centre(Vector2i(i % Land.N, i / Land.N)).distance_to(Vector2(0, 40)) < 178.0:
			_land.trees[i] = Land.Plant.NONE
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://shaders/wood.gdshader")
	var scenery := Scenery.new(_land)
	scenery.lay()
	add_child(scenery)
	_light = Daylight.new()
	add_child(_light)
	_crowd = Crowd.new({"man": FIGURES, "woman": FIGURES / 3, "child": FIGURES / 6, "horse": FIGURES / 2})
	add_child(_crowd)
	var spots: Array[Vector2] = []
	for y in range(-13, 16):
		for x in range(-15, 16):
			var p := Vector2(x * 12.2 + (3.0 if y % 2 else 0.0), y * 13.4 + sin(x * 0.7) * 2.0)
			if _land.shore(p.x, p.y) > 9.0 and _land.rise(Rect2i(Land.cell(p) - Vector2i(2, 2), Vector2i(4, 4))) < Village.STEEPEST:
				spots.append(p)
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(Vector2(0, 20)) < b.distance_squared_to(Vector2(0, 20)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var kinds := range(HOUSES).map(func(i: int) -> String: return "house" if i % 7 else ["bakery", "smithy", "store", "tower", "hunter", "weaver", "potter", "brewery", "clanhouse"][(i / 7) % 9])
	_towns = [_settle(spots, kinds, wood, rng), null]
	var free: Array[Vector2] = spots.filter(func(p: Vector2) -> bool: return GREAT.all(func(g: Array) -> bool: return p.distance_to(g[1]) > Village.size_of(g[0], 0).x * Land.CELL * 0.5 + 9.0))
	_towns[1] = _settle(free, range(mini(HOUSES, free.size())).map(func(i: int) -> String: return STONE[i * 7 % STONE.size()]), wood, rng)
	for g: Array in GREAT:
		var m := World.stand(g[0], 0, wood, [])
		m.position = _land.ground(g[1])
		_towns[1].add_child(m)
	for i in FIGURES:       # everyone walks up and down a lane of their own
		var home := spots[rng.randi() % HOUSES]
		var along := Vector2.RIGHT if i % 2 else Vector2.DOWN
		_walkers.append([home + along.orthogonal() * 6.1 + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)), along, rng.randf_range(10.0, 26.0), rng.randf_range(1.2, 1.9), rng.randf() * 100.0, rng.randi() % 240])


## A town of these buildings with its lights and its smoke.
func _settle(spots: Array[Vector2], kinds: Array, wood: ShaderMaterial, rng: RandomNumberGenerator) -> Node3D:
	var town := Node3D.new()
	add_child(town)
	var smokes := MultiMesh.new()
	smokes.transform_format = MultiMesh.TRANSFORM_3D
	smokes.use_custom_data = true
	smokes.mesh = QuadMesh.new()
	smokes.instance_count = kinds.size() * 5
	for i in kinds.size():
		var kind: String = kinds[i]
		var lived_in: bool = Data.buildings[kind].has("homes")
		var add := []
		if kind == "house":
			for a: Array in [[3, "wing", "left"], [4, "gable_deer", "gable"], [5, "woodshed", "right"], [6, "loft", "roof"]]:
				if i % int(a[0]) == 0:
					add.append({"id": a[1], "at": a[2]})
		var m := World.stand(kind, Models.variant(kind, i), wood, add)
		m.position = _land.ground(spots[i])
		m.rotation.y = (rng.randi() % 4) * PI / 2 + rng.randf_range(-0.1, 0.1)
		town.add_child(m)
		if lived_in:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.56, 0.24)
			l.omni_range = 8.5
			l.light_energy = 1.7
			l.distance_fade_enabled = true
			l.distance_fade_begin = 130.0
			l.distance_fade_length = 40.0
			l.position = Vector3(0, 1.7, 4.2)
			m.add_child(l)
		var chimney: Vector3 = Models.marks("house", "smoke", i % Models.HOUSES)[0][0]
		if kind in ["stonehouse", "tallhouse"]:
			chimney.y += 7.0
		for k in 5:
			smokes.set_instance_transform(i * 5 + k, Transform3D(Basis.IDENTITY, m.transform * chimney))
			smokes.set_instance_custom_data(i * 5 + k, Color(k / 5.0 + i * 0.137, 7.0, 1.9, 0.42 if lived_in else 0.0))
	var smoke := MultiMeshInstance3D.new()
	smoke.multimesh = smokes
	smoke.material_override = ShaderMaterial.new()
	smoke.material_override.shader = preload("res://shaders/smoke.gdshader")
	town.add_child(smoke)
	return town


# --- each frame --------------------------------------------------------------

func _process(dt: float) -> void:
	if _scene < 0 or _light == null:
		return
	var now := Time.get_ticks_usec()
	if _time > 0.0 and _last > 0:
		_frames[_scene].append((now - _last) / 1000.0)
		var view := get_viewport().get_viewport_rid()
		_costs[_scene] += Vector3(RenderingServer.viewport_get_measured_render_time_gpu(view),
			RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu() + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6)
	_last = now
	_time += dt
	_count.text = Game.say("bench.running", {"n": ceili((SCENES.size() - _scene) * seconds - maxf(_time, 0.0))})
	_light.show_minute(SCENES[_scene][1])
	_towns[0].visible = SCENES[_scene][0] != "kingdom"
	_towns[1].visible = not _towns[0].visible
	var u := clampf(_time / seconds, 0.0, 1.0)
	_crowd.cold = _scene == 1
	_crowd.begin(dt)
	if _scene != 1:
		_walk(_time)
	if _scene == 2:      # as far out and as flat as the player can go
		var back := Vector2.DOWN.rotated(lerpf(-0.9, 0.9, u))
		_camera.look_at_from_position(Vector3(back.x * 395.0, 145.0, back.y * 395.0), Vector3(0, 0, 10))
	elif _scene != 1:
		var a := lerpf(-2.5, 0.9, u)
		var at := Vector3(sin(a) * lerpf(150, 60, u), 0, 20.0 + cos(a) * lerpf(120, 70, u))
		at.y = _land.height(at.x, at.z) + lerpf(62.0, 16.0, smoothstep(0.0, 0.7, u))
		_camera.look_at_from_position(at, Vector3(0, 0, 10))
	else:
		_fight(_time)
		var x := lerpf(-120.0, 60.0, u)
		_camera.look_at_from_position(Vector3(x, 15.0 + 12.0 * sin(u * PI), _land.river_z(x) + 27.0), Vector3(x + 44.0, 0, _land.river_z(x + 44.0) - 2.0))
	Daylight.reach = Eye.FARTHEST if _scene == 2 else Daylight.USUAL
	RenderingServer.global_shader_parameter_set("eye_spot", _camera.position - _camera.basis.z * 40.0)
	_crowd.finish()
	if _time >= seconds:
		_scene += 1
		_time = -1.5
		if _scene >= SCENES.size():
			_scene = -1
			_finish()


func _walk(t: float) -> void:
	for w in _walkers:
		var way: float = w[2]
		var far := fmod(t * w[3] + w[4], way * 2.0)
		var back := far > way
		var p: Vector2 = w[0] + (w[1] as Vector2) * ((way * 2.0 - far if back else far) - way * 0.5)
		_crowd.add(["man", "woman", "man", "man", "woman", "child"][w[5] % 6], _land.ground(p), -w[1] if back else w[1], t * w[3] + w[4], Crowd.Act.WALK, Crowd.Hand.SACK if w[5] % 6 == 3 else Crowd.Hand.NOTHING, w[5])


## Twenty warbands on each side clash on the ice, fall back and come again.
func _fight(t: float) -> void:
	for i in FIGURES:
		var band := i / 40
		var k := i % 40
		var x := -118.0 + band * 12.4 + (k % 10) * 1.05
		var wave := 0.5 + 0.5 * sin(t * 0.55 + band * 0.9)
		if k < 20:
			var p := Vector2(x, _land.river_z(x) + 4.0 + (k / 10) * 1.2)
			_crowd.add("warrior", _land.ground(p), Vector2.UP, 0.0, Crowd.Act.STRIKE if wave > 0.8 else Crowd.Act.BRACE, Crowd.Hand.SPEAR, i, fmod(t * 0.5 + k * 0.13, 1.0))
		else:
			var p := Vector2(x + (k % 2) * 0.6, _land.river_z(x) + 1.4 - (1.0 - wave) * 13.0 - (k / 10 - 2) * 2.8)
			_crowd.add("rider", _land.ground(p), Vector2.DOWN if cos(t * 0.55 + band * 0.9) > -0.2 else Vector2.UP, t * 7.0 + k * 0.9, Crowd.Act.STRIKE if wave > 0.9 else Crowd.Act.RUN, Crowd.Hand.NOTHING, i, fmod(t * 0.5 + k * 0.17, 1.0))


# --- the result --------------------------------------------------------------

## Average and the mean of the slowest hundredth, both in pictures per second.
static func rate(ms: PackedFloat32Array) -> Vector2:
	if ms.is_empty():
		return Vector2.ZERO
	var sorted := ms.duplicate()
	sorted.sort()
	var worst := sorted.slice(sorted.size() - maxi(sorted.size() / 100, 1))
	var sum := func(list: PackedFloat32Array) -> float: return Array(list).reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	return Vector2(1000.0 * ms.size() / sum.call(ms), 1000.0 * worst.size() / sum.call(worst))


func _finish() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	var table := GridContainer.new()
	table.columns = 5
	table.add_theme_constant_override("h_separation", 30)
	table.add_theme_constant_override("v_separation", 10)
	for head: String in ["", "bench.average", "bench.low", "", ""]:
		table.add_child(Look.label(tr(head) if head != "" else "", 18, Look.DIM))
	_report = "%s\n%s\n" % [tr("title") + ", " + tr("menu.bench") + " " + str(ProjectSettings.get_setting("application/config/version")),
		Game.say("bench.card", {"gpu": RenderingServer.get_video_adapter_name(), "size": "%d × %d" % [get_window().size.x, get_window().size.y], "quality": tr("quality." + Game.settings.quality)})]
	for i in SCENES.size():
		var r := rate(_frames[i])
		var reached: bool = (r.y if i == 1 else r.x) >= float(SCENES[i][2])
		var cells := [tr("bench.scene." + SCENES[i][0]), Game.say("bench.fps", {"n": roundi(r.x)}), Game.say("bench.fps", {"n": roundi(r.y)}), Game.say("bench.goal." + SCENES[i][0], {"n": SCENES[i][2]}), tr("bench.good" if reached else "bench.bad")]
		for k in cells.size():
			table.add_child(Look.label(cells[k], 21, (Look.GREEN if reached else Look.ALARM) if k == 4 else Look.CREAM, k in [1, 2, 4]))
		var cost := _costs[i] / maxf(_frames[i].size(), 1.0)
		_report += "%s: %s %s, %s %s. %s, %s. %s\n" % [cells[0], tr("bench.average"), cells[1], tr("bench.low"), cells[2], cells[3], cells[4], Game.say("bench.cost", {"gpu": cost.x, "cpu": cost.y, "n": cost.z})]
	var path := OS.get_user_data_dir().path_join("belastungsprobe.txt")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(_report)
		file.close()
	var copy := Look.button(tr("bench.copy"), func() -> void: DisplayServer.clipboard_set(_report))
	copy.pressed.connect(func() -> void: copy.text = tr("bench.copied"))
	_say([Look.title("menu.bench", 34), table, Look.note(_report.get_slice("\n", 1) + "\n" + _report.get_slice("\n", 2), 700, 18, Look.DIM), Look.note(Game.say("bench.saved", {"path": path}), 700, 17, Look.DIM),
		Look.row([copy, Look.button(tr("bench.start"), _start), Look.button(tr("menu.back"), Game.open_title)], 10)])
