class_name Hud extends CanvasLayer
## Everything drawn over the village while playing. It only shows what Play and Village know and hands clicks on.

const GOODS := ["wood", "fish", "rye", "bread", "fur", "iron", "spear"]
const BUILDINGS := ["house", "woodcutter", "pier", "field", "hunter", "bakery", "landing", "smithy", "store", "tower", "fence"]
const SHOWN_WITH := {"fish": ["pier"], "rye": ["field", "bakery"], "bread": ["bakery"], "fur": ["hunter"], "iron": ["landing", "smithy"], "spear": ["smithy"], "wood": []}

var play: Play
var village: Village
var advice_key := ""

var _root := Control.new()
var _live := {"top": [], "site": [], "work": [], "war": []}   # panel -> [[control, what keeps it up to date], ...]
var _news := VBoxContainer.new()
var _build := {}
var _line := HBoxContainer.new()      # the row at the top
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
var _hint_text := Look.label("", 18)
var _card := VBoxContainer.new()
var _card_run: Tween
var _wait := 0.0
var _war_shape := ""
var _work_shape := ""


## A thin bar with a value from 0 to 1.
class Bar extends Control:
	var value := 1.0
	var color := Color.WHITE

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
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(Vector2(1, 1), Vector2((size.x - 2) * value, size.y - 2)), color)


## The whole year at a glance, with the marks of what is known to come.
class YearBar extends Control:
	const COLORS := [Color(0.55, 0.78, 0.42), Color(0.95, 0.76, 0.33), Color(0.84, 0.45, 0.22), Color(0.62, 0.78, 0.96)]
	var village: Village

	func _init(v: Village) -> void:
		village = v
		custom_minimum_size = Vector2(250, 16)
		tooltip_text = "year.tip"

	func _draw() -> void:
		var x := 0.0
		var whole := Village.season_start(4)
		var now := size.x * minf(village.time / whole, 1.0)
		for i in 4:
			var w: float = size.x * Data.rules.season_minutes[i] * 60.0 / whole
			draw_rect(Rect2(x, 5, w - 2, 6), COLORS[i].darkened(0.55))
			if now > x:
				draw_rect(Rect2(x, 5, minf(w - 2, now - x), 6), COLORS[i])
			x += w
		for m: Array in _marks():
			draw_circle(Vector2(size.x * m[0] / whole, 8), 4.5, m[1])
			draw_circle(Vector2(size.x * m[0] / whole, 8), 4.5, Color(0, 0, 0, 0.6), false, 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(now - 5, 0), Vector2(now + 5, 0), Vector2(now, 7)]), Look.CREAM)
		draw_line(Vector2(now, 4), Vector2(now, 13), Look.CREAM, 1.5)

	func _marks() -> Array:
		var list := [[float(Data.rules.trader.minute) * 60.0, Look.TURQUOISE, "year.trader"]]
		if village.scouted():
			list.append([village.raid_at, Look.ALARM, "year.raid"])
		return list

	func _get_tooltip(at: Vector2) -> String:
		for m: Array in _marks():
			if absf(at.x - size.x * m[0] / Village.season_start(4)) < 9.0:
				return tr(m[2])
		return tr("year.tip")


func _init(of: Play) -> void:
	play = of
	village = of.village
	layer = 5


func _ready() -> void:
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Look.theme()
	add_child(_root)
	_root.add_child(Overlay.new(play))
	_make_top()
	_make_left()
	_make_news()
	_make_bar()
	for p: Array in [[_site, Control.PRESET_BOTTOM_RIGHT, -1, "site"], [_war, Control.PRESET_BOTTOM_LEFT, 1, "war"]]:
		var panel: PanelContainer = p[0]
		_root.add_child(panel)
		panel.set_anchors_and_offsets_preset(p[1], Control.PRESET_MODE_MINSIZE, 14)
		panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN if p[2] < 0 else Control.GROW_DIRECTION_END
		panel.hide()
	_make_hint_and_card()
	_root.resized.connect(_fit)
	_fit()
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_work_shape = ""
		_war_shape = ""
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
	var style := Look.flat(Look.NIGHT, Color(Look.HONEY, 0.5), 0, 0, Vector2(18, 7))
	style.border_width_bottom = 2
	bar.add_theme_stylebox_override("panel", style)
	_root.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var line := _line
	bar.add_child(line)
	var season := _keep("top", Look.title("", 24), func(l: Label) -> void: l.text = tr("season.%d" % village.season())) as Label
	season.custom_minimum_size.x = 108
	var year := _keep("top", YearBar.new(village), func(y: YearBar) -> void: y.queue_redraw())
	year.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(season)
	line.add_child(year)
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
	for good: String in GOODS:
		line.add_child(_chip(good))
	line.add_child(_gap())
	var families := Look.button("", func() -> void:
		_work.visible = not _work.visible
		refresh())
	families.icon = load("res://assets/icons/family.png")
	families.add_theme_constant_override("icon_max_width", 30)
	line.add_child(_keep("top", families, func(b: Button) -> void:
		b.text = "%d / %d" % [village.families, village.homes()]
		var short := village.homes() < village.families and village.season() >= Village.AUTUMN
		b.tooltip_text = Game.say("families.tip", {"n": village.families, "homes": village.homes(), "free": village.free_families()}) + ("\n" + tr("families.no_homes") if short else "")
		b.add_theme_color_override("font_color", Look.ALARM if short else (Look.GREEN if village.free_families() > 0 else Look.CREAM))))
	var loyalty := Look.row([Look.icon("loyalty"), Look.label("", 22, Look.CREAM, true)], 6)
	line.add_child(_keep("top", loyalty, func(r: HBoxContainer) -> void:
		var l: Label = r.get_child(1)
		l.text = "%d %%" % village.loyalty
		l.add_theme_color_override("font_color", Look.CREAM if village.loyalty >= 60.0 else (Look.HONEY if village.loyalty >= 35.0 else Look.ALARM))
		r.tooltip_text = Game.say("loyalty.tip", {"n": int(village.loyalty)})))
	line.add_child(Look.button("menu.open", func() -> void: play.open_menu()))
	(line.get_child(-1) as Button).tooltip_text = "Esc"


func _gap() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## A good only shows once there is a use for it.
func _chip(good: String) -> Control:
	return _keep("top", Look.row([Look.icon(good), Look.label("", 22, Look.CREAM, true)], 6), func(r: HBoxContainer) -> void:
		var group := village.group_of(good)
		var full: bool = village.sites.any(func(s: Dictionary) -> bool: return s.note == "full" and village.group_of(Data.buildings[s.type].get("makes", "")) == group)
		r.visible = good == "wood" or village.stock[good] > 0 or SHOWN_WITH[good].any(func(t: String) -> bool: return village.count(t) > 0)
		if not r.visible:
			return
		var l: Label = r.get_child(1)
		l.text = str(village.stock[good])
		l.add_theme_color_override("font_color", Look.HONEY if full else (Look.ALARM if village.stock[good] == 0 and good == "wood" else Look.CREAM))
		var tip := tr("good." + good) + "\n" + tr("good." + good + ".d") + "\n" + Game.say("good.room", {"group": tr("group." + group), "held": village.held(group), "room": village.room(group)})
		if good in ["fish", "bread"]:
			tip += "\n" + Game.say("good.lasts", {"n": "%.1f" % (village.food() / maxf(village.families, 1.0))})
		elif good == "wood" and village.season() == Village.WINTER:
			tip += "\n" + Game.say("good.lasts", {"n": "%.1f" % (village.stock.wood / maxf(village.families, 1.0))})
		r.tooltip_text = tip)


func _make_left() -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.position = Vector2(14, 66)
	column.add_theme_constant_override("separation", 10)
	_root.add_child(column)
	_advice_text = Look.note("", 330)
	_advice = Look.panel(Look.column([Look.title(tr("advice"), 19), _advice_text], 4))
	(_advice.get_child(0).get_child(0) as Label).text = "advice"
	_advice.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_advice.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_follow_advice())
	column.add_child(_advice)
	_work.hide()
	_work.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_work)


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
	_news.offset_top = 66
	_news.grow_horizontal = Control.GROW_DIRECTION_BEGIN


func _make_bar() -> void:
	_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	_flow.add_theme_constant_override("h_separation", 6)
	_flow.add_theme_constant_override("v_separation", 6)
	_bar = Look.panel(_flow)
	_bar.add_theme_stylebox_override("panel", Look.flat(Look.NIGHT, Color(Look.HONEY, 0.42), 1, 12, Vector2(10, 8)))
	_root.add_child(_bar)
	for t: String in BUILDINGS:
		var b := _tile(t, str(int(Data.buildings[t].cost) * (2 if t == "fence" else 1)), func() -> void: play.take_building(t))
		_build[t] = b
		_keep("top", b, func(c: Button) -> void:
			var poor: bool = village.stock.wood < int(Data.buildings[t].cost)
			c.set_pressed_no_signal(play.type == t)
			c.get_child(0).modulate.a = 0.45 if poor else 1.0
			c.modulate = Color.WHITE.lerp(Color(1.5, 1.25, 0.8), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)) if _advice_now.get("type", "") == t and advice_key != "wait_wood" and Game.settings.advice else Color.WHITE
			c.tooltip_text = tr("b." + t) + "\n" + _describe(t) + "\n" + Game.say("cost", {"n": int(Data.buildings[t].cost) * (2 if t == "fence" else 1)}) + ("\n" + tr("why.wood") if poor else ""))
	for tool: Array in [["pull", "axe", Play.Tool.PULL], ["chop", "ice", Play.Tool.CHOP]]:
		_keep("top", _tile(tool[1], "", func() -> void: play.take_tool(tool[2])), func(c: Button) -> void:
			c.set_pressed_no_signal(play.tool == tool[2])
			c.visible = tool[0] == "pull" or village.land.frozen
			c.tooltip_text = tr("tool." + tool[0]) + "\n" + tr("tool." + tool[0] + ".d"))
	_keep("top", _tile("spear", "", func() -> void: play.muster()), func(c: Button) -> void:
		c.visible = not village.under_arms() and (village.stock.spear > 0 or village.has("tower"))
		c.tooltip_text = tr("war.muster") + "\n" + _wrap(tr("war.muster.d")))


func _tile(picture: String, below: String, action: Callable) -> Button:
	var b := Look.button("", action)
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(74, 84)
	var inside := Look.column([Look.icon(picture, 52)], 0)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	if below != "":
		var cost := Look.row([Look.label(below, 18, Look.CREAM, true), Look.icon("wood", 18)], 3)
		cost.alignment = BoxContainer.ALIGNMENT_CENTER
		cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_child(cost)
	b.add_child(inside)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flow.add_child(b)
	return b


func _make_hint_and_card() -> void:
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_stylebox_override("panel", Look.flat(Color(0.05, 0.06, 0.10, 0.88), Color.TRANSPARENT, 0, 7, Vector2(12, 7)))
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
	var gap := 22 if _root.size.x > 1600.0 else 9
	if _line.get_theme_constant("separation") != gap:
		_line.add_theme_constant_override("separation", gap)
	var left := _war.size.x + 28.0 if _war.visible else 14.0
	var right := _root.size.x - (_site.size.x + 28.0 if _site.visible else 14.0)
	var tiles := _flow.get_children().filter(func(c: Control) -> bool: return c.visible)
	_flow.custom_minimum_size.x = minf(tiles.size() * 80.0 - 6.0, right - left - 20.0)
	_bar.size = Vector2.ZERO
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)
	_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var middle := _root.size.x * 0.5
	var half := _flow.custom_minimum_size.x * 0.5 + 10.0
	var aside := clampf(middle, left + half, right - half) - middle
	_bar.offset_left += aside
	_bar.offset_right += aside
	if _work.visible and _work.get_child_count() > 0:
		var low := minf(_war.global_position.y if _war.visible else INF, _bar.global_position.y if _bar.visible else INF)
		var rows: Control = _work_frame.get_child(0)
		_work_frame.custom_minimum_size.y = clampf(low - 24.0 - _work_frame.global_position.y, 80.0, rows.get_combined_minimum_size().y)


# --- keeping them up to date -------------------------------------------------

func _process(dt: float) -> void:
	_wait -= dt
	if _wait <= 0.0:
		refresh()
	if _hint.visible:
		var room := _root.size - _hint.size - Vector2(8, 8)
		_hint.position = (_root.get_local_mouse_position() + Vector2(24, 20)).min(room)


func refresh() -> void:
	_wait = 0.2
	var shape := " ".join(village.sites.filter(func(s: Dictionary) -> bool: return s.built >= 1.0 and Data.buildings[s.type].get("work", false)).map(func(s: Dictionary) -> String: return str(s.id)))
	if _work.visible and shape != _work_shape:
		_work_shape = shape
		_fill_work()
	_refresh_war()
	for panel: String in _live:
		for entry: Array in _live[panel]:
			entry[1].call(entry[0])
	_bar.visible = not village.battle.raiding()
	_fit()
	var a := Advice.of(village)
	_advice_now = a
	advice_key = a.key
	_advice.visible = Game.settings.advice
	var what: String = a.get("type", village.site(a.site).type if a.has("site") else "")
	_advice_text.text = Game.say("advice." + a.key, {"type": tr("b." + what) if what != "" else ""})


func _describe(type: String) -> String:
	var facts: Dictionary = Data.buildings[type].duplicate()
	facts.merge(facts.get("room", {}))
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
	var head := Look.row([Look.icon("loyalty" if s.type == "hearth" else s.type, 68), Look.column([Look.title(tr("b." + s.type), 23),
		_keep("site", Look.note("", 250), func(l: Label) -> void: l.text = _status(s))], 2)], 12)
	var box := Look.column([head, Look.note(_unwrapped(s.type), 330, 18, Look.DIM)], 10)
	if s.type != "hearth":
		if Data.buildings[s.type].get("work", false):
			box.add_child(_keep("site", Look.button("", func() -> void:
				if village.staff(s, not s.staffed):
					Sound.ui("click")
				refresh()), func(b: Button) -> void:
				b.visible = s.built >= 1.0
				b.disabled = not s.staffed and village.free_families() <= 0
				b.text = tr("site.unstaff") if s.staffed else tr("site.no_hands" if b.disabled else "site.staff")))
		var back := func() -> int: return int(Data.buildings[s.type].cost * (0.5 if s.built >= 1.0 else 1.0))
		box.add_child(_keep("site", Look.button("", func() -> void:
			village.demolish(s)
			Sound.ui("build")), func(b: Button) -> void:
			b.disabled = village.battle.raiding()
			b.text = Game.say("site.demolish", {"n": back.call()})))
	_site.add_child(box)
	refresh()


func _unwrapped(type: String) -> String:
	return tr("b.hearth.d") if type == "hearth" else _describe(type).replace("\n", " ")


func _status(s: Dictionary) -> String:
	if s.type == "hearth":
		return tr("site.fire_on" if village.hearth >= 1.0 else ("site.fire_low" if village.hearth > 0.0 else "site.fire_out"))
	if s.built < 1.0:
		return Game.say("site.rising", {"n": int(s.built * 100)})
	match s.type:
		"house":
			return tr("site.fire_on" if s.fire >= 1.0 else ("site.fire_low" if s.fire > 0.0 else ("site.fire_out" if village._lived_in(s) else "site.empty_house")))
		"landing":
			return tr("site.landing_now" if village.trader_docked() else ("site.landing_wait" if village.trader_time() < float(Data.rules.trader.sails_seconds) else "site.landing_past"))
		"tower":
			return Game.say("site.tower", {"archers": Data.buildings.tower.archers})
		"store":
			return "\n".join(["wood", "food", "wares"].map(func(g: String) -> String: return Game.say("good.room", {"group": tr("group." + g), "held": village.held(g), "room": village.room(g)})))
	var text := tr("note." + s.note)
	if s.type == "field" and s.note == "growing":
		text = Game.say("site.ripe", {"n": int(s.ripe * 100)}) + " " + text
	elif s.type == "hunter" and s.has("game"):
		text += "\n" + Game.say("site.game", {"n": int(s.game * 100)})
	return text


# --- all workshops -----------------------------------------------------------

func _fill_work() -> void:
	_empty(_work, "work")
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.add_child(Look.title(tr("work.title"), 19))
	list.add_child(_keep("work", Look.label("", 18, Look.DIM), func(l: Label) -> void: l.text = Game.say("work.free", {"n": village.free_families()})))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	for s in village.sites:
		if s.built < 1.0 or not Data.buildings[s.type].get("work", false):
			continue
		var name := Look.button(tr("b." + s.type), func() -> void:
			play.pick(s)
			play.eye.go(Village.middle(s)))
		name.flat = true
		name.alignment = HORIZONTAL_ALIGNMENT_LEFT
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.icon = load("res://assets/icons/%s.png" % s.type)
		name.add_theme_constant_override("icon_max_width", 34)
		var hands := Look.button("", func() -> void:
			village.staff(s, not s.staffed)
			refresh())
		hands.icon = load("res://assets/icons/family.png")
		hands.add_theme_constant_override("icon_max_width", 30)
		hands.toggle_mode = true
		_keep("work", hands, func(b: Button) -> void:
			b.set_pressed_no_signal(s.staffed)
			b.self_modulate.a = 1.0
			b.add_theme_color_override("icon_normal_color", Color(1, 1, 1, 0.35))
			b.disabled = not s.staffed and village.free_families() <= 0
			b.tooltip_text = tr("site.unstaff" if s.staffed else ("site.no_hands" if b.disabled else "site.staff")) + "\n" + tr("note." + s.note))
		_keep("work", name, func(b: Button) -> void:
			b.tooltip_text = tr("note." + s.note)
			b.add_theme_color_override("font_color", Look.CREAM if s.note in ["", "sowing", "harvesting"] else Look.HONEY if s.staffed else Look.DIM))
		rows.add_child(Look.row([name, hands]))
	if rows.get_child_count() == 0:
		rows.add_child(Look.label(tr("work.none"), 18, Look.DIM))
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_work_frame = ScrollContainer.new()
	_work_frame.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_work_frame.add_child(rows)
	list.add_child(_work_frame)
	list.custom_minimum_size.x = 330
	_work.add_child(list)


# --- under arms --------------------------------------------------------------

func _refresh_war() -> void:
	_war.visible = village.under_arms() or village.battle.raiding()
	if not _war.visible:
		_war_shape = ""
		return
	var bands := play.bands()
	var shape := "%s %s %s" % [bands.map(func(b: Dictionary) -> String: return "%s%d" % [b.kind, b.n]), village.battle.raiding(), village.cozy]
	if shape != _war_shape:
		_war_shape = shape
		_fill_war(bands)


func _fill_war(bands: Array[Dictionary]) -> void:
	_empty(_war, "war")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	for b in bands:
		if b.kind != "rider" or village.done.has("seen"):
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
	if not village.battle.raiding():
		orders.add_child(Look.button(tr("war.dismiss"), play.dismiss, _wrap(tr("war.dismiss.d"))))
	box.add_child(orders)
	_war.add_child(box)


func _band_card(b: Dictionary) -> Control:
	var find := func() -> Dictionary:
		for now in play.bands():
			if now.kind == b.kind and now.n == b.n:
				return now
		return {}
	var title := tr("war." + b.kind) if b.n == 0 else Game.say("war.group", {"n": b.n})
	var head := Look.row([Look.label(title, 19, Look.ALARM if b.kind == "rider" else Look.HONEY, true), _gap(), _keep("war", Look.label("", 18), func(l: Label) -> void:
		var now: Dictionary = find.call()
		if not now.is_empty():
			var fleeing: bool = b.kind == "spear" and village.battle.rally > 0.0 or b.kind == "rider" and village.battle.phase == "flee"
			l.text = tr("war.fleeing") if fleeing else ("%d %s" % [now.men.size(), tr("war." + b.kind)] if b.n > 0 else str(now.men.size())))])
	var bars := GridContainer.new()
	bars.columns = 2
	bars.add_theme_constant_override("h_separation", 10)
	bars.add_theme_constant_override("v_separation", 2)
	for row: Array in [["war.strength", "strength", Look.CREAM], ["war.courage", "courage", Color(1.0, 0.78, 0.35)], ["war.tired", "tired", Color(0.62, 0.80, 0.92)]]:
		if b.kind == "archer":
			break
		bars.add_child(Look.label(tr(row[0]), 16, Look.DIM))
		bars.add_child(_keep("war", Bar.new(row[2]), func(bar: Bar) -> void:
			var now: Dictionary = find.call()
			bar.show_value(now[row[1]] if not now.is_empty() else 0.0)))
	var card := PanelContainer.new()
	card.add_child(Look.column([head, bars], 3))
	_keep("war", card, func(p: PanelContainer) -> void:
		var now: Dictionary = find.call()
		var on: bool = b.kind == "spear" and not now.is_empty() and now.men.any(func(f: Battle.Fighter) -> bool: return f in play.selected)
		p.add_theme_stylebox_override("panel", Look.flat(Color(0.13, 0.32, 0.34, 0.9) if on else Look.SLATE, Look.TURQUOISE if on else Color(Look.HONEY, 0.2), 1, 8, Vector2(12, 7))))
	if b.kind == "spear":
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


# --- telling things ----------------------------------------------------------

func _filled(key: String, args: Dictionary) -> String:
	var facts := args.duplicate()
	if facts.has("side"):
		facts.side = tr("side." + facts.side)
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
		var style := Look.flat(Look.NIGHT if state == "normal" else Look.SLATE, Look.TURQUOISE if good else Look.ALARM, 0, 6, Vector2(16, 9))
		style.border_width_left = 5
		b.add_theme_stylebox_override(state, style)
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
