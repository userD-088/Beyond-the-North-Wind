class_name Battle extends RefCounted
## Everyone under arms, in real time. The player gives orders, this does the rest.
## Positions are metres on the ground: x is east, y is south.

signal struck(by: Fighter, at: Fighter, hit: bool)
signal loosed(by: Fighter, at: Fighter, hit: bool)
signal hurled(from: Vector2, to: Vector2, seconds: float)      # a stone is in the air
signal crashed(at: Vector2)                    # and comes down
signal fell(f: Fighter)
signal fence_struck(c: Vector2i, broken: bool)
signal landed                                 # the ships have reached the bank
signal over(driven_off: bool)
signal rallied

const NEAR := 134.0      # metres from the fire where foes slow down and their patience starts to run out
const ENOUGH := 2        # hearths after which robbers from the sea have what they came for
const FAR := 250.0       # beyond that snow lies on the ice and horses run on it as they do on land
const SAIL_SECONDS := 48.0
const HOME := 1.6        # how much longer people stand fast behind their own stakes
const BUCKET := 4.0      # metres; everybody is sorted into squares of this size, so nobody has to look at the whole field
const WIDE := 258        # squares per side
const STONE := 36.0      # metres a second, for what an engine throws
const WING := 12         # horses side by side on each wing, the others stand behind them
const CROWD := 60        # above this they go along with each other; a small band breaks in at several places, a shared way makes it too strong

enum Order { FREE, MOVE, ATTACK, HOLD, RETREAT, FLEE }

class Fighter extends RefCounted:
	const SAVED := ["id", "kind", "pos", "face", "look", "goal", "hp", "cool", "tired", "order", "brace", "down", "post", "arrows"]
	var id := 0
	var kind := "spear"
	var unit := {}              # the numbers of this kind
	var theirs := false
	var pos := Vector2.ZERO
	var face := Vector2.DOWN
	var look := Vector2.ZERO    # where to face when standing, zero = as it comes
	var goal := Vector2.ZERO
	var hp := 10.0
	var cool := 0.0
	var tired := 0.0            # 0 fresh, 1 spent
	var order := Order.FREE
	var brace := false          # plant the spear on arrival
	var down := -1.0            # seconds since falling, -1 = on their feet
	var post := -1              # tower id of an archer
	var arrows := 0             # what is left in the quiver of a mounted archer
	var speed := 0.0            # current speed, for the eyes only
	var run := 0.0              # metres since the last blow, for those who strike hardest at full gallop
	var foe: Fighter
	var way := PackedVector2Array()
	var way_to := Vector2.INF
	var stale := 0.0

	func up() -> bool:
		return down < 0.0

	## Mounted archers draw their blades once the quiver is empty.
	func reach() -> float:
		return unit.hand if unit.has("hand") and arrows <= 0 else unit.reach


var village: Village:           # held weakly, the village owns the battle
	get: return _village.get_ref()
var land: Land
var fighters: Array[Fighter] = []
var rng := RandomNumberGenerator.new()
var strength := {"men": 0, "foes": 0}   # heads when courage was last counted
var came := {}                          # kind of foe -> how many there were at first
var phase := ""        # what the foes are up to: "", sail, ride, camp, gather, charge, flee, leave, or hold in their own fort
var clock := 0.0       # seconds in this phase
var raging := 0.0      # seconds since the foes came near
var target := -2       # hearth the foes want: -1 village fire, else a house id
var prizes := 0        # hearths they have put out
var gate := Vector2.ZERO   # where the foes came in and will leave again
var rally := 0.0
var next_id := 0
var captain := false   # somebody leads our men until the player gives an order
var stones: Array[Dictionary] = []     # in the air: {"to", "left", "theirs", "unit"}

var _village: WeakRef
var _someone_left := false
var _forecast := PackedVector2Array()
var _forecast_of := Vector3i(-1, -1, -1)
var _ours: Array[Fighter] = []      # on their feet
var _foes: Array[Fighter] = []
var _bold := 1.0                    # what inventions, gods and laws add, looked up once a tick
var _strike_more := 1.0
var _head := PackedInt32Array()     # square -> the last fighter in it, -1 = nobody
var _next := PackedInt32Array()     # fighter -> the one before in the same square
var _ways := {}                      # long ways somebody asked for a moment ago, for all who go along
var _turn := 0
var _breach := Vector2.INF          # where the stakes of a fort are being broken
var _storm: bool:                   # this time it is our men who come from outside
	get: return phase == "hold"


func _init(of: Village) -> void:
	_village = weakref(of)
	land = of.land
	_head.resize(WIDE * WIDE)
	_head.fill(-1)


# --- who is here -------------------------------------------------------------

func ours() -> Array[Fighter]:
	return _ours


func foes() -> Array[Fighter]:
	return _foes


## Those of ours who can be sent somewhere: everybody but the watch on the towers.
func men() -> Array[Fighter]:
	return _ours.filter(func(f: Fighter) -> bool: return f.post < 0)


func alive(kind: String) -> Array[Fighter]:
	return (_foes if Data.units[kind].has("foe") else _ours).filter(func(f: Fighter) -> bool: return f.kind == kind)


func _count() -> void:
	_ours = fighters.filter(func(f: Fighter) -> bool: return f.up() and not f.theirs)
	_foes = fighters.filter(func(f: Fighter) -> bool: return f.up() and f.theirs)


func raiding() -> bool:
	return phase != ""


## 1 = steady, 0 = about to run.
func courage(theirs: bool) -> float:
	var full: int = strength.foes if theirs else strength.men
	if full == 0:
		return 0.0
	var left := (_foes if theirs else _ours).filter(func(f: Fighter) -> bool: return f.post < 0).size()
	var bears := float(Data.units.flee_when_fallen) * (1.0 - village.power("dread") if theirs else _bold) * (HOME if theirs and phase == "hold" else 1.0)
	return clampf(1.0 - (full - left) / (full * bears), 0.0, 1.0)


func enlist(kind: String, pos: Vector2, post := -1) -> Fighter:
	var f := Fighter.new()
	f.id = next_id
	next_id += 1
	f.kind = kind
	f.unit = Data.units[kind]
	f.theirs = f.unit.has("foe")
	f.pos = pos
	f.goal = pos
	f.post = post
	f.hp = f.unit.hp
	f.arrows = int(f.unit.get("arrows", 0))
	f.cool = rng.randf() * float(f.unit.seconds)
	fighters.append(f)
	if f.theirs:
		_foes.append(f)
		came[kind] = came.get(kind, 0) + 1
		if post < 0:
			strength.foes += 1
	else:
		_ours.append(f)
		if post < 0:
			strength.men += 1
	return f


func disband() -> void:
	fighters.clear()
	stones.clear()
	strength = {"men": 0, "foes": 0}
	rally = 0.0
	_count()


## The people of a tribe in their own fort: bows on the towers, spears behind the stakes.
func defend(heads: int, side: int) -> void:
	gate = entry({"way": "land", "side": -side})
	var posts := village.sites.filter(func(s: Dictionary) -> bool: return Village.posts_of(s) > 0)
	for i in heads:
		if i % 5 == 0:
			var s: Dictionary = posts[i / 5 % posts.size()] if i / 5 < posts.size() * 3 and not posts.is_empty() else {}
			enlist("watcher", Village.middle(s) if s else Land.centre(land.open_cell(land.walkers, Land.cell(Village.FIRE + Vector2.from_angle(i) * 9.0))), s.id if s else -1)
		else:
			enlist("tribesman", Land.centre(land.open_cell(land.walkers, Land.cell(Village.FIRE + Vector2.from_angle(i * 2.4) * (3.0 + 0.9 * sqrt(i))))))
	_enter("hold")


## Where our army stands before it goes against a fort: out of the reach of its bows.
func camp_of(side: int) -> Vector2:
	var from := entry({"way": "land", "side": side})
	for p in land.way(land.riders, from, Village.FIRE + Vector2(0, 3)):
		if p.distance_to(Village.FIRE) < 96.0:
			return p
	return from


## Foes come out of the haze: over the frozen river, by land, or in ships.
func raid(r: Dictionary) -> void:
	gate = entry(r)
	raging = 0.0
	prizes = 0
	if r.way == "ship":
		_enter("sail")
	else:
		_arrive(r)
		_enter("ride")
		_pick_target()


func _arrive(r: Dictionary) -> void:
	came = {}
	var list: Array[String] = []
	for kind: String in r.band:
		for i in roundi(r.band[kind] * (float(Data.rules.raid.cozy_share) if village.cozy else 1.0)):
			list.append(kind)
	var inward := (Village.FIRE - gate).normalized()
	for i in list.size():
		var p := gate
		match r.way:
			"ice":
				var x := signf(gate.x) * (Land.HALF - 3.0 - 3.2 * int(i / 3.0))
				p = Vector2(x, land.river_z(x) + 2.6 * (i % 3 - 1))
			"ship": p = gate + Vector2.from_angle(i * 2.4) * 0.75 * sqrt(i + 0.5)
			_: p = gate + inward.orthogonal() * 3.0 * (i % 4 - 1.5) + inward * 3.4 * int(i / 4.0)
		var f := enlist(list[i], Land.centre(land.open_cell(land.riders, Land.cell(p))) if r.way != "ice" else p)
		f.face = inward
	strength.foes = _foes.size()


## Where the foes set foot on the map.
func entry(r: Dictionary) -> Vector2:
	var side := float(r.side)
	match r.way:
		"ice":
			var x := side * (Land.HALF - 5.0)
			return Vector2(x, land.river_z(x))
		"ship":
			var x := side * 62.0
			return Land.centre(land.open_cell(land.riders, Land.cell(Vector2(x, land.river_z(x) + land.river_half(x) + 5.0))))
	# by land: where the way to the fire is easiest
	if not r.has("from"):
		var best := INF
		for z in range(40, 400, 60):
			var p := Land.centre(land.open_cell(land.riders, Land.cell(Vector2(side * (Land.HALF - 6.0), z))))
			var way := land.way(land.riders, p, Village.FIRE + Vector2(0, 3))
			var cost := land.cost(land.riders, way) if not way.is_empty() and way[-1].distance_to(Village.FIRE) < 9.0 else INF
			if cost < best:
				best = cost
				r.from = p
		if not r.has("from"):
			r.from = Land.centre(land.open_cell(land.riders, Land.cell(Vector2(side * (Land.HALF - 6.0), 60.0))))
	return r.from


func finish(won: bool) -> void:
	if phase != "":
		phase = ""
		over.emit(won)


## Spring sends everybody home, whatever they were doing.
func break_off() -> void:
	finish(true)


# --- orders ------------------------------------------------------------------

func order_move(who: Array[Fighter], spots: PackedVector2Array, look := Vector2.ZERO, brace := false) -> void:
	captain = false
	if who.is_empty():
		return
	var free := Array(_reachable(land.riders if _storm else land.walkers, who[0].pos, spots))
	for f in who:
		if f.order == Order.FLEE or free.is_empty():
			continue
		var best := 0
		for i in free.size():
			if f.pos.distance_squared_to(free[i]) < f.pos.distance_squared_to(free[best]):
				best = i
		f.goal = free.pop_at(best)
		f.look = look
		f.brace = brace
		f.order = Order.MOVE


## Places nobody gets to, in open water or on top of a cliff, become the end of the way towards them. To look for a way that is not
## there takes a hundred times longer than to find one, and everybody would look again every few seconds.
func _reachable(grid: AStarGrid2D, from: Vector2, spots: PackedVector2Array) -> PackedVector2Array:
	var ends := {}       # square of sixteen metres -> where the way there ends, INF if it gets there
	for i in spots.size():
		spots[i] = land.this_side(from, spots[i])
		var square := Vector2i((spots[i] / 16.0).floor())
		if not ends.has(square):
			var way := land.way(grid, from, spots[i])
			ends[square] = Vector2.INF if way.is_empty() or way[-1] == Land.centre(land.open_cell(grid, Land.cell(spots[i]))) else way[-1]
		if ends[square] != Vector2.INF:
			spots[i] = ends[square] + Vector2.from_angle(i * 2.4) * 0.8 * sqrt(i % 24)
	return spots


func order_attack(who: Array[Fighter], foe: Fighter) -> void:
	captain = false
	for f in who:
		if f.order != Order.FLEE:
			f.order = Order.ATTACK
			f.foe = foe


func order_hold(who: Array[Fighter]) -> void:
	captain = false
	for f in who:
		if f.order != Order.FLEE:
			f.order = Order.HOLD
			f.goal = f.pos


func order_retreat(who: Array[Fighter]) -> void:
	var spots := cluster(Village.FIRE + Vector2(0, 5), who.size())
	order_move(who, spots)
	for f in who:
		if f.order == Order.MOVE:
			f.order = Order.RETREAT


## Places side by side from a to b, in as many ranks as it takes. Those who shoot stand behind those who fight hand to hand.
static func line(a: Vector2, b: Vector2, heads: int, space := 1.2) -> PackedVector2Array:
	var along := (b - a).normalized() if a.distance_to(b) > 0.1 else Vector2.RIGHT
	var per_rank := clampi(int(a.distance_to(b) / space) + 1, 1, maxi(heads, 1))
	var spots := PackedVector2Array()
	for i in heads:
		var rank := int(i / float(per_rank))
		var in_rank := mini(per_rank, heads - rank * per_rank)
		var step := maxf(space, a.distance_to(b) / maxf(per_rank - 1, 1)) if per_rank > 1 else space
		spots.append((a + b) * 0.5 + along * step * (i % per_rank - (in_rank - 1) * 0.5) - along.orthogonal() * rank * maxf(1.0, space - 0.4))
	return spots


static func cluster(at: Vector2, heads: int, space := 1.3) -> PackedVector2Array:
	var spots := PackedVector2Array()
	for i in heads:
		spots.append(at + Vector2.from_angle(i * 2.4) * space * 0.62 * sqrt(i + 0.3))
	return spots


## Puts everybody into one line: spears and shields in front, bows six paces behind, horses on both wings.
func order_line(who: Array[Fighter], a: Vector2, b: Vector2, look: Vector2, brace := true) -> void:
	var foot: Array[Fighter] = []
	var bows: Array[Fighter] = []
	var horses: Array[Fighter] = []
	for f in who:
		(horses if f.unit.has("mounted") else (bows if f.unit.has("shoots") else foot)).append(f)
	var along := (b - a).normalized()
	order_move(foot, line(a, b, foot.size()), look, brace)
	var back := -look * (6.0 if not foot.is_empty() else 0.0)
	order_move(bows, line(a + back, b + back, bows.size(), 1.4), look, brace)
	var left: Array[Fighter] = horses.slice(0, horses.size() / 2)
	var right: Array[Fighter] = horses.slice(horses.size() / 2)
	order_move(left, line(a - along * (4.0 + mini(left.size(), WING) * 2.2), a - along * 4.0, left.size(), 2.2), look, false)
	order_move(right, line(b + along * 4.0, b + along * (4.0 + mini(right.size(), WING) * 2.2), right.size(), 2.2), look, false)


## The helper of the cosy mode: stand where the foes' way is narrowest and there is room for a line.
func let_captain_lead() -> void:
	var band: Array[Fighter] = men().filter(func(f: Fighter) -> bool: return f.order != Order.FLEE)
	if _storm:
		order_attack(band, null)
		captain = true
		return
	var path := forecast()
	if band.is_empty() or path.size() < 4:
		return
	var foot := band.filter(func(f: Fighter) -> bool: return not f.unit.has("mounted")).size()
	var best := INF
	var ends := [Vector2.ZERO, Vector2.ZERO]
	var look := Vector2.ZERO
	for i in range(1, path.size() - 1):
		var left := path[i].distance_to(path[-1])
		if left > 45.0 or land.is_river(Land.cell(path[i])):
			continue
		var ahead := (path[i - 1] - path[i + 1]).normalized()
		var gap := _gap(path[i], ahead)
		var at := path[i] - ahead * (1.0 if land.fences.has(Land.cell(path[i])) else 2.4)
		var half := ahead.orthogonal() * clampf(gap * 0.5 + 1.0, 3.0, 6.0 + maxi(foot - 10, 0) * 0.15)
		var row := line(at + half, at - half, maxi(foot, 1))
		var score := gap * 0.5 + maxf(12.0 - left, 0.0) * 0.4
		for p in row:
			if land.walkers.is_point_solid(Land.cell(p)) or land.fences.has(Land.cell(p)) != land.fences.has(Land.cell(at)):
				score += 1.5
		if score < best:
			best = score
			ends = [at + half, at - half]
			look = ahead
	if best < INF:
		order_line(band, ends[0], ends[1], look)
	captain = true


## A line is worth nothing once the foes are past it, nor under a rain of stones. Then everybody goes at them, if there are enough.
func _see_to_it() -> void:
	var band: Array[Fighter] = men().filter(func(f: Fighter) -> bool: return f.order in [Order.MOVE, Order.HOLD, Order.FREE])
	if band.is_empty() or not village.burning(target):
		return
	if phase == "camp":
		if band.size() > _foes.size() * 1.5 and _foes.any(func(f: Fighter) -> bool: return f.unit.has("breaks")):
			order_attack(band, null)
			captain = true
		return
	var goal := village.hearth_spot(target)
	var ours := band.reduce(func(sum: Vector2, f: Fighter) -> Vector2: return sum + f.pos, Vector2.ZERO) / band.size() as Vector2
	if _foes.any(func(f: Fighter) -> bool: return f.pos.distance_to(goal) + 6.0 < ours.distance_to(goal)):
		order_attack(band, null)
		captain = true


## Metres of open ground across a way, up to 20.
func _gap(p: Vector2, along: Vector2) -> float:
	var width := 0.0
	for side: float in [-1.0, 1.0]:
		for i in range(1, 11):
			var c := Land.cell(p + along.orthogonal() * side * i)
			if land.riders.is_point_solid(c) or land.fences.has(c) or land.forest(c) > 0.6:
				break
			width += 1.0
	return width


## The way the foes would take right now, as the scouts see it.
func forecast() -> PackedVector2Array:
	var now := Vector3i(land.changes, village.hearths_burning(), hash(village.raid.get("way", "")))
	if now != _forecast_of:
		_forecast_of = now
		_forecast = _ridden(_best_way(entry(village.raid))) if village.raid.has("way") else PackedVector2Array()
	return _forecast


## Nobody follows the bends of a way once its end lies open before them: from there on it goes straight.
func _ridden(found: Array) -> PackedVector2Array:
	var way: PackedVector2Array = found[1]
	if way.is_empty():
		return way
	var goal: Vector2 = way[-1]
	for i in way.size():
		if land.clear_line(land.riders, goal, way[i]):
			var short := way.slice(0, i + 1)
			for k in range(1, int(way[i].distance_to(goal) / Land.CELL) + 1):
				short.append(way[i].move_toward(goal, k * Land.CELL))
			return short
	return way


## True if that way leads into the village without meeting a single stake.
func open_road() -> bool:
	return not Array(forecast()).any(func(p: Vector2) -> bool: return land.fences.has(Land.cell(p)))


# --- the fight ---------------------------------------------------------------

func tick(dt: float) -> void:
	if fighters.is_empty() and phase == "":
		return
	clock += dt
	_bold = 1.0 + village.power("courage") + village.drill * 0.2
	_strike_more = 1.0 + village.power("strike") + village.drill * 0.15
	_turn += 1
	_sort_in()
	if phase == "sail" and clock >= SAIL_SECONDS:
		_arrive(village.raid)
		_enter("gather")
		_pick_target()
		var spots := cluster(gate + (Village.FIRE - gate).normalized() * 6.0, _foes.size(), 1.5)
		for i in _foes.size():
			_foes[i].goal = spots[i]
		landed.emit()
	if phase not in ["", "camp", "hold"] and _foes.any(func(f: Fighter) -> bool: return f.pos.distance_to(Village.FIRE) < NEAR):
		raging += dt
	_drop_stones(dt)
	_command_foes()
	if captain and _turn % 15 == 0 and phase in ["ride", "camp", "gather", "charge"]:
		_see_to_it()
	for f in fighters:
		f.speed = 0.0
		if not f.up():
			f.down += dt
			_someone_left = _someone_left or f.down >= 9.0
			continue
		f.cool = maxf(f.cool - dt, 0.0)
		f.stale -= dt
		if f.theirs and phase == "hold":
			_defender(f, dt)
		elif f.theirs:
			_foe(f, dt)
		elif f.post >= 0:
			_shoot(f)
		else:
			_man(f, dt)
		f.tired = clampf(f.tired + dt * (0.012 if f.speed > 1.0 or f.foe else -0.02), 0.0, 1.0)
	if _someone_left:
		_someone_left = false
		fighters = fighters.filter(func(f: Fighter) -> bool: return f.down < 9.0)
		_count()
	_judge(dt)


## One of ours, on foot or on a horse, with a spear or a bow.
func _man(f: Fighter, dt: float) -> void:
	var reach := float(f.unit.reach)
	var bow: bool = f.unit.has("shoots")
	match f.order:
		Order.FLEE, Order.RETREAT:
			f.foe = null
			if _walk(f, f.goal, dt, 1.15) and f.order == Order.RETREAT:
				f.order = Order.FREE
		Order.MOVE:
			if not bow:
				f.foe = _nearest(f, _foes, reach)
				_strike(f, false)
			if _walk(f, f.goal, dt):
				f.order = Order.HOLD if f.brace else Order.FREE
				f.cool = maxf(f.cool, 0.8)
		Order.HOLD:
			if bow:
				_shoot(f)
				if f.foe == null and f.look != Vector2.ZERO:
					f.face = f.look
				return
			# keep the line, but step up to a foe two paces away
			f.foe = _nearest(f, _foes, reach + 2.0)
			if f.foe and f.pos.distance_to(f.foe.pos) > reach and f.foe.pos.distance_to(f.goal) < reach + 2.0:
				_walk(f, f.foe.pos, dt)
			elif f.foe == null and f.pos.distance_to(f.goal) > 0.7:
				_walk(f, f.goal, dt)
			elif f.foe == null and f.look != Vector2.ZERO:
				f.face = f.look
			_strike(f, not f.unit.has("mounted"))
		Order.FREE, Order.ATTACK:
			if f.foe == null or not f.foe.up() or f.order == Order.FREE:
				f.foe = _nearest(f, _foes, 400.0 if f.order == Order.ATTACK else float(f.unit.sight))
			if f.unit.has("hack") and _storm and f.order == Order.ATTACK or f.unit.has("breaks") and _storm and not _shoot(f):
				_walk(f, Village.FIRE + Vector2(0, 3), dt)
			elif f.unit.has("breaks") and _storm:
				pass
			elif f.foe:
				_close_in(f, dt)
			elif f.order == Order.ATTACK:
				f.order = Order.FREE
			elif f.look != Vector2.ZERO:
				f.face = f.look


## Looses an arrow at whoever is nearest. True if there is somebody to shoot at.
func _shoot(f: Fighter) -> bool:
	if f.unit.has("breaks"):
		return _work_engine(f)
	f.foe = _nearest(f, _ours if f.theirs else _foes, f.unit.reach)
	if f.foe == null or not f.theirs and phase in ["flee", "leave"]:
		f.foe = null
		return false
	f.face = (f.foe.pos - f.pos).normalized()
	if f.cool <= 0.0:
		f.cool = f.unit.seconds
		f.arrows -= 1
		var hit := rng.randf() < float(f.unit.chance) * (1.0 - _cover(f.foe, true) * (1.0 - float(f.unit.get("pierces", 0.0)))) * (1.0 if f.theirs else 1.0 + village.power("arrows") * 0.5)
		loosed.emit(f, f.foe, hit)
		if f.unit.has("throws"):
			if hit:
				_burst(f.foe.pos, f.unit, f.theirs)
			if rng.randf() < float(f.unit.get("backfires", 0.0)):       # the wind has turned
				_hurt(f, float(f.unit.damage))
		elif hit:
			_hurt(f.foe, float(f.unit.damage) * (1.0 if f.theirs else 1.0 + village.power("arrows")))
	return true


## Fire or a stone comes down: it hurts everybody who stands there, and fire loves the wood of engines and rams.
func _burst(at: Vector2, unit: Dictionary, theirs: bool) -> void:
	for o: Fighter in (_ours if theirs else _foes).duplicate():
		if o.post < 0 and o.pos.distance_to(at) < float(unit.throws):
			_hurt(o, float(unit.damage) * (float(unit.get("burns", 1.0)) if o.unit.has("hack") or o.unit.has("breaks") else 1.0))


## An engine throws at the first wall on the way to what its people want, or at other engines, or at whoever stands still long
## enough. Besiegers first spend their stones on the nearest wall, even where there is a way round it.
func _work_engine(f: Fighter) -> bool:
	f.speed = 0.0
	if f.cool > 0.0:
		return true
	var reach := float(f.unit.reach)
	var to := Vector2.INF
	if f.theirs != _storm:
		var goal := village.hearth_spot(target) if f.theirs else Village.FIRE + Vector2(0, 3)
		for p in land.way(land.riders, f.pos, goal):
			if land.fences.has(Land.cell(p)):
				to = Land.centre(Land.cell(p))
				break
		if f.theirs and (to == Vector2.INF or to.distance_to(f.pos) > reach):
			for c in land.fences:
				if Land.centre(c).distance_to(f.pos) < minf(reach, to.distance_to(f.pos)):
					to = Land.centre(c)
	if to == Vector2.INF or to.distance_to(f.pos) > reach:
		var least := reach
		for o in _ours if f.theirs else _foes:
			var d := o.pos.distance_to(f.pos) * (0.3 if o.unit.has("breaks") or o.unit.has("hack") else 1.0)
			if d < least and o.pos.distance_to(f.pos) > 12.0 and (o.post < 0 or f.theirs):
				least = d
				to = o.pos
		if to == Vector2.INF or to.distance_to(f.pos) > reach:
			return false
	f.cool = float(f.unit.seconds)
	f.face = (to - f.pos).normalized()
	var at := to + Vector2.from_angle(rng.randf() * TAU) * (0.0 if rng.randf() < float(f.unit.chance) else rng.randf_range(2.0, 7.0))
	var seconds := maxf(at.distance_to(f.pos) / STONE, 0.6)
	stones.append({"to": at, "left": seconds, "theirs": f.theirs, "unit": f.unit})
	hurled.emit(f.pos, at, seconds)
	return true


func _drop_stones(dt: float) -> void:
	for s in stones.duplicate():
		s.left -= dt
		if s.left > 0.0:
			continue
		stones.erase(s)
		var c := Land.cell(s.to)
		if land.fences.has(c):
			var left := land.fences[c] - int(s.unit.breaks)
			land.set_fence(c, left)
			_breach = s.to
			fence_struck.emit(c, left <= 0)
		_burst(s.to, s.unit, s.theirs)
		crashed.emit(s.to)


## What a shield is worth; in a closed line it covers the neighbour too.
func _cover(f: Fighter, arrow := false) -> float:
	var held: float = 0.0
	if not f.theirs and f.order == Order.HOLD:
		held = (village.power("guard") if f.unit.has("guard") else 0.0) + (village.power("cover") if arrow else 0.0)
	return minf(float(f.unit.get("guard", 0.0)) + held, 0.8)


## Somebody of a tribe: the bows shoot, the spears run to where the stakes break and stay inside as long as there is an inside.
func _defender(f: Fighter, dt: float) -> void:
	if f.unit.has("shoots"):
		_shoot(f)
		return
	f.foe = _nearest(f, _ours, f.unit.sight)
	if f.foe and land.fence_between(f.pos, f.foe.pos).x < 0:
		_close_in(f, dt)
	elif f.foe and f.pos.distance_to(f.foe.pos) <= f.reach():
		_strike(f, true)
	elif _breach != Vector2.INF and f.id % 3 > 0:
		_walk(f, _breach + (Village.FIRE - _breach).normalized() * 3.2 + Vector2.from_angle(f.id * 2.4) * (f.id % 7) * 0.5, dt)
	else:
		_walk(f, f.goal, dt)


func _foe(f: Fighter, dt: float) -> void:
	var skirmisher := f.arrows > 0
	match phase:
		"flee", "leave":
			f.foe = null
			if _walk(f, gate, dt, 1.2) or f.pos.distance_to(gate) < 9.0 or clock > 75.0:
				f.down = 99.0   # out of sight
				strength.foes -= 1
				_someone_left = true
		"ride":
			f.foe = null
			_walk(f, village.hearth_spot(target), dt, 1.0 if clock < 200.0 else 1.3)
		"gather", "camp":
			if f.unit.has("breaks"):
				if f.pos.distance_to(f.goal) > 4.0 and clock < 60.0 or not _shoot(f):
					_walk(f, f.goal, dt)
				return
			f.foe = _nearest(f, _ours, float(f.unit.reach) + 0.5 if not skirmisher else 4.0)
			if f.foe and f.unit.has("shoots") and not f.unit.has("arrows"):
				_shoot(f)
			elif f.foe:
				_strike(f, false)
			elif f.pos.distance_to(f.goal) > 2.5:
				_walk(f, f.goal, dt)
		"charge":
			if f.unit.has("breaks") and _shoot(f) or skirmisher and _skirmish(f, dt):
				return
			f.foe = _nearest(f, _ours, f.unit.sight)
			if f.foe and f.foe.post >= 0:
				f.foe = null
			if f.foe:
				_close_in(f, dt)
			elif f.pos.distance_to(village.hearth_spot(target)) < 4.5:
				f.face = (village.hearth_centre(target) - f.pos).normalized()
				village.quench(target, dt)
			else:
				_walk(f, village.hearth_spot(target), dt)


## Riders of the steppe never let anybody come close: they shoot, turn away as if in flight, and shoot again.
func _skirmish(f: Fighter, dt: float) -> bool:
	var near := _nearest(f, _ours, f.unit.sight)
	if near == null or near.post >= 0:
		return false
	var d := f.pos.distance_to(near.pos)
	var away := (f.pos - near.pos).normalized()
	if d < float(f.unit.keeps):
		_walk(f, f.pos + (away + away.orthogonal() * (0.6 if f.id % 2 else -0.6)).normalized() * 12.0, dt, 1.1)
	elif d > float(f.unit.reach) * 0.92:
		_walk(f, near.pos, dt)
	else:
		_walk(f, f.pos + away.orthogonal() * (8.0 if f.id % 2 else -8.0), dt, 0.6)
	_shoot(f)
	return true


## One mind for the whole band: come in, gather out of reach, then charge.
func _command_foes() -> void:
	if phase in ["", "sail", "hold"] or _foes.is_empty():
		return
	if phase in ["ride", "camp", "gather", "charge"]:
		if raging > float(Data.rules.raid.patience_seconds) * (2.0 if village.camp else 1.0):
			_enter("leave")
		elif not village.burning(target) and not _pick_target():
			_enter("leave")
		elif village.raid.way == "ship" and prizes >= ENOUGH:
			_enter("leave")
		elif village.cozy and village.hearths_burning() <= 1 and not village.camp:
			_enter("leave")   # the cosy mode always leaves you one fire
	if phase == "ride":
		var first: Fighter = null
		var least := INF
		for i in range(_turn % 6, _foes.size(), 6):       # a few of them each time, it is a long look round
			var close := _threat(_foes[i].pos)
			if close < least:
				least = close
				first = _foes[i]
		if first == null:
			return
		var siege := _foes.any(func(f: Fighter) -> bool: return f.unit.has("hack"))
		if least < float(Data.rules.siege.metres if siege else Data.units.gather_metres):
			_enter("camp" if siege else "gather")
			var spots := _reachable(land.riders, first.pos, cluster(first.pos, _foes.size(), 2.6))
			for i in _foes.size():
				_foes[i].goal = spots[i]
	elif phase == "camp":
		# they cut off the town until the rams are ready, or until somebody comes out against them
		if clock > float(Data.rules.siege.seconds) or men().any(func(m: Fighter) -> bool: return _nearest(m, _foes, 16.0) != null):
			raging = 0.0
			_enter("charge")
	elif phase == "gather":
		var near := _foes.filter(func(f: Fighter) -> bool: return f.pos.distance_to(f.goal) < 4.0)
		if clock > float(Data.units.gather_seconds) and (clock > 20.0 or near.size() >= _foes.size() - 2):
			_enter("charge")


## How close a spot is to something worth fighting for.
func _threat(p: Vector2) -> float:
	var best := p.distance_to(village.hearth_spot(target))
	for f in _ours:
		if f.post < 0:
			best = minf(best, p.distance_to(f.pos))
	var ahead := land.fence_between(p, p + (village.hearth_spot(target) - p).limit_length(30.0))
	return best if ahead.x < 0 else minf(best, p.distance_to(Land.centre(ahead)) + 6.0)


func _enter(next: String) -> void:
	phase = next
	clock = 0.0


func _pick_target() -> bool:
	if _foes.is_empty():
		return false
	target = _best_way(_foes[0].pos)[0]
	return target > -2


## [hearth id, way] of the cheapest hearth to reach from here, id -2 if none burns.
func _best_way(from: Vector2) -> Array:
	var best := INF
	var found := [-2, PackedVector2Array()]
	var ids := village.hearth_ids().filter(village.burning)
	# a large town has many hearths: only the nearest ones are worth a closer look
	ids.sort_custom(func(a: int, b: int) -> bool: return village.hearth_centre(a).distance_squared_to(from) < village.hearth_centre(b).distance_squared_to(from))
	for id: int in ids.slice(0, 6):
		var way := land.way(land.riders, from, village.hearth_spot(id))
		var cost := land.cost(land.riders, way) + (400.0 if way.is_empty() else way[-1].distance_to(village.hearth_spot(id)) * 8.0)
		if cost < best:
			best = cost
			found = [id, way]
	return found


func _judge(dt: float) -> void:
	if phase == "hold":        # a fort falls when its people lose heart, and ours go home when they do
		if courage(true) <= 0.0 or courage(false) <= 0.0:
			finish(courage(true) <= 0.0)
		return
	if phase in ["ride", "camp", "gather", "charge"] and courage(true) <= 0.0:
		_enter("flee")
		for f in _foes.duplicate():
			if f.unit.has("hack") or f.unit.has("breaks"):      # nobody who runs for his life pulls a ram behind him
				_hurt(f, f.hp)
	if phase not in ["", "sail"] and _foes.is_empty():
		finish(phase == "flee")
	var band := men()
	if band.is_empty():
		return
	if courage(false) <= 0.0 and rally <= 0.0:
		rally = float(Data.units.rally_seconds) * (1.0 - village.power("rally"))
		var hide := cluster(Village.FIRE + Vector2(0, 42), band.size(), 3.0)
		for i in band.size():
			if not band[i].unit.has("fearless"):
				band[i].order = Order.FLEE
				band[i].goal = hide[i]
	elif rally > 0.0:
		rally -= dt
		if rally <= 0.0:
			strength.men = band.size()
			for f in band:
				f.order = Order.FREE
				f.look = Vector2.ZERO
			rallied.emit()


# --- small steps -------------------------------------------------------------

func _square(p: Vector2) -> int:
	return clampi(int((p.y - Land.CORNER.y) / BUCKET), 0, WIDE - 1) * WIDE + clampi(int((p.x - Land.CORNER.x) / BUCKET), 0, WIDE - 1)


func _sort_in() -> void:
	_head.fill(-1)
	_next.resize(fighters.size())
	for i in fighters.size():
		var f := fighters[i]
		if f.up():
			var q := _square(f.pos)
			_next[i] = _head[q]
			_head[q] = i


func _nearest(f: Fighter, among: Array[Fighter], within: float) -> Fighter:
	var best: Fighter = null
	var best_d := within * within
	if within <= 8.0:
		var r := ceili(within / BUCKET)
		var q := _square(f.pos)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var i := _head[clampi(q + y * WIDE + x, 0, WIDE * WIDE - 1)]
				while i >= 0:
					var o := fighters[i]
					var d := f.pos.distance_squared_to(o.pos)
					if d < best_d and o.theirs != f.theirs and o.up() and o.order != Order.FLEE and (o.post < 0 or f.unit.has("shoots")):
						best = o
						best_d = d
					i = _next[i]
		return best
	# whoever looks far keeps an eye on the same foe for a moment
	if f.foe and (f.id + _turn) % 4 != 0 and f.foe.up() and f.foe.order != Order.FLEE and f.foe.theirs != f.theirs and f.pos.distance_squared_to(f.foe.pos) < best_d:
		return f.foe
	for o in among:
		var d := f.pos.distance_squared_to(o.pos)
		if d < best_d and o.up() and o.order != Order.FLEE and (o.post < 0 or f.unit.has("shoots")):
			best = o
			best_d = d
	return best


func _close_in(f: Fighter, dt: float) -> void:
	if f.pos.distance_to(f.foe.pos) > f.reach() * 0.85:
		_walk(f, f.foe.pos, dt)
	if f.unit.has("shoots") and (not f.theirs or not f.unit.has("arrows")):
		_shoot(f)
	else:
		_strike(f, false)


func _strike(f: Fighter, braced: bool) -> void:
	if f.foe == null or f.pos.distance_to(f.foe.pos) > f.reach():
		return
	f.face = (f.foe.pos - f.pos).normalized()
	if f.cool > 0.0:
		return
	f.cool = float(f.unit.seconds) * (1.0 + 0.25 * f.tired)
	var chance: float = float(f.unit.chance) * (1.0 - _cover(f.foe) * (0.4 if f.unit.has("breaks_shields") else 1.0))
	if not f.theirs:
		chance *= _strike_more * (1.0 + (village.power("strike.horse") if f.unit.has("mounted") else 0.0))
		if land.forest(Land.cell(f.pos)) > 0.6:
			chance *= 1.0 + village.power("ambush")
		if land.frozen and land.is_river(Land.cell(f.pos)):
			chance *= 1.0 + village.power("strike.ice")
	var stakes := land.fence_between(f.pos, f.foe.pos)
	if stakes.x >= 0:
		chance *= float(f.unit.over_fence)
		if land.ramparts.has(stakes) and f.theirs != _storm:
			chance *= 0.35 if land.ramparts[stakes] == 2 else 0.55       # those on the wall strike down, those below strike up
		braced = false   # nobody rides into the spear there
	var hit := rng.randf() < chance
	var weight := 1.0
	if f.unit.has("charge") and f.run > 9.0:
		weight = float(f.unit.charge) + (village.power("charge") if not f.theirs else 0.0)
	f.run = 0.0
	struck.emit(f, f.foe, hit)
	if hit:
		var hard := braced and f.foe.unit.has("mounted") and f.unit.has("damage_braced")
		if hard:
			f.foe.cool = maxf(f.foe.cool, float(Data.units.shy_seconds))   # the horse shies
		_hurt(f.foe, float(f.unit.damage_braced) * (1.0 + village.power("braced")) if hard else float(f.unit.damage) * weight)


func _hurt(f: Fighter, amount: float) -> void:
	f.hp -= amount
	if f.hp <= 0.0 and f.up():
		f.down = 0.0
		f.foe = null
		(_foes if f.theirs else _ours).erase(f)
		var key := "foes" if f.theirs else "fallen"
		village.tally[key] = village.tally.get(key, 0) + 1
		if f.theirs and f.unit.has("mounted"):
			village.tally.horses = village.tally.get("horses", 0) + 1
		fell.emit(f)


## Walk towards goal around everything solid. True once there.
func _walk(f: Fighter, goal: Vector2, dt: float, haste := 1.0) -> bool:
	if f.pos.distance_to(goal) < 0.35:
		f.way.clear()
		return true
	var outside := f.theirs != _storm       # whoever comes from outside has to break what the others climb over
	var grid := land.riders if outside else land.walkers
	if f.stale <= 0.0 or f.way_to.distance_to(goal) > 2.0:
		var far := fighters.size() > CROWD and f.pos.distance_to(goal) > 40.0
		f.stale = rng.randf_range(1.0, 1.6) * (4.0 if far or f.pos.distance_to(goal) > FAR else 1.0)
		f.way_to = goal
		f.way.clear()
		if not land.clear_line(grid, f.pos, goal):
			f.way = _shared_way(grid, f.pos, goal) if far else land.way(grid, f.pos, goal)
	while f.way.size() > 1 and f.pos.distance_to(f.way[0]) < 1.5:
		f.way.remove_at(0)
	var next := goal if f.way.is_empty() else f.way[0]
	if f.way.size() == 1 and f.pos.distance_to(next) < 1.0:
		if land.clear_line(grid, f.pos, goal):
			f.way.clear()
			next = goal
		else:
			return true   # as close as it gets
	var here := Land.cell(f.pos)
	var ahead := (next - f.pos).normalized()
	var step := ahead
	if outside:
		var stakes := land.fence_between(f.pos, f.pos + step * 1.1)
		if stakes.x >= 0:
			_hack(f, stakes)
			return false
	var mounted: bool = f.unit.has("mounted")
	var pace: float = f.unit.speed
	if f.theirs:
		if mounted and land.is_river(here) and f.pos.distance_to(Village.FIRE) < FAR:
			pace = f.unit.speed_ice
		if f.pos.distance_to(Village.FIRE) > NEAR and phase != "hold":
			pace *= 2.2
	else:
		pace *= 1.0 + village.power("speed") + (village.power("speed.horse") if mounted else 0.0) + (village.power("speed.winter") if land.frozen and not mounted else 0.0)
	pace *= haste * (1.0 - 0.2 * f.tired) / (1.0 + (1.6 if mounted else 0.3) * land.forest(here))
	if land.fences.has(here) and not land.gates.has(here):
		pace *= 0.4   # own people climb over
	var space := float(f.unit.space)
	var ram: bool = f.unit.has("hack")      # its own people make way for it
	var q := _square(f.pos)
	for y: int in [-WIDE, 0, WIDE]:
		for x: int in [-1, 0, 1]:
			var i := _head[clampi(q + y + x, 0, WIDE * WIDE - 1)]
			while i >= 0:
				var o := fighters[i]
				i = _next[i]
				var gap := f.pos - o.pos
				var room: float = (space + float(o.unit.space)) * 0.5
				if o != f and o.post < 0 and o.up() and gap.length_squared() < room * room and not (ram and o.theirs == f.theirs and not o.unit.has("hack")):
					step += gap.normalized() * (1.0 - gap.length() / room) * 1.6 if gap != Vector2.ZERO else Vector2.from_angle(rng.randf() * TAU)
	var move := step.limit_length(1.0) * minf(pace * dt, f.pos.distance_to(next))
	for way: Vector2 in [move, Vector2(move.x, 0), Vector2(0, move.y)]:
		var c := Land.cell(f.pos + way)
		if c == here or not grid.is_point_solid(c) and not (outside and land.fences.has(c)):
			f.pos += way
			f.speed = way.length() / dt
			f.run += way.length()
			if c != here and mounted and f.theirs and land.traps.has(c):
				_tread(f, c)
			break
	if move.length_squared() > 0.0001:
		f.face = f.face.lerp(ahead, 0.35).normalized()
	return false


## A hoof finds the iron thorns; after a few of them they are trodden into the ground.
func _tread(f: Fighter, c: Vector2i) -> void:
	land.traps[c] -= 1
	if land.traps[c] <= 0:
		land.traps.erase(c)
		village.ways_changed.emit()
	f.cool = maxf(f.cool, float(Data.units.shy_seconds))
	_hurt(f, float(Data.rules.trap.hurt))


## Whoever starts close to somebody who has just looked for the same way goes along with them.
func _shared_way(grid: AStarGrid2D, from: Vector2, to: Vector2) -> PackedVector2Array:
	var key := [int(from.x / 14.0), int(from.y / 14.0), Land.cell(to), grid == land.riders]
	var known: Array = _ways.get(key, [-99, PackedVector2Array()])
	if _turn - int(known[0]) < 20:
		var way: PackedVector2Array = known[1]
		for i in range(mini(10, way.size()) - 1, -1, -1):
			if land.clear_line(grid, from, way[i]):
				return way.slice(i)
	if _ways.size() > 60:
		_ways.clear()
	var own := land.way(grid, from, to)
	_ways[key] = [_turn, own]
	return own


func _hack(f: Fighter, c: Vector2i) -> void:
	f.face = (Land.centre(c) - f.pos).normalized()
	if f.cool > 0.0:
		return
	_breach = Land.centre(c)
	f.foe = _nearest(f, _ours if f.theirs else _foes, float(f.unit.reach) + 0.8)
	if f.foe and f.foe.post < 0 and not f.unit.has("shoots") and not f.unit.has("hack") and rng.randf() < float(Data.units.strikes_over_fence):
		_strike(f, false)
		return
	f.cool = f.unit.seconds
	var left := land.fences[c] - int(f.unit.get("hack", 1))
	land.set_fence(c, left)
	fence_struck.emit(c, left <= 0)


# --- saving ------------------------------------------------------------------

func save() -> Dictionary:
	var list: Array[Dictionary] = []
	for f in fighters:
		var d := {}
		for key: String in Fighter.SAVED:
			d[key] = f.get(key)
		list.append(d)
	return {"fighters": list, "strength": strength, "came": came, "phase": phase, "clock": clock, "raging": raging,
		"target": target, "prizes": prizes, "gate": gate, "rally": rally, "next_id": next_id, "captain": captain, "rng": rng.state}


func restore(d: Dictionary) -> void:
	for key: String in ["strength", "phase", "clock", "raging", "target", "prizes", "gate", "rally", "next_id"]:
		set(key, d[key])
	came = d.get("came", {})
	captain = d.get("captain", false)
	rng.state = d.rng
	for entry_of: Dictionary in d.fighters:
		var f := Fighter.new()
		for key: String in entry_of:
			f.set(key, entry_of[key])
		f.unit = Data.units[f.kind]
		f.theirs = f.unit.has("foe")
		fighters.append(f)
	_count()
