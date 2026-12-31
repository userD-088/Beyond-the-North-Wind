class_name Showcase extends RefCounted
## A finished village to look at, for the mood test.

const PLAN := [["house", -14, -4, 3], ["house", -14, 9, 3], ["house", 14, -5, 1], ["house", 14, 8, 1], ["house", -4, -17, 0], ["house", 9, -19, 0], ["house", 0, 20, 2],
	["store", -16, -17, 0], ["bakery", -25, 3, 3], ["smithy", 26, 1, 1], ["woodcutter", 25, 14, 1], ["hunter", -26, -8, 3], ["tower", 21, -20, 0], ["field", -18, 25, 0], ["pier", -6, -40, 0], ["landing", 8, -40, 0]]


static func village(from_seed := 5) -> Village:
	var v := Village.new(from_seed)
	v.stock.wood = 9999
	for p: Array in PLAN:
		var size := Village.size_of(p[0], p[3])
		var c := Land.cell(Village.FIRE + Vector2(p[1], p[2])) - size / 2
		var rot: int = p[3]
		if Data.buildings[p[0]].get("shore", false):
			var place := v.shore_place(p[0], Vector2(p[1], v.land.river_z(p[1]) + v.land.river_half(p[1])))
			c = place[0]
			rot = place[1]
		for y in range(c.y - 1, c.y + size.y + 1):      # a lawn round every house
			for x in range(c.x - 1, c.x + size.x + 1):
				v.land.trees[y * Land.N + x] = Land.Plant.NONE
		if not v.build(p[0], c, rot):
			push_error("showcase: no room for %s: %s" % [p[0], v.why_not(p[0], c, rot)])
	for s in v.sites:
		s.built = 1.0
		if s.type == "house":
			s.fire = 1.0
		elif s.type == "field":
			s.sown = 0.0
			s.ripe = 1.0
		elif s.type != "landing" and s.type != "store" and s.type != "tower":
			s.staffed = true
	v.families = 12
	# a ring of stakes with a gate towards the river and one towards the fields
	var middle := Land.cell(Village.FIRE)
	for y in range(-15, 20):
		for x in range(-17, 18):
			if (absi(x) == 17 or y == -15 or y == 19) and absi(x) > 1 and v.why_not("fence", middle + Vector2i(x, y), 0) == "":
				v.build("fence", middle + Vector2i(x, y))
	return v
