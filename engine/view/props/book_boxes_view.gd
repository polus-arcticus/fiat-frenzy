## VIEW. Every "take a book, leave a book" box of the world (BookBox): a little roofed cupboard on a post, its front toward
## the readers, with a spine on the shelf for each book in it, and its name over the near ones. Drawn as the bins are
## (BinsView): a world of many tiles has hundreds, so each shape is made once and repeated over a patch of ground, and a
## box's spines are one mesh of numbered pieces, of which as many show as it holds.
class_name BookBoxesView
extends Node3D

const SPINES := [Color(0.62, 0.24, 0.2), Color(0.22, 0.4, 0.58), Color(0.3, 0.5, 0.3), Color(0.8, 0.62, 0.24), Color(0.48, 0.3, 0.52), Color(0.85, 0.82, 0.72)]
const WOOD := Color(0.52, 0.36, 0.22)
const LABELS := 6          # how many can be labelled at once: the nearest
const LABEL_REACH := 14.0
const EVERY := 0.3         # seconds between looks at what they hold

var boxes: Array[BookBox] = []

var _batches := {}   # [cell, shape name] -> BinsView.Batch
var _of := {}        # BookBox -> {spines: [Batch, index], shown: int}
var _meshes := {}    # shape name -> ArrayMesh
var _labels: Array[Label3D] = []
var _since := EVERY


## Draws `more` boxes too.
func add(more: Array) -> void:
	var touched := {}
	for b: BookBox in more:
		boxes.append(b)
		var at := Transform3D(Basis(Vector3.UP, atan2(-b.front.x, -b.front.y)), Ground.at(b.pos))  # (its front, -z, to the readers)
		var cell := Vector2i((b.pos / BinsView.CELL).floor())
		_into(cell, "cupboard", at, touched)
		_of[b] = {"spines": _into(cell, "spines", at, touched, Color(0, 1, 0, 0)), "shown": -1}
	for batch: BinsView.Batch in touched:
		batch.fill(_mesh(touched[batch]))
	_update()


## How many spines of `b` are shown now.
func shown(b: BookBox) -> int:
	return _of[b].shown


func _into(cell: Vector2i, shape: String, at: Transform3D, touched: Dictionary, data := Color(0, 0, 0, 0)) -> Array:
	var key := [cell, shape]
	if not _batches.has(key):
		var made := BinsView.Batch.new()
		made.node.name = "%s_%d_%d" % [shape, cell.x, cell.y]
		made.node.material_override = Watercolor.surface()
		add_child(made.node)
		_batches[key] = made
	var batch: BinsView.Batch = _batches[key]
	touched[batch] = shape
	return [batch, batch.add(at, data)]


func _process(delta: float) -> void:
	_since += delta
	if _since >= EVERY:
		_since = 0.0
		_update()


func _update() -> void:
	var eye := get_viewport().get_camera_3d() if is_inside_tree() else null
	var near: Array = []
	for b in boxes:
		var entry: Dictionary = _of[b]
		if b.held.size() != entry.shown:
			entry.shown = b.held.size()
			(entry.spines[0] as BinsView.Batch).set_data(entry.spines[1], Color(b.held.size() + 0.5, 1, 0, 0))
		if eye != null:
			var d := eye.global_position.distance_squared_to(Vector3(b.pos.x, eye.global_position.y, b.pos.y))
			if d < LABEL_REACH * LABEL_REACH:
				near.append([d, b])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for k in maxi(mini(near.size(), LABELS), _labels.size()):
		if k >= _labels.size():
			_labels.append(Look.label3d(self, "", Vector3.ZERO, 22))
		_labels[k].visible = k < near.size()
		if k < near.size():
			var b: BookBox = near[k][1]
			_labels[k].position = Ground.at(b.pos) + Vector3(0, 1.95, 0)
			_labels[k].text = "take a book, leave a book  ·  %d" % b.held.size()


# ---------------------------------------------------------------- the two shapes, each made once

func _mesh(shape: String) -> ArrayMesh:
	if not _meshes.has(shape):
		var model := _model(shape)
		_meshes[shape] = BinsView._merged(model)
		model.free()
	return _meshes[shape]


func _model(shape: String) -> Node3D:
	var m := Node3D.new()
	if shape == "spines":
		for i in BookBox.CAP:
			var tall := 0.3 + 0.035 * (i % 3)
			Look.box(m, Vector3(0.09, tall, 0.22), Vector3(-0.27 + 0.108 * i, 0.95 + tall * 0.5, 0), SPINES[i % SPINES.size()]).set_meta("piece", i + 1)
		return m
	Look.box(m, Vector3(0.1, 0.9, 0.1), Vector3(0, 0.45, 0), WOOD.darkened(0.25))
	Look.box(m, Vector3(0.8, 0.06, 0.36), Vector3(0, 0.92, 0), WOOD)             # the floor of the cupboard
	Look.box(m, Vector3(0.8, 0.5, 0.05), Vector3(0, 1.2, 0.16), WOOD)            # its back
	for side in [-0.38, 0.38]:
		Look.box(m, Vector3(0.05, 0.5, 0.36), Vector3(side, 1.2, 0), WOOD)
	for side in [-1.0, 1.0]:  # a pitched roof
		Look.box(m, Vector3(0.52, 0.05, 0.46), Vector3(side * 0.23, 1.54, 0), Color(0.6, 0.22, 0.18), Vector3(0, 0, -side * 0.42))
	return m
