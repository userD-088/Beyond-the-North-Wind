class_name Names extends Control
## What the buildings are called, written over their roofs. The nearest ones come first and none covers another.
## Plain houses are named only if their people gave them a name or the mouse is on them.

const FAR := 165.0         # metres from the eye: from there on nobody could read them
const MOST := 70

var play: Play
var _written := {}         # words -> how they are set in type, that takes longer than drawing them
var _seen := []            # what the picture looked like last time; nothing is drawn while it stays the same
var _over := {}            # the building under the mouse
var _wait := 0.0


func _init(of: Play) -> void:
	play = of
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(dt: float) -> void:
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.12
		var free: bool = play.menu == null and play.tool == Play.Tool.NONE and get_viewport().gui_get_hovered_control() == null
		_over = play._site_at(get_viewport().get_mouse_position()) if free else {}
	visible = play.menu == null and not play.village.battle.raiding()
	var now := [play.eye.camera.global_transform, play.village.sites.size(), _over.get("id", -9), play.chosen.get("id", -9), play.chosen.get("name", ""), Game.settings.names, Game.settings.language, size]
	if now != _seen:
		_seen = now
		queue_redraw()


func _draw() -> void:
	var eye := play.eye.camera
	var from := eye.global_position
	var list := []
	for s in play.village.sites:
		var near: bool = s.id == _over.get("id", -9) or s.id == play.chosen.get("id", -9)
		if not near and (not Game.settings.names or Data.buildings[s.type].has("homes") and not s.has("name")):
			continue
		var m := Village.middle(s)
		var away := Vector2(from.x, from.z).distance_to(m)
		if away > FAR and not near:
			continue
		var at := play.village.land.ground(m) + Vector3(0, minf(play.world.height_of(s), 14.0) + 0.9, 0)
		if not eye.is_position_behind(at):
			list.append([0.0 if near else from.distance_to(at), at, s])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var taken: Array[Rect2] = []
	for entry: Array in list.slice(0, MOST):
		var line := _line(play.hud.called(entry[2]))
		var p := eye.unproject_position(entry[1]) - Vector2(line.get_size().x * 0.5, line.get_size().y)
		var room := Rect2(p, line.get_size()).grow_individual(7, 1, 7, 1)
		if not get_rect().intersects(room) or taken.any(func(r: Rect2) -> bool: return r.intersects(room)):
			continue
		taken.append(room)
		var clear := 1.0 if entry[0] == 0.0 else clampf((FAR - entry[0]) / 50.0, 0.0, 0.92)
		line.draw_outline(get_canvas_item(), p, 7, Color(0.05, 0.04, 0.07, 0.62 * clear))
		line.draw(get_canvas_item(), p, Color(Look.HONEY.lightened(0.35) if entry[0] == 0.0 else Look.CREAM, clear))


func _line(words: String) -> TextLine:
	if not _written.has(words):
		_written[words] = TextLine.new()
		_written[words].add_string(words, Look.BOLD, 17)
	return _written[words]
