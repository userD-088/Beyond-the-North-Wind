class_name Crown extends RefCounted
## The kingdom: the coronation and how the crown rules, taxes and the pay of the standing army, the faith of the land,
## and how things stand with the realm on the Volga. No graphics; the numbers are in data/crown.json.

const SAVED := ["crowned", "form", "faith", "since", "strict", "kept", "level", "piety", "volga", "settled_in", "judged", "paid"]

var realm: Realm:               # held weakly, the realm owns its crown
	get: return _realm.get_ref()
var crowned := -1               # year of the coronation, -1 = not yet
var form := ""                  # how the kingdom is ruled
var faith := ""                 # "" until it is chosen
var since := -1                 # season of that choice, counted from the beginning
var strict := false             # the old gods are forbidden
var kept := false               # an old place of worship of ours outlived the choice
var level := "none"             # of the taxes
var piety := 0.0                # 0..100
var volga := ""                 # war, trade or pact, "" as long as it is open
var settled_in := -1            # season of the last accounts
var judged := -1                # year of the last election or quarrel over land
var paid := true                # the standing army has had its pay

var _realm: WeakRef


func _init(of: Realm) -> void:
	_realm = weakref(of)


var _wait := 0.0

func tick(dt: float) -> void:
	_wait += dt
	if realm.age < 4 or _wait < 1.0:
		return
	piety = move_toward(piety, devotion(), _wait / 60.0 * 8.0)
	_wait = 0.0
	if settled_in != realm.season_count():
		settled_in = realm.season_count()
		_settle_accounts()


# --- the crown ------------------------------------------------------------------

func why_not_crown() -> String:
	if realm.age < 4:
		return "crown.why.age"
	return "" if realm.home().can_pay(Data.crown.coronation) else "crown.why.goods"


## The purple is put on, and with it somebody has to say what a king is here.
func be_crowned(how: String) -> bool:
	if crowned >= 0 or why_not_crown() != "":
		return false
	realm.home().pay(Data.crown.coronation, 1.0, "feast")
	crowned = realm.year()
	judged = crowned
	form = how
	realm.fame += 20.0
	for t in realm.towns:
		t.celebrate(20.0)
	realm._sum()
	_say("crowned", {"form": "crown." + how})
	return true


func new_year() -> void:
	if realm.age < 4:
		return
	if realm.deeds.has("goldpalace"):
		realm.fame += 10.0
	if realm.deeds.has("minster"):
		for good: String in ["horse", "mail", "sword"]:
			realm.home().gain(good, 5, "gift")
	if faith != "":
		var way: Dictionary = Data.crown.faiths[faith]
		if way.friend != "" and realm.relations[way.friend] < 90.0:
			realm._warm(way.friend, 4.0 + piety * 0.06)
		for people: String in way.foes:
			if realm.relations[people] > -50.0:
				realm._warm(people, -5.0)
	if form == "republic" and realm.year() - judged >= int(Data.crown.election.years):
		_elect()
	elif form == "league" and realm.year() - judged >= int(Data.crown.quarrel.years) and realm.power("heir") <= 0.0:
		_quarrel()


## The merchants chose their king, and they can choose another one.
func _elect() -> void:
	judged = realm.year()
	if (realm.court.loyal("trade") + realm.court.loyal("craft")) * 0.5 >= float(Data.crown.election.mood):
		realm.fame += 6.0
		_say("election_won")
		return
	realm.fame = maxf(realm.fame - float(Data.crown.election.fame), 0.0)
	realm.court.offices.clear()
	realm.court.heart.clear()
	_say("election_lost")


## Princes who are brothers count their towns.
func _quarrel() -> void:
	judged = realm.year()
	var least: Village = null
	for t in realm.towns.slice(1):
		if least == null or t.loyalty < least.loyalty:
			least = t
	if least:
		least.please(-float(Data.crown.quarrel.loyalty))
	realm.court.touch("boyars", -8.0)
	_say("quarrel", {"town": least.town_name() if least else realm.home().town_name()})


# --- taxes ------------------------------------------------------------------------

func minted() -> bool:
	return realm.towns.any(func(t: Village) -> bool: return t.has("mint"))


## What a season brings at this level: coins as soon as a mint strikes them.
func income(at := level) -> Dictionary:
	var rules: Dictionary = Data.crown.taxes
	var sum: float = realm.families() * float(rules.per_family) * float(rules.levels[at][0]) * (1.0 + realm.power("dues"))
	if sum <= 0.0:
		return {}
	return {"coin": roundi(sum * (1.0 + float(rules.minted)))} if minted() else {"silver": roundi(sum)}


func set_taxes(to: String) -> bool:
	if not realm.known.has("taxes"):
		return false
	level = to
	realm._sum()
	return true


## How many of this town's warriors live from their pay, so that no workshop misses them.
func standing(v: Village) -> int:
	return v.count("barracks") * int(Data.crown.standing.men) if paid and realm.power("standing") > 0.0 else 0


func pay_due() -> int:
	return realm.towns.reduce(func(sum: int, t: Village) -> int: return sum + t.count("barracks"), 0) * int(Data.crown.standing.pay) if realm.power("standing") > 0.0 else 0


func _settle_accounts() -> void:
	var home := realm.home()
	var brings := income()
	for good: String in brings:
		home.gain(good, brings[good], "court")
	if level != "none" and home.season() == Village.WINTER:       # nobody has to ride out for the dues of the tribes any more
		for plot: String in realm.abroad.tribes:
			if realm.abroad.tribes[plot].bond != "":
				for good: String in Abroad.folk(plot).pays:
					home.gain(good, int(Abroad.folk(plot).pays[good]), "court")
	var due := pay_due()
	var was := paid
	paid = home.stock.coin + home.stock.silver >= due
	if paid:
		var coins := mini(home.stock.coin, due)
		home.use("coin", coins, "army")
		home.use("silver", due - coins, "army")
	elif was:
		_say("no_pay")


# --- faith --------------------------------------------------------------------------

func converted() -> bool:
	return faith not in ["", "old"]


func why_not_believe() -> String:
	if faith != "":
		return "faith.why.done"
	return "" if realm.known.has("faith_talks") else "faith.why.talks"


## Five envoys have spoken, and one way is taken for good.
func believe(how: String) -> bool:
	if why_not_believe() != "":
		return false
	faith = how
	since = realm.season_count()
	strict = converted()
	kept = realm.towns.any(func(t: Village) -> bool: return t.has("idol") or t.has("temple"))
	for people: String in Data.crown.faiths[how].relations:
		realm._warm(people, float(Data.crown.faiths[how].relations[people]))
	for good: String in Data.crown.faiths[how].gift:      # what the first house of worship cannot do without
		realm.home().gain(good, int(Data.crown.faiths[how].gift[good]), "gift")
	if converted():
		realm.patron = ""
		realm.court.touch("priests", -12.0)
		realm.omens.go_out()
	else:
		realm.court.touch("priests", 14.0)
	for i in realm.masters.size():           # nobody goes on with what belongs to another way
		if realm.masters[i] != "" and realm.why_not_learn(realm.masters[i]) != "":
			realm.masters[i] = ""
	for t in realm.towns:
		t.celebrate(16.0)
	realm.deeds.faith = true
	realm._sum()
	_say("believed." + how)
	return true


## The old gods beside the new faith, or not at all.
func tolerate(on: bool) -> bool:
	if not converted() or on and not realm.known.has("double_faith"):
		return false
	strict = not on
	realm.court.touch("priests", 10.0 if on else -10.0)
	realm.court.touch("clergy", -8.0 if on else 8.0)
	realm._sum()
	_say("tolerated" if on else "forbidden")
	return true


## How much the old gods still give: all of it and more to those who kept them, half beside another faith, nothing where they are forbidden.
func old_gods() -> float:
	if faith == "old":
		return 2.0 if realm.deeds.has("greattemple") else 1.5
	return 1.0 if faith == "" else (0.0 if strict else 0.5)


## The kind of house in which this faith prays.
func house() -> String:
	return Data.crown.faiths[faith].house if faith != "" else "temple"


## For how many families of a town there is room in its houses of worship.
func seats(v: Village) -> int:
	return v.count(house()) * int(Data.crown.worship.families) + (v.count(Data.crown.faiths[faith].great) if faith != "" else 0) * int(Data.crown.worship.great)


## Where the piety of the whole realm is heading.
func devotion() -> float:
	if faith == "":
		return 0.0
	var room: int = realm.towns.reduce(func(sum: int, t: Village) -> int: return sum + mini(seats(t), t.families), 0)
	var houses: int = realm.towns.reduce(func(sum: int, t: Village) -> int: return sum + t.count("monastery") + 2 * int(t.has(Data.crown.faiths[faith].great)), 0)
	return minf(75.0 * room / maxf(realm.families(), 1.0) + houses * 12.0, 100.0)


# --- the realm on the Volga ----------------------------------------------------------

func why_not_volga(how: String) -> String:
	if volga != "":
		return "volga.why.done"
	if faith == "":
		return "volga.why.faith"
	if how == "war":
		if faith == "islam":
			return "volga.why.brothers"
		return "" if realm.can_march(realm.home()) else "why.journey.men"
	var def: Dictionary = Data.crown.volga[how]
	if realm.relations.bulgars < float(def.get("relation", -100.0)):
		return "volga.why.trust"
	return "" if realm.home().can_pay(def.cost) else "volga.why.goods"


## War is decided in the field, the other two at a table.
func settle_volga(how: String) -> bool:
	if why_not_volga(how) != "":
		return false
	if how == "war":
		realm.march(realm.home(), "bulgars")
		return true
	realm.home().pay(Data.crown.volga[how].cost, 1.0, "gift")
	realm._warm("bulgars", 20.0)
	_end_volga(how)
	return true


func volga_beaten() -> void:
	for good: String in Data.crown.volga_loot:
		realm.home().gain(good, int(Data.crown.volga_loot[good]), "loot")
	realm.relations.bulgars = -60.0
	realm.pacts.get_or_add("bulgars", {}).calm = realm.year() + 6
	_end_volga("war")


func _end_volga(how: String) -> void:
	volga = how
	realm.deeds.volga = true
	realm._sum()
	_say("volga." + how)


# --- what it all adds -------------------------------------------------------------------

## [what it adds, how much of it], like Court.gives().
func gives() -> Array:
	var list := []
	if form != "":
		list.append([Data.crown.forms[form].gives, 1.0])
	if level != "none":
		list.append([{"mood": float(Data.crown.taxes.levels[level][1])}, 1.0])
	if faith != "":
		list.append([Data.crown.faiths[faith].gives, 1.0])
		list.append([Data.crown.piety, piety / 100.0])
		if converted():
			list.append([Data.crown.strict if strict else Data.crown.tolerant, 1.0])
	if volga != "":
		list.append([Data.crown.volga[volga].gives, 1.0])
	return list


func _say(key: String, args := {}) -> void:
	realm.said.emit(key, args, Vector2.INF)


# --- saving --------------------------------------------------------------------------------

func save() -> Dictionary:
	var d := {}
	for key: String in SAVED:
		d[key] = get(key)
	return d


func restore(d: Dictionary) -> void:
	for key: String in SAVED:
		if d.has(key):
			set(key, d[key])
