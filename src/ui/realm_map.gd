class_name RealmMap extends Control
## The painted map of the realm with towns, tribes, places to settle, neighbours and everybody on the road.

signal picked(id: String)

const PAPER := preload("res://assets/realm.webp")
const ON_THE_ROAD := {"caravan": "cart", "route": "cart", "settlers": "family", "voyage": "birdship"}      # everybody else goes by sled

var realm: Realm
var chosen := ""
var _over := ""
var _icons := {}         # held here, or they would be gone before the picture is drawn


func _init(of: Realm) -> void:
	realm = of
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _process(_dt: float) -> void:
	queue_redraw()


## The picture keeps its shape and fills the frame; what sticks out is cut off.
func _sheet() -> Rect2:
	var s := PAPER.get_size()
	s *= maxf(size.x / s.x, size.y / s.y)
	return Rect2((size - s) * 0.5, s)


func _at(id: String) -> Vector2:
	var def: Dictionary = Data.plots[id] if Data.plots.has(id) else (Data.places[id] if Data.places.has(id) else Data.peoples[id])
	var r := _sheet()
	return (r.position + Vector2(def.map[0], def.map[1]) * r.size).clamp(Vector2(34, 34), size - Vector2(34, 56))      # nobody is cut off at the edge


## Everything that can be clicked. The tribes in the forests are only heard of once there is a prince.
func _spots() -> Array:
	var list := Data.plots.keys().filter(func(p: String) -> bool:
		return realm.town(p) != null or realm.age > 1 and realm.age >= (3 if Data.plots[p].has("tribe") else int(Data.plots[p].get("age", 2))))
	list.append_array(Data.places.keys().filter(func(p: String) -> bool: return int(Data.places[p].age) <= realm.age))
	list.append_array(realm.neighbours())
	return list


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		_over = ""
		var near := 34.0
		for id: String in _spots():
			var d: float = _at(id).distance_to(e.position)
			if d < near:
				near = d
				_over = id
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _over != "":
		picked.emit(_over)


func _draw() -> void:
	draw_texture_rect(PAPER, _sheet(), false)
	if realm.deeds.has("dragonyard"):
		_wall()
	for r in realm.routes:
		_route(r)
	for p in realm.parties:
		var a := _at(p.from)
		var b := _at(p.to)
		if p.kind != "route":
			draw_dashed_line(a, b, Color(0.45, 0.12, 0.08, 0.7), 2.5, 9.0)
		var on := a.lerp(b, 1.0 - maxf(p.left, 0.0) / p.whole)
		draw_circle(on, 17.0, Color(0.96, 0.90, 0.76, 0.95))
		_picture(ON_THE_ROAD.get(p.kind, "sled"), on, 28.0)
	for ours: bool in [false, true]:        # the names of our towns lie on top
		for id: String in _spots():
			if (realm.town(id) != null) == ours:
				_spot(id)


## A route of ours with what it carries, each way on its own side of the line.
func _route(r: Dictionary) -> void:
	var ends := [_at(r.ends[0]), _at(r.ends[1])]
	draw_line(ends[0], ends[1], Color(0.10, 0.24, 0.30, 0.9), 6.0, true)
	draw_line(ends[0], ends[1], Look.DIM if r.rest else Look.HONEY, 2.0, true)
	for i in 2:
		var on: Vector2 = (ends[1 - i] - ends[i]).normalized()
		var k := 0
		for good: String in r.goods[r.ends[i]].keys().slice(0, 4):
			_picture(good, ends[i] + on * (44.0 + 24.0 * k) + on.orthogonal() * 16.0, 24.0)
			k += 1


## The wall of the dragon, from the bend of one river to the next, between the last woods and the open steppe.
func _wall() -> void:
	var r := _sheet()
	var line := PackedVector2Array()
	for i in 41:
		var t := i / 40.0
		line.append(r.position + Vector2(lerpf(0.30, 0.86, t), 0.685 + 0.018 * sin(t * 9.0) - 0.05 * t) * r.size)
	draw_polyline(line, Color(0.20, 0.12, 0.06), 9.0, true)
	draw_polyline(line, Color(0.62, 0.44, 0.24), 5.0, true)
	for i in range(0, 41, 2):
		draw_line(line[i] + Vector2(0, 2), line[i] + Vector2(0, -9), Color(0.20, 0.12, 0.06), 2.5, true)


func _spot(id: String) -> void:
	var p := _at(id)
	var bright := id == chosen or id == _over
	if Data.peoples.has(id):
		var warm: float = realm.relations[id]
		draw_circle(p, 25.0, Color(0.30, 0.10, 0.08) if warm < 0.0 else Color(0.13, 0.28, 0.22))
		draw_arc(p, 25.0, 0, TAU, 32, Look.CREAM if bright else Look.HONEY, 2.5, true)
		_picture("horn", p, 32.0)
		_name(tr("people." + id), p + Vector2(0, 40), 18)
	elif Data.places.has(id):
		var given := realm.found.has(id)
		draw_circle(p, 21.0, Color(0.10, 0.24, 0.30))
		draw_arc(p, 21.0, 0, TAU, 32, Look.GREEN if given else (Look.CREAM if bright else Look.TURQUOISE), 2.5, true)
		_picture("idol", p, 28.0)
		_name(tr("place." + id), p + Vector2(0, 37), 16)
	elif realm.town(id):
		_picture("house", p - Vector2(0, 10), 58.0 if bright else 52.0)
		_name("%s  %d" % [tr(realm.known_as(id)), realm.town(id).families], p + Vector2(0, 28), 18)
	elif realm.abroad.tribes.has(id) and realm.age >= 3:      # free, bound by a treaty, or by force
		var bond: String = realm.abroad.tribes[id].bond
		draw_circle(p, 20.0, Color(0.30, 0.19, 0.10))
		draw_arc(p, 20.0, 0, TAU, 32, Look.CREAM if bright else {"": Look.HONEY, "treaty": Look.GREEN, "forced": Look.ALARM}[bond], 3.0, true)
		_picture(Abroad.folk(id).get("gable", "fence"), p, 28.0)
		_name(Pages.tribe_name(id), p + Vector2(0, 36), 16)
	else:
		draw_circle(p, 9.0, Color(0.96, 0.90, 0.76, 0.95))
		draw_arc(p, 9.0, 0, TAU, 24, Color(0.45, 0.12, 0.08), 3.5 if bright else 2.0, true)
		if bright:
			_name(tr("plot." + id), p + Vector2(0, 26), 16)


func _picture(icon: String, at: Vector2, size_of: float) -> void:
	if not _icons.has(icon):
		_icons[icon] = load("res://assets/icons/%s.png" % icon)
	draw_texture_rect(_icons[icon], Rect2(at - Vector2(size_of, size_of) * 0.5, Vector2(size_of, size_of)), false)


func _name(text: String, at: Vector2, size_of: int) -> void:
	var w := Look.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of).x
	at.x = clampf(at.x, w * 0.5 + 12.0, size.x - w * 0.5 - 12.0)
	draw_rect(Rect2(at - Vector2(w * 0.5 + 8, size_of), Vector2(w + 16, size_of + 9)), Color(0.08, 0.07, 0.09, 0.80))
	draw_string(Look.BOLD, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of, Look.CREAM)
