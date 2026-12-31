class_name Advice extends RefCounted
## What the elders say: always the one thing that matters most right now. New players learn the game from this.

## {"key": text key without "advice.", "type": building to place, "site": workshop to staff or to leave}
static func of(v: Village) -> Dictionary:
	var minute := v.time / 60.0
	var season := v.season()
	if v.battle.raiding():
		return _in_battle(v)
	if v.under_arms():
		return _on_guard(v)
	for s in v.sites:
		if s.staffed and s.built >= 1.0 and s.note in ["no_trees", "harvested", "growing", "too_late", "winter"] and _wants_hands(v):
			return {"key": "leave", "site": s.id}
	var idle := _unstaffed(v)
	if idle >= 0 and v.free_families() > 0:
		return {"key": "staff", "site": idle}
	if v.want.food > 0.0 and not _planned(v, "pier"):
		return {"key": "pier", "type": "pier"}
	# the plan of a careful village, in the order that has proved itself
	var plan := [["woodcutter", 1, "woodcutter"], ["woodcutter", 2, "woodcutter2"], ["pier", 1, "pier"], ["woodcutter", 3, "woodcutter2"], ["hunter", 1, "hunter"], ["house", 2, "house"], ["field", 1, "field"],
		["house", 3, "house"], ["landing", 1, "landing"], ["house", 4, "house2"], ["smithy", 1, "smithy"], ["bakery", 1, "bakery"], ["store", 1, "store"], ["tower", 1, "tower"]]
	for p: Array in plan:
		if _planned_count(v, p[0]) >= int(p[1]):
			continue
		if p[0] == "field" and minute > 8.5 or p[0] == "landing" and minute > 9.4 or p[0] == "bakery" and season == Village.WINTER and v.stock.rye == 0 \
				or p[0] == "hunter" and minute > 9.5 or p[0] == "smithy" and v.done.has("trader_left") and v.stock.iron == 0 or p[0] == "house" and v.homes() >= v.families and season >= Village.AUTUMN:
			continue
		return {"key": p[2], "type": p[0]} if v.stock.wood >= int(Data.buildings[p[0]].cost) else {"key": "wait_wood", "type": p[0]}
	if not v.done.has("raid"):
		if v.land.frozen and v.land.holes.is_empty() and v.chop.is_empty():
			return {"key": "chop"}
		if v.land.fences.size() < 20:
			return {"key": "fence", "type": "fence"}
		if v.path_known() and v.battle.open_road():
			return {"key": "fence_gap", "type": "fence"}
		if v.time > v.raid_at - 50.0 and not v.has("tower"):
			return {"key": "muster"}
	if season == Village.WINTER and v.stock.wood < v.families * (20.0 - minute):
		return {"key": "firewood"}
	return {"key": "after_raid" if v.done.has("raid") else ("calm_winter" if season == Village.WINTER else "calm")}


static func _in_battle(v: Village) -> Dictionary:
	if v.battle.alive("spear").is_empty():
		return {"key": "no_spears"} if v.battle.alive("archer").is_empty() else {"key": "archers_only"}
	if v.battle.rally > 0.0:
		return {"key": "fleeing"}
	if v.battle.phase in ["flee", "leave"]:
		return {"key": "driven_off"}
	if v.battle.alive("spear").any(func(f: Battle.Fighter) -> bool: return f.order == Battle.Order.HOLD):
		return {"key": "holding"}
	return {"key": "hold"}


static func _on_guard(v: Village) -> Dictionary:
	if v.battle.alive("spear").any(func(f: Battle.Fighter) -> bool: return f.brace or f.order == Battle.Order.HOLD):
		return {"key": "ready"}
	return {"key": "line"}


static func _planned_count(v: Village, type: String) -> int:
	return v.sites.reduce(func(sum: int, s: Dictionary) -> int: return sum + int(s.type == type), 0)


static func _planned(v: Village, type: String) -> bool:
	return _planned_count(v, type) > 0


static func _wants_hands(v: Village) -> bool:
	return v.free_families() == 0 and _unstaffed(v) >= 0


## The workshop that would gain most from a free family, -1 if none does.
static func _unstaffed(v: Village) -> int:
	for type: String in ["pier", "woodcutter", "field", "smithy", "bakery", "hunter"]:
		for s in v.sites:
			if s.type != type or s.staffed or s.built < 1.0:
				continue
			match type:
				"field":
					if s.sown >= 0.0 and v.season() < Village.AUTUMN or v.season() == Village.WINTER or s.sown < 0.0 and v.season() == Village.AUTUMN:
						continue
				"smithy":
					if v.stock.iron == 0:
						continue
				"bakery":
					if v.stock.rye == 0:
						continue
				"hunter":
					if v.done.has("trader_here"):
						continue
			return s.id
	return -1
