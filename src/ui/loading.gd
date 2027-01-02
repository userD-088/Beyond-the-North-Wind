class_name Loading extends CanvasLayer
## Stands in front of everything while the next scene is made: a picture of the land, how far it is, and something worth knowing.

const PICTURES := ["winter", "summer", "fort", "crown", "autumn", "battle", "wings"]
const HINTS := 32

static var _last := -1          # never the same picture twice in a row

var share := 0.0                # how much is done, 0 to 1
var _shown := 0.0               # the boat glides after it
var _frame := Control.new()
var _picture := TextureRect.new()
var _river := Control.new()
var _word := Look.label("", 19, Look.DIM)
var _boat: Texture2D = preload("res://assets/icons/birdship.png")


func _init(title := "") -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last = (_last + 1 + randi() % (PICTURES.size() - 1)) % PICTURES.size()
	_picture.texture = load("res://assets/loading/%s.webp" % PICTURES[_last])
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var shade := TextureRect.new()
	shade.texture = GradientTexture2D.new()
	shade.texture.fill_from = Vector2(0, 0.35)
	shade.texture.fill_to = Vector2(0, 1)
	shade.texture.gradient = Gradient.new()
	shade.texture.gradient.colors = [Color(0.03, 0.04, 0.08, 0.0), Color(0.03, 0.04, 0.08, 0.94)]
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	_frame.mouse_filter = Control.MOUSE_FILTER_STOP       # clicks go no further
	_frame.theme = Look.theme()
	add_child(_frame)
	for c: Control in [_frame, _picture, shade]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.add_child(_picture)
	_frame.add_child(shade)
	var name := Look.title(tr(title if title != "" else "title"), 46)
	var hint := Look.note(tr("hint.%d" % (randi() % HINTS + 1)), 1240, 21, Look.CREAM)
	for l: Label in [name, hint, _word]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_river.custom_minimum_size = Vector2(900, 66)
	_river.draw.connect(_draw_river)
	var box := Look.column([name, _word, _river, hint], 10)
	_frame.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 54)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _process(dt: float) -> void:
	_shown = lerpf(_shown, share, 1.0 - exp(-minf(dt, 0.1) * 7.0))
	_picture.pivot_offset = _picture.size * 0.5
	_picture.scale += Vector2.ONE * minf(dt, 0.1) * 0.006
	_river.queue_redraw()


func _draw_river() -> void:
	var at := func(x: float) -> Vector2: return Vector2(_river.size.x * 0.5 - 430.0 + x * 860.0, 46.0 + 3.0 * sin(x * 21.0))
	for part: Array in [[1.0, Color(0.55, 0.66, 0.78, 0.30)], [_shown, Color(0.27, 0.57, 0.72)]]:
		var line := PackedVector2Array()
		for i in 61:
			line.append(at.call(part[0] * i / 60.0))
		if part[0] > 0.01:
			_river.draw_polyline(line, part[1], 13.0, true)
	_river.draw_texture_rect(_boat, Rect2(at.call(_shown) + Vector2(-34, -50), Vector2(68, 68)), false)


## So much is done, and this comes next. Goes on once that has been drawn.
func step(done: float, next: String) -> void:
	share = maxf(share, done)
	_word.text = tr("loading." + next)
	await get_tree().process_frame


## Lets the new scene draw a few pictures unseen, as the first ones take longest, and then clears the view.
func lift() -> void:
	share = 1.0
	for i in 4:
		await get_tree().process_frame
	_shown = 1.0
	var fade := create_tween()
	fade.tween_property(_frame, "modulate:a", 0.0, 0.35)
	await fade.finished
	queue_free()
