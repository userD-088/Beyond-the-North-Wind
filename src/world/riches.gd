class_name Riches extends RefCounted
## Small pictures of what masons, scholars and the crown need, see Goods.

const C := preload("res://src/world/carpenter.gd")
const M := preload("res://src/world/mason.gd")
const S := preload("res://src/world/stone_plans.gd")
const RED := Kit.OXBLOOD
const BLUE := Kit.TURQUOISE
const GOLD := Kit.GOLD
const LEAF := Mason.LEAF
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const STEEL := Color(0.72, 0.74, 0.78)
const CREAM := Color(0.93, 0.87, 0.70)
const INK := Color(0.10, 0.08, 0.09)
const PURPLE := Color(0.40, 0.09, 0.34)
const CLAY := Kit.Stuff.CLAY
const CLOTH := Kit.Stuff.CLOTH
const IRON := Kit.Stuff.IRON
const GEM := Kit.Stuff.WATER        # smooth, wet and deep in colour: glass and precious stones


static func draw(k: Kit, what: String) -> bool:
	k.crook = 0.0
	match what:
		# --- what walls are made of ---
		"limestone":
			for e: Array in [[Vector3(-0.34, 0.24, 0.02), 0.06], [Vector3(0.38, 0.24, -0.05), -0.10], [Vector3(0.02, 0.70, -0.02), 0.22]]:
				k.box(e[0], Vector3(0.66, 0.44, 0.60), k.tint(M.LIME, 0.08), Kit.Stuff.SLABS, Basis(Y, e[1]))
			k.inside(Transform3D(Basis(Z, -0.9), Vector3(0.10, 0.96, 0.30)), func() -> void:
				k.beam(Vector3(0, -0.42, 0), Vector3(0, 0.34, 0), 0.035, Kit.HONEY, 8, Kit.Stuff.PLANK)
				k.box(Vector3(0, 0.34, 0), Vector3(0.40, 0.15, 0.15), STEEL * 0.75, IRON))
		"sand":
			k.lathe(Vector3.ZERO, [Vector2(0.72, 0), Vector2(0.58, 0.10), Vector2(0.34, 0.34), Vector2(0.14, 0.52), Vector2(0.0, 0.56)], S.SAND * 1.06, CLAY, 20)
			k.lathe(Vector3(0.38, 0, 0.34), [Vector2(0.42, 0), Vector2(0.24, 0.14), Vector2(0.0, 0.24)], S.SAND, CLAY, 16)
			k.inside(Transform3D(Basis(Z, 0.62) * Basis(X, 0.15), Vector3(-0.02, 0.30, 0.10)), func() -> void:
				k.beam(Vector3(0, 0.0, 0), Vector3(0, 1.02, 0), 0.040, Kit.HONEY, 8, Kit.Stuff.PLANK)
				k.carve(PackedVector2Array([Vector2(-0.17, 0.10), Vector2(0.17, 0.10), Vector2(0.18, -0.22), Vector2(0.0, -0.36), Vector2(-0.18, -0.22)]), 0.05, Kit.CUT, -0.02, Kit.Stuff.PLANK, true))
		"chalk":
			for i in 8:
				var a := i * 2.4
				var r := 0.44 * sqrt(i / 8.0)
				k.blob(Vector3(cos(a) * r, 0.17 + 0.30 * (1.0 - i / 8.0), sin(a) * r), Vector3(0.46, 0.36, 0.40), k.tint(Color(0.98, 0.98, 0.96), 0.03), CLAY, 0.16, 4, 7)
			k.beam(Vector3(0.20, 0.07, 0.56), Vector3(0.62, 0.07, 0.42), 0.055, Color(0.98, 0.97, 0.94), 9, CLAY)
			k.beam(Vector3(0.34, 0.07, 0.68), Vector3(0.66, 0.07, 0.66), 0.050, RED * 1.25, 9, CLAY)
		"mortar":
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0, 0.22, s * 0.36), Vector3(1.36, 0.34, 0.06), Kit.HONEY, Kit.Stuff.PLANK, Basis(X, s * 0.22))
				k.box(Vector3(s * 0.64, 0.22, 0), Vector3(0.06, 0.34, 0.70), Kit.HONEY * 0.92, Kit.Stuff.PLANK)
			k.box(Vector3(0, 0.08, 0), Vector3(1.26, 0.06, 0.62), Kit.DARK, Kit.Stuff.PLANK)
			for i in 9:
				k.blob(Vector3(-0.48 + i * 0.12, 0.30 + 0.05 * sin(i * 2.1), 0.06 * cos(i * 1.7)), Vector3(0.36, 0.22, 0.50), k.tint(Color(0.82, 0.80, 0.75), 0.05), CLAY, 0.06, 4, 8)
			k.inside(Transform3D(Basis(Z, -0.75) * Basis(Y, 0.3), Vector3(0.14, 0.52, 0.06)), func() -> void:
				k.carve(PackedVector2Array([Vector2(-0.15, 0.06), Vector2(0.15, 0.06), Vector2(0.0, -0.34)]), 0.03, STEEL, 0.0, IRON, true)
				k.tube([Vector3(0, 0.04, 0.02), Vector3(0, 0.16, 0.10), Vector3(0, 0.24, 0.02)] as Array[Vector3], [0.022, 0.022, 0.022] as Array[float], STEEL * 0.8, IRON, 6)
				k.beam(Vector3(0, 0.22, 0.02), Vector3(0, 0.52, 0.02), 0.045, Kit.CUT, 8, Kit.Stuff.PLANK))
		"brick":
			for r in 4:
				for i in 3 - (r + 1) / 2 if r < 3 else 1:
					for z: float in [-0.17, 0.17]:
						k.box(Vector3(-0.40 + i * 0.44 + r * 0.19 + (0.0 if r < 3 else -0.05), 0.10 + r * 0.19, z), Vector3(0.42, 0.17, 0.32), k.tint(M.BRICK * 1.08, 0.14), CLAY, Basis(Y, 0.0 if r < 3 else 0.5))
			k.box(Vector3(0.48, 0.10, 0.60), Vector3(0.42, 0.17, 0.30), k.tint(M.BRICK * 1.08, 0.1), CLAY, Basis(Y, -0.5))
		"glass":
			var green := Color(0.52, 0.80, 0.70)
			k.lathe(Vector3(-0.26, 0, 0), [Vector2(0.19, 0), Vector2(0.17, 0.04), Vector2(0.045, 0.09), Vector2(0.045, 0.24), Vector2(0.20, 0.36), Vector2(0.31, 0.62), Vector2(0.34, 0.98), Vector2(0.31, 0.98), Vector2(0.28, 0.62), Vector2(0.0, 0.40)], green, GEM, 22)
			k.lathe(Vector3(-0.26, 0.62, 0), [Vector2(0.315, 0), Vector2(0.335, 0.03), Vector2(0.325, 0.06)], LEAF, IRON, 22)
			k.lathe(Vector3(0.36, 0, 0.14), [Vector2(0.26, 0), Vector2(0.31, 0.10), Vector2(0.29, 0.30), Vector2(0.10, 0.48), Vector2(0.065, 0.66), Vector2(0.11, 0.72), Vector2(0.06, 0.72)], Color(0.34, 0.56, 0.82), GEM, 20)
		"bead":
			var cord := func(t: float) -> Vector3: return Vector3(cos(t) * 0.60, 0.10 + 0.05 * sin(t * 3.0), sin(t) * 0.42)
			for i in 17:
				var t := i / 17.0 * TAU
				var big := i % 4 == 0
				k.blob(cord.call(t), Vector3.ONE * (0.27 if big else 0.19), [Color(0.10, 0.34, 0.78), Color(0.95, 0.78, 0.22), Color(0.22, 0.66, 0.58), Color(0.86, 0.20, 0.14), Color(0.93, 0.93, 0.95)][i % 5], GEM, 0.0, 7, 12)
				if big:
					for j in 5:
						var a := TAU * j / 5.0
						k.blob(cord.call(t) + Vector3(cos(a) * 0.095, 0.07, sin(a) * 0.095), Vector3.ONE * 0.055, CREAM, CLAY, 0.0, 4, 6)
			for i in 5:
				k.blob(Vector3(-0.16 + i * 0.09, 0.10, -0.06 + (i % 2) * 0.16), Vector3.ONE * 0.18, [Color(0.86, 0.20, 0.14), Color(0.22, 0.66, 0.58), Color(0.95, 0.78, 0.22), Color(0.10, 0.34, 0.78), Color(0.93, 0.93, 0.95)][i], GEM, 0.0, 7, 12)
		# --- the larder of a city ---
		"cucumber":
			for e: Array in [[Vector3(0, 0.17, 0.20), 0.25, 1.0], [Vector3(0.0, 0.17, -0.16), -0.15, 0.94], [Vector3(-0.02, 0.45, 0.02), 0.55, 0.90]]:
				k.inside(Transform3D(Basis(Y, e[1]) * Basis.from_scale(Vector3.ONE * e[2]), e[0]), func() -> void:
					k.tube([Vector3(-0.62, 0.03, 0), Vector3(-0.44, 0.0, 0), Vector3(0, -0.02, 0), Vector3(0.44, 0.0, 0), Vector3(0.62, 0.04, 0)] as Array[Vector3], [0.05, 0.145, 0.165, 0.145, 0.05] as Array[float], Color(0.26, 0.46, 0.16), CLAY, 12, Color(0, 0, 0, 0), Z)
					for i in 14:
						var a := i * 1.9
						k.blob(Vector3(-0.45 + i * 0.07, cos(a) * 0.155, sin(a) * 0.155), Vector3.ONE * 0.05, Color(0.50, 0.66, 0.26), CLAY, 0.0, 3, 5)
					k.beam(Vector3(-0.60, 0.03, 0), Vector3(-0.76, 0.10, 0.02), 0.022, Color(0.36, 0.48, 0.20), 5, Kit.Stuff.WICKER))
			for i in 2:
				k.beam(Vector3(0.44 + i * 0.16, 0.02, 0.52 - i * 0.12), Vector3(0.46 + i * 0.16, 0.06, 0.55 - i * 0.12), 0.15, Color(0.84, 0.92, 0.62), 14, CLAY)
		"pickle":
			k.lathe(Vector3.ZERO, [Vector2(0.34, 0), Vector2(0.46, 0.18), Vector2(0.47, 0.50), Vector2(0.38, 0.72), Vector2(0.42, 0.80), Vector2(0.36, 0.80), Vector2(0.0, 0.70)], Color(0.62, 0.44, 0.30), CLAY, 22)
			for y: float in [0.24, 0.48]:
				k.lathe(Vector3(0, y, 0), [Vector2(0.475, 0), Vector2(0.482, 0.03), Vector2(0.475, 0.06)], CREAM, CLAY, 22)
			for i in 6:
				var a := i * 1.05 + 0.3
				k.inside(Transform3D(Basis(Y, -a) * Basis(Z, -0.42), Vector3(cos(a) * 0.17, 0.74, sin(a) * 0.17)), func() -> void:
					k.tube([Vector3(0, -0.10, 0), Vector3(0, 0.12, 0), Vector3(0, 0.26, 0), Vector3(0, 0.33, 0)] as Array[Vector3], [0.10, 0.105, 0.085, 0.03] as Array[float], k.tint(Color(0.44, 0.52, 0.18), 0.12), CLAY, 10))
			for i in 7:       # dill
				var a := i * 0.9
				k.beam(Vector3(0.05, 0.78, 0), Vector3(0.05 + cos(a) * 0.20, 1.28 + 0.05 * sin(i * 2.0), sin(a) * 0.20), 0.012, Color(0.48, 0.58, 0.22), 4, Kit.Stuff.WICKER)
				k.blob(Vector3(0.05 + cos(a) * 0.20, 1.28 + 0.05 * sin(i * 2.0), sin(a) * 0.20), Vector3(0.13, 0.05, 0.13), Color(0.82, 0.78, 0.24), Kit.Stuff.MOSS, 0.1, 3, 6)
		"saffron":
			for e: Array in [[Vector3(-0.30, 0, 0.0), 0.90, -0.10], [Vector3(0.16, 0, -0.12), 1.08, 0.08], [Vector3(0.0, 0, 0.26), 0.70, 0.0]]:
				k.inside(Transform3D(Basis(Z, e[2]) * Basis.from_scale(Vector3.ONE * e[1]), e[0]), func() -> void:
					k.beam(Vector3.ZERO, Vector3(0, 0.52, 0), 0.030, Color(0.86, 0.84, 0.72), 7, CLAY)
					for i in 6:
						var a := TAU * i / 6.0
						k.inside(Transform3D(Basis(Y, a) * Basis(X, 0.34), Vector3(0, 0.50, 0)), func() -> void:
							k.carve(PackedVector2Array([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.11, 0.24), Vector2(0.06, 0.44), Vector2(0, 0.50), Vector2(-0.06, 0.44), Vector2(-0.11, 0.24)]), 0.02, k.tint(Color(0.56, 0.34, 0.76), 0.08), 0.05, CLOTH, true))
					for i in 3:
						var a := TAU * i / 3.0 + 0.5
						k.tube([Vector3(0, 0.50, 0), Vector3(cos(a) * 0.05, 0.82, sin(a) * 0.05), Vector3(cos(a) * 0.16, 1.06, sin(a) * 0.16)] as Array[Vector3], [0.014, 0.018, 0.026] as Array[float], Color(0.95, 0.26, 0.04), CLAY, 5)
					for i in 4:
						k.beam(Vector3(0, 0.02, 0), Vector3(cos(i * 1.7) * 0.28, 0.52, sin(i * 1.7) * 0.28), 0.014, Color(0.30, 0.46, 0.20), 4, Kit.Stuff.WICKER))
			k.lathe(Vector3(0.52, 0, 0.36), [Vector2(0.10, 0), Vector2(0.25, 0.11), Vector2(0.22, 0.12), Vector2(0, 0.06)], STEEL, IRON, 16)
			for i in 26:
				k.beam(Vector3(0.52 + k.rng.randf_range(-0.14, 0.14), 0.12, 0.36 + k.rng.randf_range(-0.14, 0.14)), Vector3(0.52 + k.rng.randf_range(-0.14, 0.14), 0.17, 0.36 + k.rng.randf_range(-0.14, 0.14)), 0.012, Color(0.90, 0.22, 0.03), 4, CLAY)
		"sugar":        # one white loaf, and a piece that somebody has broken off
			k.lathe(Vector3(-0.14, 0, 0), [Vector2(0.38, 0), Vector2(0.39, 0.12), Vector2(0.30, 0.50), Vector2(0.18, 0.86), Vector2(0.09, 1.02), Vector2(0.0, 1.06)], Color(0.99, 0.98, 0.96), CLAY, 20)
			k.lathe(Vector3(-0.14, -0.01, 0), [Vector2(0.42, 0), Vector2(0.43, 0.12), Vector2(0.365, 0.34), Vector2(0.34, 0.33)], Color(0.20, 0.32, 0.58), CLOTH, 20)
			for e: Array in [[Vector3(0.44, 0.11, 0.24), 0.26], [Vector3(0.28, 0.07, 0.50), 0.17], [Vector3(0.58, 0.06, 0.48), 0.14]]:
				k.blob(e[0], Vector3.ONE * e[1], Color(0.99, 0.98, 0.96), CLAY, 0.18, 4, 6)
		# --- cloth for a king ---
		"brocade", "flemish", "purple":
			var hue: Array = {"brocade": [Color(0.66, 0.10, 0.14), Color(0.14, 0.34, 0.50), LEAF], "flemish": [Color(0.13, 0.20, 0.42), Color(0.20, 0.38, 0.22), Color(0.52, 0.12, 0.12)], "purple": [PURPLE, PURPLE * 0.8, LEAF]}[what]
			for i in 2:
				k.beam(Vector3(-0.58, 0.20, -0.24 + i * 0.44), Vector3(0.58, 0.20, -0.24 + i * 0.44), 0.215, hue[i], 20, Kit.Stuff.WOVEN)
				for s: float in [-1.0, 1.0]:
					k.beam(Vector3(s * 0.585, 0.20, -0.24 + i * 0.44), Vector3(s * 0.60, 0.20, -0.24 + i * 0.44), 0.06, Kit.HONEY, 8, Kit.Stuff.PLANK)
			k.beam(Vector3(-0.56, 0.55, -0.02), Vector3(0.56, 0.55, -0.02), 0.20, hue[0] if what != "flemish" else hue[2], 20, Kit.Stuff.WOVEN)
			var at := func(i: int) -> Vector3: return Vector3(0, [0.74, 0.60, 0.43, 0.26, 0.10, 0.02][i], [0.06, 0.20, 0.27, 0.36, 0.46, 0.66][i])
			for i in 5:       # one length falls down over the others
				var a: Vector3 = at.call(i)
				var b: Vector3 = at.call(i + 1)
				k.quad(a - X * 0.40, a + X * 0.40, b + X * 0.40, b - X * 0.40, (hue[0] if what != "flemish" else hue[2]) * 1.1, Kit.Stuff.WOVEN)
				for s: float in [-1.0, 1.0]:
					if what != "flemish":
						k.quad(a + Vector3(s * 0.34 - 0.04, 0.006, 0.006), a + Vector3(s * 0.34 + 0.04, 0.006, 0.006), b + Vector3(s * 0.34 + 0.04, 0.006, 0.006), b + Vector3(s * 0.34 - 0.04, 0.006, 0.006), LEAF, IRON)
			if what == "brocade":       # cranes of gold thread
				for i in 2:
					k.inside(Transform3D(Basis(X, -0.45), Vector3(-0.19 + i * 0.36, 0.36, 0.325)), func() -> void: C.disc(k, Vector3.ZERO, 0.13, LEAF, 1, 0.012))
				for x: float in [-0.44, -0.22, 0.0, 0.22, 0.44]:
					k.beam(Vector3(x - 0.02, 0.20, 0.20), Vector3(x + 0.02, 0.20, 0.20), 0.221, LEAF, 20, IRON)
			elif what == "flemish":     # and the lead seal of the town it was woven in
				k.beam(Vector3(0.28, 0.46, 0.30), Vector3(0.28, 0.24, 0.42), 0.012, CREAM, 4, CLOTH)
				k.inside(Transform3D(Basis(X, -0.4), Vector3(0.28, 0.20, 0.43)), func() -> void: C.disc(k, Vector3.ZERO, 0.11, Color(0.50, 0.53, 0.58), 0, 0.03))
		"mantle":
			k.carve(PackedVector2Array([Vector2(-0.20, 1.20), Vector2(0.20, 1.20), Vector2(0.42, 1.06), Vector2(0.56, 0.62), Vector2(0.72, 0.0), Vector2(0.26, 0.05), Vector2(0.0, 0.0), Vector2(-0.26, 0.05), Vector2(-0.72, 0.0), Vector2(-0.56, 0.62), Vector2(-0.42, 1.06)]), 0.16, PURPLE, 0.0, CLOTH, true)
			for s: float in [-1.0, 1.0]:
				for i in 3:       # folds
					k.beam(Vector3(s * (0.14 + i * 0.09), 1.0 - i * 0.06, 0.16), Vector3(s * (0.20 + i * 0.19), 0.04, 0.17), 0.030, PURPLE * (0.72 + i * 0.1), 6, CLOTH)
				k.beam(Vector3(s * 0.045, 1.02, 0.18), Vector3(s * 0.10, 0.03, 0.19), 0.045, LEAF, 7, IRON)
			for row in 3:       # ermine on the shoulders
				for i in 9 - row:
					var a := PI + (i + 0.5) / (9.0 - row) * PI
					var r := Vector2(0.44 - row * 0.10, 0.34 - row * 0.085)
					k.blob(Vector3(-cos(a) * r.x, 1.18 + sin(a) * r.y, 0.17 + row * 0.03), Vector3(0.20, 0.19, 0.12), Color(0.97, 0.96, 0.93), Kit.Stuff.FUR, 0.06, 5, 8)
					if (i + row) % 2 == 0:
						k.blob(Vector3(-cos(a) * r.x, 1.14 + sin(a) * r.y, 0.235 + row * 0.03), Vector3(0.035, 0.10, 0.03), INK, Kit.Stuff.FUR, 0.0, 4, 5)
			k.blob(Vector3(0, 1.06, 0.30), Vector3(0.19, 0.19, 0.09), LEAF, IRON, 0.0, 6, 12)
			k.blob(Vector3(0, 1.06, 0.34), Vector3(0.10, 0.10, 0.07), Color(0.80, 0.08, 0.10), GEM, 0.0, 6, 10)
		# --- what people of the court like to own ---
		"chess":
			for i in 16:
				k.box(Vector3(-0.525 + (i % 4) * 0.35, 0.05, -0.525 + i / 4 * 0.35), Vector3(0.35, 0.08, 0.35), Color(0.88, 0.76, 0.54) if (i + i / 4) % 2 == 0 else Color(0.34, 0.19, 0.11), Kit.Stuff.PLANK)
			var bone := Color(0.96, 0.92, 0.80)
			k.lathe(Vector3(-0.18, 0.09, 0.0), [Vector2(0.22, 0), Vector2(0.23, 0.06), Vector2(0.15, 0.14), Vector2(0.13, 0.46), Vector2(0.20, 0.56), Vector2(0.17, 0.62), Vector2(0.10, 0.80), Vector2(0.0, 0.84)], bone, CLAY, 18)
			for i in 6:
				var a := TAU * i / 6.0
				k.beam(Vector3(-0.18 + cos(a) * 0.15, 0.69, sin(a) * 0.15), Vector3(-0.18 + cos(a) * 0.17, 0.86, sin(a) * 0.17), 0.030, bone, 5, CLAY, 0.012)
			k.lathe(Vector3(0.34, 0.09, 0.16), [Vector2(0.20, 0), Vector2(0.21, 0.06), Vector2(0.14, 0.13), Vector2(0.15, 0.24), Vector2(0, 0.26)], RED, CLAY, 18)
			k.inside(Transform3D(Basis(Y, -0.3), Vector3(0.28, 0.30, 0.16)), func() -> void: C._head(k, Vector3.ZERO, "horse", 0.52, RED, 1.0))
			for e: Array in [[Vector3(-0.50, 0.09, 0.46), bone], [Vector3(0.50, 0.09, -0.36), RED], [Vector3(0.06, 0.09, -0.46), RED]]:
				k.lathe(e[0], [Vector2(0.14, 0), Vector2(0.15, 0.05), Vector2(0.08, 0.12), Vector2(0.11, 0.24), Vector2(0.0, 0.34)], e[1], CLAY, 14)
		"enamel":
			k.inside(Transform3D(Basis(X, -0.25), Vector3(0, 0.62, 0)), func() -> void:
				k.beam(Vector3.ZERO, Z * 0.09, 0.60, LEAF, 32, IRON)
				k.beam(Vector3.ZERO, Z * 0.10, 0.54, Color(0.05, 0.16, 0.46), 32, GEM)
				for i in 8:       # cells of gold wire, each with its own colour
					var a := TAU * i / 8.0
					var at := Vector3(cos(a) * 0.40, sin(a) * 0.40, 0.095)
					k.blob(at, Vector3(0.19, 0.19, 0.05), LEAF, IRON, 0.0, 5, 12)
					k.blob(at + Z * 0.012, Vector3(0.135, 0.135, 0.05), [Color(0.78, 0.08, 0.10), Color(0.06, 0.56, 0.44), Color(0.95, 0.90, 0.78), Color(0.20, 0.62, 0.84)][i % 4], GEM, 0.0, 5, 12)
				C.disc(k, Vector3(0, 0, 0.09), 0.25, LEAF, 1, 0.035))
			k.lathe(Vector3(0, 1.20, -0.10), [Vector2(0.05, 0), Vector2(0.09, 0.04), Vector2(0.05, 0.09)], LEAF, IRON, 10)
		"incense":
			k.lathe(Vector3(0, 0.0, 0), [Vector2(0.20, 0), Vector2(0.22, 0.04), Vector2(0.08, 0.10), Vector2(0.10, 0.16), Vector2(0.34, 0.34), Vector2(0.38, 0.46), Vector2(0.36, 0.50), Vector2(0.24, 0.66), Vector2(0.08, 0.76), Vector2(0.06, 0.84), Vector2(0.0, 0.88)], LEAF, IRON, 18)
			for i in 8:
				var a := TAU * i / 8.0
				k.blob(Vector3(cos(a) * 0.30, 0.58, sin(a) * 0.30), Vector3(0.09, 0.12, 0.09), INK, CLAY, 0.0, 4, 6)
			for i in 3:
				var a := TAU * i / 3.0 + 0.5
				k.beam(Vector3(cos(a) * 0.37, 0.47, sin(a) * 0.37), Vector3(0, 1.36, 0), 0.013, LEAF * 0.85, 4, IRON)
			k.beam(Vector3(0, 0.88, 0), Vector3(0, 1.46, 0), 0.010, LEAF * 0.85, 4, IRON)
			for i in 7:       # tears of resin beside it
				var a := i * 2.4
				k.blob(Vector3(0.50 + cos(a) * 0.16 * sqrt(i / 3.0), 0.06, 0.34 + sin(a) * 0.14 * sqrt(i / 3.0)), Vector3(0.14, 0.11, 0.12), k.tint(Color(0.94, 0.80, 0.52), 0.08), CLAY, 0.1, 4, 7)
		"relic":        # a small house of gold for something very small
			k.box(Vector3(0, 0.05, 0), Vector3(1.10, 0.10, 0.62), LEAF * 0.86, IRON)
			k.box(Vector3(0, 0.34, 0), Vector3(0.96, 0.48, 0.48), LEAF, IRON)
			for i in 3:
				k.inside(C.turned(Vector3(-0.30 + i * 0.30, 0.13, 0.245)), func() -> void:
					M.ring(k, 0.18, 0.36, 0.035, 0.03, LEAF * 1.1)
					k.carve(M.arch(0.17, 0.35), 0.012, [Color(0.72, 0.08, 0.10), Color(0.06, 0.22, 0.56), Color(0.05, 0.46, 0.36)][i], 0.0, GEM))
			for s: float in [-1.0, 1.0]:
				k.quad(Vector3(-0.54, 0.92, 0), Vector3(0.54, 0.92, 0), Vector3(0.54, 0.56, s * 0.32), Vector3(-0.54, 0.56, s * 0.32), LEAF, IRON) if s > 0.0 else k.quad(Vector3(0.54, 0.92, 0), Vector3(-0.54, 0.92, 0), Vector3(-0.54, 0.56, s * 0.32), Vector3(0.54, 0.56, s * 0.32), LEAF, IRON)
				k.carve(PackedVector2Array([Vector2(-0.24, 0.57), Vector2(0.24, 0.57), Vector2(0.0, 0.88)]), 0.02, LEAF * 0.9, 0.0, IRON)
				k.inside(Transform3D(Basis(Y, s * PI / 2), Vector3(s * 0.49, 0, 0)), func() -> void: k.carve(PackedVector2Array([Vector2(-0.25, 0.57), Vector2(0.25, 0.57), Vector2(0.0, 0.90)]), 0.03, LEAF * 0.92, 0.0, IRON, true))
			for i in 4:
				k.blob(Vector3(-0.36 + i * 0.24, 0.74, 0.17), Vector3(0.10, 0.10, 0.07), [Color(0.80, 0.10, 0.10), Color(0.10, 0.34, 0.72)][i % 2], GEM, 0.0, 5, 9)
			for i in 9:
				k.blob(Vector3(-0.48 + i * 0.12, 0.95, 0), Vector3.ONE * 0.09, LEAF, IRON, 0.0, 4, 7)
		# --- scholars ---
		"gall":
			k.carve_flat(Vector3(0, 0.02, 0), PackedVector2Array([Vector2(-0.70, 0.02), Vector2(-0.44, 0.16), Vector2(-0.34, 0.06), Vector2(-0.16, 0.30), Vector2(-0.04, 0.12), Vector2(0.14, 0.36), Vector2(0.24, 0.14), Vector2(0.44, 0.26), Vector2(0.62, 0.0),
				Vector2(0.44, -0.26), Vector2(0.24, -0.14), Vector2(0.14, -0.36), Vector2(-0.04, -0.12), Vector2(-0.16, -0.30), Vector2(-0.34, -0.06), Vector2(-0.44, -0.16)]), 0.03, Color(0.50, 0.56, 0.22), CLOTH)
			k.beam(Vector3(-0.92, 0.05, 0), Vector3(0.58, 0.05, 0), 0.016, Color(0.72, 0.68, 0.36), 5, Kit.Stuff.WICKER)
			for e: Array in [[Vector3(-0.14, 0.24, 0.04), 0.40], [Vector3(0.24, 0.20, 0.10), 0.32], [Vector3(0.10, 0.19, -0.26), 0.30], [Vector3(-0.42, 0.14, 0.26), 0.25]]:
				k.blob(e[0], Vector3.ONE * e[1], k.tint(Color(0.62, 0.42, 0.24), 0.12), CLAY, 0.06, 8, 13)
				k.blob(e[0] + Vector3(0.03, e[1] * 0.36, e[1] * 0.30), Vector3.ONE * 0.05, Color(0.20, 0.12, 0.07), CLAY, 0.0, 4, 6)
		"ink":
			k.lathe(Vector3(-0.08, 0, 0.05), [Vector2(0.34, 0), Vector2(0.38, 0.06), Vector2(0.36, 0.28), Vector2(0.20, 0.42), Vector2(0.18, 0.50), Vector2(0.24, 0.56), Vector2(0.15, 0.56), Vector2(0.13, 0.48), Vector2(0.0, 0.48)], Color(0.16, 0.40, 0.44), GEM, 20)
			k.lathe(Vector3(-0.08, 0.50, 0.05), [Vector2(0.145, 0), Vector2(0.0, 0.01)], INK, GEM, 14)
			k.inside(Transform3D(Basis(Z, -0.42), Vector3(-0.06, 0.44, 0.06)), func() -> void:
				k.beam(Vector3.ZERO, Vector3(0, 1.10, 0), 0.018, CREAM, 6, CLAY, 0.006)
				k.carve(PackedVector2Array([Vector2(0.0, 0.22), Vector2(0.13, 0.36), Vector2(0.17, 0.66), Vector2(0.10, 0.98), Vector2(0.0, 1.20), Vector2(-0.06, 0.98), Vector2(-0.10, 0.66), Vector2(-0.07, 0.36)]), 0.014, Color(0.95, 0.94, 0.92), -0.007, CLOTH, true)
				for i in 6:
					k.beam(Vector3(0.0, 0.40 + i * 0.11, 0.010), Vector3(0.12 - i * 0.008, 0.50 + i * 0.11, 0.010), 0.006, Color(0.66, 0.66, 0.68), 3, CLOTH))
			k.carve_flat(Vector3(0.36, 0.01, 0.42), PackedVector2Array([Vector2(-0.16, -0.06), Vector2(-0.04, -0.15), Vector2(0.14, -0.10), Vector2(0.18, 0.06), Vector2(0.02, 0.14), Vector2(-0.14, 0.08)]), 0.012, INK, GEM)
		"parchment":
			for e: Array in [[Vector3(-0.56, 0.14, 0.16), 0.14, 0.05], [Vector3(-0.54, 0.14, -0.16), 0.14, -0.06], [Vector3(-0.50, 0.38, 0.0), 0.15, 0.10]]:
				k.inside(Transform3D(Basis(Y, e[2]), e[0]), func() -> void:
					k.beam(Vector3.ZERO, Vector3(1.08, 0, 0), e[1], k.tint(CREAM, 0.05), 16, CLAY)
					k.beam(Vector3(-0.012, 0, 0), Vector3(1.092, 0, 0), e[1] * 0.45, CREAM * 0.62, 10, CLAY)
					k.beam(Vector3(0.48, 0, 0), Vector3(0.56, 0, 0), e[1] + 0.012, RED, 16, CLOTH))
			k.beam(Vector3(0.02, 0.40, 0.16), Vector3(0.10, 0.10, 0.36), 0.016, RED, 5, CLOTH)
			k.inside(Transform3D(Basis(X, -0.5), Vector3(0.12, 0.09, 0.40)), func() -> void: C.disc(k, Vector3.ZERO, 0.13, Color(0.74, 0.12, 0.08), 0, 0.04))
		"paper":
			for i in 9:
				k.box(Vector3(k.rng.randf_range(-0.02, 0.02), 0.03 + i * 0.045, k.rng.randf_range(-0.02, 0.02)), Vector3(1.00, 0.040, 0.72), k.tint(Color(0.97, 0.95, 0.88), 0.03), CLOTH, Basis(Y, k.rng.randf_range(-0.05, 0.05)))
			k.inside(Transform3D(Basis(Y, 0.30), Vector3(0.02, 0.44, 0.02)), func() -> void:
				k.box(Vector3.ZERO, Vector3(0.96, 0.02, 0.70), Color(0.99, 0.98, 0.93), CLOTH)
				for i in 6:
					k.box(Vector3(-0.05 - (i % 2) * 0.05, 0.012, -0.25 + i * 0.09), Vector3(0.68 - (i % 2) * 0.10, 0.006, 0.020), Color(0.16, 0.14, 0.24), CLOTH))
		"letters":      # birch bark, rolled up, with a string round it
			for e: Array in [[Vector3(-0.50, 0.15, 0.14), 0.0], [Vector3(-0.48, 0.15, -0.18), -0.05], [Vector3(-0.44, 0.42, -0.02), 0.12]]:
				k.inside(Transform3D(Basis(Y, e[1]), e[0]), func() -> void:
					k.beam(Vector3.ZERO, Vector3(0.98, 0, 0), 0.155, Color(0.96, 0.92, 0.86), 16, Kit.Stuff.BIRCH)
					k.beam(Vector3(-0.01, 0, 0), Vector3(0.99, 0, 0), 0.10, Color(0.66, 0.44, 0.26), 12, CLAY)
					k.beam(Vector3(0.46, 0, 0), Vector3(0.50, 0, 0), 0.165, RED, 14, CLOTH))
			k.inside(Transform3D(Basis(Y, -0.25), Vector3(0.10, 0.03, 0.52)), func() -> void:
				k.box(Vector3.ZERO, Vector3(0.80, 0.03, 0.36), Color(0.84, 0.66, 0.44), CLAY)
				for row in 3:
					for i in 8:
						k.box(Vector3(-0.32 + i * 0.09, 0.018, -0.10 + row * 0.10), Vector3(0.018 if i % 3 else 0.055, 0.006, 0.060), Color(0.32, 0.18, 0.10), CLAY, Basis(Y, (i % 2) * 0.5)))
		"book", "lawbook":
			var law := what == "lawbook"
			var skin := Color(0.56, 0.12, 0.10) if law else Color(0.12, 0.28, 0.42)
			k.inside(Transform3D(Basis(Y, 0.20), Vector3(0, 0.0, 0)), func() -> void:
				var tall := 0.34 if law else 0.26
				k.box(Vector3(0, 0.03, 0), Vector3(1.00, 0.05, 1.28), skin, CLAY)
				k.box(Vector3(0.02, 0.055 + tall * 0.5, 0), Vector3(0.93, tall, 1.18), Color(0.95, 0.91, 0.78), CLOTH)
				k.box(Vector3(0, 0.08 + tall, 0), Vector3(1.00, 0.05, 1.28), skin, CLAY)
				k.beam(Vector3(-0.50, 0.055 + tall * 0.5, -0.64), Vector3(-0.50, 0.055 + tall * 0.5, 0.64), tall * 0.5 + 0.05, skin * 0.9, 14, CLAY)
				var top := 0.108 + tall
				for q: Array in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
					k.box(Vector3(q[0] * 0.42, top, q[1] * 0.56), Vector3(0.17, 0.025, 0.17), LEAF, IRON, Basis(Y, PI / 4))
				for z: float in [-0.30, 0.30]:       # clasps
					k.box(Vector3(0.505, 0.055 + tall * 0.5, z), Vector3(0.03, tall + 0.12, 0.12), LEAF if law else Kit.DARK, IRON)
				k.inside(Transform3D(Basis(X, -PI / 2), Vector3(0, top - 0.01, 0)), func() -> void:
					if law:
						C.disc(k, Vector3.ZERO, 0.30, LEAF, 0, 0.03)
					else:
						k.carve(PackedVector2Array([Vector2(-0.24, 0), Vector2(0, -0.36), Vector2(0.24, 0), Vector2(0, 0.36)]), 0.02, LEAF, 0.0, IRON)
						k.blob(Vector3(0, 0, 0.03), Vector3(0.17, 0.17, 0.07), BLUE * 1.3, GEM, 0.0, 5, 10)))
			if law:       # the seal without which it is only a book
				k.beam(Vector3(0.44, 0.30, 0.56), Vector3(0.52, 0.06, 0.80), 0.018, LEAF, 5, CLOTH)
				k.inside(Transform3D(Basis(X, -0.7), Vector3(0.54, 0.07, 0.86)), func() -> void: C.disc(k, Vector3.ZERO, 0.16, Color(0.74, 0.12, 0.08), 0, 0.05))
		"chart":
			k.inside(Transform3D(Basis(X, -0.45), Vector3(0, 0.52, 0)), func() -> void:
				k.carve(PackedVector2Array([Vector2(-0.72, -0.44), Vector2(0.70, -0.46), Vector2(0.72, 0.44), Vector2(-0.70, 0.46)]), 0.03, CREAM, 0.0, CLAY, true)
				for s: float in [-1.0, 1.0]:
					k.beam(Vector3(s * 0.74, -0.50, 0.03), Vector3(s * 0.74, 0.50, 0.03), 0.070, Kit.HONEY, 10, Kit.Stuff.PLANK)
					k.blob(Vector3(s * 0.74, 0.55, 0.03), Vector3.ONE * 0.15, LEAF, IRON, 0.0, 5, 9)
					k.blob(Vector3(s * 0.74, -0.55, 0.03), Vector3.ONE * 0.15, LEAF, IRON, 0.0, 5, 9)
				var sea := PackedVector2Array([Vector2(-0.64, -0.38), Vector2(0.62, -0.40), Vector2(0.60, -0.16), Vector2(0.40, -0.10), Vector2(0.30, -0.22), Vector2(0.10, -0.12), Vector2(-0.06, -0.24), Vector2(-0.30, -0.14), Vector2(-0.44, 0.02), Vector2(-0.64, -0.02)])
				k.carve(sea, 0.012, Color(0.28, 0.54, 0.64), 0.03, CLAY)
				for i in 16:       # lines from one wind to the next
					var a := TAU * i / 16.0
					k.beam(Vector3(0.18, 0.12, 0.046), Vector3(0.18 + cos(a) * 0.46, 0.12 + clampf(sin(a) * 0.46, -0.46, 0.28), 0.046), 0.005, RED if i % 4 == 0 else Color(0.40, 0.30, 0.22), 3, CLAY)
				for i in 8:
					var a := TAU * i / 8.0
					k.carve(PackedVector2Array([Vector2(0, 0), Vector2(cos(a - 0.30), sin(a - 0.30)) * 0.055, Vector2(cos(a), sin(a)) * (0.19 if i % 2 == 0 else 0.13), Vector2(cos(a + 0.30), sin(a + 0.30)) * 0.055].map(func(p: Vector2) -> Vector2: return p + Vector2(0.18, 0.12))), 0.008, RED if i % 2 == 0 else BLUE, 0.046, Kit.Stuff.PAINT)
				for p: Vector2 in [Vector2(-0.46, 0.22), Vector2(-0.24, 0.06), Vector2(-0.10, 0.30)]:
					k.carve(C._moved([-0.06, 0, 0.06, 0, 0.06, 0.06, 0, 0.14, -0.06, 0.06], p), 0.014, RED, 0.03))
		"icon":
			k.inside(Transform3D(Basis(X, -0.10), Vector3(0, 0.0, 0)), func() -> void:
				k.carve(PackedVector2Array([Vector2(-0.50, 0), Vector2(0.50, 0), Vector2(0.50, 0.96), Vector2(0.34, 1.20), Vector2(0.0, 1.30), Vector2(-0.34, 1.20), Vector2(-0.50, 0.96)]), 0.09, Color(0.48, 0.24, 0.12), 0.0, Kit.Stuff.PLANK, true)
				k.carve(PackedVector2Array([Vector2(-0.41, 0.09), Vector2(0.41, 0.09), Vector2(0.41, 0.94), Vector2(0.28, 1.12), Vector2(0.0, 1.20), Vector2(-0.28, 1.12), Vector2(-0.41, 0.94)]), 0.02, LEAF, 0.09, IRON)
				M.picture(k, Vector3(0, 0.60, 0.115), 1.02, 1))
		# --- metal ---
		"copper":
			for e: Array in [[Vector3(-0.32, 0.10, 0.0), 0.05], [Vector3(0.34, 0.10, 0.04), -0.10], [Vector3(0.02, 0.28, 0.0), 0.35]]:
				k.inside(Transform3D(Basis(Y, e[1]), e[0]), func() -> void:       # cast like a stretched hide, so two can carry it
					k.carve_flat(Vector3.ZERO, PackedVector2Array([Vector2(-0.34, -0.44), Vector2(-0.20, -0.34), Vector2(0.20, -0.34), Vector2(0.34, -0.44), Vector2(0.27, 0.0), Vector2(0.34, 0.44), Vector2(0.20, 0.34), Vector2(-0.20, 0.34), Vector2(-0.34, 0.44), Vector2(-0.27, 0.0)]), 0.15, k.tint(Color(0.98, 0.58, 0.38), 0.06), IRON))
		"coin":
			for e: Array in [[Vector3(-0.34, 0, -0.02), 6], [Vector3(0.20, 0, -0.16), 9], [Vector3(0.44, 0, 0.30), 3]]:
				for i: int in e[1]:
					k.lathe(e[0] + Vector3(k.rng.randf_range(-0.03, 0.03), i * 0.065, k.rng.randf_range(-0.03, 0.03)), [Vector2(0.27, 0), Vector2(0.28, 0.02), Vector2(0.27, 0.056), Vector2(0.22, 0.048), Vector2(0, 0.048)], k.tint(LEAF, 0.07), IRON, 20)
			k.inside(Transform3D(Basis(X, -0.35), Vector3(-0.06, 0.34, 0.46)), func() -> void: S.coin(k, Vector3.ZERO, 0.36))
		"bell":
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(s * 0.62, 0, 0.16), Vector3(s * 0.52, 1.30, 0), 0.055, Kit.HONEY, 8, Kit.Stuff.PLANK)
				k.beam(Vector3(s * 0.62, 0, -0.16), Vector3(s * 0.52, 1.30, 0), 0.055, Kit.HONEY, 8, Kit.Stuff.PLANK)
			k.beam(Vector3(-0.70, 1.26, 0), Vector3(0.70, 1.26, 0), 0.070, RED, 9, Kit.Stuff.PAINT)
			S.bell(k, Vector3(0, 1.20, 0), 0.43, Color(0.92, 0.66, 0.30))
			k.lathe(Vector3(0, 0.48, 0), [Vector2(0.385, 0), Vector2(0.40, 0.02), Vector2(0.375, 0.05)], LEAF, IRON, 16)
		"quicksilver":
			k.lathe(Vector3(-0.10, 0, 0), [Vector2(0.26, 0), Vector2(0.36, 0.14), Vector2(0.34, 0.34), Vector2(0.12, 0.56), Vector2(0.09, 0.84), Vector2(0.14, 0.90), Vector2(0.08, 0.90)], Color(0.66, 0.84, 0.88), GEM, 22)
			k.lathe(Vector3(-0.10, 0.02, 0), [Vector2(0.24, 0), Vector2(0.345, 0.12), Vector2(0.345, 0.26), Vector2(0.0, 0.27)], Color(0.94, 0.95, 0.98), IRON, 22)
			k.beam(Vector3(-0.10, 0.86, 0), Vector3(-0.10, 1.04, 0), 0.075, Kit.HONEY, 9, Kit.Stuff.PLANK)
			for e: Array in [[Vector3(0.42, 0.10, 0.22), 0.28], [Vector3(0.28, 0.06, 0.48), 0.17], [Vector3(0.62, 0.05, 0.44), 0.13], [Vector3(0.54, 0.035, 0.62), 0.085]]:
				k.blob(e[0], Vector3(e[1], e[1] * 0.72, e[1]), Color(0.94, 0.95, 0.98), IRON, 0.0, 8, 14)
		"sulphur":
			for i in 9:
				var a := i * 2.4
				var r := 0.44 * sqrt(i / 9.0)
				k.inside(Transform3D(Basis(Y, a) * Basis(X, 0.5 * r), Vector3(cos(a) * r, 0.12 + 0.20 * (1.0 - i / 9.0), sin(a) * r)), func() -> void:
					k.beam(Vector3(0, -0.10, 0), Vector3(0, 0.30, 0), 0.19, k.tint(Color(0.98, 0.86, 0.12), 0.08), 5, CLAY, 0.05))
			for i in 8:
				var a := i * 2.0
				k.blob(Vector3(cos(a) * 0.52, 0.05, sin(a) * 0.46), Vector3.ONE * 0.13, Color(0.96, 0.84, 0.20), CLAY, 0.15, 3, 6)
		"naphtha":
			k.lathe(Vector3(-0.06, 0, 0), [Vector2(0.20, 0), Vector2(0.40, 0.22), Vector2(0.44, 0.48), Vector2(0.30, 0.76), Vector2(0.13, 0.86), Vector2(0.13, 0.98), Vector2(0.19, 1.04), Vector2(0.10, 1.04)], Color(0.50, 0.30, 0.20), CLAY, 20)
			k.lathe(Vector3(-0.06, 0.96, 0), [Vector2(0.12, 0), Vector2(0.0, 0.06)], INK, GEM, 12)
			for i in 5:       # it runs down and lies there black and shining
				k.blob(Vector3(0.10 + i * 0.07, 0.96 - i * 0.16, 0.14 + i * 0.065), Vector3(0.13, 0.24, 0.10), INK, GEM, 0.0, 5, 9)
			k.carve_flat(Vector3(0.42, 0.012, 0.44), PackedVector2Array([Vector2(-0.34, -0.10), Vector2(-0.14, -0.24), Vector2(0.16, -0.18), Vector2(0.30, 0.02), Vector2(0.14, 0.20), Vector2(-0.16, 0.16)]), 0.02, INK, GEM)
		"crossbow":
			k.inside(Transform3D(Basis(Z, 0.62), Vector3(-0.02, 0.56, 0)), func() -> void:
				k.box(Vector3(0, -0.02, 0), Vector3(0.13, 1.44, 0.11), Kit.HONEY, Kit.Stuff.PLANK)
				k.box(Vector3(0, -0.60, 0), Vector3(0.17, 0.34, 0.15), Kit.HONEY * 0.9, Kit.Stuff.PLANK)
				k.tube([Vector3(-0.70, 0.30, 0.05), Vector3(-0.42, 0.49, 0.05), Vector3(0, 0.58, 0.05), Vector3(0.42, 0.49, 0.05), Vector3(0.70, 0.30, 0.05)] as Array[Vector3], [0.028, 0.052, 0.066, 0.052, 0.028] as Array[float], Color(0.28, 0.19, 0.13), CLAY, 9, Color(0, 0, 0, 0), Z)
				k.beam(Vector3(0, 0.50, 0.05), Vector3(0, 0.66, 0.05), 0.085, RED, 9, CLOTH)
				for s: float in [-1.0, 1.0]:
					k.beam(Vector3(s * 0.69, 0.31, 0.06), Vector3(0, 0.02, 0.08), 0.014, CREAM, 4, CLOTH)
				k.tube([Vector3(-0.13, 0.70, 0), Vector3(-0.13, 0.86, 0), Vector3(0.0, 0.92, 0), Vector3(0.13, 0.86, 0), Vector3(0.13, 0.70, 0)] as Array[Vector3], [0.022, 0.022, 0.022, 0.022, 0.022] as Array[float], STEEL * 0.8, IRON, 6, Color(0, 0, 0, 0), Z)
				k.beam(Vector3(0, 0.04, 0.09), Vector3(0, 0.66, 0.09), 0.022, Kit.CUT, 6, Kit.Stuff.PLANK)
				k.beam(Vector3(0, 0.66, 0.09), Vector3(0, 0.80, 0.09), 0.045, STEEL, 4, IRON, 0.004)
				k.beam(Vector3(0.0, -0.10, -0.06), Vector3(0.0, -0.46, -0.14), 0.020, STEEL * 0.7, 5, IRON))
		"damask":
			k.inside(Transform3D(Basis(Z, -0.7), Vector3(-0.38, 0.14, 0)), func() -> void:
				k.carve(PackedVector2Array([Vector2(-0.10, 0.28), Vector2(0.10, 0.28), Vector2(0.085, 1.14), Vector2(0.0, 1.38), Vector2(-0.085, 1.14)]), 0.05, Color(0.50, 0.55, 0.62), 0.0, IRON)
				for i in 15:       # water that stands still in the steel
					var y := 0.34 + i * 0.058
					var w := 0.082 if y < 1.12 else 0.045
					k.tube([Vector3(-w, y, 0.052), Vector3(-w * 0.4, y + 0.030, 0.052), Vector3(w * 0.3, y - 0.010, 0.052), Vector3(w, y + 0.022, 0.052)] as Array[Vector3], [0.007, 0.009, 0.009, 0.007] as Array[float], Color(0.90, 0.93, 0.97), IRON, 4, Color(0, 0, 0, 0), Z)
				k.tube([Vector3(-0.24, 0.32, 0.02), Vector3(-0.14, 0.25, 0.02), Vector3(0.14, 0.25, 0.02), Vector3(0.24, 0.32, 0.02)] as Array[Vector3], [0.035, 0.045, 0.045, 0.035] as Array[float], LEAF, IRON, 8, Color(0, 0, 0, 0), Z)
				k.beam(Vector3(0, 0.02, 0.02), Vector3(0, 0.22, 0.02), 0.052, BLUE, 9, CLOTH)
				k.blob(Vector3(0, -0.04, 0.02), Vector3(0.19, 0.17, 0.13), LEAF, IRON, 0.0, 6, 10)
				k.blob(Vector3(0, -0.04, 0.09), Vector3(0.09, 0.09, 0.05), Color(0.80, 0.08, 0.10), GEM, 0.0, 5, 9))
		"greekfire":
			for e: Array in [[Vector3(-0.38, 0.0, 0.0), 0.86], [Vector3(0.40, 0.0, 0.10), 0.72]]:
				var s: float = e[1]
				k.lathe(e[0], [Vector2(0.10, 0) * s, Vector2(0.38, 0.22) * s, Vector2(0.44, 0.46) * s, Vector2(0.34, 0.70) * s, Vector2(0.13, 0.82) * s, Vector2(0.15, 0.94) * s, Vector2(0.0, 0.95) * s], Color(0.88, 0.62, 0.30), IRON, 18)
				k.lathe(e[0] + Y * 0.40 * s, [Vector2(0.445, 0) * s, Vector2(0.455, 0.04) * s, Vector2(0.44, 0.10) * s], RED, Kit.Stuff.PAINT, 18)
			for e: Array in [[0.62, Color(0.92, 0.24, 0.05), 0.0], [0.42, Color(1.0, 0.56, 0.10), 0.05], [0.24, Color(1.0, 0.90, 0.46), 0.10]]:
				k.inside(Transform3D(Basis.IDENTITY, Vector3(-0.38, 0.80, 0.02)), func() -> void:
					k.carve(PackedVector2Array([Vector2(-0.16, 0), Vector2(0.16, 0), Vector2(0.38, 0.28), Vector2(0.30, 0.62), Vector2(0.20, 0.50), Vector2(0.12, 0.84), Vector2(-0.02, 1.16), Vector2(-0.10, 0.80), Vector2(-0.24, 0.66), Vector2(-0.30, 0.84), Vector2(-0.40, 0.36)].map(func(p: Vector2) -> Vector2: return p * e[0])), 0.05, e[1], e[2], CLAY))
		# --- signs for what is neither a good nor a building ---
		"crown":
			k.lathe(Vector3(0, 0.10, 0), [Vector2(0.50, 0), Vector2(0.53, 0.03), Vector2(0.52, 0.22), Vector2(0.50, 0.25), Vector2(0.47, 0.22), Vector2(0.47, 0.03), Vector2(0.50, 0)], LEAF, IRON, 30)
			k.lathe(Vector3(0, 0.02, 0), [Vector2(0.49, 0), Vector2(0.55, 0.04), Vector2(0.55, 0.10), Vector2(0.49, 0.13)], Color(0.97, 0.96, 0.93), Kit.Stuff.FUR, 30)
			for i in 8:
				var a := TAU * i / 8.0 + 0.2
				var out := Vector3(cos(a), 0, sin(a))
				var tall := 0.40 if i % 2 == 0 else 0.24
				k.inside(Transform3D(Basis(Y, PI / 2 - a), out * 0.49 + Y * 0.33), func() -> void:
					k.carve(PackedVector2Array([Vector2(-0.15, 0), Vector2(0.15, 0), Vector2(0.10, tall * 0.50), Vector2(0.0, tall), Vector2(-0.10, tall * 0.50)]), 0.04, LEAF, -0.02, IRON, true)
					k.blob(Vector3(0, tall + 0.05, 0), Vector3.ONE * 0.11, CREAM, CLAY, 0.0, 6, 9))
				k.blob(out * 0.535 + Y * 0.23, Vector3(0.14, 0.14, 0.14), [Color(0.80, 0.08, 0.10), Color(0.08, 0.30, 0.70), Color(0.05, 0.52, 0.36)][i % 3], GEM, 0.0, 6, 10)
			k.blob(Vector3(0, 0.36, 0), Vector3(0.86, 0.50, 0.86), PURPLE, CLOTH, 0.03, 7, 16)
		"dome":
			k.inside(Transform3D(Basis.from_scale(Vector3.ONE * 0.30), Vector3.ZERO), func() -> void:
				M.round_wall(k, Vector3.ZERO, 2.0, 0.6, M.LIME, Kit.Stuff.SLABS, 20)
				M.dome(k, Vector3(0, 0.5, 0), 1.5, 2.2, "helm", {"head": "ball", "size": 1.3}))
		"lance":
			k.beam(Vector3(-0.58, 0, 0), Vector3(0.42, 1.44, 0), 0.045, Kit.CUT, 9, Kit.Stuff.PLANK, 0.030)
			k.beam(Vector3(0.42, 1.44, 0), Vector3(0.56, 1.64, 0), 0.060, STEEL, 5, IRON, 0.004)
			k.carve(PackedVector2Array([Vector2(0.36, 1.35), Vector2(0.86, 1.14), Vector2(0.66, 1.02), Vector2(0.72, 0.84), Vector2(0.16, 1.05)]), 0.02, RED, 0.02, CLOTH, true)
			k.inside(Transform3D(Basis(Y, -0.25), Vector3(-0.10, 0.06, 0.20)), func() -> void:       # the long shield of a rider
				var edge := PackedVector2Array()
				for i in 9:
					var a := PI - PI * i / 8.0
					edge.append(Vector2(cos(a) * 0.34, 0.78 + sin(a) * 0.20))
				edge.append_array([Vector2(0.26, 0.42), Vector2(0.0, 0.0), Vector2(-0.26, 0.42)])
				k.carve(edge, 0.05, Color(0.95, 0.93, 0.87), 0.0, Kit.Stuff.PAINT, true)
				k.carve(PackedVector2Array([Vector2(-0.34, 0.80), Vector2(-0.10, 0.96), Vector2(0.20, 0.30), Vector2(0.0, 0.02), Vector2(-0.10, 0.16)]), 0.012, RED, 0.05, Kit.Stuff.PAINT)
				k.blob(Vector3(0, 0.62, 0.06), Vector3(0.18, 0.18, 0.12), STEEL, IRON, 0.0, 6, 12))
		"crane_wheel":
			S.crane(k, 5.0, 3.4)
		_:
			return false
	return true
