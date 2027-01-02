class_name Soot extends Button
## A picture so black with soot that nobody knows what it shows. Every candle before it brings a piece of it back.

const SIZE := Vector2(100, 116)
const PAINT := Color(0.72, 0.56, 0.30)

var lit := 0


func _init(candles: int) -> void:
	lit = candles
	custom_minimum_size = SIZE + Vector2(0, 26)
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	flat = true
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.36, 0.25, 0.11))
	draw_rect(Rect2(Vector2(3, 3), SIZE - Vector2(6, 6)), Color(0.16, 0.11, 0.06))
	draw_rect(Rect2(Vector2(8, 8), SIZE - Vector2(16, 16)), Color(0.075, 0.055, 0.045))
	var shape := func(color: Color, points: Array) -> void: draw_colored_polygon(PackedVector2Array(points), color)
	if lit > 0:       # hills
		shape.call(PAINT * Color(0.52, 0.60, 0.72), [Vector2(8, 62), Vector2(24, 34), Vector2(33, 47), Vector2(50, 26), Vector2(66, 48), Vector2(76, 38), Vector2(92, 60), Vector2(92, 70), Vector2(8, 70)])
	if lit > 1:       # a river
		shape.call(PAINT * Color(0.45, 0.72, 0.85), [Vector2(46, 70), Vector2(54, 70), Vector2(62, 84), Vector2(50, 96), Vector2(56, 108), Vector2(34, 108), Vector2(36, 94), Vector2(50, 82)])
	if lit > 2:       # towers on its bank
		for t: Vector3 in [Vector3(13, 50, 9), Vector3(25, 58, 8), Vector3(36, 54, 7)]:
			shape.call(PAINT * Color(0.85, 0.78, 0.70), [Vector2(t.x, 84), Vector2(t.x + 1, t.y), Vector2(t.x + t.z - 1, t.y), Vector2(t.x + t.z, 84)])
			draw_rect(Rect2(t.x + t.z * 0.5 - 1, t.y + 8, 2, 4), Color(0.1, 0.07, 0.05))
	if lit > 3:       # something of wicker on two wheels
		shape.call(PAINT, [Vector2(60, 88), Vector2(64, 97), Vector2(84, 97), Vector2(88, 88)])
		for x: float in [67.0, 81.0]:
			draw_arc(Vector2(x, 99), 4.5, 0.0, TAU, 20, PAINT, 1.6, true)
	for i in lit:
		var at := Vector2(50 + (i - (lit - 1) * 0.5) * 17.0, SIZE.y + 25)
		draw_rect(Rect2(at - Vector2(2.5, 14), Vector2(5, 14)), Color(0.93, 0.86, 0.68))
		draw_circle(at - Vector2(0, 20), 9.0, Color(1.0, 0.62, 0.22, 0.20), true, -1.0, true)
		shape.call(Color(1.0, 0.76, 0.34), [at - Vector2(2.6, 18), at - Vector2(0, 26), at - Vector2(-2.6, 18), at - Vector2(0, 14.5)])
