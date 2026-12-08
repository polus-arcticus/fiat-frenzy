## Where a district's street trees stand, read off its streets: a row along the kerb of a street with pavement to spare, evenly
## spaced, both sides, as a boulevard has them. (The map's own trees are not fetched.) A street's trees are all of a kind,
## told by its name, so each street has its own colour. The same for everyone, every time. Drawn by FrontageBuilder.
class_name MapAvenues
extends RefCounted

## How likely such a street is lined. A quiet one with a boulevard's pavement (MapFrontages.BOULEVARD) is as likely as a main one.
const CHANCE := {"primary": 0.85, "secondary": 0.85, "tertiary": 0.8, "living_street": 0.5, "residential": 0.35, "pedestrian": 0.6}
const BOULEVARD_CHANCE := 0.9
const EVERY := 10.0    # metres between a row's trees
const IN := 0.6        # from the kerb into the pavement (within MapFrontages.TREE_STRIP)
const PAVEMENT := 2.4  # the least pavement a row needs
const WALL := 2.2      # and what a tree keeps from any building
const CLEAR := 2.0     # from lamps, signs, stops, and rails
const COLOURS := 5     # (FrontageBuilder.LEAVES)
const GRID := 24.0


## [{at, colour (which of the streets' kinds)}]. `within`, if it has a size, keeps only those inside it (a tile's own square).
static func of(district: Dictionary, within := Rect2()) -> Array:
	var roads: Array = district.get("roads", [])
	var near := {}  # cell -> [{a, b, w, road}]
	for ri in roads.size():
		var pts := MapSites.pts(roads[ri].pts)
		for s in pts.size() - 1:
			var seg := {"a": pts[s], "b": pts[s + 1], "w": float(roads[ri].get("w", 6)), "road": ri}
			_put(near, Rect2(pts[s], Vector2.ZERO).expand(pts[s + 1]).grow(float(seg.w) * 0.5 + 1.0), seg)
	var walls := {}
	for b in district.get("buildings", []):
		var poly := MapSites.pts(b.poly)
		_put(walls, Geo.bounds(poly).grow(WALL), poly)
	var things: Array = district.get("street", {}).get("points", []).map(func(t): return t.at)
	var tracks: Array = district.get("rail", {}).get("tracks", [])
	var water: Dictionary = district.get("water", {})
	var out: Array = []
	var planted := {}  # cell -> [at]: a street mapped in pieces, or two side by side, plant one row, not two
	for ri in roads.size():
		var r: Dictionary = roads[ri]
		var kind := str(r.get("class", ""))
		if not CHANCE.has(kind):
			continue
		var name := str(r.get("name", ""))
		var pts := MapSites.pts(r.pts)
		var dice := hash(name if name != "" else str(pts[0].snappedf(1.0)))
		var width := float(r.get("w", 6))
		var pave: Array = r.get("pave", [])
		for side in 2:
			var sgn := 1.0 if side == 1 else -1.0
			var room := float(pave[side]) - width * 0.5 if pave.size() == 2 else 0.0
			if room < PAVEMENT:
				continue
			var chance: float = BOULEVARD_CHANCE if room >= MapFrontages.BOULEVARD else float(CHANCE[kind])
			if float(posmod(dice, 1000)) / 1000.0 >= chance:
				continue
			for s in pts.size() - 1:
				var length := pts[s].distance_to(pts[s + 1])
				var dir := (pts[s + 1] - pts[s]) / maxf(length, 0.01)
				var off := Vector2(-dir.y, dir.x) * sgn * (-(width * 0.5 - 1.0) if kind in Kerbs.LEVEL else width * 0.5 + IN)
				var t := EVERY * 0.5 if length >= EVERY else length * 0.5
				while t < length:
					var at := pts[s] + dir * t + off
					t += EVERY
					if (within.has_area() and not within.has_point(at)) or _close(planted, at, EVERY * 0.7) or OsmWater.wet(water, at) \
							or _walled(walls, at) or _on_a_street(near, at, ri) or things.any(func(p): return (p as Vector2).distance_to(at) < CLEAR) \
							or _on_a_track(tracks, at):
						continue
					_put(planted, Rect2(at, Vector2.ZERO), at)
					out.append({"at": at, "colour": posmod(dice / 1000, COLOURS)})
	return out


static func _close(planted: Dictionary, at: Vector2, reach: float) -> bool:
	var c := Vector2i((at / GRID).floor())
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for p: Vector2 in planted.get(c + Vector2i(x, y), []):
				if p.distance_to(at) < reach:
					return true
	return false


static func _walled(walls: Dictionary, at: Vector2) -> bool:
	for poly: PackedVector2Array in walls.get(Vector2i((at / GRID).floor()), []):
		if Geometry2D.is_point_in_polygon(at, poly):
			return true
		for k in poly.size():
			if Geometry2D.get_closest_point_to_segment(at, poly[k], poly[(k + 1) % poly.size()]).distance_to(at) < WALL:
				return true
	return false


# In another street's carriageway (a junction, a crossing street)?
static func _on_a_street(near: Dictionary, at: Vector2, own: int) -> bool:
	return near.get(Vector2i((at / GRID).floor()), []).any(func(seg): return seg.road != own \
		and Geometry2D.get_closest_point_to_segment(at, seg.a, seg.b).distance_to(at) < float(seg.w) * 0.5 + 1.0)


static func _on_a_track(tracks: Array, at: Vector2) -> bool:
	for t in tracks:
		var pts: PackedVector2Array = t.pts
		for s in pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(at, pts[s], pts[s + 1]).distance_to(at) < CLEAR:
				return true
	return false


static func _put(cells: Dictionary, box: Rect2, what: Variant) -> void:
	for x in range(floori(box.position.x / GRID), floori(box.end.x / GRID) + 1):
		for y in range(floori(box.position.y / GRID), floori(box.end.y / GRID) + 1):
			var c := Vector2i(x, y)
			if not cells.has(c):
				cells[c] = []
			cells[c].append(what)
