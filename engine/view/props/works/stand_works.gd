## VIEW PART. What a first-level stand does, as you watch. Every one reads the same way from the street: its materials on the
## left (in their lockers: Lockers), the work in the middle (it moves only while there is a craft under way: Machine.making,
## so a stand with nothing to work with stands still), and what it has made on the right (its shelf). It only reads the model.
## In the stand's own frame (Stands): the street is -z, so from there +x is the left.
##
## A trade's own is a subclass: `_build` puts up its parts, listing in `goods` the pieces that are counted out, and `_work`
## moves the rest.
class_name StandWorks
extends Node3D

const LOOKS := ["water_stand", "bakery", "thrift_stall", "scrap_camp", "electronics_bench", "compost_toilet"]
const TOP := 1.01  # a counter's top
var machine: Machine
var running := false  # is it working just now
var goods: Array[Node3D] = []
var _time := 0.0


static func has(look: String) -> bool:
	return look in LOOKS


static func of(look: String) -> StandWorks:
	match look:
		"water_stand":
			return WaterWorks.new()
		"bakery":
			return BakeryWorks.new()
		"thrift_stall":
			return ThriftWorks.new()
		"scrap_camp":
			return CampWorks.new()
		"electronics_bench":
			return BenchWorks.new()
		"compost_toilet":
			return CompostWorks.new()
	return null


func setup(m: Machine) -> StandWorks:
	machine = m
	name = "Works"
	_build()
	show_now(0.0)
	return self


func _process(delta: float) -> void:
	show_now(delta)


## Draws the model as it is, `delta` further into the animation.
func show_now(delta: float) -> void:
	_time += delta
	running = machine.making()
	_stock(full())
	_work(running)


## How full its shelf is, 0 to 1.
func full() -> float:
	return clampf(float(machine.stock()) / maxf(1.0, float(machine.capacity())), 0.0, 1.0)


## Is any of what it made to be seen?
func shows_goods() -> bool:
	return goods.any(func(n): return n.visible)


func _build() -> void:
	pass


func _work(_on: bool) -> void:
	pass


# Counts the goods out: as many as the part of the whole there is, and one while there is anything at all.
func _stock(out_part: float) -> void:
	for k in goods.size():
		goods[k].visible = k < ceili(out_part * goods.size() - 0.001)


# A tied sack standing on `foot`; `k` turns its neck, so a stack of them is not all alike.
func _sack(foot: Vector3, cloth: Color, k: int) -> Node3D:
	var sack := Node3D.new()
	sack.position = foot
	add_child(sack)
	Look.cylinder(sack, 0.19, 0.34, Vector3(0, 0.17, 0), cloth)
	Look.box(sack, Vector3(0.16, 0.1, 0.16), Vector3(0, 0.38, 0), cloth.darkened(0.2), Vector3(0, 0.5 * k, 0))
	return sack


# A small bright blob that is lit by nothing: a flame, a drop, a glow.
func _glow(size: Vector3, at: Vector3, colour: Color, parent: Node3D = self) -> MeshInstance3D:
	var b := Look.blob(parent, size, at, colour)
	b.material_override = _flat(colour)
	return b


# A flat panel lit by nothing: a screen, the mouth of an oven.
func _lamp(size: Vector3, at: Vector3, colour: Color, parent: Node3D = self) -> MeshInstance3D:
	var b := Look.box(parent, size, at, colour)
	b.material_override = _flat(colour)
	return b


func _flat(colour: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = colour
	return paint


# Soft round puffs rising from `at`: steam, smoke.
func _puffs(at: Vector3, colour: Color, size := 0.26, amount := 24) -> GPUParticles3D:
	var flow := ParticleProcessMaterial.new()
	flow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	flow.emission_sphere_radius = 0.08
	flow.direction = Vector3(0, 1, 0)
	flow.spread = 18.0
	flow.initial_velocity_min = 0.25
	flow.initial_velocity_max = 0.55
	flow.gravity = Vector3(0, 0.12, 0)
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(1.0, 1.0))
	var swell := CurveTexture.new()
	swell.curve = grow
	flow.scale_curve = swell
	var round := GradientTexture2D.new()  # (a soft round puff, not a square)
	round.fill = GradientTexture2D.FILL_RADIAL
	round.fill_from = Vector2(0.5, 0.5)
	round.fill_to = Vector2(1.0, 0.5)
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 1))
	soft.set_color(1, Color(1, 1, 1, 0))
	round.gradient = soft
	return _particles(at, flow, colour, size, amount, 2.2, round)


# Sparks thrown up from `at` and falling.
func _sparks(at: Vector3, colour: Color) -> GPUParticles3D:
	var flow := ParticleProcessMaterial.new()
	flow.direction = Vector3(0, 1, -0.4)
	flow.spread = 55.0
	flow.initial_velocity_min = 0.7
	flow.initial_velocity_max = 1.5
	flow.gravity = Vector3(0, -5.0, 0)
	return _particles(at, flow, colour, 0.035, 14, 0.45, null)


func _particles(at: Vector3, flow: ParticleProcessMaterial, colour: Color, size: float, amount: int, life: float, face: Texture2D) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.position = at
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-1.5, -1.5, -1.5), Vector3(3, 4, 3))
	var fade := Gradient.new()
	fade.set_color(0, colour)
	fade.set_color(1, Color(colour, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	flow.color_ramp = ramp
	p.process_material = flow
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var paint := _flat(Color.WHITE)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = face
	quad.material = paint
	p.draw_pass_1 = quad
	add_child(p)
	return p
