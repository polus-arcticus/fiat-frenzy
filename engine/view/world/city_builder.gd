## VIEW. Turns the district data (building footprints and street lines, in metres) into a few merged
## meshes plus collision: walls, windows, roofs and street ribbons. A second set of warm windows is
## switched on at night. Nothing here knows about the simulation.
class_name CityBuilder
extends RefCounted

const FLOOR_H := 3.3
const GROUND_H := 4.2
const PALETTE: Array[Color] = [
	Color(0.97, 0.82, 0.48), Color(0.92, 0.60, 0.30), Color(0.90, 0.42, 0.34), Color(0.40, 0.70, 0.56),
	Color(0.34, 0.58, 0.82), Color(0.68, 0.26, 0.34), Color(0.96, 0.90, 0.80), Color(0.62, 0.46, 0.74),
]
const ROOFS: Array[Color] = [Color(0.22, 0.18, 0.42), Color(0.56, 0.14, 0.18), Color(0.10, 0.34, 0.40)]
const BIKE_LANE := Color(0.62, 0.42, 0.36)   # a bike lane painted on the carriageway
const BIKE_TRACK := Color(0.70, 0.34, 0.30)  # and a track beside the kerb
const GLASS := Color(0.09, 0.14, 0.34)
const LIT := Color(1.0, 0.82, 0.45)
const ASPHALT := Color(0.22, 0.20, 0.30)
const SIDEWALK := Color(0.76, 0.66, 0.52)
const KERB_STONE := Color(0.78, 0.76, 0.72)  # the kerb's edge, a lighter line along the drop
const KERB_FACE := Color(0.56, 0.54, 0.50)
const KERB_STONE_W := 0.24
const QUAY := Color(0.62, 0.58, 0.52)  # the low stone wall along a bank, a bridge's parapet
const QUAY_H := 0.85          # its height: a railing's
const QUAY_W := 0.35
const QUAY_BAR := 2.4         # an unseen wall above it, this high: you can't jump into the river
const STONE := Color(0.70, 0.64, 0.56)
const GROUND := Color(0.45, 0.5, 0.38)
const INSIDE := Color(0.90, 0.86, 0.76)   # the walls inside a building with a shop in it
const FLOOR := Color(0.58, 0.52, 0.46)
const CEILING := Color(0.86, 0.84, 0.78)
const CORNICE := Color(0.97, 0.92, 0.82)
const FOOT_SHADE := 0.28  # a wall is this much darker at the street than at its colour, and richer at the top (TOP_RICH):
const TOP_RICH := 1.35    # painted into its corners, so it costs nothing (paler there, the sun burnt the top floors white)


## A growable triangle soup with vertex colours.
class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	## While a number, every vertex put in rises by it: a building stands at its floor's height (Landform.pads), plumb and
	## level on its slope. (Shapes laid on the land go through Drape instead.)
	var level := NAN

	## One triangle, wound so it faces along `nrm` (Godot's front faces are clockwise).
	func tri(a: Vector3, b: Vector3, d: Vector3, nrm: Vector3, col: Color) -> void:
		if not is_nan(level):
			a.y += level
			b.y += level
			d.y += level
		if (b - a).cross(d - a).dot(nrm) > 0.0:
			var t := b
			b = d
			d = t
		var base := v.size()
		v.append(a)
		v.append(b)
		v.append(d)
		for k in 3:
			n.append(nrm)
			c.append(col)
			i.append(base + k)

	## A wall's quad, washed from `low` along its foot (a, b) to `high` along its top (d, e).
	func washed(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nrm: Vector3, low: Color, high: Color) -> void:
		var from := c.size()
		quad(a, b, d, e, nrm, low)
		var foot := minf(a.y, b.y) + (0.0 if is_nan(level) else level)
		var head := maxf(d.y, e.y) + (0.0 if is_nan(level) else level)
		for k in range(from, c.size()):
			c[k] = low.lerp(high, clampf((v[k].y - foot) / maxf(head - foot, 0.01), 0.0, 1.0))

	## A quad given its four corners in order round the perimeter.
	func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nrm: Vector3, col: Color) -> void:
		tri(a, b, d, nrm, col)
		tri(a, d, e, nrm, col)

	func to_mesh() -> ArrayMesh:
		var m := ArrayMesh.new()
		if v.is_empty():
			return m
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = i
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

	func faces() -> PackedVector3Array:
		var f := PackedVector3Array()
		for idx in i:
			f.append(v[idx])
		return f


static func _tint(base: Color, seed_value: int, spread := 0.05) -> Color:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var f := 1.0 + r.randf_range(-spread, spread)
	return Color(clampf(base.r * f, 0, 1), clampf(base.g * f, 0, 1), clampf(base.b * f, 0, 1))


## A colour made more of itself: the same hue and brightness, more saturated.
static func _rich(col: Color) -> Color:
	return Color.from_hsv(col.h, minf(col.s * TOP_RICH, 1.0), col.v)


## Builds the whole district under a new Node3D. `district` is the parsed JSON. `openings` cuts a door into
## some buildings and makes them hollow, with a floor, a ceiling and inside walls: {building id: {edge, t,
## width, height}}, where `edge` is the footprint's wall (by index), `t` the metres along it to the door's
## middle, and `width` and `height` its size.
static func build(district: Dictionary, openings := {}) -> Node3D:
	return assemble(bake(district, openings))


## The long half of `build`: every wall, window, roof and street as plain triangle arrays (no nodes, no servers), so it can
## run on a worker thread (OffThread) while the loading picture keeps moving. `assemble` makes the nodes from it.
## `landform` is the shape of the land (Landform; none: flat, the city as it always was), drawn `datum` metres down (the views'
## floating origin: Ground.datum). A tile of a world (TileBake) draws its own square only: `clip` cuts the streets, kerbs,
## water and rows to it (buildings and paved squares are whole: each is one tile's), and `grounds` are the squares of bare
## ground it lays (its own, and any empty ones beside the world it covers). Without them, the district and a wide margin.
static func bake(district: Dictionary, openings := {}, kerbs: Kerbs = null, landform: Landform = null, datum := 0.0,
		clip := Rect2(), grounds: Array = [], around: Landform = null) -> Dictionary:
	if kerbs == null:
		kerbs = Kerbs.of(district, openings)
	var drape := Drape.on(landform, datum)
	drape.clip = clip
	var walls := Buf.new()
	var windows := Buf.new()
	var lit := Buf.new()
	var roofs := Buf.new()
	var ground := Buf.new()
	var streets := Buf.new()
	var floors := Buf.new()  # (inside the buildings with a door: walked on)
	var raised := Buf.new()
	var bar := Buf.new()  # (collision only)
	var water := Buf.new()
	var jewels := Buf.new()  # (the jewel quarter's windows: Jewels)
	var detail := {}  # (the upper windows' surrounds and balconies, by cell: FacadeDetail)
	var wet := WaterBuilder.holes_of(district.get("water", {}))  # (the ground is cut away over the water)
	var street := Buf.new()  # (shopfronts, awnings, crates and cafés: MapFrontages)
	var fronts := MapFrontages.of(district, openings)
	var shopped := {}  # building id -> {edge: true}: no plain windows at the foot of those walls
	for f in fronts:
		shopped.get_or_add(f.id, {})[f.edge] = true

	var b: Array = district.bounds
	var pad := 400.0
	var up := Vector3.UP
	var extent := Rect2(b[0] - pad, b[1] - pad, b[2] - b[0] + 2.0 * pad, b[3] - b[1] + 2.0 * pad)
	var ground_span := Vector2.ZERO
	var squares: Array = grounds if not grounds.is_empty() else [extent]
	# (The first square is the district's own; the rest, empty ones beside the world, follow `around`: the whole world's land,
	# so two of them laid by different tiles meet without a crack.)
	var beside := Drape.on(around, datum) if around != null else drape
	for k in squares.size():
		var square: Rect2 = squares[k]
		if drape.flat:
			if k == 0 and not wet.is_empty():
				WaterBuilder.flat_ground(ground, square, wet, GROUND)
			else:
				ground.quad(Vector3(square.position.x, 0, square.position.y), Vector3(square.end.x, 0, square.position.y),
					Vector3(square.end.x, 0, square.end.y), Vector3(square.position.x, 0, square.end.y), up, GROUND)
		else:
			(drape if k == 0 else beside).ground(ground, square, GROUND, wet if k == 0 else [])
	if not drape.flat:
		ground_span = drape.land.span() - Vector2(datum, datum)

	for farm in district.get("farms", []):
		if not farm.get("built", false):  # (a glasshouse of buildings: the buildings are what is seen)
			_farm(drape, ground, farm)
	drape.clip = Rect2()
	for sq in district.get("squares", []):
		_square(drape, streets, MapSites.pts(sq.poly), str(sq.get("surface", "")))
	drape.clip = clip
	for ri in district.roads.size():
		var r: Dictionary = district.roads[ri]
		_road(drape, streets, ri, MapSites.pts(r.pts), float(r.w), String(r["class"]), r.get("pave", []), r.get("bike", []), str(r.get("surface", "")), int(r.get("lanes", 0)))
	var holes: Array = []  # (the footprints with a floor inside: what is walked on there is the floor)
	for bd in district.buildings:
		if bd.has("parts") and Landmarks.style(int(bd.id)).is_empty() and not openings.has(int(bd.id)):  # (mapped in parts)
			var stands := [walls, windows, lit, roofs]
			_stand(drape, int(bd.id), MapSites.pts(bd.poly), stands)
			for part in bd.parts:
				_part(bd, part, walls, windows, lit, roofs)
			for buf in stands:
				buf.level = NAN
			continue
		for piece in Landmarks.pieces(int(bd.id), MapSites.pts(bd.poly), str(bd.get("civic", ""))):  # (usually the one: its whole footprint)
			var opening: Dictionary = openings.get(int(bd.id), {})
			if not opening.is_empty():
				holes.append(piece.pts)
			var stands := [walls, windows, lit, roofs, floors, jewels]
			var skirt := _stand(drape, int(bd.id), piece.pts, stands)
			_building(bd, walls, windows, lit, roofs, floors, opening, piece.pts, _mapped_style(bd, piece.pts, piece.style, opening), skirt, shopped.get(int(bd.id), {}), jewels, detail)
			for buf in stands:
				buf.level = NAN
	_kerbs(drape, raised, kerbs)
	FrontageBuilder.build(drape, street, lit, bar, fronts)
	var avenue := FrontageBuilder.plant(drape, bar, MapAvenues.of(district, clip), kerbs)
	WaterBuilder.build(drape, water, streets, walls, bar, district.get("water", {}), district.roads)
	var solid_faces := walls.faces()  # walls and roofs: a bill that arcs over a building comes down on its roof, not through it
	solid_faces.append_array(roofs.faces())
	solid_faces.append_array(raised.faces())  # and the pavements: you step up onto them, a board stops at them
	solid_faces.append_array(bar.faces())     # and the unseen wall over the quays
	if not drape.flat:
		solid_faces.append_array(floors.faces())  # (on hills a floor is not at the street's height: it is stood on)
	var walk := PackedVector3Array()
	if not drape.flat:
		for k in squares.size():
			walk.append_array((drape if k == 0 else beside).walk_faces(squares[k], holes))
	var slabs: Array = grounds if not grounds.is_empty() else [Rect2(b[0] - pad, b[1] - pad, b[2] - b[0] + 2.0 * pad, b[3] - b[1] + 2.0 * pad)]
	return {"layers": {"Ground": ground, "Streets": streets, "Floors": floors, "Pavements": raised, "Walls": walls, "Windows": windows, "Roofs": roofs, "Water": water, "Frontages": street, "Jewels": jewels},
		"lit": lit, "detail": detail, "solid": solid_faces, "slabs": slabs, "hills": not drape.flat,
		"walk_faces": walk, "ground_span": ground_span, "avenue": avenue}


## Stands a building on the land: its buffers (`bufs`) rise to its floor (Landform.pads: the pavement at its front), the whole of
## it at one height (its walls plumb, its roof flat). Returns how far its walls go down below the floor, to meet the ground at
## its lowest corner (a plinth on the downhill side). 0 on flat ground.
static func _stand(drape: Drape, id: int, pts: PackedVector2Array, bufs: Array) -> float:
	if drape.flat:
		return 0.0
	var level: float = float(drape.land.pads.get(id, drape.land.surface_at(pts[0]))) - drape.datum
	var lo := level
	for p in pts:
		lo = minf(lo, drape.height(p, "ground"))
	for buf in bufs:
		buf.level = level
	return level - lo + 0.3


## The quick half of `build`, on the main thread: the meshes, the night windows and the collision, under a Node3D "City".
static func assemble(baked: Dictionary, props := true) -> Node3D:
	var lit: Buf = baked.lit
	var root := Node3D.new()
	root.name = "City"
	if props:
		Landmarks.add_props(root)
	var mat := Watercolor.scenery()
	var layers: Dictionary = baked.layers
	for key in layers:
		var mi := MeshInstance3D.new()
		mi.name = key
		mi.mesh = layers[key].to_mesh()
		mi.material_override = Watercolor.water() if key == "Water" else Jewels.material() if key == "Jewels" else mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key in ["Ground", "Streets", "Floors", "Pavements", "Windows", "Water", "Jewels"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(mi)
	for colour in baked.get("avenue", {}):  # the street trees: one mesh to a colour and head, stood many times
		var rows := {}  # [variant, crystal] -> [Transform3D]
		for t: Transform3D in baked.avenue[colour]:
			var gem := Jewels.has(Vector2(t.origin.x, t.origin.z))  # (in a jewel quarter its head is crystal)
			rows.get_or_add([FrontageBuilder.variant_at(t.origin), gem], []).append(t)
			if gem:
				root.add_child(Jewels.pool(t.origin, FrontageBuilder.LEAVES[colour % FrontageBuilder.LEAVES.size()]))
		for row: Array in rows:
			var places: Array = rows[row]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = FrontageBuilder.tree(colour, row[0], row[1]).to_mesh()
			mm.instance_count = places.size()
			for k in places.size():
				mm.set_instance_transform(k, places[k])
			var trees := MultiMeshInstance3D.new()
			trees.name = "Avenue%d_%d%s" % [colour, row[0], "Gem" if row[1] else ""]
			trees.multimesh = mm
			trees.material_override = Jewels.material() if row[1] else mat
			root.add_child(trees)
	FacadeDetail.assemble(root, baked.get("detail", {}), mat)
	var lit_mi := MeshInstance3D.new()
	lit_mi.name = "LitWindows"
	lit_mi.mesh = lit.to_mesh()
	lit_mi.material_override = Watercolor.glowing()
	lit_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lit_mi.visible = false
	root.add_child(lit_mi)

	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	var wall_shape := ConcavePolygonShape3D.new()
	wall_shape.set_faces(baked.solid)
	var wc := CollisionShape3D.new()
	wc.shape = wall_shape
	body.add_child(wc)
	root.add_child(body)
	# The ground is a slab under the whole district, a body of its own: a plane sharing a body with the walls
	# stopped holding anyone up far from the origin (the player fell through it out by Battonnstraße).
	var ground_body := StaticBody3D.new()
	ground_body.name = "GroundCollision"
	ground_body.collision_layer = 1
	var low := 0.0
	if baked.get("hills", false):  # (hills: the surface to walk on, Drape.walk_faces, and the slab down at the lowest under it)
		var face_shape := ConcavePolygonShape3D.new()
		face_shape.set_faces(baked.walk_faces)
		var walk := CollisionShape3D.new()
		walk.shape = face_shape
		ground_body.add_child(walk)
		low = (baked.ground_span as Vector2).x - 2.0
	for square: Rect2 in baked.slabs:
		var slab := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(square.size.x, 2.0, square.size.y)
		slab.shape = box
		slab.position = Vector3(square.get_center().x, low - 1.0, square.get_center().y)
		ground_body.add_child(slab)
	root.add_child(ground_body)
	return root


## A building's look from what the map says of it (OsmImport._looks), where a landmark's own style doesn't already: its roof's
## shape (a gable or hip, as pitched as its `rise`, or about 35 degrees across its width) and its walls' colour (mixed into the
## watercolour palette, so a "white" or "red" doesn't shout). A building with a door cut into it keeps its flat roof (it has a
## ceiling inside).
const MAPPED_COLOUR := 0.65  # how much of a mapped colour shows through the palette's
const ROOF_PITCH := 0.7      # a roof's rise over half its width, where the map gives no rise (about 35 degrees)


static func _mapped_style(bd: Dictionary, pts: PackedVector2Array, style: Dictionary, opening: Dictionary) -> Dictionary:
	if not (bd.has("roof") or bd.has("colour")) or style.has("height"):
		return style
	var st := style.duplicate()
	if bd.has("roof") and not st.has("roof") and opening.is_empty() and str(bd.get("kind", "")) != "roof":
		st["roof"] = bd.roof
		var area := Geo.area(pts)
		var perimeter := 0.0
		for k in pts.size():
			perimeter += pts[k].distance_to(pts[(k + 1) % pts.size()])
		var half_width := area / maxf(perimeter, 0.01)  # (half the width of a long footprint)
		st["rise"] = float(bd.get("rise", clampf(half_width * ROOF_PITCH, 1.5, 7.0)))
	if bd.has("colour") and not st.has("walls"):
		var base: Color = PALETTE[absi(int(bd.id)) % PALETTE.size()]
		st["walls"] = base.lerp(bd.colour, MAPPED_COLOUR)
	if str(bd.get("kind", "")) == "greenhouse":  # (glazed all over, its roof too)
		st["walls"] = OsmImport.GLASS
		st["roof_col"] = OsmImport.GLASS.lightened(0.25)
	return st


const TIMBER := Color(0.30, 0.19, 0.13)
const BEAM := 0.16        # a timber's width
const PROUD := 0.07       # how far it stands off the plaster (past the windows' glass)


## Half-timbering on a wall above its shopfront: a beam under each storey and at the eaves, posts between the windows (which are
## every 3.2 m: _building), and a brace across each end bay of every storey.
static func _timber(walls: Buf, p: Vector2, dir: Vector2, length: float, out: Vector3, from: float, to: float) -> void:
	var along := Vector3(dir.x, 0, dir.y)
	var origin := Vector3(p.x, 0, p.y) + out * PROUD
	var bar := func(u0: float, y0: float, u1: float, y1: float) -> void:
		var a := origin + along * u0 + Vector3(0, y0, 0)
		var b := origin + along * u1 + Vector3(0, y1, 0)
		var across := out.cross(b - a).normalized() * BEAM * 0.5
		walls.quad(a - across, b - across, b + across, a + across, out, TIMBER)
	if to - from < 1.0 or length < 1.2:
		return
	var count := maxi(1, int((length - 1.2) / 3.2))
	var y := from
	while y < to - 0.2:
		bar.call(0.0, y, length, y)
		var next := minf(y + FLOOR_H, to)
		for k in count + 1:
			var u := clampf(length * k / count, BEAM * 0.5, length - BEAM * 0.5)
			bar.call(u, y, u, next)
		var bay := length / count
		var lean := minf(bay * 0.28, 0.9)
		bar.call(0.1, y, lean, next)
		bar.call(length - 0.1, y, length - lean, next)
		y = next
	bar.call(0.0, to - BEAM * 0.5, length, to - BEAM * 0.5)


## One part of a building mapped in parts (OsmImport): walls from its `min_h` up to its `h`, a row of windows a storey, a
## floor under it if it stands in the air, and its roof (or a flat top). The part's colour, else its building's.
static func _part(bd: Dictionary, part: Dictionary, walls: Buf, windows: Buf, lit: Buf, roofs: Buf) -> void:
	var pts := MapSites.pts(part.poly)
	var id := int(bd.id)
	var low := float(part.get("min_h", 0.0))
	var h := maxf(float(part.h), low + 0.5)
	var base: Color = PALETTE[absi(id) % PALETTE.size()]
	if bd.has("colour") or part.has("colour"):
		base = base.lerp(part.get("colour", bd.get("colour")), MAPPED_COLOUR)
	var plaster := _tint(base, id, 0.02)
	var rng := RandomNumberGenerator.new()
	rng.seed = id
	var turn := signf(Geo.signed_area(pts))
	var n := pts.size()
	for k in n:
		var p := pts[k]
		var q := pts[(k + 1) % n]
		var length := p.distance_to(q)
		if length < 0.5:
			continue
		var dir := (q - p) / length
		var out := Vector3(dir.y, 0, -dir.x) * turn
		walls.quad(Vector3(p.x, low, p.y), Vector3(q.x, low, q.y), Vector3(q.x, h, q.y), Vector3(p.x, h, p.y), out, plaster)
		var count := int((length - 1.2) / 3.2)
		for w in count:
			var centre := p + dir * (w + 0.5) / count * length
			var c3 := Vector3(centre.x, 0, centre.y) + out * 0.05
			var along := Vector3(dir.x, 0, dir.y)
			var y := maxf(low + 0.9, 0.9)
			var f := 0
			while y + 1.6 < h - 0.3:
				var warm := rng.randf() < 0.22
				var col := LIT if warm else _tint(GLASS, id * 31 + w * 7 + f, 0.12)
				(lit if warm else windows).quad(c3 - along * 0.62 + Vector3(0, y, 0), c3 + along * 0.62 + Vector3(0, y, 0),
					c3 + along * 0.62 + Vector3(0, y + 1.6, 0), c3 - along * 0.62 + Vector3(0, y + 1.6, 0), out, col)
				y += FLOOR_H
				f += 1
	var roof_col := _tint(ROOFS[absi(id) % ROOFS.size()], id + 5)
	if low > 0.5:
		var under := Geometry2D.triangulate_polygon(pts)
		for k in range(0, under.size(), 3):
			var t := [pts[under[k]], pts[under[k + 1]], pts[under[k + 2]]]
			walls.tri(Vector3(t[0].x, low, t[0].y), Vector3(t[1].x, low, t[1].y), Vector3(t[2].x, low, t[2].y), Vector3.DOWN, plaster.darkened(0.3))
	var st := {}
	if part.has("roof"):
		st = {"roof": part.roof, "rise": float(part.get("rise", 4.0))}
	if Landmarks.roof(st, pts, h, roofs, roof_col, walls, plaster):
		return
	var tris := Geometry2D.triangulate_polygon(pts)
	for k in range(0, tris.size(), 3):
		var t := [pts[tris[k]], pts[tris[k + 1]], pts[tris[k + 2]]]
		roofs.tri(Vector3(t[0].x, h, t[0].y), Vector3(t[1].x, h, t[1].y), Vector3(t[2].x, h, t[2].y), Vector3.UP, roof_col)


static func _building(bd: Dictionary, walls: Buf, windows: Buf, lit: Buf, roofs: Buf, floors: Buf, opening: Dictionary, pts: PackedVector2Array, style: Dictionary, skirt := 0.0, shopped := {}, jewels: Buf = null, detail := {}) -> void:
	var h: float = bd.h
	var id: int = bd.id
	var kind: String = bd.kind
	var levels: int = bd.levels
	if style.has("height"):  # a landmark, drawn with more character (see Landmarks)
		h = style.height
		levels = maxi(1, roundi(h / FLOOR_H))
	var plaster := _tint(style.walls if style.has("walls") else PALETTE[absi(id) % PALETTE.size()], id, 0.02 if style.has("walls") else 0.05)
	# a sloping top (skillion): how far down it falls at each point, along the footprint's long axis
	var skew := Landmarks.skew(pts) if style.get("roof", "") == "skillion" else {}
	var top := func(p: Vector2) -> float:
		if skew.is_empty():
			return h
		return h - float(style.get("drop", 0.0)) * clampf((p - skew.c).dot(skew.axis) / (2.0 * skew.half) + 0.5, 0.0, 1.0)
	var shopfront := plaster.darkened(0.22)
	var rng := RandomNumberGenerator.new()
	rng.seed = id
	var gh := minf(h, GROUND_H)
	var n := pts.size()
	var gems := jewels != null and Jewels.has(pts[0])
	for k in n:
		var p := pts[k]
		var q := pts[(k + 1) % n]
		var e := q - p
		var length := e.length()
		if length < 0.5:
			continue
		var dir := e / length
		var out := Vector3(e.y, 0, -e.x).normalized()
		var p0 := Vector3(p.x, 0, p.y)
		var q0 := Vector3(q.x, 0, q.y)
		var up := Vector3(0, gh, 0)
		if skirt > 0.0:  # (on a slope: its foundation, down to the ground below it)
			walls.quad(p0 - Vector3(0, skirt, 0), q0 - Vector3(0, skirt, 0), q0, p0, out, shopfront)
		var has_door: bool = not opening.is_empty() and int(opening.edge) == k
		if has_door:
			_door_wall(walls, p0, dir, length, out, gh, opening, shopfront)
		else:
			walls.washed(p0, q0, q0 + up, p0 + up, out, shopfront.darkened(FOOT_SHADE), shopfront)
			if not opening.is_empty():
				walls.quad(p0, q0, q0 + up, p0 + up, -out, INSIDE)  # the same wall from inside: solid both ways
		var top_p: float = top.call(p)
		var top_q: float = top.call(q)
		if maxf(top_p, top_q) > gh:
			walls.washed(p0 + Vector3(0, gh, 0), q0 + Vector3(0, gh, 0), q0 + Vector3(0, maxf(top_q, gh), 0), p0 + Vector3(0, maxf(top_p, gh), 0), out, plaster.darkened(FOOT_SHADE * 0.4), _rich(plaster))
		if style.is_empty() and kind != "roof" and not has_door and maxf(top_p, top_q) > gh:  # a band at its foot and a cornice at its head
			var proud := out * 0.04
			if not shopped.has(k):
				walls.quad(p0 + proud, q0 + proud, q0 + proud + Vector3(0, 0.55, 0), p0 + proud + Vector3(0, 0.55, 0), out, plaster.darkened(0.5))
			var lip := out * 0.22
			for band: float in [gh + 0.05, h]:  # (over the ground floor, and under the roof)
				var under := Vector3(0, band - 0.28, 0)
				var over := Vector3(0, band, 0)
				walls.quad(p0 + lip + under, q0 + lip + under, q0 + lip + over, p0 + lip + over, out, CORNICE)
				walls.quad(p0 + under, q0 + under, q0 + lip + under, p0 + lip + under, Vector3.DOWN, CORNICE.darkened(0.3))
		if style.get("timber", false) and not has_door:
			_timber(walls, p, dir, length, out, gh, minf(top_p, top_q))
		if kind == "roof" or length < 3.6 or has_door:
			continue
		var count := int((length - 1.2) / 3.2)
		for w in count:
			var t := (w + 0.5) / count * length
			var centre := p + dir * t
			var c3 := Vector3(centre.x, 0, centre.y) + out * 0.05
			var along := Vector3(dir.x, 0, dir.y)
			for f in levels:
				var y0 := 0.6 if f == 0 else f * FLOOR_H + 0.9
				var y1 := 3.0 if f == 0 else y0 + 1.6
				var hw := 1.0 if f == 0 else 0.62
				if f == 0 and shopped.has(k):  # (a shopfront is there)
					continue
				if y1 > minf(top_p, top_q) - 0.3:
					break
				var warm := rng.randf() < 0.22
				var buf := lit if warm else windows
				var col := LIT if warm else _tint(GLASS, id * 31 + w * 7 + f, 0.12)
				if f > 0:
					var base := 0.0 if is_nan(walls.level) else walls.level
					FacadeDetail.window(detail, Vector3(centre.x, base + y0, centre.y), out, id, w)
				if gems and f > 0 and not warm:  # (the ground floor's stay plain glass)
					var frame := along * (hw + 0.13)  # its setting, dark behind it
					var back := c3 - out * 0.02
					windows.quad(back - frame + Vector3(0, y0 - 0.13, 0), back + frame + Vector3(0, y0 - 0.13, 0),
						back + frame + Vector3(0, y1 + 0.13, 0), back - frame + Vector3(0, y1 + 0.13, 0), out, Jewels.SETTING)
					Jewels.pane(jewels, c3 - out * 0.05, along, out, hw, y0, y1, Jewels.stone(id), absi(hash(Vector3i(id, w, f))) % Jewels.BEHIND == 0)
					continue
				buf.quad(c3 - along * hw + Vector3(0, y0, 0), c3 + along * hw + Vector3(0, y0, 0),
					c3 + along * hw + Vector3(0, y1, 0), c3 - along * hw + Vector3(0, y1, 0), out, col)
	var roof_col := _tint(style.roof_col if style.has("roof_col") else ROOFS[absi(id) % ROOFS.size()], id + 5)
	Landmarks.tower(style, pts, walls, roofs, plaster, roof_col)
	if style.get("pinnacles", false):
		Landmarks.pinnacles(pts, h, walls, plaster.lightened(0.15))
	if Landmarks.roof(style, pts, h, roofs, roof_col, walls, plaster):
		return  # a hip, dome or gable roof: drawn, and it has no floor or ceiling to add
	var tris := Geometry2D.triangulate_polygon(pts)
	for k in range(0, tris.size(), 3):
		var a := pts[tris[k]]
		var bb := pts[tris[k + 1]]
		var cc := pts[tris[k + 2]]
		var nrm := Vector3.UP
		if not skew.is_empty():  # tilted: the roof's own normal, so it is lit as a slope
			nrm = (Vector3(bb.x - a.x, top.call(bb) - top.call(a), bb.y - a.y)).cross(Vector3(cc.x - a.x, top.call(cc) - top.call(a), cc.y - a.y)).normalized()
			if nrm.y < 0.0:
				nrm = -nrm
		roofs.tri(Vector3(a.x, top.call(a), a.y), Vector3(bb.x, top.call(bb), bb.y), Vector3(cc.x, top.call(cc), cc.y), nrm, roof_col)
		if not opening.is_empty():  # a floor, and a ceiling at the top of the ground floor
			floors.tri(Vector3(a.x, 0.04, a.y), Vector3(bb.x, 0.04, bb.y), Vector3(cc.x, 0.04, cc.y), Vector3.UP, FLOOR)
			roofs.tri(Vector3(a.x, gh, a.y), Vector3(bb.x, gh, bb.y), Vector3(cc.x, gh, cc.y), Vector3.DOWN, CEILING)


## A wall with a doorway cut in it: a jamb each side and a lintel over the top, seen from outside and, in the
## inside colour, from within. `p0` is where the wall starts, `dir` runs along it, `out` faces the street.
static func _door_wall(walls: Buf, p0: Vector3, dir: Vector2, length: float, out: Vector3, gh: float, opening: Dictionary, shopfront: Color) -> void:
	var along := Vector3(dir.x, 0, dir.y)
	var c: float = opening.t
	var half: float = float(opening.width) * 0.5
	var door_h: float = float(opening.height)
	var a := p0 + along * (c - half)
	var b := p0 + along * (c + half)
	var q0 := p0 + along * length
	var up := Vector3(0, gh, 0)
	var lintel := Vector3(0, door_h, 0)
	for side in 2:
		var nrm := out if side == 0 else -out
		var col := shopfront if side == 0 else INSIDE
		walls.quad(p0, a, a + up, p0 + up, nrm, col)           # left jamb
		walls.quad(b, q0, q0 + up, b + up, nrm, col)           # right jamb
		walls.quad(a + lintel, b + lintel, b + up, a + up, nrm, col)  # over the door


## A street as a ribbon along its centre line: the pavement out to the buildings on each side (`pave`: how far, [left,
## right]), with the carriageway on top and a coloured strip down the edge where the street has a bike lane or track (`bike`:
## ["lane" | "track" | "", ...], left and right: the way it is tagged in OpenStreetMap).
## What a street's paved with (its `surface`), as the colour it's drawn: asphalt where the map says nothing.
const SURFACES := {"asphalt": ASPHALT, "concrete": Color(0.52, 0.52, 0.52), "paving_stones": Color(0.55, 0.51, 0.47),
	"sett": Color(0.44, 0.41, 0.39), "cobblestone": Color(0.44, 0.41, 0.39), "unhewn_cobblestone": Color(0.47, 0.43, 0.38),
	"bricks": Color(0.56, 0.38, 0.32), "gravel": Color(0.62, 0.58, 0.50), "compacted": Color(0.60, 0.55, 0.47)}
const LANE_LINE := Color(0.86, 0.85, 0.80)
const DASH := Vector2(3.0, 9.0)  # a lane line's dash, and how far apart they start


static func _road(drape: Drape, streets: Buf, ri: int, pts: PackedVector2Array, width: float, cls: String, pave := [], bike := [], surface := "", lanes := 0) -> void:
	# (where streets overlap, at their joints and crossings, one lies a hair above the other: at one height their colours would
	# fight, pixel by pixel, and flicker)
	var lift := (ri % 4) * 0.0003
	var paved := cls == "pedestrian"
	var side_w := width + (0.0 if paved else 3.4)
	var side_col: Color = SURFACES.get(surface, STONE).lerp(STONE, 0.4) if paved else SIDEWALK
	var road_col: Color = SURFACES.get(surface, ASPHALT)
	var reach := [side_w * 0.5, side_w * 0.5]  # how far the pavement runs out on the left and the right
	if pave.size() == 2:
		reach = [maxf(float(pave[0]), side_w * 0.5), maxf(float(pave[1]), side_w * 0.5)]
	for k in pts.size() - 1:
		var p := pts[k]
		var q := pts[k + 1]
		var e := q - p
		if e.length() < 0.1:
			continue
		var dir := e.normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var ext := dir * width * 0.35  # overlap the joints so corners don't gap
		if paved:  # level paving, wall to wall (a street with kerbs has its pavements raised: Kerbs, _kerbs)
			for side in 2:
				var sgn := 1.0 if side == 1 else -1.0  # the right-hand side is along +nrm
				_band(drape, streets, ri, p - ext, q + ext, nrm * sgn, 0.0, float(reach[side]), 0.015 + lift, side_col)
		else:
			_strip(drape, streets, ri, p - ext, q + ext, nrm, width * 0.5, 0.03 + lift, road_col)
			if lanes >= 2 and road_col == ASPHALT:  # (painted lines on asphalt: a dashed one between each lane)
				for lane in range(1, lanes):
					var off := -width * 0.5 + width * float(lane) / float(lanes)
					var t := 0.0
					while t + DASH.x <= e.length():
						var a := p + dir * t + nrm * off
						_strip(drape, streets, ri, a, a + dir * DASH.x, nrm, 0.07, 0.034, LANE_LINE)
						t += DASH.y
		for side in mini(bike.size(), 2):
			var kind := String(bike[side])
			if kind == "":
				continue
			var sgn := 1.0 if side == 1 else -1.0
			if kind == "lane":  # inside the carriageway, along its edge
				_band(drape, streets, ri, p - ext, q + ext, nrm * sgn, width * 0.5 - 1.5, width * 0.5, 0.04 + lift, BIKE_LANE)
			else:               # a track: on the pavement, beside the kerb
				_band(drape, streets, ri, p - ext, q + ext, nrm * sgn, width * 0.5, width * 0.5 + 1.8, Kerbs.HEIGHT + 0.01, BIKE_TRACK)


const SQUARE_Y := 0.012       # above the ground, under the streets crossing it
const JOINT_EVERY := 3.0      # metres between the paving's joints, across it both ways
const JOINT_WIDE := 0.09


const FIELD_Y := 0.008        # above the ground and the parks, under the water, the squares and the streets
## A farm's rows by its kind: how wide, and the two colours they take in turn (a field's by its crop).
const ROWS := {
	"grain": [5.0, Color(0.83, 0.71, 0.36), Color(0.74, 0.62, 0.30)],
	"cotton": [5.0, Color(0.55, 0.45, 0.33), Color(0.84, 0.84, 0.78)],
	"coffee_beans": [4.0, Color(0.34, 0.5, 0.28), Color(0.45, 0.33, 0.25)],
	"quarry": [6.0, Color(0.66, 0.6, 0.5), Color(0.58, 0.53, 0.46)],  # (mining ground: bare earth and stone)
	"mine": [6.0, Color(0.5, 0.46, 0.42), Color(0.44, 0.4, 0.37)],
	"fruit": [3.0, Color(0.45, 0.60, 0.33), Color(0.55, 0.43, 0.32)],
	"allotment": [7.0, Color(0.44, 0.60, 0.31), Color(0.57, 0.45, 0.31)],
	"glasshouse": [3.0, Color(0.80, 0.88, 0.90), Color(0.62, 0.73, 0.78)],
}


## A farm's ground (OsmFarms): rows along its longest side.
static func _farm(drape: Drape, ground: Buf, farm: Dictionary) -> void:
	var poly: PackedVector2Array = farm.poly
	var look: Array = ROWS.get(farm.crop if farm.kind == "field" else farm.kind, ROWS.allotment)  # (a new crop: as a garden)
	var along := Vector2.RIGHT
	var longest := 0.0
	for i in poly.size():
		var side := poly[(i + 1) % poly.size()] - poly[i]
		if side.length() > longest:
			longest = side.length()
			along = side.normalized()
	var across := along.orthogonal()
	var lo := Vector2(INF, INF)  # (the polygon's extent: x along the rows, y across them)
	var hi := -lo
	for p in poly:
		var q := Vector2(p.dot(along), p.dot(across))
		lo = lo.min(q)
		hi = hi.max(q)
	var wide: float = look[0]
	for k in ceili((hi.y - lo.y) / wide):
		var from := lo.y + k * wide
		var strip := PackedVector2Array()
		for corner in [Vector2(lo.x - 1.0, from), Vector2(hi.x + 1.0, from), Vector2(hi.x + 1.0, from + wide), Vector2(lo.x - 1.0, from + wide)]:
			strip.append(along * corner.x + across * corner.y)
		for piece in Geometry2D.intersect_polygons(strip, poly):
			drape.poly(ground, piece, FIELD_Y, look[1 + k % 2], "ground")


## A paved square (or pedestrian area): its slabs in the surface's colour, jointed in a grid.
static func _square(drape: Drape, streets: Buf, poly: PackedVector2Array, surface: String) -> void:
	var col: Color = SURFACES.get(surface, STONE).lerp(STONE, 0.45)
	drape.poly(streets, poly, SQUARE_Y, col, "surface")
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	if box.size.x > 400.0 or box.size.y > 400.0:
		return
	var joint := col.darkened(0.14)
	for axis in 2:
		var u := ceilf(box.position[axis] / JOINT_EVERY) * JOINT_EVERY
		while u < box.end[axis]:
			var strip := PackedVector2Array()
			var lo: float = box.position[1 - axis]
			var hi: float = box.end[1 - axis]
			for corner in [Vector2(u, lo), Vector2(u + JOINT_WIDE, lo), Vector2(u + JOINT_WIDE, hi), Vector2(u, hi)]:
				strip.append(corner if axis == 0 else Vector2(corner.y, corner.x))
			for piece in Geometry2D.intersect_polygons(strip, poly):
				drape.poly(streets, piece, SQUARE_Y + 0.001, joint, "surface")
			u += JOINT_EVERY


## The raised pavements (Kerbs): their tops, their sides down to the road, and a lighter kerb stone along each kerb line, all
## on the street's surface (a bridge's pavements on its deck). A side whose outside is pavement too (a seam where a pavement was
## cut in pieces: more than half of them) has no drop to show, and is left out.
static func _kerbs(drape: Drape, buf: Buf, kerbs: Kerbs) -> void:
	var h := Kerbs.HEIGHT
	for pi in kerbs.pieces.size():
		var poly: PackedVector2Array = kerbs.pieces[pi]
		var road: int = kerbs.piece_roads[pi] if pi < kerbs.piece_roads.size() else -1
		drape.poly(buf, poly, h, SIDEWALK, "surface", road)
		for i in poly.size():  # (counter-clockwise: the outside of an edge a->b is to its right)
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var e := b - a
			if e.length() < 0.01:
				continue
			var out := Vector2(e.y, -e.x).normalized()
			if kerbs.height_at((a + b) * 0.5 + out * 0.05) > 0.0 and not drape.land.is_bridge(road):
				continue  # (a seam: pavement both sides)
			drape.wall(buf, a, b, 0.0, h, Vector3(out.x, 0.0, out.y), KERB_FACE, "surface", road)
	for e in kerbs.edges:
		var a: Vector2 = e.a
		var b: Vector2 = e.b
		var n: Vector2 = e.side * KERB_STONE_W  # (on the pavement, from the drop inward)
		drape.quad(buf, a, b, b + n, a + n, h + 0.004, KERB_STONE, "surface", int(e.get("road", -1)))


## A band along the street from `inner` to `outer` metres to one side of its centre line, `y` over its surface.
static func _band(drape: Drape, streets: Buf, ri: int, p: Vector2, q: Vector2, side: Vector2, inner: float, outer: float, y: float, col: Color) -> void:
	drape.quad(streets, p + side * inner, p + side * outer, q + side * outer, q + side * inner, y, col, "surface", ri)


static func _strip(drape: Drape, streets: Buf, ri: int, p: Vector2, q: Vector2, nrm: Vector2, half: float, y: float, col: Color) -> void:
	drape.quad(streets, p + nrm * half, p - nrm * half, q - nrm * half, q + nrm * half, y, col, "surface", ri)
