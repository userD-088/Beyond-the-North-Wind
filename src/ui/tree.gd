class_name InventionTree extends Control
## Everything a people can learn: the ages from left to right, a band for each craft, and lines from what is needed first.
## Dragging moves it, the wheel makes it larger or smaller.

signal picked(id: String)

const CARD := Vector2(206, 60)
const STEP := Vector2(246, 72)             # from card to card
const EDGE := Vector2(138, 46)             # names of the bands on the left, of the ages at the top; they stay where they are
const BETWEEN := Vector2(34, 18)           # more room where an age or a band ends
const KNOWN := Color(0.90, 0.73, 0.43)
const LINEN := Color(0.890, 0.835, 0.715)
const TEXT_FROM := 0.55                    # smaller than this only the pictures are left

static var _zoom := 0.9                    # both outlive the page, which is built anew after every click
static var _shift := Vector2.INF
static var _seek := ""                     # the one to be brought into the middle

var realm: Realm
var chosen := ""
var _at := {}                              # invention -> its corner, before zooming
var _state := {}                           # invention -> "known", "work", "open" or "shut"
var _bands := []                           # [branch, top, bottom]
var _ages := []                            # [age, left, right]
var _whole := Vector2.ZERO
var _over := ""
var _down := Vector2.INF                   # where the button went down
var _moved := false
var _icons := {}                           # held here, or they would be gone before the picture is drawn
var _boxes := {}


## Brings an invention into the middle the next time the tree is shown.
static func seek(id: String) -> void:
	_seek = id


func _init(of: Realm, which: String) -> void:
	realm = of
	chosen = which
	clip_contents = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	for look: Array in [["known", KNOWN, Color(0.55, 0.36, 0.12), 2], ["work", Look.SEA.lightened(0.16), Look.SEA, 3], ["open", Color(1.0, 0.985, 0.94), Look.RUST, 3], ["shut", LINEN.darkened(0.035), Color(Look.INK, 0.28), 1]]:
		var box := Look.flat(look[1], look[2], look[3], 8, Vector2.ZERO)
		if look[0] != "shut":
			box.shadow_color = Color(0.20, 0.10, 0.02, 0.28)
			box.shadow_size = 4
			box.shadow_offset = Vector2(1, 2)
		_boxes[look[0]] = box
	_plan()
	resized.connect(_settle)


# --- where everything stands --------------------------------------------------

func _plan() -> void:
	var ids := Data.inventions.keys().filter(func(id: String) -> bool: return int(Data.inventions[id].age) <= Realm.LAST_AGE or realm.known.has(id))
	var of := func(id: String) -> int: return mini(int(Data.inventions[id].age), Realm.LAST_AGE)
	var near := func(id: String) -> Array: return Data.inventions[id].get("after", []).filter(func(p: String) -> bool: return of.call(p) == of.call(id))       # what it needs from its own age
	# how many steps of its age lie before it, and how many behind
	var before := {}
	var behind := {}
	for id: String in ids:
		before[id] = 0
		behind[id] = 0
	for i in 8:
		for id: String in ids:
			for p: String in near.call(id):
				before[id] = maxi(before[id], before[p] + 1)
				behind[p] = maxi(behind[p], behind[id] + 1)
	var column := {}
	var wide := [0, 0, 0, 0]
	for id: String in ids:
		wide[of.call(id)] = maxi(wide[of.call(id)], before[id])
	var full := {}              # [branch, age, column] -> how many
	for depth in 8:
		for id: String in ids:
			if before[id] != depth:
				continue
			var age: int = of.call(id)
			var branch: String = Data.inventions[id].branch
			var first: int = near.call(id).reduce(func(most: int, p: String) -> int: return maxi(most, column[p] + 1), 0)
			var best := first
			for c in range(first, wide[age] - behind[id] + 1):
				if full.get([branch, age, c], 0) < full.get([branch, age, best], 0):
					best = c
			column[id] = best
			full[[branch, age, best]] = full.get([branch, age, best], 0) + 1
	var start := []
	var x := 0.0
	for age in wide.size():
		start.append(x)
		_ages.append([age, x - BETWEEN.x * 0.5, x + (wide[age] + 1) * STEP.x - (STEP.x - CARD.x) + BETWEEN.x * 0.5])
		x = _ages[-1][2] + BETWEEN.x * 0.5
	var y := 0.0
	for branch: String in Pages.BRANCHES:
		var taken := {}
		var lanes := 0
		var mine := ids.filter(func(id: String) -> bool: return Data.inventions[id].branch == branch)
		mine.sort_custom(func(a: String, b: String) -> bool: return start[of.call(a)] + column[a] < start[of.call(b)] + column[b])
		for id: String in mine:
			var at: float = start[of.call(id)] + column[id] * STEP.x
			# beside what it grows out of, if there is still room
			var from: Array = Data.inventions[id].get("after", []).filter(func(p: String) -> bool: return Data.inventions[p].branch == branch and _at.has(p))
			var lane: int = roundi((_at[from[0]].y - y) / STEP.y) if not from.is_empty() else 0
			var free := range(lanes).filter(func(l: int) -> bool: return not taken.has([at, l]))
			lane = free.reduce(func(best: int, l: int) -> int: return l if absi(l - lane) < absi(best - lane) else best) if not free.is_empty() else lanes
			taken[[at, lane]] = true
			lanes = maxi(lanes, lane + 1)
			_at[id] = Vector2(at, y + lane * STEP.y)
		_bands.append([branch, y - BETWEEN.y * 0.5, y + lanes * STEP.y - (STEP.y - CARD.y) + BETWEEN.y * 0.5])
		y = _bands[-1][2] + BETWEEN.y * 0.5
	_whole = Vector2(x, y)
	for id: String in ids:
		var why := realm.why_not_learn(id)
		_state[id] = "known" if why == "learn.known" else ("work" if realm.master_on(id) >= 0 else ("open" if why == "" else "shut"))


## Where to look when the page opens: at what was asked for, else at the first thing that could be learned.
func _settle() -> void:
	if size.x < EDGE.x + 50.0:
		return
	if _shift == Vector2.INF and _seek == "":
		var first := _at.keys().filter(func(id: String) -> bool: return _state[id] in ["open", "work"])
		_seek = chosen if _at.has(chosen) else (first[0] if not first.is_empty() else "clearing")
		_shift = Vector2.ZERO
	if _at.has(_seek):
		_shift = (size - EDGE) * 0.5 - (_at[_seek] + CARD * 0.5) * _zoom
	_seek = ""
	_keep_inside()
	queue_redraw()


func _keep_inside() -> void:
	var room := size - EDGE
	_zoom = clampf(_zoom, minf((room.x - 40.0) / _whole.x, 0.9), 1.3)       # out until all ages are side by side
	var least := room - _whole * _zoom - Vector2(20, 14)
	_shift = _shift.clamp(least.min(Vector2(20, 14)), Vector2(20, 14)) if least.x < 20.0 else Vector2((least.x + 20.0) * 0.5, clampf(_shift.y, minf(least.y, 14.0), 14.0))


func _place(id: String) -> Rect2:
	return Rect2(EDGE + _shift + _at[id] * _zoom, CARD * _zoom)


## The middle of a card on the screen, for a hand that wants to click it.
func spot(id: String) -> Vector2:
	return get_global_transform() * _place(id).get_center()


# --- the hand -----------------------------------------------------------------

func _under(at: Vector2) -> String:
	if at.x > EDGE.x and at.y > EDGE.y:
		for id: String in _at:
			if _place(id).has_point(at):
				return id
	return ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if _down != Vector2.INF and (_moved or _down.distance_to(e.position) > 6.0):
			_moved = true
			_shift += e.relative
			_keep_inside()
			queue_redraw()
			return
		var over := _under(e.position)
		if over != _over:
			_over = over
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if over != "" else Control.CURSOR_DRAG
			queue_redraw()
	elif e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
				if e.pressed:
					_down = e.position
					_moved = false
				else:
					_down = Vector2.INF
					if not _moved and e.button_index == MOUSE_BUTTON_LEFT and _under(e.position) != "":
						picked.emit(_under(e.position))
			MOUSE_BUTTON_WHEEL_UP when e.pressed: zoom(1.12, e.position)
			MOUSE_BUTTON_WHEEL_DOWN when e.pressed: zoom(1.0 / 1.12, e.position)
		accept_event()


## What is under the mouse stays there.
func zoom(by: float, at: Vector2) -> void:
	var fixed := (at - EDGE - _shift) / _zoom
	_zoom *= by
	_keep_inside()
	_shift = at - EDGE - fixed * _zoom
	_keep_inside()
	queue_redraw()


func _get_tooltip(at: Vector2) -> String:
	var id := _under(at)
	return Hud._wrap("%s. %s" % [tr("inv." + id), tr("inv.%s.d" % id)]) if id != "" else ""


# --- the picture --------------------------------------------------------------

func _draw() -> void:
	if _shift == Vector2.INF or size.x < EDGE.x or size.y < EDGE.y:
		return
	var view := Rect2(EDGE, size - EDGE)
	for a: Array in _ages:
		var left: float = maxf(EDGE.x + _shift.x + a[1] * _zoom, EDGE.x)
		var right: float = minf(EDGE.x + _shift.x + a[2] * _zoom, size.x)
		if right > left:
			draw_rect(Rect2(left, EDGE.y, right - left, size.y), Color(0.80, 0.62, 0.30, 0.13 if a[0] % 2 else 0.05) if a[0] <= realm.age else Color(0.20, 0.26, 0.42, 0.12 if a[0] % 2 else 0.17))
	for b: Array in _bands:
		var y: float = EDGE.y + _shift.y + b[2] * _zoom
		draw_line(Vector2(EDGE.x, y), Vector2(size.x, y), Color(Look.INK, 0.10), 1.0)
	var way := _way_to(_over if _over != "" else chosen)
	for strong in [false, true]:
		for id: String in _at:
			for p: String in Data.inventions[id].get("after", []):
				if _at.has(p) and (way.has(id) and way.has(p)) == strong:
					_line(p, id, strong)
	for id: String in _at:
		if view.intersects(_place(id)):
			_card(id)
	_names()


## All that has to be known before this one.
func _way_to(id: String) -> Dictionary:
	var way := {}
	var next := [id] if _at.has(id) else []
	while not next.is_empty():
		var one: String = next.pop_back()
		if not way.has(one):
			way[one] = true
			next.append_array(Data.inventions[one].get("after", []))
	return way


func _line(from: String, to: String, strong: bool) -> void:
	var a := _place(from)
	var b := _place(to)
	var p := Vector2(a.end.x, a.get_center().y)
	var q := Vector2(b.position.x, b.get_center().y)
	var bend := maxf(absf(q.x - p.x) * 0.45, 16.0 * _zoom)
	var line := PackedVector2Array()
	var parts := 12 + int(p.distance_to(q) / 30.0)
	for i in parts + 1:
		line.append(p.bezier_interpolate(p + Vector2(bend, 0), q - Vector2(bend, 0), q, i / float(parts)))
	var done: bool = _state[from] == "known"
	var color := Look.SEA if strong else (Color(0.60, 0.40, 0.14, 0.85) if done and _state[to] == "known" else (Color(Look.RUST, 0.60) if done else Color(Look.INK, 0.22)))
	if not strong and Data.inventions[from].branch != Data.inventions[to].branch:       # from one craft into another: only hinted at, until asked for
		color.a *= 0.35
	draw_polyline(line, color, (4.0 if strong else (2.6 if done else 1.6)) * maxf(_zoom, 0.5), true)


func _card(id: String) -> void:
	var r := _place(id)
	var state: String = _state[id]
	var later := int(Data.inventions[id].age) > realm.age and state == "shut"
	draw_style_box(_boxes[state], r)
	if id == chosen or id == _over:
		draw_style_box(Look.flat(Color(1, 1, 1, 0.0 if id == chosen else 0.16), Look.INK if id == chosen else Color(Look.INK, 0.5), 3 if id == chosen else 2, 8, Vector2.ZERO), r.grow(2.0))
	var small := _zoom < TEXT_FROM
	var side := (CARD.y + 14.0 if small else CARD.y - 10.0) * _zoom       # alone it may stand over the edge
	var pale := Color(0.10, 0.09, 0.12, 0.42) if later else Color(1, 1, 1, 0.62 if state == "shut" else 1.0)
	_picture(Data.inventions[id].icon, Rect2(Vector2(r.get_center().x - side * 0.5 if small else r.position.x + 5.0 * _zoom, r.get_center().y - side * 0.5), Vector2(side, side)), pale)
	if not small:
		var ink := Look.CREAM if state == "work" else (Look.INK if state != "shut" else Color(Look.INK, 0.62))
		var left := r.position.x + side + 11.0 * _zoom
		var room := r.end.x - left - 6.0 * _zoom
		var text := tr("inv." + id)
		var height := maxi(int(17.0 * _zoom), 8)
		while Array(text.split(" ")).any(func(word: String) -> bool: return Look.TEXT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x > room) and height > 8:
			height -= 1
		var tall := Look.TEXT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, room, height, 2).y
		draw_multiline_string(Look.TEXT, Vector2(left, r.get_center().y - tall * 0.5 + Look.TEXT.get_ascent(height)), text, HORIZONTAL_ALIGNMENT_LEFT, room, height, 2, ink)
	# what has been done of it, and who would have to teach it
	var part: float = realm.studied.get(id, 0.0) / maxf(float(Data.inventions[id].minutes), 1.0)
	if state != "known" and part > 0.0:
		var bar := Rect2(r.position.x + 4.0 * _zoom, r.end.y - 9.0 * _zoom, r.size.x - 8.0 * _zoom, 5.0 * _zoom)
		draw_rect(bar, Color(0.10, 0.06, 0.03, 0.45))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * minf(part, 1.0), bar.size.y)), Look.HONEY)
	if state != "known" and (Data.inventions[id].has("from") or Data.inventions[id].has("place")):
		var at := Vector2(r.end.x - 8.0 * _zoom, r.position.y + 6.0 * _zoom)
		var open: bool = realm.friendly(Data.inventions[id].from) if Data.inventions[id].has("from") else realm.found.has(Data.inventions[id].place)
		draw_circle(at, 13.0 * _zoom, Look.LEAF if open else Look.FADED, true, -1.0, true)
		_picture("horn" if Data.inventions[id].has("from") else "idol", Rect2(at - Vector2(10, 10) * _zoom, Vector2(20, 20) * _zoom), Color.WHITE)


func _picture(icon: String, r: Rect2, tint: Color) -> void:
	if not _icons.has(icon):
		_icons[icon] = load("res://assets/icons/%s.png" % icon)
	draw_texture_rect(_icons[icon], r, false, tint)


## Ages and crafts keep to the edge while the tree moves underneath.
func _names() -> void:
	draw_rect(Rect2(0, 0, EDGE.x, size.y), LINEN)
	draw_rect(Rect2(0, 0, size.x, EDGE.y), LINEN)
	for b: Array in _bands:
		var top: float = maxf(EDGE.y + _shift.y + b[1] * _zoom, EDGE.y)
		var bottom: float = minf(EDGE.y + _shift.y + b[2] * _zoom, size.y)
		if bottom - top < 16.0:
			continue
		draw_line(Vector2(0, bottom), Vector2(EDGE.x, bottom), Color(Look.INK, 0.18), 1.0)
		var tall := Look.BOLD.get_multiline_string_size(tr("branch." + b[0]), HORIZONTAL_ALIGNMENT_RIGHT, EDGE.x - 14.0, 17).y
		draw_multiline_string(Look.BOLD, Vector2(4, clampf((top + bottom - tall) * 0.5, top, maxf(bottom - tall, top)) + Look.BOLD.get_ascent(17)), tr("branch." + b[0]), HORIZONTAL_ALIGNMENT_RIGHT, EDGE.x - 14.0, 17, 2, Look.RUST)
	for a: Array in _ages:
		var left: float = maxf(EDGE.x + _shift.x + a[1] * _zoom, EDGE.x)
		var right: float = minf(EDGE.x + _shift.x + a[2] * _zoom, size.x)
		if right - left < 30.0:
			continue
		var reached: bool = a[0] <= realm.age
		draw_rect(Rect2(left + 2.0, 4.0, right - left - 4.0, EDGE.y - 8.0), Color(0.46, 0.11, 0.08) if reached else Color(0.36, 0.36, 0.42))
		draw_rect(Rect2(left + 4.0, 6.0, right - left - 8.0, EDGE.y - 12.0), Look.HONEY if reached else Color(0.62, 0.62, 0.68), false, 1.0)
		var name := tr("age.%d" % a[0])
		var height := 22
		while height > 12 and Look.TITLE.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x > right - left - 14.0:
			height -= 1
		var w := Look.TITLE.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
		if w < right - left - 8.0:
			draw_string(Look.TITLE, Vector2((left + right - w) * 0.5, EDGE.y * 0.5 + height * 0.36), name, HORIZONTAL_ALIGNMENT_LEFT, -1, height, Look.CREAM if reached else Color(0.88, 0.88, 0.92))
	draw_rect(Rect2(0, 0, EDGE.x, EDGE.y), LINEN)
