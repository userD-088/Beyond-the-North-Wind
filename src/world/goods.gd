class_name Goods extends RefCounted
## Small pictures of goods and ideas, only ever seen as icons. About one metre in size, standing on y = 0.

const C := preload("res://src/world/carpenter.gd")
const V := preload("res://src/world/village_plans.gd")
const F := preload("res://src/world/fort_plans.gd")
const RED := Kit.OXBLOOD
const BLUE := Kit.TURQUOISE
const GOLD := Kit.GOLD
const Y := Vector3.UP
const Z := Vector3.BACK
const STEEL := Color(0.72, 0.74, 0.78)


static func draw(k: Kit, what: String) -> bool:
	k.crook = 0.0
	match what:
		"wood":
			for p: Vector2 in [Vector2(-0.27, 0.24), Vector2(0.27, 0.24), Vector2(0.0, 0.70)]:
				k.beam(Vector3(p.x, p.y, 0.55), Vector3(p.x, p.y, -0.55), 0.25, k.tint(Color(0.66, 0.54, 0.44), 0.12), 14, Kit.Stuff.BARK)
		"planks":
			for r in 3:
				for i in 3 - r % 2:
					k.box(Vector3(-0.36 + i * 0.36 + (r % 2) * 0.18, 0.09 + r * 0.17, 0), Vector3(0.32, 0.13, 1.3), k.tint(Kit.CUT, 0.10), Kit.Stuff.PLANK)
			k.box(Vector3(0.05, 0.60, 0.05), Vector3(0.30, 0.12, 1.25), k.tint(Kit.CUT, 0.10), Kit.Stuff.PLANK, Basis(Y, 0.35))
		"shingle":
			for r in 3:
				for i in 4:
					k.carve(C._moved([-0.15, 0.45, -0.15, 0.12, 0, 0, 0.15, 0.12, 0.15, 0.45], Vector2(-0.48 + i * 0.32 + (r % 2) * 0.12, r * 0.28)), 0.06, k.tint(Color(0.70, 0.50, 0.33), 0.14), 0.14 - r * 0.06, Kit.Stuff.PLANK)
		"charcoal":
			for i in 13:
				var a := i * 2.4
				k.blob(Vector3(cos(a) * 0.45 * sqrt(i / 13.0), 0.16 + 0.42 * (1.0 - i / 13.0), sin(a) * 0.45 * sqrt(i / 13.0)), Vector3(0.42, 0.32, 0.36), k.tint(Color(0.16, 0.15, 0.16), 0.3), Kit.Stuff.ROCK, 0.18, 4, 7)
			k.blob(Vector3(0.12, 0.34, 0.42), Vector3(0.30, 0.20, 0.20), Color.BLACK, Kit.Stuff.EMBER, 0.1, 3, 7)
		"tar":
			C.barrel(k, Vector3.ZERO, 0.42, 0.95, true)
			k.box(Vector3(0, 0.80, 0), Vector3(0.52, 0.03, 0.52), Color(0.05, 0.04, 0.04), Kit.Stuff.IRON)
			k.beam(Vector3(0.10, 0.75, 0.05), Vector3(0.45, 1.35, -0.1), 0.035, Kit.CUT, 7, Kit.Stuff.PLANK)
			k.lathe(Vector3(0.30, 0.25, 0.28), [Vector2(0.10, 0), Vector2(0.13, 0.30), Vector2(0.06, 0.48)], Color(0.06, 0.05, 0.05), Kit.Stuff.IRON, 8)
		"clay":
			for e: Array in [[Vector3(-0.30, 0.18, 0.05), 0.2], [Vector3(0.34, 0.18, -0.05), -0.2], [Vector3(0.0, 0.52, 0.0), 0.6]]:
				k.inside(Transform3D(Basis(Y, e[1]), e[0]), func() -> void: k.blob(Vector3.ZERO, Vector3(0.62, 0.42, 0.80), k.tint(Color(0.66, 0.40, 0.25)), Kit.Stuff.CLAY, 0.05, 6, 10))
		"ore":
			for i in 7:
				var a := i * 2.4
				k.blob(Vector3(cos(a) * 0.38 * sqrt(i / 7.0), 0.18 + 0.36 * (1.0 - i / 7.0), sin(a) * 0.38 * sqrt(i / 7.0)), Vector3(0.52, 0.42, 0.46), k.tint(Color(0.62, 0.30, 0.15), 0.2), Kit.Stuff.CLAY, 0.18, 4, 7)
		"cabbage":
			k.blob(Vector3(0, 0.46, 0), Vector3(0.82, 0.76, 0.82), Color(0.62, 0.74, 0.40), Kit.Stuff.CLAY, 0.05, 8, 14)
			for i in 9:
				var a := i * 2.4
				k.inside(Transform3D(Basis(Y, a) * Basis(Vector3.RIGHT, 0.55 - i * 0.05), Vector3(0, 0.12 + i * 0.03, 0)), func() -> void:
					k.blob(Vector3(0, 0.22, 0.40), Vector3(0.80, 0.70, 0.12), k.tint(Color(0.42, 0.60, 0.30), 0.18), Kit.Stuff.CLAY, 0.08, 6, 10))
		"silver":       # weighed, not counted: dirhams from the south and a ring
			for e: Array in [[Vector3(-0.28, 0, 0.12), 5], [Vector3(0.30, 0, -0.10), 8], [Vector3(0.22, 0, 0.46), 2]]:
				for i: int in e[1]:
					k.lathe(e[0] + Vector3(k.rng.randf_range(-0.03, 0.03), i * 0.075, k.rng.randf_range(-0.03, 0.03)), [Vector2(0.30, 0), Vector2(0.31, 0.03), Vector2(0.30, 0.066), Vector2(0.24, 0.056), Vector2(0, 0.056)], k.tint(Color(0.90, 0.90, 0.92), 0.05), Kit.Stuff.IRON, 18)
			k.inside(Transform3D(Basis(Vector3.RIGHT, -1.0) * Basis(Y, 0.4), Vector3(-0.42, 0.42, 0.42)), func() -> void:
				k.lathe(Vector3.ZERO, [Vector2(0.28, 0), Vector2(0.33, 0.05), Vector2(0.28, 0.10), Vector2(0.23, 0.05), Vector2(0.28, 0)], Color(0.86, 0.87, 0.90), Kit.Stuff.IRON, 20))
		"steel":        # bars as the smith likes them
			for e: Array in [[Vector3(-0.26, 0.07, 0), 0.0], [Vector3(0.02, 0.07, 0), 0.0], [Vector3(0.30, 0.07, 0), 0.0], [Vector3(-0.10, 0.21, 0), 0.0], [Vector3(0.18, 0.21, 0), 0.0], [Vector3(0.05, 0.36, 0), 0.5]]:
				k.box(e[0], Vector3(0.22, 0.12, 1.35), k.tint(Color(0.56, 0.64, 0.76), 0.08), Kit.Stuff.IRON, Basis(Y, e[1]))
		"iron":
			var c := Color(0.40, 0.39, 0.42)
			for e: Array in [[Vector3(-0.30, 0.15, 0.05), 0.2], [Vector3(0.32, 0.15, -0.05), -0.15], [Vector3(0.0, 0.45, 0.0), 0.7]]:
				k.inside(Transform3D(Basis(Y, e[1]), e[0]), func() -> void:
					var t := [Vector3(-0.17, 0.14, 0.36), Vector3(0.17, 0.14, 0.36), Vector3(0.17, 0.14, -0.36), Vector3(-0.17, 0.14, -0.36)]
					var b := [Vector3(-0.25, -0.14, 0.46), Vector3(0.25, -0.14, 0.46), Vector3(0.25, -0.14, -0.46), Vector3(-0.25, -0.14, -0.46)]
					k.quad(t[3], t[2], t[1], t[0], c, Kit.Stuff.IRON)
					for i in 4:
						k.quad(t[i], t[(i + 1) % 4], b[(i + 1) % 4], b[i], c, Kit.Stuff.IRON))
		"rye", "barley", "flax":
			var c: Color = {"rye": Color(0.84, 0.64, 0.30), "barley": Color(0.90, 0.78, 0.46), "flax": Color(0.62, 0.62, 0.34)}[what]
			for i in 26:
				var a := i * 2.4
				var r := 0.16 * sqrt(i / 26.0)
				var foot := Vector3(cos(a) * r * 1.7, 0, sin(a) * r * 1.7)
				var neck := Vector3(cos(a) * r * 0.8, 0.52, sin(a) * r * 0.8)
				var top := Vector3(cos(a) * r * 3.0, 1.0 + 0.1 * cos(i), sin(a) * r * 3.0)
				k.beam(foot, neck, 0.02, c, 4, Kit.Stuff.WICKER)
				k.beam(neck, top, 0.02, c, 4, Kit.Stuff.WICKER)
				if what == "flax":
					k.blob(top, Vector3(0.12, 0.10, 0.12), Color(0.38, 0.52, 0.90), Kit.Stuff.CLOTH, 0.0, 4, 6)
				else:
					k.beam(top, top + (top - neck) * 0.38, 0.05, c * 1.1, 5, Kit.Stuff.WICKER, 0.012)
			k.lathe(Vector3(0, 0.46, 0), [Vector2(0.17, 0), Vector2(0.19, 0.06), Vector2(0.17, 0.12)], RED, Kit.Stuff.CLOTH, 12)
		"flour":
			C.sack(k, Vector3(-0.12, 0, 0), 0.80, Color(0.86, 0.80, 0.68))
			k.lathe(Vector3(0.44, 0, 0.30), [Vector2(0.14, 0), Vector2(0.26, 0.16), Vector2(0.23, 0.16), Vector2(0, 0.13)], Kit.HONEY, Kit.Stuff.PLANK, 13)
			k.blob(Vector3(0.44, 0.15, 0.30), Vector3(0.42, 0.24, 0.42), Color(0.96, 0.94, 0.88), Kit.Stuff.CLAY, 0.03, 5, 10)
		"bread":
			k.blob(Vector3(0, 0.36, 0), Vector3(1.35, 0.78, 0.95), Color(0.74, 0.44, 0.20), Kit.Stuff.CLAY, 0.03, 9, 16)
			for i in 3:
				k.blob(Vector3(-0.33 + i * 0.33, 0.68 - absf(i - 1) * 0.06, 0.06), Vector3(0.11, 0.17, 0.62), Color(0.95, 0.84, 0.62), Kit.Stuff.CLAY, 0.0, 5, 8)
		"berries":
			C.basket(k, Vector3.ZERO, 0.50, 0.55)
			for i in 22:
				var a := i * 2.4
				var r := 0.42 * sqrt(i / 22.0)
				k.blob(Vector3(cos(a) * r, 0.62 + 0.16 * (1.0 - r / 0.42), sin(a) * r), Vector3.ONE * 0.21, k.tint([Color(0.72, 0.10, 0.08), Color(0.24, 0.10, 0.34), Color(0.80, 0.22, 0.10)][i % 3], 0.1), Kit.Stuff.CLAY, 0.0, 5, 8)
		"apple":
			for e: Array in [[Vector3(-0.30, 0.28, 0.10), 0.62, Color(0.72, 0.14, 0.08)], [Vector3(0.32, 0.27, 0.0), 0.60, Color(0.80, 0.42, 0.14)], [Vector3(0.02, 0.27, 0.46), 0.58, Color(0.62, 0.62, 0.20)]]:
				var s: float = e[1]
				k.lathe(e[0] - Y * s * 0.45, [Vector2(0.02, 0.04) * s, Vector2(0.22, 0.0) * s, Vector2(0.44, 0.22) * s, Vector2(0.50, 0.50) * s, Vector2(0.38, 0.82) * s, Vector2(0.18, 0.90) * s, Vector2(0.02, 0.80) * s], e[2], Kit.Stuff.CLAY, 14)
				k.beam(e[0] + Y * s * 0.30, e[0] + Vector3(0.05, 0.66, 0) * s, 0.02, Kit.DARK, 5)
		"honey":
			C.pot(k, Vector3(0, 0, 0), 0.44, 0.80, Color(0.70, 0.42, 0.24))
			k.blob(Vector3(0, 0.74, 0), Vector3(0.62, 0.20, 0.62), Color(0.88, 0.44, 0.03), Kit.Stuff.CLAY, 0.0, 5, 12)
			k.beam(Vector3(0.05, 0.75, 0.05), Vector3(0.40, 1.28, -0.05), 0.035, Kit.HONEY, 7, Kit.Stuff.PLANK)
		"fish", "smoked":
			var c := Color(0.52, 0.62, 0.66) if what == "fish" else Color(0.66, 0.42, 0.20)
			k.inside(Transform3D(Basis(Z, 0.35), Vector3(0, 0.5, 0)), func() -> void:
				var fish := PackedVector2Array([Vector2(0.72, 0.02), Vector2(0.52, 0.20), Vector2(0.15, 0.29), Vector2(-0.22, 0.20), Vector2(-0.46, 0.05), Vector2(-0.74, 0.28), Vector2(-0.66, 0.0),
					Vector2(-0.74, -0.28), Vector2(-0.46, -0.05), Vector2(-0.22, -0.18), Vector2(0.15, -0.25), Vector2(0.52, -0.16)])
				k.carve(fish, 0.20, c, 0.0, Kit.Stuff.FUR)
				k.beam(Vector3(0.48, 0.05, 0.08), Vector3(0.48, 0.05, 0.13), 0.05, Color(0.1, 0.1, 0.12), 9, Kit.Stuff.IRON)
				k.carve(PackedVector2Array([Vector2(0.10, 0.26), Vector2(-0.12, 0.44), Vector2(-0.24, 0.20)]), 0.08, RED if what == "fish" else c * 0.7))
			if what == "smoked":
				k.beam(Vector3(-0.42, 0.40, 0.05), Vector3(-0.42, 1.10, 0.05), 0.02, Kit.STRAW, 5, Kit.Stuff.WICKER)
		"meat":
			k.inside(Transform3D(Basis(Z, 0.7), Vector3(0.0, 0.45, 0)), func() -> void:
				k.blob(Vector3(0.10, 0, 0), Vector3(0.95, 0.66, 0.60), Color(0.62, 0.24, 0.16), Kit.Stuff.CLAY, 0.04, 8, 13)
				k.blob(Vector3(0.52, 0, 0), Vector3(0.14, 0.44, 0.42), Color(0.86, 0.62, 0.50), Kit.Stuff.CLAY, 0.0, 6, 11)
				k.beam(Vector3(-0.30, 0, 0), Vector3(-0.80, 0, 0), 0.07, Color(0.92, 0.86, 0.72), 9, Kit.Stuff.CLAY)
				for s: float in [-1.0, 1.0]:
					k.blob(Vector3(-0.82, s * 0.07, 0), Vector3.ONE * 0.18, Color(0.92, 0.86, 0.72), Kit.Stuff.CLAY, 0.0, 5, 8))
		"cheese":
			k.lathe(Vector3.ZERO, [Vector2(0.0, 0), Vector2(0.56, 0.0), Vector2(0.60, 0.06), Vector2(0.60, 0.36), Vector2(0.56, 0.42), Vector2(0, 0.42)], Color(0.90, 0.70, 0.34), Kit.Stuff.CLAY, 20)
			k.inside(Transform3D(Basis(Y, 0.5), Vector3(0.1, 0.43, 0)), func() -> void: k.carve(PackedVector2Array([Vector2(-0.45, 0), Vector2(0.35, 0), Vector2(0.35, 0.34)]), 0.40, Color(0.96, 0.84, 0.52), 0.0, Kit.Stuff.CLAY, true))
		"mead":
			k.lathe(Vector3(-0.1, 0, 0), [Vector2(0.0, 0), Vector2(0.46, 0.0), Vector2(0.42, 0.30), Vector2(0.38, 0.92), Vector2(0.33, 0.92), Vector2(0.32, 0.80), Vector2(0, 0.80)], Kit.HONEY, Kit.Stuff.PLANK, 18)
			for y: float in [0.14, 0.72]:
				k.lathe(Vector3(-0.1, y, 0), [Vector2(0.455 - y * 0.06, 0), Vector2(0.47 - y * 0.06, 0.05), Vector2(0.45 - y * 0.06, 0.10)], GOLD, Kit.Stuff.IRON, 18)
			for i in 7:
				var a := i * 2.4
				k.blob(Vector3(-0.1 + cos(a) * 0.07 * sqrt(i), 0.90 + 0.05 * sin(i * 3.0), sin(a) * 0.07 * sqrt(i)), Vector3(0.34, 0.22, 0.34), Color(0.98, 0.94, 0.82), Kit.Stuff.CLAY, 0.0, 6, 9)
			for e: Array in [[Vector3(0.28, 0.74, 0), Vector3(0.62, 0.70, 0)], [Vector3(0.62, 0.70, 0), Vector3(0.66, 0.36, 0)], [Vector3(0.66, 0.36, 0), Vector3(0.32, 0.22, 0)]]:
				k.beam(e[0], e[1], 0.06, Kit.HONEY, 8, Kit.Stuff.PLANK)
		"feast":
			k.lathe(Vector3.ZERO, [Vector2(0.0, 0), Vector2(0.62, 0.0), Vector2(0.66, 0.08), Vector2(0.60, 0.06), Vector2(0, 0.05)], Kit.HONEY, Kit.Stuff.PLANK, 18)
			k.blob(Vector3(0, 0.30, 0), Vector3(0.86, 0.52, 0.60), Color(0.64, 0.32, 0.14), Kit.Stuff.CLAY, 0.04, 8, 13)
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(s * 0.30, 0.30, 0.14), Vector3(s * 0.62, 0.48, 0.2), 0.05, Color(0.92, 0.86, 0.72), 7, Kit.Stuff.CLAY)
				k.blob(Vector3(s * 0.44, 0.14, 0.30), Vector3.ONE * 0.2, Color(0.72, 0.16, 0.08), Kit.Stuff.CLAY, 0.0, 5, 8)
		"salt":
			k.lathe(Vector3.ZERO, [Vector2(0.20, 0), Vector2(0.52, 0.26), Vector2(0.48, 0.26), Vector2(0, 0.2)], Kit.HONEY, Kit.Stuff.PLANK, 16)
			k.lathe(Vector3(0, 0.2, 0), [Vector2(0.48, 0), Vector2(0.30, 0.26), Vector2(0.08, 0.50), Vector2(0, 0.52)], Color(0.97, 0.97, 0.97), Kit.Stuff.CLAY, 14)
		"wool":
			for e: Array in [[Vector3(-0.28, 0.28, 0.0), 0.58, Color(0.90, 0.86, 0.76)], [Vector3(0.30, 0.26, 0.10), 0.54, RED], [Vector3(0.02, 0.62, 0.0), 0.50, Color(0.40, 0.47, 0.56)]]:
				k.blob(e[0], Vector3.ONE * e[1], e[2], Kit.Stuff.CLOTH, 0.02, 9, 14)
			k.beam(Vector3(-0.1, 0.55, 0.28), Vector3(0.62, 1.02, -0.15), 0.025, Kit.HONEY, 7, Kit.Stuff.PLANK)
		"linen":
			for i in 3:
				k.beam(Vector3(-0.55, 0.17 + (0.30 if i == 2 else 0.0), -0.2 + (i % 2) * 0.38 + (0.19 if i == 2 else 0.0)), Vector3(0.55, 0.17 + (0.30 if i == 2 else 0.0), -0.2 + (i % 2) * 0.38 + (0.19 if i == 2 else 0.0)), 0.18, [Color(0.88, 0.84, 0.74), Color(0.80, 0.76, 0.64), Color(0.90, 0.87, 0.80)][i], 16, Kit.Stuff.WOVEN if i == 2 else Kit.Stuff.CLOTH)
		"clothes", "coat":
			var c := Color(0.90, 0.87, 0.80) if what == "clothes" else Color(0.44, 0.28, 0.18)
			var stuff := Kit.Stuff.CLOTH if what == "clothes" else Kit.Stuff.FUR
			k.carve(PackedVector2Array([Vector2(-0.16, 1.10), Vector2(0.16, 1.10), Vector2(0.62, 0.88), Vector2(0.74, 0.46), Vector2(0.52, 0.40), Vector2(0.38, 0.66), Vector2(0.44, 0.0), Vector2(-0.44, 0.0), Vector2(-0.38, 0.66), Vector2(-0.52, 0.40), Vector2(-0.74, 0.46), Vector2(-0.62, 0.88)]), 0.16, c, 0.0, stuff)
			k.plate(Vector3(0, 0.12, 0.09), Vector3(0.84, 0, 0), Y * 0.18, RED, Kit.Stuff.FRIEZE, Rect2(0, 0.254, 0.75, 0.242))
			k.plate(Vector3(0, 0.62, 0.09), Vector3(0.78, 0, 0), Y * 0.08, RED if what == "clothes" else GOLD, Kit.Stuff.CLOTH)
			k.plate(Vector3(0, 0.92, 0.09), Vector3(0.12, 0, 0), Y * 0.32, RED, Kit.Stuff.BRAID, Rect2(0, 0, 1, 1.5))
		"leather":
			for e: Array in [[Vector3(-0.55, 0.19, 0.16), 0.19, Color(0.52, 0.28, 0.14)], [Vector3(-0.55, 0.17, -0.22), 0.17, Color(0.40, 0.21, 0.11)], [Vector3(-0.50, 0.47, -0.02), 0.18, Color(0.60, 0.36, 0.19)]]:
				k.beam(e[0], e[0] + Vector3(1.1, 0, 0), e[1], e[2], 16, Kit.Stuff.CLAY)
				k.beam(e[0] + Vector3(0.45, 0, 0), e[0] + Vector3(0.56, 0, 0), e[1] + 0.02, Kit.STRAW, 16, Kit.Stuff.WICKER)
		"hide", "fur":
			var c := Color(0.66, 0.52, 0.40) if what == "hide" else Color(0.50, 0.27, 0.13)
			if what == "hide":       # stretched to dry
				for x: float in [-0.74, 0.74]:
					k.beam(Vector3(x, -0.30, -0.12), Vector3(x, 1.42, -0.12), 0.045, Kit.HONEY, 7, Kit.Stuff.PLANK)
				for y: float in [-0.20, 1.30]:
					k.beam(Vector3(-0.86, y, -0.12), Vector3(0.86, y, -0.12), 0.045, Kit.HONEY, 7, Kit.Stuff.PLANK)
				for e: Array in [[-0.55, 1.05], [0.55, 1.05], [0.58, 0.10], [-0.58, 0.10]]:
					k.beam(Vector3(e[0], e[1], -0.02), Vector3(signf(e[0]) * 0.74, e[1] + (0.25 if e[1] > 0.5 else -0.25), -0.12), 0.014, Kit.CUT, 4, Kit.Stuff.WICKER)
			k.inside(Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 0.55, 0)), func() -> void:
				k.carve(PackedVector2Array([Vector2(-0.55, 0.55), Vector2(-0.18, 0.38), Vector2(-0.10, 0.60), Vector2(0.10, 0.60), Vector2(0.18, 0.38), Vector2(0.55, 0.55), Vector2(0.40, 0.05), Vector2(0.58, -0.45),
					Vector2(0.22, -0.32), Vector2(0.06, -0.38), Vector2(0.0, -0.75), Vector2(-0.06, -0.38), Vector2(-0.22, -0.32), Vector2(-0.58, -0.45), Vector2(-0.40, 0.05)]), 0.10, c, 0.0, Kit.Stuff.FUR)
				if what == "fur":        # a thick tail and a light belly
					k.blob(Vector3(0, -0.72, 0.02), Vector3(0.26, 0.62, 0.20), c * 0.8, Kit.Stuff.FUR, 0.05, 8, 10)
					k.blob(Vector3(0, 0.02, 0.05), Vector3(0.34, 0.90, 0.08), Color(0.86, 0.72, 0.54), Kit.Stuff.FUR, 0.04, 8, 10))
		"pottery":
			C.pot(k, Vector3(-0.26, 0, 0), 0.34, 0.82, Color(0.62, 0.36, 0.22))
			C.pot(k, Vector3(0.36, 0, 0.12), 0.26, 0.55, Color(0.46, 0.34, 0.27))
			k.lathe(Vector3(-0.26, 0.36, 0), [Vector2(0.335, 0), Vector2(0.345, 0.05)], Kit.CUT, Kit.Stuff.CLAY, 14)
			k.lathe(Vector3(0.02, 0, 0.48), [Vector2(0.10, 0), Vector2(0.25, 0.16), Vector2(0.22, 0.16), Vector2(0, 0.08)], Color(0.66, 0.42, 0.28), Kit.Stuff.CLAY, 13)
		"woodware":
			k.lathe(Vector3(-0.22, 0, 0), [Vector2(0.18, 0), Vector2(0.42, 0.26), Vector2(0.37, 0.26), Vector2(0, 0.10)], Kit.HONEY, Kit.Stuff.PLANK, 16)
			C.basket(k, Vector3(0.38, 0, -0.10), 0.30, 0.50)
			k.inside(Transform3D(Basis(Z, -0.5), Vector3(-0.05, 0.12, 0.18)), func() -> void:
				k.beam(Vector3(0, 0.12, 0), Vector3(0, 0.85, 0), 0.035, Kit.CUT, 7, Kit.Stuff.PLANK)
				k.blob(Vector3(0, 0.98, 0), Vector3(0.24, 0.32, 0.09), Kit.CUT, Kit.Stuff.PLANK, 0.0, 6, 10))
		"comb":
			k.carve(PackedVector2Array([Vector2(-0.55, 0.45), Vector2(0.55, 0.45), Vector2(0.55, 0.62), Vector2(0.30, 0.78), Vector2(0.20, 0.98), Vector2(0.0, 0.84), Vector2(-0.20, 0.98), Vector2(-0.30, 0.78), Vector2(-0.55, 0.62)]), 0.14, Color(0.92, 0.86, 0.72), 0.0, Kit.Stuff.CLAY)
			for i in 11:
				k.box(Vector3(-0.50 + i * 0.10, 0.23, 0), Vector3(0.055, 0.46, 0.09), Color(0.92, 0.86, 0.72), Kit.Stuff.CLAY)
			C.disc(k, Vector3(0, 0.66, 0.06), 0.15, RED, 0, 0.03)
		"rope":
			for r in 3:
				k.lathe(Vector3.ZERO, [Vector2(0.38, 0.02 + r * 0.15), Vector2(0.52, 0.04 + r * 0.15), Vector2(0.54, 0.10 + r * 0.15), Vector2(0.50, 0.16 + r * 0.15), Vector2(0.38, 0.17 + r * 0.15), Vector2(0.34, 0.10 + r * 0.15), Vector2(0.38, 0.02 + r * 0.15)], k.tint(Color(0.74, 0.62, 0.40)), Kit.Stuff.WICKER, 18)
			k.beam(Vector3(0.42, 0.40, 0.2), Vector3(0.80, 0.06, 0.45), 0.075, Color(0.74, 0.62, 0.40), 8, Kit.Stuff.WICKER)
		"herbs":
			for i in 9:
				var a := i * 0.7 - 2.8
				k.beam(Vector3(0, 0.20, 0), Vector3(sin(a * 0.4) * 0.55, 1.05 - absf(a) * 0.08, 0.1 * cos(i)), 0.02, Color(0.36, 0.48, 0.20), 5, Kit.Stuff.WICKER)
				k.blob(Vector3(sin(a * 0.4) * 0.55, 1.05 - absf(a) * 0.08, 0.1 * cos(i)), Vector3(0.20, 0.24, 0.20), [Color(0.38, 0.54, 0.22), Color(0.86, 0.82, 0.60), Color(0.62, 0.36, 0.66)][i % 3], Kit.Stuff.MOSS, 0.08, 5, 8)
			k.lathe(Vector3(0, 0.12, 0), [Vector2(0.12, 0), Vector2(0.15, 0.10), Vector2(0.12, 0.2)], RED, Kit.Stuff.CLOTH, 11)
			for i in 5:
				k.beam(Vector3(0, 0.15, 0), Vector3(-0.2 + i * 0.1, -0.1, 0.03), 0.018, Color(0.36, 0.48, 0.20), 4, Kit.Stuff.WICKER)
		"tools":
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(-s * 0.48, 0, s * 0.05), Vector3(s * 0.34, 1.0, s * 0.05), 0.05, Kit.HONEY, 8, Kit.Stuff.PLANK)
			k.inside(Transform3D(Basis(Z, -0.68), Vector3(0.34, 1.0, 0.05)), func() -> void: k.box(Vector3.ZERO, Vector3(0.60, 0.22, 0.20), STEEL * 0.8, Kit.Stuff.IRON))
			k.inside(Transform3D(Basis(Z, 0.68), Vector3(-0.30, 0.95, -0.05)), func() -> void: k.carve(PackedVector2Array([Vector2(0.10, 0.10), Vector2(-0.12, 0.12), Vector2(-0.46, 0.24), Vector2(-0.50, 0.0), Vector2(-0.44, -0.26), Vector2(-0.12, -0.10), Vector2(0.10, -0.10)]), 0.10, STEEL, 0.0, Kit.Stuff.IRON))
		"spear":
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(-s * 0.55, 0, s * 0.06), Vector3(s * 0.38, 0.95, s * 0.06), 0.045, Kit.HONEY, 8, Kit.Stuff.PLANK)
				k.inside(Transform3D(Basis(Z, -s * 0.775), Vector3(s * 0.40, 0.97, s * 0.06)), func() -> void: k.carve(PackedVector2Array([Vector2(-0.045, -0.02), Vector2(0.045, -0.02), Vector2(0.12, 0.14), Vector2(0.0, 0.46), Vector2(-0.12, 0.14)]), 0.05, STEEL, 0.0, Kit.Stuff.IRON))
				k.beam(Vector3(s * 0.30, 0.87, s * 0.06), Vector3(s * 0.38, 0.95, s * 0.06), 0.075, RED, 9, Kit.Stuff.CLOTH)
		"bow":
			k.inside(Transform3D(Basis(Z, -0.5) * Basis(Y, PI / 2), Vector3(0.05, 0.55, 0)), func() -> void:
				var before := Vector3.ZERO
				for i in 13:
					var t := i / 6.0 - 1.0
					var p := Vector3(0, t * 0.68, 0.30 * (1.0 - t * t))
					if i > 0:
						k.beam(before, p, 0.050 - 0.022 * absf(t), Color(0.58, 0.34, 0.18), 7, Kit.Stuff.PLANK, -1.0, false)
					before = p
				k.beam(Vector3(0, 0.68, 0), Vector3(0, -0.68, 0), 0.012, Color(0.92, 0.88, 0.78), 4, Kit.Stuff.CLOTH, -1.0, false))
			for i in 3:
				var tail := Vector3(-0.50 + i * 0.12, 0.05, 0.14)
				var tip := Vector3(0.28 + i * 0.12, 0.95, 0.14)
				k.beam(tail, tip, 0.022, Kit.CUT, 5, Kit.Stuff.PLANK)
				k.beam(tip, tip + (tip - tail).normalized() * 0.16, 0.05, STEEL, 4, Kit.Stuff.IRON, 0.004)
				k.beam(tail, tail.lerp(tip, 0.2), 0.05, RED, 4, Kit.Stuff.FUR)
		"shield":
			k.inside(Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.56, 0)), func() -> void:
				k.beam(Vector3(0, 0, -0.10), Vector3(0, 0, -0.02), 0.58, Kit.IRON, 26, Kit.Stuff.IRON)
				C.disc(k, Vector3.ZERO, 0.55, RED, 1, 0.03)
				k.blob(Vector3(0, 0, 0.05), Vector3(0.28, 0.28, 0.22), STEEL, Kit.Stuff.IRON, 0.0, 7, 14))
		"sword":
			k.inside(Transform3D(Basis(Z, -0.7), Vector3(-0.36, 0.14, 0)), func() -> void:
				k.carve(PackedVector2Array([Vector2(-0.085, 0.28), Vector2(0.085, 0.28), Vector2(0.07, 1.16), Vector2(0.0, 1.34), Vector2(-0.07, 1.16)]), 0.05, STEEL * 1.1, 0.0, Kit.Stuff.IRON)
				k.box(Vector3(0, 0.25, 0), Vector3(0.42, 0.08, 0.10), GOLD, Kit.Stuff.IRON)
				k.beam(Vector3(0, 0.02, 0), Vector3(0, 0.22, 0), 0.05, RED, 9, Kit.Stuff.CLOTH)
				k.blob(Vector3(0, -0.03, 0), Vector3(0.20, 0.13, 0.12), GOLD, Kit.Stuff.IRON, 0.0, 6, 10))
		"armour":
			F.helmet(k, Vector3(0, 0.42, 0), 2.1)
			k.lathe(Vector3(0, 0.0, 0), [Vector2(0.46, 0), Vector2(0.42, 0.40)], Color(0.50, 0.50, 0.53), Kit.Stuff.IRON, 18)
		"jewel":
			k.lathe(Vector3(0, 0.10, 0), [Vector2(0.44, 0), Vector2(0.50, 0.08), Vector2(0.46, 0.17), Vector2(0.36, 0.17), Vector2(0.33, 0.08), Vector2(0.36, 0.0), Vector2(0.44, 0)], Color(0.98, 0.72, 0.28), Kit.Stuff.IRON, 22)
			for i in 5:
				var a := PI / 2 + (i - 2) * 0.5
				k.blob(Vector3(cos(a) * 0.48, 0.20, sin(a) * 0.48), Vector3(0.17, 0.17, 0.17), Color(0.86, 0.34, 0.02) if i % 2 == 0 else BLUE, Kit.Stuff.CLAY, 0.0, 6, 9)
			C.disc(k, Vector3(0, 0.62, 0), 0.36, GOLD, 0, 0.06)
		"amber":
			for e: Array in [[Vector3(-0.24, 0.26, 0.05), Vector3(0.56, 0.52, 0.44)], [Vector3(0.32, 0.20, 0.10), Vector3(0.44, 0.38, 0.38)], [Vector3(0.10, 0.60, -0.05), Vector3(0.42, 0.42, 0.36)]]:
				k.blob(e[0], e[1], k.tint(Color(0.86, 0.34, 0.02)), Kit.Stuff.CLAY, 0.08, 9, 14)
		"barrel":
			C.barrel(k, Vector3.ZERO, 0.46, 1.1)
		"candle":
			for e: Array in [[-0.30, 0.55], [0.0, 0.85], [0.30, 0.68]]:
				k.lathe(Vector3(e[0], 0, 0), [Vector2(0.115, 0), Vector2(0.11, e[1] - 0.03), Vector2(0.09, e[1]), Vector2(0, e[1] - 0.02)], Color(0.95, 0.84, 0.56), Kit.Stuff.CLAY, 13)
				k.lathe(Vector3(e[0], e[1], 0), [Vector2(0.03, 0.03), Vector2(0.06, 0.10), Vector2(0.035, 0.20), Vector2(0.0, 0.32)], Color(1.6, 1.0, 0.30), Kit.Stuff.CLAY, 9)
		"horse":
			k.lathe(Vector3.ZERO, [Vector2(0.42, 0), Vector2(0.42, 0.10), Vector2(0.30, 0.14), Vector2(0.26, 0.24), Vector2(0, 0.24)], Kit.DARK, Kit.Stuff.PLANK, 15)
			C._head(k, Vector3(-0.12, 0.30, 0), "horse", 0.95, Color(0.62, 0.36, 0.20), 1.0)
		"cart":
			k.inside(Transform3D(Basis.from_scale(Vector3.ONE * 0.44), Vector3(0, 0, 0.35)), func() -> void: V.cart(k, Vector3.ZERO, 0.0, "sacks"))
		"banner":
			k.beam(Vector3(-0.42, 0, 0), Vector3(-0.42, 1.35, 0), 0.045, Kit.HONEY, 9, Kit.Stuff.PLANK)
			C.spear(k, Vector3(-0.42, 1.35, 0), 0.28, GOLD)
			k.carve(PackedVector2Array([Vector2(-0.40, 1.28), Vector2(0.62, 1.16), Vector2(0.40, 0.88), Vector2(0.62, 0.58), Vector2(-0.40, 0.62)]), 0.03, RED, 0.0, Kit.Stuff.CLOTH, true)
			C.disc(k, Vector3(-0.06, 0.94, 0.0), 0.22, GOLD, 0, 0.03)
		"loyalty":
			C.disc(k, Vector3(0, 0.62, 0), 0.62, RED, 0, 0.10)
		"axe":
			k.beam(Vector3(-0.42, 0, 0), Vector3(0.36, 1.02, 0), 0.05, Kit.HONEY, 9, Kit.Stuff.PLANK)
			k.inside(Transform3D(Basis(Z, -0.65), Vector3(0.28, 0.90, 0)), func() -> void:
				k.carve(PackedVector2Array([Vector2(-0.10, 0.10), Vector2(0.12, 0.12), Vector2(0.46, 0.30), Vector2(0.52, 0.0), Vector2(0.44, -0.32), Vector2(0.12, -0.10), Vector2(-0.10, -0.10)]), 0.12, STEEL, 0.0, Kit.Stuff.IRON))
		"ice":
			for e: Array in [[Vector3(-0.42, 0.10, 0.18), 0.3, 0.8], [Vector3(0.44, 0.10, 0.10), -0.5, 0.75], [Vector3(-0.02, 0.10, -0.55), 0.1, 0.8]]:
				k.box(e[0], Vector3(e[2], 0.20, 0.62), Color(0.70, 0.88, 0.98), Kit.Stuff.CLAY, Basis(Y, e[1]) * Basis(Vector3.RIGHT, 0.10))
			k.beam(Vector3(-0.30, 0.16, 0.30), Vector3(0.40, 1.02, 0.30), 0.045, Kit.HONEY, 9, Kit.Stuff.PLANK)
			k.beam(Vector3(-0.44, -0.02, 0.30), Vector3(-0.28, 0.18, 0.30), 0.08, STEEL, 6, Kit.Stuff.IRON, 0.0)
		"palisade", "fence":
			for i in 4:
				k.stake(Vector3(-0.51 + i * 0.34, 0, 0), 1.25 - absf(i - 1.4) * 0.09, 0.17, k.tint(Kit.HONEY, 0.1), 10)
			k.beam(Vector3(-0.75, 0.42, 0.17), Vector3(0.75, 0.42, 0.17), 0.055, Kit.DARK, 7)
		"idea":       # a letter on birch bark and the bone it was scratched with
			k.inside(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.55, 0)), func() -> void:
				k.carve(PackedVector2Array([Vector2(-0.62, -0.40), Vector2(0.58, -0.44), Vector2(0.64, 0.42), Vector2(-0.58, 0.44)]), 0.05, Color(0.86, 0.72, 0.52), 0.0, Kit.Stuff.CLAY)
				for s: float in [-1.0, 1.0]:
					k.beam(Vector3(s * 0.62, -0.46, 0.02), Vector3(s * 0.62, 0.46, 0.02), 0.09, Color(0.88, 0.82, 0.74), 11, Kit.Stuff.BIRCH)
				C.disc(k, Vector3(0, 0.0, 0.0), 0.33, Color(0.40, 0.20, 0.10), 0, 0.03))
			k.beam(Vector3(0.10, 0.25, 0.34), Vector3(0.72, 0.95, 0.14), 0.035, Color(0.94, 0.90, 0.80), 8, Kit.Stuff.CLAY, 0.05)
		"horn":
			horn(k, Color(0.60, 0.46, 0.32))
		"map":
			k.carve(PackedVector2Array([Vector2(-0.68, 0.10), Vector2(0.66, 0.04), Vector2(0.70, 0.94), Vector2(-0.64, 1.00)]), 0.05, Color(0.86, 0.74, 0.54), 0.0, Kit.Stuff.CLAY)
			var way := [Vector2(-0.62, 0.34), Vector2(-0.38, 0.46), Vector2(-0.18, 0.40), Vector2(0.04, 0.58), Vector2(0.30, 0.52), Vector2(0.64, 0.72)]
			for i in way.size() - 1:
				k.beam(Vector3(way[i].x, way[i].y, 0.03), Vector3(way[i + 1].x, way[i + 1].y, 0.03), 0.035, BLUE, 6, Kit.Stuff.PAINT)
			for p: Vector2 in [Vector2(-0.30, 0.68), Vector2(0.12, 0.30), Vector2(0.40, 0.78)]:
				k.carve(C._moved([-0.10, 0, 0.10, 0, 0.10, 0.08, 0, 0.20, -0.10, 0.08], p), 0.04, RED, 0.04)
		"people":
			for e: Array in [[-0.30, RED, 0.92], [0.30, BLUE, 0.86]]:
				var s: float = e[2]
				k.lathe(Vector3(e[0], 0, 0), [Vector2(0.24, 0) * s, Vector2(0.27, 0.12) * s, Vector2(0.17, 0.55) * s, Vector2(0.24, 0.72) * s, Vector2(0.09, 0.84) * s], e[1], Kit.Stuff.CLOTH, 13)
				k.blob(Vector3(e[0], 1.0 * s, 0), Vector3(0.30, 0.34, 0.30) * s, Color(0.88, 0.66, 0.50), Kit.Stuff.CLAY, 0.0, 7, 12)
				k.lathe(Vector3(e[0], 1.02 * s, 0), [Vector2(0.18, 0) * s, Vector2(0.17, 0.10) * s, Vector2(0.05, 0.24) * s, Vector2(0, 0.25) * s], Kit.DARK, Kit.Stuff.FUR, 11)
		"warmth":
			for i in 5:
				var a := TAU * i / 5.0
				k.beam(Vector3(cos(a) * 0.55, 0.06, sin(a) * 0.55), Vector3(0, 0.42, 0), 0.09, k.tint(Color(0.40, 0.28, 0.20)), 9, Kit.Stuff.BARK)
			for e: Array in [[0.0, 0.0, 1.0], [-0.2, 0.1, 0.65], [0.22, 0.05, 0.7]]:
				k.lathe(Vector3(e[0], 0.15, e[1]), [Vector2(0.10, 0) * e[2], Vector2(0.26, 0.28) * e[2], Vector2(0.16, 0.66) * e[2], Vector2(0.0, 1.12) * e[2]], Color(1.0, 0.55, 0.14), Kit.Stuff.EMBER, 11)
		_:
			return Treasures.draw(k, what)
	return true


static func horn(k: Kit, color: Color) -> void:
	var before := Vector3.ZERO
	for i in 12:
		var t := i / 11.0
		var a := lerpf(-0.5, 1.9, t)
		var p := Vector3(0.52 - 0.72 * sin(a) * 0.9, 0.95 - 0.74 * (1.0 - cos(a)) * 0.62, 0)
		if i > 0:
			k.beam(before, p, lerpf(0.27, 0.03, (i - 1) / 11.0), color.lerp(Color(0.22, 0.16, 0.13), t * t), 13, Kit.Stuff.CLAY, lerpf(0.27, 0.03, t), i == 11)
		before = p
	for t: float in [0.02, 0.42]:
		var a := lerpf(-0.5, 1.9, t)
		var p := Vector3(0.52 - 0.72 * sin(a) * 0.9, 0.95 - 0.74 * (1.0 - cos(a)) * 0.62, 0)
		var b := lerpf(-0.5, 1.9, t + 0.07)
		var q := Vector3(0.52 - 0.72 * sin(b) * 0.9, 0.95 - 0.74 * (1.0 - cos(b)) * 0.62, 0)
		k.beam(p, q, lerpf(0.27, 0.03, t) + 0.025, Color(0.92, 0.68, 0.30), 13, Kit.Stuff.IRON)
