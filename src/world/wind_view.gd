class_name WindView extends TrialView
## The stone bird on its slab, eight people at the ropes, and all that shows where the wind comes from: ribbons, grass and flying seeds.

const PULL := 8                 # people at the ropes
const AWAY := 7.4               # metres from the middle to where they walk
const RIM := Vector2(5.2, 0.34) # where the ropes are tied: metres from the middle, and above the ground
const HIGH := 0.44              # the top of the slab
const SEEDS := 300

var lift := 0.0                 # for a moment it looks as if it took off: 0..1, only the film does this

var _bird: MeshInstance3D
var _slab: MeshInstance3D
var _pulled := 0.0              # where the bird is seen to look
var _walked := 0.0
var _lean := 0.0                # which way they pull, -1..1
var _push := Vector2.ZERO
var _drift := Vector2.ZERO
var _fluff := ShaderMaterial.new()
var _groan := 0.0


func _init(of: World) -> void:
	super(of)
	var at: Vector2 = trial.ground()
	_pulled = trial.turn
	_push = -Vector2.from_angle(trial.wind) * trial.force
	_slab = world._building("birdslab", 0, at, 0.0)
	_bird = world._building("stonebird", 0, at, 0.0)
	world._building("windstones", 0, at, 0.0)
	world.ear.stone = at
	for i in 48:       # no grass grows where so many have walked round
		world.scenery.bare.append(at + Vector2.from_angle(i * 2.4) * (11.4 * sqrt(i / 47.0)))
	for i in PULL:
		_ropes.append(_rope())
	var ribbon := ShaderMaterial.new()
	ribbon.shader = preload("res://shaders/ribbon.gdshader")
	var linen := PlaneMesh.new()
	linen.subdivide_width = 14
	linen.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	for i in 6:
		var pole := world._building("windpole", i, at + Vector2.from_angle(TAU * (i + 0.5) / 6.0) * (14.5 + 1.2 * sin(i * 2.0)), i * 1.3)
		for j in 2:
			var strip := MeshInstance3D.new()
			strip.mesh = linen
			strip.material_override = ribbon
			strip.position = pole.position + Vector3(0, 5.15 - j * 0.85, 0)
			add_child(strip)
			strip.set_instance_shader_parameter("dye", [Vector3(0.40, 0.045, 0.03), Vector3(0.62, 0.55, 0.40), Vector3(0.05, 0.30, 0.31)][(i + j) % 3])
	var seeds := MultiMeshInstance3D.new()
	seeds.multimesh = MultiMesh.new()
	seeds.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	seeds.multimesh.use_custom_data = true
	seeds.multimesh.mesh = QuadMesh.new()
	seeds.multimesh.instance_count = SEEDS
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for i in SEEDS:
		seeds.multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		seeds.multimesh.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	_fluff.shader = preload("res://shaders/fluff.gdshader")
	_fluff.set_shader_parameter("middle", world.village.land.ground(at))
	seeds.material_override = _fluff
	seeds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	seeds.custom_aabb = World.WHOLE
	add_child(seeds)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("blow", Vector2.ZERO)


func show_frame(live: float) -> void:
	var land := world.village.land
	var at: Vector2 = trial.ground()
	var middle := land.ground(at)
	var soft := 1.0 - exp(-live * 9.0)
	_push = _push.lerp(-Vector2.from_angle(trial.wind) * trial.force * (1.0 if trial.state != "lost" else 0.1), soft * 0.5)
	_drift += _push * live * 11.0
	RenderingServer.global_shader_parameter_set("blow", _push)
	_fluff.set_shader_parameter("drift", _drift)
	world.ear.blowing = _push.length()
	world.ear.singing = 1.0 if trial.state == "won" else (0.45 + 0.55 * trial.song / float(trial.rules.song) if trial.state == "" and trial.sings() else 0.0)
	# the bird, and those who turn it
	var left := angle_difference(_pulled, trial.turn)
	_pulled += left * soft
	var lean := _lean
	var still := absf(angle_difference(trial.turn, trial.goal)) < 0.02 or trial.state != ""
	_lean = move_toward(_lean, 0.0 if still else signf(angle_difference(trial.turn, trial.goal)), live * 2.2)
	_walked += absf(left * soft + (_lean - lean) * 0.5) * AWAY
	var looks := Vector2.from_angle(_pulled)
	_slab.rotation.y = atan2(looks.x, looks.y)
	_bird.rotation = Vector3(-0.09 * lift, _slab.rotation.y, 0)
	_bird.position = middle + Vector3(0, HIGH + 0.7 * lift, 0)
	_groan -= live
	if not still and _groan < 0.0:
		_groan = 2.3
		Sound.at(world, "creak", middle)
	for i in PULL:
		var turn := _pulled + TAU * (i + 0.5) / PULL
		var out := Vector2.from_angle(turn + _lean * 0.5)        # they go ahead of their ring
		var p := land.ground(at + out * AWAY)
		var face := (out.orthogonal() * -_lean - out * (1.02 - absf(_lean))).normalized()
		world.crowd.add("woman" if i % 3 == 2 else "man", p, face, _walked + i * 0.4, Crowd.Act.CHEER if trial.state == "won" else (Crowd.Act.STAND if still else Crowd.Act.WALK), Crowd.Hand.NOTHING, 5 + i * 3)
		var tied := Vector2.from_angle(turn) * RIM.x
		_stretch(_ropes[i], middle + Vector3(tied.x, RIM.y, tied.y), p + Vector3(face.x * 0.15, 1.08 if trial.state == "" else 0.05, face.y * 0.15))
	for i in 7:       # those who wait for their turn
		var p := at + Vector2.from_angle(2.0 + i * 0.16) * (18.0 + (i * 5 % 3))
		world.crowd.add(["man", "woman", "child", "man", "woman", "man", "child"][i], land.ground(p), (at - p).normalized(), 0.0, Crowd.Act.CHEER if trial.state == "won" and i % 2 == 0 else Crowd.Act.STAND, Crowd.Hand.NOTHING, 40 + i * 5)
