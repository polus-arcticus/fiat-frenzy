## VIEW. Depth on the upper floors: round every window a sill, a lintel and two jambs standing off the wall, and on some
## buildings balconies. One model of each, stood at every window in cells of the map, and a cell is drawn only when the camera
## is near it. Nothing here is solid.
class_name FacadeDetail
extends RefCounted

const CELL := 96.0
const SEEN := 130.0          # a cell is drawn this near (to its middle)
const BALCONIED := 4         # one building in so many has balconies, on every other window along
const STONE := Color(0.95, 0.90, 0.80)
const IRON := Color(0.16, 0.12, 0.24)


## Notes a window of building `id` in `detail` (cell -> {frames, balconies}): `foot` the middle of its bottom edge on the wall,
## `out` from it, `column` which one along the wall.
static func window(detail: Dictionary, foot: Vector3, out: Vector3, id: int, column: int) -> void:
	var cell := Vector2i(floori(foot.x / CELL), floori(foot.z / CELL))
	var here: Dictionary = detail.get_or_add(cell, {"frames": [], "balconies": []})
	var stand := Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), foot)
	here.frames.append(stand)
	if absi(hash(id)) % BALCONIED == 0 and column % 2 == 0:
		here.balconies.append(stand)


## The nodes, under `root`: for each cell a MultiMesh of surrounds and one of balconies.
static func assemble(root: Node3D, detail: Dictionary, material: Material) -> void:
	if detail.is_empty():
		return
	var models := {"frames": _frame().to_mesh(), "balconies": _balcony().to_mesh()}
	for cell: Vector2i in detail:
		for kind: String in models:
			var places: Array = detail[cell][kind]
			if places.is_empty():
				continue
			var middle := Vector3.ZERO
			for t: Transform3D in places:
				middle += t.origin / places.size()
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = models[kind]
			mm.instance_count = places.size()
			for k in places.size():
				var t: Transform3D = places[k]
				mm.set_instance_transform(k, Transform3D(t.basis, t.origin - middle))
			var node := MultiMeshInstance3D.new()
			node.name = "%s_%d_%d" % [kind.capitalize(), cell.x, cell.y]
			node.position = middle
			node.multimesh = mm
			node.material_override = material
			node.visibility_range_end = SEEN
			node.visibility_range_end_margin = 8.0
			root.add_child(node)


# The surround of an upper window (1.24 wide and 1.6 tall, its foot at the origin, facing +z).
static func _frame() -> CityBuilder.Buf:
	var b := CityBuilder.Buf.new()
	_box(b, Vector3(-0.92, -0.18, 0.0), Vector3(0.92, 0.0, 0.34), STONE)               # sill
	_box(b, Vector3(-0.86, 1.6, 0.0), Vector3(0.86, 1.82, 0.27), STONE)                # lintel
	_box(b, Vector3(-0.8, 0.0, 0.0), Vector3(-0.64, 1.6, 0.22), STONE.darkened(0.08))  # jambs
	_box(b, Vector3(0.64, 0.0, 0.0), Vector3(0.8, 1.6, 0.22), STONE.darkened(0.08))
	return b


# A balcony under such a window: a slab, and an iron rail on posts round it.
static func _balcony() -> CityBuilder.Buf:
	var b := CityBuilder.Buf.new()
	_box(b, Vector3(-1.05, -0.34, 0.0), Vector3(1.05, -0.16, 0.95), STONE.darkened(0.12))
	_box(b, Vector3(-1.05, 0.74, 0.87), Vector3(1.05, 0.82, 0.95), IRON)
	for side in [-1.0, 1.0]:
		_box(b, Vector3(minf(side * 1.05, side * 0.97), 0.74, 0.0), Vector3(maxf(side * 1.05, side * 0.97), 0.82, 0.87), IRON)
	for k in 7:
		var x := -1.01 + k * (2.02 / 6.0)
		_box(b, Vector3(x - 0.025, -0.16, 0.88), Vector3(x + 0.025, 0.74, 0.93), IRON)
	return b


# A box from `lo` to `hi`, without the face against the wall.
static func _box(b: CityBuilder.Buf, lo: Vector3, hi: Vector3, col: Color) -> void:
	var p := func(x: int, y: int, z: int) -> Vector3: return Vector3(hi.x if x else lo.x, hi.y if y else lo.y, hi.z if z else lo.z)
	b.quad(p.call(0, 0, 1), p.call(1, 0, 1), p.call(1, 1, 1), p.call(0, 1, 1), Vector3(0, 0, 1), col)
	b.quad(p.call(0, 1, 0), p.call(1, 1, 0), p.call(1, 1, 1), p.call(0, 1, 1), Vector3.UP, col)
	b.quad(p.call(0, 0, 0), p.call(1, 0, 0), p.call(1, 0, 1), p.call(0, 0, 1), Vector3.DOWN, col.darkened(0.25))
	b.quad(p.call(0, 0, 0), p.call(0, 0, 1), p.call(0, 1, 1), p.call(0, 1, 0), Vector3.LEFT, col.darkened(0.1))
	b.quad(p.call(1, 0, 0), p.call(1, 0, 1), p.call(1, 1, 1), p.call(1, 1, 0), Vector3.RIGHT, col.darkened(0.1))
