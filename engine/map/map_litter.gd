## Where the bins of a tile are, littered all over it, the same every time, for everyone. In **every block** of it (a square
## about a block across) there is at least one litter point: the bins that stand together, side by side (garbage, recycling,
## organics), at a bin the map has in that block, else beside a street in it. Every other bin the map has (StreetThings'
## points) is one of its own as well, and so is a kind that stands alone (a fountain) in every square of its spacing that the
## map gives none. What kinds there are is the economy's to say (`kinds`).
class_name MapLitter
extends RefCounted

const OUT := 1.4        # metres in front of a mapped bin what it gathers lies
const BESIDE := 1.0     # metres beyond the carriageway's edge a bin that isn't mapped stands
const CLEAR := 4.0      # metres a bin keeps from anything already standing (`taken`), and from another bin or point
const APART := 2.2      # metres between the bins of a point
const EDGE := 3.0       # it stays this far inside the tile


## `kinds`: {bin kind: {point (the StreetThings kind that is one), together (does it stand at the litter points), every
## (metres a side of the squares each of which gets at least one: a point's, or its own)}}. [{kind, at, front (toward the
## street), mapped}].
static func of(district: Dictionary, tile_key: String, kinds: Dictionary, taken: Array = []) -> Array:
	var inner := TileKey.rect(tile_key).grow(-EDGE)
	var water: Dictionary = district.get("water", {})
	var walls := {}   # cell -> the buildings whose box reaches it
	for b in district.get("buildings", []):
		var poly := MapSites.pts(b.poly)
		var box := Rect2(poly[0], Vector2.ZERO)
		for p in poly:
			box = box.expand(p)
		for x in range(floori(box.position.x / 16.0), floori(box.end.x / 16.0) + 1):
			for y in range(floori(box.position.y / 16.0), floori(box.end.y / 16.0) + 1):
				var c := Vector2i(x, y)
				if not walls.has(c):
					walls[c] = []
				walls[c].append(poly)
	var open := func(at: Vector2) -> bool:
		return inner.has_point(at) and not OsmWater.wet(water, at) \
			and not walls.get(Vector2i((at / 16.0).floor()), []).any(func(poly): return Geometry2D.is_point_in_polygon(at, poly))
	var out: Array = []
	var used: Array = taken.duplicate()
	var free := func(at: Vector2) -> bool: return not used.any(func(p): return (p as Vector2).distance_to(at) < CLEAR)
	var roads: Array = district.get("roads", [])
	var beside := _roadsides(roads, open)
	var square := TileKey.rect(tile_key)
	var mapped: Array = []  # the map's own bins, where what each gathers lies: [{kind, at, front}]
	for kind in kinds:
		for p in district.get("street", {}).get("points", []):
			if p.kind == kinds[kind].point and inner.has_point(p.at):
				var front := _toward_street(p.at, roads)
				mapped.append({"kind": kind, "at": p.at + front * OUT, "front": front})
	var together: Array = kinds.keys().filter(func(k): return kinds[k].together)
	if not together.is_empty():
		for cell in _squares(square, kinds[together[0]].every):  # a point in every block...
			var spots: Array = []  # [rank, spot]: at a bin the map has there first, then beside a street, nearest its middle
			for m in mapped:
				if m.kind in together and cell.has_point(m.at):
					spots.append([[0, (m.at as Vector2).distance_squared_to(cell.get_center())], m])
			for s in beside:
				if cell.has_point(s.at):
					spots.append([[1, (s.at as Vector2).distance_squared_to(cell.get_center())], s])
			spots.sort_custom(func(a, b): return a[0] < b[0])
			for pair in spots:
				var spot: Dictionary = pair[1]
				var along: Vector2 = (spot.front as Vector2).orthogonal()
				var places: Array = range(together.size()).map(func(i): return spot.at + along * (i - (together.size() - 1) * 0.5) * APART)
				if not places.all(func(at): return open.call(at) and free.call(at)):
					continue
				for i in together.size():
					used.append(places[i])
					out.append({"kind": together[i], "at": places[i], "front": spot.front, "mapped": pair[0][0] == 0})
				if pair[0][0] == 0:
					mapped.erase(spot)  # (it is the point now)
				break
	for m in mapped:  # ...and every other bin the map has
		if open.call(m.at) and free.call(m.at):
			used.append(m.at)
			out.append({"kind": m.kind, "at": m.at, "front": m.front, "mapped": true})
	for kind in kinds:  # and a kind that stands alone, in every square that has none
		if kinds[kind].together:
			continue
		for cell in _squares(square, kinds[kind].every):
			if out.any(func(o): return o.kind == kind and cell.has_point(o.at)):
				continue
			var best := {}
			var best_d := INF
			for s in beside:
				var d: float = (s.at as Vector2).distance_squared_to(cell.get_center())
				if d < best_d and cell.has_point(s.at) and free.call(s.at):
					best_d = d
					best = s
			if not best.is_empty():
				used.append(best.at)
				out.append({"kind": kind, "at": best.at, "front": best.front, "mapped": false})
	return out


# The squares about `every` metres a side that `square` is cut into, evenly.
static func _squares(square: Rect2, every: float) -> Array:
	var n := maxi(1, roundi(square.size.x / every))
	var side := square.size.x / n
	var out: Array = []
	for j in n:
		for i in n:
			out.append(Rect2(square.position + Vector2(i, j) * side, Vector2(side, side)))
	return out


# Places beside the streets where a bin could stand: [{at, front}], every few metres along both sides.
static func _roadsides(roads: Array, open: Callable) -> Array:
	var out: Array = []
	for r in roads:
		if r.get("bridge", false):
			continue
		var pts := MapSites.pts(r.pts)
		var off := float(r.w) * 0.5 + BESIDE
		for k in pts.size() - 1:
			var length := pts[k].distance_to(pts[k + 1])
			if length < 1.0:
				continue
			var dir := (pts[k + 1] - pts[k]) / length
			var nrm := Vector2(-dir.y, dir.x)
			var t := 3.0
			while t < length:
				for s in [1.0, -1.0]:
					var at: Vector2 = pts[k] + dir * t + nrm * s * off
					if open.call(at):
						out.append({"at": at, "front": -nrm * s})
				t += 7.0
	return out


# Which way a bin at `at` is reached from: toward the nearest street.
static func _toward_street(at: Vector2, roads: Array) -> Vector2:
	var best := Vector2(INF, INF)
	var best_d := INF
	for r in roads:
		var pts := MapSites.pts(r.pts)
		for k in pts.size() - 1:
			var c := Geometry2D.get_closest_point_to_segment(at, pts[k], pts[k + 1])
			if c.distance_squared_to(at) < best_d:
				best_d = c.distance_squared_to(at)
				best = c
	return (best - at).normalized() if best.is_finite() and best != at else Vector2(0, 1)
