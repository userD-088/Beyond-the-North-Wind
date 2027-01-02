class_name Charts extends RefCounted
## Pictures of numbers on the linen pages. Whoever points at one reads the exact numbers beside it.

# told apart by everybody, the colour-blind too, on linen
const PLUS := Color(0.122, 0.435, 0.624)
const MINUS := Color(0.659, 0.271, 0.180)
const YOUNG := Color(0.247, 0.490, 0.196)
const HAIR := Color(0.17, 0.11, 0.08, 0.20)
const SMALL := 16


class Plot extends Control:
	const LEFT := 46.0
	const BELOW := 24.0
	var _hover := -1

	func _init(tall: float) -> void:
		custom_minimum_size = Vector2(300, tall)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_exited.connect(_point.bind(-1))

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			_point(_index(e.position))

	func _point(i: int) -> void:
		if i != _hover:
			_hover = i
			queue_redraw()

	## What lies under the pointer, or -1.
	func _index(_at: Vector2) -> int:
		return -1

	func _area() -> Rect2:
		return Rect2(LEFT, 8, size.x - LEFT - 6, size.y - BELOW - 8)

	## x is the left end, the middle or the right end of the text.
	func _text(at: Vector2, text: String, align := HORIZONTAL_ALIGNMENT_LEFT, color := Look.FADED, font: Font = Look.TEXT) -> void:
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x
		draw_string(font, at - Vector2(wide * (0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else (1.0 if align == HORIZONTAL_ALIGNMENT_RIGHT else 0.0)), 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, color)

	## Clean numbers for three or four lines.
	static func _step(most: float) -> float:
		var ten := pow(10.0, floorf(log(maxf(most, 1.0)) / log(10.0)))
		for s: float in [0.2, 0.5, 1.0, 2.0, 5.0]:
			if most / (ten * s) <= 4.2:
				return maxf(ten * s, 1.0)
		return ten * 5.0

	## The lines across, from -under to over, with the zero line on top of them.
	func _lines(area: Rect2, over: float, under := 0.0) -> void:
		var step := _step(maxf(over, under))
		var scale := area.size.y / (over + under)
		for i in range(-int(under / step), int(over / step) + 1):
			var y := area.position.y + (over - i * step) * scale
			draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), HAIR if i != 0 else Color(HAIR, 0.55), 1.0)
			_text(Vector2(area.position.x - 7, y + 5), str(absi(int(i * step))), HORIZONTAL_ALIGNMENT_RIGHT)

	## A little board beside the pointer: a headline and lines of [colour, number, what].
	func _tell(x: float, title: String, lines: Array) -> void:
		var wide := Look.BOLD.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x
		for l: Array in lines:
			wide = maxf(wide, 22.0 + Look.BOLD.get_string_size(l[1] + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x + Look.TEXT.get_string_size(l[2], HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x)
		var box := Rect2(x + 14, 6, wide + 24, 28 + lines.size() * 21)
		if box.end.x > size.x:
			box.position.x = maxf(x - 14 - box.size.x, 0.0)
		draw_style_box(Look.flat(Color(Look.SLATE, 0.96), Look.HONEY, 1, 6), box)
		draw_string(Look.BOLD, box.position + Vector2(12, 21), title, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, Look.HONEY)
		for i in lines.size():
			var at := box.position + Vector2(12, 42 + i * 21)
			draw_line(at - Vector2(0, 5), at + Vector2(13, -5), Color(lines[i][0]).lightened(0.35), 3.0)
			draw_string(Look.BOLD, at + Vector2(22, 0), lines[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, Look.CREAM)
			draw_string(Look.TEXT, at + Vector2(22 + Look.BOLD.get_string_size(lines[i][1] + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x, 0), lines[i][2], HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, Color(Look.CREAM, 0.8))


## How many there were at every moment, one layer of colour on the other.
class Layers extends Plot:
	var names: Array[String] = []
	var colors: Array[Color] = []
	var points := PackedInt32Array()     # of every moment one number for each layer
	var first := 0                       # the moment of the first point, counted from the first spring
	var per_year := 8

	func _init(tall: float, of: PackedInt32Array, since: int, what: Array[String], with: Array[Color]) -> void:
		super(tall)
		points = of
		first = since
		names = what
		colors = with

	func _count() -> int:
		return points.size() / names.size()

	func _x(i: int) -> float:
		return _area().position.x + _area().size.x * i / maxf(_count() - 1, 1.0)

	func _index(at: Vector2) -> int:
		return clampi(roundi((at.x - _area().position.x) / _area().size.x * (_count() - 1)), 0, _count() - 1) if _count() > 1 else -1

	func _draw() -> void:
		var area := _area()
		var n := names.size()
		var most := 1
		for i in _count():
			var sum := 0
			for k in n:
				sum += points[i * n + k]
			most = maxi(most, sum)
		var top := most * 1.08
		_lines(area, top)
		var years := ceili(_count() / float(per_year))
		var every := ceili(years / 12.0)
		for i in _count():
			var at := first + i
			if at % per_year == 0 and at / per_year % every == 0:
				draw_line(Vector2(_x(i), area.end.y), Vector2(_x(i), area.end.y + 5), Color(HAIR, 0.55), 1.0)
				if _x(i) < area.end.x - 50.0:
					_text(Vector2(_x(i) + 5, area.end.y + 18), Game.say("chart.year", {"n": at / per_year + 1}))
		if _count() > 1:
			var under := PackedVector2Array()
			for i in _count():
				under.append(Vector2(_x(i), area.end.y))
			for k in n:
				var over := PackedVector2Array()
				for i in _count():
					over.append(under[i] - Vector2(0, points[i * n + k] / top * area.size.y))
				for i in _count() - 1:
					if over[i].y < under[i].y or over[i + 1].y < under[i + 1].y:
						# a strip of two triangles: a polygon of no height somewhere would not be drawn at all
						draw_primitive([over[i], over[i + 1], under[i + 1]], [colors[k], colors[k], colors[k]], [])
						draw_primitive([over[i], under[i + 1], under[i]], [colors[k], colors[k], colors[k]], [])
				draw_polyline(over, Color(0.906, 0.855, 0.737), 2.0, true)
				under = over
		if _hover >= 0 and _hover < _count():
			draw_line(Vector2(_x(_hover), area.position.y), Vector2(_x(_hover), area.end.y), Look.INK, 1.0)
			var lines := []
			var all := 0
			for k in range(n - 1, -1, -1):
				lines.append([colors[k], str(points[_hover * n + k]), names[k]])
				all += points[_hover * n + k]
			var at := first + _hover
			_tell(_x(_hover), Game.say("chart.when", {"n": at / per_year + 1, "season": Game.tr("season.%d" % Village.season_at(at * People.BEAT)), "all": all}), lines)


## For every year, or whatever the columns stand for, what came and what went.
class UpDown extends Plot:
	var columns := []            # [name below or "", headline, up, down]
	var up := ""
	var down := ""

	func _init(tall: float, of: Array, came: String, went: String) -> void:
		super(tall)
		columns = of
		up = came
		down = went

	func _index(at: Vector2) -> int:
		var i := floori((at.x - _area().position.x) / _area().size.x * columns.size())
		return i if i >= 0 and i < columns.size() else -1

	func _draw() -> void:
		var area := _area()
		var over := 1.0
		var under := 1.0
		for c: Array in columns:
			over = maxf(over, c[2])
			under = maxf(under, c[3])
		over *= 1.1
		under *= 1.1
		_lines(area, over, under)
		var slot := area.size.x / maxi(columns.size(), 1)
		var zero := area.position.y + area.size.y * over / (over + under)
		var thick := minf(slot * 0.62, 24.0)
		var every := ceili(columns.filter(func(c: Array) -> bool: return c[0] != "").size() * 46.0 / area.size.x)
		var named := 0
		for i in columns.size():
			var x := area.position.x + slot * (i + 0.5)
			if i == _hover:
				draw_rect(Rect2(x - slot * 0.5, area.position.y, slot, area.size.y), Color(1, 1, 1, 0.16))
			_bar(x, zero - 1, -columns[i][2] / (over + under) * area.size.y, thick, PLUS)
			_bar(x, zero + 1, columns[i][3] / (over + under) * area.size.y, thick, MINUS)
			if columns[i][0] != "":
				if named % every == 0:
					_text(Vector2(x, size.y - 6), columns[i][0], HORIZONTAL_ALIGNMENT_CENTER)
				named += 1
		if _hover >= 0:
			var c: Array = columns[_hover]
			_tell(area.position.x + slot * (_hover + 0.5), c[1], [[PLUS, Game.number(c[2]), up], [MINUS, Game.number(c[3]), down]])

	## From the zero line on, with round corners at its end only.
	func _bar(x: float, from: float, tall: float, thick: float, color: Color) -> void:
		if absf(tall) < 0.5:
			return
		var box := Look.flat(color, Color.TRANSPARENT, 0, 0, Vector2.ZERO)
		var round := mini(4, int(absf(tall)))
		if tall < 0.0:
			box.corner_radius_top_left = round
			box.corner_radius_top_right = round
		else:
			box.corner_radius_bottom_left = round
			box.corner_radius_bottom_right = round
		draw_style_box(box, Rect2(x - thick * 0.5, minf(from, from + tall), thick, absf(tall)))


## The people by age: men to the left, women to the right, the youngest at the bottom.
class Pyramid extends Plot:
	const YEARS := 5
	const MIDDLE := 52.0
	var men := PackedInt32Array()
	var women := PackedInt32Array()

	func _init(tall: float, of: Array) -> void:
		super(tall)
		men = of[0]
		women = of[1]

	func _area() -> Rect2:
		return Rect2(8, 4, size.x - 16, size.y - BELOW - 4)

	func _index(at: Vector2) -> int:
		var i := int((_area().end.y - at.y) / _area().size.y * men.size())
		return i if at.y < _area().end.y and i < men.size() else -1

	func _draw() -> void:
		var area := _area()
		var most := 1.0
		for i in men.size():
			most = maxf(most, maxf(men[i], women[i]))
		var half := (area.size.x - MIDDLE) * 0.5
		var left := area.position.x + half
		var right := left + MIDDLE
		var step := _step(most * 1.5)
		for i in range(0, int(most / step) + 1):
			for side: Array in [[left, -1.0], [right, 1.0]]:
				var x: float = side[0] + side[1] * i * step / most * half
				draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), HAIR if i else Color(HAIR, 0.55), 1.0)
				_text(Vector2(x, area.end.y + 18), str(int(i * step)), HORIZONTAL_ALIGNMENT_CENTER)
		var slot := area.size.y / men.size()
		for i in men.size():
			var y := area.end.y - slot * (i + 1) + 1
			if i == _hover:
				draw_rect(Rect2(area.position.x, y - 1, area.size.x, slot), Color(1, 1, 1, 0.16))
			_lie(left, y, -half * men[i] / most, slot - 2, PLUS)
			_lie(right, y, half * women[i] / most, slot - 2, MINUS)
			if i % 2 == 0:
				_text(Vector2(left + MIDDLE * 0.5, y + slot * 0.5 + 5), str(i * YEARS), HORIZONTAL_ALIGNMENT_CENTER)
		if _hover >= 0:
			var to := "+" if _hover == men.size() - 1 else "–%d" % (_hover * YEARS + YEARS - 1)
			_tell(left + MIDDLE * 0.5 if _hover < men.size() / 2 else area.end.x, Game.say("chart.ages", {"ages": str(_hover * YEARS) + to}), [[PLUS, str(men[_hover]), Game.tr("people.men")], [MINUS, str(women[_hover]), Game.tr("people.women")]])

	func _lie(from: float, y: float, wide: float, tall: float, color: Color) -> void:
		if absf(wide) < 0.5:
			return
		var box := Look.flat(color, Color.TRANSPARENT, 0, 0, Vector2.ZERO)
		var round := mini(3, int(absf(wide)))
		if wide < 0.0:
			box.corner_radius_top_left = round
			box.corner_radius_bottom_left = round
		else:
			box.corner_radius_top_right = round
			box.corner_radius_bottom_right = round
		draw_style_box(box, Rect2(minf(from, from + wide), y, absf(wide), tall))


## What is made above what is used. Whichever is more fills the whole width.
class Pair extends Control:
	var made := 0
	var used := 0

	func _init(more: int, less: int) -> void:
		made = more
		used = less
		custom_minimum_size = Vector2(60, 18)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var most := maxf(maxi(made, used), 1.0)
		for k in 2:
			var y := k * 10.0
			draw_rect(Rect2(0, y, size.x, 8), Color(HAIR, 0.10))
			var wide: float = size.x * [made, used][k] / most
			if wide >= 1.0:
				draw_rect(Rect2(0, y, wide, 8), [PLUS, MINUS][k])


## What the colours stand for.
static func legend(of: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	for name: String in of:
		var mark := ColorRect.new()
		mark.color = of[name]
		mark.custom_minimum_size = Vector2(14, 14)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(mark)
		var l := Look.label(name + "   ", 17, Look.INK)
		row.add_child(l)
	return row
