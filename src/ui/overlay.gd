class_name Overlay extends Control
## Drawn over the picture: the selection box and the banners of the warbands with strength, courage and exhaustion.

var play: Play


func _init(of: Play) -> void:
	play = of
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if play.box.size.length() > 8.0 and play.boxing:
		draw_rect(play.box, Color(Look.TURQUOISE, 0.14))
		draw_rect(play.box, Look.TURQUOISE, false, 1.5)
	if not visible or play.village.battle.fighters.is_empty():
		return
	for b in play.bands():
		if b.men.is_empty() or Data.units[b.kind].has("foe") and not play.village.done.has("seen"):
			continue
		var middle := Vector2.ZERO
		for f: Battle.Fighter in b.men:
			middle += play.world.shown(f)
		middle /= b.men.size()
		var up := (Models.TOWER_TOP + 4.0) if b.kind == "archer" else 4.2
		var at := play.village.land.ground(middle) + Vector3(0, up, 0)
		if play.eye.camera.is_position_behind(at):
			continue
		_banner(play.eye.camera.unproject_position(at), b)


func _banner(p: Vector2, b: Dictionary) -> void:
	const W := 46.0
	const H := 50.0
	var foe: bool = Data.units[b.kind].has("foe")
	var chosen: bool = not foe and b.men.any(func(f: Battle.Fighter) -> bool: return f in play.selected)
	var cloth: Color = Look.OXBLOOD if foe else Color(0.13, 0.42, 0.42)
	p -= Vector2(W * 0.5, H + 14.0)
	draw_line(p + Vector2(W * 0.5, -5), p + Vector2(W * 0.5, H + 20), Color(0.32, 0.20, 0.11), 3.0)
	draw_line(p + Vector2(-4, 0), p + Vector2(W + 4, 0), Look.HONEY, 3.0)
	var shape := PackedVector2Array([p, p + Vector2(W, 0), p + Vector2(W, H), p + Vector2(W * 0.5, H - 9), p + Vector2(0, H)])
	draw_colored_polygon(shape, cloth.lightened(0.12) if chosen else cloth)
	if chosen:
		shape.append(p)
		draw_polyline(shape, Look.CREAM, 1.5, true)
	draw_string(Look.BOLD, p + Vector2(0, 20), str(b.men.size()), HORIZONTAL_ALIGNMENT_CENTER, W, 20, Look.CREAM)
	var y := 26.0
	for bar: Array in [[b.strength, Look.CREAM], [b.courage, Color(1.0, 0.78, 0.35)], [1.0 - b.tired, Color(0.62, 0.86, 0.95)]]:
		draw_rect(Rect2(p + Vector2(5, y), Vector2(W - 10, 3.5)), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(p + Vector2(5, y), Vector2((W - 10) * clampf(bar[0], 0.0, 1.0), 3.5)), bar[1])
		y += 5.0
