## VIEW. Draws one Machine as a street stand (or a tent) with a price board. A machine that is not
## working is shown wrecked: tipped over or collapsed. It only reads the model.
class_name MachineView
extends Node3D

const TENT := preload("res://assets/models/tent.glb")
const LAYER_MACHINE := 8

var machine: Machine
var world: World
var _prop: Node3D
var _extras: Node3D  # what stands beside the prop: the hostel's board
var _body: StaticBody3D  # what the hero bumps into (the machine's footprint)
var _look := ""      # the look the prop was built for (Machine.look: it changes with the level)
var _raws: Array = []  # what it made from when built (its lockers: Lockers)
var _made := ""      # and what the machine was making then (a camp turned to bikes shows them)
var _tents_drawn := 0  # a tent city: how many tents it was drawn with
var _pitched := 0      # and how many pitched round a ring
var _board: Label3D
var _garden: Node3D  # a wasteman's flowers and petals (_spruce)
var _clock := 0.0
var _up := 0.0  # 0 wrecked .. 1 standing
var _grown := 1.0  # how much bigger it has got, with its level
var _loaves: Array[MeshInstance3D] = []  # bakery: the bread on the counter
var _sacks: Array[MeshInstance3D] = []   # bakery: the flour in the back
var _heap: MeshInstance3D  # farm: the compost it has in
var _halo: AuraView  # the gold glow round a business whose new level waits on the player's choice


func setup(m: Machine, w: World, facing: float) -> MachineView:
	machine = m
	world = w
	position = Ground.at(m.pos)
	rotation.y = facing
	_board = Look.label3d(self, "", Vector3(0, 3.2 if m.def().sorts.is_empty() else 4.4, 0), 30, 15.0)  # (a sorting line's sign over the kiosk's)
	_halo = AuraView.new()
	_halo.scale = Vector3(2.2, 1.35, 2.2)  # (wide and tall enough to take in a stall)
	_halo.position.y = 1.7
	add_child(_halo)
	_build_prop()
	if m.def().port != Vector2.ZERO:
		_build_port()
	if m.def().pedal != Vector2.ZERO:
		_build_pedal()
	if m.def().area.has("pretty"):
		_spruce()
	if m.residence != null:
		MarketView.dress(self, m, w)
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 2.4, 2.4)
	var pick := Look.pick_area(self, box, Vector3(0, 1.2, 0), LAYER_MACHINE, "drone_uid", m.owner)
	pick.set_meta("machine", m)
	_up = 1.0 if m.working else 0.0
	_grown = _size_for(m.level)
	_apply_pose()
	_refresh_board()
	return self


## The charging post beside it (Machine.port_pos): a yellow socket on a short pole, a bolt over it.
func _build_port() -> void:
	var off := machine.port_pos() - machine.pos
	PowerPost.build(self, Vector3(off.x, 0.0, off.y).rotated(Vector3.UP, -rotation.y))


## The wasteman's outhouse: a plank hut with a pitched roof and a crescent on its door, planters either side, bunting strung
## between two poles, a heap of compost behind. (What he plants round about is `_spruce`.)
func _outhouse() -> void:
	var wood := Color(0.55, 0.4, 0.28)
	Look.box(_prop, Vector3(1.3, 2.1, 1.3), Vector3(0, 1.05, 0.5), wood)
	Look.box(_prop, Vector3(1.0, 0.04, 1.5), Vector3(-0.5, 2.3, 0.5), Color(0.4, 0.3, 0.22), Vector3(0, 0, 0.55))
	Look.box(_prop, Vector3(1.0, 0.04, 1.5), Vector3(0.5, 2.3, 0.5), Color(0.4, 0.3, 0.22), Vector3(0, 0, -0.55))
	Look.box(_prop, Vector3(0.7, 1.7, 0.05), Vector3(0, 0.95, -0.16), wood.darkened(0.25))  # the door, and on it a crescent
	Look.box(_prop, Vector3(0.18, 0.18, 0.02), Vector3(0, 1.6, -0.2), Color(0.95, 0.85, 0.35))
	Look.box(_prop, Vector3(0.12, 0.12, 0.03), Vector3(0.05, 1.62, -0.215), wood.darkened(0.25))
	for x in [-1.5, 1.5]:  # planters with something already coming up in them
		Look.box(_prop, Vector3(0.9, 0.4, 0.4), Vector3(x, 0.2, -0.3), Color(0.45, 0.33, 0.24))
		Look.box(_prop, Vector3(0.8, 0.08, 0.3), Vector3(x, 0.43, -0.3), Color(0.22, 0.14, 0.1))
		for k in 4:
			Look.box(_prop, Vector3(0.04, 0.3, 0.04), Vector3(x - 0.3 + k * 0.2, 0.6, -0.3), Color(0.3, 0.55, 0.25))
			Look.box(_prop, Vector3(0.13, 0.07, 0.13), Vector3(x - 0.3 + k * 0.2, 0.78, -0.3), FLOWERS[(k + int(x)) % FLOWERS.size()])
	Look.box(_prop, Vector3(1.3, 0.5, 0.9), Vector3(0.2, 0.25, 1.7), Color(0.28, 0.2, 0.12))  # the heap
	Look.box(_prop, Vector3(0.9, 0.35, 0.6), Vector3(0.1, 0.62, 1.7), Color(0.34, 0.25, 0.15))
	for x in [-2.4, 2.4]:  # bunting
		Look.box(_prop, Vector3(0.06, 2.5, 0.06), Vector3(x, 1.25, -0.9), Color(0.4, 0.3, 0.22))
	Look.box(_prop, Vector3(4.8, 0.02, 0.02), Vector3(0, 2.4, -0.9), Color(0.85, 0.82, 0.7))
	for k in 9:
		Look.box(_prop, Vector3(0.22, 0.28, 0.01), Vector3(-2.0 + k * 0.5, 2.25, -0.9), Color(0.9, 0.86, 0.76) if k % 2 == 0 else Color(0.68, 0.74, 0.62), Vector3(0, 0, PI / 4.0))


const FLOWERS := [Color(0.88, 0.7, 0.72), Color(0.92, 0.85, 0.64), Color(0.93, 0.92, 0.88), Color(0.74, 0.7, 0.82), Color(0.9, 0.75, 0.63)]


## What a working wasteman does to the street (Areas: MachineDef.area "pretty"): flowers and shrubs scattered across his area,
## clear of the walls and the stands, the same every time, and petals drifting over it. The model says where and how far; this
## only dresses it. It shows while he works and goes when his toilet is wrecked.
func _spruce() -> void:
	var radius: float = machine.def().area.pretty.radius
	var dice := RandomNumberGenerator.new()
	dice.seed = machine.uid.hash()
	_garden = Node3D.new()
	add_child(_garden)
	var ground := Ground.at(machine.pos).y
	var made := 0
	for tries in 400:
		if made >= 64:
			break
		var at := machine.pos + Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * radius * 0.9
		if at.distance_to(machine.pos) < 2.6 or world.nav.blocked(machine.zone, at) or world.nav.blocked(machine.zone, at + Vector2(0.4, 0.4)):
			continue
		var there := Ground.at(at)
		var place := Vector3(at.x - machine.pos.x, there.y - ground, at.y - machine.pos.y).rotated(Vector3.UP, -rotation.y)
		if dice.randf() < 0.3:  # a shrub
			Look.box(_garden, Vector3(0.5, 0.35, 0.5), place + Vector3(0, 0.17, 0), Color(0.25, 0.5, 0.22), Vector3(0, dice.randf() * 3.0, 0))
			Look.box(_garden, Vector3(0.34, 0.3, 0.34), place + Vector3(0, 0.45, 0), Color(0.32, 0.6, 0.27), Vector3(0, dice.randf() * 3.0, 0))
		else:
			Look.box(_garden, Vector3(0.03, 0.28, 0.03), place + Vector3(0, 0.14, 0), Color(0.3, 0.55, 0.25))
			Look.box(_garden, Vector3(0.14, 0.07, 0.14), place + Vector3(0, 0.3, 0), FLOWERS[dice.randi_range(0, FLOWERS.size() - 1)], Vector3(0, dice.randf() * 3.0, 0))
		made += 1
	var petals := GPUParticles3D.new()  # (drifting up off the flower beds)
	petals.amount = 36
	petals.lifetime = 8.0
	petals.visibility_aabb = AABB(Vector3(-radius, -1, -radius), Vector3(radius * 2.0, 8, radius * 2.0))
	petals.position = Vector3(0, 0.4, 0)
	var flow := ParticleProcessMaterial.new()
	flow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	flow.emission_box_extents = Vector3(radius * 0.5, 0.2, radius * 0.5)
	flow.direction = Vector3(0, 1, 0)
	flow.spread = 35.0
	flow.initial_velocity_min = 0.15
	flow.initial_velocity_max = 0.5
	flow.gravity = Vector3(0.05, 0.02, 0.0)
	flow.color = Color(1.0, 0.72, 0.8)
	flow.hue_variation_min = -0.05
	flow.hue_variation_max = 0.1
	flow.scale_min = 0.6
	flow.scale_max = 1.2
	petals.process_material = flow
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	paint.vertex_color_use_as_albedo = true
	quad.material = paint
	petals.draw_pass_1 = quad
	_garden.add_child(petals)


## The pedal machine beside it (Machine.pedal_pos): an old bike on a stand with a dynamo at its back wheel, and a sign.
func _build_pedal() -> void:
	var off := machine.pedal_pos() - machine.pos
	var stand := Node3D.new()
	stand.position = Vector3(off.x, 0.0, off.y).rotated(Vector3.UP, -rotation.y)
	add_child(stand)
	BinsView.old_bike(stand, Vector3(0, 0.4, 0), Vector3(PI / 2.0, PI / 2.0, 0))
	for z in [-0.5, 0.5]:  # the stand lifting the back wheel off the ground, and the front one's block
		Look.box(stand, Vector3(0.5, 0.08, 0.06), Vector3(0, 0.06, z), Color(0.3, 0.32, 0.36))
	Look.box(stand, Vector3(0.16, 0.16, 0.16), Vector3(0, 0.3, 0.52), Color(0.2, 0.2, 0.24))  # the dynamo on the rear wheel
	Look.box(stand, Vector3(0.05, 0.05, 0.5), Vector3(0.12, 0.08, 0.75), Color(0.15, 0.15, 0.18))  # (and its lead to the bench)
	Look.label3d(stand, "PEDAL", Vector3(0, 1.5, 0), 24, 10.0)


## Builds the machine's look; again when it changes (it reached a level: see Levels).
func _build_prop() -> void:
	for n in [_prop, _extras, _body]:
		if n != null:
			remove_child(n)
			n.queue_free()
	_body = Look.solid_body(self, machine.solid())  # (a tent's ground grows with its modules)
	var home := machine.residence
	if home != null:
		_board.position = Vector3(maxf(0.0, home.row_length() - Residence.TENT_WIDTH) * home.wing * 0.5, 3.2, 0)
	_loaves.clear()
	_sacks.clear()
	_heap = null
	_look = machine.look()
	_made = machine.item
	_raws = machine.streams()
	name = "Machine_%s" % machine.kind
	_prop = Node3D.new()
	add_child(_prop)
	_extras = Node3D.new()  # (beside the prop, so they do not tip or sag with it)
	add_child(_extras)
	if TierLooks.has(_look):  # a committed stall, a truck: tiers 4 to 9 (TierLooks)
		TierLooks.build(_prop, _look)
		return
	match _look:
		"tent", "hostel":
			_tent_modules()
			if _look == "hostel":
				_hostel_sign()
		"water_stand":
			_stand()
		"bike_shop", "skate_shop":
			_shop_counter()
		"thrift_stall":
			_stand()
		"clothing_shop":
			_kiosk(Color(0.25, 0.38, 0.6))
		"scrap_camp":
			_stand()
		"recycling_center":  # (the sorting line before its level: the kiosk is all there is to see)
			pass
		"sorting_line":  # a trestle table beside the kiosk, a hopper on it, and a locker for raw scrap in and for each sort out (Lockers)
			Look.box(_prop, Vector3(3.6, 0.08, 0.7), Vector3(2.8, 0.82, 0.0), Color(0.55, 0.4, 0.28))
			for k in 4:
				Look.box(_prop, Vector3(0.08, 0.8, 0.08), Vector3(1.1 + (k % 2) * 3.4, 0.4, -0.25 + (k / 2) * 0.5), Color(0.45, 0.33, 0.24))
			Look.box(_prop, Vector3(0.7, 0.3, 0.5), Vector3(2.8, 1.0, 0.0), Color(0.45, 0.47, 0.52))  # the hopper the line is fed through
		"compost_toilet":
			_outhouse()
		"electronics_bench":  # a stall of scrap-built gear: blue awning, a crate of parts
			_stand()
		"flashlight_workshop":
			_kiosk(Color(0.8, 0.62, 0.2))
		"chip_workshop", "phone_workshop":
			_kiosk(Color(0.18, 0.44, 0.6) if _look == "chip_workshop" else Color(0.22, 0.26, 0.34))
		"bakery":
			_stand()
		"bake_shop":
			_kiosk(Color(0.72, 0.38, 0.28))
			_bakery_goods()
		"lemonade_stop":
			_kiosk(Color(0.92, 0.78, 0.2))
		"carpenter_bench":
			_stand()
		"trailer_workshop":
			_kiosk(Color(0.58, 0.42, 0.26))
		"coffee_stop":
			_kiosk(Color(0.42, 0.28, 0.2))
		"metal_smith":
			_smithy()
		"refining_still":
			_still()
		"fertilizer_works":
			_stall(Color(0.55, 0.6, 0.35), Color(0.94, 0.92, 0.8), Color(0.82, 0.8, 0.7), false)
			for k in 6:  # sacks of it stacked at the side
				Look.blob(_prop, Vector3(0.5, 0.34, 0.4), Vector3(-0.6 + (k % 3) * 0.42, 0.18 + (k / 3) * 0.32, 1.0), Color(0.84, 0.82, 0.72).darkened(0.05 * (k % 2)))
		"wire_works":
			_kiosk(Color(0.7, 0.42, 0.24))
		"steelworks":
			_kiosk(Color(0.42, 0.46, 0.52))
		"magnet_works":
			_kiosk(Color(0.6, 0.3, 0.34))
		"motor_workshop":
			_kiosk(Color(0.3, 0.46, 0.4))
		"engine_workshop":
			_kiosk(Color(0.3, 0.32, 0.36))
		"grain_farm", "fruit_farm", "cotton_farm", "grain_garden", "fruit_garden", "wood_garden", "coffee_beans_garden", "coffee_beans_farm", "wood_farm", "tractor":  # (at level 2 the tractor is the farmer's: DroneView; the stand is the same)
			if machine.item == "grain":
				_farm_stand(Color(0.83, 0.74, 0.52), Color(0.88, 0.76, 0.42))
			elif machine.item == "coffee_beans":
				_farm_stand(Color(0.5, 0.36, 0.28), Color(0.4, 0.27, 0.2))
			elif machine.item == "wood":
				_farm_stand(Color(0.6, 0.5, 0.36), Color(0.62, 0.48, 0.32), true)
			elif machine.item == "fruit":
				_farm_stand(Color(0.76, 0.52, 0.52), Color(0.86, 0.5, 0.48))
			else:
				_farm_stand(Color(0.58, 0.69, 0.61), Color(0.95, 0.95, 0.92))
		"small_mine":
			_kiosk(Color(0.5, 0.44, 0.38))
			_ore_heap(Lockers.TINTS.get(machine.item, Color(0.5, 0.5, 0.5)))
		"mine":
			_kiosk(Color(0.36, 0.34, 0.34))
			_ore_heap(Lockers.TINTS.get(machine.item, Color(0.5, 0.5, 0.5)))
		_:  # (a kind with no look of its own yet: a plain stall, a kiosk from level 2, so it is never invisible)
			if machine.def().mine:
				_pit_stand(Lockers.TINTS.get(machine.item, Color(0.5, 0.5, 0.5)))
			elif machine.level > 1:
				_kiosk(Color(0.45, 0.45, 0.42))
			else:
				_stall(Color(0.5, 0.5, 0.46), Color(0.9, 0.88, 0.82), Color(0.6, 0.58, 0.52))
	if StandWorks.has(_look):
		_prop.add_child(StandWorks.of(_look).setup(machine))
	if Lockers.LOOKS.has(_look) or Lockers.SORTING.has(_look):
		_prop.add_child(Lockers.new().setup(machine))


## The smithy: an open forge of brick with a glowing mouth and a chimney, an anvil on a stump, a pile of ingots on the counter side.
func _smithy() -> void:
	var brick := Color(0.5, 0.3, 0.26)
	Look.box(_prop, Vector3(2.2, 0.95, 0.9), Vector3(0, 0.48, 0), Color(0.35, 0.33, 0.33))
	Look.box(_prop, Vector3(2.3, 0.06, 1.0), Vector3(0, 0.98, 0), Color(0.22, 0.22, 0.24))
	Look.box(_prop, Vector3(0.9, 1.4, 0.7), Vector3(0.6, 0.7, 0.85), brick)  # the forge
	Look.box(_prop, Vector3(0.5, 0.4, 0.04), Vector3(0.6, 0.55, 0.49), Color(1.0, 0.55, 0.2))  # its mouth
	Look.cylinder(_prop, 0.14, 1.6, Vector3(0.8, 2.1, 0.9), brick.darkened(0.2))  # the chimney
	for side in [-1.0, 1.0]:
		Look.box(_prop, Vector3(0.12, 2.2, 0.12), Vector3(side * 1.05, 1.1, -0.5), Color(0.4, 0.36, 0.32))
	Look.box(_prop, Vector3(2.4, 0.06, 1.3), Vector3(0, 2.25, -0.2), Color(0.3, 0.3, 0.32))  # the flat roof
	Look.box(_prop, Vector3(0.5, 0.25, 0.3), Vector3(-1.0, 0.8, 0.9), Color(0.3, 0.3, 0.33))  # the anvil...
	Look.cylinder(_prop, 0.25, 0.65, Vector3(-1.0, 0.33, 0.9), Color(0.45, 0.33, 0.24))  # ...on its stump
	for k in 3:
		Look.box(_prop, Vector3(0.36, 0.1, 0.16), Vector3(-0.5 + k * 0.1, 1.07 + k * 0.1, 0.0), Color(0.78, 0.46, 0.28).darkened(0.1 * k))  # ingots


## The refining still: two tall copper-coloured tanks and a smaller one on a frame, joined by a pipe along the top, a gauge on one.
func _still() -> void:
	var steel := Color(0.5, 0.52, 0.56)
	var tank := Color(0.62, 0.4, 0.28)
	Look.box(_prop, Vector3(2.2, 0.95, 0.9), Vector3(0, 0.48, 0.0), steel.darkened(0.2))
	Look.box(_prop, Vector3(2.3, 0.06, 1.0), Vector3(0, 0.98, 0), steel.darkened(0.3))
	Look.cylinder(_prop, 0.4, 2.2, Vector3(-0.55, 1.1, 0.8), tank)
	Look.cylinder(_prop, 0.32, 1.7, Vector3(0.45, 0.85, 0.8), tank.darkened(0.1))
	Look.cylinder(_prop, 0.2, 1.0, Vector3(1.2, 0.5, 0.8), steel)
	Look.box(_prop, Vector3(1.8, 0.07, 0.07), Vector3(0.3, 2.0, 0.8), steel.darkened(0.1))  # the pipe along the top
	Look.cylinder(_prop, 0.09, 0.05, Vector3(-0.55, 1.5, 0.38), Color(0.95, 0.95, 0.9), Vector3(PI / 2.0, 0, 0))  # a gauge
	for side in [-1.0, 1.0]:
		Look.box(_prop, Vector3(0.1, 2.0, 0.1), Vector3(side * 1.05, 1.0, -0.5), Color(0.4, 0.36, 0.32))
	Look.box(_prop, Vector3(2.4, 0.06, 1.3), Vector3(0, 2.25, -0.2), Color(0.3, 0.38, 0.4))  # the roof over the counter
	for k in 3:  # jerrycans on the counter
		Look.box(_prop, Vector3(0.22, 0.3, 0.14), Vector3(-0.6 + k * 0.3, 1.16, -0.05), Color(0.78, 0.2, 0.16))


## A hobbyist's pit: a dark hole in the ground with a timber windlass over it, a bucket on its rope, a barrow, and a heap of what
## it digs (`ore`: its colour) beside.
func _pit_stand(ore: Color) -> void:
	var timber := Color(0.45, 0.33, 0.24)
	Look.box(_prop, Vector3(1.5, 0.04, 1.2), Vector3(0, 0.02, 0.2), Color(0.12, 0.1, 0.09))  # the hole
	for side in [-1.0, 1.0]:
		Look.box(_prop, Vector3(0.1, 1.6, 0.1), Vector3(side * 0.85, 0.8, 0.2), timber)
	Look.box(_prop, Vector3(1.9, 0.1, 0.1), Vector3(0, 1.6, 0.2), timber)  # the beam
	Look.cylinder(_prop, 0.09, 1.2, Vector3(0, 1.45, 0.2), timber.lightened(0.15), Vector3(0, 0, PI / 2.0))  # the windlass drum
	Look.box(_prop, Vector3(0.03, 0.9, 0.03), Vector3(0, 0.95, 0.2), Color(0.7, 0.62, 0.45))  # the rope
	Look.cylinder(_prop, 0.14, 0.2, Vector3(0, 0.45, 0.2), Color(0.4, 0.42, 0.45))  # the bucket
	Look.box(_prop, Vector3(0.7, 0.3, 0.5), Vector3(-1.7, 0.3, 0.1), timber.darkened(0.1))  # a barrow
	Look.cylinder(_prop, 0.16, 0.06, Vector3(-1.3, 0.16, 0.1), Color(0.15, 0.15, 0.16), Vector3(0, 0, PI / 2.0))
	_ore_heap(ore)


## A heap of ore on the right of a mine or pit.
func _ore_heap(ore: Color) -> void:
	for k in 7:
		Look.blob(_prop, Vector3(0.5, 0.36, 0.45), Vector3(1.55 + (k % 3) * 0.32 - (k / 3) * 0.1, 0.2 + (k / 3) * 0.3, 0.1 + (k % 2) * 0.2), ore.darkened(0.07 * (k % 3)))


## A farm's stand: the market stall, its crop in sacks beside it, and the compost heap on its other side.
func _farm_stand(awning: Color, crop: Color, logs := false) -> void:
	_stall(awning, Color(0.96, 0.92, 0.80), crop, not logs)
	if logs:  # (a tree garden's: a pile of cut willow wands, not sacks, a bucket of cuttings on the counter and a sapling tied to a post)
		for k in 6:
			var row := 0 if k < 3 else (1 if k < 5 else 2)
			var x := 1.35 + (k - (0 if row == 0 else (3 if row == 1 else 5))) * 0.3 + row * 0.15
			Look.cylinder(_prop, 0.13, 1.3, Vector3(x, 0.14 + row * 0.24, -0.1), crop.darkened(0.07 * (k % 3)), Vector3(0, 0, PI / 2.0))
			Look.cylinder(_prop, 0.09, 0.02, Vector3(x + 0.65, 0.14 + row * 0.24, -0.1), crop.lightened(0.25), Vector3(0, 0, PI / 2.0))
		Look.cylinder(_prop, 0.14, 0.26, Vector3(-0.3, 1.1, 0.0), Color(0.5, 0.56, 0.5))
		for k in 5:
			Look.box(_prop, Vector3(0.025, 0.5, 0.025), Vector3(-0.38 + k * 0.04, 1.35, 0.0), crop.darkened(0.05 * k), Vector3(0.0, 0.0, -0.2 + 0.1 * k))
		Look.box(_prop, Vector3(0.05, 1.0, 0.05), Vector3(0.7, 0.5, 0.45), Color(0.45, 0.33, 0.24))
		Look.blob(_prop, Vector3(0.5, 0.45, 0.5), Vector3(0.7, 1.15, 0.45), Color(0.45, 0.62, 0.28))
	for k in 0 if logs else 5:
		Look.blob(_prop, Vector3(0.52, 0.62, 0.45), Vector3(1.5 + (k % 3) * 0.45 - (k / 3) * -0.22, 0.31 + (k / 3) * 0.52, -0.1), crop.darkened(0.06 * (k % 3)))
	var wood := Color(0.45, 0.33, 0.24)
	Look.box(_prop, Vector3(0.9, 0.45, 0.8), Vector3(-1.75, 0.22, 0.0), wood)
	_heap = Look.blob(_prop, Vector3(0.78, 0.4, 0.68), Vector3(-1.75, 0.46, 0.0), Color(0.36, 0.28, 0.18))


## The tent city: a tent for each person, side by side down its wing, with a cot in each; in a ring (Residence.ringed), its
## keeper's own here and each other person's beside their stall. (No barrel: barrel fires are what the keeper sells, for the
## hero to place, and a tent city's warmth is its own: see Lodging.)
func _tent_modules() -> void:
	var home := machine.residence
	var n := 1 if home.ringed() else maxi(1, home.tents)
	for pitch in home.pitched():
		Look.solid_body(_extras, pitch)
	if home.ringed():
		for p in home.pitches.values():
			var tent := Node3D.new()
			tent.top_level = true  # (laid out in the world's own metres)
			tent.position = Ground.at(p.at)
			tent.rotation.y = atan2(-(p.front as Vector2).x, -(p.front as Vector2).y)
			_extras.add_child(tent)
			tent.add_child(Look.model(TENT))
			Look.box(tent, Vector3(0.42, 0.14, 0.7), Vector3(0, 0.12, 0.3), Color(0.42, 0.36, 0.3))  # a cot
	_pitched = home.pitches.size()
	var step := Residence.TENT_WIDTH * home.wing
	for k in n:
		var section := Look.model(TENT)
		section.position = Vector3(k * step, 0, 0)
		_prop.add_child(section)
		Look.box(_prop, Vector3(0.42, 0.14, 0.7), Vector3(k * step, 0.12, 0.3), Color(0.42, 0.36, 0.3))  # a cot
	_tents_drawn = home.tents


## A level 2 shop, for now on the stand's own ground: a kiosk, walled on three sides and roofed, its counter open to the street
## and a coloured sign band over it. (A shopfront in the block's wall, with rooms above, is to come.)
func _kiosk(sign_color: Color) -> void:
	var wall := Color(0.86, 0.84, 0.78)
	Look.box(_prop, Vector3(2.2, 0.95, 0.6), Vector3(0, 0.48, 0), sign_color.darkened(0.25))
	Look.box(_prop, Vector3(2.3, 0.06, 0.7), Vector3(0, 0.98, 0), Color(0.55, 0.4, 0.28))
	Look.box(_prop, Vector3(2.4, 2.5, 0.1), Vector3(0, 1.25, 0.45), wall)
	for side in [-1.0, 1.0]:
		Look.box(_prop, Vector3(0.1, 2.5, 0.9), Vector3(side * 1.15, 1.25, 0.0), wall)
	Look.box(_prop, Vector3(2.7, 0.12, 1.3), Vector3(0, 2.56, -0.05), Color(0.3, 0.3, 0.32))
	Look.box(_prop, Vector3(2.4, 0.42, 0.06), Vector3(0, 2.28, -0.47), sign_color)


## The hostel: the tent, with a painted board on two posts beside its door.
func _hostel_sign() -> void:
	var wood := Color(0.45, 0.33, 0.24)
	for x in [-1.55, -0.95]:
		Look.box(_extras, Vector3(0.08, 1.7, 0.08), Vector3(x, 0.85, -0.9), wood)
	Look.box(_extras, Vector3(0.8, 0.45, 0.05), Vector3(-1.25, 1.5, -0.92), Color(0.2, 0.42, 0.55))


## The trade's own stand (Stands), one mesh; what follows the model on it is its works (StandWorks).
func _stand() -> void:
	var kit := Kit.new(_prop)
	Stands.build(kit, _look, not StandWorks.has(_look))
	kit.bake("Stand")


## A market stall from boxes: counter, posts, striped awning, a crate of goods.
func _stall(awning_a: Color, awning_b: Color, goods: Color, crates := true) -> void:
	Look.box(_prop, Vector3(2.2, 0.95, 0.9), Vector3(0, 0.48, 0), Color(0.55, 0.4, 0.28))
	Look.box(_prop, Vector3(0.12, 2.2, 0.12), Vector3(-1.05, 1.1, -0.5), Color(0.45, 0.33, 0.24))
	Look.box(_prop, Vector3(0.12, 2.2, 0.12), Vector3(1.05, 1.1, -0.5), Color(0.45, 0.33, 0.24))
	for k in 6:
		Look.box(_prop, Vector3(0.38, 0.06, 1.5), Vector3(-0.95 + k * 0.38, 2.28, -0.1), awning_a if k % 2 == 0 else awning_a.lerp(awning_b, 0.2), Vector3(0.18, 0, 0))
	if crates:
		Look.box(_prop, Vector3(0.7, 0.35, 0.5), Vector3(-0.5, 1.12, 0), goods)
		Look.box(_prop, Vector3(0.5, 0.25, 0.4), Vector3(0.55, 1.07, 0.05), goods.darkened(0.2))


## The bike shop's counter: a long wooden counter with a till on it.
func _shop_counter() -> void:
	var wood := Color(0.55, 0.4, 0.28)
	Look.box(_prop, Vector3(3.2, 0.95, 0.9), Vector3(0, 0.48, 0), wood)
	Look.box(_prop, Vector3(3.3, 0.06, 1.0), Vector3(0, 0.98, 0), wood.lightened(0.2))
	Look.box(_prop, Vector3(0.42, 0.22, 0.32), Vector3(-1.1, 1.14, 0.1), Color(0.25, 0.27, 0.3))
	Look.box(_prop, Vector3(0.3, 0.2, 0.04), Vector3(-1.1, 1.38, 0.2), Color(0.3, 0.5, 0.45), Vector3(-0.5, 0, 0))
	Look.box(_prop, Vector3(0.5, 0.04, 0.3), Vector3(0.9, 1.03, 0.0), Color(0.9, 0.86, 0.7))  # a leaflet or two


## The bakery shows its two inventories: loaves on the counter (its output) and flour sacks stacked
## behind it (its input), so you can see at a glance what it has and what it's short of.
func _bakery_goods() -> void:
	for k in 10:
		var x := -0.9 + (k % 5) * 0.45
		var z := -0.15 if k < 5 else 0.2
		var crust := Color(0.62, 0.4, 0.2) if _made == "grain_bread" else Color(0.84, 0.6, 0.3)  # (a grain loaf is browner)
		_loaves.append(Look.blob(_prop, Vector3(0.42, 0.22, 0.28), Vector3(x, 1.08, z), crust))
	for k in 4:
		var sack := Look.blob(_prop, Vector3(0.52, 0.66, 0.42), Vector3(-1.55 + (k % 2) * 0.6, 0.34 + (k / 2) * 0.62, -0.2), Color(0.95, 0.93, 0.86))
		_sacks.append(sack)


func _update_goods() -> void:
	if _heap != null:
		_heap.visible = machine.input.count("leftovers") > 0
	if _loaves.is_empty():
		return
	for k in _loaves.size():
		_loaves[k].visible = k < ceili(machine.stock() / 5.0)  # a full 50-loaf shelf fills the counter
	var raws: int = machine.input.count("leftovers") + machine.input.count("grain")  # (the sacks by the counter: what the bread is made of)
	for k in _sacks.size():
		_sacks[k].visible = k < ceili(raws / 2.0)


## A stall gets 8% bigger for every level above the first, up to 60% bigger.
func _size_for(level: int) -> float:
	return 1.0 + minf(0.08 * (level - 1), 0.6)


func _process(delta: float) -> void:
	if machine.look() != _look or machine.item != _made or machine.streams() != _raws or (machine.residence != null and (machine.residence.tents != _tents_drawn or machine.residence.pitches.size() != _pitched)):
		_build_prop()
	_grown = move_toward(_grown, _size_for(machine.level), delta * 0.4)
	var goal := 1.0 if machine.working else 0.0
	_up = move_toward(_up, goal, delta * 0.8)
	_apply_pose()
	_halo.visible = machine.working and world.levels.choice_due(machine) > 0
	if _garden != null:
		_garden.visible = machine.working
	_clock -= delta
	if _clock <= 0.0:
		_clock = 0.5
		_refresh_board()
		_update_goods()


func _apply_pose() -> void:
	var tip := 1.0 - smoothstep(0.0, 1.0, _up)
	if machine.shelter != null:  # (a tent, a hostel: it sags rather than tips)
		_prop.scale = Vector3(_grown, _grown * lerpf(1.0, 0.22, tip), _grown)
	else:
		_prop.scale = Vector3.ONE * _grown
		_prop.rotation = Vector3(0, 0, 1.35 * tip)
		_prop.position.y = 0.45 * tip


func _refresh_board() -> void:
	var title := machine.display_name()
	if not machine.active():  # (a sorting line before its level: there is no board)
		_board.text = ""
		return
	if not machine.working:
		_board.text = "%s\n(wrecked) needs $%d to repair" % [title, int(machine.repair_needs())]
		_board.modulate = Color(1.0, 0.8, 0.7)
		return
	_board.modulate = Color(1, 0.98, 0.92)
	var line := "%s  ·  Lv %d\n$%.2f  ·  %d left" % [title, machine.level, machine.price, machine.stock()]
	if machine.residence == null and machine.for_sale().size() > 1:  # (more than one thing for sale: a line each)
		_board.position.y = (3.2 if machine.def().sorts.is_empty() else 4.4) + 0.18 * (machine.for_sale().size() - 1)  # (a taller board, clear of its keeper's name)
		line = "%s  ·  Lv %d" % [title, machine.level]
		for thing in machine.for_sale():
			line += "\n%s $%.2f  ·  %d left" % [thing.replace("_", " "), machine.price_of(thing), machine.output.count(thing)]
	if machine.residence != null:  # (a home: what it holds, not what it sells)
		var free := world.lodging.free_tents(machine)
		line = "%s\n%d tents  ·  %s" % [title, machine.residence.tents, "%d empty: someone's coming" % free if free > 0 else "all lived in"]
	if Catalog.machine(machine.kind).by_area:
		if not machine.def().garden:  # (a farm says how much ground it works; a garden is one bed)
			line += "\n%d m² worked" % roundi(machine.plots * OsmFarms.PLOT)
		line += "\n%s" % machine.crop.now(machine).name
	var mine := machine.equity.share(world.ledger.local)
	if mine > 0.0:
		line += "\nyou own %d%%" % Equity.percent(mine)
	_board.text = line
