## VIEW. A tile's water with some depth to it (OsmWater): it lies DEPTH below its banks, the ground cut away over it, with a
## stone quay going down into it, a paler band where it laps the stone, and the bridges standing over it on piers, the water
## running on underneath. Only looked at: what is walked on and what is solid are as they were (the water is walled off).
class_name WaterBuilder
extends RefCounted

const WATER := Color(0.22, 0.42, 0.56)
const SHALLOW := Color(0.42, 0.62, 0.64)  # the band along the quay
const DEPTH := 2.2        # metres the water lies under its banks
const FOOT := 0.8         # how far under the water a quay or a pier goes
const BAND := 1.1         # how far out from the stone the paler water reaches
const DECK := 0.8         # a bridge's thickness
const DECK_TOP := Color(0.68, 0.66, 0.63)
const PIER_EVERY := 22.0
const PIER := 1.6         # a pier's thickness along the bridge
const CELL := 40.0        # the bare ground is cut in squares of this


## The water itself into `surface`; its quays, parapets, undersides and piers into `walls`; the decks' tops into `streets`;
## the unseen wall over the quays into `bar`.
static func build(drape: Drape, surface: CityBuilder.Buf, streets: CityBuilder.Buf, walls: CityBuilder.Buf, bar: CityBuilder.Buf,
		water: Dictionary, roads: Array) -> void:
	var channel: Array = water.get("channel", water.get("pieces", []))
	for poly in channel:
		drape.poly(surface, poly, -DEPTH, WATER, "land")
	for e in water.get("edges", []):
		_edge(drape, surface, walls, bar, e, channel)
	for deck in water.get("decks", []):
		drape.poly(streets, deck.poly, 0.002, DECK_TOP, "surface", deck.road)
		_underside(drape, walls, deck)
	for r in roads:
		if r.get("bridge", false):
			_piers(drape, walls, r, roads.find(r), channel)


# A low stone wall along an edge: down into the water at a bank, only as deep as the deck along a bridge.
static func _edge(drape: Drape, surface: CityBuilder.Buf, walls: CityBuilder.Buf, bar: CityBuilder.Buf, e: Dictionary, channel: Array) -> void:
	var a: Vector2 = e.a
	var b: Vector2 = e.b
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x) * CityBuilder.QUAY_W * 0.5
	var a0 := a - d * CityBuilder.QUAY_W * 0.5  # (a little past each end, so the corners close)
	var b0 := b + d * CityBuilder.QUAY_W * 0.5
	var over: bool = e.get("over", false)
	var foot := -DECK if over else -(DEPTH + FOOT)
	var corners := [a0 + n, b0 + n, b0 - n, a0 - n]
	for i in 4:
		var p: Vector2 = corners[i]
		var q: Vector2 = corners[(i + 1) % 4]
		var out := Vector3((p + q).x * 0.5 - (a0 + b0).x * 0.5, 0.0, (p + q).y * 0.5 - (a0 + b0).y * 0.5).normalized()
		drape.wall(walls, p, q, foot, CityBuilder.QUAY_H, out, CityBuilder.QUAY)
	drape.quad(walls, corners[0], corners[1], corners[2], corners[3], CityBuilder.QUAY_H, CityBuilder.QUAY.lightened(0.08))
	drape.wall(bar, a, b, CityBuilder.QUAY_H, CityBuilder.QUAY_BAR, Vector3(n.x, 0, n.y).normalized(), CityBuilder.QUAY)
	if over:
		return
	var side := n.normalized()
	var mid := (a + b) * 0.5
	if not channel.any(func(poly): return Geometry2D.is_point_in_polygon(mid + side * 0.5, poly)):
		side = -side
	drape.quad(surface, a, b, b + side * BAND, a + side * BAND, -DEPTH + 0.02, SHALLOW, "land")


static func _underside(drape: Drape, walls: CityBuilder.Buf, deck: Dictionary) -> void:
	var parts: Array = [deck.poly]
	if drape.clip.has_area():
		parts = Geometry2D.intersect_polygons(deck.poly, Geo.rect_poly(drape.clip))
	var at := func(p: Vector2) -> Vector3: return Vector3(p.x, drape.height(p, "surface", deck.road) - DECK, p.y)
	for part: PackedVector2Array in parts:
		var t := Geometry2D.triangulate_polygon(part)
		for k in range(0, t.size(), 3):
			walls.tri(at.call(part[t[k]]), at.call(part[t[k + 1]]), at.call(part[t[k + 2]]), Vector3.DOWN, CityBuilder.QUAY.darkened(0.15))


# Piers under a bridge, every PIER_EVERY metres along it, where there is water to stand in.
static func _piers(drape: Drape, walls: CityBuilder.Buf, road: Dictionary, ri: int, channel: Array) -> void:
	var pts := MapSites.pts(road.pts)
	var half := float(road.w) * 0.5 + 0.5
	var along := PIER_EVERY * 0.5
	for k in pts.size() - 1:
		var length := pts[k].distance_to(pts[k + 1])
		var d := (pts[k + 1] - pts[k]).normalized()
		var n := Vector2(-d.y, d.x) * half
		while along < length:
			var p := pts[k] + d * along
			along += PIER_EVERY
			if (drape.clip.has_area() and not drape.clip.has_point(p)) or not channel.any(func(poly): return Geometry2D.is_point_in_polygon(p, poly)):
				continue
			var top := drape.height(p, "surface", ri) - DECK
			var low := drape.height(p, "land") - DEPTH - FOOT
			var c := [p + n - d * PIER * 0.5, p + n + d * PIER * 0.5, p - n + d * PIER * 0.5, p - n - d * PIER * 0.5]
			for i in 4:
				var u: Vector2 = c[i]
				var v: Vector2 = c[(i + 1) % 4]
				var out := (u + v) * 0.5 - p
				walls.quad(Vector3(u.x, low, u.y), Vector3(v.x, low, v.y), Vector3(v.x, top, v.y), Vector3(u.x, top, u.y),
					Vector3(out.x, 0, out.y).normalized(), CityBuilder.QUAY.darkened(0.06))
		along -= length


## `channel` as holes to cut with (`holed`): [[outline, its box]].
static func holes_of(water: Dictionary) -> Array:
	return water.get("channel", water.get("pieces", [])).map(func(p): return [p, Geo.bounds(p)])


## Flat bare ground over `square`, but for the water.
static func flat_ground(ground: CityBuilder.Buf, square: Rect2, holes: Array, col: Color) -> void:
	var emit := func(a: Vector2, b: Vector2, c: Vector2):
		ground.tri(Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(c.x, 0, c.y), Vector3.UP, col)
	var nx := maxi(1, ceili(square.size.x / CELL))
	var ny := maxi(1, ceili(square.size.y / CELL))
	var step := square.size / Vector2(nx, ny)
	for j in ny:
		for i in nx:
			var at := square.position + Vector2(i, j) * step
			holed(PackedVector2Array([at, at + Vector2(step.x, 0), at + step]), holes, emit)
			holed(PackedVector2Array([at, at + step, at + Vector2(0, step.y)]), holes, emit)


## What is left of a triangle with the `holes` cut out of it, given to `emit` as triangles. Where a hole would lie wholly
## inside (an island of water), or the pieces can't be triangulated, the triangle is quartered and each quarter cut.
static func holed(tri: PackedVector2Array, holes: Array, emit: Callable, depth := 0) -> void:
	var box := Geo.bounds(tri)
	var near := holes.filter(func(h): return (h[1] as Rect2).intersects(box))
	if near.is_empty():
		emit.call(tri[0], tri[1], tri[2])
		return
	var shape := tri.duplicate()
	if Geometry2D.is_polygon_clockwise(shape):
		shape.reverse()
	var pieces: Array = [shape]
	var split := false
	for h in near:
		var next: Array = []
		for p in pieces:
			for q in Geometry2D.clip_polygons(p, h[0]):
				split = split or Geometry2D.is_polygon_clockwise(q)
				next.append(q)
		pieces = next
		if split:
			break
	var out: Array = []
	if not split:
		for p: PackedVector2Array in pieces:
			var t := Geometry2D.triangulate_polygon(p)
			split = split or (t.is_empty() and Geo.area(p) > 0.5)
			for k in range(0, t.size(), 3):
				out.append([p[t[k]], p[t[k + 1]], p[t[k + 2]]])
	if not split:
		for t in out:
			emit.call(t[0], t[1], t[2])
		return
	if depth >= 6:
		return
	var ab := (tri[0] + tri[1]) * 0.5
	var bc := (tri[1] + tri[2]) * 0.5
	var ca := (tri[2] + tri[0]) * 0.5
	for quarter in [[tri[0], ab, ca], [ab, tri[1], bc], [ca, bc, tri[2]], [ab, bc, ca]]:
		holed(PackedVector2Array(quarter), holes, emit, depth + 1)


## Where the water leaves the world (`sides` of the tile's `square` with no tile beyond: Vector2i steps), a face from the bank
## down into it: otherwise one sees under the ground past it.
static func ends(drape: Drape, walls: CityBuilder.Buf, water: Dictionary, square: Rect2, sides: Array) -> void:
	var corners := [square.position, Vector2(square.end.x, square.position.y), square.end, Vector2(square.position.x, square.end.y)]
	var side_of := {Vector2i(0, -1): 0, Vector2i(1, 0): 1, Vector2i(0, 1): 2, Vector2i(-1, 0): 3}
	for step: Vector2i in sides:
		var k: int = side_of[step]
		var line := PackedVector2Array([corners[k], corners[(k + 1) % 4]])
		for poly in water.get("channel", []):
			for piece in Geometry2D.intersect_polyline_with_polygon(line, poly):
				drape.wall(walls, piece[0], piece[piece.size() - 1], -(DEPTH + FOOT), 0.0, Vector3(-step.x, 0, -step.y), CityBuilder.QUAY, "land")
