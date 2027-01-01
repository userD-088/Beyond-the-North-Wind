class_name Ages extends VBoxContainer
## The five ages side by side, and below them the river that leads from one to the next, with our boat as far as it has come.

const WHEN := {1: 600, 2: 750, 3: 900, 4: 988, 5: 1230}

var realm: Realm


func _init(of: Realm) -> void:
	realm = of
	add_theme_constant_override("separation", 2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	for age: int in WHEN:
		row.add_child(_card(age))
	add_child(row)
	add_child(River.new(realm))


func _card(age: int) -> Control:
	var state := tr("ages.later")
	if age == realm.age:
		state = Game.say("ages.here", {"n": realm.age_year + 1})
	elif age < realm.age:
		state = Game.say("ages.been", {"n": realm.ages[age] + 1}) if realm.ages.has(age) else tr("ages.been.plain")
	elif age <= Realm.LAST_AGE:
		state = tr("ages.ahead")
	var words := Look.column([
		Look.row([Look.title(tr("age.%d" % age), 24), _wide(Control.new()), Look.label(Game.say("ages.from" if age == 4 else "ages.when", {"n": WHEN[age]}), 16, Look.FADED)]),
		Look.label(state, 17, Look.RUST if age == realm.age else (Look.LEAF if age < realm.age else Look.FADED), age <= realm.age),
		_wide(Look.note(tr("age.%d.new" % age), 0, 16))], 1)
	var inside := MarginContainer.new()
	for side in ["left", "right"]:
		inside.add_theme_constant_override("margin_" + side, 12)
	inside.add_theme_constant_override("margin_bottom", 8)
	inside.add_child(words)
	var card := Look.panel(Look.column([Picture.new(age, realm.age), inside], 4))
	card.add_theme_stylebox_override("panel", Look.flat(Color(1.0, 0.985, 0.94, 0.9 if age <= realm.age else 0.4), Look.HONEY.darkened(0.1) if age == realm.age else Color(0.42, 0.26, 0.13, 1.0 if age < realm.age else 0.45), 4 if age == realm.age else 2, 8, Vector2(4, 4) if age == realm.age else Vector2(2, 2)))
	card.tooltip_text = Hud._wrap(tr("age.%d.d" % age))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.0
	card.custom_minimum_size.x = 100
	return card


func _wide(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


class Picture extends Control:
	var age: int
	var now: int
	var _shown: Texture2D
	var _shapes: Array[Texture2D] = []

	func _init(which: int, ours: int) -> void:
		age = which
		now = ours
		custom_minimum_size = Vector2(0, 142)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		if age <= Realm.LAST_AGE:
			_shown = load("res://assets/ages/%d.webp" % age)
		else:       # not built yet: only shapes against the evening sky
			for name: String in [["highfort", "greathall", "suntower"], ["horse", "horse", "horse"]][age - 4]:
				_shapes.append(load("res://assets/icons/%s.png" % name))

	func _draw() -> void:
		if _shown:      # fills the frame and is cut off, never pressed
			var full := _shown.get_size()
			var part := size * minf(full.x / size.x, full.y / size.y)
			draw_texture_rect_region(_shown, Rect2(Vector2.ZERO, size), Rect2((full - part) * 0.5, part), Color.WHITE if age <= now else Color(0.42, 0.46, 0.62))
		else:
			var sky := [Color(0.13, 0.16, 0.30), Color(0.62, 0.42, 0.34)] if age == 4 else [Color(0.16, 0.08, 0.10), Color(0.60, 0.22, 0.13)]
			draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [sky[0], sky[0], sky[1], sky[1]])
			for i in _shapes.size():
				var tall: float = size.y * ([0.86, 0.62, 0.74][i] if age == 4 else [0.62, 0.50, 0.56][i])
				var at: float = size.x * ([0.48, 0.20, 0.80][i])
				draw_texture_rect(_shapes[i], Rect2(at - tall * 0.5, size.y - tall + 4.0, tall, tall), false, Color(0.07, 0.06, 0.11))
			draw_rect(Rect2(0, size.y - 6.0, size.x, 6.0), Color(0.07, 0.06, 0.11))
		draw_circle(Vector2(24, 24), 18.0, Color(0.16, 0.08, 0.04), true, -1.0, true)
		draw_circle(Vector2(24, 24), 15.5, Look.OXBLOOD if age <= now else Color(0.34, 0.34, 0.42), true, -1.0, true)
		draw_string(Look.TITLE, Vector2(4, 32), str(age), HORIZONTAL_ALIGNMENT_CENTER, 40, 23, Look.CREAM)


## From the left to the right, with a stone in the water for every age. The boat shows how much of the way to the next one is done.
class River extends Control:
	var realm: Realm
	var _boat: Texture2D = preload("res://assets/icons/birdship.png")

	func _init(of: Realm) -> void:
		realm = of
		custom_minimum_size = Vector2(0, 54)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## How much of what the next age takes is done, from 0 to 1.
	func share() -> float:
		var list := realm.steps().map(func(s: Array) -> float: return clampf(float(s[1]) / maxf(float(s[2]), 1.0), 0.0, 1.0)) if realm.age < Realm.LAST_AGE else realm.goals().map(func(g: Array) -> float: return 1.0 if g[1] else 0.0)
		return list.reduce(func(sum: float, x: float) -> float: return sum + x, 0.0) / maxf(list.size(), 1.0)

	func _draw() -> void:
		var step := (size.x + 14.0) / Ages.WHEN.size()
		var stone := func(age: float) -> Vector2: return Vector2((age - 0.5) * step - 7.0, 33.0 + 3.0 * sin(age * 9.0))
		var here := realm.age + share() * 0.84
		var line := func(from: float, to: float) -> PackedVector2Array:
			var way := PackedVector2Array()
			for i in 81:
				way.append(stone.call(lerpf(from, to, i / 80.0)))
			return way
		draw_polyline(line.call(0.55, 5.45), Color(0.30, 0.45, 0.55, 0.28), 15.0, true)
		draw_polyline(line.call(0.55, here), Color(0.20, 0.47, 0.62), 15.0, true)
		draw_polyline(line.call(0.55, here), Color(0.52, 0.74, 0.82, 0.8), 2.0, true)
		for age: int in Ages.WHEN:
			var at: Vector2 = stone.call(age)
			draw_circle(at, 11.0, Color(0.16, 0.08, 0.04), true, -1.0, true)
			draw_circle(at, 8.5, Look.HONEY if age <= realm.age else Color(0.62, 0.62, 0.66), true, -1.0, true)
		draw_texture_rect(_boat, Rect2(stone.call(here) + Vector2(-23, -32), Vector2(46, 46)), false)
