class_name Crowd extends Node3D
## Draws every living thing. Each frame: begin(), add() for everyone who is out and about, finish().

enum Act { STAND, WALK, RUN, STRIKE, BRACE, SHOOT, FALLEN, WORK, SIT, KNEAD, TALK, CHEER, KNEEL, GRAZE }
enum Hand { NOTHING, SPEAR, AXE, SACK, BOW, TORCH, LANCE, COLLAR, NO_RIDER, HAMMER, HOE, SWORD, PIKE, BATTLE_AXE, CROSSBOW, SIPHON }      # SPEAR, SWORD and BATTLE_AXE come with a shield, PIKE is a spear alone

const FLOATS := 16
const NEAR := 24.0          # metres to the camera up to which every buckle shows
const MIDDLE := 65.0
const FAR := 130.0          # beyond that only the plainest mesh, which also throws the shadow of all but the nearest
## Which motion belongs to an act, and with something in hand to that instead.
const CLIPS := {
	Act.STAND: {0: "stand", Hand.SPEAR: "guard", Hand.SWORD: "guard", Hand.PIKE: "guard", Hand.BATTLE_AXE: "guard", Hand.TORCH: "torch"}, Act.WALK: {0: "walk", Hand.SPEAR: "march", Hand.SWORD: "march", Hand.PIKE: "march", Hand.BATTLE_AXE: "march", Hand.SACK: "carry", Hand.TORCH: "torch"},
	Act.RUN: {0: "run", Hand.SPEAR: "charge", Hand.SWORD: "charge", Hand.PIKE: "charge", Hand.BATTLE_AXE: "charge"}, Act.STRIKE: {0: "hammer", Hand.SPEAR: "strike", Hand.SWORD: "strike", Hand.PIKE: "strike", Hand.BATTLE_AXE: "strike", Hand.AXE: "chop"}, Act.BRACE: {0: "brace"}, Act.SHOOT: {0: "shoot", Hand.CROSSBOW: "cross", Hand.SIPHON: "pour"},
	Act.FALLEN: {0: "fall"}, Act.WORK: {0: "stoop"}, Act.SIT: {0: "sit"}, Act.KNEAD: {0: "knead"}, Act.TALK: {0: "talk"}, Act.CHEER: {0: "cheer"}, Act.KNEEL: {0: "kneel"}, Act.GRAZE: {0: "stoop"}}
const RIDING := {Act.STAND: "ride", Act.WALK: "ride", Act.RUN: "gallop", Act.STRIKE: "ride_strike", Act.SHOOT: "ride_shoot"}
const GAITS := {Act.WALK: "walk", Act.RUN: "run", Act.FALLEN: "fall", Act.GRAZE: "graze"}      # of animals
const TOOLS := {Hand.SPEAR: ["spear", "shield"], Hand.AXE: ["axe"], Hand.SACK: ["sack"], Hand.BOW: ["bow"], Hand.TORCH: ["torch"], Hand.LANCE: ["lance"], Hand.HAMMER: ["hammer"], Hand.HOE: ["hoe"], Hand.SWORD: ["sword", "shield"], Hand.PIKE: ["spear"], Hand.BATTLE_AXE: ["axe", "shield"], Hand.CROSSBOW: ["crossbow"], Hand.SIPHON: ["siphon"]}
const RIDERS := {"rider": "stranger", "horseman": "warrior", "lancer": "lancer", "knight": "knight", "cataphract": "cataphract", "orderknight": "orderknight", "volgarider": "volgarider", "cuman": "cuman", "order": "order"}      # who sits in the saddle
const COVERED := {"cataphract": "lamellar", "orderknight": "", "order": ""}      # whose horses wear a cover, and what it is made of if not of cloth
## In whose colours they are dressed, see Figures.LIVERIES. Everybody else wears what the village wears.
const LIVERY := {"stranger": "strangers", "raider": "strangers", "knight": "strangers", "footman": "strangers", "tribesman": "strangers", "cataphract": "crown", "orderknight": "cross", "order": "order", "wolfman": "hides", "volgarider": "volga", "manyguard": "many", "cuman": "felt"}
const STEPS := ["walk", "carry", "march", "torch"]                                              # go on with every metre walked
const ONCE := ["strike", "shoot", "fall", "chop", "hammer", "ride_strike", "ride_shoot", "cross"]      # t says how far they are
const SECONDS := {"stand": 6.0, "guard": 6.0, "talk": 5.0, "stoop": 2.6, "sit": 7.0, "knead": 1.7, "cheer": 1.1, "kneel": 6.0, "brace": 3.0, "graze": 7.0, "ride": 5.0, "pour": 2.4}
## What people wear: the first list in summer, the second in snow.
const LOOKS := {
	"man": [[["hair", "beard"], ["hair"], ["hair", "longbeard"], ["cap", "hair", "beard"], ["hood", "beard"], ["hair", "beard"], ["cap", "hair"]],
		[["cap", "hair", "beard", "cloak"], ["hood", "cloak"], ["cap", "hair", "longbeard"], ["hood", "beard"], ["cap", "hair", "beard"], ["hood", "beard", "cloak"], ["cap", "hair", "cloak"]]],
	"woman": [[["scarf"], ["hair", "braid"], ["scarf"], ["hair", "braid"], ["scarf"]], [["scarf", "cloak"], ["cap", "hair", "braid"], ["hood", "cloak"], ["cap", "hair", "braid", "cloak"], ["scarf", "cloak"]]],
	"child": [[["hair"], ["hair", "braid"], ["hair"], ["cap", "hair"]], [["cap", "hair"], ["hood"], ["cap", "hair", "braid", "cloak"], ["hood", "cloak"]]],
	"warrior": [[["helmet", "beard"], ["hair", "beard"], ["helmet", "longbeard"], ["hood", "beard"], ["helmet"]], [["helmet", "beard", "cloak"], ["cap", "hair", "beard"], ["helmet", "longbeard"], ["hood", "beard"], ["helmet", "cloak"]]],
	"guard": [[["helmet", "beard", "cloak"], ["helmet", "longbeard"], ["helmet", "cloak"]], [["helmet", "beard", "cloak"], ["helmet", "longbeard", "cloak"], ["helmet", "cloak"]]],
	"raider": [[["helmet", "longbeard"], ["hair", "longbeard", "cloak"], ["helmet", "beard", "cloak"], ["hair", "beard"]], [["helmet", "longbeard", "cloak"], ["hood", "longbeard"], ["helmet", "beard", "cloak"]]],
	"mailed": [[["mail", "helmet", "beard", "cloak"], ["mail", "helmet", "longbeard"], ["mail", "helmet"]], [["mail", "helmet", "beard", "cloak"], ["mail", "helmet", "longbeard", "cloak"]]],
	"lancer": [[["lamellar", "helmet", "beard"], ["lamellar", "helmet", "longbeard", "cloak"], ["lamellar", "helmet"]], [["lamellar", "helmet", "beard", "cloak"], ["lamellar", "helmet", "cloak"]]],
	"knight": [[["mail", "helmet", "cloak"], ["mail", "helmet"], ["mail", "helmet", "beard"]], [["mail", "helmet", "cloak"], ["mail", "helmet", "beard", "cloak"]]],
	"footman": [[["helmet"], ["helmet", "beard"], ["cap", "hair"], ["hood"]], [["helmet", "cloak"], ["hood", "beard"], ["cap", "hair", "cloak"]]],
	"tribesman": [[["hair", "longbeard"], ["hood", "beard"], ["cap", "hair", "beard"], ["hair", "beard", "cloak"]], [["hood", "beard", "cloak"], ["cap", "hair", "longbeard", "cloak"], ["cap", "hair", "beard"]]],
	"cataphract": [[["lamellar", "helmet", "beard", "cloak"], ["lamellar", "helmet", "cloak"], ["lamellar", "helmet", "longbeard", "cloak"]], [["lamellar", "helmet", "beard", "cloak"], ["lamellar", "helmet", "cloak"]]],
	"orderknight": [[["mail", "lamellar", "pothelm", "cloak"], ["mail", "lamellar", "pothelm"]], [["mail", "lamellar", "pothelm", "cloak"]]],
	"order": [[["mail", "lamellar", "pothelm", "cloak"], ["mail", "lamellar", "pothelm", "cloak"], ["mail", "lamellar", "helmet", "beard", "cloak"]], [["mail", "lamellar", "pothelm", "cloak"]]],
	"wolfman": [[["wolfhood", "longbeard"], ["wolfhood", "beard", "cloak"], ["wolfhood", "longbeard", "cloak"]], [["wolfhood", "longbeard", "cloak"], ["wolfhood", "beard", "cloak"]]],
	"volgarider": [[["cap", "beard"], ["lamellar", "helmet", "beard"], ["cap", "hair", "longbeard"]], [["cap", "beard", "cloak"], ["lamellar", "helmet", "beard", "cloak"]]],
	"manyguard": [[["mail", "helmet", "beard", "cloak"], ["lamellar", "helmet", "cloak"], ["mail", "helmet", "longbeard", "cloak"]], [["mail", "helmet", "beard", "cloak"], ["lamellar", "helmet", "cloak"]]],
	"cuman": [[["hood"], ["cap", "hair", "beard"], ["helmet", "beard"], ["cap", "hair"]], [["hood", "cloak"], ["cap", "hair", "beard", "cloak"], ["helmet", "beard", "cloak"]]],
	"stranger": [[["cap", "hair", "beard"], ["cap", "hair", "longbeard"], ["helmet", "beard"]], [["cap", "hair", "beard", "cloak"], ["cap", "hair", "longbeard"], ["helmet", "beard", "cloak"]]]}

## How one kind does one thing, looked up once and then only read.
class Way:
	enum { LOOP, STEP, ONCE, STILL }
	var sets: Array            # near, middle, far and very far of the body
	var look := ""             # which list of LOOKS, "" for animals
	var kind := ""
	var pieces := 0            # what is worn besides the look
	var colours := Vector2i(0, 1)      # the first row of the palette and how many there are
	var first := 0.0
	var frames := 0.0
	var runs := LOOP
	var length := 1.0          # seconds or metres of one round
	var mount: Way = null      # the horse below

class Batch:
	var node := MultiMeshInstance3D.new()
	var shade: MultiMeshInstance3D = null      # the same people in a plainer mesh throw the shadows
	var buffer := PackedFloat32Array()
	var count := 0

var cold := false          # they put on what the snow asks for
var _sets := {}            # kind -> [near, middle, far, very far]
var _ways := {}            # kind -> act * 16 + hand -> Way
var _worn := {}            # look -> dress * 2 + cold -> pieces
var _eye := Vector3.ZERO
var _ahead := Vector3.ZERO
var _now := 0.0


func _init(room := {"man": 80, "woman": 40, "child": 40, "horse": 24, "elk": 8, "mammoth": 2, "wolf": 16, "dog": 6, "cow": 12, "sheep": 24, "pig": 8, "goose": 16, "hen": 24, "crane": 8, "camel": 4}) -> void:
	for kind: String in room:
		var figure := Figures.of(kind)
		_sets[kind] = []
		for lod in 4:
			var b := Batch.new()
			b.buffer.resize(room[kind] * FLOATS)
			_dress(b.node, figure, lod, room[kind])
			if lod < 3:
				b.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				b.shade = MultiMeshInstance3D.new()
				_dress(b.shade, figure, 2 if lod == 0 else 3, room[kind])
				b.shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			_sets[kind].append(b)


func _dress(node: MultiMeshInstance3D, figure: Dictionary, lod: int, room: int) -> void:
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_custom_data = true
	node.multimesh.mesh = figure.meshes[lod]
	node.multimesh.instance_count = room
	node.material_override = figure.material
	node.custom_aabb = World.WHOLE.grow(60.0)
	node.visible = false
	add_child(node)


## dt: how much time went by for them since the last picture; 0 while the game waits.
func begin(dt: float) -> void:
	_now += dt
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera:
		_eye = camera.global_position
		_ahead = -camera.global_basis.z
	for kind: String in _sets:
		for b: Batch in _sets[kind]:
			b.count = 0


## face points where they look on the ground. metres: how far they have walked, so that no foot slides.
## t is the progress of a blow or of falling, 0..1. kind also knows the looks "warrior", "guard", "raider" and "stranger", and on horses the RIDERS.
func add(kind: String, at: Vector3, face: Vector2, metres := 0.0, act := Act.STAND, hand := Hand.NOTHING, dress := 0, t := 0.0, size := 1.0) -> void:
	var book: Dictionary = _ways.get_or_add(kind, {})
	var way: Way = book.get(act * 16 + hand)
	if way == null:
		way = _way(kind, act, hand)
		book[act * 16 + hand] = way
	if way.mount:
		var beat := _phase(way.mount, metres, t, dress)
		_put(way.mount, at, face, way.mount.first + beat * way.mount.frames, way.mount.pieces, Figures.row("horse", dress), size, way.colours.x)
		if hand != Hand.NO_RIDER:
			# in a gallop the rider goes with the back of the horse
			_put(way, at, face, way.first + (beat if way.runs == Way.STEP else _phase(way, metres, t, dress)) * way.frames, way.pieces | _wears(way.look, dress), way.colours.x + dress % way.colours.y, size)
	elif way.look:
		_put(way, at, face, way.first + _phase(way, metres / size, t, dress) * way.frames, way.pieces | _wears(way.look, dress), way.colours.x + dress % way.colours.y, size)
	else:
		_put(way, at, face, way.first + _phase(way, metres / size, t, dress) * way.frames, way.pieces, Figures.row(kind, dress), size)


func finish() -> void:
	for kind: String in _sets:
		for b: Batch in _sets[kind]:
			b.node.visible = b.count > 0
			if b.shade:
				b.shade.visible = b.count > 0
			if b.count > 0:
				b.node.multimesh.visible_instance_count = b.count
				b.node.multimesh.buffer = b.buffer
				if b.shade:
					b.shade.multimesh.visible_instance_count = b.count
					b.shade.multimesh.buffer = b.buffer


func _way(kind: String, act: Act, hand: Hand) -> Way:
	var w := Way.new()
	var clip := ""
	if RIDERS.has(kind):
		w.mount = _way("horse", act, Hand.NOTHING)
		w.mount.pieces |= int(Figures.of("horse").bits.saddle)
		w.look = RIDERS[kind]
		w.kind = "man"
		if COVERED.has(kind):
			w.mount.pieces |= int(Figures.of("horse").bits.bard) | int(Figures.of("horse").bits.get(COVERED[kind], 0))
		clip = RIDING.get(act, "ride")
		w.pieces = Figures.of("man").bits[{Hand.BOW: "bow", Hand.SWORD: "sword"}.get(hand, "lance")]
	elif LOOKS.has(kind):
		w.look = kind
		w.kind = kind if kind in ["woman", "child"] else "man"
		clip = CLIPS[act].get(hand, CLIPS[act][0])
		for tool: String in TOOLS.get(Hand.HAMMER if act == Act.STRIKE and hand == Hand.NOTHING else hand, []):
			w.pieces |= int(Figures.of(w.kind).bits[tool])
	else:
		w.kind = kind
		clip = GAITS.get(act, "stand")
		var bits: Dictionary = Figures.of(kind).bits
		w.pieces = bits.mane | bits.horns | (bits.collar if hand == Hand.COLLAR else 0)
	var figure := Figures.of(w.kind)
	w.colours = Figures.wardrobe(LIVERY.get(w.look, ""))
	w.sets = _sets[w.kind]
	w.first = figure.clips[clip][0]
	w.frames = figure.clips[clip][1]
	if clip in ONCE:
		w.runs = Way.ONCE
	elif clip in STEPS and act == Act.STAND:
		w.runs = Way.STILL
	elif clip in STEPS or clip in ["run", "charge", "gallop"]:
		w.runs = Way.STEP
		w.length = figure.strides.walk if clip in STEPS else figure.strides.run
	else:
		w.length = SECONDS[clip]
	return w


## How far through its motion somebody is, 0..1.
func _phase(way: Way, metres: float, t: float, dress: int) -> float:
	match way.runs:
		Way.ONCE:
			return clampf(t, 0.0, 0.9999)
		Way.STEP:
			return fposmod(metres / way.length, 1.0)
		Way.STILL:       # in the middle of a step, where the feet are side by side
			return 0.25 + 0.015 * sin(_now * 1.3 + dress)
	return fposmod(_now / way.length + dress * 0.618, 1.0)


func _wears(look: String, dress: int) -> int:
	var known: Dictionary = _worn.get_or_add(look, {})
	var key := dress * 2 + int(cold)
	if not known.has(key):
		var styles: Array = LOOKS[look][int(cold)]
		var bits: Dictionary = Figures.of(look if look in ["woman", "child"] else "man").bits
		known[key] = styles[(dress * 5 + dress / 7) % styles.size()].reduce(func(m: int, piece: String) -> int: return m | int(bits[piece]), 0)
	return known[key]


func _put(way: Way, at: Vector3, face: Vector2, row: float, pieces: int, colours: int, size: float, rider := -1) -> void:
	var far := at.distance_squared_to(_eye)
	if far > 100.0 and (at - _eye).dot(_ahead) < -6.0:       # behind the camera; closer ones may still throw a shadow into the picture
		return
	var b: Batch = way.sets[(0 if far < NEAR * NEAR else 1) if far < MIDDLE * MIDDLE else (2 if far < FAR * FAR else 3)]
	var i := b.count * FLOATS
	if i >= b.buffer.size():
		return
	b.count += 1
	var f := (face.normalized() if face else Vector2.DOWN) * size
	b.buffer[i] = f.y
	b.buffer[i + 2] = f.x
	b.buffer[i + 3] = at.x
	b.buffer[i + 5] = size
	b.buffer[i + 7] = at.y
	b.buffer[i + 8] = -f.x
	b.buffer[i + 10] = f.y
	b.buffer[i + 11] = at.z
	b.buffer[i + 12] = row
	b.buffer[i + 13] = pieces & 0xFFFFFF
	b.buffer[i + 14] = colours
	b.buffer[i + 15] = rider if rider >= 0 else pieces >> 24
