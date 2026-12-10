## VIEW PART. A stand's lockers, read from the street left to right: what goes in on the left, one to a material (a barrel for
## water, a crate for the rest), and what comes out on the right (a fridge for drinks, a cabinet for the rest). Each has a sign,
## peach for in and sage for out, and a line to or from where the stand works: a piece goes up it as a craft begins, and
## another comes down as it ends. The hero opens one to fill it, or to buy from it (Aim.locker). It only reads the model.
## In the stand's own frame (Stands): the street is -z, so from there +x is the left.
class_name Lockers
extends Node3D

## The looks that have them: where the first and second input stand (`at`) and the output (`out`), where the work takes its
## materials (`to`) and gives its goods (`from`), and how high the lines run. A look not here does it all at the counter.
const LOOKS := {
	"water_stand": {"at": [Vector3(1.75, 0, 0.5), Vector3(2.65, 0, 0.5)], "to": Vector3(0.38, 1.42, 0.04),
		"out": Vector3(-1.75, 0, 0.5), "from": Vector3(-0.45, 1.58, 0.1), "high": 1.66},
	"lemonade_stop": {"at": [Vector3(1.9, 0, 0.2), Vector3(2.8, 0, 0.2)], "to": Vector3(0.4, 1.05, -0.2),
		"out": Vector3(-1.9, 0, 0.2), "from": Vector3(-0.4, 1.05, -0.2), "high": 1.7},
	"coffee_stop": {"at": [Vector3(1.9, 0, 0.2), Vector3(2.8, 0, 0.2)], "to": Vector3(0.4, 1.05, -0.2),
		"out": Vector3(-1.9, 0, 0.2), "from": Vector3(-0.4, 1.05, -0.2), "high": 1.7},
	"bakery": {"at": [Vector3(1.75, 0, 0.5), Vector3(2.65, 0, 0.5)], "to": Vector3(0.42, 1.25, -0.2),
		"out": Vector3(-1.75, 0, 0.5), "from": Vector3(0.1, 1.05, 0.15), "high": 1.66},
	"thrift_stall": {"at": [Vector3(1.75, 0, 0.3), Vector3(2.65, 0, 0.3)], "to": Vector3(0.08, 1.05, -0.12),
		"out": Vector3(-1.75, 0, 0.3), "from": Vector3(0.3, 1.34, -0.1), "high": 1.6},
	"clothing_shop": {"at": [Vector3(1.9, 0, 0.2), Vector3(2.8, 0, 0.2)], "to": Vector3(0.4, 1.05, -0.2),
		"out": Vector3(-1.9, 0, 0.2), "from": Vector3(-0.4, 1.05, -0.2), "high": 1.7},
	"scrap_camp": {"at": [Vector3(2.4, 0, 0.3), Vector3(3.3, 0, 0.3)], "to": Vector3(0.1, 1.06, -0.1),
		"out": Vector3(-2.4, 0, 0.3), "from": Vector3(-0.1, 1.06, -0.1), "high": 1.55},
	"electronics_bench": {"at": [Vector3(2.85, 0, 0.5), Vector3(3.75, 0, 0.5)], "to": Vector3(0.18, 1.05, -0.18),
		"out": Vector3(-2.85, 0, 0.5), "from": Vector3(-0.2, 1.05, -0.1), "high": 1.7},
	"carpenter_bench": {"at": [Vector3(2.4, 0, 0.3), Vector3(3.3, 0, 0.3)], "to": Vector3(0.1, 1.06, -0.1),
		"out": Vector3(-2.4, 0, 0.3), "from": Vector3(-0.1, 1.06, -0.1), "high": 1.55},
	"trailer_workshop": {"at": [Vector3(1.9, 0, 0.2), Vector3(2.8, 0, 0.2)], "to": Vector3(0.4, 1.05, -0.2),
		"out": Vector3(-1.9, 0, 0.2), "from": Vector3(-0.4, 1.05, -0.2), "high": 1.7},
	"metal_smith": {"at": [Vector3(2.4, 0, 0.3), Vector3(3.3, 0, 0.3)], "to": Vector3(0.1, 1.06, -0.1),
		"out": Vector3(-2.4, 0, 0.3), "from": Vector3(-0.1, 1.06, -0.1), "high": 1.55},
	"refining_still": {"at": [Vector3(2.4, 0, 0.3), Vector3(3.3, 0, 0.3)], "to": Vector3(0.1, 1.06, -0.1),
		"out": Vector3(-2.4, 0, 0.3), "from": Vector3(-0.1, 1.06, -0.1), "high": 1.55},
	"fertilizer_works": {"at": [Vector3(2.4, 0, 0.3), Vector3(3.3, 0, 0.3)], "to": Vector3(0.1, 1.06, -0.1),
		"out": Vector3(-2.4, 0, 0.3), "from": Vector3(-0.1, 1.06, -0.1), "high": 1.55},
	"wire_works": {"at": [Vector3(1.9, 0, 0.2), Vector3(2.8, 0, 0.2)], "to": Vector3(0.4, 1.05, -0.2),
		"out": Vector3(-1.9, 0, 0.2), "from": Vector3(-0.4, 1.05, -0.2), "high": 1.7},
	"steelworks": {"at": [Vector3(1.9, 0, 0.2), Vector3(2.8, 0, 0.2)], "to": Vector3(0.4, 1.05, -0.2),
		"out": Vector3(-1.9, 0, 0.2), "from": Vector3(-0.4, 1.05, -0.2), "high": 1.7},
	"magnet_works": {"at": [Vector3(1.9, 0, 0.2), Vector3(2.8, 0, 0.2)], "to": Vector3(0.4, 1.05, -0.2),
		"out": Vector3(-1.9, 0, 0.2), "from": Vector3(-0.4, 1.05, -0.2), "high": 1.7},
	"motor_workshop": {"at": [Vector3(1.9, 0, 0.2), Vector3(2.8, 0, 0.2)], "to": Vector3(0.4, 1.05, -0.2),
		"out": Vector3(-1.9, 0, 0.2), "from": Vector3(-0.4, 1.05, -0.2), "high": 1.7},
	"engine_workshop": {"at": [Vector3(1.9, 0, 0.2), Vector3(2.8, 0, 0.2)], "to": Vector3(0.4, 1.05, -0.2),
		"out": Vector3(-1.9, 0, 0.2), "from": Vector3(-0.4, 1.05, -0.2), "high": 1.7},
	"compost_toilet": {"at": [Vector3(2.95, 0, -0.85), Vector3(3.85, 0, -0.85)], "to": Vector3(1.625, 1.15, -0.85),
		"out": Vector3(-2.95, 0, -0.85), "from": Vector3(1.4, 0.5, -0.85), "high": 1.45, "out_high": 0.08},  # (its goods go by a pipe along the ground, not across the door)
}
## A sorting line (the recycling center's) is the one look with a locker out for each thing it makes (`outs`: one place each,
## in the order of MachineDef.sorts), and one in, for the raw scrap: the depot is where every scrap goes, and the haulers
## fetch each sort from its own locker.
const SORTING := {"sorting_line": {"at": [Vector3(-0.9, 0, 1.1)], "outs": [Vector3(1.0, 0, 1.1), Vector3(1.9, 0, 1.1), Vector3(2.8, 0, 1.1), Vector3(3.7, 0, 1.1), Vector3(4.6, 0, 1.1)],
	"to": Vector3(2.8, 1.0, 0.0), "from": Vector3(2.8, 1.0, 0.0), "high": 1.6}}
const SIZE := Vector3(0.8, 2.2, 0.8)  # the box that is clicked
const DRAW := 0.3   # the part of a craft in which a piece is on a line, at its start going in and at its end coming out
## What is written over the output of what is not just called by its name.
const OUT_NAMES := {"cup_of_water": "purified water", "old_skateboard": "skateboards", "old_bike": "bikes",
	"old_coat": "old coats", "coat": "coats", "battery": "batteries", "flashlight": "flashlights"}
const DRINKS := ["cup_of_water", "lemonade", "coffee"]
const TINTS := {"water": Color(0.54, 0.56, 0.4), "leftovers": Color(0.74, 0.6, 0.34), "scrap": Color(0.58, 0.6, 0.65),
	"metal_scrap": Color(0.66, 0.68, 0.72), "fabric_scrap": Color(0.68, 0.62, 0.74), "electronic_scrap": Color(0.4, 0.62, 0.5), "wood_scrap": Color(0.62, 0.46, 0.3), "plastic_scrap": Color(0.9, 0.55, 0.3), "wood": Color(0.52, 0.4, 0.26), "coffee_beans": Color(0.4, 0.27, 0.2), "copper": Color(0.78, 0.46, 0.28), "copper_wire": Color(0.85, 0.52, 0.3), "steel": Color(0.5, 0.55, 0.62), "magnet": Color(0.78, 0.2, 0.2),
	"fuel": Color(0.82, 0.3, 0.2), "fertilizer": Color(0.76, 0.74, 0.6), "motor": Color(0.35, 0.5, 0.45), "engine": Color(0.3, 0.32, 0.38),
	"iron_ore": Color(0.55, 0.32, 0.26), "copper_ore": Color(0.78, 0.5, 0.3), "coal": Color(0.22, 0.22, 0.24),
	"crude_oil": Color(0.18, 0.2, 0.14), "rare_earth": Color(0.62, 0.44, 0.72), "potash": Color(0.86, 0.55, 0.5), "phosphate": Color(0.64, 0.68, 0.34), "coffee": Color(0.5, 0.34, 0.24),
	"fruit": Color(0.8, 0.45, 0.42), "cotton": Color(0.94, 0.93, 0.9), "grain": Color(0.85, 0.73, 0.44),
	"cup_of_water": Color(0.6, 0.8, 0.94), "lemonade": Color(0.94, 0.85, 0.48), "bread": Color(0.84, 0.62, 0.36),
	"grain_bread": Color(0.66, 0.46, 0.28), "old_coat": Color(0.7, 0.6, 0.56), "coat": Color(0.56, 0.66, 0.78),
	"old_skateboard": Color(0.78, 0.56, 0.5), "old_bike": Color(0.58, 0.66, 0.72), "battery": Color(0.55, 0.76, 0.6), "compost": Color(0.5, 0.38, 0.28)}
const SIGN_IN := Color(0.95, 0.77, 0.63)
const SIGN_OUT := Color(0.72, 0.85, 0.68)
const STEEL := Color(0.45, 0.47, 0.52)
const WOOD := Color(0.56, 0.44, 0.32)
const FRIDGE := Color(0.88, 0.91, 0.92)

var machine: Machine
var _parts: Array = []  # to each locker: {item, out, gauge, tall, pieces, slug, route}


## The lockers `m` has as it looks and as it makes now, inputs first, then its output: [{item, out, name, vessel, at}], none
## for most looks.
static func of(m: Machine) -> Array:
	if SORTING.has(m.look()):
		return _sorting(m, SORTING[m.look()])
	var spots: Dictionary = LOOKS.get(m.look(), {})
	if spots.is_empty():
		return []
	var out: Array = []
	var places: Array = spots.at
	var step: Vector3 = places[1] - places[0] if places.size() > 1 else Vector3(0.9, 0, 0)
	for raw in m.streams():  # (one locker, and one line, for every input stream: an alternative's too)
		var n := out.size()
		var high := float(spots.high) + 0.14 * n
		var to: Vector3 = spots.to + Vector3(-0.1 * n, 0, 0)
		out.append({"item": raw, "out": false, "name": "unfiltered water" if raw == "water" else str(raw).replace("_", " "),
			"vessel": "barrel" if raw == "water" else "crate", "at": places[n] if n < places.size() else places[0] + step * n, "work": to, "high": high})
	out.append({"item": m.item, "out": true, "name": OUT_NAMES.get(m.item, str(m.item).replace("_", " ")),
		"vessel": "fridge" if m.item in DRINKS else "cabinet", "at": spots.out, "work": spots.from, "high": float(spots.get("out_high", spots.high))})
	return out


## A sorting line's lockers: the raw scrap in, then a cabinet out for each sort.
static func _sorting(m: Machine, spots: Dictionary) -> Array:
	var out: Array = [{"item": "scrap", "out": false, "name": "raw scrap", "vessel": "crate", "at": spots.at[0], "work": spots.to, "high": float(spots.high)}]
	var kinds: Array = m.def().sorts
	for k in kinds.size():
		out.append({"item": kinds[k], "out": true, "name": str(kinds[k]).replace("_", " "), "vessel": "cabinet", "at": spots.outs[k],
			"work": spots.from, "high": float(spots.high) + 0.1 * k})
	return out


## The locker `m` takes `raw` in, or {} if it takes it at the counter.
static func for_raw(m: Machine, raw: String) -> Dictionary:
	for c in of(m):
		if not c.out and c.item == raw:
			return c
	return {}


## The locker `m` puts its goods in, or {}; a sorting line has one for each sort, so `item` says which (else the last).
static func output_of(m: Machine, item := "") -> Dictionary:
	var all := of(m)
	if item != "":
		for c in all:
			if c.out and c.item == item:
				return c
	return {} if all.is_empty() else all.back()


func setup(m: Machine) -> Lockers:
	machine = m
	name = "Lockers"
	for c in of(m):
		_parts.append(_build(c))
	show_now()
	return self


func _process(_delta: float) -> void:
	show_now()


## Draws the model as it is: how full each is, and what is on its way along its line.
func show_now() -> void:
	var on := machine.making()
	var done := machine.craft_progress
	for p in _parts:
		var store: Inventory = machine.output if p.out else machine.input
		var part := clampf(float(store.count(p.item)) / maxf(1.0, float(store.caps.get(p.item, 0))), 0.0, 1.0)
		if p.gauge != null:
			var tall: float = p.tall * maxf(0.04, part)
			p.gauge.visible = part > 0.0
			p.gauge.scale.y = tall
			p.gauge.position.y = 0.16 + tall * 0.5
		for k in p.pieces.size():
			p.pieces[k].visible = k < ceili(part * p.pieces.size() - 0.001)
		var along: float = (done - (1.0 - DRAW)) / DRAW if p.out else done / DRAW
		p.slug.visible = on and along >= 0.0 and along < 1.0
		p.slug.position = _along(p.route, along)


## Is any of `item` to be seen in its locker?
func shows(item: String) -> bool:
	return _parts.any(func(p): return p.item == item and (p.gauge.visible if p.gauge != null else p.pieces.any(func(n): return n.visible)))


func _build(c: Dictionary) -> Dictionary:
	var at: Vector3 = c.at
	var tint: Color = TINTS.get(c.item, STEEL)
	var pieces: Array = []
	var gauge: MeshInstance3D = null
	var height := 1.4
	if c.out:
		_cabinet(at, height, c.vessel == "fridge", c.item, tint, pieces)
	else:
		var barrel: bool = c.vessel == "barrel"
		height = 1.1 if barrel else 0.9
		if barrel:
			Look.cylinder(self, 0.32, height, at + Vector3(0, height * 0.5, 0), Color(0.5, 0.56, 0.5))
			for y in [0.08, height - 0.08]:
				Look.cylinder(self, 0.335, 0.05, at + Vector3(0, y, 0), STEEL)
		else:
			Look.box(self, Vector3(0.62, height, 0.58), at + Vector3(0, height * 0.5, 0), WOOD)
			for y in [0.06, height - 0.04]:
				Look.box(self, Vector3(0.66, 0.07, 0.62), at + Vector3(0, y, 0), WOOD.darkened(0.25))
			for k in 5:  # what is heaped in it, showing over the rim
				pieces.append(Look.box(self, Vector3(0.22, 0.12, 0.2), at + Vector3(-0.16 + (k % 3) * 0.16, height + 0.04 + (k / 3) * 0.09, -0.08 + (k % 2) * 0.16),
					tint.darkened(0.08 * (k % 3)), Vector3(0.12 * (k % 3), 0.8 * k, 0.1 * (k % 2))))
		var front := -0.31 if barrel else -0.3
		Look.box(self, Vector3(0.14, height - 0.3, 0.04), at + Vector3(0, 0.16 + (height - 0.36) * 0.5, front), Color(0.14, 0.15, 0.17))
		gauge = _lit(Vector3(0.09, 1.0, 0.02), at + Vector3(0, 0, front - 0.025), tint)
	_sign(at + Vector3(0, 1.98, 0), str(c.name).to_upper().replace(" ", "\n"), SIGN_OUT if c.out else SIGN_IN, height)
	var work: Vector3 = c.work
	var high: float = c.high
	var top := at + Vector3(0, minf(height, high), 0)  # (a line along the ground goes into the foot)
	var route: Array = [top, Vector3(at.x, high, at.z), Vector3(work.x, high, at.z), Vector3(work.x, high, work.z), work]
	if c.out:
		route.reverse()  # (from the work to the locker)
	for i in route.size() - 1:
		var a: Vector3 = route[i]
		var b: Vector3 = route[i + 1]
		Look.box(self, (b - a).abs() + Vector3.ONE * 0.05, (a + b) * 0.5, Color(0.24, 0.26, 0.28))
	var shape := BoxShape3D.new()
	shape.size = SIZE
	var pick := Look.pick_area(self, shape, at + Vector3(0, SIZE.y * 0.5, 0), MachineView.LAYER_MACHINE, "drone_uid", machine.owner)  # (the gun takes it for the stand)
	pick.set_meta("locker", machine)
	pick.set_meta("locker_item", c.item)
	pick.set_meta("locker_out", c.out)
	return {"item": c.item, "out": c.out, "gauge": gauge, "tall": height - 0.36, "pieces": pieces, "slug": _lit(Vector3.ONE * 0.11, route[0], tint), "route": route}


# An open-fronted cabinet of three shelves, what is for sale stood on them; a fridge is white with a glass door.
func _cabinet(at: Vector3, height: float, fridge: bool, item: String, tint: Color, pieces: Array) -> void:
	var shell := FRIDGE if fridge else WOOD
	Look.box(self, Vector3(0.68, height, 0.06), at + Vector3(0, height * 0.5, 0.26), shell.darkened(0.12))
	for side in [-1.0, 1.0]:
		Look.box(self, Vector3(0.05, height, 0.54), at + Vector3(side * 0.34, height * 0.5, 0), shell)
	for y in [0.06, 0.48, 0.9, height]:
		Look.box(self, Vector3(0.72, 0.06, 0.58), at + Vector3(0, y, 0), shell.darkened(0.06))
	for k in 9:  # the bottom shelf filled first
		var on := at + Vector3(0.2 - (k % 3) * 0.2, 0.09 + (k / 3) * 0.42, -0.06)
		var shade := tint.darkened(0.05 * (k % 3))
		if item in DRINKS or item == "battery":
			pieces.append(Look.cylinder(self, 0.065, 0.22, on + Vector3(0, 0.11, 0), shade))
		elif item in ["bread", "grain_bread"]:
			pieces.append(Look.blob(self, Vector3(0.18, 0.15, 0.3), on + Vector3(0, 0.08, 0), shade))
		else:
			pieces.append(Look.box(self, Vector3(0.16, 0.2, 0.3), on + Vector3(0, 0.1, 0), shade))
	if fridge:
		var door := Look.box(self, Vector3(0.66, height - 0.1, 0.02), at + Vector3(0, height * 0.5, -0.28), Color.WHITE)
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color = Color(0.78, 0.9, 1.0, 0.2)
		glass.roughness = 0.1
		door.material_override = glass
		Look.box(self, Vector3(0.04, 0.4, 0.05), at + Vector3(-0.27, 0.85, -0.31), STEEL)  # its handle


# A box lit by nothing: a gauge, and a piece on its way.
func _lit(size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var b := Look.box(self, size, at, colour)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = colour
	b.material_override = paint
	return b


# The point `part` of the way along `route`.
func _along(route: Array, part: float) -> Vector3:
	var at := clampf(part, 0.0, 1.0) * (route.size() - 1)
	var i := mini(int(at), route.size() - 2)
	return (route[i] as Vector3).lerp(route[i + 1], at - i)


# The board on a post over a locker, read from either side.
func _sign(at: Vector3, text: String, board: Color, foot: float) -> void:
	var post := at.y - 0.2 - foot  # (up to the foot of the board)
	Look.box(self, Vector3(0.05, post, 0.05), Vector3(at.x, foot + post * 0.5, at.z), Color(0.45, 0.33, 0.24))
	Look.box(self, Vector3(0.82, 0.4, 0.04), at, board)
	for face in [-1.0, 1.0]:
		var words := Look.label3d(self, text, at + Vector3(0, 0, face * 0.03), 40 if "\n" in text or text.length() > 9 else 54)
		words.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		words.no_depth_test = false
		words.fixed_size = false
		words.pixel_size = 0.0027
		words.modulate = Look.INK
		words.outline_size = 0
		words.rotation.y = 0.0 if face > 0.0 else PI
