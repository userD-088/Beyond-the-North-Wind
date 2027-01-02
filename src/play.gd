class_name Play extends Node3D
## One place of the realm while it is on the screen: the picture of it, the player's hand and the surface.

enum Tool { NONE, BUILD, PULL, CHOP, ADD }

const STEP := 0.1
const FIRE_SITE := {"id": -1, "type": "hearth"}
const TONES := [0.667, 0.75, 0.889, 1.0, 1.125, 1.333, 1.5]      # the fires round the stone, five tones to the octave

var realm: Realm
var village: Village                       # the town or the battlefield that is shown
var world: World
var eye: Eye
var marks: Marks
var hud: Hud
var menu: Control                          # the open menu or page, or null
var film: Film                             # as long as one runs, nobody does anything

var speed := 1.0
var paused := false
var tool := Tool.NONE
var type := ""                             # what is being built, or built on
var rot := 0
var moving := {}                           # the hut that is being put up somewhere else
var chosen := {}                           # the building whose panel is open
var selected: Array[Battle.Fighter] = []
var groups := {}                           # number -> {"ids": fighter ids, "size": heads when it was stored}
var in_line := true                        # formation: a line, or a loose band
var box := Rect2()
var boxing := false
var saved_at := 0.0                        # village time of the last save, to know what would be lost

var _ghost: MeshInstance3D
var _tint := StandardMaterial3D.new()
var _left := false
var _left_from := Vector2.ZERO
var _left_ground := Vector2.ZERO
var _right := false
var _right_from := Vector2.ZERO
var _right_ground := Vector2.ZERO
var _turning := false
var _rest := 0.0                           # village time not played yet
var _autosave := -1
var _last_number := [-1, 0]
var _hovered := {}
var _along := Vector2.ZERO                 # where the sleds are


func _init(r: Realm) -> void:
	realm = r
	village = r.place()


func _ready() -> void:
	if Game.cover == null:       # behind a loading screen that one builds it, step by step
		build()


func build() -> void:
	var scenery := Scenery.new(village.land)
	await scenery.lay()
	world = World.new(village, scenery)
	add_child(world)
	eye = Eye.new(village.land)
	add_child(eye)
	marks = Marks.new(village.land)
	add_child(marks)
	_tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hud = Hud.new(self)
	add_child(hud)
	saved_at = village.time
	village.said.connect(_on_said)
	realm.said.connect(_on_said)
	village.season_began.connect(func(i: int) -> void:
		_autosave = i
		if i > 0:
			hud.card("season.%d" % i, "season.%d.d" % i))
	village.year_ended.connect(_on_year)
	realm.ended.connect(_on_ended)
	realm.place_changed.connect(func() -> void: Game.start.call_deferred(realm))
	realm.asked.connect(func() -> void: hud.ask())
	realm.omens.came.connect(_on_omen)
	realm.age_began.connect(func(_index: int) -> void: open_page("age"))
	village.site_gone.connect(func(s: Dictionary) -> void: if chosen.get("id", -9) == s.id: pick({}))
	if village.trial:
		_face_trial()
	elif village.quest != "":
		var up := (village.land.hill - village.foot_of_hill()).normalized()
		eye.turn = atan2(up.x, -up.y)
		eye.go(village.foot_of_hill() + up * 5.0, 50.0)
		eye.place()
		tool = Tool.CHOP
		_greet("visit.begin.d")
	elif village.camp:
		eye.go(Village.FIRE, 70.0)
		var card := "field.storm" if village.raid.get("way", "") == "fort" else "field.begin"
		hud.card.call_deferred(card, card + ".d")
	else:
		eye.far = clampf(40.0 + village.families * 0.5, 62.0, 115.0)      # the bigger the town, the further one steps back to see it
	if realm.abroad.fate != "" and not village.camp:
		open_page.call_deferred("fate")
	elif not realm.demand.is_empty():
		hud.ask.call_deferred()
	if village.time == 0.0:
		_autosave = 0
		eye.far = 95.0
		eye.place()
		eye.far = 58.0
		hud.card.call_deferred(village.town_name(), "season.0.d")
	if village.under_arms():
		_new_groups()


func _process(dt: float) -> void:
	if film:             # nobody does anything meanwhile, but the fires burn and the beast breathes
		world.show_frame(dt, minf(dt, 0.1))
		return
	var live := 0.0
	if village.over == "" and not paused and menu == null:
		live = minf(dt, 0.1) * speed
		_rest += live
		while _rest >= STEP and village.over == "":
			_rest -= STEP
			realm.tick(STEP)
	if _autosave >= 0:
		autosave("auto%d" % _autosave)
		_autosave = -1
	world.show_frame(dt, live)
	if village.trial is Trek:      # the eye goes along with the sleds
		var now: Vector2 = world.trial.sleds_at()
		eye.spot += now - _along
		eye._spot += now - _along
		_along = now
		if village.trial.state == "given" and village.trial.clock > 5.0 and eye.pace == 1.0:
			see_it_rise()
	selected = selected.filter(func(f: Battle.Fighter) -> bool: return f.up() and f in village.battle.fighters)
	if village.trial and not selected.is_empty():      # whoever is on their feet again belongs to it again
		var on := {}
		for f in selected:
			on[village.trial.band_of(f)] = true
		selected = village.battle.men().filter(func(f: Battle.Fighter) -> bool: return on.has(village.trial.band_of(f)))
	# a button let go over a panel never reaches _unhandled_input
	var mouse := get_viewport().get_mouse_position()
	if _left and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_left_up(mouse, false)
	if _right and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_right_up(mouse)
	_show_hand(mouse)


## Up the hill towards the face in the stone, or over the swamp from the sled.
func _face_trial() -> void:
	var trial := village.trial
	if trial is Trek:
		var way: Vector2 = trial.heading(trial.metres())
		_along = world.trial.sleds_at()
		eye.bounds = Rect2(-240, -520, 480, 860)
		eye.turn = atan2(way.x, -way.y) + 0.30
		eye.tilt = -0.25
		eye.lift = 0.20
		eye.go(_along, 38.0)
		eye.place()
		trial.turned.connect(func() -> void: hud.refresh())
		return
	if trial is Song:
		trial.sounded.connect(func(note: int, _ours: bool) -> void: Sound.ui("hum", TONES[note]))
		trial.wrong.connect(func() -> void: Sound.ui("creak"))
		trial.over.connect(func() -> void:
			Sound.ui("gusli")
			hud.card("trial.song.won", "trial.song.won.d"))
	if trial is Wind:
		trial.changed.connect(func(sings: bool) -> void:
			if sings:
				Sound.ui("hum", 0.75))
	match trial.kind:
		"wind":
			eye.turn = 2.6
			eye.tilt = -0.24
			eye.lift = 0.10
			eye.go(trial.ground(), 38.0)
		"watch", "song":
			var out := (village.foot_of_hill() - village.land.hill).normalized()
			eye.turn = atan2(-out.x, out.y) + 0.35
			eye.tilt = -0.26
			eye.go(village.land.hill + out * 2.0, 36.0)
		"hunt": eye.go(trial.sled().lerp(trial.pos, 0.5), 52.0)
		"torch":        # from the fire, beside the panel, up to the top of the mountain
			eye.tilt = -0.34
			eye.lift = 0.24
			eye.go(Village.FIRE + Vector2(-17, -6), 62.0)
	eye.place()
	_greet("trial.%s.begin" % trial.kind)


## The first time at an old place there is a film. Then, as always, what it is called and what it asks of us.
func _greet(below: String) -> void:
	var words := func() -> void: hud.card("place." + village.quest, below)
	var shots := Film.arrival(self)
	if shots.is_empty() or realm.deeds.has("seen." + village.quest):
		words.call_deferred()
	else:
		realm.deeds["seen." + village.quest] = true
		show_film(shots, words)


func show_film(shots: Array[Dictionary], after := Callable()) -> void:
	film = Film.new(self, shots)
	if after.is_valid():
		film.over.connect(after)
	add_child(film)


## The eye turns round slowly and looks back through the gate, over the fire and down the road.
func see_it_rise() -> void:
	eye.pace = 0.11
	eye.face(PI)
	eye.tilt = -0.40
	eye.lift = 0.20
	eye.go(village.trial.spot(village.trial.path().get_baked_length()) + Vector2(0, -17.0 - TrekView.GATE), 26.0)


## Something has shown itself. Whoever has nothing in hand looks there.
func _on_omen() -> void:
	Sound.ui({"white": "owl", "birds": "swans", "tusk": "thaw", "iron": "star", "stone": "ice", "rise": "hum"}.get(realm.omens.now.id, "drum"))
	if tool == Tool.NONE and chosen.is_empty() and menu == null and not _left and not _right:
		look_at_it()
	hud.refresh()


func look_at_it() -> void:
	var o: Dictionary = realm.omens.now
	var out: Vector2 = o.at - Village.FIRE
	eye.lean = {"rise": -0.13, "embers": 0.45, "singer": 0.45}.get(o.id, 0.0)      # over the roofs, or down between them
	if o.id == "rise":
		eye.face(0.0)
		eye.lift = 0.55
	elif o.id in ["white", "iron"]:      # from the houses towards the wood
		eye.face(atan2(out.x, -out.y))
	elif o.id in ["embers", "singer", "tusk"]:
		eye.face(_free_side(o.at))
	eye.go(o.at + (Vector2(12, 0) if o.id == "caravan" else Vector2.ZERO), {"white": 24.0, "tusk": 18.0, "caravan": 44.0, "birds": 78.0, "stone": 40.0, "rise": 46.0}.get(o.id, 30.0))


## The side from which the least stands in front of it, and as near as can be to where we are looking from now.
func _free_side(at: Vector2) -> float:
	var best := eye.turn
	var least := INF
	for i in 12:
		var angle := eye.turn + PI / 6.0 * ((i + 1) / 2) * (1.0 if i % 2 else -1.0)
		var back := Vector2.DOWN.rotated(angle)
		var hides := i * 0.5
		for s in village.sites:
			var m := Village.middle(s) - at
			if absf(m.cross(back)) < Village.size_of(s.type, 0).x * Land.CELL * 0.5 + 1.0:
				hides += clampf(20.0 - m.dot(back), 0.0, 20.0) * float(m.dot(back) > 0.0)
		if hides < least:
			least = hides
			best = angle
	return best


# --- saving ------------------------------------------------------------------

func autosave(mark: String) -> void:
	if village.over == "" and Game.save_game("", realm, mark):
		saved_at = village.time


func save(title: String) -> bool:
	var fine := Game.save_game(title, realm)
	if fine:
		saved_at = village.time
	hud.tell("save.done" if fine else "save.failed", {}, Vector2.INF, fine)
	return fine


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		autosave("exit")


# --- time and tools ----------------------------------------------------------

func toggle_pause() -> void:
	paused = not paused
	Sound.ui("click")
	hud.refresh()


func set_speed(x: float) -> void:
	speed = x
	paused = false
	hud.refresh()


func open_menu() -> void:
	_show_menu(Menu.new(self))


## One of the large pages about the whole people: inventions, assembly, neighbours, realm, stores.
func open_page(what: String, about := "") -> void:
	_show_menu(Pages.new(self, what, about))


func _show_menu(what: Control) -> void:
	if menu:
		menu.queue_free()
		menu = null
	drop_tool()
	menu = what
	hud.add_child(menu)
	eye.free = false


func close_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null
	eye.free = true
	hud.refresh()


func take_building(what: String) -> void:
	drop_tool()
	pick({})
	selected.clear()
	tool = Tool.BUILD
	type = what
	if not Village.is_wall(what):
		_ghost = MeshInstance3D.new()
		_ghost.mesh = Models.building(what)
		_ghost.material_override = world.wood
		_ghost.material_overlay = _tint
		_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ghost)


func move_building(s: Dictionary) -> void:
	take_building(s.type)
	moving = s


## Something is built on to the chosen building: at once if there is only one place for it, else the hand looks for the side.
func add_to(id: String) -> void:
	drop_tool()
	var free: Array = Data.annexes[id].at.filter(func(at: String) -> bool: return village.why_not_add(chosen, id, at) == "")
	if free.size() < 2:
		_build_on(id, free[0] if free else village.spot_for(chosen, id))
		return
	tool = Tool.ADD
	type = id
	_ghost = MeshInstance3D.new()
	_ghost.material_override = world.wood
	_ghost.material_overlay = _tint
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ghost)


func _build_on(id: String, at: String) -> void:
	var why := village.why_not_add(chosen, id, at)
	if village.add(chosen, id, at):
		Sound.ui("build")
		drop_tool()
	else:
		hud.tell(why, {}, Village.middle(chosen), false)
		Sound.ui("no")
	hud.show_site()


## The side of the chosen building that lies nearest to the mouse, of those where something like this can stand at all.
func _side_at(at: Vector2) -> String:
	var way := (at - Village.middle(chosen)).rotated(-chosen.rot * PI / 2)
	var looks := {"left": Vector2.LEFT, "right": Vector2.RIGHT, "back": Vector2.UP}
	var sides: Array = Data.annexes[type].at.duplicate()
	sides.sort_custom(func(a: String, b: String) -> bool: return way.dot(looks[a]) > way.dot(looks[b]))
	return sides[0]


func take_tool(what: Tool) -> void:
	drop_tool()
	pick({})
	selected.clear()
	tool = what


func drop_tool() -> void:
	tool = Tool.NONE
	type = ""
	moving = {}
	_left = false
	_hovered = {}
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	hud.hint("")


func pick(site: Dictionary) -> void:
	chosen = site
	hud.show_site()


# --- the hand ----------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	if menu or film or village.over != "":
		return
	if e is InputEventKey and e.pressed and not e.echo:
		_key(e)
	elif e is InputEventMouseButton:
		_button(e)
	elif e is InputEventMouseMotion:
		if _turning:
			eye.swing(e.relative)
		elif _right and selected.is_empty():
			eye.slide(-e.relative * eye.far * 0.0012)


func _key(e: InputEventKey) -> void:
	var does := Keys.of(e)
	if e.keycode == KEY_ESCAPE:
		if tool != Tool.NONE:
			drop_tool()
		elif not chosen.is_empty():
			pick({})
		elif not selected.is_empty():
			selected.clear()
		else:
			open_menu()
	elif Keys.where(e) >= KEY_0 and Keys.where(e) <= KEY_9:
		_number(Keys.where(e) - KEY_0, e.ctrl_pressed)
	elif Keys.page(e) != "":
		if Hud.has_page(Keys.page(e), realm):
			open_page(Keys.page(e))
	elif tool == Tool.BUILD and "turn" in does:
		rot = (rot + 1) % 4
	elif not does.is_empty():
		match does[-1]:          # turn and retreat may share a key, and retreat is the later one
			"pause": toggle_pause()
			"faster": set_speed(1.0 if speed > 1.0 else 2.0)
			"home": eye.go(Village.FIRE, 58.0)
			"form": reform()
			"hold": hold()
			"retreat": retreat()
			"muster": muster() if not village.under_arms() else dismiss()
			"names":
				Game.settings.names = not Game.settings.names
				Game.apply()
			"save": save(Menu.default_name(realm))
			"load":
				var list := Game.list_saves()
				if not list.is_empty():
					Game.open_save(list[0].file)
	else:
		return
	get_viewport().set_input_as_handled()


func _button(e: InputEventMouseButton) -> void:
	match e.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if e.pressed:
				eye.zoom(maxf(e.factor, 1.0), e.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			if e.pressed:
				eye.zoom(-maxf(e.factor, 1.0), e.position)
		MOUSE_BUTTON_MIDDLE:
			_turning = e.pressed
		MOUSE_BUTTON_LEFT:
			if e.pressed:
				_left = true
				_left_from = e.position
				_left_ground = eye.ground_at(e.position)
				if e.double_click and tool == Tool.NONE and _fighter_at(e.position, false):
					select_all()
					_left = false
			elif _left:
				_left_up(e.position, e.shift_pressed)
		MOUSE_BUTTON_RIGHT:
			if e.pressed:
				if tool != Tool.NONE:
					drop_tool()
				else:
					_right = true
					_right_from = e.position
					_right_ground = eye.ground_at(e.position)
			elif _right:
				_right_up(e.position)


func _left_up(mouse: Vector2, more: bool) -> void:
	var at := eye.ground_at(mouse)
	var place := _place_for(at) if tool == Tool.BUILD else []
	match tool:
		Tool.BUILD:
			if Village.is_wall(type):
				var laid := 0
				for c in _settable(_line_to(at)):
					laid += int(village.build(type, c))
				Sound.ui("build" if laid else "no")
			elif not moving.is_empty():
				if village.move(moving, place[0], place[1]):
					Sound.ui("build")
					drop_tool()
				else:
					Sound.ui("no")
			elif village.build.callv([type] + place):
				Sound.ui("build")
				if not more:
					drop_tool()
			else:
				Sound.ui("no")
		Tool.ADD:
			_build_on(type, _side_at(at))
		Tool.CHOP:
			if village.order_chop(trail(Land.cell(_left_ground), Land.cell(at))) > 0:
				Sound.ui("click")
		Tool.PULL:
			var s := _site_at(mouse)
			var pieces := _pieces_at(at, s)
			if not pieces.is_empty():
				for c in pieces:
					village.pull_fence(c)
				Sound.ui("build")
			elif not s.is_empty() and s.id >= 0:
				village.demolish(s)
				Sound.ui("build")
		Tool.NONE:
			if boxing:
				selected = village.battle.men().filter(func(f: Battle.Fighter) -> bool: return box.has_point(_on_screen(f)))
				if not selected.is_empty():
					pick({})
			else:
				_click(mouse)
	_left = false
	boxing = false


func _click(mouse: Vector2) -> void:
	if village.trial is Song:
		var i := _fire_at(mouse)
		if i >= 0:
			village.trial.play(i)
		return
	if village.trial is Wind:
		village.trial.face_to(eye.ground_at(mouse))
		Sound.ui("order")
		return
	if village.trial and village.trial.kind == "watch":
		var i := _fire_at(mouse)
		if i >= 0:
			Sound.ui("order" if village.trial.call_to(i) else "no")
		return
	var f := _fighter_at(mouse, false)
	if f:
		selected = _band_of(f)
		pick({})
		Sound.ui("click")
		return
	var s := _site_at(mouse)
	if not s.is_empty():
		Sound.ui("click")
	selected.clear()
	pick(s)


func _right_up(mouse: Vector2) -> void:
	_right = false
	if selected.is_empty():
		return
	var at := eye.ground_at(mouse)
	if village.trial:
		village.trial.leave_off(selected)
		if at.distance_to(village.trial.pos) < 5.0 and _right_from.distance_to(mouse) <= 14.0:
			village.trial.creep_up(selected)
			Sound.ui("order")
			return
	var foe := _fighter_at(mouse, true)
	if _right_from.distance_to(mouse) > 14.0:
		var look := (at - _right_ground).normalized().orthogonal()
		in_line = true
		village.battle.order_line(selected, _right_ground, at, look)
	elif foe:
		village.battle.order_attack(selected, foe)
	else:
		_form(at, _outlook(at), false)
	Sound.ui("order")


# --- finding things under the mouse ------------------------------------------

func _on_screen(f: Battle.Fighter) -> Vector2:
	var p := village.land.ground(world.shown(f)) + Vector3(0, 1.0, 0)
	return Vector2.INF if eye.camera.is_position_behind(p) else eye.camera.unproject_position(p)


func _fighter_at(mouse: Vector2, theirs: bool) -> Battle.Fighter:
	var best: Battle.Fighter = null
	var near := clampf(1400.0 / eye.far, 16.0, 60.0)
	for f in village.battle.foes() if theirs else village.battle.men():
		var d := _on_screen(f).distance_to(mouse)
		if d < near:
			near = d
			best = f
	return best


## The fire of the watch under the mouse, -1 if there is none.
func _fire_at(mouse: Vector2) -> int:
	var trial := village.trial
	for i in trial.fires.size():
		var p := village.land.ground(trial.on_ring(trial.turn_of(i))) + Vector3(0, 0.9, 0)
		if not eye.camera.is_position_behind(p) and eye.camera.unproject_position(p).distance_to(mouse) < clampf(2600.0 / eye.far, 30.0, 90.0):
			return i
	return -1


func _site_at(mouse: Vector2) -> Dictionary:
	var from := eye.camera.project_ray_origin(mouse)
	var ray := eye.camera.project_ray_normal(mouse)
	var best := {}
	var near := INF
	var y := village.land.ground(Village.FIRE).y
	if AABB(Vector3(Village.FIRE.x - 2.2, y, Village.FIRE.y - 2.2), Vector3(4.4, 2.0, 4.4)).intersects_ray(from, ray) != null:
		best = FIRE_SITE
		near = from.distance_to(Vector3(Village.FIRE.x, y, Village.FIRE.y))
	for s in village.sites:
		var a := Village.area(s)
		var low := Vector2(a.position) * Land.CELL + Land.CORNER
		var room := AABB(Vector3(low.x, village.land.ground(Village.middle(s)).y - 0.5, low.y), Vector3(a.size.x * Land.CELL, world.height_of(s), a.size.y * Land.CELL)).grow(-0.3)
		var hit: Variant = room.intersects_ray(from, ray)
		if hit != null and from.distance_to(hit) < near:
			near = from.distance_to(hit)
			best = s
	return best


## Where the building would stand: [cell, rot, size if it has one of its own]. Those at the water find their bank and their side
## themselves, towers and gates the wall they belong to, and fields are drawn out as large as one likes.
func _place_for(at: Vector2) -> Array:
	var def: Dictionary = Data.buildings[type]
	if def.has("shore"):
		return village.shore_place(type, at)
	if def.has("joins"):
		var place := village.wall_place(type, at)
		if not place.is_empty():
			return place
	if def.has("spread") and _left and _left_ground.distance_to(at) > Land.CELL:
		var a := Land.cell(_left_ground)
		var d := Land.cell(at) - a
		var size := (d.abs() + Vector2i.ONE).clamp(Vector2i.ONE * int(def.spread[0]), Vector2i.ONE * int(def.spread[1]))
		return [a - Vector2i(size.x - 1 if d.x < 0 else 0, size.y - 1 if d.y < 0 else 0), 0, size]
	return [Land.cell(at - Vector2(Village.size_of(type, rot) - Vector2i.ONE) * Land.CELL * 0.5), rot]


## All cells from a to b, each sharing an edge with the next, so that nobody slips through a fence diagonally.
static func trail(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var list: Array[Vector2i] = [a]
	var d := (b - a).abs()
	var s := (b - a).sign()
	var i := Vector2i.ZERO
	while i != d:
		if (i.x + 0.5) * d.y < (i.y + 0.5) * d.x:
			i.x += 1
		else:
			i.y += 1
		list.append(a + i * s)
	return list


## The cells from where the button went down to here. A wall goes straight on, a road finds its way round whatever stands there.
func _line_to(at: Vector2) -> Array[Vector2i]:
	var a := Land.cell(_left_ground)
	var b := Land.cell(at)
	if not Village.is_road(type):
		return trail(a, b)
	var line: Array[Vector2i] = []
	var steps := maxi(maxi(absi(b.x - a.x), absi(b.y - a.y)), 1)
	for i in steps + 1:
		line.append(Vector2i((Vector2(a) + Vector2(b - a) * i / steps).round()))
	var land := village.land
	if line.any(func(c: Vector2i) -> bool: return land.roads.get(c, 0) != int(Data.buildings[type].road) and village.why_not(type, c, 0) not in ["", "why.goods"]):
		var round_it := land.walkers.get_id_path(land.open_cell(land.walkers, a), land.open_cell(land.walkers, b))
		if not round_it.is_empty():
			return round_it
	return line


## Those of them where a piece can really be set, as far as the goods last.
func _settable(line: Array[Vector2i]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var cost := Village.price(type)
	var most := line.size()
	for good: String in cost:
		most = mini(most, village.stock[good] / int(cost[good]))
	for c in line:
		if cells.size() < most and village.why_not(type, c, 0) == "":
			cells.append(c)
	return cells


## Stakes, iron thorns or pieces of road that the axe would take away here, all along the line while the button is down.
func _pieces_at(at: Vector2, s: Dictionary) -> Array[Vector2i]:
	var c := Land.cell(at)
	var from := Land.cell(_left_ground) if _left else c
	for on: Dictionary in [village.land.fences, village.land.traps, village.land.roads]:
		if on.has(c) and (on != village.land.roads or s.is_empty() or from != c and on.has(from)):
			return trail(from, c).filter(func(t: Vector2i) -> bool: return on.has(t))
	return []


# --- showing what the hand is about to do ------------------------------------

func _show_hand(mouse: Vector2) -> void:
	var land := village.land
	var at := eye.ground_at(mouse)
	marks.begin()
	boxing = _left and tool == Tool.NONE and _left_from.distance_to(mouse) > 8.0
	box = Rect2(_left_from, mouse - _left_from).abs()
	var busy := menu != null or village.over != ""
	match tool:
		Tool.BUILD when Village.is_wall(type):
			var line := _line_to(at) if _left else ([Land.cell(at)] as Array[Vector2i])
			var cells := _settable(line) if _left else line
			var why := village.why_not(type, Land.cell(at), 0) if not _left else ""
			var road := Village.is_road(type)
			for c in line:
				# a wall simply goes on behind a tower, a road where there is one already
				if not (land.roads.get(c, 0) == int(Data.buildings[type].road) if road else Data.buildings.get(village.site_at(c).get("type", ""), {}).has("joins")):
					marks.put(Marks.FIELD, Land.centre(c), 1.0, Look.GREEN if why == "" and c in cells else Look.ALARM)
			var cost := Village.price(type).duplicate()
			for good: String in cost:
				cost[good] *= cells.size()
			hud.hint(tr(why) if why != "" else Game.say("line_hint", {"n": cells.size() * int(Land.CELL), "what": tr("b." + type), "cost": Hud.goods_text(cost) if cost else tr("cost.nothing")}), why == "")
		Tool.BUILD:
			_show_ghost(at)
		Tool.ADD:
			_show_annex(_side_at(at))
		Tool.CHOP:
			var cells := trail(Land.cell(_left_ground), Land.cell(at)) if _left else ([Land.cell(at)] as Array[Vector2i])
			for c in cells:
				marks.put(Marks.FIELD, Land.centre(c), 1.0, Look.TURQUOISE if village.can_chop(c) else Look.ALARM)
			hud.hint(tr("chop_hint" if village.quest == "" else "clear_hint"))
		Tool.PULL:
			var s := _site_at(mouse)
			var pieces := _pieces_at(at, s)
			for c in pieces:
				marks.put(Marks.FIELD, Land.centre(c), 1.0, Look.ALARM)
			if pieces.is_empty() and not s.is_empty() and s.id >= 0:
				_outline(s, Look.ALARM)
			hud.hint(tr("pull_hint"))
	if not chosen.is_empty():
		if chosen.id == -1:
			marks.put(Marks.RING, Village.FIRE, 3.4, Color(Look.HONEY, 0.9))
		else:
			if tool != Tool.ADD:
				_outline(chosen, Look.HONEY)
			if Data.buildings[chosen.type].has("forest"):
				_reach(Village.middle(chosen), Data.buildings[chosen.type].forest)
	for c in village.chop:
		marks.put(Marks.FIELD, Land.centre(c), 0.9, Color(Look.TURQUOISE, 0.7))
	if village.path_known() and not busy:
		var strong := tool != Tool.NONE or village.under_arms() or hud.advice_key == "fence_gap"
		var way := village.battle.forecast()
		for i in range(1, way.size() - 1):
			var ahead := (way[i + 1] - way[i - 1]).normalized()
			var wave := 0.5 + 0.5 * sin(i * 0.55 - Time.get_ticks_msec() * 0.005)
			marks.put(Marks.ARROW, way[i], 0.95, Color(1.0, 0.27, 0.16, (0.55 + 0.45 * wave) if strong else (0.18 + 0.30 * wave)), ahead)
	if busy:
		marks.finish()
		return
	if village.trial and village.trial.state == "":
		_mark_trial(mouse)
	for f in selected:
		marks.put(Marks.RING, world.shown(f), 0.85, Look.TURQUOISE)
		if f.order in [Battle.Order.MOVE, Battle.Order.RETREAT]:
			marks.put(Marks.DOT, f.goal, 0.5, Color(Look.TURQUOISE, 0.6))
	if _right and not selected.is_empty() and _right_from.distance_to(mouse) > 14.0:
		var look := (at - _right_ground).normalized().orthogonal()
		for p in Battle.line(_right_ground, at, selected.size()):
			marks.put(Marks.ARROW, p, 0.8, Look.TURQUOISE, look)
	var foe := _fighter_at(mouse, true) if not selected.is_empty() else null
	if foe:
		marks.put(Marks.RING, world.shown(foe), 1.5, Look.ALARM)
	marks.finish()


## Which fires are going out and who is on the way; or from where a net can be thrown and where new ones lie.
func _mark_trial(mouse: Vector2) -> void:
	var trial := village.trial
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.007)
	if trial is Trek or trial.kind == "torch":
		return
	if trial is Song:
		if trial.listening() and _fire_at(mouse) >= 0:
			marks.put(Marks.RING, trial.on_ring(trial.turn_of(_fire_at(mouse))), 1.4, Look.HONEY)
		return
	if trial is Wind:       # where it looks, where it is being turned to, and where the next click would turn it
		var at: Vector2 = trial.ground()
		var arrow := func(turn: float, away: float, size: float, color: Color) -> void:
			marks.put(Marks.ARROW, at + Vector2.from_angle(turn) * away, size, color, Vector2.from_angle(turn))
		arrow.call(trial.turn, 11.5, 1.7, Look.TURQUOISE if trial.sings() else Look.HONEY)
		if absf(angle_difference(trial.turn, trial.goal)) > 0.06:
			arrow.call(trial.goal, 11.5, 1.1, Color(Look.HONEY, 0.45 + 0.35 * beat))
		if eye.ground_at(mouse).distance_to(at) > 2.0:
			arrow.call((eye.ground_at(mouse) - at).angle(), 14.5, 1.0, Color(Look.CREAM, 0.6))
		return
	if trial.kind == "watch":
		var over := _fire_at(mouse)
		for i in trial.fires.size():
			var called: bool = i in trial.calls or trial.keepers.any(func(k: Dictionary) -> bool: return k.goes == i)
			var at := trial.on_ring(trial.turn_of(i))
			if called:
				marks.put(Marks.RING, at, 1.5, Look.TURQUOISE)
			elif trial.fires[i] < float(trial.rules.flickers) * 1.6:
				marks.put(Marks.RING, at, 1.4 + 0.5 * beat, Color(Look.ALARM, 0.55 + 0.45 * beat))
			elif i == over:
				marks.put(Marks.RING, at, 1.4, Look.HONEY)
		return
	for i in 40:
		var way := Vector2.from_angle(TAU * i / 40.0)
		var fine := absf(trial.face.angle_to(way)) > 1.15
		marks.put(Marks.DOT, trial.pos + way * float(trial.rules.throws), 0.5, Color(Look.GREEN if fine else Look.ALARM, 0.75))
	for b in trial.ready.size():
		if not trial.ready[b] and not trial.nets.has(b):
			marks.put(Marks.RING, trial.sled(), 3.0 + beat, Look.HONEY)
			break


func _show_ghost(at: Vector2) -> void:
	var place := _place_for(at)
	var why: String = village.why_not.callv([type] + place)
	if why == "why.goods" and not moving.is_empty():
		why = ""
	if not Land.inside(place[0]):
		why = "why.shore"
		place = [Land.cell(at), 0]
	var s := {"type": type, "cell": place[0], "rot": place[1]}
	if place.size() > 2:
		s.size = place[2]
	var m := Village.middle(s)
	_ghost.mesh = Models.building(type, 0, false, Models.look_of(s))
	_tint.albedo_color = Color(0.45, 1.0, 0.45, 0.30) if why == "" else Color(1.0, 0.25, 0.15, 0.45)
	_ghost.position = Vector3(m.x, World.DECK if Data.buildings[type].get("shore", false) else village.land.ground(m).y, m.y)
	_ghost.rotation.y = -s.rot * PI / 2
	_outline(s, Look.GREEN if why == "" else Look.ALARM)
	var text := tr(why) if why != "" else tr("turn_hint")
	if Data.buildings[type].has("forest"):
		_reach(m, Data.buildings[type].forest)
		text = Game.say("trees_near", {"n": village.land.trees_near(Land.cell(m), Data.buildings[type].forest).size()}) + "\n" + text
	if Data.buildings[type].has("spread"):
		text = hud.plot_text(s) + "\n" + (text if why != "" else tr("spread_hint"))
	hud.hint(text, why == "")


func _show_annex(at: String) -> void:
	var why := village.why_not_add(chosen, type, at)
	var add: Array = chosen.get("add", []) + [{"id": type, "at": at}]
	var m := Village.middle(chosen)
	_ghost.mesh = Models.annex(chosen.type, Models.variant(chosen.type, chosen.id), Models.look(add), type, at)
	_ghost.position = village.land.ground(m)
	_ghost.rotation.y = -chosen.rot * PI / 2
	_tint.albedo_color = Color(0.45, 1.0, 0.45, 0.30) if why == "" else Color(1.0, 0.25, 0.15, 0.45)
	_outline({"type": chosen.type, "cell": chosen.cell, "rot": chosen.rot, "add": add}, Look.GREEN if why == "" else Look.ALARM)
	hud.hint(tr(why) if why != "" else tr("add_hint"), why == "")


func _outline(s: Dictionary, color: Color) -> void:
	var a := Village.area(s)
	for y in range(a.position.y, a.end.y):
		for x in range(a.position.x, a.end.x):
			if x == a.position.x or y == a.position.y or x == a.end.x - 1 or y == a.end.y - 1:
				marks.put(Marks.FIELD, Land.centre(Vector2i(x, y)), 1.0, Color(color, 0.8))


func _reach(m: Vector2, radius: float) -> void:
	for i in 72:
		var d := Vector2.from_angle(i * TAU / 72.0)
		marks.put(Marks.DOT, m + d * radius, 0.9, Look.HONEY)


# --- warbands ----------------------------------------------------------------

func muster(plan := {}) -> void:
	if village.levy().values().any(func(n: int) -> bool: return n > 0):
		village.muster(plan)
		_new_groups()
		Sound.ui("horn")
	else:
		hud.tell("war.no_arms", {}, Vector2.INF, false)
		Sound.ui("no")
	hud.refresh()


func dismiss() -> void:
	village.dismiss()
	selected.clear()
	hud.refresh()


func _new_groups() -> void:
	selected.assign(village.battle.men())
	groups = {}
	if village.trial:
		selected.clear()
		for b in village.trial.ready.size():
			groups[b + 1] = _store(village.battle.fighters.filter(func(f: Battle.Fighter) -> bool: return village.trial.band_of(f) == b))
		return
	# foot, bows, horses and rams each march on their own
	for kinds: Array in [["spear", "shield", "axeman"], ["guard", "mailed"], ["bow"], ["horseman", "lancer"], ["horsebow"], ["ram"]]:
		var men: Array[Battle.Fighter] = selected.filter(func(f: Battle.Fighter) -> bool: return f.kind in kinds)
		if not men.is_empty():
			groups[groups.size() + 1] = _store(men)


func _store(men: Array[Battle.Fighter]) -> Dictionary:
	return {"ids": men.map(func(f: Battle.Fighter) -> int: return f.id), "size": men.size()}


func men_of(n: int) -> Array[Battle.Fighter]:
	return village.battle.men().filter(func(f: Battle.Fighter) -> bool: return f.id in groups[n].ids)


## Everyone who marches together: own groups, those in none, the watch on the towers and the foes.
func bands() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var battle := village.battle
	var loose := battle.men()
	for n: int in groups:
		var men := men_of(n)
		loose = loose.filter(func(f: Battle.Fighter) -> bool: return f not in men)
		if not men.is_empty():      # they come kind after kind, so the one in the middle is like most of them
			list.append(_band(men[men.size() / 2].kind, n, men, groups[n].size, battle.courage(false)))
	if not loose.is_empty():
		list.append(_band(loose[0].kind, 0, loose, loose.size(), battle.courage(false)))
	var watch := battle.alive("archer")
	if not watch.is_empty():
		list.append(_band("archer", 0, watch, watch.size(), 1.0))
	for kind: String in Data.units.keys().filter(func(k: String) -> bool: return Data.units[k] is Dictionary and Data.units[k].has("foe")):
		var foes := battle.alive(kind)
		if not foes.is_empty():
			list.append(_band(kind, 0, foes, battle.came.get(kind, foes.size()), battle.courage(true)))
	return list


func _band(kind: String, n: int, men: Array[Battle.Fighter], size: int, courage: float) -> Dictionary:
	var tired: float = men.reduce(func(sum: float, f: Battle.Fighter) -> float: return sum + f.tired, 0.0) / men.size()
	return {"kind": kind, "n": n, "men": men, "strength": men.size() / float(maxi(size, 1)), "courage": courage, "tired": tired}


func _band_of(f: Battle.Fighter) -> Array[Battle.Fighter]:
	for b in bands():
		if f in b.men:
			return b.men.duplicate()
	return [f]


func select_all() -> void:
	selected.assign(village.battle.men())
	pick({})


func _number(n: int, store: bool) -> void:
	if store:
		if not selected.is_empty():
			for other: int in groups.keys():      # nobody belongs to two warbands
				groups[other].ids = groups[other].ids.filter(func(id: int) -> bool: return not selected.any(func(f: Battle.Fighter) -> bool: return f.id == id))
				groups[other].size = groups[other].ids.size()
				if groups[other].ids.is_empty():
					groups.erase(other)
			groups[n] = _store(selected)
	elif groups.has(n):
		selected = men_of(n)
		var now := Time.get_ticks_msec()
		if _last_number[0] == n and now - _last_number[1] < 450 and not selected.is_empty():
			eye.go(_centre(selected), 45.0)
		_last_number = [n, now]


func _centre(men: Array[Battle.Fighter]) -> Vector2:
	var sum := Vector2.ZERO
	for f in men:
		sum += f.pos
	return sum / maxi(men.size(), 1)


## Which way to face there: towards the nearest rider, else towards their trail, else onwards.
func _outlook(at: Vector2) -> Vector2:
	var near := INF
	var look := (at - _centre(selected)).normalized()
	for f in village.battle.foes():
		if f.pos.distance_to(at) < minf(near, 90.0):
			near = f.pos.distance_to(at)
			look = (f.pos - at).normalized()
	if near == INF and village.path_known():
		var way := village.battle.forecast()
		for i in range(4, way.size()):
			if way[i].distance_to(at) < minf(near, 12.0):
				near = way[i].distance_to(at)
				look = (way[i - 4] - way[i]).normalized()
	return look if look != Vector2.ZERO else Vector2.UP


func _form(at: Vector2, look: Vector2, brace: bool) -> void:
	if in_line:
		var half := Vector2(-look.y, look.x) * clampf(selected.size() * 0.5, 0.5, 14.0) * 0.6
		village.battle.order_line(selected, at - half, at + half, look, brace)
	else:
		village.battle.order_move(selected, Battle.cluster(at, selected.size()), look, brace)


func reform() -> void:
	if selected.is_empty():
		return
	in_line = not in_line
	var at := _centre(selected)
	var look := selected[0].look if selected[0].look != Vector2.ZERO else _outlook(at)
	_form(at, look, selected[0].order == Battle.Order.HOLD or selected[0].brace)
	Sound.ui("order")


func hold() -> void:
	if not selected.is_empty():
		village.battle.order_hold(selected)
		Sound.ui("order")


func retreat() -> void:
	if not selected.is_empty():
		village.battle.order_retreat(selected)
		Sound.ui("order")


# --- news --------------------------------------------------------------------

func _on_said(key: String, args: Dictionary, at: Vector2) -> void:
	var words := "news." + key
	if village.camp and key in ["raid_won", "raid_left"]:      # out in the field there is no town to hold
		words = ("field.storm." if village.raid.get("way", "") == "fort" else "field.") + ("won.d" if key == "raid_won" else "lost.d")
	hud.tell(words, args, at, key.get_slice(".", 0) in ["newcomers", "trader_comes", "trader_docks", "trader_leaves", "raid_won", "rallied", "learned", "feast", "dance", "law_passed", "offered", "patron",
		"gift_sent", "wedding", "bargain_won", "paid", "town_founded", "found", "reached", "great_stage", "settlers_leave", "explorers_leave", "treaty", "joined", "appointed", "steward_sent", "request", "granted",
		"journey_leaves", "journey_home", "voyage_leaves", "voyage_there", "voyage_home", "rapids_paid", "rapids_won", "crowned", "believed", "election_won", "tolerated", "volga", "guards_home"]
		or key in ["fate.settle", "fate.grow", "fate.tribute", "flight.soft"])
	match key:
		"alarm.ice", "alarm.land", "alarm.ship", "alarm.siege", "camp", "riders":
			set_speed(0.5 if village.cozy and key == "riders" else 1.0)
			drop_tool()
			if not village.battle.men().is_empty() and (groups.is_empty() or men_of(groups.keys()[0]).is_empty()):
				_new_groups()
			Sound.ui("tocsin" if _bell() else "horn")
			hud.card("news." + key, "", args)
		_ when key == "found." + village.quest:
			drop_tool()
			selected.clear()
			var trial := "trial.%s.won" % village.trial.kind if village.trial else "visit.done"
			if Film.gift(self).is_empty():
				Sound.ui("gusli")
				hud.card(trial, trial + ".d")
			else:
				show_film(Film.gift(self))
		_ when key.begins_with("missed"):
			Sound.ui("drum")
			hud.card("trial.%s.lost" % village.trial.kind, "news." + key)
		"raid_won", "raid_left" when village.camp:
			set_speed(1.0)
			selected.clear()
			Sound.ui("gusli" if key == "raid_won" else "drum")
			open_page("field")
		"raid_won", "raid_left":
			set_speed(1.0)
			selected.clear()
			Sound.ui("gusli" if key == "raid_won" else "drum")
			hud.card("news." + key, "", args)
		"newcomers", "trader_docks", "trader_docks.ice", "rallied", "learned", "law_passed", "wedding", "town_founded", "feast.0", "feast.1", "feast.2", "feast.3", "treaty", "joined", "journey_home", "voyage_home", "rapids_won", "election_won", "tolerated", "volga.war", "volga.trade", "volga.pact", "guards_home", "flight.soft": Sound.ui("gusli")
		"scouts.ice", "scouts.land", "scouts.ship", "scouts.siege", "hearth_out", "town_lost", "elsewhere", "demand", "want_food", "want_warmth", "family_lost_food", "family_lost_warmth", "field_lost", "court_grumbles", "tribe_free", "rapids", "rapids_lost", "election_lost", "quarrel", "no_pay", "forbidden", "flight.hard": Sound.ui("drum")
		"request", "journey_leaves", "voyage_leaves": Sound.ui("horn")
		"crowned": Sound.ui("bells" if _bell() else "gusli")
		_ when key.begins_with("believed."): Sound.ui("gusli")
		_ when key.begins_with("rise."): Sound.ui("drum")
		"frozen": Sound.ui("ice")
	hud.refresh()


## Where a bell hangs it calls, in joy and in need.
func _bell() -> bool:
	return ["church", "kirk", "cathedral", "minster"].any(village.has)


## The first spring is celebrated, later ones only get their page in the chronicle.
func _on_year(record: Dictionary) -> void:
	_autosave = 0
	if record.year == 1:
		_show_ending(true)
	else:
		open_page("year")


func _on_ended() -> void:
	_show_ending(false)


func _show_ending(won: bool) -> void:
	drop_tool()
	pick({})
	selected.clear()
	hud.hide()
	paused = true
	add_child(Ending.new(self, won))
