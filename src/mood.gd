extends Node3D
## The mood test: a finished hillfort between a summer evening and a winter night.

const SUMMER := 10.25
const WINTER := 17.9

var minute := SUMMER
var goal := SUMMER

var _village := Showcase.village()
var _world: World
var _eye: Eye
var _slider := HSlider.new()
var _turning := false


func _ready() -> void:
	if Game.cover == null:
		build()


func build() -> void:
	var scenery := Scenery.new(_village.land)
	await scenery.lay()
	_world = World.new(_village, scenery)
	add_child(_world)
	_eye = Eye.new(_village.land)
	add_child(_eye)
	_eye.go(Vector2(-2, 14), 84.0)
	_eye.turn = 0.45
	_eye.place()
	var layer := CanvasLayer.new()
	add_child(layer)
	_slider.max_value = 20.0
	_slider.step = 0.01
	_slider.custom_minimum_size = Vector2(420, 26)
	_slider.focus_mode = Control.FOCUS_NONE
	_slider.value_changed.connect(func(v: float) -> void:
		minute = v
		goal = v)
	var buttons := Look.row([Look.button("mood.summer", func() -> void: goal = SUMMER), Look.button("mood.winter", func() -> void: goal = WINTER), Look.button("menu.back", Game.open_title)], 10)
	var year := Look.row([Look.label("mood.year", 18, Look.DIM), _slider], 12)
	for r: HBoxContainer in [buttons, year]:
		r.alignment = BoxContainer.ALIGNMENT_CENTER
	var panel := Look.panel(Look.column([buttons, year, Look.label("mood.hint", 17, Look.DIM)], 10))
	(panel.get_child(0).get_child(2) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.theme = Look.theme()
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 20)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _process(dt: float) -> void:
	# half a year in about five seconds, so one can watch the snow come
	minute = move_toward(minute, goal, dt * maxf(absf(goal - minute) * 0.9, 0.25))
	_slider.set_value_no_signal(minute)
	_world.show_at = minute
	_world.show_frame(dt, dt)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_MIDDLE or e.button_index == MOUSE_BUTTON_RIGHT:
			_turning = e.pressed
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_eye.zoom(1.0, e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_eye.zoom(-1.0, e.position)
	elif e is InputEventMouseMotion and _turning:
		_eye.swing(e.relative)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		Game.open_title()
