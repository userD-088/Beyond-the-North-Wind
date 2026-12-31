class_name Land extends RefCounted
## The valley as plain numbers: heights, river, forest and who can walk where.
## Everything follows from the seed; only felled trees, buildings, fences and ice change it.

const N := 120        # cells per side
const CELL := 2.0     # metres per cell
const HALF := N * CELL * 0.5
const WATER_Y := -0.2
const FENCE_COST := 30.0  # riders would rather take a 60 m detour than hack through one piece
enum Plant { NONE, SPRUCE, BIRCH, PINE, ROWAN }

var rng_seed: int
var trees := PackedByteArray()
var river := PackedByteArray()
var solid := PackedByteArray()
var fences: Dictionary[Vector2i, int] = {}   # cell -> blows it still takes
var holes: Dictionary[Vector2i, bool] = {}   # chopped ice
var frozen := false
var clearing := 0.0    # no forest this close to the middle, for the town of the stress test
var changes := 0       # counts up whenever a way may have changed
var riders := AStarGrid2D.new()
var walkers := AStarGrid2D.new()

var _hills := FastNoiseLite.new()
var _rough := FastNoiseLite.new()
var _bend: Vector3


func _init(from_seed: int) -> void:
	rng_seed = from_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = from_seed
	_bend = Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
	_hills.seed = from_seed
	_hills.frequency = 0.0065
	_rough.seed = from_seed + 1
	_rough.frequency = 0.045
	for grid: PackedByteArray in [trees, river, solid]:
		grid.resize(N * N)
	for i in N * N:
		var p := centre(Vector2i(i % N, i / N))
		river[i] = 1 if shore(p.x, p.y) < -0.8 else 0
		trees[i] = plant(p, rng)
	for grid: AStarGrid2D in [riders, walkers]:
		grid.region = Rect2i(0, 0, N, N)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		grid.update()
	for i in N * N:
		_weigh(Vector2i(i % N, i / N))


# --- shape of the land -------------------------------------------------------

func river_z(x: float) -> float:
	return -36.0 + 7.0 * sin(x * 0.021 + _bend.x) + 2.5 * sin(x * 0.052 + _bend.y)


func river_half(x: float) -> float:
	return 13.0 + 1.5 * sin(x * 0.034 + _bend.z)


## Metres from the bank, negative in the water.
func shore(x: float, z: float) -> float:
	var slope := (river_z(x + 1.0) - river_z(x - 1.0)) * 0.5
	return absf(z - river_z(x)) / sqrt(1.0 + slope * slope) - river_half(x)


func height(x: float, z: float) -> float:
	var d := shore(x, z)
	if d < 0.0:
		return -2.6 * smoothstep(0.0, -10.0, d)
	var out := Vector2(x, z - 8.0).length()
	var h := 1.5 * smoothstep(0.0, 9.0, d) + 0.7 * smoothstep(9.0, 45.0, d)
	h += (3.0 + 17.0 * (_hills.get_noise_2d(x, z) + 0.5)) * smoothstep(48.0, 200.0, out) * smoothstep(2.0, 45.0, d)
	return h + 0.3 * _rough.get_noise_2d(x, z) * smoothstep(3.0, 12.0, d)


func ground(p: Vector2) -> Vector3:
	return Vector3(p.x, maxf(height(p.x, p.y), WATER_Y), p.y)


## How thickly trees stand here, 0..1. Also used beyond the playable map.
func density(p: Vector2) -> float:
	var d := shore(p.x, p.y)
	if d < 2.0 or maxf(absf(p.x), absf(p.y)) < clearing:
		return 0.0
	var patch := _rough.get_noise_2d(p.x * 0.8 + 500.0, p.y * 0.8)
	if p.y > river_z(p.x):
		return smoothstep(3.0, 9.0, d + patch * 4.0) * smoothstep(0.95, 1.3, _edge(p, patch))
	return smoothstep(7.0, 15.0, d + patch * 9.0)


## Distance from the middle of the clearing, 1 at its rim.
func _edge(p: Vector2, patch: float) -> float:
	return Vector2(p.x / 52.0, (p.y - 6.0) / 36.0).length() + patch * 0.3


## Which tree grows here, if any.
func plant(p: Vector2, rng: RandomNumberGenerator, share := 0.42) -> int:
	var roll := rng.randf()
	var kind := rng.randf()
	var d := shore(p.x, p.y)
	if d < 2.0 or roll > maxf(density(p) * share, 0.006):
		return Plant.NONE
	if d < 14.0 or (p.y > river_z(p.x) and _edge(p, _rough.get_noise_2d(p.x * 0.8 + 500.0, p.y * 0.8)) < 1.15):
		return Plant.BIRCH if kind < 0.68 else (Plant.ROWAN if kind < 0.78 else Plant.SPRUCE)
	return Plant.SPRUCE if kind < 0.7 else (Plant.PINE if kind < 0.87 else Plant.BIRCH)


# --- cells -------------------------------------------------------------------

static func centre(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * CELL - Vector2(HALF, HALF)


static func cell(p: Vector2) -> Vector2i:
	return Vector2i(((p + Vector2(HALF, HALF)) / CELL).floor()).clamp(Vector2i.ZERO, Vector2i(N - 1, N - 1))


static func inside(c: Vector2i, margin := 0) -> bool:
	return c.x >= margin and c.y >= margin and c.x < N - margin and c.y < N - margin


func is_river(c: Vector2i) -> bool:
	return river[c.y * N + c.x] == 1


func tree(c: Vector2i) -> int:
	return trees[c.y * N + c.x]


## 0 in the open, 1 in thick forest.
func forest(c: Vector2i) -> float:
	var count := 0
	for y in range(maxi(c.y - 1, 0), mini(c.y + 2, N)):
		for x in range(maxi(c.x - 1, 0), mini(c.x + 2, N)):
			if trees[y * N + x] != Plant.NONE:
				count += 1
	return minf(count / 3.0, 1.0)


func trees_near(c: Vector2i, metres: float) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var r := int(metres / CELL)
	for y in range(maxi(c.y - r, 0), mini(c.y + r + 1, N)):
		for x in range(maxi(c.x - r, 0), mini(c.x + r + 1, N)):
			var t := Vector2i(x, y)
			if trees[y * N + x] != Plant.NONE and (t - c).length_squared() <= r * r:
				found.append(t)
	return found


# --- changes -----------------------------------------------------------------

func fell(c: Vector2i) -> void:
	trees[c.y * N + c.x] = Plant.NONE
	for y in range(maxi(c.y - 1, 0), mini(c.y + 2, N)):
		for x in range(maxi(c.x - 1, 0), mini(c.x + 2, N)):
			_weigh(Vector2i(x, y))


func set_solid(area: Rect2i, on: bool) -> void:
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			solid[y * N + x] = 1 if on else 0
			_weigh(Vector2i(x, y))


func set_fence(c: Vector2i, blows: int) -> void:
	if blows > 0:
		fences[c] = blows
	else:
		fences.erase(c)
	_weigh(c)


func set_hole(c: Vector2i) -> void:
	holes[c] = true
	_weigh(c)


func freeze(on: bool) -> void:
	frozen = on
	if not on:
		holes.clear()
	for i in N * N:
		if river[i] == 1:
			_weigh(Vector2i(i % N, i / N))


func _weigh(c: Vector2i) -> void:
	changes += 1
	var closed := solid[c.y * N + c.x] == 1 or holes.has(c)
	riders.set_point_solid(c, closed)      # riders only ever come over the ice, so their ways count on it
	walkers.set_point_solid(c, closed or is_river(c) and not frozen)
	var thick := forest(c)
	riders.set_point_weight_scale(c, FENCE_COST if fences.has(c) else 1.0 + 3.0 * thick)
	walkers.set_point_weight_scale(c, 3.0 if fences.has(c) else 1.0 + 0.4 * thick)


# --- ways --------------------------------------------------------------------

## Way points in metres from a to b, without a itself. Empty if there is no way at all.
func way(grid: AStarGrid2D, a: Vector2, b: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var from := open_cell(grid, cell(a))
	for c in grid.get_id_path(from, open_cell(grid, cell(b)), true):
		points.append(centre(c))
	if points.size() > 1:
		points.remove_at(0)
	return points


func cost(grid: AStarGrid2D, points: PackedVector2Array) -> float:
	var sum := 0.0
	for i in range(1, points.size()):
		sum += grid.get_point_weight_scale(cell(points[i])) * points[i].distance_to(points[i - 1])
	return sum


## The nearest cell that can be walked on, spiralling outwards from c.
func open_cell(grid: AStarGrid2D, c: Vector2i) -> Vector2i:
	for r in 12:
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var t := c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and inside(t) and not grid.is_point_solid(t):
					return t
	return c


## True if nothing but open ground lies between a and b.
func clear_line(grid: AStarGrid2D, a: Vector2, b: Vector2) -> bool:
	var steps := int(a.distance_to(b)) + 1
	for i in range(1, steps + 1):
		var c := cell(a.lerp(b, float(i) / steps))
		if grid.is_point_solid(c) or fences.has(c):
			return false
	return true


## The first standing fence between a and b, or (-1, -1).
func fence_between(a: Vector2, b: Vector2) -> Vector2i:
	var steps := int(a.distance_to(b) * 2.0) + 1
	for i in steps + 1:
		var c := cell(a.lerp(b, float(i) / steps))
		if fences.has(c):
			return c
	return Vector2i(-1, -1)
