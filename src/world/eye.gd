class_name Eye extends Node3D
## The camera: looks at a spot on the ground, turns round it and comes closer. The closer, the flatter it looks.

const NEAREST := 15.0
const FARTHEST := 420.0
const FIELD := 36.0          # degrees from the lower to the upper edge of the picture

var land: Land
var camera := Camera3D.new()
var bounds := Rect2(-Land.HALF + 16.0, -110.0, Land.SIDE - 32.0, Land.CORNER.y + Land.SIDE + 94.0)       # the ground it may look at
var free := true           # false while something else moves the camera or a menu is open
var spot := Village.FIRE   # where it wants to look
var turn := 0.0            # 0 looks north, radians clockwise
var far := 62.0
var tilt := 0.0            # added to the usual angle, radians
var lift := 0.0            # raises the eyes from the ground to the sky, radians
var lean := 0.0            # tilt for as long as something is being shown
var pace := 1.0            # of gliding there; small when something is to be seen on the way

var _spot := Village.FIRE
var _turn := 0.0
var _far := 62.0
var _tilt := 0.0
var _lift := 0.0


func _init(over: Land) -> void:
	land = over
	camera.fov = FIELD
	camera.near = 0.5
	camera.far = 2600.0
	add_child(camera)
	camera.make_current()
	place()


## Jumps there at once instead of gliding.
func place() -> void:
	_spot = spot
	_turn = turn
	_far = far
	_tilt = tilt + lean
	_lift = lift
	_aim()


## Turns there the short way round.
func face(angle: float) -> void:
	turn += wrapf(angle - turn, -PI, PI)


func go(to: Vector2, distance := 0.0) -> void:
	spot = to.clamp(bounds.position, bounds.end)
	if distance > 0.0:
		far = distance


func _process(dt: float) -> void:
	if free:
		var push := Vector2.ZERO
		var arrow := func(key: Key) -> float: return float(Input.is_physical_key_pressed(key))
		push.x = maxf(Keys.down("right"), arrow.call(KEY_RIGHT)) - maxf(Keys.down("left"), arrow.call(KEY_LEFT))
		push.y = maxf(Keys.down("down"), arrow.call(KEY_DOWN)) - maxf(Keys.down("up"), arrow.call(KEY_UP))
		turn += (Keys.down("turn_left") - Keys.down("turn_right")) * dt * 1.6
		tilt = clampf(tilt + (Keys.down("steeper") - Keys.down("flatter")) * dt * 0.7, -0.6, 0.8)
		far = clampf(far * pow(0.25, (Keys.down("closer") - Keys.down("farther")) * dt), NEAREST, FARTHEST)
		if push == Vector2.ZERO and Game.settings.edge and DisplayServer.window_is_focused():
			var m := get_viewport().get_mouse_position()
			var s := get_viewport().get_visible_rect().size
			push = Vector2(float(m.x > s.x - 4.0) - float(m.x < 4.0), float(m.y > s.y - 4.0) - float(m.y < 4.0))
		if push != Vector2.ZERO:
			slide(push.limit_length(1.0) * dt * (12.0 + far * 0.75))
	var k := 1.0 - exp(-dt * 9.0 * pace)
	_spot = _spot.lerp(spot, k)
	_turn = lerpf(_turn, turn, k)
	_far = lerpf(_far, far, k)
	_tilt = lerpf(_tilt, tilt + lean, k)
	_lift = lerpf(_lift, lift, 1.0 - exp(-dt * 1.6 * minf(pace * 4.0, 1.0)))
	_aim()


## Moves over the ground as seen from the camera: x to the right, y towards the viewer.
func slide(by: Vector2) -> void:
	spot = (spot + by.rotated(_turn)).clamp(bounds.position, bounds.end)


## steps > 0 comes closer, towards what lies under the mouse.
func zoom(steps: float, mouse: Vector2) -> void:
	var before := far
	far = clampf(far * pow(0.87, steps), NEAREST, FARTHEST)
	if steps > 0.0:
		var under := ground_at(mouse)
		spot = (under + (spot - under) * (far / before)).clamp(bounds.position, bounds.end)


## Turns with the mouse: x round the spot, y steeper or flatter.
func swing(by: Vector2) -> void:
	turn += by.x * 0.006
	tilt = clampf(tilt + by.y * 0.004, -0.6, 0.8)


func _aim() -> void:
	var pitch := clampf(deg_to_rad(19.0 + 21.0 * sqrt(maxf(_far - NEAREST, 0.0) / (FARTHEST - NEAREST))) + _tilt, deg_to_rad(6.0), deg_to_rad(80.0))
	var back := Vector2(0, 1).rotated(_turn)
	var look := land.ground(_spot) + Vector3(0, 1.2, 0)
	var at := look + Vector3(back.x * cos(pitch), sin(pitch), back.y * cos(pitch)) * _far
	at.y = maxf(at.y, land.height(at.x, at.z) + 2.5)
	stand(at, look)
	camera.basis *= Basis(Vector3.RIGHT, _lift)
	Daylight.reach = _far


## Looks from any place to any other.
func stand(at: Vector3, look: Vector3) -> void:
	camera.transform = Transform3D(Basis.looking_at(look - at), at)
	Daylight.reach = clampf(at.distance_to(look), NEAREST, FARTHEST)
	RenderingServer.global_shader_parameter_set("eye_reach", at.distance_to(look))
	RenderingServer.global_shader_parameter_set("eye_spot", look)


func _exit_tree() -> void:
	Daylight.reach = Daylight.USUAL
	RenderingServer.global_shader_parameter_set("eye_reach", 0.0)


## The place on the ground under a point of the screen.
func ground_at(mouse: Vector2) -> Vector2:
	var from := camera.project_ray_origin(mouse)
	var ray := camera.project_ray_normal(mouse)
	if ray.y > -0.02:
		ray.y = -0.02
	var y := 0.0
	var hit := Vector3.ZERO
	for i in 4:
		hit = from + ray * ((y - from.y) / ray.y)
		y = land.ground(Vector2(hit.x, hit.z).clamp(Land.CORNER, Land.CORNER + Vector2.ONE * (Land.SIDE - 0.1))).y
	return Vector2(hit.x, hit.z)
