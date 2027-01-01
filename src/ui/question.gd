class_name Question extends PanelContainer
## Something stands before us: a few words at the lower edge, and what can be done about it.

const HOME := "visit.home"

var play: Play
var realm: Realm

var _shape := ""
var _bar: Hud.Bar         # how far it still is, as long as they drive or wait


func _init(of: Play) -> void:
	play = of
	realm = of.realm
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	hide()


## Made anew whenever there is something else to say.
func show_now() -> void:
	var trek := play.village.trial as Trek
	var shape := _what(trek)
	visible = shape != ""
	if shape != "" and shape != _shape:
		_make(_on_the_way(trek) if trek else _in_the_land())
	_shape = shape
	if shape == "" and not play.village.trial:      # nothing to be seen any more
		play.eye.lift = 0.0
		play.eye.lean = 0.0
	if trek and _bar:
		_bar.show_value(trek.way if trek.phase == "march" else 1.0 - trek.clock / float(trek.rules.rest_seconds))


## Everything the words depend on. Empty: nobody says anything.
func _what(t: Trek) -> String:
	if t:
		if t.phase == "sunrise" and t.clock < float(t.rules.sunrise_seconds) * 0.75:      # not while it comes up
			return ""
		return "%s %s %d %d %d %s %s" % [t.state, t.phase, t.night, t.march, t.sleds, t.storm, t.news]
	var o := realm.omens
	if o.now.is_empty() or o.now.town != play.village.plot or play.village.camp:
		return ""
	return o.now.id + str(o.choices().map(func(c: Array) -> bool: return o.can_answer(c[0])))


func _make(q: Dictionary) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var buttons := Look.row([], 10)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	for c: Array in q.choices:      # [words, what happens, can it be done, tip]
		var b := Look.button(c[0], c[1], Hud._wrap(c[3]) if c.size() > 3 else "")
		b.disabled = c.size() > 2 and not c[2]
		buttons.add_child(b)
	add_child(Look.column([Look.title(q.title, 24)] + q.lines + [buttons], 10))
	size = Vector2.ZERO
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)


static func _goods(what: Dictionary) -> String:
	return ", ".join(what.keys().map(func(g: String) -> String: return "%d %s" % [what[g], Game.tr("group.food" if g == "food" else "good." + g)]))


## What has shown itself in this town.
func _in_the_land() -> Dictionary:
	var o := realm.omens
	var id: String = o.now.id
	var choices := [[tr("omen.look"), play.look_at_it]]
	for c: Array in o.choices():
		var what := _goods(c[1] if c[1] else c[2])
		choices.append([tr("omen.%s.%s" % [id, c[0]]) + (" (%s)" % what if what != "" else ""), _answer.bind(c[0]), o.can_answer(c[0]), _goods(c[2]) if c[1] else ""])
	return {"title": tr("omen." + id), "lines": [Look.note(tr("omen.%s.d" % id), 640, 20)], "choices": choices}


func _answer(how: String) -> void:
	var id: String = realm.omens.now.get("id", "")
	if not realm.omens.answer(how):
		return
	Sound.ui("click" if how == "keep" else "gusli")
	if id == "rise" and how == "give":
		play.open_page("sleds")
	play.hud.refresh()


## Another evening on the way north, or something that lies across it.
func _on_the_way(t: Trek) -> Dictionary:
	_bar = null
	var at := t.state if t.state != "" and t.state != "given" else t.phase
	var less := int(t.rules.eats) * t.sleds + int(t.rules.burns_storm if t.storm else t.rules.burns)
	var lines := []
	if at in ["camp", "march", "rest", "wolves", "ice", "stranger"]:
		var icon := func(name: String, words: String) -> Control: return Look.row([Look.icon(name, 26), Look.label(words, 19)], 6)
		var facts := Look.row([Look.label(Game.say("trek.march", {"n": t.march + 1, "of": int(t.rules.marches)}), 19), icon.call("sled", str(t.sleds)), icon.call("bread", Game.say("trek.loads", {"n": ceili(t.loads), "less": less}))], 26)
		facts.alignment = BoxContainer.ALIGNMENT_CENTER
		lines.append(facts)
	var say := func(key: String) -> void: lines.append(Look.note(tr(key), 640, 20))
	if t.news != "" and at in ["camp", "march"]:
		say.call(t.news)
	var choices := []
	match at:
		"camp":
			say.call("trek.storm" if t.storm else "trek.camp.%d" % t.march)
			if t.storm:
				choices = [[tr("trek.stay"), t.order.bind("stay")], [tr("trek.blind"), t.order.bind("go")]]
			else:
				choices = [[tr("trek.go"), t.order.bind("go")]]
		"march", "rest":
			if at == "rest" or t.news == "":
				say.call("trek.rest" if at == "rest" else ("trek.on_way.storm" if t.storm else "trek.on_way"))
			_bar = Hud.Bar.new(Look.HONEY, 380)
			var middle := Look.row([_bar])
			middle.alignment = BoxContainer.ALIGNMENT_CENTER
			lines.append(middle)
		"wolves", "ice", "stranger":
			say.call("trek." + at)
			var price := float(t.rules.gives[at])
			choices = [[Game.say("trek.%s.give" % at, {"n": price}), t.answer.bind(true), t.loads >= price], [tr("trek.%s.keep" % at), t.answer.bind(false)]]
		"gate":
			say.call("trek.gate")
			choices = [[tr("trek.gate.give"), t.decide.bind(true)], [tr("trek.gate.keep"), t.decide.bind(false)]]
		"sunrise":
			say.call("trek.sunrise")
			choices = [[tr("trek.go_on"), t.go_on]]
		_:
			say.call("trek." + at)
			choices = [[tr("trek.turn" if at == "shut" else HOME), realm.omens.come_home.bind(t)]]
	return {"title": Game.say("trek.night", {"n": mini(t.night, int(t.rules.nights)), "of": int(t.rules.nights)}), "lines": lines, "choices": choices}
