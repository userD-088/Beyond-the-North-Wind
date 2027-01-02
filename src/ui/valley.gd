class_name Valley extends Control
## The valley somebody is about to settle in, seen from above like an old map.

const GRASS := Color(0.74, 0.71, 0.47)
const WATER := Color(0.36, 0.55, 0.62)
const BROOK := Color(0.45, 0.61, 0.65)
const BANK := Color(0.33, 0.36, 0.33)
const BOG := Color(0.57, 0.48, 0.32)
const ROCK := Color(0.66, 0.62, 0.56)
const WOODS := {Land.Plant.SPRUCE: Color(0.22, 0.32, 0.20), Land.Plant.PINE: Color(0.28, 0.37, 0.22), Land.Plant.OAK: Color(0.40, 0.42, 0.19)}
const LEAVES := Color(0.45, 0.50, 0.25)
const SHOWN := 720.0              # so many metres are to be seen from edge to edge
const CORNER := Vector2(-360, -165)

var from_seed := -1

var _land: Land
var _picture: ImageTexture
var _thread := Thread.new()


func _init() -> void:
	custom_minimum_size = Vector2(430, 430)
	clip_contents = true


## Shows the valley of this seed as soon as it has been drawn.
func show_seed(which: int) -> void:
	from_seed = which
	queue_redraw()
	if not _thread.is_started():
		_thread.start(_make.bind(which))


## Two of them must not be made at once, so whoever needs a valley waits for this one first.
func finish() -> void:
	if _thread.is_started():
		_thread.wait_to_finish()


func _exit_tree() -> void:
	finish()


func _process(_dt: float) -> void:
	if not _thread.is_started() or _thread.is_alive():
		return
	var made: Array = _thread.wait_to_finish()
	_land = made[0]
	_picture = ImageTexture.create_from_image(made[1])
	queue_redraw()
	if _land.rng_seed != from_seed:      # somebody has asked for another one meanwhile
		_thread.start(_make.bind(from_seed))


static func _make(which: int) -> Array:
	var land := Land.new(which)
	return [land, paint(land)]


static func paint(land: Land) -> Image:
	var first := Land.cell(CORNER)
	var wide := int(SHOWN / Land.CELL)
	var rows := []
	rows.resize(wide)
	Land.spread(wide, func(j: int) -> void:
		var row := PackedByteArray()
		for i in wide:
			var c := first + Vector2i(i, j)
			var at := c.y * Land.N + c.x
			var h := c.y * (Land.N + 1) + c.x
			var p := Land.centre(c)
			var color := GRASS
			if land.river[at] == 1:
				color = WATER
			elif land.brook[at] == 1:
				color = BROOK
			elif land.banks[h] < 3.0:
				color = BANK
			else:
				color = color.lerp(BOG, land.wet(p.x, p.y)).lerp(ROCK, maxf(land.stony(p.x, p.y), 0.7 * land.steep[at]))
				color = color.lerp(LEAVES, land.forest(c) * 0.7)
				if land.trees[at] != Land.Plant.NONE:
					color = WOODS.get(land.trees[at], LEAVES.darkened(0.2))
				var light := land.heights[h + 1] - land.heights[h] + land.heights[h + Land.N + 1] - land.heights[h]      # from the north-west
				color = color.lightened(minf(light * 0.16, 0.5)) if light > 0.0 else color.darkened(minf(-light * 0.16, 0.5))
			row.append_array([color.r8, color.g8, color.b8])
		rows[j] = row)
	var all := PackedByteArray()
	for row: PackedByteArray in rows:
		all.append_array(row)
	return Image.create_from_data(wide, wide, false, Image.FORMAT_RGB8, all)


func _draw() -> void:
	var whole := Rect2(Vector2.ZERO, size)
	draw_rect(whole, GRASS)
	if _picture:
		var late := _land.rng_seed != from_seed
		draw_texture_rect(_picture, whole, false, Color(0.6, 0.6, 0.6) if late else Color.WHITE)
		if not late:
			_word("valley.lake", Vector2(_land.lake.x, _land.lake.y))
			_word("valley.bog", Vector2(_land.lake.x, _land.lake.y + 62.0))
			_word("valley.hill", _land.hill)
			_word("valley.rocks", Vector2(_land.crags[0].x, _land.crags[0].y))
			_word("valley.river", Vector2(_land.side * 200.0, _land.river_z(_land.side * 200.0)))
			var fire := _on_map(Village.FIRE)
			draw_circle(fire, 17.0, Color(0.13, 0.08, 0.05, 0.75))
			draw_texture_rect(preload("res://assets/icons/warmth.png"), Rect2(fire - Vector2(16, 18), Vector2(32, 32)), false)
	else:
		draw_rect(whole, Color(0.0, 0.0, 0.0, 0.35))
	draw_rect(whole, Look.HONEY, false, 3.0)


func _on_map(p: Vector2) -> Vector2:
	return (p - CORNER) / SHOWN * size


func _word(key: String, p: Vector2) -> void:
	var text := tr(key)
	var at := _on_map(p) + Vector2(-Look.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x * 0.5, 6)
	draw_string_outline(Look.BOLD, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.98, 0.94, 0.82, 0.85))
	draw_string(Look.BOLD, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Look.INK)
