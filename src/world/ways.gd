class_name Ways extends Node
## The ways people tread. Nobody plans them: neighbours walk to each other, and wherever that would be a long way round a new
## trail comes into being. Roads that were laid count from the beginning, so the trails lead up to them.
## Worked out a little per frame, because a large town takes a good many of them.

signal changed
signal _breath

const FAR := 64.0          # metres: nobody treads a trail of their own to somebody who lives further away
const ROUND := 1.75        # how much longer than straight across a way may be before somebody takes the short cut
const NEIGHBOURS := 4
const SLICE := 2000        # microseconds per frame
const WIDE := Land.N * 2   # one pixel per metre

var village: Village
var net := AStar2D.new()                          # the cells of all ways, y * N + x
var at_once := false                              # for pictures and tests: not spread over frames

var _busy := false
var _stale := false
var _since := 0
var _paths: AStarGrid2D    # the town and what lies around it; where a way already is, walking is easier
var _next: AStar2D
var _worn := PackedByteArray()


func _init(of: Village) -> void:
	village = of


func _process(_dt: float) -> void:
	_breath.emit()


## The town has changed. Until the new ways are found people use the old ones.
func renew() -> void:
	_stale = true
	if _busy:
		return
	_busy = true
	while _stale:
		_stale = false
		await _lay()
	_busy = false


func _lay() -> void:
	_since = Time.get_ticks_usec()
	_next = AStar2D.new()
	_worn.resize(WIDE * WIDE)
	_worn.fill(0)
	var land := village.land
	var stops: Array[Vector2i] = [land.open_cell(land.walkers, Land.cell(Village.FIRE + Vector2(0, 3)))]
	for s in village.sites:
		stops.append(land.open_cell(land.walkers, Village.doorstep(s)))
	await _survey(stops)
	for s in village.sites:
		_dab(village.door(s), 2.2, 0.9)
		await _rest()
	var roads := land.roads.duplicate()
	for c: Vector2i in roads:
		_step_on(c, Land.centre(c), 0.6 if roads[c] == 2 else 0.75)
		_dab(Land.centre(c), 1.9, 1.0)
	for c: Vector2i in roads:
		for d in links(roads, c):
			_next.connect_points(_key(c), _key(c + d))
			_dab(Land.centre(c) + Vector2(d), 1.9, 1.0)
		await _rest()
	# who might want to go where, the nearest ones first
	var pairs := []
	for i in stops.size():
		var near := []
		for j in stops.size():
			var d := Vector2(stops[i] - stops[j]).length() * Land.CELL
			if i != j and d < FAR:
				near.append([d, stops[i], stops[j]])
		near.sort_custom(_nearer)
		pairs.append_array(near.slice(0, NEIGHBOURS))
		await _rest()
		var road := _nearest(roads, stops[i])
		if road.x >= 0:
			pairs.append([Vector2(stops[i] - road).length() * Land.CELL * 0.7, stops[i], road])      # nobody likes to walk through the grass
		await _rest()
	pairs.sort_custom(_nearer)
	for p: Array in pairs:
		if _long_way_round(p[1], p[2]):
			_tread(p[1], p[2])
		await _rest()
	# whoever still lives on an island of their own goes to the fire
	for i in range(1, stops.size()):
		if not _next.has_point(_key(stops[i])) or not _next.has_point(_key(stops[0])) or _next.get_id_path(_key(stops[i]), _key(stops[0])).is_empty():
			_tread(stops[i], stops[0])
		await _rest()
	net = _next
	changed.emit()


## Takes a breath for the rest of the frame if it has been long.
func _rest() -> void:
	if not at_once and Time.get_ticks_usec() - _since > SLICE:
		await _breath
		_since = Time.get_ticks_usec()


static func _nearer(a: Array, b: Array) -> bool:
	return a[0] < b[0]


static func _key(c: Vector2i) -> int:
	return c.y * Land.N + c.x


## In which directions the road goes on from this cell, each pair of cells counted once. Corners are cut only where there is no other link.
static func links(roads: Dictionary, c: Vector2i, all := false) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]:
		for to: Vector2i in [d, -d] if all else [d]:
			if roads.has(c + to) and (to.x * to.y == 0 or not roads.has(c + Vector2i(to.x, 0)) and not roads.has(c + Vector2i(0, to.y))):
				list.append(to)
	return list


## What lies in the way between all these places.
func _survey(stops: Array[Vector2i]) -> void:
	var land := village.land
	var room := Rect2i(stops[0], Vector2i.ONE)
	for c in stops:
		room = room.expand(c)
	for c in land.roads:
		room = room.expand(c)
	room = room.grow(12).intersection(Rect2i(0, 0, Land.N, Land.N))
	_paths = AStarGrid2D.new()
	_paths.region = room
	_paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_paths.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_paths.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_paths.update()
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			var i := y * Land.N + x
			if land.solid[i] + land.steep[i] + land.river[i] > 0 or land.trees[i] >= Land.Plant.HAZEL:
				_paths.set_point_solid(Vector2i(x, y))
			elif land.brook[i] == 1:
				_paths.set_point_weight_scale(Vector2i(x, y), 3.0)
		await _rest()
	for s in village.sites:      # nobody walks through the rye
		if s.has("crop"):
			_paths.fill_weight_scale_region(Village.area(s), 4.0)
	for c in land.fences:
		if room.has_point(c) and not land.gates.has(c):
			_paths.set_point_weight_scale(c, Land.CLIMB)
	for c in stops:
		_paths.set_point_solid(c, false)      # whoever lives among the trees still gets out


static func _nearest(roads: Dictionary, c: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var least := 20 * 20
	for r: Vector2i in roads:
		var d := (r - c).length_squared()
		if d < least:
			least = d
			best = r
	return best


func _step_on(c: Vector2i, at: Vector2, weight: float) -> void:
	if not _next.has_point(_key(c)):
		_next.add_point(_key(c), at, weight)
		if _paths.region.has_point(c):
			_paths.set_point_solid(c, false)
			_paths.set_point_weight_scale(c, 0.55 * weight)


func _long_way_round(a: Vector2i, b: Vector2i) -> bool:
	if not _next.has_point(_key(a)) or not _next.has_point(_key(b)):
		return true
	var along := _next.get_point_path(_key(a), _key(b))
	return along.is_empty() or _length(along) > Land.centre(a).distance_to(Land.centre(b)) * ROUND + 6.0


static func _length(points: PackedVector2Array) -> float:
	var sum := 0.0
	for i in range(1, points.size()):
		sum += points[i].distance_to(points[i - 1])
	return sum


## A new trail from a to b, on what is already trodden as far as that helps.
func _tread(a: Vector2i, b: Vector2i) -> void:
	var cells := _paths.get_id_path(a, b)
	if cells.size() < 2:
		return
	var points := PackedVector2Array()
	for c in cells:
		points.append(_next.get_point_position(_key(c)) if _next.has_point(_key(c)) else Land.centre(c))
	for k in 2:      # feet cut the corners
		for i in range(1, cells.size() - 1):
			if not _next.has_point(_key(cells[i])):
				points[i] = (points[i - 1] + points[i] * 2.0 + points[i + 1]) * 0.25
	for i in cells.size():
		_step_on(cells[i], points[i], 1.0)
		if i > 0 and not _next.are_points_connected(_key(cells[i - 1]), _key(cells[i])):
			_next.connect_points(_key(cells[i - 1]), _key(cells[i]))
			_dab((points[i - 1] + points[i]) * 0.5, 1.3, 0.75)
			_dab(points[i], 1.3, 0.75)


## Trodden ground round a point.
func _dab(p: Vector2, radius: float, strength: float) -> void:
	var m := p - Land.CORNER
	for y in range(maxi(int(m.y - radius), 0), mini(int(m.y + radius) + 2, WIDE)):
		for x in range(maxi(int(m.x - radius), 0), mini(int(m.x + radius) + 2, WIDE)):
			var k := int(minf((1.0 - Vector2(x + 0.5, y + 0.5).distance_to(m) / radius) * 1.6, 1.0) * strength * 255.0)
			if k > _worn[y * WIDE + x]:
				_worn[y * WIDE + x] = k


## How somebody walks from a to b: along the ways if they lead there, straight across if it is near or they would be a long way round.
func way(a: Vector2, b: Vector2) -> PackedVector2Array:
	var land := village.land
	var far := a.distance_to(b)
	if far > 12.0 and net.get_point_count() > 1:
		var i := net.get_closest_point(a)
		var j := net.get_closest_point(b)
		var on := net.get_point_position(i)
		var off := net.get_point_position(j)
		if i != j and on.distance_to(a) + off.distance_to(b) < far * 0.5:
			var along := net.get_point_path(i, j)
			if not along.is_empty() and _length(along) + on.distance_to(a) + off.distance_to(b) < far * 1.9 + 8.0:
				return _across(a, on) + along + _across(off, b)
	return land.way(land.walkers, a, b)


func _across(a: Vector2, b: Vector2) -> PackedVector2Array:
	return PackedVector2Array() if a.distance_to(b) < 2.5 else village.land.way(village.land.walkers, a, b)


## The ground as it is trodden now, for the picture.
func worn() -> PackedByteArray:
	return _worn
