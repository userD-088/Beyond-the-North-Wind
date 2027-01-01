class_name OmenView extends Node3D
## Shows what has come into the valley for as long as it waits for an answer, and what stays of it afterwards.

const SWANS := 13
const DRIVES := 16.0              # seconds until the caravan stands before the gate

var world: World
var omens: Omens

var _id := ""                     # what is being shown
var _at := Vector2.ZERO
var _since := 0.0                 # seconds it has been shown
var _thing: MeshInstance3D        # the tusk or the iron
var _star := MeshInstance3D.new()
var _swans := MultiMeshInstance3D.new()
var _pale := OmniLight3D.new()
var _gone := -1.0                 # seconds since the white one has turned round
var _stars := -1                  # what the ice was told last
var _up := 0.0                    # how far the elk has risen
var _north: Array[MeshInstance3D] = []      # sleds of the caravan
var _came := 0.0                  # seconds since it came into sight
var _stays := INF
var _first := SpotLight3D.new()   # light through the small blue gate


func _init(of: World) -> void:
	world = of
	omens = of.village.realm.omens
	_pale.light_color = Color(0.72, 0.84, 1.0)
	_pale.light_energy = 0.6
	_pale.omni_range = 6.0
	_pale.hide()
	add_child(_pale)
	var streak := CylinderMesh.new()
	streak.top_radius = 0.05
	streak.bottom_radius = 0.55
	streak.height = 34.0
	streak.radial_segments = 6
	_star.mesh = streak
	var burning := StandardMaterial3D.new()
	burning.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burning.albedo_color = Color(6.0, 4.4, 2.6)
	_star.material_override = burning
	_star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_star.hide()
	add_child(_star)
	_swans.multimesh = MultiMesh.new()
	_swans.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_swans.multimesh.use_custom_data = true
	_swans.multimesh.mesh = Models.building("swan")
	_swans.multimesh.instance_count = SWANS
	for i in SWANS:
		_swans.multimesh.set_instance_custom_data(i, Color(i * 0.37, 6.2 + 0.5 * sin(i * 2.0), 0, 0))
	_swans.material_override = ShaderMaterial.new()
	_swans.material_override.shader = preload("res://shaders/swan.gdshader")
	_swans.custom_aabb = World.WHOLE.grow(80.0)
	_swans.hide()
	add_child(_swans)
	_first.light_color = Color(1.0, 0.70, 0.40)
	_first.spot_range = 42.0
	_first.spot_angle = 17.0
	_first.spot_attenuation = 0.35
	_first.spot_angle_attenuation = 0.6
	_first.shadow_enabled = true
	_first.hide()
	add_child(_first)


func show_frame(live: float) -> void:
	var now: Dictionary = omens.now
	var here: String = now.id if now.get("town", "") == world.village.plot else ""
	if here != _id:
		_change(here)
	_since += live
	var land := world.village.land
	var crowd := world.crowd
	match _id:
		"white":
			_show_elk(_at, (Village.FIRE - _at).normalized().rotated(1.15), 0.0, Crowd.Act.STAND)
		"singer":
			crowd.add("woman", land.ground(_at), (Village.FIRE - _at).normalized(), 0.0, Crowd.Act.STAND, Crowd.Hand.NOTHING, 4)
		"birds":
			_fly()
		"iron":
			var t := _since / 1.5
			_star.visible = t < 1.0
			_thing.visible = t >= 1.0
			if t < 1.0:
				_fall(t)
	if _gone >= 0.0:
		_gone += live
		var out := (_at - Village.FIRE).normalized()
		_show_elk(_at + out * _gone * 2.4, out, _gone * 2.4, Crowd.Act.WALK)
		if _gone > 13.0:
			_gone = -1.0
	if not _north.is_empty():
		_came += live
		world.convoy(_north, ["elk", "mammoth", "mammoth"], world.village.on_ice() - Vector2(0, 8.0), _came, DRIVES, _stays)
		if _came > DRIVES * 2.0 + _stays + 4.0:
			_north.map(func(s: MeshInstance3D) -> void: s.queue_free())
			_north.clear()
	_pale.visible = _gone >= 0.0 or _id == "white"
	_swans.visible = _id == "birds"
	if omens.awake.has("singer") and world.light.stars > 0.35 and _id != "singer":      # every evening from now on
		var p := Village.FIRE + Vector2(3.1, 1.9)
		crowd.add("woman", land.ground(p), (Village.FIRE - p).normalized(), 0.0, Crowd.Act.SIT, Crowd.Hand.NOTHING, 4)
	# the fire burns low while nobody knows who will stay awake, and high until the morning if somebody does
	var year := world.village.year()
	world.blaze = 0.35 if _id == "embers" else (1.5 if omens.awake.get("embers", -1) == year and world.village.clock() / 60.0 > 17.0 else 1.0)
	_show_sky(live)
	_show_first_light()


## After the longest night the sun comes up in the east. A gate that is open that way lets it through, and its face lies on the snow.
func _show_first_light() -> void:
	var minute := world.village.clock() / 60.0
	var shines := smoothstep(19.62, 19.78, minute) if minute > 10.0 else 1.0 - smoothstep(0.1, 0.35, minute) if world.light.after_winter else 0.0
	_first.visible = false
	if shines <= 0.0:
		return
	for s in world.village.sites:
		if s.type == "sungate" and s.built >= 1.0 and int(s.rot) % 2 == 1:
			var at := world.village.land.ground(Village.middle(s))
			_first.visible = true
			_first.light_energy = 16.0 * shines
			_first.look_at_from_position(at + Vector3(11.0, 7.0, 1.6), at + Vector3(0, 2.2, 0))
			return


func _change(to: String) -> void:
	if _id == "white":
		_gone = 0.0
	if _thing:
		_thing.queue_free()
		_thing = null
		world.scenery.bare.clear()
		world._dirty = true
	elif _id == "caravan":
		_stays = maxf(_came - DRIVES, 0.0)
	_star.hide()
	_id = to
	if to == "":
		return
	_at = omens.now.at
	_since = maxf(world.village.realm.now() - float(omens.now.until) + float(Data.rules.signs.answer_seconds), 0.0)      # somebody may have been looking elsewhere
	if to == "caravan":
		_came = _since
		_stays = INF
		if _north.is_empty():
			for i in 3:
				_north.append(world._building("supplysled", 1 if i else 0, Vector2.ZERO, 0.0))
	elif to == "iron":
		_thing = world._building("skyiron", 0, _at, 0.0)
		world._burn(_thing, Vector3(0.1, 0.62, 0.1), 0.5, 11.0, 2.4, false)
	elif to == "tusk":
		_thing = world._building("tusk", 0, _at, 0.5)
		world.scenery.bare.append(_at)
		world._dirty = true


func _show_elk(p: Vector2, face: Vector2, metres: float, act: Crowd.Act) -> void:
	var at := world.village.land.ground(p)
	world.crowd.add("elk", at, face, metres, act, Crowd.Hand.NOTHING, -1, 0.0, 1.12)
	_pale.position = at + Vector3(0, 2.6, 0)


## Out of the sky in the south-west, faster than one can say a name.
func _fall(t: float) -> void:
	var land := world.village.land
	var way := Vector3(0.62, -0.66, 0.42).normalized()
	_star.position = land.ground(_at) - way * 190.0 * (1.0 - t)
	_star.basis = Basis(Quaternion(Vector3.UP, -way))


## A wedge of them over the roofs, towards the north, again and again until somebody has looked up.
func _fly() -> void:
	var y := world.village.land.ground(Village.FIRE).y + 17.0
	var lead := Vector3(Village.FIRE.x, y, Village.FIRE.y + 85.0 - fmod(_since * 10.5, 240.0))
	for i in SWANS:
		var s := -1.0 if i % 2 else 1.0
		var back := (i + 1) / 2
		var p := lead + Vector3(s * back * 1.9 + 0.3 * sin(_since * 0.7 + i), 0.35 * sin(_since * 0.9 + i * 1.7), back * 2.3)
		_swans.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))


func _show_sky(live: float) -> void:
	var rises := _id == "rise"
	var was := _up
	_up = move_toward(_up, float(rises), live * 0.14)
	if _up != was or rises and live == 0.0:
		var sky: ShaderMaterial = world.light.env.sky.sky_material
		sky.set_shader_parameter("shape", preload("res://assets/elk.png"))
		sky.set_shader_parameter("alight", 127)
		sky.set_shader_parameter("shape_at", Vector4(0.0, lerpf(0.04, 0.32, smoothstep(0.0, 1.0, _up)), 0.46, smoothstep(0.0, 0.45, _up)))
		world.scenery.water.set_shader_parameter("sleeps", 1.0 - _up)
	if omens.stars() != _stars:
		_stars = omens.stars()
		world.scenery.water.set_shader_parameter("awake", _stars)
