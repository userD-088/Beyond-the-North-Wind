class_name Ending extends CanvasLayer
## The last page: the river breaks up at sunrise, or wolves run through the lanes.

var play: Play
var won := false

var _time := 0.0
var _black := ColorRect.new()
var _bars: Array[ColorRect] = []
var _page := MarginContainer.new()


func _init(of: Play, victory: bool) -> void:
	play = of
	won = victory
	layer = 8


func _ready() -> void:
	play.eye.free = false
	_black.color = Color(0.02, 0.025, 0.05, 0.0)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0.02, 0.025, 0.05)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0
		bar.anchor_bottom = bar.anchor_top
		add_child(bar)
		_bars.append(bar)
	add_child(_page)
	_page.theme = Look.theme()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		_page.add_theme_constant_override("margin_" + side, 90)
	var river := play.village.land.river_z(6.0)
	if won:
		# look down the river to where the sun comes up
		play.world.show_at = 19.98
		play.eye.go(Vector2(30, river + 5.0), 62.0)
		play.eye.turn = play.eye._turn + wrapf(1.70 - play.eye._turn, -PI, PI)
		play.eye.tilt = -0.46
		Sound.ui("thaw")
	else:
		Sound.ui("drum")
	var after := create_tween()
	after.tween_interval(6.0 if won else 5.0)
	after.tween_callback(_words)
	after.tween_interval(3.5)
	after.tween_callback(_chronicle)


func _process(dt: float) -> void:
	_time += dt
	for i in 2:
		var high := 78.0 * smoothstep(0.0, 1.6, _time)
		_bars[i].offset_top = 0.0 if i == 0 else -high
		_bars[i].offset_bottom = high if i == 0 else 0.0
	if won:
		play.world.show_at = 19.98 + 1.3 * smoothstep(0.5, 17.0, _time)
		play.eye.go(play.eye.spot + Vector2(dt * 0.9, 0))
	else:
		# into the dark, and when it lifts nobody is left
		_black.color.a = smoothstep(0.4, 2.0, _time) - smoothstep(2.6, 5.0, _time)
		if _time > 2.2 and not play.world.wolves:
			play.world.wolves = true
			Sound.ui("wolves")
			play.world.show_at = 17.6
			play.world.light.show_snowfall(1.0)
			play.eye.go(Village.FIRE + Vector2(0, -1), 34.0)
			play.eye.turn = 0.35
			play.eye.tilt = 0.06
			play.eye.place()
		play.eye.turn += dt * 0.012


func _words() -> void:
	var words := Look.column([Look.title(tr("end.won" if won else "end.lost"), 62, Look.CREAM), Look.label(tr("end.won.d" if won else "end.lost.d"), 26)], 4)
	for l: Label in words.get_children():
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 3)
		l.add_theme_constant_override("shadow_outline_size", 12 if l == words.get_child(0) else 6)
	words.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	words.modulate.a = 0.0
	_page.add_theme_constant_override("margin_top", 120)
	_page.add_theme_constant_override("margin_bottom", 110)
	_page.add_child(words)
	create_tween().tween_property(words, "modulate:a", 1.0, 1.5)


func _chronicle() -> void:
	var box := Look.column([Look.title(tr("chron.title"), 24)], 9)
	for line in lines(play.village):
		box.add_child(Look.note(line, 520, 20))
	var buttons: Array[Control] = [Look.button(tr("end.again"), Game.new_game)]
	var saves := Game.list_saves()
	if not won and not saves.is_empty():
		buttons.append(Look.button(tr("end.reload"), func() -> void:
			var v := Game.load_game(saves[0].file)
			if v:
				Game.start(v)))
	buttons.append(Look.button(tr("menu.to_title"), Game.open_title))
	box.add_child(HSeparator.new())
	box.add_child(Look.row(buttons, 10))
	var panel := Look.panel(box)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	panel.size_flags_vertical = Control.SIZE_SHRINK_END
	panel.modulate.a = 0.0
	_page.add_child(panel)
	create_tween().tween_property(panel, "modulate:a", 1.0, 1.2)


## The year in a few sentences, only what really happened.
static func lines(v: Village) -> Array[String]:
	var t := v.tally
	var facts := {"n": v.families, "metres": t.get("fence", 0) * 2}
	for key: String in ["lost", "trees", "fish", "bread", "iron", "spears", "rider", "spear"]:
		facts[key] = t.get(key, 0)
	var list: Array[String] = ["families" if v.over == "won" else "nobody"]
	if facts.lost > 0:
		list.append("lost")
	list.append("trees")
	if facts.fish + facts.bread > 0:
		list.append("food")
	if facts.iron > 0 and facts.spears > 0:
		list.append("iron")
	if facts.metres >= 40:
		list.append("fence")
	if v.done.has("raid_result"):
		list.append("raid_" + str(v.done.raid_result))
		list.append("fallen" if facts.spear > 0 else "unhurt")
	if v.over == "won":
		list.append("last")
	list.assign(list.map(func(key: String) -> String: return Game.say("chron." + key, facts)))
	return list
