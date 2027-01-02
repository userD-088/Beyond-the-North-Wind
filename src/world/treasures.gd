class_name Treasures extends RefCounted
## Small pictures of the goods that belong to courts and long voyages, see Goods.

const C := preload("res://src/world/carpenter.gd")
const P := preload("res://src/world/prince_plans.gd")
const RED := Kit.OXBLOOD
const BLUE := Kit.TURQUOISE
const GOLD := Kit.GOLD
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const STEEL := Color(0.72, 0.74, 0.78)
const CREAM := Color(0.90, 0.86, 0.76)


static func draw(k: Kit, what: String) -> bool:
	k.crook = 0.0
	match what:
		"wheat":
			for i in 22:
				var a := i * 2.4
				var r := 0.16 * sqrt(i / 22.0)
				var neck := Vector3(cos(a) * r * 0.8, 0.50, sin(a) * r * 0.8)
				var top := Vector3(cos(a) * r * 2.8, 0.98 + 0.1 * cos(i), sin(a) * r * 2.8)
				k.beam(Vector3(cos(a) * r * 1.7, 0, sin(a) * r * 1.7), neck, 0.02, Color(0.92, 0.72, 0.30), 4, Kit.Stuff.WICKER)
				k.beam(neck, top, 0.02, Color(0.92, 0.72, 0.30), 4, Kit.Stuff.WICKER)
				for j in 4:
					k.blob(top + (top - neck) * (0.05 + j * 0.10), Vector3(0.13, 0.11, 0.13) * (1.0 - j * 0.15), Color(0.98, 0.76, 0.28), Kit.Stuff.CLAY, 0.0, 4, 6)
			k.lathe(Vector3(0, 0.44, 0), [Vector2(0.17, 0), Vector2(0.19, 0.06), Vector2(0.17, 0.12)], BLUE, Kit.Stuff.CLOTH, 12)
		"whitebread":
			for i in 7:       # a plaited loaf
				var t := (i - 3) / 3.0
				for s: float in [-1.0, 1.0]:
					k.inside(Transform3D(Basis(Y, s * 0.75), Vector3(t * 0.52, 0.28 + 0.06 * s * (1.0 if i % 2 else -1.0), s * 0.13)), func() -> void:
						k.blob(Vector3.ZERO, Vector3(0.44, 0.36, 0.26) * (1.0 - 0.30 * t * t), Color(0.93, 0.70, 0.36), Kit.Stuff.CLAY, 0.0, 6, 10))
			for i in 16:
				k.blob(Vector3(k.rng.randf_range(-0.5, 0.5), 0.46, k.rng.randf_range(-0.14, 0.20)), Vector3.ONE * 0.035, CREAM, Kit.Stuff.CLAY, 0.0, 3, 5)
		"herring":
			C.barrel(k, Vector3(0, 0, 0), 0.44, 0.72, true)
			for i in 7:
				var a := i * 0.9 - 2.7
				k.inside(Transform3D(Basis(Y, a) * Basis(Z, 0.95), Vector3(cos(a) * 0.12, 0.78, -sin(a) * 0.12)), func() -> void:
					k.carve(PackedVector2Array([Vector2(0.46, 0.0), Vector2(0.28, 0.10), Vector2(-0.05, 0.10), Vector2(-0.22, 0.02), Vector2(-0.36, 0.12), Vector2(-0.36, -0.12), Vector2(-0.22, -0.02), Vector2(-0.05, -0.09), Vector2(0.28, -0.08)]), 0.07, k.tint(Color(0.62, 0.72, 0.80), 0.1), 0.0, Kit.Stuff.FUR, true))
		"caviar":
			k.lathe(Vector3.ZERO, [Vector2(0.24, 0), Vector2(0.28, 0.06), Vector2(0.56, 0.30), Vector2(0.52, 0.32), Vector2(0.0, 0.22)], Color(0.86, 0.87, 0.90), Kit.Stuff.IRON, 20)
			for i in 90:
				var a := i * 2.4
				var r := 0.45 * sqrt(i / 90.0)
				k.blob(Vector3(cos(a) * r, 0.44 - r * r * 0.62, sin(a) * r), Vector3.ONE * 0.105, k.tint(Color(0.09, 0.09, 0.10), 0.3), Kit.Stuff.GLASS, 0.0, 4, 6)
		"wine", "oil":
			var red := what == "wine"
			k.inside(Transform3D(Basis(Z, 0.10), Vector3.ZERO), func() -> void:       # a jar with two handles, as they come up from the sea
				k.lathe(Vector3.ZERO, [Vector2(0.05, 0.0), Vector2(0.12, 0.10), Vector2(0.32, 0.45), Vector2(0.36, 0.72), Vector2(0.26, 0.95), Vector2(0.11, 1.06), Vector2(0.10, 1.24), Vector2(0.15, 1.30), Vector2(0.10, 1.31), Vector2(0.0, 1.28)], Color(0.76, 0.44, 0.27) if red else Color(0.62, 0.58, 0.36), Kit.Stuff.CLAY, 18)
				for s: float in [-1.0, 1.0]:
					k.tube([Vector3(s * 0.11, 1.18, 0), Vector3(s * 0.28, 1.20, 0), Vector3(s * 0.34, 1.06, 0), Vector3(s * 0.28, 0.88, 0)] as Array[Vector3], [0.035, 0.035, 0.035, 0.035] as Array[float], Color(0.70, 0.40, 0.24) if red else Color(0.56, 0.52, 0.32), Kit.Stuff.CLAY, 7, Color(0, 0, 0, 0), Z)
				k.lathe(Vector3(0, 0.60, 0), [Vector2(0.355, 0), Vector2(0.37, 0.08), Vector2(0.355, 0.16)], CREAM, Kit.Stuff.CLAY, 18))
			if red:
				for i in 13:
					var a := i * 2.4
					k.blob(Vector3(0.48 + cos(a) * 0.12 * sqrt(i / 5.0), 0.36 - i * 0.022, 0.25 + sin(a) * 0.10), Vector3.ONE * 0.16, k.tint(Color(0.46, 0.12, 0.34), 0.16), Kit.Stuff.CLAY, 0.0, 5, 8)
			else:
				for i in 5:
					k.beam(Vector3(0.34 + i * 0.06, 0.12 + i * 0.09, 0.30), Vector3(0.40 + i * 0.06, 0.21 + i * 0.09, 0.30), 0.018, Color(0.42, 0.34, 0.22), 5, Kit.Stuff.LOG)
					for s: float in [-1.0, 1.0]:
						k.blob(Vector3(0.40 + i * 0.06 + s * 0.11, 0.24 + i * 0.09, 0.32), Vector3(0.22, 0.07, 0.03), Color(0.46, 0.54, 0.34), Kit.Stuff.CLAY, 0.0, 4, 7)
				k.blob(Vector3(0.40, 0.10, 0.36), Vector3(0.16, 0.20, 0.16), Color(0.22, 0.26, 0.10), Kit.Stuff.GLASS, 0.0, 6, 9)
		"pepper":
			C.sack(k, Vector3(-0.10, 0, -0.05), 0.72, Color(0.80, 0.56, 0.30))
			for i in 46:
				var a := i * 2.4
				var r := 0.38 * sqrt(i / 46.0)
				k.blob(Vector3(0.34 + cos(a) * r, 0.05 + 0.14 * (1.0 - r / 0.38), 0.34 + sin(a) * r * 0.8), Vector3.ONE * 0.095, k.tint(Color(0.20, 0.14, 0.11), 0.3), Kit.Stuff.ROCK, 0.08, 4, 6)
		"woad", "madder":
			var c: Color = P.WOAD if what == "woad" else P.MADDER
			for e: Array in [[Vector3(-0.30, 0.22, 0.05), 0.55], [Vector3(0.28, 0.20, 0.12), 0.50], [Vector3(0.0, 0.56, 0.02), 0.50]]:       # balls of dye
				k.blob(e[0], Vector3.ONE * e[1], k.tint(c * 1.35, 0.1), Kit.Stuff.CLAY, 0.05, 7, 11)
			for i in 5:
				var a := -0.9 + i * 0.45
				k.beam(Vector3(0.05, 0.5, -0.2), Vector3(sin(a) * 0.62, 0.72 + cos(a) * 0.52, -0.22), 0.02, Color(0.40, 0.50, 0.22), 5, Kit.Stuff.WICKER)
				k.blob(Vector3(sin(a) * 0.62, 0.72 + cos(a) * 0.52, -0.22), Vector3(0.24, 0.20, 0.16), Color(0.95, 0.80, 0.20) if what == "woad" else Color(0.44, 0.58, 0.24), Kit.Stuff.MOSS, 0.10, 5, 8)
		"finecloth", "silk":
			var hues: Array = [P.WOAD * 1.5, P.MADDER * 1.2, Color(0.86, 0.66, 0.24)] if what == "finecloth" else [Color(0.86, 0.16, 0.38), Color(0.98, 0.76, 0.34), Color(0.32, 0.66, 0.70)]
			for i in 3:
				var at := Vector3(0, 0.19 + (0.33 if i == 2 else 0.0), -0.21 + (i % 2) * 0.42 + (0.21 if i == 2 else 0.0))
				k.beam(at - X * 0.62, at + X * 0.62, 0.20, hues[i], 18, Kit.Stuff.WOVEN if what == "finecloth" else Kit.Stuff.CLOTH)
				if what == "finecloth":
					k.beam(at + X * 0.30, at + X * 0.44, 0.205, GOLD, 18, Kit.Stuff.BRAID)
				else:
					k.beam(at - X * 0.52, at - X * 0.46, 0.206, Color(1.0, 0.86, 0.50), 18, Kit.Stuff.IRON)
			var end := Vector3(0.10, 0.50, 0.20)       # one length runs out over the others
			for i in 5:
				k.quad(end + Vector3(-0.30, -i * 0.13, 0.02 + sin(i * 1.3) * 0.05 + i * 0.05), end + Vector3(0.30, -i * 0.13, 0.02 + sin(i * 1.3) * 0.05 + i * 0.05), end + Vector3(0.30, -(i + 1) * 0.13, 0.02 + sin((i + 1) * 1.3) * 0.05 + (i + 1) * 0.05), end + Vector3(-0.30, -(i + 1) * 0.13, 0.02 + sin((i + 1) * 1.3) * 0.05 + (i + 1) * 0.05), hues[2], Kit.Stuff.WOVEN if what == "finecloth" else Kit.Stuff.CLOTH)
		"ermine":
			k.inside(Transform3D(Basis(X, -0.2), Vector3(0, 0.62, 0)), func() -> void:
				k.carve(PackedVector2Array([Vector2(-0.34, 0.52), Vector2(-0.12, 0.42), Vector2(-0.08, 0.66), Vector2(0.08, 0.66), Vector2(0.12, 0.42), Vector2(0.34, 0.52), Vector2(0.24, 0.10), Vector2(0.36, -0.36),
					Vector2(0.14, -0.28), Vector2(-0.14, -0.28), Vector2(-0.36, -0.36), Vector2(-0.24, 0.10)]), 0.12, Color(0.97, 0.96, 0.93), 0.0, Kit.Stuff.FUR)
				k.blob(Vector3(0, -0.40, 0.02), Vector3(0.15, 0.44, 0.13), Color(0.97, 0.96, 0.93), Kit.Stuff.FUR, 0.04, 7, 9)
				k.blob(Vector3(0, -0.66, 0.02), Vector3(0.14, 0.28, 0.12), Color(0.07, 0.06, 0.06), Kit.Stuff.FUR, 0.04, 7, 9)
				for s: float in [-1.0, 1.0]:
					k.blob(Vector3(s * 0.045, 0.60, 0.075), Vector3.ONE * 0.04, Color(0.05, 0.04, 0.04), Kit.Stuff.IRON, 0.0, 4, 6))
		"sable":       # three of them, hung up by the nose on one cord
			var dark := Color(0.20, 0.125, 0.085)
			for e: Array in [[-0.30, 0.16, -0.05], [0.30, -0.16, -0.05], [0.0, 0.0, 0.10]]:
				k.inside(Transform3D(Basis(Z, e[1]), Vector3(e[0], 0.62, e[2])), func() -> void:
					k.carve(PackedVector2Array([Vector2(-0.26, 0.40), Vector2(-0.11, 0.38), Vector2(-0.07, 0.64), Vector2(0.07, 0.64), Vector2(0.11, 0.38), Vector2(0.26, 0.40), Vector2(0.19, 0.08), Vector2(0.27, -0.34),
						Vector2(0.11, -0.28), Vector2(-0.11, -0.28), Vector2(-0.27, -0.34), Vector2(-0.19, 0.08)]), 0.12, k.tint(dark, 0.12), 0.0, Kit.Stuff.FUR)
					k.blob(Vector3(0, 0.26, 0.05), Vector3(0.17, 0.26, 0.10), Color(0.52, 0.34, 0.19), Kit.Stuff.FUR, 0.04, 6, 9)       # a light throat
					k.blob(Vector3(0, -0.46, 0.02), Vector3(0.18, 0.50, 0.15), dark * 0.7, Kit.Stuff.FUR, 0.05, 7, 9))
			k.beam(Vector3(-0.56, 1.20, 0.0), Vector3(0.56, 1.20, 0.0), 0.035, Color(0.62, 0.44, 0.26), 8, Kit.Stuff.LOG)
			for s: float in [-0.20, 0.20, 0.0]:
				k.beam(Vector3(s, 1.22, 0.05), Vector3(s, 1.12, 0.07), 0.05, RED, 8, Kit.Stuff.CLOTH)
		"ivory":       # two tusks of the walrus, one of them carved
			for s: float in [-1.0, 1.0]:
				var points: Array[Vector3] = []
				var radii: Array[float] = []
				for i in 9:
					var f := i / 8.0
					points.append(Vector3(s * (0.34 - 0.86 * f + 0.20 * f * f), 1.02 - 0.94 * f, 0.10 * s + 0.16 * sin(f * PI)))
					radii.append(lerpf(0.115, 0.022, pow(f, 1.5)))
				k.tube(points, radii, Color(0.95, 0.91, 0.80), Kit.Stuff.PLANK, 12, Color(0.80, 0.66, 0.46), Z)
				k.lathe(points[0] - Vector3(s * 0.02, 0.05, 0), [Vector2(0.12, 0), Vector2(0.145, 0.03), Vector2(0.145, 0.09), Vector2(0.0, 0.10)], GOLD, Kit.Stuff.IRON, 14)
				for i in 4:
					var at := points[1].lerp(points[3], i / 3.0)
					C.disc(k, at + Vector3(0, 0, 0.105), 0.05, RED if i % 2 else BLUE, 0, 0.02)
			k.blob(Vector3(0.0, 0.56, 0.20), Vector3(0.26, 0.17, 0.20), RED, Kit.Stuff.CLOTH, 0.04, 7, 10)
		"carpet":
			k.beam(Vector3(-0.62, 0.21, -0.12), Vector3(0.62, 0.21, -0.12), 0.21, RED, 18, Kit.Stuff.WOVEN)
			k.quad(Vector3(-0.60, 0.03, 0.02), Vector3(0.60, 0.03, 0.02), Vector3(0.60, 0.03, 0.80), Vector3(-0.60, 0.03, 0.80), RED * 1.2, Kit.Stuff.WOVEN)
			k.quad(Vector3(-0.60, 0.036, 0.56), Vector3(0.60, 0.036, 0.56), Vector3(0.60, 0.036, 0.76), Vector3(-0.60, 0.036, 0.76), GOLD, Kit.Stuff.FRIEZE, [Y, Y, Y, Y], [Vector2(0, 0.754), Vector2(1.0, 0.754), Vector2(1.0, 0.996), Vector2(0, 0.996)])
			k.inside(Transform3D(Basis(X, -PI / 2), Vector3(0, 0.04, 0.32)), func() -> void: C.disc(k, Vector3.ZERO, 0.19, GOLD, 0, 0.012))
			for i in 13:
				k.beam(Vector3(-0.57 + i * 0.095, 0.03, 0.80), Vector3(-0.57 + i * 0.095, 0.02, 0.90), 0.014, CREAM, 4, Kit.Stuff.WICKER)
		"potash":
			C.barrel(k, Vector3(-0.14, 0, -0.10), 0.36, 0.78, true)
			k.lathe(Vector3(-0.14, 0.70, -0.10), [Vector2(0.33, 0), Vector2(0.20, 0.16), Vector2(0.0, 0.26)], Color(0.84, 0.83, 0.80), Kit.Stuff.CLAY, 14)
			k.lathe(Vector3(0.40, 0, 0.30), [Vector2(0.38, 0), Vector2(0.22, 0.18), Vector2(0.0, 0.30)], Color(0.78, 0.77, 0.75), Kit.Stuff.CLAY, 13)
		"soap":
			for e: Array in [[Vector3(-0.24, 0.13, 0.0), 0.12, Color(0.88, 0.80, 0.58)], [Vector3(0.36, 0.13, 0.12), -0.2, Color(0.70, 0.76, 0.56)], [Vector3(0.02, 0.39, 0.02), 0.5, Color(0.93, 0.88, 0.74)]]:
				k.inside(Transform3D(Basis(Y, e[1]), e[0]), func() -> void:
					k.box(Vector3.ZERO, Vector3(0.54, 0.24, 0.40), e[2], Kit.Stuff.CLAY)
					k.box(Vector3(0, 0.122, 0), Vector3(0.38, 0.01, 0.26), (e[2] as Color) * 0.86, Kit.Stuff.CLAY))
			for i in 9:
				var a := i * 2.4
				k.blob(Vector3(0.05 + cos(a) * 0.30, 0.60 + (i % 3) * 0.12, 0.05 + sin(a) * 0.18), Vector3.ONE * (0.12 + (i % 4) * 0.05), Color(0.86, 0.94, 0.98), Kit.Stuff.CLAY, 0.0, 7, 10)
		"lock":
			P.lock(k, Vector3(-0.12, 0.05, 0), 1.7)
			k.inside(Transform3D(Basis(Z, -0.45), Vector3(0.52, 0.52, 0.16)), func() -> void: P.key(k, Vector3.ZERO, 0.82))
		"seal":       # lead on a cord, below a letter
			k.inside(Transform3D(Basis(X, -0.2), Vector3(0, 0.78, 0)), func() -> void:
				k.carve(PackedVector2Array([Vector2(-0.50, -0.34), Vector2(0.48, -0.36), Vector2(0.50, 0.42), Vector2(-0.48, 0.40)]), 0.03, Color(0.93, 0.85, 0.66), 0.0, Kit.Stuff.CLAY)
				k.beam(Vector3(-0.52, 0.42, 0.02), Vector3(0.52, 0.44, 0.02), 0.06, Color(0.90, 0.80, 0.60), 10, Kit.Stuff.CLAY)
				for i in 4:
					k.box(Vector3(-0.02 - (i % 2) * 0.05, 0.24 - i * 0.12, 0.022), Vector3(0.70 - (i % 2) * 0.1, 0.022, 0.01), Color(0.30, 0.18, 0.12), Kit.Stuff.CLAY)
				for s: float in [-1.0, 1.0]:
					k.beam(Vector3(s * 0.05, -0.30, 0.03), Vector3(s * 0.02, -0.56, 0.08), 0.02, RED, 5, Kit.Stuff.CLOTH)
				C.disc(k, Vector3(0, -0.66, 0.06), 0.24, Color(0.72, 0.12, 0.08), 0, 0.09))
		"wire":
			for r in 5:
				k.lathe(Vector3(0, r * 0.075, 0), [Vector2(0.42, 0.0), Vector2(0.50, 0.012), Vector2(0.53, 0.045), Vector2(0.50, 0.075), Vector2(0.42, 0.08), Vector2(0.39, 0.04), Vector2(0.42, 0.0)], k.tint(STEEL, 0.12), Kit.Stuff.IRON, 22)
			k.tube([Vector3(0.46, 0.36, 0.16), Vector3(0.60, 0.52, 0.10), Vector3(0.44, 0.76, 0.02), Vector3(0.20, 0.72, 0.0), Vector3(0.18, 0.90, 0.05)] as Array[Vector3], [0.03, 0.03, 0.03, 0.03, 0.02] as Array[float], STEEL, Kit.Stuff.IRON, 6, Color(0, 0, 0, 0), Z)
		"lead", "gold":
			var c := Color(0.42, 0.45, 0.52) if what == "lead" else Color(1.0, 0.72, 0.24)
			for e: Array in [[Vector3(-0.32, 0.14, 0.0), 0.0], [Vector3(0.32, 0.14, 0.0), 0.0], [Vector3(0.0, 0.42, 0.0), 0.3]]:
				k.inside(Transform3D(Basis(Y, e[1]), e[0]), func() -> void:
					var t := [Vector3(-0.19, 0.13, 0.34), Vector3(0.19, 0.13, 0.34), Vector3(0.19, 0.13, -0.34), Vector3(-0.19, 0.13, -0.34)]
					var b := [Vector3(-0.28, -0.13, 0.44), Vector3(0.28, -0.13, 0.44), Vector3(0.28, -0.13, -0.44), Vector3(-0.28, -0.13, -0.44)]
					k.quad(t[3], t[2], t[1], t[0], c, Kit.Stuff.IRON)
					for i in 4:
						k.quad(t[i], t[(i + 1) % 4], b[(i + 1) % 4], b[i], c, Kit.Stuff.IRON))
		"hornbow":
			k.inside(Transform3D(Basis(Z, -0.45), Vector3(0.0, 0.62, 0)), func() -> void:
				var line: Array[Vector3] = []
				var thick: Array[float] = []
				for i in 15:       # drawn back twice, as the riders of the steppe have it
					var t := i / 7.0 - 1.0
					line.append(Vector3(0.30 * cos(t * 2.6) - 0.16 + 0.20 * pow(absf(t), 5.0) * 2.0, t * 0.68, 0))
					thick.append(0.062 - 0.030 * absf(t))
				k.tube(line, thick, Color(0.24, 0.17, 0.13), Kit.Stuff.CLAY, 8, Color(0, 0, 0, 0), Z)
				k.beam(line[6], line[8], 0.078, RED, 9, Kit.Stuff.CLOTH)
				for j: int in [3, 11]:
					k.beam(line[j], line[j + 1 if j == 3 else j - 1], 0.062, GOLD, 9, Kit.Stuff.IRON)
				k.beam(line[0], line[14], 0.012, CREAM, 4, Kit.Stuff.CLOTH, -1.0, false))
		"sabre":
			k.inside(Transform3D(Basis(Z, -0.75), Vector3(-0.42, 0.18, 0)), func() -> void:
				k.carve(PackedVector2Array([Vector2(-0.075, 0.26), Vector2(0.075, 0.26), Vector2(0.10, 0.62), Vector2(0.06, 0.96), Vector2(-0.10, 1.34), Vector2(-0.075, 0.92), Vector2(-0.05, 0.60)]), 0.05, STEEL * 1.1, 0.0, Kit.Stuff.IRON, true)
				k.box(Vector3(0, 0.23, 0), Vector3(0.36, 0.07, 0.10), GOLD, Kit.Stuff.IRON)
				k.beam(Vector3(0.05, -0.02, 0), Vector3(0, 0.21, 0), 0.052, Color(0.20, 0.14, 0.12), 9, Kit.Stuff.CLOTH)
				k.blob(Vector3(0.07, -0.05, 0), Vector3(0.14, 0.12, 0.12), GOLD, Kit.Stuff.IRON, 0.0, 6, 10))
		"mail", "lamellar":
			var plates := what == "lamellar"
			var shirt := PackedVector2Array([Vector2(-0.16, 1.10), Vector2(0.16, 1.10), Vector2(0.60, 0.92), Vector2(0.72, 0.56), Vector2(0.50, 0.50), Vector2(0.38, 0.70), Vector2(0.44, 0.02), Vector2(-0.44, 0.02), Vector2(-0.38, 0.70), Vector2(-0.50, 0.50), Vector2(-0.72, 0.56), Vector2(-0.60, 0.92)])
			k.carve(shirt, 0.14, Color(0.40, 0.41, 0.45) if not plates else Color(0.40, 0.22, 0.14), 0.0, Kit.Stuff.IRON if not plates else Kit.Stuff.CLOTH)
			for row in (13 if not plates else 7):
				var y := 0.07 + row * (0.078 if not plates else 0.145)
				var half := (0.41 if y < 0.60 else (0.36 if y < 0.72 else 0.40)) if y < 0.95 else 0.30
				if plates:
					for i in 9:
						var x := (i - 4) * half / 4.4
						k.box(Vector3(x, y + 0.04, 0.095 + row * 0.002), Vector3(half / 4.9, 0.16, 0.02), k.tint(Color(0.80, 0.68, 0.44), 0.08), Kit.Stuff.IRON, Basis(X, -0.10))
						k.blob(Vector3(x, y + 0.09, 0.112), Vector3(0.022, 0.022, 0.015), RED, Kit.Stuff.CLOTH, 0.0, 3, 5)
				else:
					for i in 13:       # rings that hang in one another
						var at := Vector3((i - 6 + 0.5 * (row % 2)) * half / 6.3, y, 0.085)
						if absf(at.x) > half:
							continue
						for j in 6:
							var a := TAU * j / 6.0
							var b := TAU * (j + 1) / 6.0
							k.beam(at + Vector3(cos(a), sin(a), 0) * 0.036, at + Vector3(cos(b), sin(b), 0) * 0.036, 0.010, STEEL * 1.15, 4, Kit.Stuff.IRON, -1.0, false)
			k.plate(Vector3(0, 0.05, 0.10), Vector3(0.84, 0, 0), Y * 0.07, GOLD, Kit.Stuff.IRON)
		"horseshoe":
			k.inside(Transform3D(Basis(X, -0.15), Vector3(0, 0.62, 0)), func() -> void:
				var out := PackedVector2Array()
				for i in 17:
					var a := -0.95 + i / 16.0 * (PI + 1.90)
					out.append(Vector2(cos(a) * 0.54, sin(a) * 0.58))
				for i in 17:
					var a := PI + 0.95 - i / 16.0 * (PI + 1.90)
					out.append(Vector2(cos(a) * 0.32, sin(a) * 0.36))
				k.carve(out, 0.10, STEEL * 0.92, 0.0, Kit.Stuff.IRON, true)
				for i in 7:
					var a := -0.45 + i / 6.0 * (PI + 0.90)
					k.box(Vector3(cos(a) * 0.43, sin(a) * 0.47, 0.055), Vector3(0.05, 0.05, 0.02), Color(0.10, 0.09, 0.09), Kit.Stuff.IRON))
		"caltrop":
			for e: Array in [[Vector3(-0.32, 0.20, 0.10), 0.2, 0.50], [Vector3(0.36, 0.18, 0.16), 1.2, 0.44], [Vector3(0.04, 0.18, -0.36), 2.2, 0.46]]:
				for tip: Vector3 in [Y, Vector3(0.94, -0.33, 0), Vector3(-0.47, -0.33, 0.82), Vector3(-0.47, -0.33, -0.82)]:
					k.beam(e[0], (e[0] as Vector3) + tip.rotated(Y, e[1]) * e[2], 0.075, STEEL * 0.85, 7, Kit.Stuff.IRON, 0.004, false)
		"falcon":
			k.lathe(Vector3.ZERO, [Vector2(0.20, 0), Vector2(0.16, 0.18), Vector2(0.30, 0.34), Vector2(0.0, 0.36)], Kit.DARK, Kit.Stuff.LOG, 12)
			P.falcon(k, Vector3(0, 0.38, 0), 1.5, 0.5)
		_:
			return Riches.draw(k, what)
	return true
