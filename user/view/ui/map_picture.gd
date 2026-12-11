## VIEW (helper). A district drawn flat, from the same data as the city: farm land, water, streets and buildings, north up.
## Made into meshes once, then drawn at any centre and scale on any Control: the full-screen map (MapScreen) and the phone's
## (PhoneScreen).
class_name MapPicture
extends RefCounted

const PAPER := Color(0.93, 0.9, 0.8)
const BUILDING := Color(0.74, 0.69, 0.6)
const WATER := Color(0.62, 0.76, 0.84)
const FARMS := {"grain": Color(0.90, 0.80, 0.50), "cotton": Color(0.77, 0.69, 0.60), "coffee_beans": Color(0.62, 0.5, 0.42), "quarry": Color(0.74, 0.7, 0.62), "mine": Color(0.62, 0.58, 0.54), "fruit": Color(0.80, 0.55, 0.52), "allotment": Color(0.70, 0.78, 0.55),
	"glasshouse": Color(0.78, 0.86, 0.88)}
const ROAD_COLORS := {"primary": Color(0.96, 0.78, 0.45), "secondary": Color(0.97, 0.86, 0.58), "tertiary": Color(0.98, 0.92, 0.72), "pedestrian": Color(0.84, 0.88, 0.76)}
const ROAD_DEFAULT := Color(0.98, 0.96, 0.9)
const TRAFFIC := Color(0.92, 0.22, 0.45)  # the foot traffic's wash: a raspberry, unlike any street or ground on the map
const TRAFFIC_FROM := 0.07  # (about half of a city's stretches are under this, and left bare)

## [{text, pos, major}]: one label a street, on its longest way.
var names: Array = []

var _meshes: Array[ArrayMesh] = []  # farms, water, roads, buildings: bottom first


func _init(district: Dictionary) -> void:
	var rv := PackedVector3Array()
	var rc := PackedColorArray()
	for r in district.roads:
		var pts := PackedVector2Array()
		for k in range(0, r.pts.size(), 2):
			pts.append(Vector2(r.pts[k], r.pts[k + 1]))
		var col: Color = ROAD_COLORS.get(String(r["class"]), ROAD_DEFAULT)
		var half := clampf(float(r.w), 3.0, 12.0) * 0.5
		for k in pts.size() - 1:
			var a := pts[k]
			var b := pts[k + 1]
			if a.distance_to(b) < 0.1:
				continue
			var n := (b - a).normalized().orthogonal() * half
			for v in [a + n, a - n, b - n, a + n, b - n, b + n]:
				rv.append(Vector3(v.x, v.y, 0))
				rc.append(col)
		var name := String(r.name)
		if name != "" and pts.size() >= 2:
			names.append({"text": name, "pos": pts[pts.size() / 2], "major": String(r["class"]) in ["primary", "secondary", "tertiary"], "n": pts.size()})
	var wv := PackedVector3Array()  # the water (OsmWater), under the streets: the bridges cross it
	var wc := PackedColorArray()
	for poly in district.get("water", {}).get("pieces", []):
		for i in Geometry2D.triangulate_polygon(poly):
			wv.append(Vector3(poly[i].x, poly[i].y, 0))
			wc.append(WATER)
	var fv := PackedVector3Array()  # the farm land (OsmFarms), under everything built
	var fc := PackedColorArray()
	for farm in district.get("farms", []):
		var field: PackedVector2Array = farm.poly
		var col: Color = FARMS.get(farm.crop if farm.kind == "field" else farm.kind, FARMS.allotment)  # (a new crop: as a garden)
		for i in Geometry2D.triangulate_polygon(field):
			fv.append(Vector3(field[i].x, field[i].y, 0))
			fc.append(col)
	var bv := PackedVector3Array()
	var bc := PackedColorArray()
	for b in district.buildings:
		var pts := PackedVector2Array()
		for k in range(0, b.poly.size(), 2):
			pts.append(Vector2(b.poly[k], b.poly[k + 1]))
		var tris := Geometry2D.triangulate_polygon(pts)
		var shade := 1.0 - float(absi(int(b.id)) % 7) * 0.012
		var col := BUILDING * shade
		col.a = 1.0
		for i in tris:
			bv.append(Vector3(pts[i].x, pts[i].y, 0))
			bc.append(col)
	_meshes = [_mesh(fv, fc), _mesh(wv, wc), _mesh(rv, rc), _mesh(bv, bc)]
	# one label per street: its longest way (the others repeat it)
	var best := {}
	for n in names:
		if not best.has(n.text) or n.n > best[n.text].n:
			best[n.text] = n
	names = best.values()


## Draws it on `on` with `centre` (a place in the world) in the middle of `size`, `scale` pixels to the metre.
func draw(on: Control, size: Vector2, centre: Vector2, scale: float) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	on.draw_set_transform(size * 0.5 - centre * scale, 0.0, Vector2(scale, scale))
	for m in _meshes:
		on.draw_mesh(m, null)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Where people walk (MapTraffic's streets, as the passersby do), over the picture: a warm wash along each street, wider and
## stronger the more pass; the quietest are left bare. `to_screen`: a place in the world -> a point on `on`, `scale` pixels a metre.
static func draw_traffic(on: Control, streets: Array, to_screen: Callable, scale: float, view: Rect2) -> void:
	for s in streets:
		if s.heat < TRAFFIC_FROM:
			continue
		var a: Vector2 = to_screen.call(s.a)
		var b: Vector2 = to_screen.call(s.b)
		if not (view.has_point(a) or view.has_point(b)):
			continue
		var strong := sqrt(float(s.heat))  # (a few stretches carry most: the root keeps the middling ones in sight)
		on.draw_line(a, b, Color(TRAFFIC, 0.25 + 0.55 * strong), maxf(2.0, (3.0 + 9.0 * strong) * scale), true)


func _mesh(verts: PackedVector3Array, colors: PackedColorArray) -> ArrayMesh:
	var m := ArrayMesh.new()
	if verts.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = colors
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
