class_name Battle extends RefCounted
## Everyone under arms, in real time. The player gives orders, this does the rest.
## Positions are metres on the ground: x is east, y is south.

signal struck(by: Fighter, at: Fighter, hit: bool)
signal loosed(by: Fighter, at: Fighter, hit: bool)
signal fell(f: Fighter)
signal fence_struck(c: Vector2i, broken: bool)
signal over(driven_off: bool)
signal rallied

const NEAR := 128.0      # metres from the village where the riders slow down and their patience starts to run out

enum Order { FREE, MOVE, ATTACK, HOLD, RETREAT, FLEE }

class Fighter extends RefCounted:
	const SAVED := ["id", "kind", "pos", "face", "look", "goal", "hp", "cool", "tired", "order", "brace", "down", "post"]
	var id := 0
	var kind := "spear"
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
	var speed := 0.0            # current speed, for the eyes only
	var foe: Fighter
	var way := PackedVector2Array()
	var way_to := Vector2.INF
	var stale := 0.0

	func up() -> bool:
		return down < 0.0


var village: Village:           # held weakly, the village owns the battle
	get: return _village.get_ref()
var land: Land
var fighters: Array[Fighter] = []
var rng := RandomNumberGenerator.new()
var strength := {"spear": 0, "rider": 0}   # heads when courage was last counted
var phase := ""        # what the riders are up to: "", ride, gather, charge, flee, leave
var clock := 0.0       # seconds in this phase
var raging := 0.0      # seconds since the riders came
var target := -2       # hearth the riders want: -1 village fire, else a house id
var rally := 0.0
var next_id := 0

var _village: WeakRef
var _someone_left := false
var _forecast := PackedVector2Array()
var _forecast_of := Vector2i(-1, -1)
var _up := {"spear": [] as Array[Fighter], "rider": [] as Array[Fighter], "archer": [] as Array[Fighter]}


func _init(of: Village) -> void:
	_village = weakref(of)
	land = of.land


# --- who is here -------------------------------------------------------------

func alive(kind: String) -> Array[Fighter]:
	return _up[kind]


func _count() -> void:
	for kind: String in _up:
		_up[kind] = fighters.filter(func(f: Fighter) -> bool: return f.kind == kind and f.up())


func raiding() -> bool:
	return phase != ""


## 1 = steady, 0 = about to run.
func courage(kind: String) -> float:
	var full: int = strength[kind]
	return 0.0 if full == 0 else clampf(1.0 - (full - alive(kind).size()) / (full * float(Data.units.flee_when_fallen)), 0.0, 1.0)


func enlist(kind: String, pos: Vector2, post := -1) -> Fighter:
	var f := Fighter.new()
	f.id = next_id
	next_id += 1
	f.kind = kind
	f.pos = pos
	f.goal = pos
	f.post = post
	f.hp = Data.units[kind].hp
	f.cool = rng.randf() * float(Data.units[kind].seconds)
	fighters.append(f)
	_up[kind].append(f)
	if strength.has(kind):
		strength[kind] += 1
	return f


func disband() -> void:
	fighters.clear()
	strength = {"spear": 0, "rider": 0}
	rally = 0.0
	_count()


## Riders come out of the haze on the frozen river. side: -1 west, 1 east.
func raid(count: int, side: int) -> void:
	for i in count:
		var x := side * (Land.HALF - 3.0 - 3.2 * int(i / 3.0))
		var f := enlist("rider", Vector2(x, land.river_z(x) + 2.6 * (i % 3 - 1)))
		f.face = Vector2(-side, 0)
	strength.rider = count
	raging = 0.0
	_enter("ride")
	_pick_target()


# --- orders ------------------------------------------------------------------

func order_move(who: Array[Fighter], spots: PackedVector2Array, look := Vector2.ZERO, brace := false) -> void:
	var free := Array(spots)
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


func order_attack(who: Array[Fighter], foe: Fighter) -> void:
	for f in who:
		if f.order != Order.FLEE:
			f.order = Order.ATTACK
			f.foe = foe


func order_hold(who: Array[Fighter]) -> void:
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


## Places side by side from a to b, in as many ranks as it takes.
static func line(a: Vector2, b: Vector2, heads: int, space := 1.2) -> PackedVector2Array:
	var along := (b - a).normalized() if a.distance_to(b) > 0.1 else Vector2.RIGHT
	var per_rank := clampi(int(a.distance_to(b) / space) + 1, 1, maxi(heads, 1))
	var spots := PackedVector2Array()
	for i in heads:
		var rank := int(i / float(per_rank))
		var in_rank := mini(per_rank, heads - rank * per_rank)
		var step := maxf(space, a.distance_to(b) / maxf(per_rank - 1, 1)) if per_rank > 1 else space
		spots.append((a + b) * 0.5 + along * step * (i % per_rank - (in_rank - 1) * 0.5) - along.orthogonal() * rank * 1.0)
	return spots


static func cluster(at: Vector2, heads: int, space := 1.3) -> PackedVector2Array:
	var spots := PackedVector2Array()
	for i in heads:
		spots.append(at + Vector2.from_angle(i * 2.4) * space * 0.62 * sqrt(i + 0.3))
	return spots


## The helper of the cosy mode: stand where the riders' way is narrowest and there is room for a line.
func let_captain_lead() -> void:
	var men: Array[Fighter] = alive("spear").filter(func(f: Fighter) -> bool: return f.order != Order.FLEE)
	var path := forecast()
	if men.is_empty() or path.size() < 4:
		return
	var best := INF
	var spots := PackedVector2Array()
	var look := Vector2.ZERO
	for i in range(1, path.size() - 1):
		var left := path[i].distance_to(path[-1])
		if left > 45.0 or land.is_river(Land.cell(path[i])):
			continue
		var ahead := (path[i - 1] - path[i + 1]).normalized()
		var gap := _gap(path[i], ahead)
		var at := path[i] - ahead * (1.0 if land.fences.has(Land.cell(path[i])) else 2.4)
		var half := ahead.orthogonal() * clampf(gap * 0.5 + 1.0, 3.0, 6.0)
		var row := line(at + half, at - half, men.size())
		var score := gap * 0.5 + maxf(12.0 - left, 0.0) * 0.4
		for p in row:
			if land.walkers.is_point_solid(Land.cell(p)) or land.fences.has(Land.cell(p)) != land.fences.has(Land.cell(at)):
				score += 1.5
		if score < best:
			best = score
			spots = row
			look = ahead
	order_move(men, spots, look, true)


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


## The way the riders would take right now, as the scouts see it.
func forecast() -> PackedVector2Array:
	var now := Vector2i(land.changes, village.hearths_burning())
	if now != _forecast_of:
		_forecast_of = now
		var x := village.raid_from * (Land.HALF - 5.0)
		_forecast = _best_way(Vector2(x, land.river_z(x)))[1]
	return _forecast


## True if that way leads into the village without meeting a single stake.
func open_road() -> bool:
	return not Array(forecast()).any(func(p: Vector2) -> bool: return land.fences.has(Land.cell(p)))


# --- the fight ---------------------------------------------------------------

func tick(dt: float) -> void:
	if fighters.is_empty():
		return
	clock += dt
	if phase != "" and _up.rider.any(func(f: Fighter) -> bool: return absf(f.pos.x) < NEAR):
		raging += dt
	_command_riders()
	for f in fighters:
		f.speed = 0.0
		if not f.up():
			f.down += dt
			_someone_left = _someone_left or f.down >= 9.0
			continue
		f.cool = maxf(f.cool - dt, 0.0)
		f.stale -= dt
		match f.kind:
			"spear": _spear(f, dt)
			"rider": _rider(f, dt)
			"archer": _archer(f)
		f.tired = clampf(f.tired + dt * (0.012 if f.speed > 1.0 or f.foe else -0.02), 0.0, 1.0)
	if _someone_left:
		_someone_left = false
		fighters = fighters.filter(func(f: Fighter) -> bool: return f.down < 9.0)
		_count()
	_judge(dt)


func _spear(f: Fighter, dt: float) -> void:
	match f.order:
		Order.FLEE, Order.RETREAT:
			f.foe = null
			if _walk(f, f.goal, dt, 1.15) and f.order == Order.RETREAT:
				f.order = Order.FREE
		Order.MOVE:
			f.foe = _nearest(f, "rider", _unit(f).reach)
			_strike(f, false)
			if _walk(f, f.goal, dt):
				f.order = Order.HOLD if f.brace else Order.FREE
				f.cool = maxf(f.cool, 0.8)
		Order.HOLD:
			# keep the line, but step up to a foe two paces away
			f.foe = _nearest(f, "rider", float(_unit(f).reach) + 2.0)
			if f.foe and f.pos.distance_to(f.foe.pos) > float(_unit(f).reach) and f.foe.pos.distance_to(f.goal) < float(_unit(f).reach) + 2.0:
				_walk(f, f.foe.pos, dt)
			elif f.foe == null and f.pos.distance_to(f.goal) > 0.7:
				_walk(f, f.goal, dt)
			elif f.foe == null and f.look != Vector2.ZERO:
				f.face = f.look
			_strike(f, true)
		Order.FREE, Order.ATTACK:
			if f.foe == null or not f.foe.up() or f.order == Order.FREE:
				f.foe = _nearest(f, "rider", 400.0 if f.order == Order.ATTACK else _unit(f).sight)
			if f.foe:
				_close_in(f, dt)
			elif f.order == Order.ATTACK:
				f.order = Order.FREE
			elif f.look != Vector2.ZERO:
				f.face = f.look


func _archer(f: Fighter) -> void:
	f.foe = _nearest(f, "rider", _unit(f).reach)
	if f.foe == null or phase in ["flee", "leave"]:
		f.foe = null
		return
	f.face = (f.foe.pos - f.pos).normalized()
	if f.cool <= 0.0:
		f.cool = _unit(f).seconds
		var hit := rng.randf() < float(_unit(f).chance)
		loosed.emit(f, f.foe, hit)
		if hit:
			_hurt(f.foe, _unit(f).damage)


func _rider(f: Fighter, dt: float) -> void:
	match phase:
		"flee", "leave":
			f.foe = null
			var x := village.raid_from * (Land.HALF - 1.0)
			_walk(f, Vector2(x, land.river_z(x)), dt, 1.2)
			if absf(f.pos.x) > Land.HALF - 8.0 or clock > 75.0:
				f.down = 99.0   # out of sight
				strength.rider -= 1
				_someone_left = true
		"ride":
			f.foe = null
			_walk(f, village.hearth_spot(target), dt, 1.0 if clock < 200.0 else 1.3)
		"gather":
			f.foe = _nearest(f, "spear", _unit(f).reach + 0.5)
			if f.foe:
				_strike(f, false)
			elif f.pos.distance_to(f.goal) > 2.5:
				_walk(f, f.goal, dt)
		"charge":
			f.foe = _nearest(f, "spear", _unit(f).sight)
			if f.foe:
				_close_in(f, dt)
			elif f.pos.distance_to(village.hearth_spot(target)) < 4.5:
				f.face = (village.hearth_centre(target) - f.pos).normalized()
				village.quench(target, dt)
			else:
				_walk(f, village.hearth_spot(target), dt)


## One mind for the whole band: ride in, gather out of reach, then charge.
func _command_riders() -> void:
	if phase == "":
		return
	var band := alive("rider")
	if band.is_empty():
		return
	if phase in ["ride", "gather", "charge"]:
		if raging > float(Data.rules.raid.patience_seconds):
			_enter("leave")
		elif not village.burning(target) and not _pick_target():
			_enter("leave")
		elif village.cozy and village.hearths_burning() <= 1:
			_enter("leave")   # the cosy mode always leaves you one fire
	if phase == "ride":
		var first: Fighter = null
		for f in band:
			if first == null or _threat(f.pos) < _threat(first.pos):
				first = f
		if _threat(first.pos) < float(Data.units.gather_metres):
			_enter("gather")
			var spots := cluster(first.pos, band.size(), 2.6)
			for i in band.size():
				band[i].goal = spots[i]
	elif phase == "gather":
		var near := band.filter(func(f: Fighter) -> bool: return f.pos.distance_to(f.goal) < 4.0)
		if clock > float(Data.units.gather_seconds) and (clock > 20.0 or near.size() >= band.size() - 2):
			_enter("charge")


## How close a spot is to something worth fighting for.
func _threat(p: Vector2) -> float:
	var best := p.distance_to(village.hearth_spot(target))
	for f in alive("spear"):
		best = minf(best, p.distance_to(f.pos))
	var ahead := land.fence_between(p, p + (village.hearth_spot(target) - p).limit_length(30.0))
	return best if ahead.x < 0 else minf(best, p.distance_to(Land.centre(ahead)) + 6.0)


func _enter(next: String) -> void:
	phase = next
	clock = 0.0


func _pick_target() -> bool:
	var band := alive("rider")
	if band.is_empty():
		return false
	target = _best_way(band[0].pos)[0]
	return target > -2


## [hearth id, way] of the cheapest hearth to reach from here, id -2 if none burns.
func _best_way(from: Vector2) -> Array:
	var best := INF
	var found := [-2, PackedVector2Array()]
	for id in village.hearth_ids():
		if village.burning(id):
			var way := land.way(land.riders, from, village.hearth_spot(id))
			var cost := land.cost(land.riders, way) + (400.0 if way.is_empty() else way[-1].distance_to(village.hearth_spot(id)) * 8.0)
			if cost < best:
				best = cost
				found = [id, way]
	return found


func _judge(dt: float) -> void:
	if phase in ["ride", "gather", "charge"] and courage("rider") <= 0.0:
		_enter("flee")
	if phase != "" and alive("rider").is_empty():
		var won := phase == "flee"
		phase = ""
		over.emit(won)
	var men := alive("spear")
	if men.is_empty():
		return
	if courage("spear") <= 0.0 and rally <= 0.0:
		rally = Data.units.rally_seconds
		var hide := cluster(Village.FIRE + Vector2(0, 42), men.size(), 3.0)
		for i in men.size():
			men[i].order = Order.FLEE
			men[i].goal = hide[i]
	elif rally > 0.0:
		rally -= dt
		if rally <= 0.0:
			strength.spear = men.size()
			for f in men:
				f.order = Order.FREE
				f.look = Vector2.ZERO
			rallied.emit()


# --- small steps -------------------------------------------------------------

func _unit(f: Fighter) -> Dictionary:
	return Data.units[f.kind]


func _nearest(f: Fighter, kind: String, within: float) -> Fighter:
	var best: Fighter = null
	var best_d := within * within
	for o: Fighter in _up[kind]:
		var d := f.pos.distance_squared_to(o.pos)
		if d < best_d and o.up() and o.order != Order.FLEE:
			best = o
			best_d = d
	return best


func _close_in(f: Fighter, dt: float) -> void:
	if f.pos.distance_to(f.foe.pos) > float(_unit(f).reach) * 0.85:
		_walk(f, f.foe.pos, dt)
	_strike(f, false)


func _strike(f: Fighter, braced: bool) -> void:
	if f.foe == null or f.pos.distance_to(f.foe.pos) > float(_unit(f).reach):
		return
	f.face = (f.foe.pos - f.pos).normalized()
	if f.cool > 0.0:
		return
	f.cool = float(_unit(f).seconds) * (1.0 + 0.25 * f.tired)
	var chance: float = _unit(f).chance
	if land.fence_between(f.pos, f.foe.pos).x >= 0:
		chance *= float(_unit(f).over_fence)
		braced = false   # nobody rides into the spear there
	var hit := rng.randf() < chance
	struck.emit(f, f.foe, hit)
	if hit:
		if braced:
			f.foe.cool = maxf(f.foe.cool, float(Data.units.shy_seconds))   # the horse shies
		_hurt(f.foe, _unit(f).damage_braced if braced else _unit(f).damage)


func _hurt(f: Fighter, amount: float) -> void:
	f.hp -= amount
	if f.hp <= 0.0 and f.up():
		f.down = 0.0
		f.foe = null
		_up[f.kind] = _up[f.kind].filter(func(o: Fighter) -> bool: return o != f)
		village.tally[f.kind] = village.tally.get(f.kind, 0) + 1
		fell.emit(f)


## Walk towards goal around everything solid. True once there.
func _walk(f: Fighter, goal: Vector2, dt: float, haste := 1.0) -> bool:
	if f.pos.distance_to(goal) < 0.35:
		f.way.clear()
		return true
	var grid := land.riders if f.kind == "rider" else land.walkers
	if f.stale <= 0.0 or f.way_to.distance_to(goal) > 2.0:
		f.stale = rng.randf_range(1.0, 1.6)
		f.way_to = goal
		f.way.clear()
		if not land.clear_line(grid, f.pos, goal):
			f.way = land.way(grid, f.pos, goal)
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
	var step := (next - f.pos).normalized()
	if f.kind == "rider":
		var gate := land.fence_between(f.pos, f.pos + step * 1.1)
		if gate.x >= 0:
			_hack(f, gate)
			return false
	var pace: float = _unit(f).speed
	if f.kind == "rider" and land.is_river(here):
		pace = _unit(f).speed_ice
	if f.kind == "rider" and absf(f.pos.x) > NEAR:
		pace *= 2.2
	pace *= haste * (1.0 - 0.2 * f.tired) / (1.0 + (1.6 if f.kind == "rider" else 0.3) * land.forest(here))
	if land.fences.has(here):
		pace *= 0.4   # own people climb over
	for kind: String in ["spear", "rider"]:
		var room: float = (float(_unit(f).space) + float(Data.units[kind].space)) * 0.5
		for o: Fighter in _up[kind]:
			var gap := f.pos - o.pos
			if o != f and gap.length_squared() < room * room:
				step += gap.normalized() * (1.0 - gap.length() / room) * 1.6 if gap != Vector2.ZERO else Vector2.from_angle(rng.randf() * TAU)
	var move := step.limit_length(1.0) * minf(pace * dt, f.pos.distance_to(next))
	for way: Vector2 in [move, Vector2(move.x, 0), Vector2(0, move.y)]:
		var c := Land.cell(f.pos + way)
		if c == here or not grid.is_point_solid(c) and not (f.kind == "rider" and land.fences.has(c)):
			f.pos += way
			f.speed = way.length() / dt
			break
	if move.length_squared() > 0.0001:
		f.face = f.face.lerp(move.normalized(), 0.35).normalized()
	return false


func _hack(f: Fighter, c: Vector2i) -> void:
	f.face = (Land.centre(c) - f.pos).normalized()
	if f.cool > 0.0:
		return
	f.foe = _nearest(f, "spear", _unit(f).reach + 0.8)
	if f.foe and rng.randf() < float(Data.units.strikes_over_fence):
		_strike(f, false)
		return
	f.cool = _unit(f).seconds
	var left := land.fences[c] - 1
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
	return {"fighters": list, "strength": strength, "phase": phase, "clock": clock, "raging": raging,
		"target": target, "rally": rally, "next_id": next_id, "rng": rng.state}


func restore(d: Dictionary) -> void:
	for key: String in ["strength", "phase", "clock", "raging", "target", "rally", "next_id"]:
		set(key, d[key])
	rng.state = d.rng
	for entry: Dictionary in d.fighters:
		var f := Fighter.new()
		for key: String in entry:
			f.set(key, entry[key])
		fighters.append(f)
	_count()
