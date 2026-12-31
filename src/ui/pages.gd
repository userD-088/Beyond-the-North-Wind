class_name Pages extends Control
## The large pages about the whole people, written on embroidered linen: goals, inventions, assembly, gods, neighbours, the map of the realm and the stores.
## The game waits while one of them is open.

const BRANCHES := ["field", "wild", "kitchen", "craft", "metal", "build", "ways", "tactics", "arms", "law", "lore", "healing", "faith", "old"]
const OFFERINGS := ["honey", "mead", "meat", "bread", "smoked", "linen", "candle", "jewel", "amber", "silver"]
const ESTATE_COLORS := {"farm": Color(0.28, 0.45, 0.12), "craft": Color(0.64, 0.37, 0.06), "war": Color(0.62, 0.15, 0.10), "trade": Color(0.10, 0.36, 0.56)}
const TROUGH := Color(0.24, 0.15, 0.08, 0.34)
const ALONE := ["age", "year", "field", "finish"]     # pages without the row of tabs
const SIGNS := {"perun": "axe", "weles": "horn", "mokosch": "wool", "daschbog": "loyalty", "stribog": "banner", "swarog": "tools"}

var play: Play
var realm: Realm
var village: Village
var page := ""

var _frame := PanelContainer.new()
var _inside := VBoxContainer.new()
var _chosen := ""          # the invention or the place whose details are shown
var _treat := false


## Four estates side by side, each as wide as it has families, filled as far as it says yes; the line marks the half.
class Votes extends Control:
	var list := {}
	var yes := 0.0

	func _init(of: Dictionary, share: float) -> void:
		list = of
		yes = share
		custom_minimum_size = Vector2(120, 34)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_PASS
		var lines: Array[String] = []
		for e: String in list:
			lines.append("%s: %d %%" % [Game.tr("estate." + e), list[e][1] * 100.0])
		tooltip_text = "\n".join(lines)

	func _draw() -> void:
		var all := 0.0
		for e: String in list:
			all += list[e][0]
		var x := 0.0
		for e: String in list:
			var w: float = size.x * list[e][0] / all
			draw_rect(Rect2(x, 0, w - 2, 12), Color(ESTATE_COLORS[e], 0.25))
			draw_rect(Rect2(x, 0, (w - 2) * list[e][1], 12), ESTATE_COLORS[e])
			x += w
		draw_rect(Rect2(0, 18, size.x, 12), TROUGH)
		draw_rect(Rect2(0, 18, size.x * yes, 12), Look.LEAF if yes > 0.5 else Look.BLOOD)
		var spread := float(Data.rules.vote_spread)
		var low := maxf(yes - spread, 0.0) * size.x
		draw_rect(Rect2(low, 18, minf(yes + spread, 1.0) * size.x - low, 12), Color(1, 0.95, 0.8, 0.42))
		draw_line(Vector2(size.x * 0.5, 15), Vector2(size.x * 0.5, 33), Look.INK, 2.0)


## From -100 to 100, red to the left and green to the right of the middle.
class Balance extends Control:
	var value := 0.0

	func _init(v: float) -> void:
		value = v
		custom_minimum_size = Vector2(150, 12)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var half := size.x * 0.5
		draw_rect(Rect2(Vector2.ZERO, size), TROUGH)
		var w := half * value / 100.0
		draw_rect(Rect2(half + minf(w, 0.0), 1, absf(w), size.y - 2), Look.LEAF if value >= 0.0 else Look.BLOOD)
		draw_line(Vector2(half, 0), Vector2(half, size.y), Look.INK, 2.0)


func _init(of: Play, what: String) -> void:
	play = of
	realm = of.realm
	village = of.village
	page = what


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Look.paper()
	var dark := ColorRect.new()
	dark.color = Color(0.03, 0.04, 0.09, 0.66)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	add_child(_frame)
	_frame.add_child(_inside)
	_inside.add_theme_constant_override("separation", 12)
	open(page)


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo():
		if e.keycode == KEY_ESCAPE and page not in ALONE:
			play.close_menu()
		elif e.keycode >= KEY_F1 and e.keycode <= KEY_F4 and page not in ALONE:
			open(["learn", "thing", "talk", "realm"][e.keycode - KEY_F1])
		get_viewport().set_input_as_handled()


func open(what: String) -> void:
	page = what
	for c in _inside.get_children():
		_inside.remove_child(c)
		c.queue_free()
	var alone := page in ALONE
	if not alone:
		_inside.add_child(_tabs())
	var body: Control = call("_" + what)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inside.add_child(body)
	if alone:
		_frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		_frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	else:
		_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 26)


func _again() -> void:
	Sound.ui("click")
	open(page)


func _tabs() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for p: String in Hud.PAGES:
		var b := Look.button(tr("page." + p), func() -> void:
			Sound.ui("click")
			open(p), Hud._wrap(tr("page.%s.d" % p)))
		b.toggle_mode = true
		b.set_pressed_no_signal(p == page)
		b.icon = load("res://assets/icons/%s.png" % Hud.PAGES[p])
		b.add_theme_constant_override("icon_max_width", 30)
		row.add_child(b)
	row.add_child(_gap())
	row.add_child(Look.button(tr("page.close"), play.close_menu, "Esc"))
	return row


# --- small building blocks ---------------------------------------------------

static func _gap() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func _scroll(inside: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(inside)
	return s


static func _card(inside: Control, bright := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Look.patch("patch_bright" if bright else "patch"))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(inside)
	return p


static func _grid(columns: int, cards: Array) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	for c: Control in cards:
		g.add_child(c)
	return g


static func _icons(goods: Array, size := 26.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	for good: String in goods:
		var i := Look.icon(good, size)
		i.mouse_filter = Control.MOUSE_FILTER_PASS
		i.tooltip_text = Game.tr("good." + good)
		row.add_child(i)
	return row


static func _wide(l: Label) -> Label:
	l.custom_minimum_size.x = 0
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## A button with a price in goods on it.
func _buy(text: String, good: String, pieces: int, action: Callable, tip := "") -> Button:
	var b := Look.button(text + ("  " if text != "" else "") + str(pieces), func() -> void:
		action.call()
		_again(), tip if tip != "" else tr("good." + good))
	b.icon = load("res://assets/icons/%s.png" % good)
	b.add_theme_constant_override("icon_max_width", 26)
	b.disabled = village.stock[good] < pieces if village else true
	return b


# --- goals -------------------------------------------------------------------

func _goals() -> Control:
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left.add_child(Look.title(tr("age.%d" % realm.age), 32))
	left.add_child(_wide(Look.note(tr("age.%d.d" % realm.age), 0, 20)))
	left.add_child(HSeparator.new())
	left.add_child(Look.label(tr("goals.title.%d" % realm.age), 21, Look.RUST, true))
	if realm.age == 1:
		for s: Array in realm.steps():
			left.add_child(_step(Game.say("goal." + s[0], {"now": s[1], "need": s[2]}), s[1] >= s[2], tr("goal.%s.d" % s[0])))
		var b := Look.button(tr("goals.elect"), func() -> void: realm.elect())
		b.disabled = not realm.can_elect()
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.add_theme_font_size_override("font_size", 24)
		left.add_child(b)
	else:
		for g: Array in realm.goals():
			left.add_child(_step(tr("goal." + g[0]), g[1], tr("goal.%s.d" % g[0])))
		if realm.all_done():
			var b := Look.button(tr("goals.finish"), func() -> void: open("finish"))
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			left.add_child(b)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.add_child(Look.label(tr("goals.people"), 21, Look.RUST, true))
	for line: Array in [["family", "goals.families", {"n": realm.families(), "towns": realm.towns.size()}], ["idea", "goals.known", {"n": realm.known.size(), "all": Data.inventions.size()}],
			["banner", "goals.fame", {"n": int(realm.fame)}], ["loyalty", "goals.loyalty", {"n": int(realm.home().loyalty)}]]:
		right.add_child(Look.row([Look.icon(line[0], 40), Look.label(Game.say(line[1], line[2]), 20)], 10))
	right.add_child(HSeparator.new())
	right.add_child(Look.label(tr("goals.estates"), 21, Look.RUST, true))
	right.add_child(_estates())
	var both := Look.row([_scroll(left), _scroll(right)], 36)
	return both


func _step(text: String, reached: bool, why: String) -> Control:
	var mark := Look.label("✓" if reached else "•", 26, Look.LEAF if reached else Look.FADED, true)
	mark.custom_minimum_size.x = 26
	var words := Look.column([Look.label(text, 21), _wide(Look.note(why, 0, 17, Look.FADED))], 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return Look.row([mark, words], 8)


## The four estates: how many they are, how they feel and why.
func _estates() -> Control:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	var heads := village.heads()
	for e: String in Village.ESTATES:
		if heads[e] == 0:
			continue
		var parts := village.mood_parts(e)
		var good: Array[String] = []
		var bad: Array[String] = []
		for p: String in parts:
			var n := roundi(parts[p])
			if n != 0 and p != "base":
				(good if n > 0 else bad).append("%s %+d" % [tr("mood." + p), n])
		var bar := Hud.Bar.new(ESTATE_COLORS[e])
		bar.show_value(village.moods[e] / 100.0)
		var inside := Look.column([Look.row([Look.label("%s (%d)" % [tr("estate." + e), heads[e]], 19, ESTATE_COLORS[e], true), bar, Look.label("%d %%" % village.moods[e], 19)], 12)], 3)
		if not good.is_empty():
			inside.add_child(_wide(Look.note(", ".join(good), 0, 17, Look.LEAF)))
		if not bad.is_empty():
			inside.add_child(_wide(Look.note(", ".join(bad), 0, 17, Look.BLOOD)))
		list.add_child(_card(inside))
	return list


# --- inventions --------------------------------------------------------------

func _learn() -> Control:
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 270
	left.add_theme_constant_override("separation", 10)
	left.add_child(Look.title(tr("learn.masters"), 24))
	for i in realm.masters.size():
		var on: String = realm.masters[i]
		var box := Look.column([Look.label(Game.say("learn.master", {"n": i + 1}), 17, Look.FADED), _wide(Look.note(tr("inv." + on) if on != "" else tr("learn.idle"), 0, 20, Look.INK if on != "" else Look.RUST))], 2)
		if on != "":
			var bar := Hud.Bar.new(Look.TURQUOISE)
			bar.show_value(realm.studied.get(on, 0.0) / float(Data.inventions[on].minutes))
			box.add_child(bar)
			box.add_child(Look.label(Game.say("learn.left", {"n": realm.minutes_left(on)}), 16, Look.FADED))
		left.add_child(_card(box, on == ""))
	left.add_child(_wide(Look.note(tr("learn.how"), 0, 17, Look.FADED)))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 7)
	for branch: String in BRANCHES:
		var name := Look.label(tr("branch." + branch), 18, Look.RUST, true)
		name.custom_minimum_size.x = 140
		name.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 5)
		flow.add_theme_constant_override("v_separation", 5)
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for id: String in Data.inventions:
			if Data.inventions[id].branch == branch and int(Data.inventions[id].age) <= realm.age:
				flow.add_child(_invention(id))
		if flow.get_child_count() > 0:
			rows.add_child(Look.row([name, flow], 8))
		else:
			flow.free()
			name.free()
	if realm.age < 2:
		rows.add_child(_wide(Look.note(tr("learn.later"), 0, 17, Look.FADED)))
	return Look.row([left, _scroll(rows), _invention_details()], 18)


func _invention(id: String) -> Button:
	var why := realm.why_not_learn(id)
	var on := realm.master_on(id) >= 0
	var b := Look.button(tr("inv." + id), func() -> void:
		_chosen = id
		_again())
	b.add_theme_font_size_override("font_size", 17)
	# known ones are filled in gold, one being worked on in turquoise, what could be learned stands out, the rest waits
	var back := Color(0.86, 0.66, 0.34) if why == "learn.known" else (Look.SEA.lightened(0.18) if on else (Color(1.0, 0.98, 0.93) if why == "" else Color(0.55, 0.45, 0.33, 0.16)))
	var rim := Look.INK if id == _chosen else (Look.SEA if on else (Color(0.60, 0.40, 0.14) if why == "learn.known" else (Look.RUST if why == "" else Color(Look.INK, 0.16))))
	var ink := Look.CREAM if on else (Look.INK if why in ["", "learn.known"] else Color(Look.FADED, 0.80))
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, Look.flat(back if state == "normal" else back.lightened(0.25), rim, 2 if id == _chosen or why == "" and not on else 1, 6, Vector2(10, 4)))
		b.add_theme_color_override("font_color" if state == "normal" else "font_%s_color" % state, ink)
	b.tooltip_text = Hud._wrap(tr("inv.%s.d" % id))
	return b


func _invention_details() -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 330
	box.add_theme_constant_override("separation", 10)
	if _chosen == "" or not Data.inventions.has(_chosen):
		box.add_child(Look.note(tr("learn.choose"), 330, 19, Look.FADED))
		return box
	var id := _chosen
	var def: Dictionary = Data.inventions[id]
	var why := realm.why_not_learn(id)
	box.add_child(Look.title(tr("inv." + id), 25))
	box.add_child(Look.note(tr("inv.%s.d" % id), 330, 19))
	var builds := Data.buildings.keys().filter(func(t: String) -> bool: return Data.buildings[t].get("needs", "") == id)
	if not builds.is_empty():
		var row := HFlowContainer.new()
		row.custom_minimum_size.x = 330
		for t: String in builds:
			row.add_child(Look.row([Look.icon(t, 46), Look.label(tr("b." + t), 18)], 6))
		box.add_child(row)
	if def.has("after"):
		box.add_child(Look.label(tr("learn.needs"), 18, Look.RUST, true))
		for a: String in def.after:
			box.add_child(Look.label(("✓ " if realm.known.has(a) else "• ") + tr("inv." + a), 18, Look.LEAF if realm.known.has(a) else Look.BLOOD))
	if def.has("from"):
		box.add_child(Look.note(Game.say("learn.taught", {"by": tr("people." + def.from)}), 330, 18, Look.LEAF if realm.friendly(def.from) or realm.known.has(id) else Look.BLOOD))
	if why == "learn.known":
		box.add_child(Look.label(tr(why), 19, Look.LEAF))
	elif why != "":
		box.add_child(Look.note(Game.say(why, {"by": tr("people." + def.get("from", ""))}), 330, 18, Look.BLOOD))
	elif realm.master_on(id) >= 0:
		box.add_child(Look.label(Game.say("learn.left", {"n": realm.minutes_left(id)}), 18, Look.SEA))
	else:
		box.add_child(Look.label(Game.say("learn.takes", {"n": realm.minutes_left(id)}), 18, Look.FADED))
		for i in realm.masters.size():
			var busy: bool = realm.masters[i] != ""
			if busy and "" in realm.masters:
				continue
			var b := Look.button(Game.say("learn.switch" if busy else "learn.start", {"n": i + 1}), func() -> void:
				realm.assign(i, id)
				_again())
			box.add_child(b)
			if not busy:
				break
	return box


# --- the assembly ------------------------------------------------------------

func _thing() -> Control:
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 380
	left.add_theme_constant_override("separation", 10)
	left.add_child(Look.title(tr("vote.title"), 24))
	left.add_child(_wide(Look.note(tr("vote.how"), 0, 18, Look.FADED)))
	left.add_child(Look.label(Game.say("vote.in_force", {"n": realm.laws.size(), "all": realm.law_slots()}), 19, Look.RUST, true))
	for law: String in realm.laws:
		left.add_child(_card(Look.column([Look.label(tr("law." + law), 19), Look.label(Game.say("vote.ends", {"n": ceili((realm.laws[law] - realm.now()) / 60.0)}), 16, Look.FADED)], 0)))
	if realm.laws.is_empty():
		left.add_child(Look.label(tr("vote.none"), 18, Look.FADED))
	left.add_child(Look.label(tr("goals.estates"), 19, Look.RUST, true))
	left.add_child(_estates())
	var why := realm.why_no_vote()
	var cards := []
	for law: String in Data.laws:
		if int(Data.laws[law].age) > realm.age:
			continue
		var yes := realm.yes_share(law, _treat)
		var b := Look.button(tr("vote.propose"), func() -> void:
			realm.propose(law, _treat)
			_treat = false
			_again())
		b.disabled = why != "" or realm.laws.has(law)
		cards.append(_card(Look.column([Look.label(tr("law." + law), 21, Look.RUST, true), _wide(Look.note(tr("law.%s.d" % law), 0, 17)), Votes.new(realm.opinion(law, _treat), yes),
			Look.row([Look.label(Game.say("vote.yes", {"n": int(yes * 100)}), 17, Look.LEAF if yes > 0.5 else Look.BLOOD), _gap(), b])], 7), realm.laws.has(law)))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	if why != "":
		top.add_child(_wide(Look.note(tr(why), 0, 19, Look.BLOOD)))
	elif realm.home().seen.has("mead"):
		var cost: int = realm.treat_cost().mead
		var treat := Look.button(Game.say("vote.treat", {"n": cost}), func() -> void:
			_treat = not _treat
			_again(), Hud._wrap(tr("vote.treat.d")))
		treat.toggle_mode = true
		treat.set_pressed_no_signal(_treat)
		treat.disabled = realm.home().stock.mead < cost
		treat.icon = load("res://assets/icons/mead.png")
		treat.add_theme_constant_override("icon_max_width", 28)
		top.add_child(treat)
	return Look.row([_scroll(left), Look.column([top, _scroll(_grid(2, cards))], 10)].map(func(c: Control) -> Control:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_stretch_ratio = 1.0 if c is ScrollContainer else 2.3
		return c), 22)


# --- gods --------------------------------------------------------------------

func _gods() -> Control:
	var cards := []
	var stand := village.has("idol") or village.has("temple")
	for god: String in Data.gods:
		var bar := Hud.Bar.new(Look.HONEY)
		bar.show_value(realm.favour[god] / 100.0)
		var gifts := HBoxContainer.new()
		gifts.add_theme_constant_override("separation", 6)
		if stand:
			var goods := OFFERINGS.filter(func(g: String) -> bool: return village.stock[g] >= realm.offering_cost(g))
			goods.sort_custom(func(a: String, b: String) -> bool: return village.stock[a] * float(Data.goods[a].worth) > village.stock[b] * float(Data.goods[b].worth))
			for good: String in goods.slice(0, 4):
				gifts.add_child(_buy("", good, realm.offering_cost(good), func() -> void: realm.offer(village, god, good), Game.say("gods.offer", {"what": tr("good." + good)})))
			if goods.is_empty():
				gifts.add_child(Look.label(tr("gods.nothing"), 17, Look.FADED))
		var inside := Look.column([Look.row([Look.icon(SIGNS[god], 52), Look.column([Look.title(tr("god." + god), 24), Look.label(tr("god.%s.of" % god), 17, Look.FADED)], 0)], 12),
			_wide(Look.note(tr("god.%s.d" % god), 0, 18)), Look.row([Look.label(tr("gods.favour"), 17, Look.FADED), bar, Look.label("%d %%" % realm.favour[god], 17)], 10), gifts], 9)
		if god == realm.patron:
			inside.add_child(Look.label(tr("gods.patron"), 19, Look.RUST, true))
		elif realm.known.has("holy_grove"):
			inside.add_child(Look.button(tr("gods.choose"), func() -> void:
				realm.choose_patron(god)
				_again(), Hud._wrap(tr("gods.choose.d"))))
		cards.append(_card(inside, god == realm.patron))
	return Look.column([_wide(Look.note(tr("gods.how" if stand else "gods.no_idol"), 0, 19, Look.INK if stand else Look.BLOOD)), _scroll(_grid(3, cards))], 12)


# --- neighbours --------------------------------------------------------------

func _talk() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	if not realm.demand.is_empty():
		box.add_child(_demand())
	var cards := []
	for people: String in realm.neighbours():
		var def: Dictionary = Data.peoples[people]
		var pact: Dictionary = realm.pacts.get(people, {})
		var state: Array[String] = []
		if pact.get("married", false):
			state.append(tr("talk.kin"))
		if realm.calm(people):
			state.append(Game.say("talk.calm", {"n": pact.calm + 1}))
		var facts := Look.row([Look.label(tr("talk.sells"), 17, Look.FADED), _icons(def.sells.keys()), Look.label(tr("talk.likes"), 17, Look.FADED), _icons(def.likes)], 8)
		var gifts := HBoxContainer.new()
		gifts.add_theme_constant_override("separation", 6)
		var v := realm.home()
		var no := realm.why_no_gift(people)
		if no != "":
			gifts.add_child(Look.label(tr(no), 17, Look.FADED))
		else:
			var goods: Array = def.likes.filter(func(g: String) -> bool: return v.stock[g] >= realm.gift_cost(g))
			for g: String in ["honey", "fur", "mead", "linen", "silver", "jewel", "amber", "coat"]:
				if g not in goods and v.stock[g] >= realm.gift_cost(g) and goods.size() < 4:
					goods.append(g)
			for good: String in goods:
				gifts.add_child(_buy("", good, realm.gift_cost(good), func() -> void: realm.give(people, good), Game.say("talk.give", {"what": tr("good." + good)})))
			if goods.is_empty():
				gifts.add_child(Look.label(tr("talk.no_gift"), 17, Look.FADED))
		var wed := Look.button(tr("talk.marry"), func() -> void:
			realm.marry(people)
			_again(), Hud._wrap(tr("talk.marry.d")))
		var not_yet := realm.why_no_wedding(people)
		wed.disabled = not_yet != ""
		if not_yet != "":
			wed.tooltip_text = Hud._wrap(tr("talk.marry.d")) + "\n" + tr(not_yet)
		cards.append(_card(Look.column([
			Look.row([Look.column([Look.title(tr("people." + people), 23), Look.label(tr("people.%s.leader" % people), 17, Look.FADED)], 0), _gap(), Look.label("  ".join(state), 17, Look.LEAF)]),
			_wide(Look.note(tr("people.%s.d" % people), 0, 17)), Look.row([Balance.new(realm.relations[people]), Look.label("%+d" % realm.relations[people], 18)], 10), facts,
			Look.row([Look.label(tr("talk.gift"), 17, Look.FADED), gifts, _gap(), wed], 8)], 8)))
	box.add_child(_grid(2, cards))
	return _scroll(box)


## Envoys stand before the fire: pay, bargain, refuse, or march out to meet them.
func _demand() -> Control:
	var d := realm.demand
	var v := realm.town(d.town)
	var facts := {"by": tr("people." + d.by), "what": Hud.goods_text(d.takes), "town": tr("town." + d.town)}
	var act := func(how: String) -> Callable:
		return func() -> void:
			realm.answer(how)
			if realm.field == null:
				if realm.demand.is_empty():
					play.close_menu()
				else:
					_again()
	var pay := Look.button(Game.say("ask.pay", facts), act.call("pay"))
	pay.disabled = not v.can_pay(d.takes)
	var bargain := Look.button(tr("ask.bargain"), act.call("bargain"), Hud._wrap(tr("ask.bargain.d")))
	bargain.disabled = d.bargained
	var field := Look.button(tr("ask.field"), act.call("field"), Hud._wrap(tr("ask.field.d")))
	field.disabled = not realm.can_march(v)
	return _card(Look.column([Look.title(Game.say("ask.%s" % d.by, facts), 26), _wide(Look.note(Game.say("ask.%s.d" % d.by, facts), 0, 20)),
		Look.row([pay, bargain, Look.button(tr("ask.refuse"), act.call("refuse"), Hud._wrap(tr("ask.refuse.d"))), field], 10)], 10), true)


# --- the realm ---------------------------------------------------------------

func _realm() -> Control:
	var map := RealmMap.new(realm)
	map.chosen = _chosen
	map.picked.connect(func(id: String) -> void:
		_chosen = id
		_again())
	var frame := Look.panel(map)
	frame.add_theme_stylebox_override("panel", Look.flat(Color(0.24, 0.14, 0.08), Look.HONEY, 1, 3, Vector2(5, 5)))
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 350
	side.add_theme_constant_override("separation", 10)
	var id := _chosen if _chosen != "" else realm.reached()
	if Data.plots.has(id):
		var town := realm.town(id)
		side.add_child(Look.title(tr("town." + id) if town else tr("plot." + id), 26))
		if town:
			side.add_child(Look.label(tr("plot." + id), 18, Look.FADED))
		side.add_child(Look.note(tr("plot.%s.d" % id), 350, 18))
		var gifts: Dictionary = Data.plots[id].gifts
		for t: String in gifts:
			var n := roundi(gifts[t] * 100.0)
			side.add_child(Look.row([Look.icon("cart" if t == "trade" else t, 30), Look.label("%s %+d %%" % [tr("plot.trade") if t == "trade" else tr("b." + t), n], 18, Look.LEAF if n > 0 else Look.BLOOD)], 8))
		if town:
			side.add_child(Look.label(Game.say("realm.town", {"n": town.families, "loyalty": int(town.loyalty), "food": town.food(), "wood": town.stock.wood}), 18))
			if town != village:
				side.add_child(Look.button(tr("realm.visit"), func() -> void: realm.visit_town(id)))
		else:
			var why := realm.why_not_found(id)
			side.add_child(Look.label(Game.say("realm.days", {"n": realm.days_to(realm.home().plot, id)}), 18, Look.FADED))
			side.add_child(Look.note(Game.say("realm.found.d", {"n": int(Data.rules.found.families), "what": Hud.goods_text(Data.rules.found.stock)}), 350, 18, Look.FADED))
			var b := Look.button(tr("realm.found"), func() -> void:
				realm.settle(id)
				_again())
			b.disabled = why != ""
			side.add_child(b)
			if why != "":
				side.add_child(Look.note(tr(why), 350, 18, Look.BLOOD))
	elif Data.places.has(id):
		side.add_child(Look.title(tr("place." + id), 26))
		side.add_child(Look.note(tr("place.%s.d" % id), 350, 19))
		if realm.reached() == id:
			side.add_child(Look.note(tr("realm.along.d"), 350, 18, Look.SEA))
			var along := Look.button(tr("realm.along"), realm.go_along)
			along.disabled = village.battle.raiding()
			side.add_child(along)
			return Look.row([frame, side], 18)
		var why := realm.why_not_explore(id)
		side.add_child(Look.note(Game.say("realm.explore.d", {"what": Hud.goods_text(Data.places[id].takes)}), 350, 18, Look.FADED))
		var b := Look.button(tr("realm.explore"), func() -> void:
			realm.explore(id)
			_again())
		b.disabled = why != ""
		side.add_child(b)
		if why != "":
			side.add_child(Look.note(tr(why), 350, 18, Look.LEAF if why == "explore.done" else Look.BLOOD))
	elif Data.peoples.has(id):
		side.add_child(Look.title(tr("people." + id), 26))
		side.add_child(Look.note(tr("people.%s.d" % id), 350, 18))
		side.add_child(Look.row([Balance.new(realm.relations[id]), Look.label("%+d" % realm.relations[id], 18)], 10))
		side.add_child(Look.button(tr("page.talk"), func() -> void: open("talk")))
	else:
		side.add_child(Look.title(tr("realm.title"), 26))
		side.add_child(Look.note(tr("realm.how"), 350, 19))
	if not realm.parties.is_empty():
		side.add_child(HSeparator.new())
		for p in realm.parties:
			side.add_child(Look.note(Game.say("party." + p.kind, {"to": tr(("town." if realm.town(p.to) else ("place." if Data.places.has(p.to) else "plot.")) + p.to), "what": Hud.goods_text(p.load)}), 350, 17, Look.SEA))
	return Look.row([frame, side], 18)


# --- the stores --------------------------------------------------------------

func _stores() -> Control:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	var lists := []
	for i in 3:
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 5)
		columns.add_child(list)
		lists.append(list)
	var at := {"timber": 0, "food": 0, "cloth": 1, "ware": 1, "metal": 2, "arms": 2}
	for group: String in at:
		var goods := Data.goods.keys().filter(func(g: String) -> bool: return Data.goods[g].group == group and village.seen.has(g))
		if goods.is_empty():
			continue
		var head := Look.label(tr("group." + group), 20, Look.RUST, true)
		lists[at[group]].add_child(head)
		for good: String in goods:
			lists[at[group]].add_child(_store_row(good))
	return Look.column([_wide(Look.note(tr("stores.how"), 0, 18, Look.FADED)), _scroll(columns)], 10)


func _store_row(good: String) -> Control:
	var bar := Hud.Bar.new(Look.HONEY, 40)
	bar.show_value(village.stock[good] / float(village.room(good)))
	var name := Look.label(tr("good." + good), 18)
	name.custom_minimum_size.x = 118
	name.mouse_filter = Control.MOUSE_FILTER_PASS
	name.tooltip_text = Hud._wrap(tr("good.%s.d" % good))
	var number := Look.label("%d / %d" % [village.stock[good], village.room(good)], 17, Look.INK, true)
	number.custom_minimum_size.x = 78
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return Look.row([Look.icon(good, 30), name, bar, number, _limit(good, village.sells, "sell"), _limit(good, village.buys, "buy")], 7)


## Click for click through "no", then higher and higher limits.
func _limit(good: String, list: Dictionary, key: String) -> Button:
	var steps := [null, 0, 10, 20, 40, 80] if list == village.sells else [null, 6, 12, 20, 40, 80]
	var now: Variant = list.get(good)
	var b := Look.button("–" if now == null else str(int(now)), func() -> void:
		var i := steps.find(now)
		var next: Variant = steps[(i + 1) % steps.size()]
		if next == null:
			list.erase(good)
		else:
			list[good] = next
		_again(), Hud._wrap(tr("stores.%s.%s" % [key, "off" if now == null else "on"]).format({"n": now, "what": tr("good." + good)})))
	b.custom_minimum_size.x = 46
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Look.DIM if now == null else (Look.HONEY if list == village.sells else Look.TURQUOISE))
	return b


# --- pages that come by themselves -------------------------------------------

func _tale(title: String, text: String, more: Array = [], button := "page.go_on", action := Callable()) -> Control:
	var box := Look.column([Look.title(title, 38), Look.note(text, 760, 22)], 16)
	for c: Control in more:
		box.add_child(c)
	var b := Look.button(tr(button), action if action.is_valid() else play.close_menu)
	b.add_theme_font_size_override("font_size", 24)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(b)
	return box


func _age() -> Control:
	return _tale(tr("age.%d" % realm.age), tr("age.%d.tale" % realm.age))


func _year() -> Control:
	var lines := []
	for line in Ending.lines(village):
		lines.append(Look.note(line, 760, 20))
	return _tale(Game.say("year.title", {"n": village.year()}), tr("year.d"), lines)


func _field() -> Control:
	var won: bool = village.done.get("raid_result", "") == "won"
	var facts := {"fallen": village.tally.get("fallen", 0), "riders": village.tally.get("foes", 0), "by": tr(Realm.called(village.raid.get("by", "avars")))}
	var title := ("field.storm." if village.raid.get("way", "") == "fort" else "field.") + ("won" if won else "lost")
	var more := [Look.note(Game.say("field.count", facts), 760, 20, Look.FADED)]
	var loot := {}
	for good: String in village.stock:
		if village.stock[good] > 0:
			loot[good] = village.stock[good]
	if not loot.is_empty():
		more.append(Look.note(Game.say("field.loot", {"what": Hud.goods_text(loot)}), 760, 20, Look.RUST))
	return _tale(Game.say(title, facts), Game.say(title + ".d", facts), more, "field.home", realm.leave_field)


func _finish() -> Control:
	realm.told_finish = true
	return _tale(tr("finish.title"), tr("finish.d"))
