class_name Film extends CanvasLayer
## A short film at one of the old places: black bars, the eye flies along by itself, somebody tells, and there is music.

signal over

const DARK := 0.6          # seconds out of the dark at the start of a shot, and into it again at its end
const BAR := 0.115         # of the height of the screen

var play: Play
var shots: Array[Dictionary]      # s = seconds, eye and look = points a curve leads along, say and title = texts, minutes = light from and to, run = what else goes on, 0 to 1; the first one has the tune

var _at := 0
var _time := 0.0
var _gone := false
var _black := ColorRect.new()
var _title := Look.title("", 76, Look.CREAM)
var _words := Look.note("", 1500, 28, Look.CREAM)
var _hint := Look.label("film.on", 17, Look.DIM)
var _music: AudioStreamPlayer
var _plays := false


func _init(of: Play, what: Array[Dictionary]) -> void:
	play = of
	shots = what
	layer = 8


func _ready() -> void:
	play.eye.set_process(false)
	play.hud.hide()
	play.marks.hide()
	var stop := Control.new()       # no click gets past it
	stop.theme = Look.theme()
	stop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stop)
	_black.color = Color(0.01, 0.012, 0.02)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stop.add_child(_black)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0.01, 0.012, 0.02)
		bar.set_anchors_preset(Control.PRESET_FULL_RECT)
		bar.anchor_bottom = BAR if top else 1.0
		bar.anchor_top = 0.0 if top else 1.0 - BAR
		stop.add_child(bar)
	for l: Label in [_title, _words]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 3)
		l.add_theme_constant_override("shadow_outline_size", 12)
	var box := Look.column([_title, _words], 2)
	stop.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.anchor_top = 1.0 - BAR - 0.03
	box.anchor_bottom = box.anchor_top
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stop.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_words.custom_minimum_size.x = minf(1500.0, get_viewport().get_visible_rect().size.x - 80.0)
	_show()


func _process(dt: float) -> void:
	if Game.cover == null and not _gone:
		if not _plays:
			_plays = true
			_music = Sound.ui(shots[0].tune)
		_time += minf(dt, 0.1)
		if _time >= float(shots[_at].s):
			if _at == shots.size() - 1:
				_leave()
			else:
				_at += 1
				_time = 0.0
	_show()


func _input(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventMouseButton and _time + _at > 1.0:
		get_viewport().set_input_as_handled()
		if e.pressed and not e.is_echo() and Game.cover == null and (e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] if e is InputEventMouseButton else e.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]):
			_leave()


func _show() -> void:
	var shot := shots[_at]
	var t := clampf(_time / float(shot.s), 0.0, 1.0)
	t = lerpf(t, smoothstep(0.0, 1.0, t), 0.45)           # sets out gently and comes to rest gently
	var land := play.village.land
	if not _gone:
		var at := along(shot.eye, t)
		at.y = maxf(at.y, land.height(at.x, at.z) + 0.5)
		play.eye.stand(at, along(shot.look, t))
		if shot.has("minutes"):
			play.world.show_at = lerpf(shot.minutes[0], shot.minutes[1], t)
		if shot.has("run"):
			shot.run.call(t)
		_black.color.a = 1.0 - smoothstep(0.0, DARK, _time) + smoothstep(shot.s - DARK, shot.s, _time)
	_title.text = tr(shot.get("title", ""))
	_title.visible = shot.has("title")
	_words.text = tr(shot.get("say", ""))
	var heard := smoothstep(0.5, 1.5, _time) * (1.0 - smoothstep(shot.s - 1.1, shot.s - 0.4, _time))
	_words.modulate.a = heard
	_title.modulate.a = heard
	_hint.modulate.a = 0.8 * smoothstep(1.0, 2.5, _time + 9.0 * _at)


## Into the dark, and when it lifts everything is as the player knows it.
func _leave() -> void:
	if _gone:
		return
	_gone = true
	var run := create_tween()
	run.tween_property(_black, "color:a", 1.0, 0.35)
	if is_instance_valid(_music):       # the tune may have ended before the film
		run.parallel().tween_property(_music, "volume_db", -50.0, 1.2)
	run.tween_callback(_hand_over)
	run.tween_property(_black.get_parent(), "modulate:a", 0.0, 0.8)
	run.tween_callback(queue_free)


func _hand_over() -> void:
	for shot in shots:       # whatever should have happened by now has happened
		if shot.has("run"):
			shot.run.call(1.0)
	var stop: Control = _black.get_parent()
	for c: Control in [stop] + stop.get_children():      # the picture still comes up, but the hand may go on
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(false)
	play.film = null
	play.world.show_at = -1.0
	play.eye.set_process(true)
	play.eye.place()
	play.marks.show()
	play.hud.show()
	play.hud.refresh()
	over.emit()


## The point at t of a curve that starts at the first point, ends at the last and is drawn towards those between.
static func along(points: Array, t: float) -> Vector3:
	var p := points.duplicate()
	while p.size() > 1:
		for i in p.size() - 1:
			p[i] = (p[i] as Vector3).lerp(p[i + 1], t)
		p.pop_back()
	return p[0]


# --- what there is to see ----------------------------------------------------

## The first sight of an old place.
static func arrival(play: Play) -> Array[Dictionary]:
	var v := play.village
	match v.trial.kind if v.trial else v.quest:
		"shore": return _shore(play)
		"watch": return _stone(play)
		"torch": return _mountain(play)
		"hunt": return _swamp(play)
		"wind": return _steppe(play)
	return []


## It has given what it had to give.
static func gift(play: Play) -> Array[Dictionary]:
	var v := play.village
	match v.trial.kind if v.trial else v.quest:
		"shore": return _signs(play)
		"watch": return _sunrise(play)
		"torch": return _eternal(play)
		"hunt": return _caught(play)
		"wind": return _sung(play)
	return []


## Turns steps to the right of a middle, steps away from it and metres above the ground into a place.
static func _from(land: Land, middle: Vector2, out: Vector2) -> Callable:
	return func(right: float, away: float, up: float) -> Vector3: return land.ground(middle + out.orthogonal() * right + out * away) + Vector3(0, up, 0)


## The same hour in every season: how much of it has passed.
static func _hour(play: Play, spring: float, summer: float, autumn: float, winter: float) -> float:
	return [spring, summer, autumn, winter][play.village.season()]


static func _shore(play: Play) -> Array[Dictionary]:
	var land := play.village.land
	var hill := land.hill
	var foot := play.village.foot_of_hill()
	var out := (foot - hill).normalized()
	var f := foot.distance_to(hill)
	var p := _from(land, hill, out)
	var dawn := _hour(play, 0.1, 5.25, 11.3, 15.4)
	var water := func(x: float, z: float, up: float) -> Vector3: return Vector3(hill.x + x, up, land.river_z(hill.x + x) + z)
	return [
		{"tune": "ancient", "s": 7.5, "eye": [water.call(-52.0, -6.0, 2.2), water.call(-20.0, 8.0, 7.0)], "look": [Vector3(hill.x, 4.0, hill.y), Vector3(hill.x, 9.0, hill.y)], "minutes": [dawn, dawn + 0.15], "say": "film.shore.0"},
		{"s": 7.0, "eye": [p.call(8.2, f + 2.6, 3.6), p.call(5.6, f + 1.4, 3.0)], "look": [p.call(2.7, f - 3.5, 1.6), p.call(2.7, f - 3.5, 1.9)], "minutes": [dawn + 0.15, dawn + 0.35], "say": "film.shore.1"},
		{"s": 9.0, "eye": [p.call(1.0, f + 2.0, 3.0), p.call(3.0, f - 16.0, 19.0), p.call(-8.5, 13.0, 7.0)], "look": [p.call(0.0, f - 14.0, 3.0), p.call(0.0, 8.0, 3.0), p.call(0.0, 0.0, 2.2)],
			"minutes": [dawn + 0.35, dawn + 0.75], "title": "place.shore", "say": "film.shore.2"}]


static func _signs(play: Play) -> Array[Dictionary]:
	var land := play.village.land
	var out := (play.village.foot_of_hill() - land.hill).normalized()
	var p := _from(land, land.hill, out)
	var late := _hour(play, 4.15, 10.6, 14.2, 16.4)
	var light := func(t: float) -> void: World.tell(play.world.altar, "signs", t)
	return [
		{"tune": "signs", "s": 6.5, "eye": [p.call(-3.0, 1.6, 1.5), p.call(1.5, 2.6, 1.9)], "look": [p.call(5.0, -2.4, 1.6), p.call(4.6, -2.6, 2.2)], "minutes": [late, late + 0.1], "say": "film.signs.0", "run": light},
		{"s": 7.0, "eye": [p.call(1.5, 11.5, 1.6), p.call(-1.0, 14.0, 5.5)], "look": [p.call(0.0, 0.0, 1.8), p.call(0.0, 0.0, 2.6)], "minutes": [late + 0.1, late + 0.2], "title": "visit.done", "say": "visit.done.d"}]


static func _stone(play: Play) -> Array[Dictionary]:
	var land := play.village.land
	var p := _from(land, land.hill, (play.village.foot_of_hill() - land.hill).normalized())
	return [
		{"tune": "ancient", "s": 7.5, "eye": [p.call(30.0, 34.0, 20.0), p.call(17.0, 27.0, 11.0)], "look": [p.call(0.0, 0.0, 4.5), p.call(1.0, 0.0, 4.0)], "minutes": [3.85, 4.1], "say": "film.stone.0"},
		{"s": 7.0, "eye": [p.call(8.0, 7.4, 0.8), p.call(2.0, 9.6, 2.6)], "look": [p.call(4.3, 1.6, 0.9), p.call(0.6, 2.5, 3.5)], "minutes": [4.1, 4.35], "say": "film.stone.1"},
		{"s": 8.5, "eye": [p.call(-17.0, 7.0, 6.5), p.call(-6.5, 17.0, 2.2)], "look": [p.call(0.0, 3.0, 2.2), p.call(0.8, 2.0, 3.0)], "minutes": [4.45, 4.62], "title": "place.stone_head", "say": "film.stone.2"}]


static func _sunrise(play: Play) -> Array[Dictionary]:
	var land := play.village.land
	var p := _from(land, land.hill, (play.village.foot_of_hill() - land.hill).normalized())
	return [
		{"tune": "signs", "s": 9.0, "eye": [p.call(-7.0, 15.0, 2.0), p.call(3.5, 13.0, 3.6)], "look": [p.call(0.5, 2.0, 3.2), p.call(0.5, 2.0, 3.8)], "minutes": [5.0, 5.4], "title": "trial.watch.won", "say": "trial.watch.won.d"}]


static func _swamp(play: Play) -> Array[Dictionary]:
	var land := play.village.land
	var trial := play.village.trial
	var p := _from(land, trial.pos, Vector2.DOWN)
	return [
		{"tune": "ancient", "s": 7.5, "eye": [p.call(-44.0, 20.0, 1.4), p.call(-22.0, 14.0, 2.0)], "look": [p.call(0.0, 2.0, 2.4)], "minutes": [5.12, 5.25], "say": "film.swamp.0"},
		{"s": 7.0, "eye": [p.call(5.0, 9.5, 0.8), p.call(-3.5, 9.0, 1.2)], "look": [p.call(0.0, 1.5, 3.4), p.call(0.0, 2.0, 3.0)], "minutes": [5.25, 5.4], "say": "film.swamp.1"},
		{"s": 8.0, "eye": [p.call(13.0, 62.0, 2.6), p.call(3.0, 60.0, 4.6)], "look": [p.call(0.0, 20.0, 1.5), p.call(0.0, 6.0, 1.5)], "minutes": [5.4, 5.7], "title": "place.dragon_swamp", "say": "film.swamp.2"}]


static func _caught(play: Play) -> Array[Dictionary]:
	var trial := play.village.trial
	var p := _from(play.village.land, trial.pos, trial.face)
	return [
		{"tune": "signs", "s": 8.5, "eye": [p.call(11.0, 9.0, 1.8), p.call(-9.0, 12.0, 4.2)], "look": [p.call(0.0, 1.0, 1.2)], "title": "trial.hunt.won", "say": "trial.hunt.won.d"}]


static func _mountain(play: Play) -> Array[Dictionary]:
	var fire := play.village.land.ground(Village.FIRE)
	var top := Vector3(PeakView.MIDDLE.x, PeakView.HIGH, PeakView.MIDDLE.y)
	var late: float = play.village.clock() / 60.0
	return [
		{"tune": "signs", "s": 8.0, "eye": [fire + Vector3(-85, 7, -24), fire + Vector3(-40, 22, -40)], "look": [top + Vector3(0, -150, 0), top + Vector3(0, -95, 0)], "minutes": [late - 0.22, late - 0.08], "say": "film.gold.0"},
		{"s": 9.0, "eye": [fire + Vector3(11, 1.7, 8), fire + Vector3(-3, 3.4, 15)], "look": [fire + Vector3(0, 1.8, -2), fire + Vector3(0, 5.5, -12)], "minutes": [late - 0.08, late], "title": "place.golden_mountain", "say": "film.gold.1"}]


## Up the turns of the way with the torches, and then the bowl on the top.
static func _eternal(play: Play) -> Array[Dictionary]:
	var peak: PeakView = play.world.trial
	var top := peak.spot(1.0, Vector2.ZERO)
	var by := func(way: float, off: float, up: float) -> Vector3:
		var p := peak.spot(way)
		var out := Vector2(p.x - PeakView.MIDDLE.x, p.z - PeakView.MIDDLE.y).normalized() * off
		return p + Vector3(out.x, up, out.y)
	var go := func(from: float, to: float, blaze: float) -> Callable:
		return func(t: float) -> void:
			peak.climb = lerpf(from, to, t)
			peak.fire = blaze * smoothstep(0.22, 0.34, t)
	return [
		{"tune": "ancient", "s": 7.5, "eye": [by.call(0.40, 1.5, 2.4), by.call(0.41, 4.0, 4.2)], "look": [by.call(0.43, 0.0, 1.5), by.call(0.45, 0.0, 2.6)], "say": "film.gold.2", "run": go.call(0.56, 0.575, 0.0)},
		{"s": 6.0, "eye": [Vector3(top.x - 120.0, 70.0, top.z + 330.0), Vector3(top.x - 30.0, 130.0, top.z + 300.0)], "look": [top + Vector3(0, -110, 0), top + Vector3(0, -70, 0)], "run": go.call(0.60, 0.94, 0.0)},
		{"s": 10.0, "eye": [top + Vector3(8.5, 2.4, -8.0), top + Vector3(-5.0, 6.5, -14.5)], "look": [top + Vector3(0, 1.7, 0), top + Vector3(0, 0.6, 6.0)], "title": "trial.torch.won", "say": "trial.torch.won.d", "run": go.call(0.985, 1.0, 1.0)}]


static func _steppe(play: Play) -> Array[Dictionary]:
	var at := play.village.trial.ground()
	var p := _from(play.village.land, at, Vector2.DOWN)
	return [
		{"tune": "ancient", "s": 7.5, "eye": [p.call(38.0, 40.0, 1.0), p.call(20.0, 30.0, 2.2)], "look": [p.call(0.0, 0.0, 3.6), p.call(0.0, 0.0, 3.2)], "minutes": [8.1, 8.25], "say": "film.wind.0"},
		{"s": 7.0, "eye": [p.call(-9.5, 7.0, 2.2), p.call(-3.0, 11.5, 4.6)], "look": [p.call(0.0, 1.0, 4.4), p.call(0.0, 0.5, 4.8)], "minutes": [8.25, 8.4], "say": "film.wind.1"},
		{"s": 8.5, "eye": [p.call(-20.0, 16.0, 12.0), p.call(-6.0, 27.0, 7.0)], "look": [p.call(0.0, 0.0, 1.5), p.call(0.0, 0.0, 2.4)], "minutes": [8.4, 8.6], "title": "place.stone_bird", "say": "film.wind.2"}]


## For a moment it looks as if it were about to take off.
static func _sung(play: Play) -> Array[Dictionary]:
	var trial: Wind = play.village.trial
	var p := _from(play.village.land, trial.ground(), Vector2.from_angle(trial.turn))
	var rise := func(t: float) -> void: play.world.trial.lift = smoothstep(0.15, 0.45, t) * smoothstep(1.0, 0.72, t)
	return [
		{"tune": "signs", "s": 10.0, "eye": [p.call(12.0, 17.0, 1.2), p.call(-9.0, 20.0, 3.0)], "look": [p.call(0.0, 1.0, 4.3), p.call(0.0, 0.0, 4.2)], "title": "trial.wind.won", "say": "trial.wind.won.d", "run": rise}]
