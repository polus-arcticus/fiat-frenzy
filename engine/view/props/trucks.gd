## VIEW PART. The fourth tier of each trade, as a trailer or truck (a formal street market's, in place of the stalls): a
## bakery's food truck, a lemonade truck with a lemon on the roof, a caravan to sleep in, a water tanker, a clothing van with its
## rail, a flatbed of scrap boards and bikes, a phone van with solar panels, a bookmobile, a toilet trailer with a roof garden, a
## skip lorry sorting scrap, a farm lorry. Each is built round the spot a stall stands on, its serving side to the street (-z,
## as a stall's), about twice a stall's length, from the same boxes (Look). `build(parent, kind)` draws one: MachineView for
## a machine whose level wears it (a level's `look`: "<kind>_t4"), and the capture tool for a lineup.
class_name Trucks
extends RefCounted

const KINDS: Array[String] = ["tent", "water_stand", "bakery", "lemonade", "thrift_stall", "scrap_camp", "electronics_bench",
	"book_stall", "compost_toilet", "recycling_center", "grain_farm", "fruit_farm", "cotton_farm"]
const LEN := 4.2          # a trailer's length (along x), and its width (z), its floor's height, and where its middle is
const DEEP := 1.9
const FLOOR := 0.55
const MID_Z := 0.5        # (the serving side is then at z = -0.45, a stall's counter)
const TYRE := Color(0.12, 0.12, 0.14)
const STEEL := Color(0.62, 0.64, 0.68)
const DARK := Color(0.16, 0.13, 0.11)
const WOOD := Color(0.55, 0.4, 0.28)
const GLASS := Color(0.58, 0.76, 0.84)
const CREAM := Color(0.96, 0.92, 0.80)


## The look named `kind` + "_t4" (what a ladder row's `look` says), else the kind alone.
static func name_of(kind: String) -> String:
	return kind + "_t4"


static func has(look: String) -> bool:
	return look.ends_with("_t4") and look.trim_suffix("_t4") in KINDS


## Draws the tier-4 look of trade `kind` into `parent`.
static func build(parent: Node3D, kind: String) -> void:
	match kind:
		"tent":
			_caravan(parent)
		"water_stand":
			_tanker(parent)
		"bakery":
			_bakery(parent)
		"lemonade":
			_lemonade(parent)
		"thrift_stall":
			_clothes(parent)
		"scrap_camp":
			_flatbed(parent)
		"electronics_bench":
			_phone_van(parent)
		"book_stall":
			_bookmobile(parent)
		"compost_toilet":
			_toilets(parent)
		"recycling_center":
			_skips(parent)
		"grain_farm":
			_farm_lorry(parent, Color(0.85, 0.70, 0.32), Color(0.88, 0.76, 0.42))
		"fruit_farm":
			_farm_lorry(parent, Color(0.78, 0.28, 0.30), Color(0.92, 0.45, 0.45))
		"cotton_farm":
			_farm_lorry(parent, Color(0.45, 0.62, 0.50), Color(0.95, 0.95, 0.92))


static func _b(parent: Node3D, size: Vector3, at: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	Look.box(parent, size, at, col, rot)


# Words painted on a board that faces the street (-z).
static func _words(parent: Node3D, text: String, at: Vector3, size := 0.0042, col := Look.INK) -> void:
	var l := Look.label3d(parent, text, at, 40)
	l.rotation.y = PI
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.no_depth_test = false
	l.fixed_size = false
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0


# A tyre: a drum on its side (axle along z) with a hub.
static func _wheel(parent: Node3D, at: Vector3, radius := 0.36) -> void:
	Look.cylinder(parent, radius, 0.2, at, TYRE, Vector3(PI / 2.0, 0, 0))
	Look.cylinder(parent, radius * 0.5, 0.22, at, STEEL, Vector3(PI / 2.0, 0, 0))


# What a trailer stands on: its chassis, a wheel each side of an axle, a tow bar out of the right-hand end with a jockey wheel,
# and four steady legs. `length` along x; its middle at (0, MID_Z).
static func _gear(parent: Node3D, length := LEN, axle := -0.4) -> void:
	_b(parent, Vector3(length - 0.2, 0.14, DEEP - 0.3), Vector3(0, FLOOR - 0.07, MID_Z), DARK)
	for side in [-1.0, 1.0]:
		_wheel(parent, Vector3(axle, 0.36, MID_Z + side * (DEEP * 0.5 + 0.02)))
		_b(parent, Vector3(0.9, 0.06, 0.28), Vector3(axle, 0.8, MID_Z + side * (DEEP * 0.5 + 0.02)), DARK.lightened(0.1))  # a mudguard
		for end in [-1.0, 1.0]:
			_b(parent, Vector3(0.08, 0.34, 0.08), Vector3(end * (length * 0.5 - 0.25), 0.25, MID_Z + side * (DEEP * 0.5 - 0.15)), STEEL)
	_b(parent, Vector3(1.1, 0.08, 0.12), Vector3(length * 0.5 + 0.5, FLOOR - 0.1, MID_Z), STEEL, Vector3(0, 0, 0.12))
	_b(parent, Vector3(0.06, 0.45, 0.06), Vector3(length * 0.5 + 0.85, 0.3, MID_Z), STEEL)
	Look.cylinder(parent, 0.1, 0.06, Vector3(length * 0.5 + 0.85, 0.1, MID_Z), TYRE, Vector3(PI / 2.0, 0, 0))


# A box of a body on the floor: `tall` high, with a lighter band low down and a roof lip over it.
static func _body(parent: Node3D, col: Color, trim: Color, tall := 1.9, length := LEN) -> float:
	_b(parent, Vector3(length, tall, DEEP), Vector3(0, FLOOR + tall * 0.5, MID_Z), col)
	_b(parent, Vector3(length + 0.04, 0.32, DEEP + 0.04), Vector3(0, FLOOR + 0.2, MID_Z), trim)
	_b(parent, Vector3(length + 0.2, 0.1, DEEP + 0.2), Vector3(0, FLOOR + tall + 0.05, MID_Z), trim)
	return FLOOR + tall + 0.1


# A serving hatch on the street side: the dark opening, a counter, a striped awning over it, a sign band above. Returns the
# counter's top.
static func _hatch(parent: Node3D, x: float, width: float, awn_a: Color, awn_b: Color, band: Color, words: String, top: float) -> float:
	var z := MID_Z - DEEP * 0.5
	_b(parent, Vector3(width, 0.85, 0.06), Vector3(x, 1.5, z - 0.01), DARK)
	_b(parent, Vector3(width + 0.3, 0.06, 0.45), Vector3(x, 1.1, z - 0.22), WOOD.lightened(0.15))
	_b(parent, Vector3(0.1, 0.9, 0.1), Vector3(x - width * 0.5 - 0.15, 0.62, z - 0.4), WOOD.darkened(0.15))
	_b(parent, Vector3(0.1, 0.9, 0.1), Vector3(x + width * 0.5 + 0.15, 0.62, z - 0.4), WOOD.darkened(0.15))
	_b(parent, Vector3(width + 0.3, 0.5, 0.04), Vector3(x, 0.78, z - 0.4), WOOD.darkened(0.05))  # the front of the counter
	var slats := 8
	for k in slats:
		_b(parent, Vector3((width + 0.5) / slats, 0.05, 0.9), Vector3(x - (width + 0.5) * 0.5 + (k + 0.5) * (width + 0.5) / slats, 2.05, z - 0.4),
			awn_a if k % 2 == 0 else awn_b, Vector3(0.3, 0, 0))
	_b(parent, Vector3(width + 0.5, 0.3, 0.05), Vector3(x, top - 0.22, z - 0.04), band)
	_words(parent, words, Vector3(x, top - 0.22, z - 0.08), 0.0036, Color.WHITE)
	return 1.13


static func _bakery(p: Node3D) -> void:
	_gear(p)
	var top := _body(p, Color(0.72, 0.38, 0.28), CREAM)
	var counter := _hatch(p, 0.2, 2.4, Color(0.72, 0.38, 0.28), CREAM, Color(0.5, 0.24, 0.18), "BROT & ZEIT", top)
	for k in 7:  # loaves on the counter
		Look.blob(p, Vector3(0.42, 0.22, 0.28), Vector3(-0.7 + (k % 4) * 0.45, counter + 0.14, -0.7 - (k / 4) * 0.2), Color(0.8, 0.58, 0.3).darkened(0.05 * (k % 3)))
	_b(p, Vector3(0.22, 0.6, 0.22), Vector3(1.4, top + 0.3, 1.0), STEEL)  # a chimney
	_b(p, Vector3(0.32, 0.08, 0.32), Vector3(1.4, top + 0.62, 1.0), STEEL.darkened(0.2))
	for k in 4:  # flour sacks stacked beside it
		Look.blob(p, Vector3(0.52, 0.66, 0.42), Vector3(-2.65 + (k % 2) * 0.55, 0.34 + (k / 2) * 0.6, -0.1), Color(0.95, 0.93, 0.86))


static func _lemonade(p: Node3D) -> void:
	_gear(p)
	var top := _body(p, Color(0.92, 0.78, 0.2), Color.WHITE)
	var counter := _hatch(p, 0.0, 2.6, Color(0.92, 0.78, 0.2), Color.WHITE, Color(0.78, 0.6, 0.1), "LEMONADE", top)
	Look.blob(p, Vector3(1.0, 0.8, 0.8), Vector3(0.0, top + 0.4, MID_Z), Color(0.98, 0.9, 0.25))  # a lemon on the roof
	Look.blob(p, Vector3(0.3, 0.15, 0.2), Vector3(0.42, top + 0.85, MID_Z), Color(0.35, 0.6, 0.25))
	for x in [-0.6, 0.0, 0.6]:  # jugs of it on the counter
		_b(p, Vector3(0.3, 0.42, 0.3), Vector3(x, counter + 0.24, -0.75), Color(0.96, 0.9, 0.5, 1.0))
		_b(p, Vector3(0.34, 0.04, 0.34), Vector3(x, counter + 0.47, -0.75), Color(0.5, 0.5, 0.52))
	_b(p, Vector3(0.7, 0.5, 0.5), Vector3(-2.7, 0.25, 0.0), Color(0.85, 0.85, 0.82))  # a crate of ice


static func _caravan(p: Node3D) -> void:
	_gear(p, 4.0, -0.3)
	var body := Color(0.86, 0.88, 0.84)
	_b(p, Vector3(4.0, 1.6, DEEP), Vector3(0, FLOOR + 0.8, MID_Z), body)
	_b(p, Vector3(4.04, 0.36, DEEP + 0.04), Vector3(0, FLOOR + 0.25, MID_Z), Color(0.3, 0.46, 0.7))
	_b(p, Vector3(4.04, 0.12, DEEP + 0.04), Vector3(0, FLOOR + 1.0, MID_Z), Color(0.3, 0.46, 0.7))
	Look.blob(p, Vector3(4.1, 1.0, DEEP + 0.05), Vector3(0, FLOOR + 1.62, MID_Z), body)  # the rounded roof
	var z := MID_Z - DEEP * 0.5 - 0.02
	for x in [-1.2, 0.1]:  # two windows with curtains
		_b(p, Vector3(0.9, 0.55, 0.05), Vector3(x, 1.55, z), GLASS)
		_b(p, Vector3(0.28, 0.55, 0.06), Vector3(x - 0.3, 1.55, z - 0.01), Color(0.9, 0.55, 0.4))
		_b(p, Vector3(0.28, 0.55, 0.06), Vector3(x + 0.3, 1.55, z - 0.01), Color(0.9, 0.55, 0.4))
	_b(p, Vector3(0.75, 1.5, 0.06), Vector3(1.4, 1.3, z), Color(0.3, 0.46, 0.7).darkened(0.1))  # the door
	_b(p, Vector3(0.4, 0.3, 0.05), Vector3(1.4, 1.75, z - 0.01), GLASS)
	_b(p, Vector3(0.05, 0.05, 0.1), Vector3(1.15, 1.2, z - 0.05), STEEL)
	_b(p, Vector3(0.5, 0.08, 0.3), Vector3(1.4, 0.7, z - 0.25), Color(0.5, 0.5, 0.52))  # a step
	for k in 8:  # an awning rolled out on poles, striped
		_b(p, Vector3(0.45, 0.04, 1.3), Vector3(-1.5 + k * 0.4 + 0.2, 2.15, z - 0.55), Color(0.9, 0.55, 0.4) if k % 2 == 0 else CREAM, Vector3(0.25, 0, 0))
	for x in [-1.7, 1.7]:
		_b(p, Vector3(0.06, 1.6, 0.06), Vector3(x, 0.8, z - 1.1), STEEL)
	_b(p, Vector3(0.7, 0.05, 0.7), Vector3(-0.3, 0.7, z - 0.8), WOOD)  # a table and two chairs under it
	_b(p, Vector3(0.05, 0.7, 0.05), Vector3(-0.3, 0.35, z - 0.8), WOOD.darkened(0.2))
	for x in [-0.85, 0.25]:
		_b(p, Vector3(0.4, 0.05, 0.4), Vector3(x, 0.42, z - 0.8), Color(0.3, 0.46, 0.7))
		_b(p, Vector3(0.4, 0.4, 0.05), Vector3(x, 0.65, z - 1.0), Color(0.3, 0.46, 0.7))


static func _tanker(p: Node3D) -> void:
	_gear(p, 4.2, 0.2)
	Look.cylinder(p, 0.82, 3.6, Vector3(-0.1, 1.55, MID_Z), Color(0.3, 0.55, 0.75), Vector3(0, 0, PI / 2.0))
	for x in [-1.4, 0.0, 1.2]:
		Look.cylinder(p, 0.84, 0.1, Vector3(x, 1.55, MID_Z), Color(0.22, 0.4, 0.58), Vector3(0, 0, PI / 2.0))
	_b(p, Vector3(0.5, 0.3, 0.5), Vector3(-0.1, 2.5, MID_Z), Color(0.5, 0.5, 0.52))  # the hatch on top
	_b(p, Vector3(0.1, 0.5, 0.1), Vector3(1.9, 0.9, MID_Z + 0.9), STEEL)
	var z := MID_Z - 0.84
	_b(p, Vector3(2.2, 0.08, 0.5), Vector3(-0.1, 1.0, z - 0.2), WOOD.lightened(0.1))  # a tray under the taps
	for x in [-0.7, -0.1, 0.5]:
		_b(p, Vector3(0.08, 0.08, 0.3), Vector3(x, 1.35, z - 0.14), STEEL)
		_b(p, Vector3(0.14, 0.14, 0.14), Vector3(x, 1.35, z - 0.02), Color(0.85, 0.2, 0.2))
		Look.cylinder(p, 0.12, 0.25, Vector3(x, 1.2, z - 0.4), Color(0.6, 0.6, 0.64))  # a bucket under each
	_b(p, Vector3(2.0, 0.34, 0.04), Vector3(-0.1, 2.25, z + 0.04), Color(0.95, 0.9, 0.35), Vector3(0.0, 0.0, 0.0))
	_words(p, "WASSER", Vector3(-0.1, 2.25, z - 0.02), 0.0044)


static func _clothes(p: Node3D) -> void:
	_gear(p)
	var top := _body(p, Color(0.55, 0.45, 0.6), Color(0.85, 0.8, 0.7))
	_hatch(p, -0.8, 1.6, Color(0.55, 0.45, 0.6), Color(0.85, 0.8, 0.7), Color(0.4, 0.3, 0.46), "SECONDHAND", top)
	var z := MID_Z - DEEP * 0.5 - 0.5
	for x in [0.7, 2.0]:  # the rail beside the hatch
		_b(p, Vector3(0.05, 1.7, 0.05), Vector3(x, 0.85, z), Color(0.3, 0.3, 0.32))
	_b(p, Vector3(1.4, 0.05, 0.05), Vector3(1.35, 1.7, z), Color(0.3, 0.3, 0.32))
	for k in 5:
		_b(p, Vector3(0.22, 0.85, 0.08), Vector3(0.82 + k * 0.25, 1.22, z), [Color(0.55, 0.5, 0.38), Color(0.25, 0.38, 0.6), Color(0.7, 0.3, 0.3), Color(0.3, 0.5, 0.35), Color(0.8, 0.7, 0.3)][k])
	var s := Look.blob(p, Vector3(0.5, 0.9, 0.35), Vector3(-2.4, 1.1, z + 0.2), Color(0.25, 0.38, 0.6))  # a dummy in a coat
	Look.blob(p, Vector3(0.22, 0.26, 0.22), Vector3(-2.4, 1.72, z + 0.2), Color(0.88, 0.8, 0.7))
	_b(p, Vector3(0.05, 0.7, 0.05), Vector3(-2.4, 0.35, z + 0.2), Color(0.3, 0.3, 0.32))
	for k in 12:  # bunting along the roof
		_b(p, Vector3(0.2, 0.2, 0.03), Vector3(-1.9 + k * 0.38, top + 0.1 - 0.1 * absf(sin(k * 0.55)), MID_Z - DEEP * 0.5 - 0.1),
			[Color(0.9, 0.4, 0.4), Color(0.95, 0.8, 0.3), Color(0.4, 0.6, 0.85)][k % 3], Vector3(0, 0, PI / 4.0))
	s.visible = true


static func _flatbed(p: Node3D) -> void:
	_gear(p, 4.4, 0.4)
	_b(p, Vector3(4.4, 0.1, DEEP), Vector3(0, FLOOR + 0.05, MID_Z), Color(0.42, 0.36, 0.3))
	for side in [-1.0, 1.0]:  # low sides
		_b(p, Vector3(4.4, 0.35, 0.06), Vector3(0, FLOOR + 0.3, MID_Z + side * (DEEP * 0.5 - 0.03)), Color(0.5, 0.55, 0.58))
	for x in [-2.15, 2.15]:
		_b(p, Vector3(0.06, 0.35, DEEP), Vector3(x, FLOOR + 0.3, MID_Z), Color(0.5, 0.55, 0.58))
	for k in 4:  # boards stacked on edge, down one end
		_b(p, Vector3(0.9, 0.05, 0.24), Vector3(-1.5 + (k % 2) * 0.1, FLOOR + 0.25 + k * 0.07, MID_Z + 0.4), [Color(0.8, 0.4, 0.2), Color(0.3, 0.55, 0.7), Color(0.85, 0.75, 0.3), Color(0.5, 0.3, 0.55)][k], Vector3(0, 0.1 * k, 0))
	for k in 2:
		BinsView.old_bike(p, Vector3(0.1 + k * 1.2, FLOOR + 0.45, MID_Z - 0.1), Vector3(PI / 2.0, PI / 2.0, 0.1))
	for x in [-2.0, 2.0]:  # a tarp on poles over one end
		_b(p, Vector3(0.06, 1.7, 0.06), Vector3(x, FLOOR + 0.95, MID_Z - 0.8), Color(0.35, 0.26, 0.2))
		_b(p, Vector3(0.06, 1.7, 0.06), Vector3(x, FLOOR + 0.95, MID_Z + 0.8), Color(0.35, 0.26, 0.2))
	_b(p, Vector3(4.3, 0.05, 2.0), Vector3(0, FLOOR + 1.85, MID_Z), Color(0.3, 0.4, 0.5), Vector3(0.0, 0.0, 0.04))
	_words(p, "BOARDS & BIKES", Vector3(0, 1.95, MID_Z - DEEP * 0.5 - 0.35), 0.0042, Color.WHITE)


static func _phone_van(p: Node3D) -> void:
	_gear(p)
	var top := _body(p, Color(0.22, 0.26, 0.34), Color(0.4, 0.46, 0.55))
	_hatch(p, 0.3, 2.0, Color(0.18, 0.44, 0.6), Color(0.82, 0.88, 0.9), Color(0.12, 0.3, 0.44), "PHONES", top)
	for k in 3:  # solar panels on the roof, tilted to the south
		_b(p, Vector3(1.1, 0.05, 1.3), Vector3(-1.4 + k * 1.2, top + 0.2, MID_Z), Color(0.12, 0.2, 0.42), Vector3(-0.3, 0, 0))
		_b(p, Vector3(1.12, 0.04, 0.04), Vector3(-1.4 + k * 1.2, top + 0.27, MID_Z), Color(0.7, 0.75, 0.8), Vector3(-0.3, 0, 0))
	_b(p, Vector3(0.05, 1.3, 0.05), Vector3(1.8, top + 0.65, MID_Z + 0.5), STEEL)  # a mast with a dish
	Look.blob(p, Vector3(0.5, 0.5, 0.12), Vector3(1.8, top + 1.25, MID_Z + 0.45), Color(0.9, 0.9, 0.92))
	for x in [-0.4, 0.2, 0.8]:  # a few screens in the hatch
		_b(p, Vector3(0.4, 0.3, 0.04), Vector3(x, 1.55, MID_Z - DEEP * 0.5 - 0.03), Color(0.4, 0.85, 0.9))
	Look.cylinder(p, 0.35, 0.4, Vector3(-2.7, 0.2, -0.2), Color(0.55, 0.4, 0.28))  # a cable reel
	Look.cylinder(p, 0.12, 0.45, Vector3(-2.7, 0.2, -0.2), Color(0.2, 0.2, 0.22))


static func _bookmobile(p: Node3D) -> void:
	_gear(p)
	var top := _body(p, Color(0.28, 0.18, 0.5), Color(0.8, 0.7, 0.4), 2.1)
	var z := MID_Z - DEEP * 0.5
	_b(p, Vector3(3.0, 1.3, 0.06), Vector3(-0.2, 1.55, z - 0.01), DARK)  # the side open to its shelves
	for row in 3:
		_b(p, Vector3(2.9, 0.05, 0.3), Vector3(-0.2, 1.1 + row * 0.42, z - 0.12), WOOD)
		for k in 14:
			_b(p, Vector3(0.12, 0.3, 0.2), Vector3(-1.55 + k * 0.21, 1.28 + row * 0.42, z - 0.12), [Color(0.6, 0.2, 0.18), Color(0.2, 0.35, 0.55), Color(0.25, 0.45, 0.28), Color(0.7, 0.55, 0.2), Color(0.4, 0.25, 0.5)][(k + row * 2) % 5])
	for k in 8:
		_b(p, Vector3(3.2 / 8.0, 0.05, 0.9), Vector3(-0.2 - 1.6 + (k + 0.5) * 0.4, 2.45, z - 0.4), Color(0.28, 0.18, 0.5) if k % 2 == 0 else Color(0.8, 0.7, 0.4), Vector3(0.3, 0, 0))
	_b(p, Vector3(0.06, 1.1, 0.06), Vector3(1.9, top + 0.55, MID_Z), Color(0.35, 0.24, 0.16))  # a staff with a glass ball
	_b(p, Vector3(0.2, 0.2, 0.2), Vector3(1.9, top + 1.2, MID_Z), Color(0.55, 0.9, 0.8), Vector3(0.6, 0.7, 0))
	_b(p, Vector3(0.3, 0.3, 0.04), Vector3(1.4, 1.5, z - 0.03), Color(0.95, 0.85, 0.35), Vector3(0, 0, PI / 4.0))  # a gold star
	_words(p, "THE END IS NIGH\nread up", Vector3(1.4, 0.9, z - 0.05), 0.003, Color.WHITE)


static func _toilets(p: Node3D) -> void:
	_gear(p)
	var top := _body(p, Color(0.45, 0.55, 0.32), Color(0.8, 0.78, 0.6), 2.0)
	var z := MID_Z - DEEP * 0.5
	for k in 3:  # three doors, each with a crescent
		var x := -1.3 + k * 1.3
		_b(p, Vector3(0.85, 1.7, 0.06), Vector3(x, 1.5, z - 0.03), Color(0.55, 0.4, 0.28))
		_b(p, Vector3(0.18, 0.18, 0.02), Vector3(x, 2.05, z - 0.08), Color(0.95, 0.85, 0.35))
		_b(p, Vector3(0.12, 0.12, 0.03), Vector3(x + 0.05, 2.07, z - 0.095), Color(0.55, 0.4, 0.28))
	_b(p, Vector3(LEN - 0.4, 0.2, DEEP - 0.4), Vector3(0, top + 0.1, MID_Z), Color(0.36, 0.28, 0.18))  # soil on the roof
	for k in 10:
		var x := -1.8 + k * 0.4
		_b(p, Vector3(0.05, 0.3, 0.05), Vector3(x, top + 0.35, MID_Z - 0.4 + (k % 3) * 0.4), Color(0.3, 0.55, 0.25))
		_b(p, Vector3(0.14, 0.08, 0.14), Vector3(x, top + 0.52, MID_Z - 0.4 + (k % 3) * 0.4), [Color(0.95, 0.5, 0.6), Color(0.95, 0.85, 0.3), Color(0.85, 0.5, 0.9)][k % 3])
	Look.cylinder(p, 0.45, 0.9, Vector3(-2.7, 0.45, 0.1), Color(0.35, 0.5, 0.65))  # a water butt
	_b(p, Vector3(0.7, 0.5, 0.7), Vector3(2.9, 0.25, -0.3), Color(0.45, 0.33, 0.24))  # and a compost bin
	_b(p, Vector3(0.6, 0.08, 0.6), Vector3(2.9, 0.52, -0.3), Color(0.22, 0.14, 0.1))


static func _skips(p: Node3D) -> void:
	_gear(p, 4.6, 0.6)
	_b(p, Vector3(4.6, 0.1, DEEP), Vector3(0, FLOOR + 0.05, MID_Z), Color(0.3, 0.3, 0.32))
	var kinds := [Color(0.62, 0.64, 0.68), Color(0.62, 0.42, 0.7), Color(0.25, 0.55, 0.78)]  # metal, fabric, electronic
	for k in 3:
		var x := -1.5 + k * 1.5
		var c: Color = kinds[k]
		_b(p, Vector3(1.3, 0.8, 0.06), Vector3(x, FLOOR + 0.5, MID_Z - 0.8), c)
		_b(p, Vector3(1.3, 0.8, 0.06), Vector3(x, FLOOR + 0.5, MID_Z + 0.8), c)
		for e in [-0.65, 0.65]:
			_b(p, Vector3(0.06, 0.8, 1.6), Vector3(x + e, FLOOR + 0.5, MID_Z), c.darkened(0.1))
		_b(p, Vector3(1.1, 0.35, 1.3), Vector3(x, FLOOR + 0.3, MID_Z), c.lightened(0.2).darkened(0.35))  # what is in it
		for j in 4:
			_b(p, Vector3(0.28, 0.14, 0.24), Vector3(x - 0.4 + j * 0.27, FLOOR + 0.55, MID_Z - 0.2 + (j % 2) * 0.4), c.lightened(0.1), Vector3(0, j, 0))
	for x in [-2.2, 2.2]:  # a hazard stripe on each end
		_b(p, Vector3(0.1, 0.25, DEEP), Vector3(x, FLOOR + 0.25, MID_Z), Color(0.95, 0.8, 0.15))
	_b(p, Vector3(1.8, 0.4, 0.5), Vector3(0.0, 1.6, MID_Z), Color(0.5, 0.5, 0.52))  # the hopper over them, and a belt
	_b(p, Vector3(4.2, 0.08, 0.4), Vector3(0.0, 1.35, MID_Z), Color(0.2, 0.2, 0.22), Vector3(0.0, 0.0, 0.0))
	for x in [-2.0, 2.0]:
		_b(p, Vector3(0.08, 0.8, 0.08), Vector3(x, 0.95, MID_Z), STEEL)
	_words(p, "SORTIERT", Vector3(0, 1.75, MID_Z - 0.3), 0.004, Color.WHITE)


# A lorry: a cab on the right-hand end, a bed of crates in the crop's colour, and a table with an awning off its side to sell from.
static func _farm_lorry(p: Node3D, awning: Color, crop: Color) -> void:
	_gear(p, 4.4, 0.0)
	_b(p, Vector3(4.4, 0.1, DEEP), Vector3(-0.2, FLOOR + 0.05, MID_Z), Color(0.42, 0.36, 0.3))
	_b(p, Vector3(1.1, 1.3, DEEP - 0.1), Vector3(1.9, FLOOR + 0.7, MID_Z), Color(0.78, 0.74, 0.62))  # the cab
	_b(p, Vector3(0.06, 0.55, DEEP - 0.35), Vector3(2.46, FLOOR + 0.95, MID_Z), GLASS)
	_b(p, Vector3(1.0, 0.5, DEEP - 0.3), Vector3(1.9, FLOOR + 1.45, MID_Z), Color(0.55, 0.45, 0.35))
	for k in 12:  # crates of the crop
		_b(p, Vector3(0.55, 0.4, 0.5), Vector3(-1.9 + (k % 4) * 0.62, FLOOR + 0.3 + (k / 8) * 0.4, MID_Z - 0.4 + ((k / 4) % 2) * 0.8), crop.darkened(0.06 * (k % 3)))
	var z := MID_Z - DEEP * 0.5
	_b(p, Vector3(2.0, 0.08, 0.7), Vector3(-0.8, 0.9, z - 0.55), WOOD.lightened(0.1))  # the stall in front of the lorry
	for x in [-1.7, 0.1]:
		_b(p, Vector3(0.08, 0.9, 0.08), Vector3(x, 0.45, z - 0.55), WOOD.darkened(0.2))
	for k in 8:
		_b(p, Vector3(0.28, 0.05, 1.1), Vector3(-1.75 + k * 0.27 + 0.14, 2.0, z - 0.45), awning if k % 2 == 0 else CREAM, Vector3(0.3, 0, 0))
	for x in [-1.8, 0.2]:
		_b(p, Vector3(0.06, 1.1, 0.06), Vector3(x, 1.45, z - 0.9), WOOD.darkened(0.2))
	for k in 5:
		Look.blob(p, Vector3(0.4, 0.34, 0.4), Vector3(-1.4 + k * 0.4, 1.12, z - 0.55), crop)
