## The plane geometry the map's builders share. (A district's flat lists of numbers become points by MapSites.pts.)
class_name Geo
extends RefCounted


## A polygon's area, signed by which way round its corners go.
static func signed_area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		s += a.x * b.y - b.x * a.y
	return s * 0.5


static func area(poly: PackedVector2Array) -> float:
	return absf(signed_area(poly))


## The rectangle round some points (at least one).
static func bounds(points: PackedVector2Array) -> Rect2:
	var r := Rect2(points[0], Vector2.ZERO)
	for p in points:
		r = r.expand(p)
	return r


## A rectangle's corners as a polygon.
static func rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## The length of a line through some points.
static func length(line: PackedVector2Array) -> float:
	var total := 0.0
	for k in line.size() - 1:
		total += line[k].distance_to(line[k + 1])
	return total


## The point of `roads` (a district's) nearest `at`: {on, along (the street's way there), road}, or {} with no roads.
static func nearest_on_roads(at: Vector2, roads: Array) -> Dictionary:
	var best := {}
	var best_d := INF
	for r in roads:
		var pts := MapSites.pts(r.pts)
		for k in pts.size() - 1:
			var on := Geometry2D.get_closest_point_to_segment(at, pts[k], pts[k + 1])
			if at.distance_to(on) < best_d:
				best_d = at.distance_to(on)
				best = {"on": on, "along": (pts[k + 1] - pts[k]).normalized(), "road": r}
	return best


## Which way something at `at` faces to look at the nearest of `roads` (south, if there is none or it stands on it).
static func toward_street(at: Vector2, roads: Array) -> Vector2:
	var best := nearest_on_roads(at, roads)
	return (best.on - at).normalized() if not best.is_empty() and best.on != at else Vector2(0, 1)
