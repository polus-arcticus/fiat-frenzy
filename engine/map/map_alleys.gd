## Where a tile's alleys are, read off its map, and so where its skips stand. An alley is a lane the map calls one, or a service
## lane with buildings close on both sides, or one that runs in through a building (a back yard's way). The map's own tag is
## rare (in the Frankfurt story, 9 of some 980 service ways), so the walls say it. Most tiles have a little, a few have a lot:
## that is what makes them worth knowing. The same for everyone, every time.
class_name MapAlleys
extends RefCounted

const STEP := 4.0      # metres between the points looked at along a lane
const WALL := 7.0      # a building this close to the lane's middle, on both sides, walls it in
const STRETCH := 3     # walled points in a row that make it an alley (shorter is a gap between two houses)
const APART := 30.0    # metres between a tile's skips
const MOST := 10       # skips a tile has, at the most
const ASIDE := 2.3     # how far off the lane's middle a skip stands
const CLEAR := 4.0     # and what it keeps from anything already there (`taken`)
const EDGE := 3.0      # it stays this far inside the tile
const GRID := 16.0     # the cell of the building index
const TUCKED := 6.0    # metres it keeps from the edge of any street: down the alley, not at its mouth


## [{at, front (toward the lane)}]: where the skips of `tile_key` stand.
static func of(district: Dictionary, tile_key: String, taken: Array = []) -> Array:
	var inner := TileKey.rect(tile_key).grow(-EDGE)
	var water: Dictionary = district.get("water", {})
	var walls := _index(district.get("buildings", []))
	var built := func(at: Vector2) -> bool:
		return walls.get(Vector2i((at / GRID).floor()), []).any(func(poly): return Geometry2D.is_point_in_polygon(at, poly))
	var passages: Array = []  # the ends of the ways that run through a building
	for r in district.get("roads", []):
		if r.get("passage", false):
			var pts := MapSites.pts(r.pts)
			passages.append_array([pts[0], pts[pts.size() - 1]])
	var spots: Array = []  # [rank, at, front]: the better alleys first, then a fixed order
	for r in district.get("roads", []):
		var named: bool = r.get("alley", false)
		if not named and str(r.get("class", "")) != "service":
			continue
		var pts := MapSites.pts(r.pts)
		var through: bool = passages.any(func(p): return p.distance_to(pts[0]) < 0.5 or p.distance_to(pts[pts.size() - 1]) < 0.5)
		var run: Array = []  # the points of the stretch so far
		for k in pts.size() - 1:
			var side := (pts[k + 1] - pts[k]).normalized().orthogonal()
			var n := maxi(1, ceili(pts[k].distance_to(pts[k + 1]) / STEP))
			for i in n:
				var at := pts[k].lerp(pts[k + 1], (i + 0.5) / n)
				var sides: Array = [side, -side].filter(func(out): return _walled(at, out, built))
				if built.call(at) or not (named or through or sides.size() == 2):
					run.clear()
					continue
				run.append(at)
				if run.size() < STRETCH and not named:
					continue
				for out: Vector2 in [side, -side]:
					var spot: Vector2 = at + out * ASIDE
					if inner.has_point(spot) and not built.call(spot) and not OsmWater.wet(water, spot) and _off_streets(spot, district):
						spots.append([0 if named else (1 if sides.size() == 2 else 2), spot, -out])
						break
	spots.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and ((a[1] as Vector2).x < (b[1] as Vector2).x \
		or ((a[1] as Vector2).x == (b[1] as Vector2).x and (a[1] as Vector2).y < (b[1] as Vector2).y))))
	var out: Array = []
	for s in spots:
		var at: Vector2 = s[1]
		if out.size() < MOST and not out.any(func(o): return o.at.distance_to(at) < APART) \
				and not taken.any(func(p): return (p as Vector2).distance_to(at) < CLEAR):
			out.append({"at": at, "front": s[2]})
	return out


# Is `at` well back from every street (service lanes aside)?
static func _off_streets(at: Vector2, district: Dictionary) -> bool:
	for r in district.get("roads", []):
		if str(r.get("class", "")) == "service":
			continue
		var pts := MapSites.pts(r.pts)
		for k in pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(at, pts[k], pts[k + 1]).distance_to(at) < float(r.get("w", 6)) * 0.5 + TUCKED:
				return false
	return true


# Is there a building within WALL of `at`, out that way?
static func _walled(at: Vector2, out: Vector2, built: Callable) -> bool:
	for far in [3.0, 4.0, 5.0, 6.0, WALL]:
		if built.call(at + out * float(far)):
			return true
	return false


# cell -> the outlines of the buildings whose box reaches it.
static func _index(buildings: Array) -> Dictionary:
	var out := {}
	for b in buildings:
		var poly := MapSites.pts(b.poly)
		var box := Geo.bounds(poly)
		for x in range(floori(box.position.x / GRID), floori(box.end.x / GRID) + 1):
			for y in range(floori(box.position.y / GRID), floori(box.end.y / GRID) + 1):
				var c := Vector2i(x, y)
				if not out.has(c):
					out[c] = []
				out[c].append(poly)
	return out
