class_name Trial extends RefCounted
## What an old place asks of those who come there: to keep the fires alight through the shortest night, to catch a dragon alive,
## or to carry the fire of their own hearth up a mountain.
## Nobody dies of it. Whoever fails goes home and may come again.

signal gusted                              # the wind has got at some of the fires
signal bitten(at: Vector2)
signal netted(band: int)
signal torn(band: int)                     # a net has slid off or given way

const SAVED := ["state", "clock", "led", "fires", "keepers", "calls", "gust", "pos", "face", "nets", "ready", "aim", "stalk", "lying", "cool", "mind", "prey"]

var village: Village:                      # held weakly, the village owns the trial
	get: return _village.get_ref()
var kind := ""                             # "watch", "hunt", "torch" or one that has a class of its own
var rules := {}
var state := ""                            # "" as long as it lasts, then "won" or "lost"
var clock := 0.0
var led := false                           # somebody who knows how gives the orders

# the watch: fires in a ring round the stone, and those who walk along the ring from one to the next
var fires := PackedFloat32Array()          # seconds each of them will still burn
var keepers: Array[Dictionary] = []        # {"turn": where on the ring, "goes": fire or -1, "work": seconds, "speed"}
var calls: Array[int] = []                 # fires somebody shall go to next
var gust := 0.0                            # seconds until the next one

# the hunt: four warbands with a net each, a sled with more nets, and the beast
var pos := Vector2.ZERO
var face := Vector2.DOWN
var speed := 0.0
var nets := {}                             # warband -> seconds its net will hold
var ready: Array[bool] = []                # who has a net to throw
var aim := PackedFloat32Array()            # seconds a warband has stood right for it, or at the sled
var stalk := {}                            # warbands that keep behind it on their own
var lying := {}                            # fighter id -> seconds until they are on their feet again
var cool := 0.0
var mind := 0.0                            # seconds until it looks for somebody else
var prey := -1

var _village: WeakRef


static func make(of: Village, what: String) -> Trial:
	match what:
		"song": return Song.new(of, what)
		"trek": return Trek.new(of, what)
		"wind": return Wind.new(of, what)
	return Trial.new(of, what)


func _init(of: Village, what: String) -> void:
	_village = weakref(of)
	kind = what
	rules = Data.rules[what]


## The middle of it all: the hill of the stone, or the bog behind the lake.
func ground() -> Vector2:
	return village.land.hill if kind == "watch" else village.land.lake + Vector2(0, 82)


func begin() -> void:
	if kind == "watch":
		for i in int(rules.fires):
			fires.append(village.battle.rng.randf_range(rules.burns[0], rules.burns[1]))
		for i in int(rules.keepers):
			keepers.append({"turn": TAU * i / float(rules.keepers), "goes": -1, "work": 0.0, "speed": 0.0})
		gust = rules.gusts[0]
	elif kind == "hunt":
		pos = ground() + Vector2(0, -26)
		aim.resize(int(rules.bands))
		for b in int(rules.bands):
			ready.append(true)
			for p in Battle.cluster(sled() + Vector2((b - 1.5) * 7.0, -5.0), int(rules.heads)):
				village.battle.enlist("spear", p).face = (pos - p).normalized()
	_set_sun()


func tick(dt: float) -> void:
	if state == "":
		clock += dt
		_set_sun()
		if led and fmod(clock, 1.0) < dt:
			let_captain_lead()
		match kind:
			"watch": _watch(dt)
			"hunt": _hunt(dt)
	elif kind == "hunt":
		village.battle.tick(dt)
		speed = 0.0


## The light goes through the hours of the night, or from the afternoon to the dusk, while the trial lasts.
func _set_sun() -> void:
	var hours: Array = rules.minutes[village.season()] if kind == "torch" else rules.minutes      # the mountain can be climbed on any evening of the year; those of spring and summer are alike
	village.time = village.year() * Village.season_start(4) + lerpf(hours[0], hours[1], clampf(clock / float(rules.seconds), 0.0, 1.0)) * 60.0


## The torches set out for the top.
func carry_up() -> void:
	if kind == "torch" and state == "":
		_end("won")


func _end(how: String) -> void:
	state = how
	if how == "won":
		village.realm.reveal(village.quest)
	else:
		village.said.emit("missed." + village.quest, {}, Vector2.INF)


# --- the watch ---------------------------------------------------------------

func turn_of(i: int) -> float:
	return TAU * (i + 0.5) / float(rules.fires)


func on_ring(turn: float, more := 0.0) -> Vector2:
	return village.land.hill + Vector2.from_angle(turn) * (float(rules.metres) + more)


## The way the water takes from the foot of the stone: over the flat top, then down the steepest way until it is in the river or gets lost.
func brook() -> PackedVector2Array:
	var land := village.land
	var out := (village.foot_of_hill() - land.hill).normalized()
	var p := land.hill + out.orthogonal() * 4.35 + out * 2.2
	var way := (out.orthogonal() + out * 0.45).normalized()
	var line := PackedVector2Array()
	for i in 170:
		line.append(p)
		if land.shore(p.x, p.y) < 0.3:
			break
		way = way.rotated(0.075 * sin(i * 0.41) * cos(i * 0.13))
		if p.distance_to(land.hill) > 22.0:
			var down := Vector2(land.shape(p.x - 1.5, p.y) - land.shape(p.x + 1.5, p.y), land.shape(p.x, p.y - 1.5) - land.shape(p.x, p.y + 1.5)) / 3.0
			way = (way + down.limit_length(0.25) * 1.3).normalized()
		p += way * 0.8
	return line


func burning() -> int:
	return Array(fires).filter(func(left: float) -> bool: return left > 0.0).size()


## Sends somebody to a fire. True if there is a reason to.
func call_to(i: int) -> bool:
	if state != "" or i in calls or keepers.any(func(k: Dictionary) -> bool: return k.goes == i) or fires[i] > float(rules.burns[1]):
		return false
	calls.append(i)
	return true


func _watch(dt: float) -> void:
	for i in fires.size():
		fires[i] = maxf(fires[i] - dt, 0.0)
	var late := clock / float(rules.seconds)
	gust -= dt
	if gust <= 0.0:
		gust = lerpf(rules.gusts[0], rules.gusts[1], late)
		for n in 1 + int(late * 2.99):
			var i := village.battle.rng.randi() % fires.size()
			fires[i] = minf(fires[i], float(rules.flickers))
		gusted.emit()
	for i: int in calls.duplicate():      # whoever is free and nearest goes
		var free := keepers.filter(func(k: Dictionary) -> bool: return k.goes < 0)
		if free.is_empty():
			break
		free.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(angle_difference(a.turn, turn_of(i))) < absf(angle_difference(b.turn, turn_of(i))))
		free[0].goes = i
		free[0].work = rules.lights
		calls.erase(i)
	for k in keepers:
		k.speed = 0.0
		if k.goes < 0:
			continue
		var way := angle_difference(k.turn, turn_of(k.goes))
		if absf(way) > 0.05:
			var step := minf(float(rules.speed) / float(rules.metres) * dt, absf(way))
			k.turn = fposmod(k.turn + step * signf(way), TAU)
			k.speed = rules.speed * signf(way)
			continue
		k.work -= dt
		if k.work <= 0.0:
			fires[k.goes] = float(rules.burns[1]) + 4.0
			k.goes = -1
	if burning() < int(rules.least):
		_end("lost")
	elif clock >= float(rules.seconds):
		_end("won")


# --- the hunt ----------------------------------------------------------------

func sled() -> Vector2:
	return ground() + Vector2(0, 26)


func band_of(f: Battle.Fighter) -> int:
	return f.id / int(rules.heads)


## Those of a warband who are on their feet.
func band(b: int) -> Array[Battle.Fighter]:
	return village.battle.men().filter(func(f: Battle.Fighter) -> bool: return band_of(f) == b and f.order != Battle.Order.FLEE)


static func middle(men: Array[Battle.Fighter]) -> Vector2:
	return men.reduce(func(sum: Vector2, f: Battle.Fighter) -> Vector2: return sum + f.pos, Vector2.ZERO) / maxf(men.size(), 1.0)


## From now on these warbands creep up from behind and stay there.
func creep_up(men: Array[Battle.Fighter]) -> void:
	for f in men:
		stalk[band_of(f)] = 0.0


## Any other order ends that.
func leave_off(men: Array[Battle.Fighter]) -> void:
	for f in men:
		stalk.erase(band_of(f))


func _hunt(dt: float) -> void:
	var battle := village.battle
	battle.tick(dt)
	for f in battle.fighters:
		if lying.has(f.id):
			lying[f.id] -= dt
			if lying[f.id] <= 0.0:
				lying.erase(f.id)
				f.down = -1.0
				battle._count()
				var others := band(band_of(f)).filter(func(o: Battle.Fighter) -> bool: return o != f)
				if not others.is_empty():       # back to the others, wherever they have got to
					battle.order_move([f] as Array[Battle.Fighter], [others[0].goal if others[0].order == Battle.Order.MOVE else others[0].pos] as Array[Vector2])
	var slow := 1.0 - float(rules.net_slows) * nets.size()
	_move_beast(battle, dt, slow)
	for f in battle.men():
		var off := f.pos - pos
		if off.length() < 2.6:
			f.pos = pos + off.normalized() * 2.6
	for b in ready.size():
		_with_net(b, dt)
	for b: int in stalk:
		stalk[b] -= dt
		if stalk[b] <= 0.0:
			stalk[b] = 0.6
			var side := (b - 1.5) * 0.55
			battle.order_move(band(b), Battle.cluster(pos - face.rotated(side) * 7.4, int(rules.heads)), face.rotated(side))
	if nets.size() == ready.size():
		_end("won")
	elif clock >= float(rules.seconds):
		_end("lost")


## It keeps to one of them for a while, rather to somebody before its heads than behind them, and throws down whoever it reaches.
func _move_beast(battle: Battle, dt: float, slow: float) -> void:
	var men := battle.men().filter(func(f: Battle.Fighter) -> bool: return f.order != Battle.Order.FLEE)
	speed = 0.0
	cool -= dt
	mind -= dt
	var hunted := men.filter(func(f: Battle.Fighter) -> bool: return f.id == prey)
	if hunted.is_empty() or mind <= 0.0:
		var best := INF
		for f: Battle.Fighter in men:
			var cost := f.pos.distance_to(pos) + 4.0 * absf(face.angle_to(f.pos - pos))
			if cost < best:
				best = cost
				prey = f.id
				hunted = [f]
		mind = rules.mind
	if hunted.is_empty():
		return
	var to: Vector2 = hunted[0].pos - pos
	var off := face.angle_to(to)
	face = face.rotated(clampf(off, -float(rules.turn) * slow * dt, float(rules.turn) * slow * dt))
	if to.length() > float(rules.bites) * 0.8 and absf(off) < 1.0:
		var next := pos + face * float(rules.speed) * slow * dt
		if next.distance_to(ground()) < float(rules.roams):
			pos = next
			speed = float(rules.speed) * slow
	# three heads in front, and behind it a tail
	var before := men.filter(func(f: Battle.Fighter) -> bool: return f.pos.distance_to(pos) < float(rules.bites) and absf(absf(face.angle_to(f.pos - pos)) - PI / 2) > 0.7)
	if cool <= 0.0 and not before.is_empty():
		cool = float(rules.bite_seconds) / slow
		for f: Battle.Fighter in before.slice(0, 3):
			var away := f.pos + (f.pos - pos).normalized() * 2.4
			if not village.land.walkers.is_point_solid(Land.cell(away)):
				f.pos = away
			f.down = 0.0
			lying[f.id] = float(rules.lies)
		battle._count()
		bitten.emit(before[0].pos)


## A warband throws its net from the side or from behind and has to hold the ropes. If it loses it, there are more at the sled.
## The more it is entangled already, the surer the next one.
func _with_net(b: int, dt: float) -> void:
	var them := band(b)
	var enough := them.size() * 2 >= int(rules.heads)
	var mid := middle(them)
	var near := mid.distance_to(pos)
	if nets.has(b):
		nets[b] -= dt
		if nets[b] <= 0.0 or not enough or near > float(rules.rope):
			nets.erase(b)
			ready[b] = false
			torn.emit(b)
	elif enough and (near < float(rules.throws) and absf(face.angle_to(mid - pos)) > 1.15 if ready[b] else mid.distance_to(sled()) < 9.0):
		aim[b] += dt
		if aim[b] >= float(rules.net_seconds if ready[b] else rules.fetch_seconds):
			aim[b] = 0.0
			if not ready[b]:
				ready[b] = true
			elif village.battle.rng.randf() < float(rules.catches) + 0.12 * nets.size():
				nets[b] = float(rules.holds)
				netted.emit(b)
			else:
				ready[b] = false
				torn.emit(b)
	else:
		aim[b] = 0.0


# --- somebody who knows how --------------------------------------------------

## The helper of the cosy mode: sees to the fire that needs it most, or lets one warband lure the beast while the others creep up.
func let_captain_lead() -> void:
	if kind == "watch":
		var worst := -1
		for i in fires.size():
			if fires[i] < float(rules.flickers) * 1.6 and i not in calls and not keepers.any(func(k: Dictionary) -> bool: return k.goes == i) and (worst < 0 or fires[i] < fires[worst]):
				worst = i
		if worst >= 0:
			call_to(worst)
		return
	var bait := -1
	var best := INF
	for b in ready.size():      # whoever it goes for leads it round in a circle
		var them := band(b)
		if them.is_empty():
			continue
		if not nets.has(b) and not ready[b]:
			stalk.erase(b)
			village.battle.order_move(them, Battle.cluster(sled(), them.size()))
			continue
		var d := middle(them).distance_to(pos) + 5.0 * absf(face.angle_to(middle(them) - pos)) + (20.0 if nets.has(b) else 0.0)
		if d < best:
			best = d
			bait = b
	for b in ready.size():
		var them := band(b)
		if them.is_empty() or not nets.has(b) and not ready[b]:
			continue
		if b == bait and nets.size() < ready.size() - 1:
			stalk.erase(b)
			var out := (pos - ground()).limit_length(1.0)
			var to := pos + face.rotated(0.7 if out.cross(face) < 0.0 else -0.7) * 13.0
			village.battle.order_move(them, Battle.cluster(ground() + (to - ground()).limit_length(float(rules.roams) - 4.0), them.size()))
		elif not stalk.has(b):
			stalk[b] = 0.0


# --- saving ------------------------------------------------------------------

func _kept() -> Array:
	return SAVED


func save() -> Dictionary:
	var d := {"kind": kind}
	for key: String in _kept():
		d[key] = get(key)
	return d


static func restore(of: Village, d: Dictionary) -> Trial:
	var t := make(of, d.kind)
	for key: String in t._kept():
		if t.get(key) is Array:
			(t.get(key) as Array).assign(d[key])
		else:
			t.set(key, d[key])
	t.settle()
	return t


## Makes the land ready for it, whenever it is shown.
func settle() -> void:
	pass
