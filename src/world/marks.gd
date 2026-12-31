class_name Marks extends MultiMeshInstance3D
## Signs on the ground: rings under chosen fighters, cells of a planned fence, the riders' trail.
## Each frame: begin(), sign() as often as needed, finish().

enum { RING, FIELD, ARROW, DOT }

var land: Land
var _list: Array = []


func _init(on: Land) -> void:
	land = on
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.orientation = PlaneMesh.FACE_Y
	multimesh.mesh = quad
	multimesh.instance_count = 512
	material_override = ShaderMaterial.new()
	material_override.shader = preload("res://shaders/mark.gdshader")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-130, -20, -130), Vector3(260, 60, 260))


func begin() -> void:
	_list.clear()


func put(kind: int, p: Vector2, half: float, color: Color, towards := Vector2.UP, lift := 0.14) -> void:
	if _list.size() < multimesh.instance_count:
		_list.append([kind, p, half, color, towards, lift])


func finish() -> void:
	multimesh.visible_instance_count = _list.size()
	for i in _list.size():
		var e: Array = _list[i]
		var p: Vector2 = e[1]
		var up := Vector3(land.ground(p - Vector2(0.7, 0)).y - land.ground(p + Vector2(0.7, 0)).y, 1.4, land.ground(p - Vector2(0, 0.7)).y - land.ground(p + Vector2(0, 0.7)).y).normalized()
		var ahead: Vector2 = e[4]
		var front := Vector3(ahead.x, 0, ahead.y)
		front = (front - up * front.dot(up)).normalized()
		var half: float = e[2]
		multimesh.set_instance_transform(i, Transform3D(Basis(front.cross(up) * half, up, -front * half), land.ground(p) + Vector3(0, e[5], 0)))
		multimesh.set_instance_color(i, e[3])
		multimesh.set_instance_custom_data(i, Color(e[0], 0, 0, 0))
