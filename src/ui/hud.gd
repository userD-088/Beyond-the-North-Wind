class_name Hud extends CanvasLayer
## Everything drawn over the village while playing. It only shows what Play and Village know and hands clicks on.

## Goods in the row at the top, as far as the town knows them. "food" is everything that can be eaten.
const CHIPS := ["wood", "planks", "food", "fur", "clothes", "mead", "tools", "iron", "silver", "spear"]
const TABS := {"home": "house", "food": "bread", "wood": "axe", "stone": "brick", "craft": "linen", "metal": "iron", "trade": "silver", "war": "shield", "great": "greathall"}
## The large pages with their pictures; F1 to F4 and F6 open the most important ones.
const PAGES := {"goals": "banner", "people": "family", "learn": "idea", "thing": "thing", "court": "highfort", "crown": "crown", "faith": "candle", "gods": "idol", "talk": "horn", "realm": "map", "stores": "store"}
const FROM := {"court": 3, "crown": 4, "faith": 4}      # the age in which a page begins to matter: only a prince holds court
## What each kind of warrior is known by.
const ARMS := {"ram": "ram", "mailed": "mail", "lancer": "lamellar", "engine": "engine", "cataphract": "lamellar", "orderknight": "mail", "wolf": "fur", "volgarider": "hornbow", "manyguard": "armour", "crossbow": "crossbow", "fireman": "greekfire", "guard": "armour", "horsebow": "hornbow", "horseman": "horse", "axeman": "axe", "shield": "shield", "spear": "spear", "bow": "bow", "archer": "tower"}

var play: Play
var village: Village
var realm: Realm
var advice_key := ""

var _root := Control.new()
var _live := {"top": [], "bar": [], "site": [], "work": [], "war": [], "places": []}   # panel -> [[control, what keeps it up to date], ...]
var _news := VBoxContainer.new()
var _places := VBoxContainer.new()    # the towns of the realm
var _tab := "wood"
var _tabs := HBoxContainer.new()
var _signs := HBoxContainer.new()     # the large pages
var _bar_shape := ""
var _roomy := true                     # there is room for words on the tabs
var _mustering := false
var _levy_off := {}                   # kinds that shall stay at home
var _line := HBoxContainer.new()      # the row at the top
var _chips := {}                       # good -> its number up there
var _work_frame: ScrollContainer
var _bar: PanelContainer
var _flow := HFlowContainer.new()
var _advice: PanelContainer
var _advice_text: Label
var _advice_now := {}
var _site := PanelContainer.new()
var _work := PanelContainer.new()
var _war := PanelContainer.new()
var _hint := PanelContainer.new()
var _question: Question
var _hint_text := Look.label("", 18)
var _card := VBoxContainer.new()
var _card_run: Tween
var _wait := 0.0
var _round := 0
var _war_shape := ""
var _shown_advice := ""
var _work_shape := ""
var _crews := {}            # type -> all workshops of that kind, for the list of all work


## A thin bar with a value from 0 to 1.
class Bar extends Control:
	var value := 1.0
	var color := Color.WHITE
	var trough := Color(0, 0, 0, 0.5)

	func _init(c: Color, wide := 120.0) -> void:
		color = c
		custom_minimum_size = Vector2(wide, 9)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_value(v: float) -> void:
		value = clampf(v, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), trough)
		draw_rect(Rect2(Vector2(1, 1), Vector2((size.x - 2) * value, size.y - 2)), color)


## The year on a slice of a tree. It goes round once, with the marks of what is known to come and a sun for today.
class YearRing extends Control:
	const COLORS := [Color(0.40, 0.60, 0.20), Color(0.93, 0.66, 0.13), Color(0.74, 0.28, 0.10), Color(0.32, 0.54, 0.80)]
	const R := 37.0
	var village: Village

	func _init(v: Village) -> void:
		village = v
		custom_minimum_size = Vector2(104, 104)
		size = custom_minimum_size
		tooltip_text = "year.tip"

	static func _angle(seconds: float) -> float:
		return TAU * seconds / Village.season_start(4) - PI * 0.5

	func _draw() -> void:
		draw_style_box(Look.skin("ring", [1, 1, 1, 1], [0, 0, 0, 0], [0, 0, 0, 0]), Rect2(Vector2.ZERO, size))
		var middle := size * 0.5
		var now := _angle(village.clock())
		for i in 4:
			var from := _angle(Village.season_start(i)) + 0.05
			var to := _angle(Village.season_start(i + 1)) - 0.05
			draw_arc(middle, R, from, to, 24, Color(COLORS[i], 0.38), 8.0, true)
			if now > from:
				draw_arc(middle, R, from, minf(now, to), 24, COLORS[i], 8.0, true)
		draw_string(Look.TITLE, Vector2(0, middle.y + 11), str(village.year() + 1), HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color(0.25, 0.13, 0.06))
		for m: Array in _marks():
			var p := middle + Vector2.from_angle(_angle(m[0])) * R
			draw_circle(p, 5.6, Color(0.16, 0.08, 0.04), true, -1.0, true)
			draw_circle(p, 4.2, m[1], true, -1.0, true)
		var sun := middle + Vector2.from_angle(now) * R
		for k in 8:
			var ray := Vector2.from_angle(k * TAU / 8.0)
			draw_line(sun + ray * 6.0, sun + ray * 11.0, Color(0.16, 0.08, 0.04), 4.0, true)
			draw_line(sun + ray * 6.0, sun + ray * 10.5, Color(1.0, 0.84, 0.40), 2.0, true)
		draw_circle(sun, 7.4, Color(0.16, 0.08, 0.04), true, -1.0, true)
		draw_circle(sun, 6.0, Color(1.0, 0.84, 0.40), true, -1.0, true)

	func _marks() -> Array:
		var list := []
		for v: Dictionary in [village.visit] + village.visits:
			if not v.is_empty():
				list.append([float(v.minute) * 60.0, Look.TURQUOISE, "year.trader"])
		for i in 4:
			list.append([float(Data.rules.feast.minutes[i]) * 60.0, Look.CREAM, "year.feast.%d" % i])
		if village.scouted() and village.raid.has("way"):
			list.append([village.raid_at, Color(0.95, 0.22, 0.12), "year.raid"])
		return list

	func _get_tooltip(at: Vector2) -> String:
		for m: Array in _marks():
			if (size * 0.5 + Vector2.from_angle(_angle(m[0])) * R).distance_to(at) < 10.0:
				return tr(m[2])
		return tr("year.tip")


func _init(of: Play) -> void:
	play = of
	village = of.village
	realm = of.realm
	_question = Question.new(of)
	layer = 5


func _ready() -> void:
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Look.theme()
	add_child(_root)
	_root.add_child(Names.new(play))
	_root.add_child(Overlay.new(play))
	_make_top()
	_make_pages()
	_make_left()
	_make_news()
	_make_bar()
	if village.trial is Trek:
		_line.get_child(-2).hide()
		_line.get_child(-3).hide()
	elif village.trial:
		_make_trial()
	elif village.quest != "":
		_make_visit()
	for p: Array in [[_site, Control.PRESET_BOTTOM_RIGHT, -1, "site"], [_war, Control.PRESET_BOTTOM_LEFT, 1, "war"]]:
		var panel: PanelContainer = p[0]
		_root.add_child(panel)
		panel.set_anchors_and_offsets_preset(p[1], Control.PRESET_MODE_MINSIZE, 14)
		panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN if p[2] < 0 else Control.GROW_DIRECTION_END
		panel.hide()
	_root.add_child(_question)
	_make_hint_and_card()
	_root.resized.connect(_fit)
	_fit()
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_work_shape = ""
		_war_shape = ""
		_bar_shape = ""
		show_site()
		refresh()


# --- making the panels -------------------------------------------------------

## Remembers how to keep a control up to date and does it once.
func _keep(panel: String, control: Control, update: Callable) -> Control:
	_live[panel].append([control, update])
	return control


func _empty(panel: PanelContainer, key: String) -> void:
	_live[key].clear()
	for c in panel.get_children():
		panel.remove_child(c)
		c.queue_free()
	panel.size = Vector2.ZERO


func _make_top() -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", Look.skin("beam", [1, 1, 1, 28], [0, 0, 0, 28], [18, 6, 18, 6]))
	_root.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var line := _line
	bar.add_child(line)
	var name := _keep("top", Look.title("", 19), func(l: Label) -> void: l.text = tr(realm.place_name()) if realm.place_name() != "" else tr("age.%d" % realm.age)) as Label
	var season := _keep("top", Look.label("", 17, Look.CREAM), func(l: Label) -> void:
		var night: String = {"watch": "top.watch", "torch": "top.torch"}.get(village.trial.kind if village.trial else "", "")
		l.text = tr(night) if night else Game.say("top.season", {"age": tr("age.%d" % realm.age), "season": tr("season.%d" % village.season()), "year": village.year() + 1})) as Label
	var when := Button.new()
	when.flat = true
	when.pressed.connect(func() -> void: play.open_page("goals"))
	var words := Look.column([name, season], -5)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	when.add_child(words)
	_keep("top", when, func(b: Button) -> void:
		b.custom_minimum_size = Vector2(maxf(words.get_combined_minimum_size().x + 14.0, 160.0), words.get_combined_minimum_size().y)
		b.tooltip_text = _wrap(tr("age.%d.d" % realm.age) + " " + tr("page.goals.d")))
	var year := _keep("top", YearRing.new(village), func(y: YearRing) -> void: y.queue_redraw())
	year.position = Vector2(8, 3)
	_root.add_child(year)
	line.add_child(_space(Vector2(88, 0)))
	line.add_child(when)
	var speeds := HBoxContainer.new()
	speeds.add_theme_constant_override("separation", 4)
	for s: Array in [[0.0, "II", "speed.pause"], [0.5, "½×", "speed.half"], [1.0, "1×", "speed.one"], [2.0, "2×", "speed.two"]]:
		var b := Look.button(s[1], (func() -> void: play.toggle_pause()) if s[0] == 0.0 else (func() -> void: play.set_speed(s[0])), s[2])
		b.toggle_mode = true
		b.custom_minimum_size.x = 48
		speeds.add_child(_keep("top", b, func(c: Button) -> void:
			c.set_pressed_no_signal(play.paused if s[0] == 0.0 else (not play.paused and is_equal_approx(play.speed, s[0])))
			c.visible = s[0] != 0.5 or village.cozy))
	line.add_child(speeds)
	line.add_child(_gap())
	for good: String in CHIPS:
		_chips[good] = _chip(good)
		line.add_child(_chips[good])
	line.add_child(_gap())
	var families := Look.button("", func() -> void:
		_work.visible = not _work.visible
		refresh())
	families.icon = load("res://assets/icons/family.png")
	families.add_theme_constant_override("icon_max_width", 30)
	line.add_child(_keep("top", families, func(b: Button) -> void:
		b.text = "%d / %d" % [village.families, village.homes()]
		var short := village.homes() < village.families and village.season() >= Village.AUTUMN
		b.tooltip_text = Game.say("families.tip", {"heads": village.people.count().heads, "n": village.families, "homes": village.homes(), "free": village.free_families()}) + ("\n" + tr("families.no_homes") if short else "")
		b.add_theme_color_override("font_color", Look.ALARM if short else (Look.GREEN if village.free_families() > 0 else Look.CREAM))))
	var loyalty := Look.row([Look.icon("loyalty"), Look.label("", 22, Look.CREAM, true)], 6)
	line.add_child(_keep("top", loyalty, func(r: HBoxContainer) -> void:
		var l: Label = r.get_child(1)
		l.text = "%d %%" % village.loyalty
		l.add_theme_color_override("font_color", Look.CREAM if village.loyalty >= 60.0 else (Look.HONEY if village.loyalty >= 35.0 else Look.ALARM))
		r.tooltip_text = _loyalty_tip()))
	line.add_child(Look.button("menu.open", func() -> void: play.open_menu()))
	(line.get_child(-1) as Button).tooltip_text = "Esc"


func _gap() -> Control:
	var c := _space(Vector2.ZERO)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


func _space(least: Vector2) -> Control:
	var c := Control.new()
	c.custom_minimum_size = least
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## What every estate thinks and why.
func _loyalty_tip() -> String:
	var lines: Array[String] = [Game.say("loyalty.tip", {"n": int(village.loyalty)})]
	var heads := village.heads()
	for e: String in Village.ESTATES:
		if heads[e] > 0:
			lines.append("%s (%d): %d %%" % [tr("estate." + e), heads[e], village.moods[e]])
	return "\n".join(lines)


## A good only shows once the town has seen it.
func _chip(good: String) -> Control:
	var chip := _keep("top", Look.row([Look.icon("bread" if good == "food" else good), Look.label("", 22, Look.CREAM, true)], 6), func(r: HBoxContainer) -> void:
		r.visible = good in ["wood", "food"] or village.seen.has(good)
		if not r.visible or village.camp:
			r.visible = false
			return
		var amount: int = village.food() if good == "food" else village.stock[good]
		var full: bool = good != "food" and amount >= village.room(good)
		var l: Label = r.get_child(1)
		l.text = str(amount)
		l.add_theme_color_override("font_color", Look.HONEY if full else (Look.ALARM if amount == 0 and good in ["wood", "food"] else Look.CREAM))
		var tip := ""
		if good == "food":
			tip = tr("group.food") + "\n" + _group_list("food") + "\n" + Game.say("good.lasts", {"n": village.food() / maxf(village.people.mouths() * (1.0 - village.power("less_food")), 1.0)})
		else:
			tip = tr("good." + good) + "\n" + _wrap(tr("good." + good + ".d")) + "\n" + Game.say("good.room", {"held": amount, "room": village.room(good)})
			if good == "wood" and village.season() == Village.WINTER:
				tip += "\n" + Game.say("good.lasts", {"n": village.stock.wood / maxf(village.families * (1.0 - village.power("less_wood")), 1.0)})
			tip += "\n\n" + tr("group." + Data.goods[good].group) + "\n" + _group_list(Data.goods[good].group)
		r.tooltip_text = tip + "\n" + tr("good.click"))
	chip.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			play.open_page("stores", "" if good == "food" else good))
	return chip


func _group_list(group: String) -> String:
	var parts: Array[String] = []
	for good: String in Data.goods:
		if Data.goods[good].group == group and village.seen.has(good):
			parts.append("%s %d" % [tr("good." + good), village.stock[good]])
	return _wrap(", ".join(parts), 44)


## Painted signs that hang from the beam at the top: the pages about the whole people. One that swings has something to decide.
func _make_pages() -> void:
	_signs.add_theme_constant_override("separation", 9)
	for page: String in PAGES:
		var b := Look.button("", func() -> void:
			Sound.ui("click")
			play.open_page(page))
		b.icon = load("res://assets/icons/%s.png" % PAGES[page])
		b.expand_icon = true
		b.custom_minimum_size = Vector2(56, 62)
		b.pivot_offset = Vector2(28, 0)
		for state: Array in [["normal", "medal"], ["hover", "medal_hover"], ["pressed", "medal_down"]]:
			b.add_theme_stylebox_override(state[0], Look.skin(state[1], [1, 1, 1, 1], [0, 0, 0, 0], [11, 16, 11, 12]))
		_signs.add_child(_keep("top", b, func(c: Button) -> void:
			var calls := _calls(page)
			c.visible = has_page(page, realm)
			c.set_meta("calls", calls)
			c.tooltip_text = tr("page." + page) + "\n" + _wrap(tr("page.%s.d" % page)) + ("\n" + tr("page.%s.calls" % page) if calls else "")))
	_root.add_child(_signs)
	_signs.position.y = 48
	_keep("top", _signs, func(p: Control) -> void: p.visible = not village.camp)


static func has_page(page: String, realm: Realm) -> bool:
	return realm.age >= int(FROM.get(page, 1))


func _swing() -> void:
	var beat := Time.get_ticks_msec() * 0.001
	for b: Button in _signs.get_children():
		var calls: bool = b.get_meta("calls", false)
		b.rotation = sin(beat * 3.2) * 0.13 if calls else 0.0
		b.modulate = Color.WHITE.lerp(Color(1.6, 1.35, 0.9), 0.5 + 0.5 * sin(beat * 3.2)) if calls else Color.WHITE


## Is there something to decide on this page?
func _calls(page: String) -> bool:
	match page:
		"goals": return realm.can_elect() or realm.all_done() and not realm.told_finish
		"learn": return "" in realm.masters and Data.inventions.keys().any(func(id: String) -> bool: return realm.why_not_learn(id) == "" and realm.master_on(id) < 0)
		"thing": return realm.why_no_vote() == "" and realm.laws.size() < realm.law_slots()
		"talk": return not realm.demand.is_empty()
		"realm": return realm.reached() != ""
		"crown": return realm.age >= 4 and realm.crown.crowned < 0 and realm.crown.why_not_crown() == ""
		"faith": return realm.age >= 4 and realm.crown.why_not_believe() == ""
		"court": return realm.age >= 3 and (not realm.court.request.is_empty() or realm.known.has("court_offices") and realm.court.offices.size() < Data.court.offices.size())
	return false


## Somebody wants an answer. Whoever only asks for a favour waits in the hall.
func ask() -> void:
	if play.menu == null and not village.battle.raiding() and not realm.demand.is_empty():
		play.open_page("talk")


func _make_left() -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.position = Vector2(14, 80)
	column.add_theme_constant_override("separation", 10)
	_root.add_child(column)
	_advice_text = Look.note("", 330, 19, Look.INK)
	_advice = Look.panel(Look.column([Look.title("advice", 19, Look.RUST), _advice_text], 2))
	_advice.add_theme_stylebox_override("panel", Look.skin("note", [30, 10, 10, 10], [4, 4, 4, 4], [32, 9, 15, 11]))
	_advice.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_advice.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_follow_advice())
	column.add_child(Look.row([_space(Vector2(94, 36)), _advice]))      # beside the slice of the tree
	_work.hide()
	_work.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_work)
	_places.add_theme_constant_override("separation", 4)
	_places.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_places)


## The towns of the realm at the edge, each with a click away. Made anew whenever one is founded, joins or leaves.
func _fill_places() -> void:
	_live.places.clear()
	for c in _places.get_children():
		_places.remove_child(c)
		c.queue_free()
	for t in realm.towns:
		var b := Look.button("", func() -> void: realm.visit_town(t.plot))
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_places.add_child(_keep("places", b, func(c: Button) -> void:
			c.set_pressed_no_signal(t == village)
			c.text = "%s  %d" % [tr(t.town_name()), t.families]
			c.icon = load("res://assets/icons/family.png")
			c.add_theme_constant_override("icon_max_width", 26)
			c.add_theme_color_override("font_color", Look.ALARM if t.battle.raiding() or t.want.values().any(func(w: float) -> bool: return w > 0.0) else Look.CREAM)))
	_places.visible = realm.towns.size() > 1 and not village.camp


func _follow_advice() -> void:
	if _advice_now.has("site"):
		var s := village.site(_advice_now.site)
		play.pick(s)
		play.eye.go(Village.middle(s))
	elif _advice_now.has("type"):
		play.take_building(_advice_now.type)
	elif advice_key == "chop":
		play.take_tool(Play.Tool.CHOP)
		play.eye.go(Vector2(Village.FIRE.x, village.land.river_z(Village.FIRE.x) + 8.0), 75.0)
	elif _advice_now.has("page"):
		play.open_page(_advice_now.page, _advice_now.get("of", ""))
	elif _advice_now.has("town"):
		realm.visit_town(_advice_now.town)
	elif advice_key == "muster":
		play.muster()
	elif village.under_arms():
		play.select_all()
	Sound.ui("click")


func _make_news() -> void:
	_news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_news.add_theme_constant_override("separation", 6)
	_root.add_child(_news)
	_news.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	_news.grow_horizontal = Control.GROW_DIRECTION_BEGIN


func _make_bar() -> void:
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs.add_theme_constant_override("separation", 4)
	for tab: String in TABS:
		var b := Look.button(tab, func() -> void:
			Sound.ui("click")
			_tab = tab
			refresh())
		b.toggle_mode = true
		b.icon = load("res://assets/icons/%s.png" % TABS[tab])
		b.add_theme_constant_override("icon_max_width", 26)
		b.add_theme_font_size_override("font_size", 17)
		for state: Array in [["normal", "button"], ["hover", "button_hover"], ["pressed", "button_down"], ["hover_pressed", "button_down"]]:
			b.add_theme_stylebox_override(state[0], Look.plank(state[1], Vector2(11, 8)))
		_tabs.add_child(_keep("top", b, func(c: Button) -> void:
			c.set_pressed_no_signal(_tab == tab)
			c.text = tr("tab." + tab) if _roomy else ""
			c.tooltip_text = tr("tab." + tab)
			c.visible = _types(tab).size() > 0
			var wanted: String = _advice_now.get("type", "")
			c.modulate = Color(1.35, 1.18, 0.85) if wanted != "" and _tab != tab and Data.buildings[wanted].tab == tab and Game.settings.advice else Color.WHITE))
	_tabs.add_child(_gap())
	for tool: Array in [["pull", "axe", Play.Tool.PULL], ["chop", "ice", Play.Tool.CHOP]]:
		var b := Look.button("", func() -> void: play.take_tool(tool[2]))
		b.toggle_mode = true
		b.icon = load("res://assets/icons/%s.png" % tool[1])
		b.add_theme_constant_override("icon_max_width", 28)
		_tabs.add_child(_keep("top", b, func(c: Button) -> void:
			c.set_pressed_no_signal(play.tool == tool[2])
			c.visible = tool[0] == "pull" or village.land.frozen
			c.tooltip_text = tr("tool." + tool[0]) + "\n" + _wrap(tr("tool." + tool[0] + ".d"))))
	var call_up := Look.button("", func() -> void:
		_mustering = not _mustering
		_war_shape = ""
		refresh())
	call_up.icon = load("res://assets/icons/spear.png")
	call_up.add_theme_constant_override("icon_max_width", 28)
	_tabs.add_child(_keep("top", call_up, func(c: Button) -> void:
		c.visible = not village.under_arms() and village.levy().values().any(func(n: int) -> bool: return n > 0)
		c.tooltip_text = tr("war.muster") + "\n" + _wrap(tr("war.muster.d"))))
	_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	_flow.add_theme_constant_override("h_separation", 6)
	_flow.add_theme_constant_override("v_separation", 6)
	_bar = Look.panel(Look.column([_tabs, _flow], 7))
	_bar.add_theme_stylebox_override("panel", Look.board(Vector2(21, 19)))
	_root.add_child(_bar)


## At an old place: what there is to do, one step after the other.
func _make_visit() -> void:
	var words := func() -> String:
		if realm.found.has(village.quest):
			return "visit.done.d"
		if village.done.has("offered"):
			return "visit.offered"
		return "visit.free" if village.way_is_free() else "visit.clear"
	var clear := Look.button(tr("visit.tool"), func() -> void: play.take_tool(Play.Tool.CHOP))
	var offer := Look.button(tr("visit.offer"), func() -> void:
		if village.bring_offering():
			play.drop_tool()
			Sound.ui("drum"))
	var leave := Look.button(tr("visit.home"), realm.leave_field)
	for icon: Array in [[clear, "axe"], [offer, "honey"], [leave, "family"]]:
		icon[0].icon = load("res://assets/icons/%s.png" % icon[1])
		icon[0].add_theme_constant_override("icon_max_width", 28)
	_keep("top", clear, func(b: Button) -> void:
		b.toggle_mode = true
		b.set_pressed_no_signal(play.tool == Play.Tool.CHOP)
		b.disabled = village.done.has("offered"))
	_keep("top", offer, func(b: Button) -> void:
		b.disabled = not village.way_is_free() or village.done.has("offered")
		b.modulate = Color.WHITE if b.disabled else Color.WHITE.lerp(Color(1.5, 1.25, 0.8), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)))
	_place_panel([_keep("top", Look.note("", 560, 20), func(l: Label) -> void: l.text = tr(words.call()))], [clear, offer, leave])


## The panel of an old place at the lower edge: its name, some lines, and what can be done there.
func _place_panel(lines: Array, buttons: Array) -> void:
	var row := Look.row(buttons, 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var panel := Look.panel(Look.column([Look.title(tr("place." + village.quest), 24)] + lines + [row], 9))
	_root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN


## The night at the stone head or the hunt in the swamp: how long it lasts, how it stands, and somebody who knows how if one likes it cosy.
func _make_trial() -> void:
	var trial := village.trial
	var stands := func() -> String:
		if trial.state != "":
			return tr("trial.%s.%s.d" % [trial.kind, trial.state]) if trial.state == "won" else tr("news.missed." + village.quest)
		if trial is Song:
			return Game.say("trial.song.stands", {"n": trial.verse + 1, "of": trial.rules.rounds.size()}) + ". " + (Game.say("trial.song.ours", {"n": trial.played, "of": trial.tune.size()}) if trial.listening() else tr("trial.song.listen"))
		if trial is Wind:
			return tr("trial.wind.sings" if trial.sings() else ("trial.wind.calm" if trial.force <= 0.3 else "trial.wind.silent"))
		if trial.kind == "torch":
			return tr("trial.torch.stands")
		if trial.kind == "watch":
			return Game.say("trial.watch.stands", {"n": trial.burning(), "of": trial.fires.size(), "least": trial.rules.least})
		return Game.say("trial.hunt.stands", {"n": trial.nets.size(), "of": trial.ready.size()})
	var left := _keep("top", Look.label("", 18, Look.DIM), func(l: Label) -> void:
		var n := ceili(float(trial.rules.seconds) - trial.clock)
		l.text = Game.say("trial.left", {"left": "%d:%02d" % [n / 60, n % 60]}) if trial.state == "" else "")
	var bar := _keep("top", Bar.new(Look.HONEY, 340), func(b: Bar) -> void:
		b.show_value(1.0 - trial.clock / float(trial.rules.seconds))
		b.visible = trial.state == "")
	if trial is Wind:       # what counts is how long it has sung, the sun shows the rest
		_keep("top", bar, func(b: Bar) -> void:
			b.color = Look.TURQUOISE if trial.sings() else Look.HONEY
			b.show_value(trial.song / float(trial.rules.song)))
	var time := Look.row([bar, left], 12)
	time.alignment = BoxContainer.ALIGNMENT_CENTER
	var leave := Look.button(tr("visit.home"), realm.leave_field)
	leave.icon = load("res://assets/icons/family.png")
	leave.add_theme_constant_override("icon_max_width", 28)
	var buttons := [leave]
	if trial.kind == "torch":
		var up := Look.button(tr("trial.torch.go"), trial.carry_up)
		up.icon = load("res://assets/icons/warmth.png")
		up.add_theme_constant_override("icon_max_width", 28)
		buttons.push_front(_keep("top", up, func(b: Button) -> void: b.visible = trial.state == ""))
	elif village.cozy:
		var captain := Look.button(tr("trial.captain"), func() -> void:
			trial.led = not trial.led
			Sound.ui("order"), _wrap(tr("trial.captain.d")))
		captain.toggle_mode = true
		buttons.push_front(_keep("top", captain, func(b: Button) -> void:
			b.set_pressed_no_signal(trial.led)
			b.visible = trial.state == ""))
	_place_panel(([] if trial is Song or trial.kind == "torch" else [time]) + [_keep("top", Look.note("", 620, 21), func(l: Label) -> void: l.text = stands.call()),
		_keep("top", Look.note(tr("trial.%s.how" % trial.kind), 620, 17), func(l: Label) -> void: l.visible = trial.state == "")], buttons)


## What stands in one drawer of the build bar: everything that can be built and whatever comes next.
func _types(tab: String) -> Array:
	return Data.buildings.keys().filter(func(t: String) -> bool:
		var def: Dictionary = Data.buildings[t]
		if def.has("faith") and realm.crown.faith != def.faith or realm.crown.strict and t in ["idol", "temple"]:
			return false
		return def.tab == tab and (village.unlocked(t) or int(def.get("age", 1)) <= realm.age and int(Data.inventions[def.get("needs", "clearing")].age) <= realm.age))


func _fill_bar() -> void:
	for c in _flow.get_children():
		_flow.remove_child(c)
		c.queue_free()
	_live.bar.clear()
	var types := _types(_tab)
	types.sort_custom(func(a: String, b: String) -> bool: return village.unlocked(a) and not village.unlocked(b))
	for t: String in types:
		var wall := Village.is_wall(t)
		var price := _first_price(t).duplicate()
		if wall and not Data.buildings[t].has("trap"):
			for good: String in price:
				price[good] *= 2      # it is laid by the metre, one cell is two
		_keep("bar", _tile(t, price, func() -> void: play.take_building(t)), func(c: Button) -> void:
			var open := village.unlocked(t)
			var poor := not village.can_pay(Village.price(t))
			c.set_pressed_no_signal(play.type == t)
			c.disabled = not open
			c.get_child(0).modulate = Color(1, 1, 1, 1.0 if open and not poor else (0.55 if open else 0.32))
			c.modulate = Color.WHITE.lerp(Color(1.5, 1.25, 0.8), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)) if _advice_now.get("type", "") == t and advice_key not in ["wait_wood", "wait_goods"] and Game.settings.advice else Color.WHITE
			c.tooltip_text = tr("b." + t) + "\n" + _describe(t) + _made_of(t) + ("" if open else "\n" + _locked(t)) + ("\n" + tr("why.goods") if open and poor else ""))


## Why it cannot be built yet.
func _locked(type: String) -> String:
	var def: Dictionary = Data.buildings[type]
	if not village.knows(def.get("needs", "")):
		return Game.say("locked.needs", {"what": tr("inv." + def.needs)})
	return Game.say("locked.after", {"what": tr("b." + def.after)}) if def.has("after") and village.count(def.after) == 0 else tr("why.unknown")


## How large a field is, what it brings in a year and how many families it keeps busy.
func plot_text(s: Dictionary) -> String:
	var size := Village.size_of(s.type, 0, s.get("size", Vector2i.ZERO)) * int(Land.CELL)
	var text := Game.say("plot.size", {"w": size.x, "d": size.y})
	if Data.buildings[s.type].has("crops"):
		var good: String = s.get("crop", village.crops_of(s.type)[0])
		text += ", " + Game.say("plot.bears", {"n": int(village.bears(s.merged({"soil": 1.0}), good)), "what": tr("good." + good)})
	var hands := Village.crew(s)
	return text + ", " + (tr("plot.family") if hands == 1 else Game.say("plot.families", {"n": hands}))


## The price and what the workshop turns into what, in words.
func _made_of(type: String) -> String:
	var def: Dictionary = Data.buildings[type]
	var cost := _first_price(type)
	var text := "\n" + tr("cost") + " " + (tr("cost.nothing") if cost.is_empty() else goods_text(cost))
	for r: Dictionary in village.recipes_of(type) if def.has("recipes") else []:
		text += "\n" + recipe_text(r)
	return text


static func goods_text(goods: Dictionary) -> String:
	var parts: Array[String] = []
	for good: String in goods:
		parts.append("%d %s" % [goods[good], Game.tr("good." + good)])
	return ", ".join(parts)


static func recipe_text(r: Dictionary) -> String:
	return (goods_text(r.takes) + " → " if r.has("takes") else "→ ") + goods_text(r.makes) + Game.say("recipe.rate", {"n": r.per_minute})


## A picture, what it is called and what it costs. The name takes two lines if it has to, and no word is cut.
func _tile(picture: String, price: Dictionary, action: Callable) -> Button:
	var b := Look.button("", action)
	b.toggle_mode = true
	Look.niche(b)
	var name := Look.label(tr("b." + picture), 15)
	var widest := Array(name.text.split(" ")).reduce(func(most: float, word: String) -> float: return maxf(most, Look.TEXT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x), 0.0) as float
	b.custom_minimum_size = Vector2(maxf(maxf(88.0, widest + 12.0), 12.0 + price.size() * 40.0), 112)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.add_theme_constant_override("line_spacing", -5)
	var inside := Look.column([Look.icon(picture, 52), name], 0)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	var cost := HBoxContainer.new()
	cost.add_theme_constant_override("separation", 1)
	for good: String in price:
		cost.add_child(Look.label(str(int(price[good])), 16, Look.CREAM, true))
		cost.add_child(Look.icon(good, 18))
	cost.alignment = BoxContainer.ALIGNMENT_CENTER
	cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(cost)
	b.add_child(inside)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flow.add_child(b)
	return b


func _make_hint_and_card() -> void:
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_stylebox_override("panel", Look.flat(Color(0.05, 0.055, 0.085, 0.92), Color(Look.HONEY, 0.6), 1, 6, Vector2(12, 7)))
	_hint.add_child(_hint_text)
	_hint.hide()
	_root.add_child(_hint)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.modulate.a = 0.0
	for size: int in [50, 25]:
		var l := Look.title("", size, Look.CREAM) if size == 50 else Look.label("", size)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 1100
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 3)
		l.add_theme_constant_override("shadow_outline_size", 12 if size == 50 else 6)
		_card.add_child(l)
	_root.add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	_card.offset_top = 170
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH


## Nothing may leave the screen at any type size: the row at the top closes up, the build bar stays between the panels
## in the corners, in two rows if it has to be, and a long work list scrolls.
func _fit() -> void:
	var gap := 20 if _root.size.x > 1600.0 else 9
	if _line.get_theme_constant("separation") != gap:
		_line.add_theme_constant_override("separation", gap)
	for good: String in ["tools", "mead", "clothes", "fur", "planks", "silver", "iron", "spear"]:      # what one needs least at a glance makes room first
		if _line.get_combined_minimum_size().x + 36.0 <= _root.size.x:
			break
		_chips[good].hide()
	var left := _war.size.x + 28.0 if _war.visible else 14.0
	var right := _root.size.x - (_site.size.x + 28.0 if _site.visible else 14.0)
	var words := 230.0      # the drawers with their names on them, and the tools beside them
	for i in TABS.size():
		if (_tabs.get_child(i) as Button).visible:
			words += Look.TEXT.get_string_size(tr("tab." + TABS.keys()[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 56.0
	if _roomy != (right - left > words):
		_roomy = not _roomy
		for i in TABS.size():
			(_tabs.get_child(i) as Button).text = tr("tab." + TABS.keys()[i]) if _roomy else ""
	var wide := _flow.get_children().reduce(func(sum: float, c: Control) -> float: return sum + c.custom_minimum_size.x + 6.0, -6.0) as float
	_flow.custom_minimum_size.x = maxf(minf(wide, right - left - 42.0), _tabs.get_combined_minimum_size().x)
	_bar.size = Vector2.ZERO
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)
	_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var middle := _root.size.x * 0.5
	var half := _flow.custom_minimum_size.x * 0.5 + 21.0
	var aside := clampf(middle, left + half, right - half) - middle
	_bar.offset_left += aside
	_bar.offset_right += aside
	# the signs hang in the middle, or beside the word of the elders if that needs the room; the news keep below them
	var signs := _signs.get_combined_minimum_size().x
	_signs.position.x = maxf((_root.size.x - signs) * 0.5, _advice.get_global_rect().end.x + 12.0 if _advice.visible else 0.0)
	_news.offset_top = 80.0 if _signs.position.x + signs < _root.size.x - 440.0 else 116.0
	if _work.visible and _work.get_child_count() > 0:
		var low := minf(_war.global_position.y if _war.visible else INF, _bar.global_position.y if _bar.visible else INF)
		var rows: Control = _work_frame.get_child(0)
		_work_frame.custom_minimum_size.y = clampf(low - 24.0 - _work_frame.global_position.y, 80.0, rows.get_combined_minimum_size().y)


# --- keeping them up to date -------------------------------------------------

func _process(dt: float) -> void:
	_swing()
	_wait -= dt
	if _wait <= 0.0:
		_round = (_round + 1) % 5
		refresh(_round == 0)      # the elders think about the whole town, so they are asked only once a second
	if _hint.visible:
		var room := _root.size - _hint.size - Vector2(8, 8)
		_hint.position = (_root.get_local_mouse_position() + Vector2(24, 20)).min(room)


func refresh(elders := true) -> void:
	_wait = 0.2
	var counted := village.count_up()
	_show_all()
	if elders:
		_show_advice()
	if counted:
		village._sums = {}


func _show_all() -> void:
	if _work.visible:
		_crews = {}
		for s in village.sites:
			if s.built >= 1.0 and Data.buildings[s.type].get("work", false) and not s.has("stage"):
				_crews.get_or_add(s.type, []).append(s)
		var shape := " ".join(_crews.keys())
		if shape != _work_shape or _work.get_child_count() == 0:
			_work_shape = shape
			_fill_work()
	_refresh_war()
	if _places.get_child_count() != realm.towns.size():
		_fill_places()
	var bar := _tab + " ".join(_types(_tab).map(func(t: String) -> String: return t + str(village.unlocked(t))))
	if bar != _bar_shape and not village.camp:
		_bar_shape = bar
		_fill_bar()
	for panel: String in _live:
		if panel != "work" or _work.visible:
			for entry: Array in _live[panel]:
				entry[1].call(entry[0])
	_question.show_now()
	_bar.visible = not village.battle.raiding() and not village.camp and not _question.visible
	_fit()


func _show_advice() -> void:
	var a := Advice.of(village)
	_advice_now = a
	advice_key = a.key
	_advice.visible = Game.settings.advice and a.key != "none"
	var what: String = a.get("type", village.site(a.site).type if a.has("site") else "")
	if what != "" and advice_key != _shown_advice and Data.buildings[what].tab != _tab and a.has("type"):
		_tab = Data.buildings[what].tab      # opens the right drawer once, then the choice is the player's
	_shown_advice = advice_key
	var facts := {}
	if what != "":
		var lack := {}
		var great := village.site(a.get("site", -1))
		var cost: Dictionary = Data.buildings[what].stages[great.stage] if a.key.begins_with("great_") else _first_price(what)
		for good: String in cost:
			if village.stock[good] < cost[good]:
				lack[good] = cost[good] - village.stock[good]
		facts = {"type": tr("b." + what), "about": _unwrapped(what), "lack": goods_text(lack), "n": Data.buildings[what].get("crew", 1)}
	if a.has("town"):
		facts = {"town": tr(play.realm.known_as(a.town))}
	if a.has("of"):
		facts = {"name": tr(play.realm.known_as(a.of))}
	if a.has("good"):
		facts.good = tr("good." + a.good)
		facts.n = a.get("n", 0)
	_advice_text.text = Game.say("advice." + a.key, facts)


## What one has to have to begin with it.
func _first_price(type: String) -> Dictionary:
	return Data.buildings[type].stages[0] if Data.buildings[type].has("stages") else Village.price(type)


func _describe(type: String) -> String:
	var facts: Dictionary = Data.buildings[type].duplicate()
	if facts.has("room"):
		facts.merge(facts.room)
	return _wrap(Game.say("b.%s.d" % type, facts))


## Tooltips do not wrap by themselves.
static func _wrap(text: String, width := 58) -> String:
	var out := ""
	var line := 0
	for word in text.split(" "):
		if line + word.length() > width and line > 0:
			out += "\n"
			line = 0
		elif line > 0:
			out += " "
			line += 1
		out += word
		line += word.length()
	return out


# --- one building ------------------------------------------------------------

func show_site() -> void:
	_empty(_site, "site")
	var s := play.chosen
	_site.visible = not s.is_empty()
	if s.is_empty():
		return
	var picture := Look.panel(Look.icon("loyalty" if s.type == "hearth" else s.type, 76))
	picture.add_theme_stylebox_override("panel", Look.skin("slot", [9, 9, 9, 9], [0, 0, 0, 0], [5, 5, 5, 5], StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH, StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH))
	picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var head := Look.row([picture, Look.column([_name_line(s),
		_keep("site", Look.note("", 270), func(l: Label) -> void: l.text = _status(s))], 2)], 12)
	var box := Look.column([head, Look.note(_unwrapped(s.type), 350, 18, Look.DIM)], 10)
	if s.type != "hearth":
		var def: Dictionary = Data.buildings[s.type]
		if def.has("stages"):
			box.add_child(_stage_row(s, def))
		elif def.has("crops") and def.crops.size() > 1:
			box.add_child(_choices(s, "crop", village.crops_of(s.type), func(good: String) -> String: return tr("good." + good) + "\n" + Game.say("site.crop", {"n": int(village.bears(s, good))})))
			box.add_child(_keep("site", Look.label("", 17, Look.DIM), func(l: Label) -> void: l.text = Game.say("site.soil", {"n": int(s.soil * 100)})))
		elif def.has("recipes") and not def.recipes.is_empty():
			box.add_child(_recipes(s, def))
		if def.has("spread"):
			box.add_child(Look.label(plot_text(s), 17, Look.DIM))
		if def.has("homes"):
			box.add_child(_keep("site", Look.note("", 350, 17), func(l: Label) -> void:
				l.text = "\n".join(village.residents(s).slice(0, 5).map(village.people.tell))
				l.visible = l.text != ""))
		if def.has("crops") or def.has("recipes") and not def.recipes.is_empty():
			box.add_child(_keep("site", Look.note("", 350, 17, Look.DIM), func(l: Label) -> void:
				var road: String = ["none", "path", "planks"][village.road_of(s)]
				var faster := village.haul(s)
				l.text = Game.say("site.road." + ("mud" if road == "path" and faster == 0.0 else road), {"n": roundi(faster * 100.0)})))
		if def.has("work"):
			box.add_child(_keep("site", Look.button("", func() -> void:
				if village.staff(s, not s.staffed and not s.waiting):
					Sound.ui("click")
				elif s.waiting and s.staffed:
					s.waiting = false
				refresh()), func(b: Button) -> void:
				b.visible = (s.built >= 1.0) != def.has("stages")      # great works are worked at only until they stand
				b.text = tr("site.unstaff") if s.staffed else (tr("site.waiting_goods" if s.note.begins_with("lack:") else "site.waiting") if s.waiting else Game.say("site.staff_n" if Village.crew(s) > 1 else "site.staff", {"n": Village.crew(s)}))))
		if village == realm.home() and s.id == realm.omens.oldest().get("id", -1):
			var words := Look.note("", 230, 17, Look.DIM)
			var dark := Soot.new(realm.omens.borne.size())
			dark.pressed.connect(func() -> void: words.text = tr("site.dark"))
			box.add_child(Look.row([dark, words], 14))
		_add_annexes(box, s)
		if s.type == "windtower":
			box.add_child(_keep("site", Look.button(tr("site.fly"), func() -> void:
				if village.fly():
					Sound.ui("horn")
				refresh(), _wrap(tr("site.fly.d"))), func(b: Button) -> void:
				b.disabled = not village.can_fly() or village.flight > 0.0
				b.text = tr("site.flying" if village.flight > 0.0 else ("site.fly" if village.stock.glider > 0 else "site.no_wings"))))
		if def.has("forest"):
			box.add_child(Look.button(tr("site.move"), func() -> void: play.move_building(s)))
		for link: Array in [["thing", "thing"], ["idol", "gods"], ["temple", "gods"], ["store", "stores"], ["landing", "stores"], ["market", "stores"], ["markethall", "stores"], ["harbour", "stores"],
				["shipyard", "realm"], ["chancery", "realm"], ["tollhouse", "talk"], ["house", "people"], ["clanhouse", "people"], ["tallhouse", "people"], ["highfort", "court"], ["boyarcourt", "court"],
				["stonehouse", "people"], ["stoneharbour", "stores"], ["tradehouse", "stores"], ["caravanserai", "stores"], ["greattemple", "gods"], ["goldpalace", "crown"], ["mint", "crown"],
				["church", "faith"], ["kirk", "faith"], ["mosque", "faith"], ["synagogue", "faith"], ["cathedral", "faith"], ["minster", "faith"], ["grandmosque", "faith"], ["academy", "faith"]]:
			if link[0] == s.type and has_page(link[1], realm):
				box.add_child(Look.button(tr("page." + link[1]), func() -> void: play.open_page(link[1])))
		box.add_child(_keep("site", Look.button("", func() -> void:
			village.demolish(s)
			Sound.ui("build")), func(b: Button) -> void:
			b.disabled = village.battle.raiding()
			var back := village.refund(s)
			b.text = tr("site.demolish_free") if back.is_empty() else Game.say("site.demolish", {"what": goods_text(back)})))
	_site.add_child(box)
	refresh()


## What people call it: as its owner wishes, after the beast on its gable, or simply what it is.
func called(s: Dictionary) -> String:
	var beast: String = Village.annex_at(s, "gable").get("id", "")
	return s.get("name", Game.say("named." + beast, {"what": tr("b." + s.type)}) if beast != "" else tr("b." + s.type))


## The name of the building. A click on the feather lets the player write another one.
func _name_line(s: Dictionary) -> Control:
	var name := _keep("site", Look.title("", 23), func(l: Label) -> void: l.text = called(s)) as Label
	if s.type == "hearth":
		return name
	var field := LineEdit.new()
	field.max_length = 28
	field.placeholder_text = tr("b." + s.type)
	field.custom_minimum_size.x = 230
	field.hide()
	var pen := Look.button("✎", func() -> void:
		field.text = s.get("name", "")
		field.show()
		name.hide()
		field.grab_focus(), tr("site.rename"))
	pen.flat = true
	var done := func() -> void:
		if field.visible:
			var text := field.text.strip_edges()
			s.erase("name")
			if text != "":
				s.name = text
			field.hide()
			name.show()
			play.eye.free = play.menu == null
			refresh()
	field.focus_entered.connect(func() -> void: play.eye.free = false)      # or the letters would move the camera
	field.focus_exited.connect(done)
	field.text_submitted.connect(func(_text: String) -> void: done.call())
	return Look.row([name, field, pen], 4)


## What can be built on to this building, what already was, and its colour.
func _add_annexes(box: VBoxContainer, s: Dictionary) -> void:
	var known := Village.annexes_of(s.type).filter(func(id: String) -> bool: return village.knows(Data.annexes[id].get("needs", "")) and realm.age >= int(Data.annexes[id].get("age", 1)))
	for part: Array in [["site.add", known.filter(func(id: String) -> bool: return "gable" not in Data.annexes[id].at)], ["site.gable", known.filter(func(id: String) -> bool: return "gable" in Data.annexes[id].at)]]:
		if part[1].is_empty():
			continue
		var tiles := HFlowContainer.new()
		tiles.custom_minimum_size.x = 350
		for gap: String in ["h_separation", "v_separation"]:
			tiles.add_theme_constant_override(gap, 5)
		for id: String in part[1]:
			var b := Look.button("", func() -> void:
				var there: Array = s.get("add", []).filter(func(a: Dictionary) -> bool: return a.id == id)
				if there.is_empty():
					play.add_to(id)
				elif there.size() < Data.annexes[id].at.size() and village.why_not_add(s, id, village.spot_for(s, id)) == "" and not Input.is_key_pressed(KEY_SHIFT):
					play.add_to(id)
				else:
					village.take_off(s, there[-1])
					Sound.ui("build")
					show_site())
			b.toggle_mode = true
			b.icon = load("res://assets/icons/%s.png" % id)
			b.expand_icon = true
			b.custom_minimum_size = Vector2(64, 64)
			Look.niche(b, 4.0)
			tiles.add_child(_keep("site", b, func(c: Button) -> void: _show_annex(c, s, id)))
		box.add_child(Look.column([Look.title(tr(part[0]), 17), tiles], 4))
	if Models.paint(s.type, Models.variant(s.type, s.id), "").a > 0.0:
		var pots := HBoxContainer.new()
		pots.add_theme_constant_override("separation", 6)
		for i in Kit.PAINTS.size():
			var b := Look.button("", func() -> void:
				if s.get("paint", -1) == i:
					s.erase("paint")
				else:
					s.paint = i
				Sound.ui("click")
				village.site_changed.emit(s)
				refresh(), tr("paint.%d" % i))
			b.custom_minimum_size = Vector2(34, 30)
			pots.add_child(_keep("site", b, func(c: Button) -> void:
				var on: bool = s.get("paint", -1) == i
				if c.get_meta("on", not on) == on:
					return
				c.set_meta("on", on)
				for state: String in ["normal", "hover", "pressed"]:
					c.add_theme_stylebox_override(state, Look.flat(Kit.PAINTS[i].lightened(0.12 if state == "hover" else 0.0), Look.CREAM if on else Color(0, 0, 0, 0.5), 3 if on else 1, 15))))
		box.add_child(Look.row([Look.title(tr("site.paint"), 17), pots], 12))


func _show_annex(b: Button, s: Dictionary, id: String) -> void:
	var def: Dictionary = Data.annexes[id]
	var there: Array = s.get("add", []).filter(func(a: Dictionary) -> bool: return a.id == id)
	var spot := village.spot_for(s, id)
	var why := village.why_not_add(s, id, spot)
	b.set_pressed_no_signal(not there.is_empty() or play.tool == Play.Tool.ADD and play.type == id)
	b.modulate = Color(1, 1, 1, 1.0 if why == "" or not there.is_empty() else 0.45)
	var tip := tr("annex." + id) + "\n" + annex_text(id) + "\n" + tr("cost") + " " + goods_text(def.cost)
	for a: Dictionary in there:
		if a.built < 1.0:
			tip += "\n" + Game.say("site.add_rising", {"n": int(a.built * 100)})
	if there.is_empty() or why == "":
		tip += "\n" + tr(why) if why != "" else ""
	else:
		var back := village._half(def.cost, there[-1].built)
		tip += "\n" + (tr("site.added_free") if back.is_empty() else Game.say("site.added", {"what": goods_text(back)}))
	b.tooltip_text = tip


## What it is good for, with its numbers.
static func annex_text(id: String) -> String:
	var def: Dictionary = Data.annexes[id]
	var facts: Dictionary = def.duplicate()
	for more: String in ["brings", "room", "gives"]:
		facts.merge(def.get(more, {}))
	for good: String in def.get("brings", {}):
		facts[good] = int(facts[good])
	facts.percent = roundi(100.0 * float(def.get("yields", def.get("gives", {}).values()[0] if def.has("gives") else 0.0)))
	return _wrap(Game.say("annex.%s.d" % id, facts)) + ("\n" + _wrap(Game.say("annex.most", facts)) if def.has("most") else "")


## Buttons with pictures of which one is chosen.
func _choices(s: Dictionary, key: String, options: Array, tip: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for o: Variant in options:
		var b := Look.button("", func() -> void:
			s[key] = o
			Sound.ui("click")
			refresh())
		b.toggle_mode = true
		b.icon = load("res://assets/icons/%s.png" % o)
		b.add_theme_constant_override("icon_max_width", 34)
		row.add_child(_keep("site", b, func(c: Button) -> void:
			c.set_pressed_no_signal(s[key] == o)
			c.disabled = key == "crop" and s.sown >= 0.0 and s[key] != o
			c.tooltip_text = tip.call(o)))
	return row


## What the workshop turns into what. With several ways the town takes the first it has the goods for, or the one that was chosen.
func _recipes(s: Dictionary, def: Dictionary) -> Control:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	var usable := range(def.recipes.size()).filter(func(i: int) -> bool: return village.can_use(def.recipes[i]))
	for i: int in usable:
		var r: Dictionary = def.recipes[i]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 3)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for part: Dictionary in [r.get("takes", {}), r.makes]:
			if part == r.makes:
				line.add_child(Look.label("→", 20, Look.HONEY, true))
			for good: String in part:
				line.add_child(Look.label(str(int(part[good])), 18, Look.CREAM, true))
				line.add_child(Look.icon(good, 26))
		if usable.size() == 1:
			line.tooltip_text = recipe_text(r)
			line.mouse_filter = Control.MOUSE_FILTER_PASS
			list.add_child(line)
			continue
		var b := Look.button("", func() -> void:
			s.pick = -1 if s.pick == i else i
			Sound.ui("click")
			refresh())
		b.toggle_mode = true
		b.custom_minimum_size.y = 38
		b.add_child(line)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		list.add_child(_keep("site", b, func(c: Button) -> void:
			c.set_pressed_no_signal(s.pick == i)
			c.tooltip_text = recipe_text(r) + "\n" + tr("site.pick_off" if s.pick == i else "site.pick")))
	return list


## The four stages of a great work and what the next one takes.
func _stage_row(s: Dictionary, def: Dictionary) -> Control:
	return _keep("site", Look.note("", 350, 18), func(l: Label) -> void:
		var lines: Array[String] = []
		for i in def.stages.size():
			lines.append(("✓ " if i < s.stage else "• ") + tr("stage.%d" % i) + ": " + goods_text(def.stages[i]))
		l.text = "\n".join(lines))


func _unwrapped(type: String) -> String:
	return tr("b.hearth.d") if type == "hearth" else _describe(type).replace("\n", " ")


func _status(s: Dictionary) -> String:
	if s.type == "hearth":
		return tr("site.fire_on" if village.hearth >= 1.0 else ("site.fire_low" if village.hearth > 0.0 else "site.fire_out"))
	var def: Dictionary = Data.buildings[s.type]
	if def.has("stages") and s.built < 1.0:
		return Game.say("site.stage", {"n": s.stage + 1, "part": int(s.work * 100)}) + "\n" + note_text(s)
	if s.built < 1.0:
		return Game.say("site.rising", {"n": int(s.built * 100)})
	if s.has("fire"):
		return tr("site.fire_on" if s.fire >= 1.0 else ("site.fire_low" if s.fire > 0.0 else ("site.fire_out" if village._lived_in(s) else "site.empty_house")))
	match s.type:
		"landing", "harbour", "stoneharbour":
			return tr("site.landing_now" if village.trader_docked() else ("site.landing_wait" if village.trader_time() > -INF and village.trader_time() < float(Data.rules.trader.sails_seconds) else "site.landing_past"))
		"tower", "bastion", "highfort", "stonetower", "citadel":
			return Game.say("site.tower", {"archers": Village.posts_of(s)})
		"store":
			return tr("site.store")
	if not def.has("work"):
		return tr("site.stands")
	var text := note_text(s)
	if def.has("crops") and s.note == "growing":
		text = Game.say("site.ripe", {"n": int(s.ripe * 100)}) + " " + text
	elif def.has("forest") and s.has("game") and s.type != "woodcutter":
		text += "\n" + Game.say("site.game", {"n": int(s.game * 100)})
	return text


static func note_text(s: Dictionary) -> String:
	if s.note.begins_with("lack:"):
		return Game.say("note.lack", {"what": Game.tr("good." + s.note.get_slice(":", 1))})
	return Game.tr("note." + s.note)


# --- all workshops -----------------------------------------------------------

func _fill_work() -> void:
	_empty(_work, "work")
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.add_child(Look.title(tr("work.title"), 19))
	list.add_child(_keep("work", Look.label("", 18, Look.DIM), func(l: Label) -> void: l.text = Game.say("work.free", {"n": village.free_families()})))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	for t: String in _crews:
		var all := func() -> Array: return _crews.get(t, [])
		var name := Look.button(tr("b." + t), func() -> void:
			var list_of: Array = all.call()
			var next: int = (list_of.find(play.chosen) + 1) % list_of.size()      # one after the other
			play.pick(list_of[next])
			play.eye.go(Village.middle(list_of[next])))
		name.flat = true
		name.alignment = HORIZONTAL_ALIGNMENT_LEFT
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.icon = load("res://assets/icons/%s.png" % t)
		name.add_theme_constant_override("icon_max_width", 32)
		_keep("work", name, func(b: Button) -> void:
			var stuck: Array = all.call().filter(func(s: Dictionary) -> bool: return s.staffed and s.note not in ["", "sowing", "harvesting"])
			b.tooltip_text = "\n".join(all.call().map(func(s: Dictionary) -> String: return note_text(s)))
			var ink := Look.HONEY if not stuck.is_empty() else Look.CREAM
			if b.get_theme_color("font_color") != ink:      # or the whole list would be laid out anew every time
				b.add_theme_color_override("font_color", ink))
		var less := Look.button("–", func() -> void:
			for s: Dictionary in all.call():
				if s.staffed:
					village.staff(s, false)
					break
			refresh())
		var number := _keep("work", Look.label("", 18, Look.CREAM, true), func(l: Label) -> void:
			var here: Array = all.call()
			l.text = "%d / %d" % [here.filter(func(s: Dictionary) -> bool: return s.staffed).size(), here.size()])
		number.custom_minimum_size.x = 48
		(number as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var more := Look.button("+", func() -> void:
			for s: Dictionary in all.call():
				if not s.staffed:
					village.staff(s, true)
					break
			refresh())
		_keep("work", more, func(b: Button) -> void: b.disabled = village.free_families() <= 0 or all.call().all(func(s: Dictionary) -> bool: return s.staffed))
		for b: Button in [less, more]:
			b.custom_minimum_size.x = 34
		rows.add_child(Look.row([name, less, number, more], 4))
	if _crews.is_empty():
		rows.add_child(Look.label(tr("work.none"), 18, Look.DIM))
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_work_frame = ScrollContainer.new()
	_work_frame.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_work_frame.add_child(rows)
	list.add_child(_work_frame)
	list.custom_minimum_size.x = 350
	_work.add_child(list)


# --- under arms --------------------------------------------------------------

func _refresh_war() -> void:
	_mustering = _mustering and not village.under_arms() and not village.battle.raiding()
	_war.visible = village.under_arms() or village.battle.raiding() or _mustering
	if village.trial and village.trial.state != "":
		_war.hide()
	if not _war.visible:
		_war_shape = ""
		return
	if _mustering:
		if _war_shape != "muster":
			_war_shape = "muster"
			_fill_muster()
		return
	var bands := play.bands()
	var shape := "%s %s %s" % [bands.map(func(b: Dictionary) -> String: return "%s%d" % [b.kind, b.n]), village.battle.raiding(), village.cozy]
	if shape != _war_shape:
		_war_shape = shape
		_fill_war(bands)


## Who shall come: everybody, or only some of them, so that work goes on.
func _fill_muster() -> void:
	_empty(_war, "war")
	var box := Look.column([Look.title(tr("war.muster"), 21), Look.note(tr("war.muster.d"), 340, 17, Look.DIM)], 8)
	for kind: String in Data.units.levy:
		var b := Look.button("", func() -> void:
			if _levy_off.has(kind):
				_levy_off.erase(kind)
			else:
				_levy_off[kind] = 0
			refresh())
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.icon = load("res://assets/icons/%s.png" % ARMS[kind])
		b.add_theme_constant_override("icon_max_width", 28)
		box.add_child(_keep("war", b, func(c: Button) -> void:
			var n: int = village.levy().get(kind, 0)
			c.visible = n > 0
			c.set_pressed_no_signal(not _levy_off.has(kind))
			c.text = "%d  %s" % [n, tr("war." + kind)]))
	box.add_child(Look.row([Look.button(tr("war.call"), func() -> void:
		_mustering = false
		play.muster(_levy_off)), Look.button(tr("menu.cancel"), func() -> void:
		_mustering = false
		refresh())]))
	_war.add_child(box)


func _fill_war(bands: Array[Dictionary]) -> void:
	_empty(_war, "war")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	for b in bands:
		if not Data.units[b.kind].has("foe") or village.done.has("seen"):
			box.add_child(_band_card(b))
	var orders := HFlowContainer.new()
	orders.custom_minimum_size.x = 340
	orders.add_theme_constant_override("h_separation", 6)
	orders.add_theme_constant_override("v_separation", 6)
	for o: Array in [["war.all", play.select_all, ""], ["war.form", play.reform, "war.form.d"], ["war.hold", play.hold, "war.hold.d"], ["war.retreat", play.retreat, "war.retreat.d"]]:
		var button := Look.button(tr(o[0]), o[1], _wrap(tr(o[2])) if o[2] != "" else "")
		if o[0] != "war.all":
			_keep("war", button, func(c: Button) -> void: c.disabled = play.selected.is_empty())
		orders.add_child(button)
	if village.cozy:
		orders.add_child(Look.button(tr("war.captain"), func() -> void:
			village.battle.let_captain_lead()
			Sound.ui("order"), _wrap(tr("war.captain.d"))))
	if not village.battle.raiding() and not village.camp:
		orders.add_child(Look.button(tr("war.dismiss"), play.dismiss, _wrap(tr("war.dismiss.d"))))
	elif village.raid.get("way", "") == "fort":
		orders.add_child(Look.button(tr("field.withdraw"), func() -> void: village.battle.finish(false), _wrap(tr("field.withdraw.d"))))
	box.add_child(orders)
	_war.add_child(box)


func _band_card(b: Dictionary) -> Control:
	var foe: bool = Data.units[b.kind].has("foe")
	var find := func() -> Dictionary:
		for now in play.bands():
			if now.kind == b.kind and now.n == b.n:
				return now
		return {}
	var title := tr("war." + b.kind) if b.n == 0 else Game.say("war.group", {"n": b.n})
	var head := Look.row([Look.icon(ARMS.get(b.kind, "horn"), 26), Look.label(title, 19, Look.ALARM if foe else Look.HONEY, true), _gap(), _keep("war", Look.label("", 18), func(l: Label) -> void:
		var now: Dictionary = find.call()
		if not now.is_empty():
			var fleeing: bool = village.battle.phase == "flee" if foe else village.battle.rally > 0.0 and b.kind != "archer"
			l.text = tr("war.fleeing") if fleeing else ("%d %s" % [now.men.size(), tr("war." + b.kind)] if b.n > 0 else str(now.men.size())))])
	var bars := GridContainer.new()
	bars.columns = 2
	bars.add_theme_constant_override("h_separation", 10)
	bars.add_theme_constant_override("v_separation", 2)
	for row: Array in [["war.strength", "strength", Look.CREAM], ["war.courage", "courage", Color(1.0, 0.78, 0.35)], ["war.tired", "tired", Color(0.62, 0.80, 0.92)]]:
		if b.kind == "archer" or village.trial and row[1] != "strength":
			break
		bars.add_child(Look.label(tr(row[0]), 16, Look.DIM))
		bars.add_child(_keep("war", Bar.new(row[2]), func(bar: Bar) -> void:
			var now: Dictionary = find.call()
			bar.show_value(now[row[1]] if not now.is_empty() else 0.0)))
	var card := PanelContainer.new()
	card.add_child(Look.column([head, bars], 3))
	if village.trial:
		card.get_child(0).add_child(_keep("war", Look.label("", 17, Look.TURQUOISE), func(l: Label) -> void: l.text = _net_of(b.n - 1)))
	_keep("war", card, func(p: PanelContainer) -> void:
		var now: Dictionary = find.call()
		var on: bool = not foe and b.kind != "archer" and not now.is_empty() and now.men.any(func(f: Battle.Fighter) -> bool: return f in play.selected)
		p.add_theme_stylebox_override("panel", Look.plank("button_down" if on else "button", Vector2(15, 9))))
	if not foe and b.kind != "archer":
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				var now: Dictionary = find.call()
				if not now.is_empty():
					play.selected = now.men.duplicate()
					if e.double_click:
						play.eye.go(play._centre(play.selected), 45.0)
				refresh())
	return card


## What a warband of the hunt is doing with its net.
func _net_of(b: int) -> String:
	var trial := village.trial
	if trial.nets.has(b):
		return Game.say("net.holds", {"n": ceili(trial.nets[b])})
	if not trial.ready[b]:
		return tr("net.fetching" if trial.aim[b] > 0.0 else "net.gone")
	return tr("net.throws" if trial.aim[b] > 0.0 else ("net.stalks" if trial.stalk.has(b) else "net.ready"))


# --- telling things ----------------------------------------------------------

func _filled(key: String, args: Dictionary) -> String:
	var facts := args.duplicate()
	if facts.has("side"):
		facts.side = tr("side." + facts.side)
	if facts.has("news"):
		facts.news = _filled("news." + facts.news, facts.args)
	for k: String in facts:
		if facts[k] is String:
			facts[k] = tr(facts[k])      # names come as keys
	return Game.say(key, facts)


## A line at the edge of the screen; a click shows where it happened.
func tell(key: String, args: Dictionary, at := Vector2.INF, good := true) -> void:
	var b := Look.button(_filled(key, args), func() -> void:
		if at.is_finite():
			play.eye.go(at, 55.0))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.x = 380
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, Look.skin("news_good" if good else "news_bad", [15, 10, 10, 10], [3, 3, 3, 3], [22, 9, 14, 10], StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH, StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH))
	_news.add_child(b)
	_news.move_child(b, 0)
	while _news.get_child_count() > 5:
		_news.get_child(5).free()
	b.modulate.a = 0.0
	var run := b.create_tween()
	run.tween_property(b, "modulate:a", 1.0, 0.25)
	run.tween_interval(22.0)
	run.tween_property(b, "modulate:a", 0.0, 1.5)
	run.tween_callback(b.queue_free)


## Large words in the sky for the moments that matter.
func card(title: String, below := "", args := {}) -> void:
	var words := _filled(title, args)
	(_card.get_child(0) as Label).text = words
	(_card.get_child(0) as Label).add_theme_font_size_override("font_size", 64 if words.length() < 20 else 38)
	(_card.get_child(1) as Label).text = tr(below) if below != "" else ""
	if _card_run:
		_card_run.kill()
	_card_run = create_tween()
	_card_run.tween_property(_card, "modulate:a", 1.0, 0.7)
	_card_run.tween_interval(3.8)
	_card_run.tween_property(_card, "modulate:a", 0.0, 1.4)


## Words that follow the mouse while a tool is in hand.
func hint(text: String, fine := true) -> void:
	_hint.visible = text != ""
	if _hint_text.text != text:
		_hint_text.text = text
		_hint.size = Vector2.ZERO
	_hint_text.add_theme_color_override("font_color", Look.CREAM if fine else Look.ALARM)
