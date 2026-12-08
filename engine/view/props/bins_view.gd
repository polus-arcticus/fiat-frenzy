## VIEW. Every bin of the world (WasteBin) and what has gathered in each: a heap that grows and shrinks with its count.
##   garbage    a dark wheelie bin, old bikes and rusted pieces heaped beside it (scrap)
##   recycling  a blue and a green container, bottles lying in front
##   organics   a brown bin, scraps of food heaped beside it
##   fountain   a stone basin with a spout, the water in it rising with what is there
##   skip_*     an alley's skip: a long open steel trough, its heap in it
##   any other  a grey crate, its heap in front (a source with no look of its own yet still shows, and says what it is)
## A bin at a mapped one (WasteBin.mapped) has no container here: the city draws it (StreetThings).
##
## A world of many tiles has thousands, so nothing is a node a bin: each shape is made once and repeated (a MultiMesh for each
## shape in each patch of ground, CELL metres a side, so what is out of sight is culled). A heap is one mesh of SHOWN pieces,
## each piece numbered; a bin says how many of them show, and the surface shader hides the rest. Only the bins near the camera
## have a label.
class_name BinsView
extends Node3D

const RUST := [Color(0.45, 0.3, 0.22), Color(0.38, 0.38, 0.4), Color(0.55, 0.42, 0.3), Color(0.3, 0.32, 0.34)]
const GLASS := [Color(0.24, 0.5, 0.3), Color(0.45, 0.3, 0.16), Color(0.82, 0.86, 0.84)]
const FOOD := [Color(0.42, 0.62, 0.28), Color(0.85, 0.55, 0.2), Color(0.62, 0.42, 0.26), Color(0.88, 0.8, 0.5)]
const PLAIN := [Color(0.5, 0.48, 0.44), Color(0.6, 0.56, 0.5), Color(0.42, 0.42, 0.42)]
const STONE := Color(0.66, 0.64, 0.6)
const WATER := Color(0.42, 0.62, 0.78)
const SHOWN := 24          # pieces of a heap drawn, at the most (more just makes it full)
const VARIANTS := 3        # the old bikes lie this many ways, by the bin
const CELL := 400.0        # metres a side of a patch drawn together (about a tile: smaller, and from above it is mostly draws)
const LABELS := 40         # how many bins can be labelled at once: the nearest
const LABEL_REACH := 30.0  # metres within which a bin is labelled
const EVERY := 0.2         # seconds between looks at what the bins hold

var bins: Array[WasteBin] = []

var _batches := {}   # [cell, shape name] -> Batch
var _of := {}        # WasteBin -> {heap: [Batch, index], water: [Batch, index], shown: int}
var _meshes := {}    # shape name -> ArrayMesh
var _labels: Array[Label3D] = []
var _since := EVERY


## One shape repeated over a patch: its MultiMesh, grown as bins come.
class Batch:
	var node := MultiMeshInstance3D.new()
	var places: Array[Transform3D] = []
	var custom: Array[Color] = []  # a heap's: (pieces shown, 1: it is a heap, -, -)

	func add(at: Transform3D, data := Color(0, 0, 0, 0)) -> int:
		places.append(at)
		custom.append(data)
		return places.size() - 1

	## Makes the MultiMesh anew from what has been added (an instance count can't grow in place).
	func fill(mesh: Mesh) -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = places.size()
		for k in places.size():
			mm.set_instance_transform(k, places[k])
			mm.set_instance_custom_data(k, custom[k])
		node.multimesh = mm

	func move(k: int, at: Transform3D) -> void:
		places[k] = at
		node.multimesh.set_instance_transform(k, at)

	func set_data(k: int, data: Color) -> void:
		custom[k] = data
		node.multimesh.set_instance_custom_data(k, data)


## Draws `more` bins too.
func add(more: Array) -> void:
	var touched := {}
	for b: WasteBin in more:
		bins.append(b)
		var at := _place(b)
		var cell := Vector2i((b.pos / CELL).floor())
		var look := b.kind if b.kind in ["garbage", "recycling", "organics", "fountain", "skip_scrap", "skip_bottles", "skip_food"] else "other"
		if not b.mapped:
			_into(cell, "container_" + look, at, touched)
		if look == "garbage":
			_into(cell, "bikes_%d" % (absi(hash(b.uid)) % VARIANTS), at, touched)
		var entry := {"shown": -1}
		if look != "fountain":
			entry["heap"] = _into(cell, "heap_" + look, at, touched, Color(0, 1, 0, 0))
		elif not b.mapped:
			entry["water"] = _into(cell, "water", at, touched)
		_of[b] = entry
	for batch: Batch in touched:
		batch.fill(_mesh(touched[batch]))
	_update()


## How many pieces of `b`'s heap are shown now.
func shown(b: WasteBin) -> int:
	return _of[b].shown


# Where a bin stands and which way: its front (-z) to the street.
func _place(b: WasteBin) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(-b.front.x, -b.front.y)), Ground.at(b.pos))


func _into(cell: Vector2i, shape: String, at: Transform3D, touched: Dictionary, data := Color(0, 0, 0, 0)) -> Array:
	var key := [cell, shape]
	if not _batches.has(key):
		var made := Batch.new()
		made.node.name = "%s_%d_%d" % [shape, cell.x, cell.y]
		made.node.material_override = Watercolor.surface()
		add_child(made.node)
		_batches[key] = made
	var batch: Batch = _batches[key]
	touched[batch] = shape
	return [batch, batch.add(at, data)]


func _process(delta: float) -> void:
	_since += delta
	if _since >= EVERY:
		_since = 0.0
		_update()


# What the bins hold now, in their heaps and fountains, and over the near ones.
func _update() -> void:
	var eye := get_viewport().get_camera_3d() if is_inside_tree() else null
	var near: Array = []
	for b in bins:
		var entry: Dictionary = _of[b]
		var full := float(b.output.count(b.item)) / float(maxi(b.output.caps.get(b.item, 1), 1))
		var n := int(ceil(full * SHOWN))
		if n != entry.shown:
			entry.shown = n
			if entry.has("heap"):
				(entry.heap[0] as Batch).set_data(entry.heap[1], Color(n + 0.5, 1, 0, 0))
			if entry.has("water"):
				var at := _place(b)
				at.origin.y += 0.1 + 0.32 * minf(full, 1.0)
				(entry.water[0] as Batch).move(entry.water[1], at)
		if eye != null:
			var d := eye.global_position.distance_squared_to(Vector3(b.pos.x, eye.global_position.y, b.pos.y))
			if d < LABEL_REACH * LABEL_REACH:
				near.append([d, b])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for k in maxi(mini(near.size(), LABELS), _labels.size()):
		if k >= _labels.size():
			_labels.append(Look.label3d(self, "", Vector3.ZERO, 24))
		_labels[k].visible = k < near.size()
		if k < near.size():
			var b: WasteBin = near[k][1]
			_labels[k].position = Ground.at(b.pos) + Vector3(0, 1.7, 0)
			_labels[k].text = "%s · %d" % [WasteBin.label_of(b.kind), b.output.count(b.item)]


# ---------------------------------------------------------------- the shapes, each made once

func _mesh(shape: String) -> ArrayMesh:
	if not _meshes.has(shape):
		var model := _model(shape)
		_meshes[shape] = _merged(model)
		model.free()
	return _meshes[shape]


# A shape as a little tree of boxes (and a bike's wheels), a heap's pieces numbered in their metadata.
func _model(shape: String) -> Node3D:
	var m := Node3D.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(shape)  # (its own look, the same every time: not the world's dice)
	match shape:
		"container_garbage":
			Look.box(m, Vector3(0.7, 1.05, 0.75), Vector3(0, 0.52, 0.45), Color(0.2, 0.24, 0.24))
			Look.box(m, Vector3(0.74, 0.06, 0.8), Vector3(0, 1.08, 0.45), Color(0.15, 0.18, 0.18))
		"container_recycling":
			Look.box(m, Vector3(1.1, 1.4, 0.9), Vector3(-0.65, 0.7, 0.4), Color(0.22, 0.36, 0.62))
			Look.box(m, Vector3(1.1, 1.4, 0.9), Vector3(0.65, 0.7, 0.4), Color(0.24, 0.5, 0.3))
		"container_organics":
			Look.box(m, Vector3(0.7, 1.0, 0.7), Vector3(0, 0.5, 0.45), Color(0.4, 0.28, 0.18))
			Look.box(m, Vector3(0.74, 0.06, 0.74), Vector3(0, 1.03, 0.45), Color(0.3, 0.2, 0.12))
		"container_fountain":
			for side in 4:  # a square stone basin
				var r := side * PI * 0.5
				Look.box(m, Vector3(1.2, 0.5, 0.15), Vector3(sin(r) * 0.55, 0.25, cos(r) * 0.55), STONE, Vector3(0, r, 0))
			Look.box(m, Vector3(0.2, 1.1, 0.2), Vector3(0, 0.55, 0.45), STONE.darkened(0.1))   # the column
			Look.box(m, Vector3(0.08, 0.08, 0.3), Vector3(0, 1.0, 0.3), Color(0.5, 0.48, 0.44))  # the spout
		"container_skip_scrap", "container_skip_bottles", "container_skip_food":
			var steel: Color = {"container_skip_scrap": Color(0.76, 0.6, 0.42), "container_skip_bottles": Color(0.5, 0.64, 0.72),
				"container_skip_food": Color(0.56, 0.68, 0.5)}[shape]
			Look.box(m, Vector3(2.4, 0.45, 1.2), Vector3(0, 0.33, 0), steel.darkened(0.25))  # (a raised floor, so the heap shows)
			for z in [-0.62, 0.62]:  # the long sides, low at the front so what is in it shows
				Look.box(m, Vector3(2.5, 0.5 if z < 0.0 else 1.1, 0.1), Vector3(0, 0.45 if z < 0.0 else 0.75, z), steel)
			for x in [-1.24, 1.24]:
				Look.box(m, Vector3(0.1, 0.9, 1.2), Vector3(x, 0.65, 0), steel.darkened(0.08))
		"container_other":
			Look.box(m, Vector3(0.8, 0.8, 0.7), Vector3(0, 0.4, 0.45), Color(0.4, 0.4, 0.38))
		"water":
			Look.box(m, Vector3(1.0, 0.04, 1.0), Vector3.ZERO, WATER)
		"heap_garbage":
			_heap(m, dice, RUST, Vector3(0, 0, -0.5), 0.8, Vector2(0.2, 0.55))
		"heap_recycling":
			_heap(m, dice, GLASS, Vector3(0, 0, -0.45), 0.7, Vector2(0.08, 0.1), true)
		"heap_organics":
			_heap(m, dice, FOOD, Vector3(0, 0, -0.45), 0.65, Vector2(0.12, 0.25))
		"heap_skip_scrap":
			_heap(m, dice, RUST, Vector3(0, 0.55, 0), 0.4, Vector2(0.25, 0.6), false, 2.2)
		"heap_skip_bottles":
			_heap(m, dice, GLASS, Vector3(0, 0.65, 0), 0.4, Vector2(0.11, 0.15), true, 2.2)
		"heap_skip_food":
			_heap(m, dice, FOOD, Vector3(0, 0.6, 0), 0.4, Vector2(0.2, 0.4), false, 2.2)
		"heap_other":
			_heap(m, dice, PLAIN, Vector3(0, 0, -0.45), 0.65, Vector2(0.12, 0.25))
		_:  # the old bikes by a garbage bin: always there, on their sides
			for k in 2:
				old_bike(m, Vector3(dice.randf_range(-0.6, 0.6), 0.06 + k * 0.05, -0.4), Vector3(0, dice.randf() * TAU, 0.1))
	return m


# The heap that gathers by a bin: SHOWN pieces, in the order they come (`long`: drawn out along it, in a skip).
func _heap(parent: Node3D, dice: RandomNumberGenerator, colours: Array, at: Vector3, radius: float, size: Vector2, upright := false, long := 1.0) -> void:
	for i in SHOWN:
		var a := dice.randf() * TAU
		var r := sqrt(dice.randf()) * radius
		var s := dice.randf_range(size.x, size.y)
		var dims := Vector3(s * 0.5, s * 2.5, s * 0.5) if upright else Vector3(s, s * 0.4, s * 0.7)
		var p := at + Vector3(cos(a) * r * long, 0.05 + float(i) / SHOWN * 0.35 * (1.0 - r / radius), sin(a) * r)
		var tilt := Vector3(PI * 0.5 if upright and dice.randf() < 0.6 else 0.0, dice.randf() * TAU, dice.randf_range(-0.4, 0.4))
		Look.box(parent, dims, p, colours[i % colours.size()], tilt).set_meta("piece", i + 1)


## An old bike: a rusty frame and two wheels, lying flat in its own plane (turn it up on its wheels with `rot`). Also the bike
## camp's (MachineView).
static func old_bike(parent: Node3D, at: Vector3, rot: Vector3) -> Node3D:
	var frame := Node3D.new()
	frame.position = at
	frame.rotation = rot
	parent.add_child(frame)
	Look.box(frame, Vector3(1.0, 0.05, 0.05), Vector3(0, 0, 0), Color(0.5, 0.18, 0.15))
	Look.box(frame, Vector3(0.05, 0.05, 0.6), Vector3(0.2, 0, 0.1), Color(0.5, 0.18, 0.15), Vector3(0, 0.6, 0))
	for side in [-0.5, 0.5]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.27
		ring.outer_radius = 0.33
		ring.rings = 16
		ring.ring_segments = 6
		var wheel := MeshInstance3D.new()
		wheel.mesh = ring
		wheel.material_override = Look.tinted(Color(0.12, 0.12, 0.13))
		wheel.position = Vector3(side, 0.0, 0.0)
		frame.add_child(wheel)
	return frame


# Every mesh under `model` as one, its colour in the vertices (as the surface shader reads a tint) and, for a heap's pieces,
# the piece's number in UV.x.
static func _merged(model: Node3D) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var waiting: Array = model.get_children().map(func(child): return [child, Transform3D.IDENTITY])
	while not waiting.is_empty():
		var next: Array = waiting.pop_back()
		var node: Node3D = next[0]
		var xf: Transform3D = next[1] * node.transform
		for child in node.get_children():
			waiting.append([child, xf])
		if not node is MeshInstance3D:
			continue
		var arrays: Array = (node.mesh as PrimitiveMesh).get_mesh_arrays()
		var colour: Color = (node.material_override as ShaderMaterial).get_shader_parameter("tint")
		var base := v.size()
		var turn := xf.basis.inverse().transposed()
		for k in arrays[Mesh.ARRAY_VERTEX].size():
			v.append(xf * arrays[Mesh.ARRAY_VERTEX][k])
			n.append((turn * arrays[Mesh.ARRAY_NORMAL][k]).normalized())
			c.append(colour.srgb_to_linear())
			uv.append(Vector2(node.get_meta("piece", 0), 0))
		for i in arrays[Mesh.ARRAY_INDEX]:
			idx.append(base + i)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_COLOR] = c
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return mesh
