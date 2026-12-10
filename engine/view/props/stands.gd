## VIEW PART. The first three tiers of each trade's stand (what it looks like before it climbs to a committed stall: TierLooks),
## one silhouette and one palette each, so what a stand does reads from across the street: the water seller's pale blue
## pitched canvas and cooler jug, the baker's brick oven and chimney, the thrift seller's lavender canopy and washing line, the
## camp's lean-to tarp over tyres and a drum, the repairer's pegboard, mast and glowing screen. Drawn into a Kit (one mesh),
## in the stand's own frame: the street is -z, about 2.2 m across and 1.5 deep, as MachineView's stall always was.
class_name Stands
extends RefCounted

const KINDS := ["water_stand", "bakery", "thrift_stall", "scrap_camp", "electronics_bench", "carpenter_bench"]
const WOOD := Color(0.45, 0.33, 0.24)
const STEEL := Color(0.32, 0.33, 0.36)

## A trade's sign board's words, and its colours: main (the cloth and paint), trim, board.
const TRADES := {
	"water_stand": {"words": "WATER", "main": Color(0.6, 0.74, 0.84), "trim": Color(0.94, 0.94, 0.92), "board": Color(0.34, 0.47, 0.6)},
	"bakery": {"words": "BREAD", "main": Color(0.8, 0.58, 0.5), "trim": Color(0.94, 0.9, 0.82), "board": Color(0.58, 0.39, 0.32)},
	"thrift_stall": {"words": "THRIFT", "main": Color(0.7, 0.63, 0.75), "trim": Color(0.9, 0.84, 0.66), "board": Color(0.46, 0.39, 0.52)},
	"scrap_camp": {"words": "SCRAP", "main": Color(0.54, 0.6, 0.5), "trim": Color(0.66, 0.46, 0.34), "board": Color(0.34, 0.35, 0.32)},
	"electronics_bench": {"words": "REPAIR", "main": Color(0.45, 0.6, 0.68), "trim": Color(0.68, 0.88, 0.9), "board": Color(0.22, 0.28, 0.35)},
	"carpenter_bench": {"words": "TIMBER", "main": Color(0.62, 0.44, 0.28), "trim": Color(0.86, 0.72, 0.5), "board": Color(0.36, 0.26, 0.18)},
}


static func has(kind: String) -> bool:
	return kind in KINDS


## Draws trade `kind`'s stand into `k`. `goods` true puts the still display on it (a view with nothing to follow); false
## leaves that to the stand's works (StandWorks).
static func build(k: Kit, kind: String, goods := true) -> void:
	match kind:
		"water_stand":
			_water(k, goods)
		"bakery":
			_bakery(k, goods)
		"thrift_stall":
			_thrift(k, goods)
		"scrap_camp":
			_camp(k)
		"electronics_bench":
			_bench(k, goods)
		"carpenter_bench":
			_carpenter(k, goods)
	_sign(k, kind)


# The board on the roof that says what the stand does.
static func _sign(k: Kit, kind: String) -> void:
	var t: Dictionary = TRADES[kind]
	var up := 2.7
	if kind == "scrap_camp":
		up = 2.45
	elif kind == "water_stand":
		up = 3.0  # (over the canvas's ridge)
	elif kind == "carpenter_bench":
		up = 2.95  # (over the shingled ridge)
	k.box(Vector3(1.3, 0.32, 0.05), Vector3(0, up, -0.3), t.board)
	k.box(Vector3(1.38, 0.04, 0.07), Vector3(0, up + 0.18, -0.3), t.trim)
	k.box(Vector3(0.05, 0.3, 0.05), Vector3(-0.5, up - 0.28, -0.3), WOOD.darkened(0.2))
	k.box(Vector3(0.05, 0.3, 0.05), Vector3(0.5, up - 0.28, -0.3), WOOD.darkened(0.2))
	Kit.words(k, t.words, Vector3(0, up, -0.34), 0.0036, Color(0.98, 0.96, 0.9))


static func _counter(k: Kit, body: Color, top: Color, width := 2.2) -> void:
	k.box(Vector3(width, 0.95, 0.9), Vector3(0, 0.48, 0), body)
	k.box(Vector3(width + 0.1, 0.06, 1.0), Vector3(0, 0.98, 0), top)


static func _posts(k: Kit, height: float, col := WOOD.darkened(0.1), x := 1.05, z := -0.5) -> void:
	for side in [-1.0, 1.0]:
		k.box(Vector3(0.12, height, 0.12), Vector3(side * x, height * 0.5, z), col)


# Water: a white painted counter with a blue stripe, a pitched pale blue canvas (a tent's silhouette, not a flat awning),
# a big cooler jug upside down on a stand with a tap, and a pyramid of cups.
static func _water(k: Kit, goods: bool) -> void:
	var t: Dictionary = TRADES.water_stand
	_counter(k, t.trim.darkened(0.04), t.main.lightened(0.3))
	k.box(Vector3(2.22, 0.18, 0.92), Vector3(0, 0.2, 0), t.main)
	_posts(k, 2.2, t.trim.darkened(0.12))
	for side in [-1.0, 1.0]:  # the canvas: two slopes up to a ridge
		for n in 6:
			var col: Color = t.main if n % 2 == 0 else t.main.lightened(0.07)
			k.box(Vector3(0.38, 0.05, 0.85), Vector3(-0.95 + n * 0.38, 2.34, -0.5 + side * 0.4) , col, Vector3(-side * 0.5, 0, 0))
	k.box(Vector3(2.3, 0.06, 0.06), Vector3(0, 2.52, -0.5), t.trim.darkened(0.15))
	if not goods:
		return  # (the still and its cups move: WaterWorks)
	k.cylinder(0.3, 0.7, Vector3(-0.5, 1.45, 0.0), Color(0.62, 0.8, 0.92))  # the cooler jug
	k.cylinder(0.12, 0.2, Vector3(-0.5, 1.9, 0.0), Color(0.62, 0.8, 0.92).darkened(0.1))
	k.box(Vector3(0.1, 0.1, 0.16), Vector3(-0.5, 1.15, -0.28), STEEL)  # its tap
	for row in 3:  # cups, pyramid
		for n in 3 - row:
			k.cylinder(0.07, 0.12, Vector3(0.5 + (n - (2 - row) * 0.5) * 0.17, 1.07 + row * 0.12, -0.05), t.trim)
	k.box(Vector3(0.5, 0.05, 0.3), Vector3(0.4, 1.03, 0.2), t.main.darkened(0.1))


# Bread: a brick oven behind the counter with a glowing mouth, a dome and a tall chimney through the awning; a soft terracotta
# awning with a cream valance, a tiled counter.
static func _bakery(k: Kit, goods: bool) -> void:
	var t: Dictionary = TRADES.bakery
	var brick := Color(0.62, 0.3, 0.24)
	_counter(k, t.trim, t.board)
	for n in 6:
		k.box(Vector3(0.38, 0.4, 0.04), Vector3(-0.95 + n * 0.38, 0.5, -0.46), Color(0.9, 0.82, 0.66) if n % 2 == 0 else t.trim.darkened(0.08))
	_posts(k, 2.2)
	for n in 6:
		k.box(Vector3(0.38, 0.06, 1.5), Vector3(-0.95 + n * 0.38, 2.28, -0.1), t.main if n % 2 == 0 else t.main.lightened(0.07), Vector3(0.18, 0, 0))
		k.box(Vector3(0.38, 0.12, 0.05), Vector3(-0.95 + n * 0.38, 2.12, -0.83), t.trim)  # the valance
	k.box(Vector3(1.0, 1.5, 0.6), Vector3(0.7, 0.75, 0.85), brick)  # the oven
	k.blob(Vector3(1.0, 0.7, 0.6), Vector3(0.7, 1.55, 0.85), brick.darkened(0.15))
	k.box(Vector3(0.56, 0.44, 0.04), Vector3(0.7, 1.3, 0.54), Color(0.2, 0.15, 0.12))  # the mouth, above the counter, glowing
	if goods:
		k.box(Vector3(0.44, 0.32, 0.05), Vector3(0.7, 1.3, 0.52), Color(1.0, 0.62, 0.2))
	k.cylinder(0.12, 1.2, Vector3(0.95, 2.6, 0.9), brick.darkened(0.25))  # the chimney
	k.cylinder(0.15, 0.08, Vector3(0.95, 3.22, 0.9), Color(0.3, 0.26, 0.24))
	if goods:
		k.blob(Vector3(0.4, 0.22, 0.28), Vector3(-0.5, 1.08, 0), Color(0.84, 0.6, 0.3))


# Thrift: a lavender canopy, coats on a rail under it and a line of washing, boxes of folded clothes on
# a plain trestle table, and a round mirror leaning on it.
static func _thrift(k: Kit, goods: bool) -> void:
	var t: Dictionary = TRADES.thrift_stall
	var patches := [Color(0.78, 0.6, 0.62), Color(0.58, 0.68, 0.73), Color(0.84, 0.77, 0.6), Color(0.68, 0.62, 0.74), Color(0.62, 0.71, 0.61)]
	k.box(Vector3(2.2, 0.06, 0.9), Vector3(0, 0.92, 0), Color(0.62, 0.5, 0.36))
	for side in [-1.0, 1.0]:
		k.box(Vector3(0.08, 0.9, 0.08), Vector3(side * 1.0, 0.45, 0.35), WOOD)
		k.box(Vector3(0.08, 0.9, 0.08), Vector3(side * 1.0, 0.45, -0.35), WOOD)
	_posts(k, 2.2, WOOD)
	for n in 6:
		k.box(Vector3(0.38, 0.05, 1.5), Vector3(-0.95 + n * 0.38, 2.28, -0.1), t.main if n % 2 == 0 else t.main.lightened(0.07), Vector3(0.1, 0, 0))
	k.box(Vector3(2.2, 0.04, 0.04), Vector3(0, 1.85, -0.5), STEEL)  # the rail across the front
	for n in 7 if goods else 0:
		var cloth: Color = patches[(n * 3 + 1) % 5]
		k.box(Vector3(0.22, 0.6 + 0.1 * (n % 3), 0.08), Vector3(-0.9 + n * 0.3, 1.5 - 0.05 * (n % 3), -0.5), cloth.darkened(0.06 * (n % 2)))
	for n in 3 if goods else 0:  # folded stacks on the table
		k.box(Vector3(0.45, 0.1 + 0.07 * n, 0.35), Vector3(-0.6 + n * 0.55, 1.0 + (0.1 + 0.07 * n) * 0.5, 0.05), patches[(n + 2) % 5])
	k.cylinder(0.3, 0.05, Vector3(0.95, 1.3, 0.55), Color(0.85, 0.9, 0.92), Vector3(PI / 2.0 - 0.25, 0, 0))  # the mirror
	k.box(Vector3(0.7, 0.05, 0.05), Vector3(0, 2.05, 0.5), t.trim)


# Scrap: a tarp lean-to, low in front and high behind, a pallet for a counter, a stack of tyres, a rusty drum with a glow, and
# a pile of planks.
static func _camp(k: Kit) -> void:
	var t: Dictionary = TRADES.scrap_camp
	k.box(Vector3(2.2, 0.15, 0.9), Vector3(0, 0.1, 0), WOOD.darkened(0.2))  # a pallet on blocks
	for n in 5:
		k.box(Vector3(2.2, 0.06, 0.16), Vector3(0, 0.82, -0.36 + n * 0.18), Color(0.56, 0.45, 0.32).darkened(0.05 * n))
	for side in [-1.0, 1.0]:
		k.box(Vector3(0.1, 0.82, 0.8), Vector3(side * 1.0, 0.4, 0), Color(0.45, 0.4, 0.34))
		k.box(Vector3(0.09, 1.7, 0.09), Vector3(side * 1.2, 0.85, -0.6), STEEL)
		k.box(Vector3(0.09, 2.5, 0.09), Vector3(side * 1.2, 1.25, 0.7), STEEL)
	k.box(Vector3(2.7, 0.05, 1.7), Vector3(0, 2.0, 0.05), t.main, Vector3(-0.45, 0, 0))  # the tarp, sloping up and back
	for n in 5:
		k.box(Vector3(0.08, 0.04, 1.7), Vector3(-1.0 + n * 0.5, 2.03, 0.05), t.main.darkened(0.12), Vector3(-0.45, 0, 0))
	for n in 3:  # the tyres
		k.cylinder(0.34, 0.2, Vector3(-1.5, 0.13 + n * 0.2, -0.35), Color(0.14, 0.14, 0.15), Vector3(0, 0, 0))
		k.cylinder(0.14, 0.22, Vector3(-1.5, 0.13 + n * 0.2, -0.35), Color(0.5, 0.5, 0.52))
	k.cylinder(0.27, 0.85, Vector3(1.5, 0.43, -0.3), t.trim)  # the drum
	k.cylinder(0.24, 0.05, Vector3(1.5, 0.87, -0.3), Color(1.0, 0.55, 0.15))  # its fire
	for n in 4:  # planks leaning
		k.box(Vector3(0.14, 1.3, 0.04), Vector3(1.5 + n * 0.12, 0.65, 0.6), WOOD.lightened(0.05 * n), Vector3(-0.2, 0, 0.05 * n))


# The carpenter's: a plank workbench with a vise at one end, under a pitched roof of timber shingles, a saw and a mallet on a rack
# behind, planks leaning at one corner and a sawhorse with a board across it at the other, shavings on the ground.
static func _carpenter(k: Kit, goods: bool) -> void:
	var t: Dictionary = TRADES.carpenter_bench
	_counter(k, t.main.darkened(0.1), t.trim)
	k.box(Vector3(0.22, 0.18, 0.3), Vector3(-0.95, 1.1, 0.0), STEEL)  # the vise
	k.box(Vector3(0.1, 0.06, 0.34), Vector3(-1.1, 1.14, 0.0), STEEL.lightened(0.15))
	_posts(k, 2.2, WOOD)
	for side in [-1.0, 1.0]:  # the roof: two slopes of shingles up to a ridge
		for n in 5:
			var shade: Color = t.main.lightened(0.05 * (n % 3))
			k.box(Vector3(2.5, 0.05, 0.28), Vector3(0, 2.1 + (4 - n) * 0.07 + 0.0, -0.5 + side * (0.12 + n * 0.17)), shade, Vector3(-side * 0.42, 0, 0))
	k.box(Vector3(2.6, 0.07, 0.07), Vector3(0, 2.58, -0.5), t.board)
	k.box(Vector3(2.2, 1.0, 0.05), Vector3(0, 1.6, 0.62), t.board.lightened(0.08))  # the back wall, boards
	for n in 5:
		k.box(Vector3(2.2, 0.03, 0.02), Vector3(0, 1.2 + n * 0.2, 0.58), t.board.darkened(0.15))
	if goods:
		k.box(Vector3(0.7, 0.04, 0.2), Vector3(0.45, 1.05, 0.0), t.trim.lightened(0.08))  # a plank on the bench
		k.box(Vector3(0.36, 0.1, 0.1), Vector3(-0.3, 1.09, 0.05), t.main.darkened(0.3))  # a plane
		k.box(Vector3(0.5, 0.03, 0.05), Vector3(0.0, 1.9, 0.56), Color(0.78, 0.8, 0.82))  # a saw on the wall
		k.box(Vector3(0.14, 0.06, 0.06), Vector3(0.5, 1.9, 0.56), t.board.darkened(0.2))
	for n in 5:  # planks leaning at the corner
		k.box(Vector3(0.16, 1.4 - 0.05 * n, 0.04), Vector3(1.3 + n * 0.07, 0.7, 0.45 - n * 0.02), t.trim.darkened(0.04 * n), Vector3(-0.22, 0, 0.04 * n))
	for side in [-1.0, 1.0]:  # a sawhorse at the other corner, a board across it
		k.box(Vector3(0.06, 0.7, 0.06), Vector3(-1.5 + side * 0.25, 0.35, 0.1), WOOD, Vector3(0, 0, side * 0.2))
	k.box(Vector3(0.7, 0.05, 0.06), Vector3(-1.5, 0.72, 0.1), WOOD.darkened(0.1))
	k.box(Vector3(0.9, 0.04, 0.22), Vector3(-1.5, 0.77, 0.1), t.trim)
	for n in 4:  # shavings
		k.box(Vector3(0.1, 0.01, 0.06), Vector3(-0.2 + n * 0.3, 0.02, -0.7 + (n % 2) * 0.1), t.trim.lightened(0.1), Vector3(0, 0.6 * n, 0))


# The repairer's bench: a grey-blue bench under a flat roof with a lamp, a pegboard back wall hung with tools, a screen glowing
# on the counter, a tall mast and dish at the corner, and a coil of cable.
static func _bench(k: Kit, goods: bool) -> void:
	var t: Dictionary = TRADES.electronics_bench
	_counter(k, Color(0.42, 0.48, 0.52), Color(0.25, 0.28, 0.32))
	_posts(k, 2.2, STEEL)
	k.box(Vector3(2.4, 0.08, 1.4), Vector3(0, 2.28, -0.05), STEEL.darkened(0.2))
	k.box(Vector3(2.3, 0.04, 0.04), Vector3(0, 2.2, -0.76), t.main)
	k.box(Vector3(2.2, 1.3, 0.06), Vector3(0, 1.65, 0.62), t.board.lightened(0.1))  # the pegboard
	for n in 8:
		var tool := Color(0.8, 0.8, 0.82) if n % 3 else Color(0.9, 0.7, 0.2)
		k.box(Vector3(0.05, 0.3 + 0.05 * (n % 3), 0.04), Vector3(-0.95 + n * 0.27, 1.75 - 0.03 * (n % 2), 0.58), tool)
	if goods:
		k.box(Vector3(0.5, 0.42, 0.4), Vector3(-0.5, 1.22, 0.05), Color(0.7, 0.68, 0.62))  # a screen
		k.box(Vector3(0.38, 0.28, 0.04), Vector3(-0.5, 1.24, -0.16), t.trim)
		k.box(Vector3(0.4, 0.14, 0.3), Vector3(0.45, 1.08, 0.05), Color(0.2, 0.22, 0.26))  # a board of chips
		k.box(Vector3(0.1, 0.03, 0.1), Vector3(0.52, 1.17, 0.05), t.trim)
	k.cylinder(0.04, 2.6, Vector3(1.3, 1.3, 0.3), Color(0.7, 0.72, 0.75))  # the mast, with a dish on it
	k.blob(Vector3(0.6, 0.25, 0.6), Vector3(1.3, 2.4, 0.3), Color(0.85, 0.87, 0.9))
	k.cylinder(0.12, 0.08, Vector3(1.0, 1.04, 0.3), Color(0.1, 0.1, 0.1), Vector3(PI / 2.0, 0, 0))  # a coil of cable
