class_name Look extends RefCounted
## Colours, fonts and small building blocks of the surface: night-blue boards in carved frames for everything over the village,
## embroidered linen with dark writing for the large pages. The pictures in assets/ui come from tools/surface.py.

const NIGHT := Color(0.063, 0.075, 0.125, 0.90)
const SLATE := Color(0.145, 0.160, 0.235, 0.95)
const HONEY := Color(0.90, 0.68, 0.38)
const CREAM := Color(0.965, 0.915, 0.815)
const DIM := Color(0.965, 0.915, 0.815, 0.62)
const OXBLOOD := Color(0.66, 0.20, 0.15)
const TURQUOISE := Color(0.33, 0.77, 0.73)
const GREEN := Color(0.62, 0.80, 0.42)
const ALARM := Color(1.0, 0.50, 0.36)
# the same on linen
const INK := Color(0.17, 0.11, 0.08)
const FADED := Color(0.38, 0.29, 0.21)
const RUST := Color(0.53, 0.12, 0.08)
const SEA := Color(0.05, 0.35, 0.36)
const LEAF := Color(0.19, 0.38, 0.11)
const BLOOD := Color(0.70, 0.13, 0.06)
const PLAIN := Color(0, 0, 0, 0)      # whatever the theme says

const TITLE := preload("res://assets/fonts/nordwind-titel.woff2")
static var TEXT := _airy(preload("res://assets/fonts/alegreya-sans-500.woff2"))
static var BOLD := _airy(preload("res://assets/fonts/alegreya-sans-800.woff2"))
static var _theme: Theme
static var _paper: Theme
static var _skins := {}


## The spaces of this font nearly vanish at small sizes.
static func _airy(font: FontFile) -> FontVariation:
	var v := FontVariation.new()
	v.base_font = font
	v.spacing_space = 2
	return v


static func flat(bg: Color, border := Color.TRANSPARENT, width := 0, radius := 8, pad := Vector2(14, 8)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	s.anti_aliasing = true
	return s


## Something carved, planed or sewn. The pictures are twice as large as they are shown; edge is what is not stretched, out how far
## the shadow or a verge lies outside, pad the room to the inside. [left, top, right, bottom]
static func skin(name: String, edge: Array, out: Array, pad: Array, across := StyleBoxTexture.AXIS_STRETCH_MODE_TILE, along := StyleBoxTexture.AXIS_STRETCH_MODE_TILE) -> StyleBoxTexture:
	if not _skins.has(name):
		var picture := (load("res://assets/ui/%s.webp" % name) as Texture2D).get_image()
		_skins[name] = ImageTexture.create_from_image(picture)
		_skins[name].set_size_override(picture.get_size() / 2)
	var s := StyleBoxTexture.new()
	s.texture = _skins[name]
	s.axis_stretch_horizontal = across
	s.axis_stretch_vertical = along
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		s.set_texture_margin(side, edge[side])
		s.set_expand_margin(side, out[side])
		s.set_content_margin(side, pad[side])
	return s


static func board(pad := Vector2(24, 21)) -> StyleBoxTexture:
	return skin("board", [36, 36, 36, 36], [12, 12, 12, 12], [pad.x, pad.y, pad.x, pad.y])


## kind: button, button_hover, button_down or button_off.
static func plank(kind: String, pad := Vector2(15, 8)) -> StyleBoxTexture:
	return skin(kind, [11, 11, 11, 11], [3, 3, 3, 3], [pad.x, pad.y, pad.x, pad.y], StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH, StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH)


## kind: patch or patch_bright, a piece of linen sewn on.
static func patch(kind := "patch", pad := Vector2(16, 12)) -> StyleBoxTexture:
	return skin(kind, [10, 10, 10, 10], [4, 4, 4, 4], [pad.x, pad.y, pad.x, pad.y])


## The large cloth itself; whole beasts are sewn on it, however wide it is.
static func sheet(pad := Vector2(56, 52)) -> StyleBoxTexture:
	return skin("sheet", [48, 48, 48, 48], [10, 10, 10, 10], [pad.x, pad.y, pad.x, pad.y], StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT, StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT)


## Turns a button into a niche with a picture in it.
static func niche(b: Button, pad := 5.0) -> void:
	for state: Array in [["normal", "slot"], ["hover", "slot_hover"], ["pressed", "slot_down"], ["hover_pressed", "slot_down"], ["disabled", "slot_off"]]:
		b.add_theme_stylebox_override(state[0], skin(state[1], [9, 9, 9, 9], [0, 0, 0, 0], [pad, pad, pad, pad], StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH, StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH))


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = TEXT
	t.default_font_size = 20
	t.set_color("font_color", "Label", CREAM)
	t.set_type_variation("Title", "Label")
	t.set_font("font", "Title", TITLE)
	t.set_color("font_color", "Title", HONEY)
	t.set_stylebox("panel", "PanelContainer", board())
	for state: Array in [["normal", "button"], ["hover", "button_hover"], ["pressed", "button_down"], ["hover_pressed", "button_down"], ["disabled", "button_off"]]:
		t.set_stylebox(state[0], "Button", plank(state[1]))
	t.set_stylebox("focus", "Button", flat(Color.TRANSPARENT, TURQUOISE, 2))
	t.set_color("font_color", "Button", CREAM)
	for state: String in ["hover", "pressed", "hover_pressed"]:
		t.set_color("font_%s_color" % state, "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", CREAM)
	t.set_color("font_disabled_color", "Button", Color(CREAM, 0.42))
	t.set_stylebox("normal", "LineEdit", flat(Color(0, 0, 0, 0.45), Color(HONEY, 0.45), 1))
	t.set_stylebox("focus", "LineEdit", flat(Color(0, 0, 0, 0.45), TURQUOISE, 2))
	t.set_color("font_color", "LineEdit", CREAM)
	t.set_stylebox("panel", "TooltipPanel", flat(Color(0.05, 0.055, 0.085, 0.97), Color(HONEY, 0.75), 1, 6, Vector2(15, 11)))
	t.set_color("font_color", "TooltipLabel", CREAM)
	t.set_font_size("font_size", "TooltipLabel", 18)
	for bar: String in ["HSlider", "VScrollBar"]:
		var thick := Vector2(4, 5) if bar == "HSlider" else Vector2(5, 4)
		t.set_stylebox("slider" if bar == "HSlider" else "scroll", bar, flat(Color(0, 0, 0, 0.40), Color(HONEY, 0.3), 1, 5, thick))
		for part: String in ["grabber_area", "grabber"]:
			t.set_stylebox(part, bar, flat(Color(HONEY, 0.75), Color.TRANSPARENT, 0, 5, thick))
			t.set_stylebox(part + "_highlight", bar, flat(HONEY, Color.TRANSPARENT, 0, 5, thick))
	t.set_stylebox("grabber_pressed", "VScrollBar", flat(HONEY, Color.TRANSPARENT, 0, 5, Vector2(5, 4)))
	t.set_stylebox("separator", "HSeparator", flat(Color(HONEY, 0.35), Color.TRANSPARENT, 0, 0, Vector2(0, 1)))
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_constant("separation", "VBoxContainer", 8)
	_theme = t
	return t


## The large pages: dark writing on linen, everything else as over the village.
static func paper() -> Theme:
	if _paper:
		return _paper
	_paper = theme().duplicate()
	_paper.set_color("font_color", "Label", INK)
	_paper.set_color("font_color", "Title", RUST)
	_paper.set_stylebox("panel", "PanelContainer", sheet())
	_paper.set_stylebox("separator", "HSeparator", flat(Color(RUST, 0.45), Color.TRANSPARENT, 0, 0, Vector2(0, 1)))
	return _paper


static func title(text: String, size := 28, color := PLAIN) -> Label:
	var l := label(text, size, color)
	l.theme_type_variation = &"Title"
	return l


static func label(text := "", size := 20, color := PLAIN, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if color != PLAIN:
		l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", BOLD)
	return l


## A paragraph that wraps at a width.
static func note(text := "", width := 300.0, size := 19, color := PLAIN) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


static func button(text: String, action: Callable, tip := "") -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.pressed.connect(action)
	b.focus_mode = Control.FOCUS_NONE
	return b


static func icon(name: String, size := 30.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://assets/icons/%s.png" % name)
	r.custom_minimum_size = Vector2(size, size)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func row(children: Array, gap := 8) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	for c: Control in children:
		b.add_child(c)
	return b


static func column(children: Array, gap := 8) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	for c: Control in children:
		b.add_child(c)
	return b


static func panel(inside: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_child(inside)
	return p
