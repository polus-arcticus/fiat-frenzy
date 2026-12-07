## VIEW PART. The committed stalls of the food and drink trades, tiers 4 to 6, between a stand (tiers 1 to 3: MachineView's
## stall and kiosk, growing a little each level) and a truck (tiers 7 to 9: Trucks). Each takes more root than the one
## before: 4, a timber market stall with a canvas roof, a signboard and shelves behind; 5, a booth, boarded at the sides and
## back under a plank roof, its hatch propped up, a chalkboard menu and a table with stools beside; 6, a kiosk bar, brick
## to the counter, a glazed hatch under a tiled roof, bar stools, planters, bulbs strung under the eaves, a parasol. Built round the
## spot a stand is on, the street on -z, wider as they go (`WIDTH`). `build(parent, kind, tier)`; see TierLooks.
class_name Stalls
extends RefCounted

const KINDS: Array[String] = ["bakery", "lemonade", "water_stand"]
const FIRST := 4
const LAST := 6
## How wide each tier stands (m): a stand is 2.2.
const WIDTH := {4: 2.7, 5: 3.0, 6: 3.4}
## Per trade: its main colour, its trim, the word on its sign, and its goods' colour.
const TRADES := {
	"bakery": {"main": Color(0.76, 0.54, 0.46), "trim": Color(0.96, 0.92, 0.80), "sign": "BROT & ZEIT", "goods": Color(0.8, 0.58, 0.3)},
	"lemonade": {"main": Color(0.88, 0.8, 0.52), "trim": Color(1.0, 1.0, 0.95), "sign": "LEMONADE", "goods": Color(0.98, 0.9, 0.35)},
	"water_stand": {"main": Color(0.52, 0.66, 0.76), "trim": Color(0.93, 0.93, 0.9), "sign": "WASSER", "goods": Color(0.6, 0.8, 0.92)},
}
const WOOD := Color(0.55, 0.4, 0.28)
const WOOD_DARK := Color(0.4, 0.29, 0.2)
const BRICK := Color(0.62, 0.36, 0.28)
const TILE := Color(0.5, 0.25, 0.2)
const PLANK := Color(0.45, 0.33, 0.24)
const STEEL := Color(0.62, 0.64, 0.68)
const DARK := Color(0.16, 0.13, 0.11)
const CHALK := Color(0.16, 0.2, 0.18)
const BULBS := Color(1.0, 0.9, 0.55)


static func has(kind: String, tier: int) -> bool:
	return kind in KINDS and tier >= FIRST and tier <= LAST


static func build(p: Kit, kind: String, tier: int) -> void:
	var t: Dictionary = TRADES[kind]
	var w: float = WIDTH[tier]
	_counter(p, t, w, tier)
	match tier:
		4:
			_market_stall(p, t, w)
		5:
			_booth(p, t, w)
		6:
			_kiosk_bar(p, t, w)
	_goods(p, kind, t, w, tier)


static func _b(p: Kit, size: Vector3, at: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	p.box(size, at, col, rot)


static func _words(p: Kit, text: String, at: Vector3, size: float, col: Color) -> void:
	Kit.words(p, text, at, size, col)


# The counter every tier has, deeper and finer as they go.
static func _counter(p: Kit, t: Dictionary, w: float, tier: int) -> void:
	var base: Color = BRICK if tier == 6 else WOOD
	_b(p, Vector3(w, 0.95, 0.9), Vector3(0, 0.48, 0), base)
	_b(p, Vector3(w + 0.14, 0.07, 1.0), Vector3(0, 0.98, 0), WOOD.lightened(0.2) if tier < 6 else Color(0.78, 0.76, 0.72))
	if tier >= 5:  # a skirt of planks, painted in the trade's colour
		_b(p, Vector3(w - 0.1, 0.5, 0.04), Vector3(0, 0.45, -0.47), t.main)


# Four: posts, a canvas roof pitched both ways, a signboard on two chains, shelves at the back.
static func _market_stall(p: Kit, t: Dictionary, w: float) -> void:
	for x in [-1.0, 1.0]:
		for z in [-0.55, 0.5]:
			_b(p, Vector3(0.12, 2.4, 0.12), Vector3(x * (w * 0.5 - 0.05), 1.2, z), WOOD_DARK)
	var slats := 8
	for k in slats:
		var x := -w * 0.5 + (k + 0.5) * (w + 0.3) / slats - 0.0
		var c: Color = t.main if k % 2 == 0 else t.main.lightened(0.07)
		_b(p, Vector3((w + 0.3) / slats, 0.05, 0.85), Vector3(x - 0.0, 2.55, -0.28), c, Vector3(0.3, 0, 0))
		_b(p, Vector3((w + 0.3) / slats, 0.05, 0.75), Vector3(x, 2.5, 0.28), c.darkened(0.12), Vector3(-0.25, 0, 0))
	_b(p, Vector3(w + 0.3, 0.06, 0.08), Vector3(0, 2.72, 0), WOOD_DARK)
	_b(p, Vector3(w * 0.6, 0.32, 0.05), Vector3(0, 2.05, -0.62), t.main.darkened(0.2))
	_words(p, t.sign, Vector3(0, 2.05, -0.66), 0.0034, Color.WHITE)
	for x in [-1.0, 1.0]:
		_b(p, Vector3(0.02, 0.3, 0.02), Vector3(x * w * 0.28, 2.3, -0.62), STEEL)
	_b(p, Vector3(w - 0.2, 1.4, 0.05), Vector3(0, 1.7, 0.5), t.main.darkened(0.1))  # the back, with shelves
	for y in [1.4, 1.95]:
		_b(p, Vector3(w - 0.3, 0.05, 0.3), Vector3(0, y, 0.38), WOOD)
	_b(p, Vector3(0.6, 0.4, 0.5), Vector3(-w * 0.5 - 0.4, 0.2, 0.0), WOOD_DARK)  # a crate beside it


# Five: boarded at the sides and back, a plank roof, the hatch's shutter propped up as an awning, a chalkboard, a table and stools.
static func _booth(p: Kit, t: Dictionary, w: float) -> void:
	var d := 1.1
	for x in [-1.0, 1.0]:
		_b(p, Vector3(0.08, 2.4, d), Vector3(x * (w * 0.5), 1.2, 0.0), PLANK)
	_b(p, Vector3(w, 2.4, 0.08), Vector3(0, 1.2, 0.52), PLANK)
	_b(p, Vector3(w + 0.4, 0.1, d + 0.5), Vector3(0, 2.52, -0.1), DARK.lightened(0.15), Vector3(0.1, 0, 0))  # the roof, plank by plank
	for k in 7:
		_b(p, Vector3(w + 0.4, 0.02, 0.04), Vector3(0, 2.58 - k * 0.0, -0.4 + k * 0.17), DARK.lightened(0.3), Vector3(0.1, 0, 0))
	_b(p, Vector3(w - 0.1, 0.06, 0.7), Vector3(0, 2.25, -0.78), t.main, Vector3(0.7, 0, 0))  # the shutter, propped open
	for x in [-1.0, 1.0]:
		_b(p, Vector3(0.05, 0.75, 0.05), Vector3(x * (w * 0.5 - 0.1), 1.7, -1.05), WOOD_DARK)  # its props
	_b(p, Vector3(w * 0.7, 0.34, 0.05), Vector3(0, 2.2, -0.5), t.main.darkened(0.2))  # the sign under the roof
	_words(p, t.sign, Vector3(0, 2.2, -0.54), 0.0036, Color.WHITE)
	_b(p, Vector3(w - 0.2, 0.05, 0.28), Vector3(0, 1.45, 0.4), WOOD)  # a shelf at the back
	_b(p, Vector3(w - 0.2, 0.05, 0.28), Vector3(0, 1.95, 0.4), WOOD)
	_b(p, Vector3(0.7, 0.9, 0.05), Vector3(w * 0.5 + 0.7, 0.6, -0.6), CHALK, Vector3(-0.15, 0, 0))  # the menu
	_b(p, Vector3(0.05, 0.4, 0.05), Vector3(w * 0.5 + 0.35, 0.2, -0.45), WOOD_DARK)
	_b(p, Vector3(0.05, 0.4, 0.05), Vector3(w * 0.5 + 1.05, 0.2, -0.45), WOOD_DARK)
	_words(p, "HEUTE\n" + t.sign.to_lower(), Vector3(w * 0.5 + 0.7, 0.62, -0.64), 0.0028, Color(0.95, 0.95, 0.9))
	_b(p, Vector3(0.7, 0.05, 0.7), Vector3(-w * 0.5 - 0.8, 0.72, -0.9), WOOD)  # a table and two stools
	_b(p, Vector3(0.06, 0.7, 0.06), Vector3(-w * 0.5 - 0.8, 0.36, -0.9), WOOD_DARK)
	for z in [-0.4, -1.4]:
		_b(p, Vector3(0.3, 0.05, 0.3), Vector3(-w * 0.5 - 0.8, 0.45, z), WOOD)
		_b(p, Vector3(0.05, 0.45, 0.05), Vector3(-w * 0.5 - 0.8, 0.22, z), WOOD_DARK)
	_b(p, Vector3(0.18, 0.28, 0.18), Vector3(w * 0.5 - 0.3, 2.0, -0.6), Color(0.95, 0.85, 0.5))  # a lantern


# Six: brick to the counter, a glazed hatch with its roll shutter up, a tiled roof, a vent, bar stools, planters, bulbs, a parasol.
static func _kiosk_bar(p: Kit, t: Dictionary, w: float) -> void:
	var d := 1.4
	_b(p, Vector3(w, 2.5, 0.1), Vector3(0, 1.25, 0.65), BRICK.lightened(0.05))
	for x in [-1.0, 1.0]:
		_b(p, Vector3(0.12, 2.5, d), Vector3(x * (w * 0.5), 1.25, 0.0), BRICK.lightened(0.05))
	_b(p, Vector3(w - 0.3, 0.9, 0.05), Vector3(0, 1.55, -0.62), Color(0.58, 0.76, 0.84))  # the glass hatch, in a frame
	for x in [-1.0, 0.0, 1.0]:
		_b(p, Vector3(0.05, 0.95, 0.07), Vector3(x * (w * 0.5 - 0.15), 1.55, -0.63), DARK)
	_b(p, Vector3(w - 0.3, 0.18, 0.2), Vector3(0, 2.1, -0.62), t.main)  # the roll shutter, up
	for k in 8:  # a tiled roof
		_b(p, Vector3(w + 0.5, 0.08, 0.34), Vector3(0, 2.55 + k * 0.04, -0.95 + k * 0.3), TILE.lightened(0.04 * (k % 2)), Vector3(0.3, 0, 0))
	_b(p, Vector3(w + 0.5, 0.08, 0.1), Vector3(0, 3.0, 0.65), TILE.darkened(0.2))
	_b(p, Vector3(w * 0.7, 0.4, 0.06), Vector3(0, 2.4, -0.9), t.main.darkened(0.15))  # a fascia with the name
	_words(p, t.sign, Vector3(0, 2.4, -0.94), 0.0042, Color.WHITE)
	_b(p, Vector3(0.18, 0.7, 0.18), Vector3(w * 0.5 - 0.4, 3.2, 0.4), STEEL)  # a vent
	_b(p, Vector3(0.3, 0.06, 0.3), Vector3(w * 0.5 - 0.4, 3.56, 0.4), STEEL.darkened(0.2))
	_b(p, Vector3(w + 0.2, 0.08, 0.4), Vector3(0, 1.0, -0.95), Color(0.78, 0.76, 0.72))  # the bar, out in front...
	for k in 3:
		var x := (k - 1) * (w * 0.3)
		_b(p, Vector3(0.32, 0.06, 0.32), Vector3(x, 0.72, -1.5), t.main)  # ...and stools at it
		_b(p, Vector3(0.05, 0.7, 0.05), Vector3(x, 0.35, -1.5), STEEL)
	for x in [-1.0, 1.0]:  # planters at the ends, something coming up
		_b(p, Vector3(0.6, 0.45, 0.4), Vector3(x * (w * 0.5 + 0.55), 0.22, -0.2), WOOD_DARK)
		for k in 4:
			_b(p, Vector3(0.04, 0.3, 0.04), Vector3(x * (w * 0.5 + 0.55) - 0.2 + k * 0.13, 0.62, -0.2), Color(0.3, 0.55, 0.25))
			_b(p, Vector3(0.12, 0.08, 0.12), Vector3(x * (w * 0.5 + 0.55) - 0.2 + k * 0.13, 0.82, -0.2), [Color(0.95, 0.5, 0.6), Color(0.95, 0.85, 0.3)][k % 2])
	for k in 10:  # bulbs under the eaves
		_b(p, Vector3(0.08, 0.08, 0.08), Vector3(-w * 0.5 + 0.1 + k * (w - 0.2) / 9.0, 2.45 - 0.08 * absf(sin(k * 0.9)), -1.05), BULBS)
	var side := -w * 0.5 - 1.3  # a table under a parasol, beside it
	_b(p, Vector3(0.8, 0.05, 0.8), Vector3(side, 0.75, -0.8), Color(0.78, 0.76, 0.72))
	_b(p, Vector3(0.06, 2.1, 0.06), Vector3(side, 1.05, -0.8), STEEL)
	for k in 8:
		var turn := TAU * k / 8.0
		_b(p, Vector3(0.9, 0.04, 0.3), Vector3(side + cos(turn) * 0.45, 2.05 - 0.0, -0.8 + sin(turn) * 0.45), t.main if k % 2 == 0 else t.main.lightened(0.07), Vector3(0, -turn, 0.25))
	for z in [-0.2, -1.4]:
		_b(p, Vector3(0.3, 0.05, 0.3), Vector3(side, 0.45, z), WOOD)


# What it sells, on the counter and behind it, as the trade.
static func _goods(p: Kit, kind: String, t: Dictionary, w: float, tier: int) -> void:
	var top := 1.02
	match kind:
		"bakery":
			for k in 6:
				p.blob(Vector3(0.42, 0.22, 0.28), Vector3(-0.8 + (k % 4) * 0.45, top + 0.14, -0.15 - (k / 4) * 0.25), (t.goods as Color).darkened(0.05 * (k % 3)))
			for k in 3:  # flour sacks at the back
				p.blob(Vector3(0.5, 0.64, 0.4), Vector3(-w * 0.5 + 0.4 + k * 0.5, 0.33, 0.3), Color(0.95, 0.93, 0.86))
		"lemonade":
			for x in [-0.7, 0.0, 0.7]:
				_b(p, Vector3(0.3, 0.42, 0.3), Vector3(x, top + 0.24, -0.1), t.goods)
				_b(p, Vector3(0.34, 0.04, 0.34), Vector3(x, top + 0.47, -0.1), Color(0.5, 0.5, 0.52))
			for k in 5:  # glasses, lined up
				_b(p, Vector3(0.1, 0.14, 0.1), Vector3(-0.5 + k * 0.25, top + 0.1, -0.4), Color(0.95, 0.95, 0.85))
			_b(p, Vector3(0.7, 0.5, 0.5), Vector3(w * 0.5 - 0.5, 0.25, 0.25), Color(0.85, 0.85, 0.82))  # a crate of ice
		"water_stand":
			p.cylinder(0.32, 0.8, Vector3(0.0, top + 0.44, 0.2), t.main)  # a big water drum with a tap each side
			for x in [-1.0, 1.0]:
				_b(p, Vector3(0.1, 0.1, 0.3), Vector3(x * 0.3, top + 0.2, 0.0), STEEL)
				p.cylinder(0.1, 0.22, Vector3(x * 0.3, top + 0.12, -0.2), Color(0.6, 0.6, 0.64))
			for k in 4:  # bottles ready, in a crate
				p.cylinder(0.05, 0.3, Vector3(0.8 + k * 0.14, top + 0.2, -0.15), t.goods)
	if tier >= 5:  # a till, from the booth up
		_b(p, Vector3(0.34, 0.2, 0.26), Vector3(w * 0.5 - 0.35, top + 0.14, 0.05), Color(0.25, 0.27, 0.3))
