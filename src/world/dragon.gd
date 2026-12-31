class_name Dragon extends Node3D
## The beast from the swamp: a heavy body and three necks that never rest. Looks along +z.

var _necks: Array[MeshInstance3D] = []
var _body: MeshInstance3D
var _t := randf() * 50.0
var _wild := 0.0


func _init(material: Material) -> void:
	_body = World._twins(Models.building("dragon_body"), Models.building("dragon_body", 0, true), material)
	add_child(_body)
	for i in 3:
		var n := World._twins(Models.building("dragon_neck", i), Models.building("dragon_neck", i, true), material)
		n.position = GreatPlans.NECKS[i]
		_necks.append(n)
		add_child(n)


## anger: 0 asleep with the heads on the ground, a quarter awake, 1 raging.
func live(dt: float, anger: float) -> void:
	_wild = move_toward(_wild, anger, dt * 0.6)
	_t += dt * (0.5 + 2.2 * _wild)
	_body.scale = Vector3(1.0 + 0.012 * sin(_t * 1.1), 1.0 + 0.02 * sin(_t * 1.1), 1.0)
	var up: float = smoothstep(0.0, 0.25, _wild)
	for i in 3:
		var sway := 0.14 + 0.45 * _wild
		_necks[i].rotation = Vector3(lerpf(1.28, 0.10, up) + sway * 0.6 * sin(_t * 0.9 + i * 2.1), (i - 1) * 0.42 + up * sway * sin(_t * 0.63 + i * 1.7), up * 0.10 * sin(_t * 0.8 + i * 2.6))
