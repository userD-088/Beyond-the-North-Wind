class_name Pages extends Control
## The large pages about the whole people, written on embroidered linen: goals, inventions, assembly, court, crown, faith, gods, neighbours, the map of the realm and the stores.
## The game waits while one of them is open.

const BRANCHES := ["field", "wild", "kitchen", "craft", "metal", "build", "ways", "tactics", "arms", "law", "lore", "healing", "faith", "old"]
const OFFERINGS := ["honey", "mead", "meat", "bread", "smoked", "linen", "candle", "jewel", "amber", "silver"]
const ESTATE_COLORS := {"farm": Color(0.28, 0.45, 0.12), "craft": Color(0.64, 0.37, 0.06), "war": Color(0.62, 0.15, 0.10), "trade": Color(0.10, 0.36, 0.56),
	"priests": Color(0.42, 0.24, 0.50), "boyars": Color(0.06, 0.42, 0.37), "settled": Color(0.44, 0.37, 0.26), "clergy": Color(0.66, 0.48, 0.08)}
const FACTIONS := {"farm": "rye", "craft": "tools", "war": "sword", "trade": "silver", "priests": "idol", "boyars": "seal", "settled": "horse", "clergy": "candle"}      # and what they are known by
const OFFICES := {"warleader": "banner", "treasurer": "treasury", "judge": "thing", "envoy": "map", "highpriest": "candle"}
const STEWARD := {"food": "bread", "goods": "linen", "trade": "silver", "fort": "shield"}
const TROUGH := Color(0.24, 0.15, 0.08, 0.34)
const ALONE := ["age", "year", "field", "finish", "fate", "sleds"]     # pages without the row of tabs
const SIGNS := {"perun": "axe", "weles": "horn", "mokosch": "wool", "daschbog": "loyalty", "stribog": "banner", "swarog": "tools"}

var play: Play
var realm: Realm
var village: Village
var page := ""

var _frame := PanelContainer.new()
var _inside := VBoxContainer.new()
var _chosen := ""          # the invention, the place or the office whose details are shown
var _treat := false
var _picking := false      # somebody is being chosen to look after a town
var _cargo := {}           # what the ships shall carry
var _guards := 8
var _sleds_out := 4
var _numbers := false      # the charts as tables
var _flowing := false      # the stores as what was made and used
var _span := 20            # and of how many minutes
var _good := ""            # the one whose details are shown
var _way_to := ""          # the other end of the route that is shown
var _adding := ""          # the end for which a good is being chosen


## A tribe, or what became of a town that has left us.
static func tribe_name(plot: String) -> String:
	return Game.tr("tribe." + plot) if Data.tribes.has(plot) else Game.say("tribe.lost", {"town": Game.tr("town." + plot)})


## Groups side by side, each as wide as it weighs, filled as far as it says yes. Below what comes of it, with a line at the half,
## unless nothing is being asked.
class Votes extends Control:
	var list := {}
	var yes := 0.0

	func _init(of: Dictionary, share := -1.0) -> void:
		list = of
		yes = share
		custom_minimum_size = Vector2(120, 34 if yes >= 0.0 else 18)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_PASS
		var lines: Array[String] = []
		for e: String in list:
			lines.append("%s: %d %%" % [Game.tr(("estate." if yes >= 0.0 else "faction.") + e), list[e][1] * 100.0])
		tooltip_text = "\n".join(lines)

	func _draw() -> void:
		var all := 0.0
		for e: String in list:
			all += list[e][0]
		var x := 0.0
		for e: String in list:
			var w: float = size.x * list[e][0] / all
			var h := 12.0 if yes >= 0.0 else size.y
			draw_rect(Rect2(x, 0, w - 2, h), Color(ESTATE_COLORS[e], 0.25))
			draw_rect(Rect2(x, 0, (w - 2) * list[e][1], h), ESTATE_COLORS[e])
			x += w
		if yes < 0.0:
			return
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


func _init(of: Play, what: String, about := "") -> void:
	play = of
	_chosen = about
	realm = of.realm
	village = of.village
	page = what
	if what == "learn":
		InventionTree.seek(about)
	if what == "stores" and about != "":
		_good = about
		_flowing = true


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
		var to := Keys.page(e)
		if page not in ALONE and (e.keycode == KEY_ESCAPE or to == page):
			play.close_menu()
		elif page not in ALONE and to != "" and Hud.has_page(to, realm):
			_chosen = ""
			open(to)
		get_viewport().set_input_as_handled()


func open(what: String) -> void:
	page = what
	for c in _inside.get_children():
		_inside.remove_child(c)
		c.queue_free()
	var alone := page in ALONE
	if not alone:
		var tabs := _tabs()
		_inside.add_child(tabs)
		var wide := tabs.get_children().reduce(func(sum: float, c: Control) -> float: return sum + c.get_combined_minimum_size().x + 6.0, 0.0) as float
		if wide > get_viewport_rect().size.x - 52.0 - _frame.get_theme_stylebox("panel").get_minimum_size().x:
			for b in tabs.get_children():      # with large type or many pages there is no room for pictures beside the words
				if b is Button:
					b.icon = null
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
	var row := HFlowContainer.new()      # takes two lines if it must
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	for p: String in Hud.PAGES:
		if not Hud.has_page(p, realm):
			continue
		var b := Look.button(tr("page." + p), func() -> void:
			Sound.ui("click")
			_chosen = ""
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


# --- the people --------------------------------------------------------------

func _people() -> Control:
	var p := village.people
	var c := p.count()
	var r := p.rates()
	var a := p.ages()
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 12)
	var facts := {"heads": c.heads, "children": c.children, "grown": c.grown, "old": c.old, "growth": "%+d" % roundi(p.growth()), "houses": village.families, "homes": village.homes(), "size": c.heads / maxf(village.families, 1.0),
		"born": int(r.born), "died": int(r.died), "life": int(p.expected()), "grownup": int(p.expected(16)), "age": int(a.middle), "oldest": a.oldest, "years": a.age, "saved": roundi(p.health() * 100.0), "pace": int(Data.rules.people.pace)}
	for tile: String in ["heads", "houses", "born", "died", "life", "age"]:
		var card := _card(Look.column([_wide(Look.label(tr("people." + tile), 17, Look.FADED)), Look.title(Game.say("people.%s.n" % tile, facts), 34), _wide(Look.note(Game.say("people.%s.more" % tile, facts), 0, 17))], 0), true)
		card.tooltip_text = Hud._wrap(Game.say("people.%s.d" % tile, facts), 54)
		tiles.add_child(card)
	var list: Array[Control] = [_wide(Look.note(Game.say("people.how", facts), 0, 18, Look.FADED)), tiles]
	if p.waiting > 0:
		list.append(_wide(Look.note(Game.say("people.waiting", {"n": p.waiting}), 0, 20, Look.BLOOD)))
	if _numbers:
		list.append(_years_table())
	else:
		var names: Array[String] = [tr("people.children"), tr("people.grown"), tr("people.old")]
		var colors: Array[Color] = [Charts.YOUNG, Charts.PLUS, Charts.MINUS]
		var layers := Charts.Layers.new(300, p.curve, int(village.time / People.BEAT) + 1 - p.curve.size() / 3, names, colors)
		var who := {}
		for i in [2, 1, 0]:
			who[names[i]] = colors[i]
		var books: Array = p.years.slice(-11) + [p.book]
		var moves := [[], []]
		for i in books.size():
			var n := village.year() + 2 - books.size() + i
			var head := Game.say("chart.year", {"n": n}) if i < books.size() - 1 else Game.say("chart.so_far", {"n": n})
			moves[0].append([str(n), head, books[i].get("born", 0), People.deaths(books[i])])
			moves[1].append([str(n), head, books[i].get("came", 0), books[i].get("left", 0)])
		var above := Look.row([_chart(tr("people.curve"), who, layers, 1.5), _chart(tr("people.pyramid"), {tr("people.men"): Charts.PLUS, tr("people.women"): Charts.MINUS}, Charts.Pyramid.new(300, p.pyramid()))], 12)
		var below := Look.row([_chart(tr("people.births"), {tr("people.came_to_life"): Charts.PLUS, tr("people.dead"): Charts.MINUS}, Charts.UpDown.new(190, moves[0], tr("people.came_to_life"), tr("people.dead"))),
			_chart(tr("people.moves"), {tr("people.came"): Charts.PLUS, tr("people.left"): Charts.MINUS}, Charts.UpDown.new(190, moves[1], tr("people.came"), tr("people.left"))), _causes(p)], 12)
		list.append_array([above, below])
	var turn := Look.button(tr("chart.pictures" if _numbers else "chart.numbers"), func() -> void:
		_numbers = not _numbers
		_again())
	turn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	list.append(turn)
	return _scroll(Look.column(list, 12))


static func _chart(title: String, colors: Dictionary, plot: Control, wide := 1.0) -> Control:
	var head := HFlowContainer.new()        # what the colours mean goes into a line of its own where the card is narrow
	var what := Look.label(title, 20, Look.RUST, true)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(what)
	head.add_child(Charts.legend(colors))
	var card := _card(Look.column([head, plot], 4), true)
	card.size_flags_stretch_ratio = wide
	return card


## What took most of them, all years together.
func _causes(p: People) -> Control:
	var all := {}
	for b: Dictionary in p.years + [p.book]:
		for key: String in b:
			if key.begins_with("dead."):
				all[key] = all.get(key, 0) + b[key]
	var keys := all.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return all[a] > all[b])
	var list: Array[Control] = [Look.label(tr("people.causes"), 20, Look.RUST, true)]
	for key: String in keys:
		var name := Look.label(tr("people." + key), 17)
		name.custom_minimum_size.x = 168
		var bar := Hud.Bar.new(Charts.MINUS)
		bar.trough = TROUGH
		bar.show_value(all[key] / float(all[keys[0]]))
		var n := Look.label(str(all[key]), 17, Look.INK, true)
		n.custom_minimum_size.x = 40
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		list.append(Look.row([name, bar, n], 8))
	if keys.is_empty():
		list.append(_wide(Look.note(tr("people.nobody_died"), 0, 18)))
	return _card(Look.column(list, 6), true)


## The same as numbers, one line for every year.
func _years_table() -> Control:
	var g := GridContainer.new()
	g.columns = 9
	g.add_theme_constant_override("h_separation", 34)
	g.add_theme_constant_override("v_separation", 5)
	for head: String in ["chart.year.head", "people.heads", "people.houses", "people.came_to_life", "people.dead", "people.came", "people.left", "people.weddings", "people.lived"]:
		g.add_child(Look.label(tr(head), 18, Look.RUST, true))
	var p := village.people
	var books: Array = [p.book.merged({"year": village.year() + 1, "heads": p.count().heads, "houses": village.families})] + p.years.duplicate()
	books.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.year > b.year)
	for b: Dictionary in books:
		var dead := People.deaths(b)
		for text: String in [str(b.year), str(b.heads), str(b.houses), str(b.get("born", 0)), str(dead), str(b.get("came", 0)), str(b.get("left", 0)), str(b.get("weddings", 0)), str(b.get("lived", 0) / dead) if dead > 0 else "–"]:
			var l := Look.label(text, 19)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			g.add_child(l)
	return _card(g, true)


# --- goals -------------------------------------------------------------------

func _goals() -> Control:
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left.add_child(Look.title(tr("goals.title.%d" % realm.age), 25))
	var tasks := realm.goals() if realm.age > 1 else []
	for s: Array in realm.steps():
		left.add_child(_step(Game.say("goal." + s[0], {"now": s[1], "need": s[2]}), s[1] >= s[2], tr("goal.%s.d" % s[0]), 0, float(s[1]) / maxf(float(s[2]), 1.0)))
		if s[0] == "deeds":
			for g: Array in tasks:
				left.add_child(_step(tr("goal." + g[0]), g[1], tr("goal.%s.d" % g[0]), 34))
			tasks = []
	for g: Array in tasks:
		left.add_child(_step(tr("goal." + g[0]), g[1], tr("goal.%s.d" % g[0])))
	if realm.age < Realm.LAST_AGE or realm.all_done():
		var b := Look.button(tr("goals.finish"), func() -> void: open("finish"))
		if realm.age < Realm.LAST_AGE:
			b = Look.button(tr("goals.elect" if realm.age == 1 else "goals.elect.%d" % realm.age), func() -> void: realm.elect())
			b.disabled = not realm.can_elect()
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.add_theme_font_size_override("font_size", 24)
		left.add_child(b)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.add_child(Look.label(tr("goals.people"), 21, Look.RUST, true))
	for line: Array in [["family", "goals.families", {"n": realm.families(), "towns": realm.towns.size()}], ["idea", "goals.known", {"n": realm.known.size(), "all": realm.learnable().size()}],
			["banner", "goals.fame", {"n": int(realm.fame)}], ["loyalty", "goals.loyalty", {"n": int(realm.home().loyalty)}]]:
		right.add_child(Look.row([Look.icon(line[0], 40), Look.label(Game.say(line[1], line[2]), 20)], 10))
	right.add_child(HSeparator.new())
	right.add_child(Look.label(tr("goals.estates"), 21, Look.RUST, true))
	right.add_child(_estates())
	var both := Look.row([_scroll(left), _scroll(right)], 36)
	both.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return Look.column([Ages.new(realm), both], 10)


func _step(text: String, reached: bool, why: String, inward := 0, share := -1.0) -> Control:
	var mark := Look.label("✓" if reached else "•", 26, Look.LEAF if reached else Look.FADED, true)
	mark.custom_minimum_size.x = 26
	var head: Control = Look.label(text, 21)
	if share >= 0.0 and not reached:
		var bar := Hud.Bar.new(Look.TURQUOISE)
		bar.show_value(share)
		head = Look.row([head, bar], 14)
	var words := Look.column([head, _wide(Look.note(why, 0, 17, Look.FADED))], 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var edge := Control.new()
	edge.custom_minimum_size.x = inward
	return Look.row([edge, mark, words] if inward > 0 else [mark, words], 8)


## The four estates: how many they are, how they feel and why.
func _estates() -> Control:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	var heads := village.heads()
	for e: String in Village.ESTATES:
		if heads[e] == 0:
			continue
		var bar := Hud.Bar.new(ESTATE_COLORS[e])
		bar.show_value(village.moods[e] / 100.0)
		list.add_child(_card(Look.column([Look.row([Look.label("%s (%d)" % [tr("estate." + e), heads[e]], 19, ESTATE_COLORS[e], true), bar, Look.label("%d %%" % village.moods[e], 19)], 12)] + _reasons(village.mood_parts(e)), 3)))
	return list


## What speaks for us and what against us, in green and in red.
func _reasons(parts: Dictionary, key := "mood.") -> Array:
	var good: Array[String] = []
	var bad: Array[String] = []
	for p: String in parts:
		var n := roundi(parts[p])
		if n != 0 and p != "base":
			(good if n > 0 else bad).append("%s %+d" % [tr(key + p), n])
	var lines := []
	if not good.is_empty():
		lines.append(_wide(Look.note(", ".join(good), 0, 17, Look.LEAF)))
	if not bad.is_empty():
		lines.append(_wide(Look.note(", ".join(bad), 0, 17, Look.BLOOD)))
	return lines


# --- inventions --------------------------------------------------------------

func _learn() -> Control:
	var masters := HBoxContainer.new()
	masters.add_theme_constant_override("separation", 10)
	for i in realm.masters.size():
		var on: String = realm.masters[i]
		var name := _wide(Look.note(tr("inv." + on) if on != "" else tr("learn.idle"), 0, 19, Look.INK if on != "" else Look.RUST))
		var box := Look.column([Look.row([Look.label(Game.say("learn.master", {"n": i + 1}), 16, Look.FADED), _gap(), Look.label(Game.say("learn.left", {"n": realm.minutes_left(on)}) if on != "" else "", 16, Look.FADED)]), name], 2)
		var bar := Hud.Bar.new(Look.TURQUOISE)
		bar.show_value(realm.studied.get(on, 0.0) / float(Data.inventions[on].minutes) if on != "" else 0.0)
		box.add_child(bar)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		masters.add_child(_card(Look.row([Look.icon(Data.inventions[on].icon if on != "" else "idea", 46), box], 10), on == ""))
	var tree := InventionTree.new(realm, _chosen)
	tree.picked.connect(func(id: String) -> void:
		_chosen = id
		_again())
	var frame := Look.panel(tree)
	frame.add_theme_stylebox_override("panel", Look.flat(InventionTree.LINEN, Color(0.42, 0.26, 0.13), 2, 4, Vector2(4, 4)))
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var legend := HBoxContainer.new()
	legend.add_theme_constant_override("separation", 7)
	for e: Array in [[InventionTree.KNOWN, "known"], [Look.SEA.lightened(0.16), "work"], [Color(1.0, 0.985, 0.94), "open"], [InventionTree.LINEN.darkened(0.08), "shut"]]:
		var patch := Look.panel(Control.new())
		patch.add_theme_stylebox_override("panel", Look.flat(e[0], Look.RUST if e[1] == "open" else Color(Look.INK, 0.4), 2 if e[1] == "open" else 1, 4, Vector2(9, 8)))
		patch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		legend.add_child(patch)
		legend.add_child(Look.label(tr("tree." + e[1]), 16))
	legend.add_child(_wide(Look.note(tr("tree.how"), 0, 16, Look.FADED)))
	(legend.get_child(-1) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var left := Look.column([frame, legend], 8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var below := Look.row([left, _scroll_narrow(_invention_details())], 16)
	below.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return Look.column([masters, below], 10)


func _invention_details() -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 330
	box.add_theme_constant_override("separation", 10)
	if _chosen == "" or not Data.inventions.has(_chosen):
		box.add_child(Look.note(tr("learn.choose"), 330, 19, Look.FADED))
		var now := Data.inventions.keys().filter(func(id: String) -> bool: return realm.why_not_learn(id) == "" and realm.master_on(id) < 0)
		if not now.is_empty():
			box.add_child(Look.label(tr("learn.now"), 19, Look.RUST, true))
		now.sort_custom(func(a: String, b: String) -> bool: return realm.minutes_left(a) < realm.minutes_left(b))
		for id: String in now:
			var b := Look.button("%s, %s" % [tr("inv." + id), Game.say("learn.minutes", {"n": realm.minutes_left(id)})], func() -> void:
				_chosen = id
				InventionTree.seek(id)
				_again(), Hud._wrap(tr("inv.%s.d" % id)))
			b.icon = load("res://assets/icons/%s.png" % Data.inventions[id].icon)
			b.add_theme_constant_override("icon_max_width", 30)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			box.add_child(b)
		box.add_child(Look.note(tr("learn.how"), 330, 17, Look.FADED))
		return box
	var id := _chosen
	var def: Dictionary = Data.inventions[id]
	var why := realm.why_not_learn(id)
	box.add_child(Look.row([Look.icon(def.icon, 62), _wide(Look.note(tr("inv." + id), 0, 24, Look.RUST))], 10))
	box.add_child(Look.note(tr("inv.%s.d" % id), 330, 19))
	var ours := realm.crown.faith
	var builds := Data.buildings.keys().filter(func(t: String) -> bool: return Data.buildings[t].get("needs", "") == id and (ours == "" or Data.buildings[t].get("faith", ours) == ours))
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
	var next := realm.learnable().filter(func(i: String) -> bool: return id in Data.inventions[i].get("after", []))
	if not next.is_empty():
		box.add_child(Look.label(tr("learn.leads"), 18, Look.RUST, true))
		box.add_child(Look.note(", ".join(next.map(func(i: String) -> String: return tr("inv." + i))), 330, 17, Look.FADED))
	box.add_child(Look.button(tr("learn.back"), func() -> void:
		_chosen = ""
		_again()))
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


# --- the court ---------------------------------------------------------------

func _court() -> Control:
	var weighs := realm.court.might()
	var there := Court.FACTIONS.filter(func(f: String) -> bool: return weighs[f] > 0.004)
	there.sort_custom(func(a: String, b: String) -> bool: return weighs[a] > weighs[b])
	var shares := {}
	for f: String in there:
		shares[f] = [weighs[f], realm.court.loyal(f) / 100.0]
	var left := Look.column([Look.title(tr("court.factions"), 24), Votes.new(shares), _wide(Look.note(tr("court.how"), 0, 17, Look.FADED))] + there.map(func(f: String) -> Control: return _faction(f, weighs[f])), 10)
	var middle := Look.column([Look.title(tr("court.offices"), 24)], 10)
	if realm.known.has("court_offices"):
		for post: String in Data.court.offices:
			middle.add_child(_office(post))
	else:
		middle.add_child(_wide(Look.note(tr("court.no_offices"), 0, 19, Look.FADED)))
	var right := Look.column([Look.title(tr("court.hall"), 24), _hall()], 10)
	if not realm.court.favours.is_empty():
		right.add_child(Look.label(tr("court.favours"), 19, Look.RUST, true))
		for g: Dictionary in realm.court.favours:
			right.add_child(Look.row([_wide(Look.note(tr("request." + g.id), 0, 18)), Look.label(Game.say("vote.ends", {"n": ceili((g.until - realm.now()) / 60.0)}), 16, Look.FADED)], 10))
	right.add_child(_journey())
	return Look.row([_scroll(left), _scroll(middle), _scroll(right)], 24)


func _faction(f: String, weight: float) -> Control:
	var c := realm.court
	var bar := Hud.Bar.new(ESTATE_COLORS[f])
	bar.show_value(c.loyal(f) / 100.0)
	var words := Look.column([Look.row([Look.label(tr("faction." + f), 19, ESTATE_COLORS[f], true), _gap(), Look.label(Game.say("court.might", {"n": roundi(weight * 100.0)}), 17, Look.FADED)]),
		Look.row([bar, Look.label("%d %%" % c.loyal(f), 18)], 10)] + (_reasons(realm.home().mood_parts(f)) if f in Village.ESTATES else _reasons(c.parts(f), "part.")), 2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if c.dangerous(f):
		words.add_child(Look.label(tr("court.angry"), 18, Look.BLOOD, true))
	var card := _card(Look.row([Look.icon(FACTIONS[f], 40), words], 12), c.dangerous(f))
	card.tooltip_text = Hud._wrap(tr("faction.%s.d" % f))
	return card


func _who(who: Dictionary) -> String:
	return Game.say("court.of", {"who": who.name, "of": tr("faction." + who.of)}) + "\n" + Game.say("court.skill", {"n": who.skill})


## Three who would like to have it, each a button.
func _candidates(post: String, take: Callable) -> Array:
	return realm.court.candidates(post).map(func(who: Dictionary) -> Control:
		var b := Look.button(_who(who), func() -> void:
			take.call(who)
			_again(), Hud._wrap(tr("faction.%s.d" % who.of)))
		b.icon = load("res://assets/icons/%s.png" % FACTIONS[who.of])
		b.add_theme_constant_override("icon_max_width", 34)
		b.add_theme_font_size_override("font_size", 18)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		return b)


func _office(post: String) -> Control:
	var holder: Dictionary = realm.court.offices.get(post, {})
	var words := Look.column([Look.label(tr("office." + post), 20, Look.RUST, true), Look.label(_who(holder), 18, Look.LEAF) if holder else Look.label(tr("court.empty"), 18, Look.BLOOD),
		_wide(Look.note(tr("office.%s.d" % post), 0, 17, Look.FADED))], 1)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := Look.column([Look.row([Look.icon(OFFICES[post], 48), words], 12)], 8)
	if _chosen == post:
		for b: Control in _candidates(post, func(who: Dictionary) -> void:
			realm.court.appoint(post, who)
			_chosen = ""):
			box.add_child(b)
	else:
		var row := Look.row([Look.button(tr("court.replace" if holder else "court.choose"), func() -> void:
			_chosen = post
			_again())])
		if holder:
			row.add_child(Look.button(tr("court.dismiss"), func() -> void:
				realm.court.dismiss(post)
				_again(), Hud._wrap(tr("court.dismiss.d"))))
		box.add_child(row)
	return _card(box, holder.is_empty())


## Whoever stands before the prince, what they want and what everybody would think of it.
func _hall() -> Control:
	var c := realm.court
	if c.request.is_empty():
		return _wide(Look.note(tr("court.quiet"), 0, 19, Look.FADED))
	var id: String = c.request.id
	var def: Dictionary = Data.court.requests[id]
	var cost := c.cost()
	var reply := func(yes: bool) -> Callable:
		return func() -> void:
			c.answer(yes)
			_again()
	var yes := Look.button(tr("court.yes"), reply.call(true))
	yes.disabled = not realm.home().can_pay(cost)
	var box := Look.column([Look.row([Look.icon(FACTIONS[def.of], 52), Look.column([Look.title(tr("request." + id), 23), Look.label(Game.say("court.speaks", {"who": c.request.who, "of": tr("faction." + def.of)}), 17, Look.FADED)], 0)], 12),
		_wide(Look.note(tr("request.%s.d" % id), 0, 21)), _wide(Look.note(tr("court.if_yes") + " " + tr("request.%s.yes" % id), 0, 18)), _hearts(def.yes)], 9)
	if not cost.is_empty():
		box.add_child(_wide(Look.note(Game.say("court.costs", {"what": Hud.goods_text(cost)}), 0, 18, Look.BLOOD if yes.disabled else Look.INK)))
	box.add_child(Look.row([Look.label(tr("court.if_no"), 18), _hearts(def.no)]))
	var no := Look.button(tr("court.no"), reply.call(false))
	for b: Button in [yes, no]:
		b.custom_minimum_size.x = 110
	box.add_child(Look.row([yes, no, _gap(), Look.label(Game.say("court.waits", {"n": int(maxf(c.request.until - realm.now(), 0.0))}), 16, Look.FADED)], 10))
	return _card(box, true)


func _hearts(of: Dictionary) -> Control:
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 14)
	for f: String in of:
		flow.add_child(Look.label("%s %+d" % [tr("faction." + f), int(of[f])], 18, Look.LEAF if of[f] > 0 else Look.BLOOD, true))
	return flow


## The prince goes round the land by sled and collects what is due.
func _journey() -> Control:
	var a := realm.abroad
	var why := a.why_no_journey()
	var box := Look.column([Look.row([Look.icon("sled", 44), Look.title(tr("journey.title"), 23)], 12)], 8)
	var heads := func(men: Dictionary) -> int: return men.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	if why == "why.journey.out":
		box.add_child(_wide(Look.note(Game.say("journey.away", {"n": heads.call(a.party("journey").men)}), 0, 18, Look.SEA)))
		return _card(box)
	if not a.stops().is_empty():
		var where := a.stops().map(func(at: String) -> String: return tr(realm.known_as(at)) if realm.town(at) else tribe_name(at))
		box.add_child(_wide(Look.note(Game.say("journey.d", {"n": heads.call(a.riders()), "where": ", ".join(where)}), 0, 18)))
	var go := Look.button(tr("journey.go"), func() -> void:
		a.set_out()
		_again())
	go.disabled = why != ""
	box.add_child(Look.row([go, _wide(Look.note(tr(why) if why != "" else "", 0, 17, Look.FADED))], 12))
	return _card(box, why == "")


## A fort has fallen, and those who lived in it wait.
func _fate() -> Control:
	var a := realm.abroad
	var cards := ["tribute", "settle", "grow", "drive_out"].map(func(how: String) -> Control:
		var b := Look.button(tr("fate." + how), func() -> void:
			Sound.ui("click")
			a.decide(how)
			play.close_menu())
		b.disabled = how == "grow" and realm.towns.size() >= int(Data.rules.tribe.most_towns)
		b.add_theme_font_size_override("font_size", 22)
		var words := Look.note(tr("fate.%s.d" % how), 460, 19)
		words.size_flags_vertical = Control.SIZE_EXPAND_FILL
		return _card(Look.column([words, b], 12)))
	return Look.column([Look.title(Game.say("fate.title", {"by": tribe_name(a.fate)}), 36), Look.note(tr("fate.d"), 980, 21), _grid(2, cards)], 16)


# --- the crown ---------------------------------------------------------------

func _crown() -> Control:
	var c := realm.crown
	var left := Look.column([Look.title(tr("crown.title"), 24)], 10)
	if c.crowned < 0:
		left.add_child(_wide(Look.note(tr("crown.how"), 0, 19)))
		left.add_child(_needs(Data.crown.coronation))
	for how: String in Data.crown.forms:
		if c.crowned < 0 or how == c.form:
			left.add_child(_form(how))
	var middle := Look.column([Look.title(tr("tax.title"), 24)], 10)
	if realm.known.has("taxes"):
		middle.add_child(_wide(Look.note(tr("tax.how"), 0, 18, Look.FADED)))
		for level: String in Data.crown.taxes.levels:
			middle.add_child(_tax(level))
		middle.add_child(_wide(Look.note(tr("tax.minted" if c.minted() else "tax.unminted"), 0, 17, Look.FADED)))
	else:
		middle.add_child(_wide(Look.note(tr("tax.unknown"), 0, 19, Look.FADED)))
	if realm.power("standing") > 0.0:
		var men: int = realm.towns.reduce(func(sum: int, t: Village) -> int: return sum + c.standing(t), 0)
		var words := Look.column([Look.title(tr("army.title"), 22), _wide(Look.note(tr("army.none") if c.pay_due() == 0 else (Game.say("army.d", {"n": men, "pay": c.pay_due()}) if c.paid else tr("army.unpaid")), 0, 18, Look.INK if c.paid else Look.BLOOD))], 3)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		middle.add_child(_card(Look.row([Look.icon("barracks", 52), words], 12), not c.paid))
	var right := Look.column([Look.title(tr("volga.title"), 24), _wide(Look.note(tr("volga.d" if c.volga == "" else "volga.settled"), 0, 18, Look.FADED))], 10)
	for how: String in ["war", "trade", "pact"]:
		if c.volga in ["", how]:
			right.add_child(_volga(how))
	return Look.row([_scroll(left), _scroll(middle), _scroll(right)], 24)


## What something costs, each good with how much of it is there.
func _needs(cost: Dictionary) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 14)
	for good: String in cost:
		var held: int = realm.home().stock[good]
		flow.add_child(Look.row([_icons([good], 30), Look.label("%d / %d" % [mini(held, int(cost[good])), int(cost[good])], 18, Look.LEAF if held >= int(cost[good]) else Look.BLOOD, true)], 5))
	return flow


## One way to rule. It is chosen with a first click and sealed with a second one.
func _form(how: String) -> Control:
	var c := realm.crown
	var words := Look.column([Look.label(tr("crown." + how), 21, Look.RUST, true), _wide(Look.note(tr("crown.%s.d" % how), 0, 18))], 3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sure := _chosen == how and c.crowned < 0
	if c.crowned < 0:
		var why := c.why_not_crown()
		var b := Look.button(tr("crown.go" if sure else "crown.choose"), func() -> void:
			if sure:
				c.be_crowned(how)
				_chosen = ""
			else:
				_chosen = how
			_again())
		b.disabled = why != ""
		words.add_child(Look.row([b, _wide(Look.note(tr("crown.sure") if sure else (tr(why) if why != "" else ""), 0, 17, Look.FADED))], 12))
	else:
		words.add_child(Look.label(Game.say("crown.since", {"n": c.crowned + 1}), 17, Look.FADED))
		if how == "republic":
			var rules: Dictionary = Data.crown.election
			var now := roundi((realm.court.loyal("trade") + realm.court.loyal("craft")) * 0.5)
			words.add_child(_wide(Look.note(Game.say("crown.election", {"n": maxi(int(rules.years) - realm.year() + c.judged, 1), "now": now, "need": int(rules.mood)}), 0, 18, Look.LEAF if now >= int(rules.mood) else Look.BLOOD)))
		elif how == "league":
			var calm := realm.power("heir") > 0.0
			words.add_child(_wide(Look.note(tr("crown.heir") if calm else Game.say("crown.quarrel", {"n": maxi(int(Data.crown.quarrel.years) - realm.year() + c.judged, 1)}), 0, 18, Look.LEAF if calm else Look.BLOOD)))
	return _card(Look.row([Look.icon(Data.crown.forms[how].icon, 64), words], 14), sure or c.crowned >= 0)


func _tax(level: String) -> Control:
	var c := realm.crown
	var b := Look.button(tr("tax." + level), func() -> void:
		c.set_taxes(level)
		_again())
	b.toggle_mode = true
	b.set_pressed_no_signal(c.level == level)
	b.custom_minimum_size.x = 116
	var mood := int(Data.crown.taxes.levels[level][1])
	var brings := c.income(level)
	return Look.row([b, _wide(Look.note(Game.say("tax.brings", {"what": Hud.goods_text(brings)}) if not brings.is_empty() else tr("tax.nothing"), 0, 18)),
		Look.label(Game.say("tax.mood", {"n": "%+d" % mood if mood else "±0"}), 18, Look.BLOOD if mood < 0 else Look.FADED)], 12)


## War, a peace for trade or a pact with the realm in the east.
func _volga(how: String) -> Control:
	var c := realm.crown
	var def: Dictionary = Data.crown.volga[how]
	var words := Look.column([Look.label(tr("volga." + how), 21, Look.RUST, true), _wide(Look.note(tr("volga.%s.d" % how), 0, 18))], 5)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if c.volga == "":
		var why := c.why_not_volga(how)
		if def.has("cost"):
			words.add_child(_needs(def.cost))
		var b := Look.button(tr("volga.go." + how), func() -> void:
			if c.settle_volga(how) and realm.field == null:
				_again())
		b.disabled = why != ""
		words.add_child(Look.row([b, _wide(Look.note(tr(why) if why != "" else "", 0, 17, Look.FADED))], 12))
	return _card(Look.row([Look.icon(def.icon, 56), words], 14), c.volga == how)


# --- faith -------------------------------------------------------------------

func _faith() -> Control:
	if realm.crown.faith == "":
		var why := realm.crown.why_not_believe()
		return Look.column([Look.title(tr("faith.title"), 26), _wide(Look.note(tr("faith.how" if why == "" else why), 0, 19, Look.INK if why == "" else Look.BLOOD)),
			_scroll(_grid(Data.crown.faiths.size(), Data.crown.faiths.keys().map(_envoy)))], 10)
	return _our_way()


## An envoy speaks for one of the five ways. All of them look alike, none is the right one.
func _envoy(how: String) -> Control:
	var sure := _chosen == how
	var b := Look.button(tr("faith.sure" if sure else "faith.choose"), func() -> void:
		if sure:
			realm.crown.believe(how)
			_chosen = ""
		else:
			_chosen = how
		_again())
	b.disabled = realm.crown.why_not_believe() != ""
	var words := _wide(Look.note(tr("faith.%s.says" % how), 0, 18))
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var head := _wide(Look.note(tr("faith." + how), 0, 23, Look.RUST))
	head.theme_type_variation = &"Title"
	return _card(Look.column([_view_of(how, 190), Look.row([Look.icon(Data.crown.faiths[how].icon, 58), head], 10), words] + _way_facts(how) + [b], 9), sure)


## Our town as it will look if we go this way: fills the width and is cut off, never pressed.
func _view_of(how: String, high: float) -> TextureRect:
	var view := TextureRect.new()
	view.texture = load("res://assets/faith/%s.webp" % how)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.custom_minimum_size.y = high
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view


## What a way to believe brings: its gifts, its houses, its warriors, and what the neighbours say to it.
func _way_facts(how: String) -> Array:
	var way: Dictionary = Data.crown.faiths[how]
	var troop: String = Data.units.keys().filter(func(u: String) -> bool: return Data.units[u] is Dictionary and Data.units[u].get("faith", "") == how)[0]
	var pictures := Look.row([], 8)
	for b: String in [way.house, way.great]:
		var i := Look.icon(b, 50)
		i.mouse_filter = Control.MOUSE_FILTER_PASS
		i.tooltip_text = tr("b." + b) + "\n" + Hud._wrap(Game.say("b.%s.d" % b, Data.buildings[b]))
		pictures.add_child(i)
	pictures.add_child(_wide(Look.note(Game.say("faith.brings", {"house": tr("b." + way.house), "great": tr("b." + way.great), "troop": tr("war." + troop)}), 0, 16, Look.FADED)))
	var facts := [_wide(Look.note(tr("faith.%s.d" % how), 0, 17)), pictures]
	for side: Array in [["faith.friends", 1.0, Look.LEAF], ["faith.foes", -1.0, Look.BLOOD]]:
		var who: Array = way.relations.keys().filter(func(p: String) -> bool: return way.relations[p] * side[1] > 0.0).map(func(p: String) -> String: return tr("people." + p))
		facts.append(_wide(Look.note(Game.say(side[0], {"who": ", ".join(who) if not who.is_empty() else tr("faith.nobody")}), 0, 17, side[2])))
	return facts


## The faith of the land after the choice: how deep it goes, where there is room to pray, and what becomes of the old gods.
func _our_way() -> Control:
	var c := realm.crown
	var way: Dictionary = Data.crown.faiths[c.faith]
	var bar := Hud.Bar.new(Look.HONEY)
	bar.show_value(c.piety / 100.0)
	var left := Look.column([_view_of(c.faith, 300), Look.row([Look.icon(way.icon, 70), _wide(Look.title(tr("faith." + c.faith), 26))], 12)] + _way_facts(c.faith), 10)
	var middle := Look.column([Look.title(tr("faith.piety"), 24), Look.row([bar, Look.label("%d %%" % c.piety, 19)], 12), _wide(Look.note(tr("faith.piety.d"), 0, 18, Look.FADED))], 10)
	for t in realm.towns:
		var seats := c.seats(t)
		var room := Hud.Bar.new(Look.TURQUOISE)
		room.show_value(minf(seats / maxf(t.families, 1.0), 1.0))
		middle.add_child(_card(Look.column([Look.row([Look.label(tr(t.town_name()), 19, Look.RUST, true), room], 12), Look.label(Game.say("faith.seats", {"n": t.families, "seats": mini(seats, t.families), "houses": t.count(c.house())}), 17, Look.FADED)], 2)))
	var right := Look.column([Look.title(tr("faith.old_gods"), 24), _wide(Look.note(tr("faith.stayed" if not c.converted() else ("faith.strict.d" if c.strict else "faith.tolerant.d")), 0, 19))], 10)
	if c.converted():
		var b := Look.button(tr("faith.tolerate" if c.strict else "faith.forbid"), func() -> void:
			c.tolerate(c.strict)
			_again())
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.disabled = c.strict and not realm.known.has("double_faith")
		right.add_child(b)
		if b.disabled:
			right.add_child(_wide(Look.note(tr("faith.no_double"), 0, 17, Look.FADED)))
	return Look.row([_scroll(left), _scroll(middle), _scroll(right)], 24)


# --- gods --------------------------------------------------------------------

func _gods() -> Control:
	var cards := []
	var stand := (village.has("idol") or village.has("temple")) and not realm.crown.strict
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
		elif realm.known.has("holy_grove") and not realm.crown.strict:
			inside.add_child(Look.button(tr("gods.choose"), func() -> void:
				realm.choose_patron(god)
				_again(), Hud._wrap(tr("gods.choose.d"))))
		cards.append(_card(inside, god == realm.patron))
	return Look.column([_wide(Look.note(tr("gods.forbidden" if realm.crown.strict else ("gods.how" if stand else "gods.no_idol")), 0, 19, Look.INK if stand else Look.BLOOD)), _scroll(_grid(3, cards))], 12)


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
		var no := realm.why_no_gift(people)
		if no != "":
			gifts.add_child(Look.label(tr(no), 17, Look.FADED))
		else:
			var goods := realm.gifts(people)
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


## Envoys stand before the fire: pay, bargain, refuse, or march out to meet them. At the rapids: pay, fight or turn back.
func _demand() -> Control:
	var d := realm.demand
	var v := realm.town(d.town)
	var facts := {"by": tr("people." + d.by), "what": Hud.goods_text(d.takes), "town": tr(realm.known_as(d.town))}
	if d.has("voyage"):
		var chance := roundi(realm.abroad.odds(realm.abroad.party("voyage")) * 10.0)
		var row := HBoxContainer.new()
		for way: Array in [["pay", Game.say("ask.pay", facts), ""], ["fight", Game.say("ask.rapids.fight", {"n": chance}), "ask.rapids.fight.d"], ["back", tr("ask.rapids.back"), "ask.rapids.back.d"]]:
			row.add_child(Look.button(way[1], func() -> void:
				realm.answer(way[0])
				play.close_menu(), Hud._wrap(tr(way[2])) if way[2] != "" else ""))
		return _card(Look.column([Look.row([Look.icon("birdship", 64), Look.title(Game.say("ask.rapids", facts), 26)], 12), _wide(Look.note(Game.say("ask.rapids.d", facts), 0, 20)), row], 10), true)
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

## The name of a town, to be changed by writing another one over it.
func _sign(town: Village, map: RealmMap) -> LineEdit:
	var e := LineEdit.new()
	e.text = tr(town.town_name())
	e.placeholder_text = tr("town." + town.plot)
	e.max_length = 24
	e.tooltip_text = tr("realm.rename")
	e.add_theme_font_override("font", Look.TITLE)
	e.add_theme_font_size_override("font_size", 25)
	e.add_theme_color_override("font_color", Look.RUST)
	e.add_theme_stylebox_override("normal", Look.flat(Color(1, 1, 1, 0.25), Color(Look.FADED, 0.45), 1, 6, Vector2(10, 3)))
	e.text_changed.connect(func(text: String) -> void:
		town.title = "" if text.strip_edges() == tr("town." + town.plot) else text.strip_edges()
		map.queue_redraw())
	e.text_submitted.connect(func(_text: String) -> void: e.release_focus())
	return e


func _realm() -> Control:
	var map := RealmMap.new(realm)
	map.chosen = _chosen
	map.picked.connect(func(id: String) -> void:
		_chosen = id
		_picking = false
		_way_to = ""
		_again())
	var frame := Look.panel(map)
	frame.add_theme_stylebox_override("panel", Look.flat(Color(0.24, 0.14, 0.08), Look.HONEY, 1, 3, Vector2(5, 5)))
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 372
	side.add_theme_constant_override("separation", 10)
	var both := Look.row([frame, _scroll(side)], 18)
	(both.get_child(1) as Control).size_flags_horizontal = Control.SIZE_FILL
	(both.get_child(1) as Control).custom_minimum_size.x = 386
	var id := _chosen if _chosen != "" else realm.reached()
	var route := realm.route(id, _way_to) if _way_to != "" else {}
	if not route.is_empty():
		_route(side, route, id)
		return both
	if realm.abroad.tribes.has(id):
		_tribe(side, id)
	elif Data.plots.has(id):
		var town := realm.town(id)
		if town:
			side.add_child(_sign(town, map))
			side.add_child(Look.label(tr("plot." + id), 18, Look.FADED))
		else:
			side.add_child(Look.title(tr(realm.known_as(id)), 26))
		side.add_child(Look.note(tr("plot.%s.d" % id), 350, 18))
		var gifts: Dictionary = Data.plots[id].gifts
		for t: String in gifts:
			var n := roundi(gifts[t] * 100.0)
			side.add_child(Look.row([Look.icon("cart" if t == "trade" else t, 30), Look.label("%s %+d %%" % [tr("plot.trade") if t == "trade" else tr("b." + t), n], 18, Look.LEAF if n > 0 else Look.BLOOD)], 8))
		if town:
			side.add_child(Look.label(Game.say("realm.town", {"n": town.families, "loyalty": int(town.loyalty), "food": town.food(), "wood": town.stock.wood}), 18))
			if town != village:
				side.add_child(Look.button(tr("realm.visit"), func() -> void: realm.visit_town(id)))
			_routes(side, town)
			if town != realm.home() and realm.age >= 3:
				_steward(side, town)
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
			return both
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
		if id == "greeks" and realm.age >= 3:
			_voyage(side)
	else:
		side.add_child(Look.title(tr("realm.title"), 26))
		side.add_child(Look.note(tr("realm.how"), 350, 19))
		_routes(side)
	var others := realm.parties.filter(func(p: Dictionary) -> bool: return p.kind != "route")
	if not others.is_empty():
		side.add_child(HSeparator.new())
		for p: Dictionary in others:
			var to := tribe_name(p.to) if realm.abroad.tribes.has(p.to) else tr(realm.known_as(p.to))
			side.add_child(Look.note(Game.say("party." + p.kind, {"to": to, "what": Hud.goods_text(p.load)}), 350, 17, Look.SEA))
	return both


## The routes of one town, or all there are; and where a new one could lead.
func _routes(side: VBoxContainer, town: Village = null) -> void:
	if realm.towns.size() < 2:
		return
	side.add_child(HSeparator.new())
	side.add_child(Look.title(tr("route.title"), 22))
	var show := func(a: String, b: String) -> void:
		_chosen = a
		_way_to = b
		_adding = ""
		_again()
	for r: Dictionary in realm.routes:
		if town and town.plot not in r.ends:
			continue
		var a: String = town.plot if town else r.ends[0]
		var b: String = r.ends[0] if a == r.ends[1] else r.ends[1]
		var name := tr(realm.known_as(b)) if town else Game.say("route.between", {"a": tr(realm.known_as(a)), "b": tr(realm.known_as(b))})
		side.add_child(Look.row([Look.button(name, show.bind(a, b)), _icons(r.goods[a].keys() + r.goods[b].keys(), 24)], 8))
	if town:
		var free := realm.towns.filter(func(t: Village) -> bool: return t != town and realm.route(t.plot, town.plot).is_empty())
		if not free.is_empty():
			side.add_child(Look.label(tr("route.new"), 17, Look.FADED))
			var names := HFlowContainer.new()
			for t: Village in free:
				names.add_child(Look.button(tr(t.town_name()), func() -> void:
					realm.open_route(town.plot, t.plot)
					show.call(town.plot, t.plot), Hud._wrap(tr("route.d"))))
			side.add_child(names)
	else:
		side.add_child(Look.note(tr("route.how"), 350, 17, Look.FADED))
	var even := CheckBox.new()
	even.text = tr("route.sharing")
	even.tooltip_text = Hud._wrap(tr("route.sharing.d"))
	even.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		even.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		even.add_theme_color_override(state, Look.INK)
	even.button_pressed = realm.sharing
	even.toggled.connect(func(on: bool) -> void: realm.sharing = on)
	side.add_child(even)


## One route: what it carries each way, what stays behind, how many teams there are and where they are now.
func _route(side: VBoxContainer, r: Dictionary, here: String) -> void:
	var there: String = r.ends[0] if here == r.ends[1] else r.ends[1]
	var minutes := realm.round_trip(r)
	side.add_child(Look.title(Game.say("route.between", {"a": tr(realm.known_as(here)), "b": tr(realm.known_as(there))}), 24))
	side.add_child(Look.note(Game.say("route.trip", {"n": minutes, "load": realm.team_load()}), 350, 17, Look.FADED))
	for from: String in [here, there]:
		var a := realm.town(from)
		var b := realm.town(there if from == here else here)
		var list: Dictionary = r.goods[from]
		var all: int = list.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
		side.add_child(Look.note(Game.say("route.to", {"town": tr(b.town_name()), "n": roundi(all * r.size / minutes)}), 350, 18, Look.RUST))
		for good: String in list:
			var name := Look.label(tr("good." + good), 17)
			name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name.clip_text = true
			var n := Look.label(str(list[good]), 18, Look.INK, true)
			n.custom_minimum_size.x = 30
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var row := Look.row([Look.icon(good, 28), name, _nudge("−", func() -> void: realm.set_load(r, from, good, list[good] - 5)), n,
				_nudge("+", func() -> void: realm.set_load(r, from, good, list[good] + 5), tr("route.full") if all >= realm.team_load() else ""),
				Look.label("%d → %d" % [a.stock[good], b.stock[good]], 16, Look.FADED)], 6)
			row.mouse_filter = Control.MOUSE_FILTER_PASS
			row.tooltip_text = Game.say("route.stock", {"what": tr("good." + good), "a": a.stock[good], "b": b.stock[good], "from": tr(a.town_name()), "to": tr(b.town_name())})
			side.add_child(row)
		if _adding == from:
			var goods := HFlowContainer.new()
			for good: String in Data.goods:
				if a.seen.has(good) and not list.has(good):
					var pick := Look.button("", func() -> void:
						realm.set_load(r, from, good, 10)
						_adding = ""
						_again(), Game.say("route.stock", {"what": tr("good." + good), "a": a.stock[good], "b": b.stock[good], "from": tr(a.town_name()), "to": tr(b.town_name())}))
					pick.icon = load("res://assets/icons/%s.png" % good)
					pick.add_theme_constant_override("icon_max_width", 28)
					goods.add_child(pick)
			side.add_child(goods)
		elif all < realm.team_load():
			side.add_child(Look.button(tr("route.add"), func() -> void:
				_adding = from
				_again()))
		var steps := [0, 10, 20, 40, 80]
		side.add_child(Look.row([_wide(Look.note(Game.say("route.keep", {"town": tr(a.town_name())}), 0, 17, Look.FADED)), Look.button(str(r.keep[from]), func() -> void:
			r.keep[from] = steps[(steps.find(r.keep[from]) + 1) % steps.size()]
			_again())], 8))
		side.add_child(HSeparator.new())
	var size_now := Look.label(str(r.size), 18, Look.INK, true)
	side.add_child(Look.row([Look.label(tr("route.teams"), 18), _nudge("−", realm.more_teams.bind(r, -1), "" if r.size > 1 else tr("route.one")), size_now,
		_nudge("+", realm.more_teams.bind(r, 1), "" if realm.spare_carts() > 0 else tr("route.no_cart")), Look.label(Game.say("route.carts", {"n": realm.spare_carts()}), 17, Look.FADED)], 8))
	for p in realm.parties:
		if p.kind == "route" and p.from in r.ends and p.to in r.ends:
			side.add_child(Look.note(Game.say("route.on_road", {"to": tr(realm.known_as(p.to)), "what": Hud.goods_text(p.load) if not p.load.is_empty() else tr("route.empty"), "n": ceili(p.left / (1.0 + realm.power("march")))}), 350, 17, Look.SEA))
	for at: String in r.teams:
		side.add_child(Look.note(Game.say("route.rests" if r.rest else "route.waits", {"town": tr(realm.known_as(at))}), 350, 17, Look.SEA))
	side.add_child(Look.row([Look.button(tr("route.resume" if r.rest else "route.rest"), func() -> void:
		r.rest = not r.rest
		_again()), Look.button(tr("route.close"), func() -> void:
		realm.routes.erase(r)
		_way_to = ""
		_again())], 8))
	side.add_child(Look.button(tr("route.back"), func() -> void:
		_way_to = ""
		_again()))


## A small button that changes a number; without a reason why not it can be pressed.
func _nudge(sign: String, action: Callable, why_not := "") -> Button:
	var b := Look.button(sign, func() -> void:
		action.call()
		_again(), Hud._wrap(why_not))
	b.disabled = why_not != ""
	b.custom_minimum_size.x = 34
	return b


## A small tribe in the forests: how far it trusts us, what it likes, what it pays, and the three ways to make it part of the land.
func _tribe(side: VBoxContainer, id: String) -> void:
	var a := realm.abroad
	var t: Dictionary = a.tribes[id]
	var folk := Abroad.folk(id)
	var bar := Hud.Bar.new(Look.LEAF if t.trust >= float(Data.rules.tribe.treaty) else Look.HONEY)
	bar.show_value(t.trust / 100.0)
	var trust := Look.row([Look.label(Game.say("tribe.trust", {"n": int(t.trust)}), 18), bar], 10)
	trust.mouse_filter = Control.MOUSE_FILTER_PASS
	trust.tooltip_text = Hud._wrap(Game.say("tribe.trust.d", {"treaty": int(Data.rules.tribe.treaty), "wedding": int(Data.rules.tribe.wedding)}))
	side.add_child(Look.title(tribe_name(id), 26))
	side.add_child(Look.label(tr("plot." + id), 18, Look.FADED))
	side.add_child(Look.note(tr("plot.%s.d" % id), 350, 18))
	side.add_child(Look.label(Game.say("tribe.d", {"n": folk.families, "men": folk.men}), 18))
	side.add_child(Look.label(tr("tribe." + (t.bond if t.bond != "" else "free")), 19, {"": Look.FADED, "treaty": Look.LEAF, "forced": Look.BLOOD}[t.bond], true))
	side.add_child(trust)
	var pays := Look.row([Look.label(tr("tribe.pays"), 17, Look.FADED)], 5)
	for good: String in folk.pays:
		pays.add_child(Look.label(str(int(folk.pays[good])), 18, Look.INK, true))
		pays.add_child(_icons([good]))
	side.add_child(pays)
	side.add_child(Look.row([Look.label(tr("talk.likes"), 17, Look.FADED), _icons(folk.likes)], 8))
	var gifts := Look.row([Look.label(tr("talk.gift"), 17, Look.FADED)], 6)
	if t.gift == realm.season_count():
		gifts = Look.row([_wide(Look.note(tr("talk.season"), 0, 17, Look.FADED))])
	else:
		var goods := realm.gifts(id)
		for good: String in goods:
			gifts.add_child(_buy("", good, realm.gift_cost(good), func() -> void: a.give(id, good), Game.say("talk.give", {"what": tr("good." + good)})))
		if goods.is_empty():
			gifts.add_child(Look.label(tr("talk.no_gift"), 17, Look.FADED))
	side.add_child(gifts)
	if t.bond == "":
		_way(side, "tribe.sign", a.why_no_treaty(id), {}, func() -> void: a.treaty(id))
	_way(side, "tribe.wed", a.why_no_wedding(id), {"n": ceili(realm.home().families / 6.0)}, func() -> void: a.wed(id))
	if t.bond == "":
		_way(side, "tribe.storm", a.why_no_storm(id), {}, func() -> void: realm.march(realm.home(), id))


## A button for something that may not be possible yet, and why not.
func _way(side: VBoxContainer, key: String, why: String, facts: Dictionary, action: Callable) -> void:
	var b := Look.button(tr(key), func() -> void:
		action.call()
		if realm.field == null:
			_again(), Hud._wrap(Game.say(key + ".d", facts)))
	b.disabled = why != ""
	side.add_child(b)
	if why != "":
		side.add_child(Look.note(tr(why), 350, 17, Look.FADED))


## Somebody who builds a town in the name of the prince.
func _steward(side: VBoxContainer, town: Village) -> void:
	var s := town.steward
	side.add_child(HSeparator.new())
	side.add_child(Look.title(tr("steward.title"), 22))
	if not realm.known.has("stewards"):
		side.add_child(Look.note(tr("steward.none"), 350, 18, Look.FADED))
	elif s.is_empty():
		side.add_child(Look.note(tr("steward.send.d"), 350, 18, Look.FADED))
		if not _picking:
			side.add_child(Look.button(tr("steward.send"), func() -> void:
				_picking = true
				_again()))
			return
		for b: Control in _candidates("steward:" + town.plot, func(who: Dictionary) -> void:
			realm.court.send_steward(town, who)
			_picking = false):
			side.add_child(b)
	else:
		side.add_child(Look.label(_who(s), 18, Look.LEAF))
		side.add_child(Look.label(tr("steward.goal"), 18))
		var goals := GridContainer.new()
		goals.columns = 2
		for goal: String in STEWARD:
			var b := Look.button(tr("steward." + goal), func() -> void:
				s.goal = goal
				_again(), Hud._wrap(tr("steward.%s.d" % goal)))
			b.toggle_mode = true
			b.set_pressed_no_signal(s.goal == goal)
			b.icon = load("res://assets/icons/%s.png" % STEWARD[goal])
			b.add_theme_constant_override("icon_max_width", 26)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			goals.add_child(b)
		side.add_child(goals)
		side.add_child(Look.button(tr("steward.recall"), func() -> void:
			realm.court.recall_steward(town)
			_again()))


## The ships are loaded: a click puts five pieces of a good on board, the other button takes them off again.
func _voyage(side: VBoxContainer) -> void:
	var a := realm.abroad
	var stock := realm.home().stock
	var why := a.why_no_voyage()
	side.add_child(HSeparator.new())
	side.add_child(Look.title(tr("voyage.title"), 22))
	side.add_child(Look.note(tr("voyage.d"), 350, 18))
	if why in ["why.voyage.ships", "why.voyage.out"]:
		side.add_child(Look.note(tr(why), 350, 18, Look.FADED if why.ends_with("ships") else Look.SEA))
		return
	if _cargo.is_empty():
		_cargo = a.good_cargo()
	var pieces := func() -> int: return _cargo.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	side.add_child(Look.label(Game.say("voyage.hold", {"n": pieces.call(), "all": a.hold()}), 19, Look.RUST, true))
	var goods := HFlowContainer.new()
	goods.custom_minimum_size.x = 350
	for good: String in Data.rules.voyage.wants:
		if stock[good] <= 0:
			continue
		var load := func(by: int) -> void:
			_cargo[good] = clampi(_cargo.get(good, 0) + by, 0, mini(stock[good], _cargo.get(good, 0) + a.hold() - pieces.call()))
			_again()
		var b := Look.button(str(_cargo.get(good, 0)), func() -> void: load.call(5),
			Hud._wrap(Game.say("voyage.price", {"good": tr("good." + good), "n": _cargo.get(good, 0), "have": stock[good], "price": a.price(good), "worth": float(Data.goods[good].worth)})) + "\n" + tr("voyage.more"))
		b.icon = load("res://assets/icons/%s.png" % good)
		b.add_theme_constant_override("icon_max_width", 28)
		b.custom_minimum_size.x = 82
		b.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
				load.call(-5))
		goods.add_child(b)
	side.add_child(goods)
	var most := mini(int(Data.rules.voyage.most_men), a.riders().values().reduce(func(sum: int, n: int) -> int: return sum + n, 0))
	_guards = mini(_guards, most)
	var guards := Look.label(Game.say("voyage.guards", {"n": _guards}), 18)
	guards.mouse_filter = Control.MOUSE_FILTER_PASS
	guards.tooltip_text = Hud._wrap(tr("voyage.guards.d"))
	var row := Look.row([guards, _gap()], 6)
	for by: Array in [["–", -2], ["+", 2]]:
		var b := Look.button(by[0], func() -> void:
			_guards = clampi(_guards + by[1], 0, most)
			_again())
		b.custom_minimum_size.x = 40
		row.add_child(b)
	side.add_child(row)
	side.add_child(Look.label(Game.say("voyage.risk", {"n": roundi(a.danger() * 10.0)}), 18, Look.BLOOD if a.danger() > 0.35 else Look.FADED))
	var go := Look.button(tr("voyage.go"), func() -> void:
		for good: String in _cargo.keys():
			if _cargo[good] == 0:
				_cargo.erase(good)
		if a.sail(_cargo, _guards):
			_cargo = {}
		_again())
	go.disabled = why != "" or pieces.call() == 0
	side.add_child(go)
	if why != "":
		side.add_child(Look.note(tr(why), 350, 17, Look.FADED))


# --- the stores --------------------------------------------------------------

func _stores() -> Control:
	var sides := Look.row([], 8)
	for side: Array in [["stores.stock", false], ["stores.flows", true]]:
		var b := Look.button(tr(side[0]), func() -> void:
			_flowing = side[1]
			_again())
		b.toggle_mode = true
		b.set_pressed_no_signal(_flowing == side[1])
		sides.add_child(b)
	var body := _flows() if _flowing else _stock()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return Look.column([sides, body], 10)


## What was made of every good and what was used, and how long it lasts that way. Beside it where one good comes from and where it goes.
func _flows() -> Control:
	var year := int(Village.season_start(4) / 60.0)
	var span := clampf(village.time / 60.0 - (village.books.keys().min() if not village.books.is_empty() else 0), 1.0, _span)
	var flows := village.flows(_span)
	var choice := Look.row([Look.label(tr("flows.span"), 18, Look.FADED)], 8)
	for n: int in [5, year]:
		var b := Look.button(Game.say("flows.minutes", {"n": n}) if n < year else tr("flows.year"), func() -> void:
			_span = n
			_again())
		b.toggle_mode = true
		b.set_pressed_no_signal(_span == n)
		choice.add_child(b)
	choice.add_child(_gap())
	choice.add_child(Charts.legend({tr("flows.made"): Charts.PLUS, tr("flows.used"): Charts.MINUS}))
	var wide := get_viewport_rect().size.x > 1560.0
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	var lists: Array[VBoxContainer] = []
	for i in 2 if wide else 1:
		lists.append(VBoxContainer.new())
		lists[i].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lists[i].add_theme_constant_override("separation", 2)
		columns.add_child(lists[i])
	var at := {"timber": 0, "food": 0, "cloth": 1, "ware": 1, "metal": 1, "arms": 1}
	for group: String in at:
		var goods := Data.goods.keys().filter(func(g: String) -> bool: return Data.goods[g].group == group and village.seen.has(g))
		if goods.is_empty():
			continue
		var list := lists[at[group] if wide else 0]
		list.add_child(Look.label(tr("group." + group), 20, Look.RUST, true))
		for good: String in goods:
			if _good == "":
				_good = good
			list.add_child(_flow_row(good, flows.get(good, {"in": 0, "out": 0}), span))
	var left := Look.column([choice, _scroll(columns)], 8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return Look.row([left, _flow_details(flows.get(_good, {"in": 0, "out": 0, "by": {}}), span)], 20)


func _flow_row(good: String, f: Dictionary, span: float) -> Control:
	var b := Look.button("", func() -> void:
		_good = good
		_again(), Hud._wrap(tr("good.%s.d" % good)))
	b.custom_minimum_size.y = 36
	for state: Array in [["normal", 0.0], ["hover", 0.10], ["pressed", 0.18]]:
		b.add_theme_stylebox_override(state[0], Look.flat(Color(Look.HONEY, 0.45) if good == _good else Color(Look.INK, state[1]), Color.TRANSPARENT, 0, 6, Vector2(4, 2)))
	var name := Look.label(tr("good." + good), 18)
	name.custom_minimum_size.x = 130
	var row := Look.row([Look.icon(good, 30), name, Charts.Pair.new(f.in, f.out)], 7)
	for cell: Array in [["+%d" % f.in if f.in else "–", 50, Look.INK], ["−%d" % f.out if f.out else "–", 50, Look.INK], [_runs(good, f, span), 150, Look.BLOOD if f.out > 0 and village.stock[good] == 0 or f.out > f.in and village.stock[good] / float(f.out - f.in) * span < 5.0 else Look.FADED]]:
		var l := Look.label(cell[0], 17, cell[2], cell[1] < 100)
		l.custom_minimum_size.x = cell[1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(l)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Control in row.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	return b


## When the stores will be empty or full if everything goes on like this.
func _runs(good: String, f: Dictionary, span: float) -> String:
	if village.stock[good] == 0:
		return tr("flows.gone")
	if f.in == 0 and f.out == 0:
		return tr("flows.still")
	if village.stock[good] >= village.room(good):
		return tr("flows.is_full")
	var more: float = (f.in - f.out) / span
	var minutes := ceili((village.room(good) - village.stock[good] if more > 0.0 else village.stock[good]) / maxf(absf(more), 0.01))
	return Game.say("flows.full" if more > 0.0 else "flows.empty", {"n": minutes}) if minutes <= 100 else tr("flows.even")


func _flow_details(f: Dictionary, span: float) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 400
	box.add_theme_constant_override("separation", 8)
	if _good == "":
		return box
	box.add_child(Look.row([Look.icon(_good, 54), Look.column([Look.title(tr("good." + _good), 25), Look.label(Game.say("flows.stock", {"n": village.stock[_good], "room": village.room(_good)}), 18, Look.FADED)], 0)], 12))
	var facts := {"made": f.in / span, "used": f.out / span}
	box.add_child(Look.note(Game.say("flows.rate", facts), 400, 19))
	var minutes := []
	var now := int(village.time / 60.0)
	var year := int(Village.season_start(4) / 60.0)
	for minute in range(now - year + 1, now + 1):
		var day := {"in": 0, "out": 0}
		var by: Dictionary = village.books.get(minute, {}).get(_good, {})
		for why: String in by:
			day["in" if by[why] > 0 else "out"] += absi(by[why])
		if minute >= 0:
			var season := Village.season_at(minute * 60.0)
			var middle := int((Village.season_start(season) + Village.season_start(season + 1)) / 120.0) == minute % year
			minutes.append([tr("season.%d" % season) if middle else "", Game.say("flows.when", {"season": tr("season.%d" % Village.season_at(minute * 60.0)), "n": minute % year + 1}), day.in, day.out])
	box.add_child(Charts.UpDown.new(170, minutes, tr("flows.made"), tr("flows.used")))
	for side: Array in [["flows.from", 1, Charts.PLUS, f.in], ["flows.to", -1, Charts.MINUS, f.out]]:
		var keys: Array = f.by.keys().filter(func(why: String) -> bool: return f.by[why] * side[1] > 0)
		keys.sort_custom(func(a: String, b: String) -> bool: return absi(f.by[a]) > absi(f.by[b]))
		if keys.is_empty():
			continue
		box.add_child(Look.label(tr(side[0]), 18, Look.RUST, true))
		for why: String in keys.slice(0, 7):
			var name := Look.label(tr(("b." if Data.buildings.has(why) else "flows.for.") + why), 17)
			name.custom_minimum_size.x = 190
			var bar := Hud.Bar.new(side[2])
			bar.trough = TROUGH
			bar.show_value(absi(f.by[why]) / float(side[3]))
			var n := Look.label(str(absi(f.by[why])), 17, Look.INK, true)
			n.custom_minimum_size.x = 44
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			box.add_child(Look.row([name, bar, n], 8))
	# who could make it, and what keeps them from it
	var idle := village.sites.filter(func(s: Dictionary) -> bool: return s.built >= 1.0 and (Data.buildings[s.type].get("crops", {}).has(_good) and s.get("crop", "") == _good
			or Data.buildings[s.type].get("recipes", []).any(func(r: Dictionary) -> bool: return r.makes.has(_good) and village.can_use(r))))
	if not idle.is_empty():
		box.add_child(Look.label(tr("flows.makers"), 18, Look.RUST, true))
		var states := {}
		for s: Dictionary in idle:
			var state := "%s: %s" % [play.hud.called(s), Hud.note_text(s) if s.staffed else tr("flows.nobody")]
			states[state] = states.get(state, 0) + 1
		for state: String in states:
			box.add_child(Look.note(("%d × " % states[state] if states[state] > 1 else "") + state, 400, 17))
	# what the other towns have of it
	var others := realm.towns.filter(func(t: Village) -> bool: return t != village and (t.stock[_good] > 0 or t.flows(int(span)).has(_good)))
	if not others.is_empty():
		box.add_child(Look.label(tr("flows.elsewhere"), 18, Look.RUST, true))
		for t: Village in others:
			var g: Dictionary = t.flows(int(span)).get(_good, {"in": 0, "out": 0})
			var more: float = (g.in - g.out) / span
			var name := Look.label(tr(t.town_name()), 17)
			name.custom_minimum_size.x = 120
			name.clip_text = true
			box.add_child(Look.row([name, _wide(Look.note(Game.say("flows.there", {"n": t.stock[_good], "more": ("+" if more >= 0.0 else "−") + Game.number(absf(more))}), 0, 16, Look.FADED)), Look.button(tr("flows.fetch"), func() -> void:
				var r := realm.open_route(t.plot, village.plot)
				if not r.goods[t.plot].has(_good):
					realm.set_load(r, t.plot, _good, 10)
				_chosen = village.plot
				_way_to = t.plot
				_adding = ""
				open("realm"), Hud._wrap(Game.say("flows.fetch.d", {"what": tr("good." + _good), "town": tr(t.town_name())})))], 8))
	return _scroll_narrow(box)


static func _scroll_narrow(inside: Control) -> ScrollContainer:
	var s := _scroll(inside)
	s.size_flags_horizontal = Control.SIZE_FILL
	s.custom_minimum_size.x = inside.custom_minimum_size.x + 14
	return s


func _stock() -> Control:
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


## How many sleds go north, and what that takes.
func _sleds() -> Control:
	var o := realm.omens
	var most := o.most_sleds()
	_sleds_out = clampi(_sleds_out, mini(1, most), most)
	var back := Look.button(tr("menu.back"), play.close_menu)
	var box := [Look.title(tr("omen.rise"), 36), Look.note(tr("trek.plan.d"), 760, 21)]
	if most == 0:
		return Look.column(box + [Look.note(Game.say("trek.plan.none", Data.rules.trek.takes), 760, 20, Look.BLOOD), Look.row([back])], 16)
	var row := Look.row([Look.icon("sled", 44), Look.label(tr("trek.plan.sleds"), 24)], 14)
	for by: Array in [["–", -1], ["+", 1]]:
		if by[1] > 0:
			var n := Look.label(str(_sleds_out), 34, Look.RUST, true)
			n.custom_minimum_size.x = 48
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			row.add_child(n)
		var b := Look.button(by[0], func() -> void:
			_sleds_out += by[1]
			_again())
		b.disabled = _sleds_out + by[1] < 1 or _sleds_out + by[1] > most
		b.custom_minimum_size.x = 46
		row.add_child(b)
	var load := Look.row([Look.label(tr("trek.plan.takes"), 20, Look.FADED)], 18)
	var gear := Omens.gear(_sleds_out)
	for what: Array in [["elk", "good.elk", gear.elk], ["wood", "good.wood", gear.wood], ["bread", "group.food", gear.food], ["family", "trek.plan.families", _sleds_out]]:
		load.add_child(Look.row([Look.icon(what[0], 30), Look.label("%d %s" % [what[2], tr(what[1])], 20)], 7))
	var go := Look.button(tr("trek.plan.go"), func() -> void:
		Sound.ui("horn")
		o.set_out(_sleds_out))
	go.add_theme_font_size_override("font_size", 24)
	return Look.column(box + [row, load, Look.row([go, back], 12)], 18)


func _finish() -> Control:
	realm.told_finish = true
	return _tale(tr("finish.title"), tr("finish.d"))
