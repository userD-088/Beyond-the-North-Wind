class_name Land extends RefCounted
## The valley as plain numbers: heights, river, lake, forest and who can walk where.
## Everything follows from the seed; only felled trees, levelled ground, buildings, fences and ice change it.

const N := 512        # cells per side
const CELL := 2.0     # metres per cell
const SIDE := N * CELL
const HALF := SIDE * 0.5
const CORNER := Vector2(-HALF, -204.0)   # north-west corner; the village fire burns near (0, 0), most of the land lies south of it
const ONCE := Rect2i(128, 32, 256, 256)  # what a valley was before version 0.3.2: these cells of today's map
const WATER_Y := -0.2
const FENCE_COST := 30.0  # riders would rather take a 60 m detour than hack through one piece
const CLIMB := 12.0       # and our own people would rather walk round to a gate, if there is one, than climb over the stakes
## What sets one kind of place apart: woods = how thick, roll = how hilly, oak and pine = how much of the woods is theirs,
## boggy and stony = how far bog and rocks reach, coast = open sea instead of a northern bank.
## looks is only for the eyes: how much of the land is steppe, heath, white chalk and red clay.
const GROUNDS := {
	"river": {}, "salt": {"boggy": 1.3, "looks": [0.0, 0.0, 0.25, 0.0]},
	"oak": {"oak": 0.5, "roll": 1.2}, "pine": {"pine": 0.45, "roll": 0.8, "looks": [0.0, 0.6, 0.0, 0.0]}, "bog": {"boggy": 2.2, "roll": 0.5, "woods": 0.8, "looks": [0.0, 0.5, 0.0, 0.0]},
	"clay": {"roll": 0.7, "woods": 0.8, "looks": [0.15, 0.0, 0.0, 1.0]}, "brooks": {"pine": 0.15, "roll": 1.5, "stony": 1.3}, "chalk": {"stony": 1.7, "roll": 1.5, "woods": 0.6, "looks": [0.45, 0.0, 1.0, 0.0]},
	"north": {"pine": 0.2, "woods": 0.55, "roll": 1.1, "looks": [0.0, 1.0, 0.0, 0.0]}, "hills": {"roll": 2.0, "stony": 1.5, "oak": 0.25, "looks": [0.2, 0.0, 0.0, 0.2]},
	"steppe": {"woods": 0.10, "roll": 0.7, "oak": 0.3, "looks": [1.0, 0.0, 0.0, 0.0]}, "coast": {"coast": 1.0, "pine": 0.3, "roll": 0.7, "looks": [0.2, 0.3, 0.0, 0.0]},
}
enum Plant { NONE, SPRUCE, BIRCH, PINE, ROWAN, OAK, WILLOW, HAZEL, JUNIPER }      # the last two only where nobody has gone for ages

var rng_seed: int
var ground_kind := "river"
var trees := PackedByteArray()
var river := PackedByteArray()                # river and lake: deep water
var brook := PackedByteArray()                # shallow water: people wade through, nobody builds on it
var solid := PackedByteArray()
var steep := PackedByteArray()
var heights := PackedFloat32Array()          # at the corners of the cells, N + 1 per row
var banks := PackedFloat32Array()            # metres from the nearest water, at the same corners
var cuts: Array[Array] = []                  # levelled ground: [area, height]
var fences: Dictionary[Vector2i, int] = {}   # cell -> blows it still takes
var ramparts: Dictionary[Vector2i, int] = {}   # those of them that one can stand on: 0 a bank of earth, 1 earth behind timber, 2 stone
var gates: Dictionary[Vector2i, bool] = {}   # those that open for the people of the town
var roads: Dictionary[Vector2i, int] = {}    # ways somebody laid: 1 trodden earth, 2 split logs
var holes: Dictionary[Vector2i, bool] = {}   # chopped ice
var traps: Dictionary[Vector2i, int] = {}    # caltrops: how many hooves they still find
var frozen := false
var by_ice := true     # the next foes will come over the frozen river, so their ways count on it already now
var clearing := 0.0    # no forest this close to the middle, for the town of the stress test
var changes := 0       # counts up whenever a way may have changed
var riders: AStarGrid2D:        # ways of the foes and of our own people, laid out when somebody first asks for one
	get:
		if _riders == null:
			_riders = _lay_out(true)
		return _riders
var walkers: AStarGrid2D:
	get:
		if _walkers == null:
			_walkers = _lay_out(false)
		return _walkers
var narrow := false    # a valley from before version 0.3.2 keeps its small river, its one lake and the hills round the old map
var side := 1.0        # the fort hill lies on this side (1 east, -1 west), lake and bog on the other
var hill: Vector2      # middle of the fort hill
var lake: Vector2      # the one near the town
var lakes := PackedVector3Array()        # all of them: middle and radius
var crags := PackedVector3Array()        # the rocks: middle and size

static var _made := {}                   # [seed, ground, narrow] -> what follows from it, for the next time the same valley is asked for
var _riders: AStarGrid2D
var _walkers: AStarGrid2D
var _deep := PackedInt32Array()          # all cells of river and lakes
var _course := PackedVector3Array()      # the river at every column of corners: its middle, its slant, half its width
var _hills := FastNoiseLite.new()
var _rough := FastNoiseLite.new()
var _bend: Vector3
var _first := PackedByteArray()  # the woods as they once were
var _rim := Vector3(HALF - 20.0, CORNER.y + SIDE - 20.0, CORNER.y + 20.0)      # from here on it goes up into the hills: east and west, south, north
var _stream := Vector3(-51.0, 28.0, 34.0)      # the river: its middle, half its width, and how far it swings once it has left the town
var _roll := 1.0
var _woods := 1.0
var _oak := 0.0
var _pine := 0.0
var _boggy := 1.0
var _stony := 1.0
var _coast := false


func _init(from_seed: int, kind := "river", from_before := false) -> void:
	rng_seed = from_seed
	ground_kind = kind
	narrow = from_before
	if narrow:
		_rim = Vector3(236.0, 352.0, -120.0)
		_stream = Vector3(-36.0, 13.0, 0.0)
	var special: Dictionary = GROUNDS[kind]
	_roll = special.get("roll", 1.0)
	_woods = special.get("woods", 1.0)
	_oak = special.get("oak", 0.0)
	_pine = special.get("pine", 0.0)
	_boggy = special.get("boggy", 1.0)
	_stony = special.get("stony", 1.0)
	_coast = special.has("coast")
	var rng := RandomNumberGenerator.new()
	rng.seed = from_seed
	_bend = Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
	side = 1.0 if rng.randf() < 0.5 else -1.0
	hill = Vector2(side * rng.randf_range(104.0, 118.0), rng.randf_range(38.0, 50.0))
	lake = Vector2(-side * rng.randf_range(128.0, 142.0), rng.randf_range(92.0, 116.0))
	lakes.append(Vector3(lake.x, lake.y, 34.0))
	crags.append(Vector3(side * rng.randf_range(20.0, 60.0), rng.randf_range(232.0, 262.0), 1.0))
	_hills.seed = from_seed
	_hills.frequency = 0.0065
	_rough.seed = from_seed + 1
	_rough.frequency = 0.045
	if not narrow:        # further out there is more of everything
		var far := RandomNumberGenerator.new()
		far.seed = from_seed + 5
		lakes.append(Vector3(side * far.randf_range(300.0, 350.0), far.randf_range(280.0, 360.0), 62.0))
		crags.append(Vector3(-side * far.randf_range(250.0, 340.0), far.randf_range(430.0, 540.0), 1.7))
	solid.resize(N * N)
	var mark := [from_seed, kind, narrow]
	if not _made.has(mark):
		if _made.size() > 15:
			_made.clear()
		_make(rng)
		_made[mark] = [heights, banks, river, brook, steep, trees, _deep]
	banks = _made[mark][1]           # nobody changes these
	river = _made[mark][2]
	brook = _made[mark][3]
	steep = _made[mark][4]
	_deep = _made[mark][6]
	heights = (_made[mark][0] as PackedFloat32Array).duplicate()
	trees = (_made[mark][5] as PackedByteArray).duplicate()
	_first = _made[mark][5]


func _make(rng: RandomNumberGenerator) -> void:
	for i in N + 1:
		var x := i * CELL + CORNER.x
		var slope := (river_z(x + 1.0) - river_z(x - 1.0)) * 0.5
		_course.append(Vector3(river_z(x), sqrt(1.0 + slope * slope), river_half(x)))
	var rows := []
	rows.resize(N + 1)
	spread(N + 1, func(j: int) -> void: rows[j] = _survey(j))
	for row: Array in rows:
		banks.append_array(row[0])
		heights.append_array(row[1])
	spread(N, func(j: int) -> void: rows[j] = _cover(j))
	for j in N:
		river.append_array(rows[j][0])
		brook.append_array(rows[j][1])
		steep.append_array(rows[j][2])
		trees.append_array(rows[j][3])
	if narrow:            # the woods of the old map, tree by tree as they were
		for i in ONCE.get_area():
			var c := ONCE.position + Vector2i(i % ONCE.size.x, i / ONCE.size.x)
			if steep[c.y * N + c.x] == 0:
				trees[c.y * N + c.x] = plant(centre(c), rng)
	for i in N * N:
		if river[i] == 1:
			_deep.append(i)


## Runs job(row) for many rows on all cores.
static func spread(rows: int, job: Callable) -> void:
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(job, rows, -1, true))


## Metres from the water and height along one line of corners.
func _survey(j: int) -> Array:
	var d := PackedFloat32Array()
	var h := PackedFloat32Array()
	d.resize(N + 1)
	h.resize(N + 1)
	var z := j * CELL + CORNER.y
	for i in N + 1:
		var x := i * CELL + CORNER.x
		var at := _course[i]
		var w := Vector3((z - at.x if _coast else absf(z - at.x)) / at.y - at.z, _lake(x, z), _brook(x, z))
		d[i] = minf(w.x, minf(w.y, w.z))
		h[i] = shape(x, z, w)
	return [d, h]


## River, brook, slopes too steep to walk and trees along one line of cells.
func _cover(j: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, j])
	var row := [PackedByteArray(), PackedByteArray(), PackedByteArray(), PackedByteArray()]
	for line: PackedByteArray in row:
		line.resize(N)
	for i in N:
		var k := j * (N + 1) + i
		var p := centre(Vector2i(i, j))
		var d := (banks[k] + banks[k + 1] + banks[k + N + 1] + banks[k + N + 2]) * 0.25
		if d < 3.0:
			d = shore(p.x, p.y)
		if d < 0.4:
			row[0][i] = 1 if minf(_river(p.x, p.y), _lake(p.x, p.y)) < -0.8 else 0
			row[1][i] = 1 if row[0][i] == 0 and _brook(p.x, p.y) < 0.4 else 0
		elif maxf(maxf(heights[k], heights[k + 1]), maxf(heights[k + N + 1], heights[k + N + 2])) - minf(minf(heights[k], heights[k + 1]), minf(heights[k + N + 1], heights[k + N + 2])) > 2.3:
			row[2][i] = 1
		else:
			row[3][i] = plant(p, rng, 0.42, d)
	return row


# --- shape of the land -------------------------------------------------------

func river_z(x: float) -> float:
	var z := _stream.x + 7.0 * sin(x * 0.021 + _bend.x) + 2.5 * sin(x * 0.052 + _bend.y)
	return z if absf(x) < 90.0 else z + _stream.z * sin(x * 0.0067 + _bend.z) * smoothstep(90.0, 340.0, absf(x))


func river_half(x: float) -> float:
	return _stream.y + 1.5 * sin(x * 0.034 + _bend.z)


## Nobody swims: a place in the river or beyond it becomes one on the bank where somebody stands, unless there is ice.
func this_side(from: Vector2, to: Vector2) -> Vector2:
	if frozen:
		return to
	var edge := river_half(to.x) * 1.15 + 3.0
	return Vector2(to.x, maxf(to.y, river_z(to.x) + edge) if from.y > river_z(from.x) else minf(to.y, river_z(to.x) - edge))


## Metres from the bank of the river, negative in the water.
func _river(x: float, z: float) -> float:
	var slope := (river_z(x + 1.0) - river_z(x - 1.0)) * 0.5
	if _coast:
		return (z - river_z(x)) / sqrt(1.0 + slope * slope) - river_half(x)
	return absf(z - river_z(x)) / sqrt(1.0 + slope * slope) - river_half(x)


func _lake(x: float, z: float) -> float:
	var least := INF
	for l in lakes:
		var o := Vector2(x - l.x, z - l.y)
		var far := o.length() - l.z
		if far < 140.0:       # further away nobody asks for every bay
			var a := o.angle()
			far -= (6.0 * sin(a * 2.0 + _bend.x) + 4.0 * sin(a * 3.0 + _bend.y) + 2.0 * sin(a * 7.0 + _bend.z)) * l.z / 34.0
		least = minf(least, far)
	return least


## The brooks that drain the lakes into the river, flowing north.
func brook_x(z: float, l := lakes[0]) -> float:
	return l.x + 9.0 * sin(z * 0.045 + _bend.y) * smoothstep(l.y, l.y - 30.0, z)


func _brook(x: float, z: float) -> float:
	var least := 99.0
	for l in lakes:
		if absf(x - l.x) < 110.0 and z <= l.y and z >= river_z(x):
			least = minf(least, absf(x - brook_x(z, l)) * 0.94 - 1.7 - 0.6 * sin(z * 0.11))
	return least


## Metres from the nearest bank, negative in the water.
func shore(x: float, z: float) -> float:
	return minf(_river(x, z), minf(_lake(x, z), _brook(x, z)))


## How boggy the ground is, 0..1: round the lake, most of all where it seeps away to the south.
func wet(x: float, z: float, d := _lake(x, z)) -> float:
	var hollow := 0.0
	if ground_kind == "bog":        # there it seeps out of the ground everywhere but where the town may stand
		hollow = smoothstep(0.02, 0.22, _hills.get_noise_2d(x * 2.1 + 100.0, z * 2.1)) * smoothstep(38.0, 62.0, Vector2(x, z - 8.0).length()) * smoothstep(2.0, 12.0, shore(x, z))
	if d > 60.0 * _boggy or d < 0.0:
		return hollow
	var near := lakes[0] if lakes.size() < 2 or Vector2(x - lakes[0].x, z - lakes[0].y).length() - lakes[0].z < Vector2(x - lakes[1].x, z - lakes[1].y).length() - lakes[1].z else lakes[1]
	var south := clampf((z - near.y) / 40.0 + 0.35, 0.0, 1.0)
	return maxf(hollow, clampf(smoothstep((12.0 + 40.0 * south) * _boggy, 4.0, d + 14.0 * _rough.get_noise_2d(x * 0.6 - 200.0, z * 0.6)) * 1.2, 0.0, 1.0))


func is_brook(p: Vector2) -> bool:
	return _brook(p.x, p.y) < 1.5


## 1 on the flat top of the fort hill, 0 at its foot.
func _dome(x: float, z: float) -> float:
	var o := Vector2(x, z) - hill
	if o.length_squared() > 6400.0:
		return 0.0
	var r := o.length() * (1.0 + 0.10 * sin(o.angle() * 3.0 + _bend.x) + 0.05 * sin(o.angle() * 5.0 + _bend.z))
	return smoothstep(64.0, 31.0, r)


## The rocks in the south, broken steps of stone: 0..1.
func stony(x: float, z: float) -> float:
	var most := 0.0
	for c in crags:
		var wide := 44.0 * _stony * c.z
		var r := (Vector2(x - c.x, z - c.y) * Vector2(0.62, 1.0)).length()
		if r < wide + 11.0:
			most = maxf(most, smoothstep(wide, 8.0, r + 11.0 * _rough.get_noise_2d(x * 0.55, z * 0.55 + 90.0)))
	return most


## The land as it was before anybody built on it. water = metres from river, lakes and brooks.
func shape(x: float, z: float, water := Vector3(_river(x, z), _lake(x, z), _brook(x, z))) -> float:
	var d := minf(water.x, minf(water.y, water.z))
	if d < 0.0:
		return -2.6 * smoothstep(0.0, -10.0, d) if water.z > 0.5 else -0.75 * smoothstep(0.0, -1.6, d)
	var out := Vector2(x, z - 8.0).length()
	var gentle := minf(water.x, water.y)
	var h := 1.5 * smoothstep(0.0, 9.0, d) + 0.7 * smoothstep(9.0, 45.0, gentle)
	h = minf(h, 0.55 + 0.02 * d) if d < 30.0 and wet(x, z, water.y) > 0.4 else h
	var roll := _hills.get_noise_2d(x, z)
	h += 9.0 * _roll * maxf(roll + 0.18, 0.0) * smoothstep(58.0, 130.0, out) * smoothstep(4.0, 50.0, gentle) * (1.0 if narrow else 1.0 + 0.8 * smoothstep(220.0, 420.0, out))
	var beyond := maxf(maxf(absf(x) - _rim.x, z - _rim.y), -INF if _coast else _rim.z - z)
	if beyond > 0.0:      # wooded hills all round, blue in the distance
		h += (26.0 + 62.0 * (_hills.get_noise_2d(x * 0.45 + 700.0, z * 0.45) + 0.35)) * smoothstep(0.0, 420.0, beyond) * smoothstep(6.0, 90.0, water.x)
	var dome := _dome(x, z)
	h += 12.0 * dome * (1.0 - 0.35 * smoothstep(0.0, 1.0, h / 9.0)) * smoothstep(1.0, 12.0, d)
	var rock := stony(x, z)
	if rock > 0.0:
		var steps := rock * 5.0 + 0.6 * _rough.get_noise_2d(x * 1.4, z * 1.4)
		h += 4.6 * (floorf(steps) + smoothstep(0.35, 0.75, steps - floorf(steps)))
	return h + 0.3 * _rough.get_noise_2d(x, z) * smoothstep(3.0, 12.0, d) * (1.0 - dome * 0.7)


## Height of the ground as it is now.
func height(x: float, z: float) -> float:
	var u := (x - CORNER.x) / CELL
	var v := (z - CORNER.y) / CELL
	if u < 0.0 or v < 0.0 or u >= N or v >= N:
		return shape(x, z)
	var i := int(v) * (N + 1) + int(u)
	u -= int(u)
	return lerpf(lerpf(heights[i], heights[i + 1], u), lerpf(heights[i + N + 1], heights[i + N + 2], u), v - int(v))


func ground(p: Vector2) -> Vector3:
	return Vector3(p.x, maxf(height(p.x, p.y), WATER_Y), p.y)


## Metres between the lowest and the highest corner of some cells.
func rise(a: Rect2i) -> float:
	var low := INF
	var high := -INF
	for y in range(a.position.y, a.end.y + 1):
		for x in range(a.position.x, a.end.x + 1):
			var h := heights[y * (N + 1) + x]
			low = minf(low, h)
			high = maxf(high, h)
	return high - low


## Cuts and fills the ground under a building until it is flat.
func level(a: Rect2i, to := INF) -> void:
	if to == INF:
		to = 0.0
		for y in range(a.position.y, a.end.y + 1):
			for x in range(a.position.x, a.end.x + 1):
				to += heights[y * (N + 1) + x] / ((a.size.x + 1) * (a.size.y + 1))
	cuts.append([a, to])
	for y in range(a.position.y, a.end.y + 1):
		for x in range(a.position.x, a.end.x + 1):
			heights[y * (N + 1) + x] = to


## How thickly trees stand here, 0..1. Also used beyond the playable map.
func density(p: Vector2, d := shore(p.x, p.y)) -> float:
	if d < 2.0 or maxf(absf(p.x), absf(p.y - 20.0)) < clearing:
		return 0.0
	var patch := _rough.get_noise_2d(p.x * 0.8 + 500.0, p.y * 0.8)
	var thick := smoothstep(7.0, 15.0, d + patch * 9.0)
	if p.y > river_z(p.x):
		thick = smoothstep(3.0, 9.0, d + patch * 4.0) * smoothstep(0.95, 1.3, _edge(p, patch))
		var glade := _hills.get_noise_2d(p.x * 2.3 - 900.0, p.y * 2.3)       # meadows between the woods
		thick *= smoothstep(0.16, 0.02, glade)
		if not narrow:            # and far out some wide enough for fields
			thick *= 1.0 - smoothstep(0.17, 0.26, _hills.get_noise_2d(p.x * 0.8 + 40.0, p.y * 0.8 + 1700.0)) * smoothstep(110.0, 170.0, p.length())
		thick *= smoothstep(0.5, 0.15, _dome(p.x, p.y))
	thick *= 1.0 - 0.85 * smoothstep(0.35, 0.7, wet(p.x, p.y))
	return thick * _woods * (1.0 - 0.8 * smoothstep(0.05, 0.3, stony(p.x, p.y)))


## Distance from the middle of the clearing, 1 at its rim.
func _edge(p: Vector2, patch: float) -> float:
	return Vector2(p.x / 58.0, (p.y - 12.0) / 44.0).length() + patch * 0.3


## Oaks keep to themselves: 0..1, how much this place is theirs.
func oaks(p: Vector2) -> float:
	return smoothstep(0.08, 0.28, _hills.get_noise_2d(p.x * 1.1 + 300.0, p.y * 1.1 - 400.0) + _oak) * (1.0 if _oak > 0.4 else smoothstep(30.0, 60.0, p.y))


## Which tree grows here, if any.
func plant(p: Vector2, rng: RandomNumberGenerator, share := 0.42, d := INF) -> int:
	var roll := rng.randf()
	var kind := rng.randf()
	if roll > maxf(share, 0.006 * _woods):      # not even in the thickest forest
		return Plant.NONE
	if d == INF:
		d = shore(p.x, p.y)
	if d < 2.0 or roll > maxf(density(p, d) * share, 0.006 * _woods):
		return Plant.NONE
	if d < 7.0 and kind < 0.4:
		return Plant.WILLOW
	if wet(p.x, p.y) > 0.3:
		return Plant.BIRCH if kind < 0.6 else Plant.PINE
	if kind < oaks(p) * 0.8:
		return Plant.OAK
	if d < 14.0 or (p.y > river_z(p.x) and _edge(p, _rough.get_noise_2d(p.x * 0.8 + 500.0, p.y * 0.8)) < 1.15):
		if _pine > 0.4 and kind < 0.6:
			return Plant.PINE
		return Plant.BIRCH if kind < 0.68 else (Plant.ROWAN if kind < 0.78 else Plant.SPRUCE)
	if stony(p.x, p.y) > 0.02 or _hills.get_noise_2d(p.x * 1.3 + 50.0, p.y * 1.3 + 800.0) > 0.22 - _pine:
		return Plant.PINE if kind < 0.8 else Plant.SPRUCE
	return Plant.SPRUCE if kind < 0.7 else (Plant.PINE if kind < 0.80 else Plant.BIRCH)


# --- cells -------------------------------------------------------------------

static func centre(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * CELL + CORNER


static func cell(p: Vector2) -> Vector2i:
	return Vector2i(((p - CORNER) / CELL).floor()).clamp(Vector2i.ZERO, Vector2i(N - 1, N - 1))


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
		var half := int(sqrt(float(r * r - (y - c.y) * (y - c.y))))
		for x in range(maxi(c.x - half, 0), mini(c.x + half + 1, N)):
			if trees[y * N + x] != Plant.NONE:
				found.append(Vector2i(x, y))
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


func set_fence(c: Vector2i, blows: int, rampart := -1, gate := false) -> void:
	if blows > 0:
		fences[c] = blows
		if rampart >= 0:
			ramparts[c] = rampart
		if gate:
			gates[c] = true
			if gates.size() == 1:
				forget_ways()      # from now on hardly anybody climbs over the stakes
	else:
		for all: Dictionary in [fences, ramparts, gates]:
			all.erase(c)
	_weigh(c)


## Which way the next foes will come.
func expect(ice: bool) -> void:
	if ice != by_ice:
		by_ice = ice
		_weigh_river()


## One tree comes back where one was felled, if the place is still free. Its cell, or (-1, -1).
func regrow(rng: RandomNumberGenerator, used: Dictionary) -> Vector2i:
	for i in 40:
		var j := rng.randi() % (N * N)
		var c := Vector2i(j % N, j / N)
		if _first[j] != Plant.NONE and trees[j] == Plant.NONE and solid[j] == 0 and not used.has(c) and not fences.has(c) and not roads.has(c):
			trees[j] = _first[j]
			for y in range(maxi(c.y - 1, 0), mini(c.y + 2, N)):
				for x in range(maxi(c.x - 1, 0), mini(c.x + 2, N)):
					_weigh(Vector2i(x, y))
			return c
	return Vector2i(-1, -1)


func set_hole(c: Vector2i) -> void:
	holes[c] = true
	_weigh(c)


func freeze(on: bool) -> void:
	frozen = on
	if not on:
		holes.clear()
	_weigh_river()


func _weigh_river() -> void:
	changes += 1
	spread(ceili(_deep.size() / 512.0), func(k: int) -> void:
		for i in range(k * 512, mini(k * 512 + 512, _deep.size())):
			_set_out(Vector2i(_deep[i] % N, _deep[i] / N)))


func _weigh(c: Vector2i) -> void:
	changes += 1
	_set_out(c)


func _set_out(c: Vector2i) -> void:
	if _riders:
		_mark(_riders, true, c)
	if _walkers:
		_mark(_walkers, false, c)


## How hard it is to cross one cell, and whether anybody can.
func _mark(grid: AStarGrid2D, ride: bool, c: Vector2i) -> void:
	var i := c.y * N + c.x
	var closed := solid[i] == 1 or steep[i] == 1 or holes.has(c)
	var water := river[i] == 1 and not frozen
	var thick := forest(c)
	if ride:
		grid.set_point_solid(c, closed or water and not by_ice)
		grid.set_point_weight_scale(c, FENCE_COST if fences.has(c) else 1.0 + 3.0 * thick)
	else:
		grid.set_point_solid(c, closed or water or trees[i] >= Plant.HAZEL)
		grid.set_point_weight_scale(c, (CLIMB if gates else 3.0) if fences.has(c) and not gates.has(c) else (3.0 if brook[i] == 1 else 1.0 + 0.4 * thick))


func _lay_out(ride: bool) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, N, N)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	spread(N, func(y: int) -> void:
		var near := PackedByteArray()          # trees in this row and its neighbours, by column
		near.resize(N + 2)
		for row in range(maxi(y - 1, 0), mini(y + 2, N)):
			for x in N:
				if trees[row * N + x] != Plant.NONE:
					near[x + 1] += 1
		var load := 1.0                          # cells side by side that are alike are written down in one go
		var since := 0
		for x in N + 1:
			var weight := -1.0
			if x < N:
				var i := y * N + x
				if solid[i] + steep[i] > 0 or river[i] == 1 and not (frozen or ride and by_ice) or not ride and trees[i] >= Plant.HAZEL:
					grid.set_point_solid(Vector2i(x, y))
				weight = 3.0 if brook[i] == 1 and not ride else 1.0 + (3.0 if ride else 0.4) * minf((near[x] + near[x + 1] + near[x + 2]) / 3.0, 1.0)
			if weight != load:
				if load != 1.0:
					grid.fill_weight_scale_region(Rect2i(since, y, x - since, 1), load)
				load = weight
				since = x)
	for all: Dictionary in [fences, holes]:
		for c: Vector2i in all:
			_mark(grid, ride, c)
	return grid


## Much has changed at once: the ways are laid out anew when somebody asks for one.
func forget_ways() -> void:
	changes += 1
	_riders = null
	_walkers = null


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
