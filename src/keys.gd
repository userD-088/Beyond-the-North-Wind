class_name Keys
## What the keys do. Each can be laid somewhere else in the settings; only what differs from the usual place is remembered.
## What counts is where a key lies, not what is printed on it, so the four for the camera stay together on every keyboard.

const USUAL := {
	"up": KEY_W, "left": KEY_A, "down": KEY_S, "right": KEY_D, "turn_left": KEY_Q, "turn_right": KEY_E,
	"closer": KEY_PAGEUP, "farther": KEY_PAGEDOWN, "flatter": KEY_C, "steeper": KEY_X, "home": KEY_HOME,
	"pause": KEY_SPACE, "faster": KEY_TAB, "turn": KEY_R, "names": KEY_N, "save": KEY_F5, "load": KEY_F9,
	"muster": KEY_G, "form": KEY_F, "hold": KEY_H, "retreat": KEY_R,
	"learn": KEY_F1, "thing": KEY_F2, "talk": KEY_F3, "realm": KEY_F4, "court": KEY_F6, "crown": KEY_K, "faith": KEY_L, "goals": KEY_F7, "people": KEY_F8, "stores": KEY_F10, "gods": KEY_F11,
}
const GROUPS := {
	"camera": ["up", "left", "down", "right", "turn_left", "turn_right", "closer", "farther", "flatter", "steeper", "home"],
	"battle": ["muster", "form", "hold", "retreat"],
	"village": ["pause", "faster", "turn", "names", "save", "load"],
	"pages": ["goals", "people", "learn", "thing", "court", "crown", "faith", "gods", "talk", "realm", "stores"],
}
const TOGETHER := ["turn", "retreat"]      # never wanted at the same moment, so they may share a key
const TAKEN := [KEY_ESCAPE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]

const SIGNS := {"Comma": ",", "Period": ".", "Minus": "-", "Plus": "+", "NumberSign": "#", "Less": "<", "Equal": "=", "Slash": "/", "BackSlash": "\\", "Semicolon": ";", "Apostrophe": "'",
	"BracketLeft": "[", "BracketRight": "]", "QuoteLeft": "`", "AsciiCircum": "^", "Kp Add": "Num +", "Kp Subtract": "Num -", "Kp Multiply": "Num *", "Kp Divide": "Num /", "Kp Period": "Num ,"}


## Where the key of this event lies.
static func where(e: InputEventKey) -> int:
	return e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode


static func code(action: String) -> int:
	return int(Game.settings.keys.get(action, USUAL[action]))


static func down(action: String) -> float:
	return float(Input.is_physical_key_pressed(code(action) as Key))


## Everything that lies on the key of this event.
static func of(e: InputEventKey) -> Array:
	return USUAL.keys().filter(func(a: String) -> bool: return code(a) == where(e))


## The page this key opens, or "".
static func page(e: InputEventKey) -> String:
	for a: String in of(e):
		if a in GROUPS.pages:
			return a
	return ""


## The name of an action among the texts.
static func text(action: String) -> String:
	return ("page." if action in GROUPS.pages else "act.") + action


## Lays an action on a key. Whatever lay there gets the old one in return; tells what that was.
static func lay(action: String, to: int) -> Array:
	var old := code(action)
	var moved := USUAL.keys().filter(func(a: String) -> bool: return a != action and code(a) == to and not (a in TOGETHER and action in TOGETHER))
	for a: String in moved:
		_put(a, old)
	_put(action, to)
	return moved


static func _put(action: String, to: int) -> void:
	if to == USUAL[action]:
		Game.settings.keys.erase(action)
	else:
		Game.settings.keys[action] = to


## What is printed on the key, in the language of the texts given.
static func label(action: String, texts: Dictionary) -> String:
	var shown := code(action)
	if DisplayServer.get_name() != "headless":
		shown = DisplayServer.keyboard_get_label_from_physical(shown as Key)
	var word := OS.get_keycode_string(shown)
	return texts.get("keyname." + word.to_lower().replace(" ", "_"), SIGNS.get(word, word.replace("Kp ", "Num ")))
