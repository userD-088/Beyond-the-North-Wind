class_name Figures extends RefCounted
## People and animals as tools/people.py and tools/beasts.py wrote them: four meshes for near, middle, far and shadows,
## one sheet with the bones of every motion, and the colours they wear.

## One row of the palette: coat, trim, trousers, hair, leather, mantle and which face; animals use the same places for
## coat, mane, hooves, belly, straps, cloth and horn. Place 0 is always left as the picture shows it.
const PLAIN := Color(0.86, 0.80, 0.70)
const DYES: Array[Color] = [Color(0.78, 0.72, 0.61), Color(0.50, 0.25, 0.19), Color(0.33, 0.40, 0.49), Color(0.42, 0.32, 0.23), Color(0.44, 0.45, 0.32), Color(0.66, 0.55, 0.34), Color(0.29, 0.42, 0.42), Color(0.56, 0.53, 0.49), Color(0.41, 0.31, 0.37), Color(0.60, 0.40, 0.27)]
const HAIRS: Array[Color] = [Color(0.72, 0.56, 0.32), Color(0.52, 0.36, 0.20), Color(0.80, 0.66, 0.42), Color(0.36, 0.25, 0.16), Color(0.62, 0.36, 0.18)]
const WOOL: Array[Color] = [Color(0.45, 0.40, 0.33), Color(0.36, 0.33, 0.31), Color(0.58, 0.52, 0.42), Color(0.30, 0.33, 0.38)]
const FOLK := 40            # rows of villagers, then as many of strangers, then the animals
const STRANGERS := 12
## Those who fight for a crown or a faith dress alike: coat, trim, trousers and mantle. They come after the animals.
const LIVERIES := {
	"crown": [Color(0.50, 0.13, 0.10), Color(0.80, 0.62, 0.26), Color(0.26, 0.21, 0.19), Color(0.52, 0.12, 0.09)],
	"cross": [Color(0.86, 0.84, 0.78), Color(0.60, 0.12, 0.09), Color(0.34, 0.32, 0.31), Color(0.88, 0.86, 0.80)],
	"order": [Color(0.84, 0.83, 0.80), Color(0.10, 0.10, 0.11), Color(0.24, 0.24, 0.25), Color(0.84, 0.83, 0.80)],
	"hides": [Color(0.30, 0.23, 0.17), Color(0.44, 0.17, 0.11), Color(0.24, 0.19, 0.15), Color(0.47, 0.44, 0.40)],
	"volga": [Color(0.20, 0.44, 0.45), Color(0.82, 0.70, 0.38), Color(0.62, 0.57, 0.48), Color(0.16, 0.30, 0.34)],
	"many": [Color(0.22, 0.28, 0.46), Color(0.76, 0.62, 0.30), Color(0.33, 0.30, 0.28), Color(0.18, 0.22, 0.38)],
	"felt": [Color(0.66, 0.56, 0.40), Color(0.56, 0.20, 0.12), Color(0.36, 0.28, 0.20), Color(0.42, 0.33, 0.24)]}
const BEASTS := {
	"horse": [[Color(0.42, 0.26, 0.16), Color(0.09, 0.07, 0.06)], [Color(0.24, 0.17, 0.13), Color(0.07, 0.06, 0.06)], [Color(0.62, 0.59, 0.55), Color(0.36, 0.34, 0.33)], [Color(0.64, 0.47, 0.28), Color(0.80, 0.70, 0.50)]],
	"elk": [[Color(0.27, 0.19, 0.13), Color(0.18, 0.13, 0.10), Color(0.52, 0.44, 0.35)]],
	"wolf": [[Color(0.44, 0.42, 0.39), Color(0.31, 0.29, 0.28), Color(0.66, 0.62, 0.55)], [Color(0.30, 0.29, 0.29), Color(0.20, 0.19, 0.19), Color(0.48, 0.45, 0.41)]],
	"dog": [[Color(0.66, 0.46, 0.27), Color(0.70, 0.52, 0.34), Color(0.86, 0.79, 0.67)], [Color(0.30, 0.27, 0.25), Color(0.24, 0.22, 0.21), Color(0.80, 0.76, 0.70)]],
	"cow": [[Color(0.52, 0.29, 0.17), Color(0.62, 0.48, 0.32), Color(0.74, 0.60, 0.50)], [Color(0.26, 0.20, 0.17), Color(0.30, 0.25, 0.21), Color(0.66, 0.55, 0.47)], [Color(0.74, 0.65, 0.52), Color(0.70, 0.60, 0.46), Color(0.72, 0.58, 0.50)]],
	"sheep": [[Color(0.76, 0.71, 0.61), Color(0.6, 0.5, 0.4), Color(0.27, 0.21, 0.17)], [Color(0.42, 0.34, 0.28), Color(0.4, 0.3, 0.25), Color(0.20, 0.16, 0.14)]],
	"pig": [[Color(0.45, 0.33, 0.26), Color(0.22, 0.17, 0.14), Color(0.62, 0.46, 0.39)]],
	"goose": [[Color(0.80, 0.78, 0.74), Color(0.50, 0.47, 0.43), Color(0.9, 0.9, 0.88)]],
	"hen": [[Color(0.52, 0.28, 0.13), Color(0.17, 0.13, 0.11), Color(0.9, 0.9, 0.88)], [Color(0.78, 0.74, 0.66), Color(0.40, 0.34, 0.28), Color(0.9, 0.9, 0.88)]],
	"crane": [[Color(0.64, 0.66, 0.70), Color(0.13, 0.13, 0.15), Color(0.9, 0.9, 0.88)]],
	"camel": [[Color(0.58, 0.43, 0.27), Color(0.34, 0.23, 0.15), Color(0.66, 0.54, 0.38)], [Color(0.46, 0.33, 0.21), Color(0.27, 0.18, 0.12), Color(0.58, 0.46, 0.32)]],
	"mammoth": [[Color(0.30, 0.19, 0.12), Color(0.20, 0.12, 0.08), Color(0.34, 0.24, 0.17)], [Color(0.24, 0.16, 0.11), Color(0.15, 0.10, 0.07), Color(0.30, 0.22, 0.16)]]}
const WHITE := [Color(0.90, 0.88, 0.84), Color(0.80, 0.78, 0.74), Color(0.74, 0.70, 0.66)]      # the one elk that is like no other

static var _loaded := {}
static var _rows := {}           # animal -> [first row, how many]
static var _palette: ImageTexture


## {meshes: [near, middle, far, plainest], material, clips: name -> [first row, frames], strides, bits: piece -> bit}
static func of(kind: String) -> Dictionary:
	if not _loaded.has(kind):
		var raw := FileAccess.get_file_as_bytes("res://assets/figures/%s.fig" % kind).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		var at := raw.decode_u32(0) + 4
		var head: Dictionary = JSON.parse_string(raw.slice(4, at).get_string_from_utf8())
		var wide := int(head.bones) * 3
		var size := wide * int(head.rows) * 8
		var bones := Image.create_from_data(wide, int(head.rows), false, Image.FORMAT_RGBAH, raw.slice(at, at + size))
		at += size
		var meshes: Array[ArrayMesh] = []
		for lod: Array in head.lods:
			var n := int(lod[0])
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			var v := raw.slice(at, at + n * 32).to_float32_array()
			var points := PackedVector3Array()
			var normals := PackedVector3Array()
			var uvs := PackedVector2Array()
			points.resize(n)
			normals.resize(n)
			uvs.resize(n)
			for i in n:
				points[i] = Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2])
				normals[i] = Vector3(v[(n + i) * 3], v[(n + i) * 3 + 1], v[(n + i) * 3 + 2])
				uvs[i] = Vector2(v[n * 6 + i * 2], v[n * 6 + i * 2 + 1])
			at += n * 32
			arrays[Mesh.ARRAY_VERTEX] = points
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_TEX_UV] = uvs
			arrays[Mesh.ARRAY_CUSTOM0] = raw.slice(at, at + n * 4)
			arrays[Mesh.ARRAY_CUSTOM1] = raw.slice(at + n * 4, at + n * 8)
			at += n * 8
			arrays[Mesh.ARRAY_INDEX] = raw.slice(at, at + int(lod[1]) * 4).to_int32_array()
			at += int(lod[1]) * 4
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			meshes.append(m)
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/figure.gdshader")
		material.set_shader_parameter("bones", ImageTexture.create_from_image(bones))
		material.set_shader_parameter("palette", palette())
		material.set_shader_parameter("skin_tex", preload("res://assets/photo/skin.webp"))
		material.set_shader_parameter("person", kind in ["man", "woman", "child"])
		var bits := {}
		for i: int in head.pieces.size():
			bits[head.pieces[i]] = 1 << i       # from the 24th on they travel in a number of their own, see Crowd._put
		bits.merge({"mail": 1 << 21, "lamellar": 1 << 22})       # no pieces of their own: the shader makes the coat into iron
		_loaded[kind] = {"meshes": meshes, "material": material, "clips": head.clips, "strides": head.strides, "bits": bits}
	return _loaded[kind]


static func palette() -> ImageTexture:
	if _palette == null:
		var rows: Array[Array] = []
		var luck := RandomNumberGenerator.new()
		luck.seed = 11
		for i in FOLK:           # every fifth is old: grey hair and the older face
			var old := i % 5 == 4
			rows.append([PLAIN, DYES[i % DYES.size()], DYES[(i * 7 + 1) % DYES.size()], WOOL[luck.randi() % 4], Color(0.74, 0.72, 0.69) if old else HAIRS[luck.randi() % HAIRS.size()], Color(0.30, 0.20, 0.13), DYES[(i * 3 + 2) % DYES.size()].darkened(0.25), Color8(1 if old else 0, 0, 0)])
		for i in STRANGERS:
			rows.append([PLAIN, [Color(0.42, 0.27, 0.18), Color(0.33, 0.30, 0.36), Color(0.48, 0.18, 0.13), Color(0.36, 0.35, 0.24)][i % 4], [Color(0.62, 0.46, 0.20), Color(0.44, 0.13, 0.10), Color(0.24, 0.28, 0.40)][i % 3], WOOL[i % 4], [Color(0.16, 0.12, 0.10), Color(0.28, 0.20, 0.14)][i % 2], Color(0.22, 0.15, 0.11), Color(0.24, 0.20, 0.19), Color8(i % 2, 0, 0)])
		for kind: String in BEASTS.keys() + ["white"]:
			var coats: Array = BEASTS.get(kind, [WHITE])
			_rows[kind] = [rows.size(), coats.size()]
			for c: Array in coats:
				rows.append([Color.WHITE, c[0], c[1], Color(0.13, 0.11, 0.10) if kind not in ["goose", "hen", "crane"] else Color(0.5, 0.4, 0.2), c[2] if c.size() > 2 else c[0].darkened(0.35), Color(0.27, 0.17, 0.10), Color(0.60, 0.15, 0.11), {"goose": Color(0.85, 0.46, 0.14), "hen": Color(0.78, 0.58, 0.24), "crane": Color(0.35, 0.33, 0.28), "mammoth": Color(0.84, 0.76, 0.60)}.get(kind, Color(0.68, 0.60, 0.46))])
		for kind: String in LIVERIES:
			var l: Array = LIVERIES[kind]
			_rows[kind] = [rows.size(), 4]
			for i in 4:
				rows.append([PLAIN, l[0], l[1], l[2], [HAIRS[1], HAIRS[3], HAIRS[0], Color(0.60, 0.57, 0.53)][i], Color(0.24, 0.17, 0.12), l[3], Color8(1 if i == 3 else 0, 0, 0)])
		var image := Image.create_empty(8, rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in 8:
				image.set_pixel(x, y, rows[y][x])
		_palette = ImageTexture.create_from_image(image)
	return _palette


## The row of the palette for one of a kind. Below zero it is white.
static func row(kind: String, dress: int) -> int:
	return _rows[kind][0] + dress % int(_rows[kind][1]) if dress >= 0 else _rows.white[0]


## For people: the first row of those who dress like that, and how many there are.
static func wardrobe(livery: String) -> Vector2i:
	palette()
	return Vector2i(_rows[livery][0], _rows[livery][1]) if _rows.has(livery) else (Vector2i(FOLK, STRANGERS) if livery == "strangers" else Vector2i(0, FOLK))
