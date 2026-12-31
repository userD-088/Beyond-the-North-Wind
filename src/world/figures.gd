class_name Figures extends RefCounted
## People, riders and animals, whittled from a few faceted blocks. The shader moves the limbs:
## UV2.x = limb, UV2.y = paint (0 as built, 1 coat, 2 second colour, 3 glowing, 4 as built, 5 only on sled elks).
## CUSTOM0 = the joint the limb turns around.

enum Limb { BODY, LEG_L, LEG_R, ARM_L, ARM_R, HEAD, SPEAR, AXE, SACK, BOW, TORCH, SHIELD, LEG_FL, LEG_FR, LEG_BL, LEG_BR, TAIL, RIDER, CAPE }

const SKIN := Color(0.86, 0.66, 0.52)
const HAIR := Color(0.72, 0.55, 0.32)
const WOOD := Color(0.62, 0.46, 0.30)
const STEEL := Color(0.62, 0.65, 0.70)

static var _made := {}


class Block:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv2 := PackedVector2Array()
	var joint := PackedFloat32Array()

	## A tapered block with sides facets. size and top are full widths (x, z); lean moves the top.
	func block(foot: Vector3, height: float, size: Vector2, top: Vector2, color: Color, limb: int, paint := 0, pivot := Vector3.ZERO, sides := 6, lean := Vector3.ZERO, cap := true) -> void:
		var up := Vector3(0, height, 0) + lean
		for i in sides:
			var a0 := TAU * (i + 0.5) / sides
			var a1 := TAU * (i + 1.5) / sides
			var b0 := foot + Vector3(cos(a0) * size.x, 0, sin(a0) * size.y) * 0.5
			var b1 := foot + Vector3(cos(a1) * size.x, 0, sin(a1) * size.y) * 0.5
			var t0 := foot + up + Vector3(cos(a0) * top.x, 0, sin(a0) * top.y) * 0.5
			var t1 := foot + up + Vector3(cos(a1) * top.x, 0, sin(a1) * top.y) * 0.5
			tri(b0, b1, t1, color, limb, paint, pivot)
			tri(b0, t1, t0, color, limb, paint, pivot)
			if cap:
				tri(foot + up, t0, t1, color, limb, paint, pivot)
				tri(foot, b1, b0, color, limb, paint, pivot)

	## A bar from a to b, square section r wide.
	func bar(a: Vector3, b: Vector3, r: float, color: Color, limb: int, paint := 0, pivot := Vector3.ZERO, r2 := -1.0) -> void:
		if r2 < 0.0:
			r2 = r
		var dir := (b - a).normalized()
		var x := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := x.cross(dir)
		for i in 4:
			var u0 := (x * cos(i * PI / 2) + y * sin(i * PI / 2)) * 0.7
			var u1 := (x * cos((i + 1) * PI / 2) + y * sin((i + 1) * PI / 2)) * 0.7
			tri(a + u0 * r, b + u1 * r2, a + u1 * r, color, limb, paint, pivot)
			tri(a + u0 * r, b + u0 * r2, b + u1 * r2, color, limb, paint, pivot)
			tri(a, a + u0 * r, a + u1 * r, color, limb, paint, pivot)
			tri(b, b + u1 * r2, b + u0 * r2, color, limb, paint, pivot)

	func tri(a: Vector3, b: Vector3, d: Vector3, color: Color, limb: int, paint: int, pivot: Vector3) -> void:
		var middle := (a + b + d) / 3.0
		var flat := (d - a).cross(b - a)
		if flat.length_squared() < 1e-12:
			return
		for p: Vector3 in [a, b, d]:
			v.append(p)
			n.append(flat.normalized())
			c.append(color)
			uv2.append(Vector2(limb, paint))
			joint.append_array([pivot.x, pivot.y, pivot.z])

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		arrays[Mesh.ARRAY_CUSTOM0] = joint
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m


static func shape(kind: String) -> ArrayMesh:
	if not _made.has(kind):
		var b := Block.new()
		match kind:
			"person": _person(b)
			"rider": _horse(b)
			"elk": _elk(b)
			"wolf": _wolf(b)
		_made[kind] = b.mesh()
	return _made[kind]


## A villager with everything they might carry; the shader hides what is not in hand. Looks along +z.
static func _person(b: Block) -> void:
	var y := 0.0
	var hip := Vector3(0, y + 0.82, 0)
	for s: float in [-1.0, 1.0]:
		var leg := Limb.LEG_L if s < 0.0 else Limb.LEG_R
		var arm := Limb.ARM_L if s < 0.0 else Limb.ARM_R
		b.block(Vector3(s * 0.12, y, 0), 0.82, Vector2(0.17, 0.20), Vector2(0.21, 0.24), Color(0.36, 0.29, 0.22), leg, 0, hip + Vector3(s * 0.12, 0, 0), 5)
		b.block(Vector3(s * 0.12, y, 0.04), 0.13, Vector2(0.18, 0.36), Vector2(0.17, 0.26), Color(0.28, 0.19, 0.12), leg, 0, hip + Vector3(s * 0.12, 0, 0), 5)
		var shoulder := Vector3(s * 0.27, y + 1.40, 0)
		b.block(shoulder + Vector3(s * 0.04, -0.58, 0.02), 0.60, Vector2(0.13, 0.14), Vector2(0.18, 0.19), Color.WHITE, arm, 1, shoulder, 5)
		b.block(shoulder + Vector3(s * 0.04, -0.69, 0.02), 0.13, Vector2(0.12, 0.13), Vector2(0.12, 0.13), SKIN, arm, 0, shoulder, 5)
	# a long belted coat with a painted hem
	b.block(Vector3(0, y + 0.52, 0), 0.42, Vector2(0.62, 0.50), Vector2(0.44, 0.34), Color.WHITE, Limb.BODY, 1, hip, 7)
	b.block(Vector3(0, y + 0.50, 0), 0.09, Vector2(0.65, 0.53), Vector2(0.62, 0.50), Color.WHITE, Limb.BODY, 2, hip, 7)
	b.block(Vector3(0, y + 0.92, 0), 0.08, Vector2(0.47, 0.37), Vector2(0.47, 0.37), Color(0.35, 0.22, 0.13), Limb.BODY, 0, hip, 7)
	b.block(Vector3(0, y + 0.98, 0), 0.48, Vector2(0.44, 0.33), Vector2(0.54, 0.34), Color.WHITE, Limb.BODY, 1, hip, 7)
	var neck := Vector3(0, y + 1.46, 0)
	b.block(neck, 0.10, Vector2(0.20, 0.20), Vector2(0.18, 0.18), Color.WHITE, Limb.HEAD, 2, neck, 6)
	b.block(neck + Vector3(0, 0.07, 0.01), 0.30, Vector2(0.24, 0.26), Vector2(0.28, 0.29), SKIN, Limb.HEAD, 0, neck, 7)
	b.block(neck + Vector3(0, 0.03, 0.11), 0.17, Vector2(0.16, 0.10), Vector2(0.22, 0.12), HAIR, Limb.HEAD, 0, neck, 5)
	b.block(neck + Vector3(0, 0.30, -0.01), 0.11, Vector2(0.36, 0.38), Vector2(0.34, 0.35), Color(0.50, 0.38, 0.27), Limb.HEAD, 0, neck, 7)
	b.block(neck + Vector3(0, 0.40, -0.01), 0.18, Vector2(0.30, 0.31), Vector2(0.06, 0.06), Color.WHITE, Limb.HEAD, 2, neck, 7)
	var hand := Vector3(0.32, y + 0.78, 0.04)
	var pivot := Vector3(0.27, y + 1.40, 0)
	# spear, upright in the right hand
	b.bar(Vector3(hand.x, y + 0.02, 0.10), Vector3(hand.x, y + 2.35, 0.10), 0.036, WOOD, Limb.SPEAR, 0, pivot)
	b.bar(Vector3(hand.x, y + 2.33, 0.10), Vector3(hand.x, y + 2.72, 0.10), 0.075, STEEL, Limb.SPEAR, 0, pivot, 0.005)
	# round shield on the left arm
	b.block(Vector3(-0.42, y + 0.98, 0.14), 0.05, Vector2(0.68, 0.68), Vector2(0.60, 0.60), Color.WHITE, Limb.SHIELD, 2, Vector3(-0.42, y + 1.0, 0.14), 9)
	b.block(Vector3(-0.42, y + 1.02, 0.14), 0.06, Vector2(0.22, 0.22), Vector2(0.10, 0.10), STEEL, Limb.SHIELD, 0, Vector3(-0.42, y + 1.0, 0.14), 6)
	# axe
	b.bar(hand + Vector3(0, -0.05, -0.12), hand + Vector3(0, 0.0, 0.62), 0.036, WOOD, Limb.AXE, 0, pivot)
	b.block(hand + Vector3(0, -0.16, 0.56), 0.18, Vector2(0.04, 0.14), Vector2(0.04, 0.10), STEEL, Limb.AXE, 0, pivot, 4)
	# sack on the back
	b.block(Vector3(0, y + 0.95, -0.34), 0.52, Vector2(0.40, 0.34), Vector2(0.24, 0.20), Color(0.78, 0.68, 0.48), Limb.SACK, 0, hip, 6)
	# bow in the left hand
	for s: float in [-1.0, 1.0]:
		b.bar(Vector3(-0.32, y + 0.80, 0.16), Vector3(-0.32, y + 0.80 + s * 0.42, 0.10), 0.035, WOOD, Limb.BOW, 0, Vector3(-0.27, y + 1.40, 0))
		b.bar(Vector3(-0.32, y + 0.80 + s * 0.42, 0.10), Vector3(-0.32, y + 0.80 + s * 0.66, -0.06), 0.03, WOOD, Limb.BOW, 0, Vector3(-0.27, y + 1.40, 0), 0.012)
	# torch
	b.bar(hand + Vector3(0, 0, -0.05), hand + Vector3(0, 0.12, 0.60), 0.045, WOOD, Limb.TORCH, 0, pivot)
	b.block(hand + Vector3(0, 0.10, 0.62), 0.24, Vector2(0.15, 0.15), Vector2(0.05, 0.05), Color(1.0, 0.55, 0.15), Limb.TORCH, 3, pivot, 5)


static func _legs(b: Block, x: float, z0: float, z1: float, h: float, thick: float, color: Color, hoof: Color) -> void:
	for f: Array in [[-x, z1, Limb.LEG_FL], [x, z1, Limb.LEG_FR], [-x, z0, Limb.LEG_BL], [x, z0, Limb.LEG_BR]]:
		var top := Vector3(f[0], h, f[1])
		b.block(Vector3(f[0], h * 0.48, f[1]), h * 0.62, Vector2(thick, thick * 1.1), Vector2(thick * 1.7, thick * 2.3), color, f[2], 1, top, 5)
		b.block(Vector3(f[0], 0.10, f[1]), h * 0.42, Vector2(thick * 0.72, thick * 0.8), Vector2(thick * 0.9, thick), color, f[2], 1, top, 5)
		b.block(Vector3(f[0], 0.0, f[1] + 0.02), 0.13, Vector2(thick * 1.15, thick * 1.4), Vector2(thick * 0.8, thick * 0.9), hoof, f[2], 0, top, 5)


## Horse and rider as one figure. The rider is a limb of his own, so a horse can run home without him.
static func _horse(b: Block) -> void:
	var coat := Color.WHITE
	var dark := Color(0.16, 0.12, 0.10)
	_legs(b, 0.20, -0.72, 0.70, 1.08, 0.14, coat, dark)
	b.block(Vector3(0, 0.92, -0.72), 0.62, Vector2(0.46, 0.66), Vector2(0.42, 0.56), coat, Limb.BODY, 1, Vector3(0, 1.1, 0), 7)
	b.block(Vector3(0, 0.95, 0.0), 0.52, Vector2(0.54, 1.30), Vector2(0.46, 1.20), coat, Limb.BODY, 1, Vector3(0, 1.1, 0), 8)
	b.block(Vector3(0, 0.90, 0.68), 0.66, Vector2(0.46, 0.60), Vector2(0.36, 0.46), coat, Limb.BODY, 1, Vector3(0, 1.1, 0), 7)
	var neck := Vector3(0, 1.35, 0.78)
	b.block(neck + Vector3(0, -0.05, 0), 0.78, Vector2(0.30, 0.50), Vector2(0.18, 0.28), coat, Limb.HEAD, 1, neck, 6, Vector3(0, 0, 0.42))
	b.block(neck + Vector3(0, 0.02, -0.17), 0.80, Vector2(0.09, 0.22), Vector2(0.07, 0.12), dark, Limb.HEAD, 0, neck, 4, Vector3(0, 0, 0.42))
	b.bar(neck + Vector3(0, 0.72, 0.42), neck + Vector3(0, 0.50, 0.98), 0.21, coat, Limb.HEAD, 1, neck, 0.13)
	for s: float in [-1.0, 1.0]:
		b.block(neck + Vector3(s * 0.07, 0.80, 0.42), 0.15, Vector2(0.07, 0.05), Vector2(0.01, 0.01), coat, Limb.HEAD, 1, neck, 4)
	b.block(Vector3(0, 0.60, -1.08), 0.80, Vector2(0.16, 0.14), Vector2(0.10, 0.10), dark, Limb.TAIL, 0, Vector3(0, 1.40, -1.0), 5)
	# saddle cloth
	b.block(Vector3(0, 1.18, -0.05), 0.33, Vector2(0.62, 0.66), Vector2(0.44, 0.58), Color.WHITE, Limb.RIDER, 2, Vector3(0, 1.4, 0), 6)
	# the rider: trousers, coat, pointed hat, lance and round shield
	for s: float in [-1.0, 1.0]:
		b.block(Vector3(s * 0.33, 0.86, 0.12), 0.66, Vector2(0.17, 0.20), Vector2(0.22, 0.26), Color(0.30, 0.24, 0.22), Limb.RIDER, 0, Vector3(0, 1.4, 0), 5, Vector3(-s * 0.12, 0, -0.10))
		b.block(Vector3(s * 0.33, 0.78, 0.18), 0.12, Vector2(0.15, 0.32), Vector2(0.15, 0.22), Color(0.20, 0.13, 0.10), Limb.RIDER, 0, Vector3(0, 1.4, 0), 5)
	var y := 0.74
	b.block(Vector3(0, 1.42, -0.04), 0.20, Vector2(0.56, 0.52), Vector2(0.44, 0.36), Color(0.45, 0.26, 0.20), Limb.RIDER, 4, Vector3(0, 1.4, 0), 7)
	b.block(Vector3(0, 1.60, -0.04), 0.56, Vector2(0.44, 0.34), Vector2(0.52, 0.34), Color(0.45, 0.26, 0.20), Limb.RIDER, 4, Vector3(0, 1.4, 0), 7)
	b.block(Vector3(0, 1.58, -0.04), 0.08, Vector2(0.47, 0.37), Vector2(0.47, 0.37), Color(0.75, 0.58, 0.25), Limb.RIDER, 0, Vector3(0, 1.4, 0), 7)
	b.block(Vector3(0, 2.17, -0.02), 0.32, Vector2(0.24, 0.26), Vector2(0.26, 0.28), Color(0.74, 0.55, 0.42), Limb.RIDER, 0, Vector3(0, 1.4, 0), 7)
	b.block(Vector3(0, 2.40, -0.03), 0.14, Vector2(0.40, 0.42), Vector2(0.36, 0.38), Color(0.32, 0.24, 0.18), Limb.RIDER, 0, Vector3(0, 1.4, 0), 7)
	b.block(Vector3(0, 2.52, -0.03), 0.34, Vector2(0.28, 0.30), Vector2(0.03, 0.03), Color(0.45, 0.26, 0.20), Limb.RIDER, 4, Vector3(0, 1.4, 0), 7)
	for s: float in [-1.0, 1.0]:
		var shoulder := Vector3(s * 0.27, 1.40 + y, -0.02)
		b.bar(shoulder, shoulder + Vector3(s * 0.08, -0.36, 0.14), 0.15, Color(0.45, 0.26, 0.20), Limb.ARM_R if s > 0.0 else Limb.RIDER, 4, shoulder, 0.12)
		b.bar(shoulder + Vector3(s * 0.08, -0.36, 0.14), shoulder + Vector3(s * 0.02, -0.40, 0.46), 0.11, Color(0.45, 0.26, 0.20), Limb.ARM_R if s > 0.0 else Limb.RIDER, 4, shoulder, 0.09)
	var grip := Vector3(0.29, 1.74, 0.44)
	b.bar(grip + Vector3(0, -0.55, -0.55), grip + Vector3(0, 1.05, 1.05), 0.036, WOOD, Limb.ARM_R, 0, Vector3(0.27, 2.14, 0))
	b.bar(grip + Vector3(0, 1.04, 1.04), grip + Vector3(0, 1.30, 1.30), 0.075, STEEL, Limb.ARM_R, 0, Vector3(0.27, 2.14, 0), 0.005)
	b.bar(grip + Vector3(0, 0.92, 0.92), grip + Vector3(0, 0.66, 0.80), 0.10, Color(0.75, 0.20, 0.15), Limb.ARM_R, 0, Vector3(0.27, 2.14, 0), 0.02)


static func _elk(b: Block) -> void:
	var coat := Color(0.36, 0.26, 0.19)
	var pale := Color(0.62, 0.52, 0.42)
	_legs(b, 0.24, -0.78, 0.74, 1.42, 0.16, pale, Color(0.14, 0.11, 0.09))
	b.block(Vector3(0, 1.20, -0.74), 0.72, Vector2(0.54, 0.76), Vector2(0.44, 0.60), coat, Limb.BODY, 0, Vector3(0, 1.4, 0), 7)
	b.block(Vector3(0, 1.20, 0.0), 0.72, Vector2(0.62, 1.50), Vector2(0.48, 1.36), coat, Limb.BODY, 0, Vector3(0, 1.4, 0), 8)
	b.block(Vector3(0, 1.14, 0.72), 1.02, Vector2(0.58, 0.76), Vector2(0.34, 0.52), coat, Limb.BODY, 0, Vector3(0, 1.4, 0), 7)
	var neck := Vector3(0, 1.86, 0.92)
	b.block(neck + Vector3(0, -0.18, 0), 0.52, Vector2(0.36, 0.62), Vector2(0.24, 0.36), coat, Limb.HEAD, 0, neck, 6, Vector3(0, 0, 0.42))
	b.bar(neck + Vector3(0, 0.36, 0.40), neck + Vector3(0, 0.06, 1.16), 0.27, coat, Limb.HEAD, 0, neck, 0.20)
	b.block(neck + Vector3(0, -0.10, 1.14), 0.24, Vector2(0.24, 0.24), Vector2(0.20, 0.20), pale, Limb.HEAD, 0, neck, 6)
	b.block(neck + Vector3(0, -0.52, 0.46), 0.46, Vector2(0.05, 0.05), Vector2(0.14, 0.18), coat, Limb.HEAD, 0, neck, 5)
	for s: float in [-1.0, 1.0]:
		b.block(neck + Vector3(s * 0.15, 0.44, 0.34), 0.16, Vector2(0.10, 0.06), Vector2(0.02, 0.02), coat, Limb.HEAD, 0, neck, 4, Vector3(s * 0.10, 0, -0.04))
		# broad palms with points
		var root := neck + Vector3(s * 0.10, 0.46, 0.42)
		b.bar(root, root + Vector3(s * 0.42, 0.10, -0.04), 0.075, pale, Limb.HEAD, 0, neck, 0.09)
		b.bar(root + Vector3(s * 0.40, 0.08, -0.04), root + Vector3(s * 0.86, 0.46, -0.16), 0.24, pale, Limb.HEAD, 0, neck, 0.16)
		for i in 4:
			var from := root + Vector3(s * (0.50 + i * 0.12), 0.18 + i * 0.10, -0.06 - i * 0.03)
			b.bar(from, from + Vector3(s * (0.02 + i * 0.09), 0.36, 0.14 - i * 0.07), 0.07, pale, Limb.HEAD, 0, neck, 0.02)
	b.block(Vector3(0, 1.66, -1.12), 0.14, Vector2(0.10, 0.08), Vector2(0.06, 0.05), coat, Limb.TAIL, 0, Vector3(0, 1.75, -1.0), 4)
	# collar and traces
	b.block(Vector3(0, 1.30, 0.98), 0.80, Vector2(0.62, 0.20), Vector2(0.46, 0.18), Color(0.62, 0.16, 0.12), Limb.BODY, 5, Vector3(0, 1.4, 0), 8)


static func _wolf(b: Block) -> void:
	var coat := Color.WHITE
	_legs(b, 0.12, -0.42, 0.38, 0.52, 0.075, coat, Color(0.25, 0.24, 0.24))
	b.block(Vector3(0, 0.46, -0.36), 0.32, Vector2(0.24, 0.40), Vector2(0.18, 0.30), coat, Limb.BODY, 1, Vector3(0, 0.55, 0), 6)
	b.block(Vector3(0, 0.45, 0.02), 0.34, Vector2(0.27, 0.80), Vector2(0.18, 0.70), coat, Limb.BODY, 1, Vector3(0, 0.55, 0), 7)
	b.block(Vector3(0, 0.42, 0.38), 0.44, Vector2(0.30, 0.38), Vector2(0.20, 0.28), coat, Limb.BODY, 1, Vector3(0, 0.55, 0), 6)
	var neck := Vector3(0, 0.76, 0.46)
	b.bar(neck + Vector3(0, -0.02, -0.04), neck + Vector3(0, 0.10, 0.26), 0.27, coat, Limb.HEAD, 1, neck, 0.23)
	b.bar(neck + Vector3(0, 0.09, 0.24), neck + Vector3(0, 0.02, 0.52), 0.15, coat, Limb.HEAD, 1, neck, 0.08)
	b.block(neck + Vector3(0, -0.01, 0.51), 0.06, Vector2(0.07, 0.06), Vector2(0.05, 0.05), Color(0.1, 0.09, 0.09), Limb.HEAD, 0, neck, 4)
	for s: float in [-1.0, 1.0]:
		b.block(neck + Vector3(s * 0.08, 0.18, 0.16), 0.13, Vector2(0.08, 0.05), Vector2(0.01, 0.01), coat, Limb.HEAD, 1, neck, 4)
	b.bar(Vector3(0, 0.70, -0.52), Vector3(0, 0.44, -1.02), 0.13, coat, Limb.TAIL, 1, Vector3(0, 0.70, -0.52), 0.05)
