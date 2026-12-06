## Which buildings of a tile have a way up to an upgrade room (Banks), read off its map: every **bank** (a building the map
## tags amenity=bank, or the one a mapped bank point is in or beside), and on a tile with none, its largest commercial or office
## building. The door is on a wall that can be walked up to, the one nearest a street. Never saved: made again on every build.
class_name BankBranches
extends RefCounted

const OFFICES := ["commercial", "office"]
const NEAR_POINT := 10.0   # metres from a bank point to the building it stands for, if in none
const WIDTH := 2.6         # a wall shorter than this takes no door
const STEP_OUT := 1.2      # the ground in front of the door that must be free


## The doors of the tile `tile_key` with the map `district`: [{at, facing, name, building}], `name` "bank" or "offices".
static func of(district: Dictionary, tile_key: String) -> Array:
	var rect := TileKey.rect(tile_key)
	var buildings: Array = district.get("buildings", [])
	var banks: Array = buildings.filter(func(b): return b.get("bank", false))
	for point in district.get("banks", []):
		var b := _holding(buildings, Vector2(point[0], point[1]))
		if not b.is_empty() and not b in banks:
			banks.append(b)
	var out := _doors(district, banks, rect, "bank")
	if not out.is_empty():
		return out
	var offices: Array = buildings.filter(func(b): return str(b.get("kind", "")) in OFFICES)
	offices.sort_custom(func(a, b): return _area(a) > _area(b))
	for b in offices:  # (the largest that can take a door)
		out = _doors(district, [b], rect, "offices")
		if not out.is_empty():
			return out
	return []


static func _doors(district: Dictionary, chosen: Array, rect: Rect2, called: String) -> Array:
	var out: Array = []
	for b in chosen:
		var door := _door(district, b)
		if not door.is_empty() and rect.has_point(door.at):  # (a tile's own: its neighbours have theirs)
			door["name"] = called
			door["building"] = int(b.id)
			out.append(door)
	return out


# The door of `b`: in the middle of a wall with free ground before it, the one nearest a street.
static func _door(district: Dictionary, b: Dictionary) -> Dictionary:
	var pts := MapSites.pts(b.poly)
	var best := {}
	var best_far := INF
	for k in pts.size():
		var a := pts[k]
		var c := pts[(k + 1) % pts.size()]
		if a.distance_to(c) < WIDTH:
			continue
		var mid := (a + c) * 0.5
		var out := (c - a).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon(mid + out * 0.2, pts):
			out = -out
		var spot := mid + out * STEP_OUT
		if district.buildings.any(func(o): return Geometry2D.is_point_in_polygon(spot, MapSites.pts(o.poly))):
			continue
		var far := _to_street(district, spot)
		if far < best_far:
			best_far = far
			best = {"at": mid, "facing": out}
	return best


static func _to_street(district: Dictionary, at: Vector2) -> float:
	var best := 1e6
	for road in district.get("roads", []):
		var line := MapSites.pts(road.pts)
		for k in line.size() - 1:
			best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[k], line[k + 1])))
	return best


# The building `at` is in, or else the nearest within NEAR_POINT, or {}.
static func _holding(buildings: Array, at: Vector2) -> Dictionary:
	var best := {}
	var near := NEAR_POINT
	for b in buildings:
		var pts := MapSites.pts(b.poly)
		if Geometry2D.is_point_in_polygon(at, pts):
			return b
		for k in pts.size():
			var d := at.distance_to(Geometry2D.get_closest_point_to_segment(at, pts[k], pts[(k + 1) % pts.size()]))
			if d < near:
				near = d
				best = b
	return best


static func _area(b: Dictionary) -> float:
	var pts := MapSites.pts(b.poly)
	var sum := 0.0
	for k in pts.size():
		sum += pts[k].cross(pts[(k + 1) % pts.size()])
	return absf(sum) * 0.5
