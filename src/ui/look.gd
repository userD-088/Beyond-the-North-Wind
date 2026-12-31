class_name Look extends RefCounted
## Colours, fonts and small building blocks of the surface.

const NIGHT := Color(0.063, 0.075, 0.125, 0.90)
const SLATE := Color(0.145, 0.160, 0.235, 0.95)
const HONEY := Color(0.90, 0.68, 0.38)
const CREAM := Color(0.965, 0.915, 0.815)
const DIM := Color(0.965, 0.915, 0.815, 0.62)
const OXBLOOD := Color(0.66, 0.20, 0.15)
const TURQUOISE := Color(0.33, 0.77, 0.73)
const GREEN := Color(0.62, 0.80, 0.42)
const ALARM := Color(1.0, 0.50, 0.36)

const TITLE := preload("res://assets/fonts/nordwind-titel.woff2")
static var TEXT := _airy(preload("res://assets/fonts/alegreya-sans-500.woff2"))
static var BOLD := _airy(preload("res://assets/fonts/alegreya-sans-800.woff2"))
static var _theme: Theme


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


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = TEXT
	t.default_font_size = 20
	t.set_color("font_color", "Label", CREAM)
	t.set_color("default_color", "RichTextLabel", CREAM)
	t.set_font("bold_font", "RichTextLabel", BOLD)
	var panel := flat(NIGHT, Color(HONEY, 0.42), 1, 12, Vector2(18, 14))
	panel.shadow_color = Color(0, 0, 0, 0.35)
	panel.shadow_size = 10
	t.set_stylebox("panel", "PanelContainer", panel)
	for kind: String in ["Button", "OptionButton", "CheckButton", "MenuButton"]:
		t.set_stylebox("normal", kind, flat(SLATE, Color(HONEY, 0.25), 1))
		t.set_stylebox("hover", kind, flat(SLATE.lightened(0.10), HONEY, 1))
		t.set_stylebox("pressed", kind, flat(Color(OXBLOOD, 0.95), HONEY, 1))
		t.set_stylebox("hover_pressed", kind, flat(OXBLOOD.lightened(0.08), HONEY, 1))
		t.set_stylebox("disabled", kind, flat(Color(SLATE, 0.45), Color(HONEY, 0.10), 1))
		t.set_stylebox("focus", kind, flat(Color.TRANSPARENT, TURQUOISE, 2))
		t.set_color("font_color", kind, CREAM)
		t.set_color("font_hover_color", kind, Color.WHITE)
		t.set_color("font_pressed_color", kind, Color.WHITE)
		t.set_color("font_hover_pressed_color", kind, Color.WHITE)
		t.set_color("font_focus_color", kind, CREAM)
		t.set_color("font_disabled_color", kind, Color(CREAM, 0.38))
	t.set_stylebox("normal", "LineEdit", flat(Color(0, 0, 0, 0.35), Color(HONEY, 0.35), 1))
	t.set_stylebox("focus", "LineEdit", flat(Color(0, 0, 0, 0.35), TURQUOISE, 2))
	t.set_color("font_color", "LineEdit", CREAM)
	t.set_stylebox("panel", "TooltipPanel", flat(Color(0.05, 0.06, 0.10, 0.97), Color(HONEY, 0.6), 1, 8, Vector2(14, 10)))
	t.set_color("font_color", "TooltipLabel", CREAM)
	t.set_font_size("font_size", "TooltipLabel", 18)
	t.set_stylebox("panel", "PopupMenu", flat(NIGHT, HONEY, 1))
	t.set_color("font_color", "PopupMenu", CREAM)
	t.set_stylebox("slider", "HSlider", flat(Color(0, 0, 0, 0.45), Color(HONEY, 0.3), 1, 5, Vector2(4, 5)))
	t.set_stylebox("grabber_area", "HSlider", flat(Color(HONEY, 0.75), Color.TRANSPARENT, 0, 5, Vector2(4, 5)))
	t.set_stylebox("grabber_area_highlight", "HSlider", flat(HONEY, Color.TRANSPARENT, 0, 5, Vector2(4, 5)))
	t.set_stylebox("separator", "HSeparator", flat(Color(HONEY, 0.25), Color.TRANSPARENT, 0, 0, Vector2(0, 1)))
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_constant("separation", "VBoxContainer", 8)
	_theme = t
	return t


static func title(text: String, size := 28, color := HONEY) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", TITLE)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func label(text := "", size := 20, color := CREAM, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", BOLD)
	return l


## A paragraph that wraps at a width.
static func note(text := "", width := 300.0, size := 19, color := CREAM) -> Label:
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
