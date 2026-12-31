class_name Crowd extends Node3D
## Draws every living thing. Each frame: begin(), add() for everyone who is out and about, finish().

enum Act { STAND, WALK, RUN, STRIKE, BRACE, SHOOT, FALLEN, WORK, SIT }
enum Hand { NOTHING, SPEAR, AXE, SACK, BOW, TORCH, LANCE, COLLAR, NO_RIDER }

const FLOATS := 16
var _sets := {}     # kind -> [MultiMesh, buffer, count]


func _init(room := {"person": 64, "rider": 16, "elk": 8, "wolf": 16}) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/figure.gdshader")
	for kind: String in room:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = Figures.shape(kind)
		mm.instance_count = room[kind]
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = material
		node.custom_aabb = AABB(Vector3(-340, -40, -340), Vector3(680, 120, 680))
		add_child(node)
		var buffer := PackedFloat32Array()
		buffer.resize(room[kind] * FLOATS)
		_sets[kind] = [mm, buffer, 0]


func begin() -> void:
	for kind: String in _sets:
		_sets[kind][2] = 0


## face points where they look on the ground. t is the progress of a blow or of falling, 0..1.
func add(kind: String, at: Vector3, face: Vector2, stride := 0.0, act := Act.STAND, hand := Hand.NOTHING, dress := 0, t := 0.0, size := 1.0) -> void:
	var s: Array = _sets[kind]
	var i: int = s[2] * FLOATS
	var b: PackedFloat32Array = s[1]
	if i >= b.size():
		return
	s[2] += 1
	var l := face.length()
	var fx := face.x / l * size if l > 0.0 else 0.0
	var fz := face.y / l * size if l > 0.0 else size
	b[i] = fz
	b[i + 1] = 0.0
	b[i + 2] = fx
	b[i + 3] = at.x
	b[i + 4] = 0.0
	b[i + 5] = size
	b[i + 6] = 0.0
	b[i + 7] = at.y
	b[i + 8] = -fx
	b[i + 9] = 0.0
	b[i + 10] = fz
	b[i + 11] = at.z
	b[i + 12] = stride
	b[i + 13] = act
	b[i + 14] = hand + 16 * dress
	b[i + 15] = t
	s[1] = b


func finish() -> void:
	for kind: String in _sets:
		var s: Array = _sets[kind]
		s[0].visible_instance_count = s[2]
		if s[2] > 0:
			s[0].buffer = s[1]
