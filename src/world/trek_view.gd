class_name TrekView extends TrialView
## The sleds on their way: somebody white runs ahead of them, the embers glow on the first one, and in the evening they sit round a fire.

const GAP := 11.0                # metres from one pair of elks to the next
const BEHIND := 5.3              # from the elks to the middle of the sled they pull
const AHEAD := 15.0              # where the white one runs
const GATE := 24.0               # from the end of the road to the fire in the gate
const PACK := 7

var trek: Trek

var _shown := 0.0                # metres the first elks have come along this land
var _stride := 0.0               # the same, but it never starts again
var _sleds: Array[MeshInstance3D] = []
var _tents: Array[MeshInstance3D] = []
var _up := 1.0                   # the camp: 1 as long as it stands, 0 when everything is on the sleds again
var _pitched := false
var _storm := 0.0
var _white := 0.0                # for a moment nothing can be seen at all
var _pale := OmniLight3D.new()   # a shimmer round the white one
var _brand := Node3D.new()       # the torch at the end of the train
var _left: Node3D                # what was given away on the ice, or has gone through it
var _gone_down := -1.0
var _thin: Image                 # water that looks through the ice, two metres a pixel
var _north: Array[MeshInstance3D] = []      # the sleds of those who come back with firewood
var _gate: MeshInstance3D
var _wings: Array[MeshInstance3D] = []
var _sky: ShaderMaterial
var _elk := 0.0


func _init(of: World) -> void:
	super(of)
	trek = trial
	_sky = world.light.env.sky.sky_material
	_sky.set_shader_parameter("shape", preload("res://assets/elk.png"))
	_sky.set_shader_parameter("alight", 127)
	world._hearth.hide()
	for i in trek.sleds:
		var v := 2 if i == 0 else (i + 1) % 2
		_sleds.append(world._building("supplysled", v, Vector2.ZERO, 0.0))
		for f: Array in Models.marks("supplysled", "fire", v):
			world._burn(_sleds[i], f[0], f[1], f[2], f[3], false)
	for i in clampi(ceili(trek.sleds / 2.0), 2, 3):
		_tents.append(world._building("wartent", i % 2, Vector2.ZERO, 0.0))
	var fire := world._building("hearth", 0, Vector2.ZERO, 0.0)
	world._burn(fire, Vector3(0, 0.12, 0), 1.15, 15.0, 3.0, true)
	_tents.append(fire)
	_pale.light_color = Color(0.72, 0.84, 1.0)
	_pale.light_energy = 0.7
	_pale.omni_range = 6.0
	add_child(_pale)
	add_child(_brand)
	world._burn(_brand, Vector3.ZERO, 0.30, 8.0, 1.5, false)
	_shown = trek.metres()
	for c: MultiMeshInstance3D in world.crowd.get_children():      # the lake goes on beyond the edge of the land
		c.custom_aabb = c.custom_aabb.expand(Vector3(0, 0, -560))
	match Trek.STAGES[trek.stage()].name:
		"river":
			for m in 3:
				_stand("waymark", trek.path().get_baked_length() / 3.0 * m + 2.0, 6.5)
		"lake":
			if trek.march == 4:
				_thin_out()
		"tundra":
			if trek.march == 6:      # the herders' own fire
				world._burn(_stand("hearth", -14.0, -20.0), Vector3(0, 0.12, 0), 1.0, 13.0, 2.6, false)
			_stand("runestone", float(trek.rules.metres) + 2.0, -5.5, 0, PI / 2)
		"road":
			_build_the_road()
	trek.happened.connect(_on_happened)


## Something beside the way, turned towards it.
func _stand(type: String, metres: float, aside: float, variant := 0, turn := 0.0) -> MeshInstance3D:
	var way := trek.heading(metres)
	return world._building(type, variant, trek.spot(metres) + way.orthogonal() * aside, atan2(-way.x, -way.y) + turn)


## Fires on both sides, and where they end the gate, the two hills of ice and the houses of those who live there.
func _build_the_road() -> void:
	var long := trek.path().get_baked_length()
	for i in int(long / 16.0) + 1:
		for s: float in [-1.0, 1.0]:
			var bowl := _stand("firebowl", 6.0 + i * 16.0, s * 7.0)
			world._burn(bowl, Vector3(0, 0.84, 0), 0.9, 12.0, 2.2 if i % 2 == 0 else 0.0, false)
			world._tend(bowl, 1.0, 1.0, 1.0)
	_gate = _stand("bluegate", long + GATE, 0.0, 0, PI)
	world._burn(_gate, Vector3(0, 1.95, 0), 2.6, 46.0, 7.0, true)
	for s: float in [-1.0, 1.0]:
		_stand("stairhill", long + GATE + 8.0, s * 52.0, 0, PI - s * 0.16)
		var wing := _stand("gatewing", long + GATE + 1.5, s * 4.1, 0, PI)
		wing.scale.x = -s
		_wings.append(wing)
		for i in 5:       # two beside it, looking at whoever comes, the others along the street behind
			_stand(["clanhouse", "tallhouse"][i % 2], long + GATE + [3.0, 7.0, 22.0, 40.0, 58.0][i], s * [17.0, 27.0, 22.0, 23.0, 22.0][i], i % 3, PI if i < 2 else s * PI / 2)
	world.scenery.drown()


func _on_happened(what: String) -> void:
	match what:
		"lost":
			Sound.ui("crash")
			if Trek.STAGES[trek.stage()].name == "lake" and not trek.storm:
				Sound.ui("ice")
				_gone_down = 0.0
				var last := _shown - trek.sleds * GAP - BEHIND
				_left = _stand("supplysled", last, 0.0, trek.sleds % 2)
				_open(trek.spot(last), 3.4)
			else:
				_white = 1.0
		"fought": Sound.ui("wolves")
		"given":
			Sound.ui("order")
			if trek.march in [1, 4]:
				_left = _stand("supplies", _shown + 1.0, 5.5)
		"fire": Sound.ui("drum")


## Where the ice has grown thin the water shows, on both sides of the only way through.
func _thin_out() -> void:
	_thin = Image.create_empty(64, 64, false, Image.FORMAT_R8)
	var mid := trek.spot(1.55 * float(trek.rules.metres) + 12.0)
	world.scenery.water.set_shader_parameter("map", Vector4(mid.x - 64.0, mid.y - 64.0, 1.0 / 128.0, 1.0 / 128.0))
	for i in 15:
		var s := 1.0 if i % 2 else -1.0
		_open(mid + Vector2(s * (7.0 + 9.0 * absf(sin(i * 2.1))), 30.0 - i * 6.0), 1.6 + 2.2 * absf(sin(i * 1.3)))


func _open(at: Vector2, metres: float) -> void:
	var map: Vector4 = world.scenery.water.get_shader_parameter("map")
	var mid := (at - Vector2(map.x, map.y)) * 0.5
	for y in _thin.get_height():
		for x in _thin.get_width():
			var away := Vector2(x + 0.5 - mid.x, (y + 0.5 - mid.y) * 0.55).length() * 2.0
			_thin.set_pixel(x, y, Color(maxf(_thin.get_pixel(x, y).r, 0.72 * smoothstep(metres + 2.5, metres - 1.0, away)), 0, 0))
	world.scenery.water.set_shader_parameter("holes", ImageTexture.create_from_image(_thin))


## The middle of the train, which the camera follows.
func sleds_at() -> Vector2:
	return trek.spot(_shown - (BEHIND + GAP * (trek.sleds - 1)) * 0.55)      # so far back that it runs above the panel


func show_frame(live: float) -> void:
	_go_along(live)
	_pitch(live)
	_draw_train()
	_draw_the_way(live)
	_show_sky(live)


## The rules take a step ten times a second, the eye sees more than that.
func _go_along(live: float) -> void:
	var was := _shown
	if trek.phase == "march":
		_shown += live * float(trek.rules.metres) / float(trek.rules.march_seconds)
	var goal := trek.metres()
	_shown = goal if absf(goal - _shown) > 6.0 else lerpf(_shown, goal, 1.0 - exp(-live * 3.0))
	if absf(_shown - was) < 6.0:
		_stride += _shown - was


## The camp goes up while the first ones are already sitting down, and everything is taken along again.
func _pitch(live: float) -> void:
	var rests := trek.phase in ["camp", "rest"] and trek.state == ""
	if rests and _up == 0.0 or not _pitched:
		_pitched = true
		var way := trek.heading(_shown - 8.0)
		var side := way.orthogonal()
		var mid := trek.spot(_shown - 8.0) + side * 9.0
		var land := world.village.land
		_tents[-1].position = land.ground(mid)
		for i in _tents.size() - 1:
			var out := side.rotated([0.0, 0.85, -0.85][i])
			_tents[i].position = land.ground(mid + out * 7.5)
			_tents[i].rotation.y = atan2(-out.x, -out.y)
	_up = move_toward(_up, float(rests), live * 0.5)
	for t in _tents:
		t.visible = _up > 0.0
		World.tell(t, "built", _up)
	world._tend(_tents[-1], smoothstep(0.6, 1.0, _up) * (0.5 if trek.storm else 1.0), 0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.011), 1.0)
	world.ear.fire = Vector2(_tents[-1].position.x, _tents[-1].position.z)
	world.ear.burning = _up


func _draw_train() -> void:
	var land := world.village.land
	var crowd := world.crowd
	var moves := trek.phase == "march" or trek.phase == "sunrise" and trek.clock < 0.0
	var camps := _up > 0.5
	var act := Crowd.Act.WALK if moves else Crowd.Act.STAND
	for i in _sleds.size():
		_sleds[i].visible = i < trek.sleds
		if i >= trek.sleds:
			continue
		var at := _shown - i * GAP
		var way := trek.heading(at)
		var side := way.orthogonal()
		for s: float in [-0.85, 0.85]:
			crowd.add("elk", land.ground(trek.spot(at) + side * s), way, _stride + i * 1.7 + s, act if moves or not camps or (i + int(s > 0.0)) % 3 == 0 else Crowd.Act.GRAZE, Crowd.Hand.COLLAR, i)
		_drive(_sleds[i], at - BEHIND)
		var lights := i == 0 or i == trek.sleds - 1
		if moves or not camps:
			var p := land.ground(trek.spot(at + 0.8) + side * (2.1 if i % 2 else -2.1))
			crowd.add("man", p, way, _stride + i, act, Crowd.Hand.TORCH if lights else Crowd.Hand.NOTHING, i * 3)
			if i == trek.sleds - 1:
				_brand.position = p + Vector3(way.x * 0.34 - side.x * 0.3, 1.62, way.y * 0.34 - side.y * 0.3)
			crowd.add("woman", land.ground(trek.spot(at - BEHIND - 3.4) + side * 0.5), way, _stride + i + 0.5, act, Crowd.Hand.NOTHING, 4 if i == 0 else i * 5 + 2)
		else:
			_sit(i * 2, "man", i * 3)
			_sit(i * 2 + 1, "woman", 4 if i == 0 else i * 5 + 2)
	world._tend(_sleds[0], 1.0 if trek.state != "given" else 0.0, 0.92 + 0.08 * sin(Time.get_ticks_msec() * 0.009), 1.0)
	_brand.visible = not camps
	if trek.gave.get("stranger", false) and trek.phase != "gate" and trek.state != "given":
		if camps:
			_sit(trek.sleds * 2, "stranger", 3)
		else:
			crowd.add("stranger", _sleds[0].transform * Vector3(0, 0.95, 1.5), trek.heading(_shown), 0.0, Crowd.Act.SIT, Crowd.Hand.NOTHING, 3)
	# the one nobody has ever caught
	var seen := _storm < 0.5 and trek.phase not in ["gate", "shut", "sunrise", "home"]
	_pale.visible = seen
	if seen:
		var at := minf(_shown + AHEAD, trek.path().get_baked_length() + 3.0)
		var way := trek.heading(at)
		var p := land.ground(trek.spot(at))
		crowd.add("elk", p, way if moves else (trek.spot(_shown - 20.0) - trek.spot(at)).normalized().rotated(0.5), _stride * 1.0, act, Crowd.Hand.NOTHING, -1, 0.0, 1.12)
		_pale.position = p + Vector3(0, 2.4, 0)


## Round the fire, one after the other, with room for a second ring.
func _sit(i: int, kind: String, dress: int) -> void:
	var mid := Vector2(_tents[-1].position.x, _tents[-1].position.z)
	var out := Vector2.from_angle(0.4 + i * 2.4)
	world.crowd.add(kind, world.village.land.ground(mid + out * (2.5 if i < 7 else 4.1)), -out, 0.0, Crowd.Act.SIT if i < 7 else Crowd.Act.STAND, Crowd.Hand.NOTHING, dress)


func _drive(sled: Node3D, metres: float) -> void:
	var land := world.village.land
	var front := land.ground(trek.spot(metres + 2.0))
	var back := land.ground(trek.spot(metres - 2.0))
	sled.position = (front + back) * 0.5 + Vector3(0, 0.03, 0)
	sled.rotation = Vector3(atan2(front.y - back.y, 4.0), atan2(back.x - front.x, back.z - front.z), 0)


# --- what waits on the way --------------------------------------------------------

func _draw_the_way(live: float) -> void:
	match trek.march:
		1: _run_beside()
		6, 7:
			_lie_in_the_snow()
			_greet()
			if trek.march == 7 and _shown < float(trek.rules.metres) + 30.0:       # somebody can read this
				var way := trek.heading(float(trek.rules.metres) + 2.0)
				var p := trek.spot(float(trek.rules.metres) + 2.0) - way.orthogonal() * 2.9
				world.crowd.add("woman", world.village.land.ground(p), -way.orthogonal(), 0.0, Crowd.Act.STAND, Crowd.Hand.NOTHING, 4)
	if _gone_down >= 0.0 and _left:
		_gone_down += live
		_left.rotation.x = -0.75 * smoothstep(0.0, 1.6, _gone_down)
		_left.position.y = Land.WATER_Y - 4.2 * smoothstep(0.6, 4.5, _gone_down)
	if _gate:
		_stand_at_the_gate(live)


## Wolves keep to the edge of the light and come closer by and by.
func _run_beside() -> void:
	var land := world.village.land
	var way := trek.way
	if way < 0.10:
		return
	var met: bool = trek.gave.has("wolves")
	var stops := (1 + 0.55) * float(trek.rules.metres)        # where they have met
	for i in PACK:
		var s := 1.0 if i % 3 else -1.0
		var near := lerpf(38.0, 12.0, smoothstep(0.10, 0.5, way)) + 2.5 * sin(i * 2.7)
		var at := _shown - 2.0 - i * 6.5
		if met:
			if trek.gave.wolves:       # busy with what we have left them
				var out := Vector2.from_angle(i * TAU / PACK)
				var heap := trek.spot(stops + 1.0) + trek.heading(stops + 1.0).orthogonal() * 5.5
				world.crowd.add("wolf", land.ground(heap + out * (1.9 + 0.3 * (i % 2))), -out, 0.0, Crowd.Act.GRAZE, 0, i)
				continue
			near += (way - 0.55) * 170.0
			at = stops - 2.0 - i * 6.5 - (way - 0.55) * 60.0
		var along := trek.heading(at)
		var side := along.orthogonal() * s
		var p := trek.spot(at) + side * near
		var stays := trek.phase == "wolves"
		world.crowd.add("wolf", land.ground(p), (-side + along * 0.3 if stays else (side - along * 0.4 if met else along)), _stride * 1.1 + i * 0.3, Crowd.Act.STAND if stays else Crowd.Act.RUN, 0, i)


func _lie_in_the_snow() -> void:
	var first := 0.55 * float(trek.rules.metres)
	if trek.gave.get("stranger", false) or trek.march > 6 and not trek.gave.has("stranger"):
		return
	var way := trek.heading(first + 9.0)
	world.crowd.add("stranger", world.village.land.ground(trek.spot(first + 9.0) + way.orthogonal() * 1.6) - Vector3(0, 0.08, 0), way.rotated(1.9), 0.0, Crowd.Act.FALLEN, Crowd.Hand.NOTHING, 3, 1.0)


## Herders with their animals lie beside our first camp in the open, and make room.
func _greet() -> void:
	if trek.march != 6 or _shown > 90.0:
		return
	var land := world.village.land
	var way := trek.heading(0.0)
	var side := way.orthogonal()
	for i in 3:
		var p: Vector2 = trek.spot([-4.0, -17.0, -27.0][i]) - side * [27.0, 30.0, 25.0][i]
		world.crowd.add("mammoth", land.ground(p), way.rotated([0.5, -0.4, 1.1][i]), 0.0, Crowd.Act.GRAZE if i == 1 else Crowd.Act.STAND, Crowd.Hand.COLLAR, i, 0.0, [1.0, 0.94, 0.62][i])
	for i in 4:
		var out := Vector2.from_angle(0.8 + i * 1.5)
		world.crowd.add("stranger", land.ground(trek.spot(-14.0) - side * 20.0 + out * 2.5), -out if i else side, 0.0, Crowd.Act.SIT if i else Crowd.Act.CHEER, Crowd.Hand.NOTHING, 3 + i * 2)


# --- the gate -----------------------------------------------------------------------

func _stand_at_the_gate(live: float) -> void:
	var land := world.village.land
	var crowd := world.crowd
	var long := trek.path().get_baked_length()
	var given := trek.state == "given"
	var open: bool = trek.gave.get("stranger", false)
	for w in _wings:
		w.rotation.y = lerp_angle(w.rotation.y, w.get_meta("shut", 0.0) + (signf(w.scale.x) * -1.75 if open else 0.0), 1.0 - exp(-live * 2.0)) if w.has_meta("shut") else w.rotation.y
		if not w.has_meta("shut"):
			w.set_meta("shut", w.rotation.y)
	var fire := 0.10 if not given else lerpf(0.10, 1.0, smoothstep(0.5, 4.0, trek.clock)) * lerpf(1.0, 0.75, smoothstep(6.0, 11.0, trek.clock))
	World.tell(_gate, "hearth", snappedf(maxf(fire, 0.35), 0.02))
	world._tend(_gate, fire, 0.93 + 0.07 * sin(Time.get_ticks_msec() * 0.008), 1.0)
	if not open:
		crowd.add("man", land.ground(trek.spot(long) + Vector2(1.4, -GATE + 2.7)) + Vector3(0, 14.86, 0), Vector2(0, 1), 0.0, Crowd.Act.STAND, Crowd.Hand.NOTHING, 9)
		return
	for i in 16:       # those who have been keeping it, in front of the gate and behind it
		var s := 1.0 if i % 2 else -1.0
		var p := trek.spot(long) + Vector2(s * (3.4 + i / 2 % 4 * 1.6), -GATE + (9.5 if i < 8 else -15.0) + 0.8 * sin(i * 2.3))
		crowd.add(["man", "woman", "man", "child", "woman"][i % 5], land.ground(p), Vector2(-s * 0.25, 1), 0.0, Crowd.Act.CHEER if given and trek.clock > 4.0 + i * 0.3 else Crowd.Act.STAND, Crowd.Hand.NOTHING, i * 4 + 1)
	crowd.add("stranger", land.ground(trek.spot(long) + Vector2(1.2, -GATE + 7.5)), Vector2(-0.2, 1), 0.0, Crowd.Act.STAND, Crowd.Hand.NOTHING, 3)
	if given:          # out of the south, with the sun behind them
		if _north.is_empty():
			for i in 6:
				_north.append(world._building("supplysled", 1, Vector2.ZERO, 0.0))
		for i in _north.size():
			var goes := maxf(trek.clock - 3.0, 0.0) * 3.4
			var at := long - 50.0 - i / 2 * 18.0 + minf(goes, 62.0 - 4.0 * (i % 2))
			world.team(_north[i], "mammoth", trek.spot(at) + Vector2(4.4 if i % 2 else -4.4, 0), Vector2(0, -1), goes, Crowd.Act.WALK if goes < 58.0 else Crowd.Act.STAND, i, 1.0 - 0.06 * (i % 3))
			crowd.add("stranger", land.ground(trek.spot(at - 2.0) + Vector2(6.2 if i % 2 else -6.2, 0)), Vector2(0, -1), goes, Crowd.Act.WALK if goes < 58.0 else Crowd.Act.STAND, Crowd.Hand.NOTHING, 2 + i * 2)


# --- the sky -------------------------------------------------------------------------

func _show_sky(live: float) -> void:
	_storm = move_toward(_storm, float(trek.storm and trek.state == ""), live * 0.4)
	_white = move_toward(_white, 0.0, live * 0.7)
	if trek.state == "given":
		world.light.sun_from = 180.0
		_sky.set_shader_parameter("pillar", smoothstep(7.0, 14.0, trek.clock) * smoothstep(26.0, 20.0, trek.clock))
	world.light.show_storm(maxf(_storm * 0.94, _white))
	var way := trek.heading(_shown)
	var strength := (1.0 - _storm) * (1.0 - smoothstep(0.0, 3.0, trek.clock) if trek.state == "given" else 1.0)
	if absf(strength - _elk) > 0.01 or live == 0.0 or trek.phase == "march":
		_elk = strength
		_sky.set_shader_parameter("shape_at", Vector4(atan2(way.x, -way.y), 0.155, 0.28, strength))
