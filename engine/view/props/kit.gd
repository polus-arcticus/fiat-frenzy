## VIEW PART. A model built from boxes, drums and blobs, merged into one mesh. `Look.box` makes a node a box, which is right for
## a rig (a person's parts move) but for a stall or truck means 40 to 100 nodes and as many draws; a Kit writes every piece into
## one vertex-coloured buffer (as the city does: CityBuilder.Buf) and `bake` puts one mesh in the scene. The same arguments as
## Look's (size, position, colour, rotation in the node's own order), so a model moves over a line at a time. Words and what must
## move or collide are nodes, put in `root`.
##   var kit := Kit.new(parent)
##   kit.box(Vector3(2, 1, 1), Vector3(0, 0.5, 0), Color.RED)
##   kit.bake()
class_name Kit
extends RefCounted

const RADIAL := 16        # sides of a drum
const RINGS := 7          # bands of a blob (and twice as many round it)

## Where the model goes, and where its words and other nodes do.
var root: Node3D
var _buf := CityBuilder.Buf.new()


func _init(into: Node3D) -> void:
	root = into


## A box, `size` across, centred on `at`, turned by `rot` (as Node3D.rotation).
func box(size: Vector3, at: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	var t := Transform3D(Basis.from_euler(rot), at)
	var h := size * 0.5
	for axis in 3:
		for side in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var c := n * h[axis]
			_quad(t, c - u - v, c + u - v, c + u + v, c - u + v, n, col)


## A drum standing along y (tip it with `rot`: a wheel, a tank, a pole), `length` long.
func cylinder(radius: float, length: float, at: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	var t := Transform3D(Basis.from_euler(rot), at)
	var half := length * 0.5
	for k in RADIAL:
		var a := TAU * k / RADIAL
		var b := TAU * (k + 1) / RADIAL
		var pa := Vector3(cos(a) * radius, 0, sin(a) * radius)
		var pb := Vector3(cos(b) * radius, 0, sin(b) * radius)
		var out := Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5))
		_quad(t, pa + Vector3(0, -half, 0), pb + Vector3(0, -half, 0), pb + Vector3(0, half, 0), pa + Vector3(0, half, 0), out, col)
		_tri(t, Vector3(0, half, 0), pa + Vector3(0, half, 0), pb + Vector3(0, half, 0), Vector3.UP, col)
		_tri(t, Vector3(0, -half, 0), pb + Vector3(0, -half, 0), pa + Vector3(0, -half, 0), Vector3.DOWN, col)


## A squashed sphere (loaves, sacks, a lemon): `size` is its full width, height and depth.
func blob(size: Vector3, at: Vector3, col: Color) -> void:
	var t := Transform3D(Basis.IDENTITY, at)
	var semi := size * 0.5
	var ring := func(r: int, k: int) -> Vector3:
		var lat := PI * (float(r) / RINGS - 0.5)
		var lon := TAU * k / (RINGS * 2)
		return Vector3(cos(lat) * cos(lon) * semi.x, sin(lat) * semi.y, cos(lat) * sin(lon) * semi.z)
	for r in RINGS:
		for k in RINGS * 2:
			var a: Vector3 = ring.call(r, k)
			var b: Vector3 = ring.call(r, k + 1)
			var c: Vector3 = ring.call(r + 1, k + 1)
			var d: Vector3 = ring.call(r + 1, k)
			var mid := (a + b + c + d) * 0.25
			var n := Vector3(mid.x / (semi.x * semi.x), mid.y / (semi.y * semi.y), mid.z / (semi.z * semi.z)).normalized()
			_quad(t, a, b, c, d, n, col)


## Words painted on a board that faces the street (-z): a label node, in `root`.
static func words(kit: Kit, text: String, at: Vector3, size := 0.0042, col := Look.INK) -> void:
	var l := Look.label3d(kit.root, text, at, 40)
	l.rotation.y = PI
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.no_depth_test = false
	l.fixed_size = false
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0


## Puts the model in the scene: one mesh, in the watercolour. Returns it (null if nothing was drawn).
func bake(mesh_name := "Model") -> MeshInstance3D:
	if _buf.v.is_empty():
		return null
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = _buf.to_mesh()
	mi.material_override = Watercolor.surface()
	root.add_child(mi)
	return mi


func _quad(t: Transform3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	_buf.quad(t * a, t * b, t * c, t * d, t.basis * n, col.srgb_to_linear())  # (a vertex colour is linear; Look's tint was sRGB)


func _tri(t: Transform3D, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	_buf.tri(t * a, t * b, t * c, t.basis * n, col.srgb_to_linear())
