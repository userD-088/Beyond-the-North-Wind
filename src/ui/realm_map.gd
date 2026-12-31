class_name RealmMap extends Control
## The painted map of the realm with towns, places to settle, neighbours and everybody on the road.

signal picked(id: String)

const PAPER := preload("res://assets/realm.webp")

var realm: Realm
var chosen := ""
var _over := ""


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


## Everything that can be clicked.
func _spots() -> Array:
	var list := Data.plots.keys().filter(func(p: String) -> bool: return realm.age > 1 or realm.town(p) != null)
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
	for p in realm.parties:
		var a := _at(p.from)
		var b := _at(p.to)
		draw_dashed_line(a, b, Color(0.45, 0.12, 0.08, 0.7), 2.5, 9.0)
		var on := a.lerp(b, 1.0 - maxf(p.left, 0.0) / p.whole)
		draw_circle(on, 17.0, Color(0.96, 0.90, 0.76, 0.95))
		_picture("cart" if p.kind == "caravan" else ("family" if p.kind == "settlers" else "sled"), on, 28.0)
	for id: String in _spots():
		_spot(id)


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
	else:
		var town := realm.town(id)
		if town:
			_picture("house", p - Vector2(0, 10), 58.0 if bright else 52.0)
			_name("%s  %d" % [tr("town." + id), town.families], p + Vector2(0, 28), 18)
		else:
			draw_circle(p, 9.0, Color(0.96, 0.90, 0.76, 0.95))
			draw_arc(p, 9.0, 0, TAU, 24, Color(0.45, 0.12, 0.08), 3.5 if bright else 2.0, true)
			if bright:
				_name(tr("plot." + id), p + Vector2(0, 26), 16)


func _picture(icon: String, at: Vector2, size_of: float) -> void:
	draw_texture_rect(load("res://assets/icons/%s.png" % icon), Rect2(at - Vector2(size_of, size_of) * 0.5, Vector2(size_of, size_of)), false)


func _name(text: String, at: Vector2, size_of: int) -> void:
	var w := Look.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of).x
	at.x = clampf(at.x, w * 0.5 + 12.0, size.x - w * 0.5 - 12.0)
	draw_rect(Rect2(at - Vector2(w * 0.5 + 8, size_of), Vector2(w + 16, size_of + 9)), Color(0.08, 0.07, 0.09, 0.80))
	draw_string(Look.BOLD, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of, Look.CREAM)
