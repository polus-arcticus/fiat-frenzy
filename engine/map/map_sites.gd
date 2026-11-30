## CONTROLLER (geometry only). Questions the starting scenario asks of the real map: where the street is, where a door
## should go in a building. Pure functions of the district data: no state, no nodes.
class_name MapSites
extends RefCounted

const DOOR_WIDTH := 3.0
const DOOR_HEIGHT := 2.8


## Puts a door in the middle of the wall of building `id` that is nearest the street called `street`. Returns
## {id, edge, t, door, out, inward, along, depth, poly}, or {} if the building or street is not in the data.
static func plan_door(district: Dictionary, id: int, street: String) -> Dictionary:
	var poly := PackedVector2Array()
	for b in district.buildings:
		if int(b.id) == id:
			poly = pts(b.poly)
	var segs: Array = []
	for r in district.roads:
		if r.name == street:
			var pts := pts(r.pts)
			for k in pts.size() - 1:
				segs.append([pts[k], pts[k + 1]])
	if poly.size() < 3 or segs.is_empty():
		return {}
	var best := -1
	var best_d := INF
	for k in poly.size():
		var p := poly[k]
		var q := poly[(k + 1) % poly.size()]
		if p.distance_to(q) < DOOR_WIDTH + 2.0:
			continue
		var mid := (p + q) * 0.5
		var d := INF
		for sg in segs:
			d = minf(d, mid.distance_to(Geometry2D.get_closest_point_to_segment(mid, sg[0], sg[1])))
		if d < best_d:
			best_d = d
			best = k
	if best < 0:
		return {}
	var p := poly[best]
	var q := poly[(best + 1) % poly.size()]
	var length := p.distance_to(q)
	var along := (q - p) / length
	var out := Vector2(along.y, -along.x)  # the same outward as CityBuilder works out for this wall
	var door := p + along * length * 0.5
	var depth := 0.0
	for pt in poly:
		depth = maxf(depth, (pt - door).dot(-out))
	return {"id": id, "edge": best, "t": length * 0.5, "door": door, "out": out, "inward": -out, "along": along, "depth": depth, "poly": poly}


## The building next door to `door_of` (a plan_door layout) along `street`: the nearest one with a wall on the street long
## enough for a door and room behind it for a shop, between `min_gap` and `max_gap` metres away. Returns its id, or -1.
static func neighbour(district: Dictionary, layout: Dictionary, street: String, min_gap := 7.0, max_gap := 45.0) -> int:
	if layout.is_empty():
		return -1
	var here: Vector2 = layout.door
	var best := -1
	var best_d := INF
	for b in district.buildings:
		var id := int(b.id)
		if id == int(layout.id):
			continue
		var poly := pts(b.poly)
		var c := Vector2.ZERO
		for p in poly:
			c += p
		c /= maxi(poly.size(), 1)
		if c.distance_to(here) > max_gap + 30.0:
			continue
		var other := plan_door(district, id, street)
		if other.is_empty() or float(other.depth) < 8.0:
			continue
		var gap: float = (other.door as Vector2).distance_to(here)
		if gap >= min_gap and gap <= max_gap and gap < best_d:
			best_d = gap
			best = id
	return best


static func pts(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in range(0, flat.size() - 1, 2):
		out.append(Vector2(flat[k], flat[k + 1]))
	return out
