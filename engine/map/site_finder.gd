## Where on a tile its atom goes: the same street every time, for everyone who lands there (so two players' tiles agree, and a
## save can be laid over a fresh build of one). The rule: a straight stretch of a quiet street, long enough for the atom's layout, with a pavement wide
## enough for stalls at the kerb and tents against the wall, none of it inside a building, and as near the tile's middle as can
## be. Quieter streets come first (a pedestrian street before a residential one, before a through road; never a main road).
## On a hill (a Landform) a site whose layout stands on ground steeper than MAX_GRADE anywhere is passed over; if every site is,
## the best of them is taken all the same (a mountain tile still gets its market).
## Nothing fits (a park, the water): an open street through the tile's middle, the atom on it as everywhere.
class_name SiteFinder
extends RefCounted

## How much each kind of street is wanted (missing: not at all).
const RANK := {"pedestrian": 6, "living_street": 5, "residential": 4, "tertiary": 3, "unclassified": 2, "secondary": 1,
	"service": 0}
const MIN_LENGTH := 50.0     # metres of straight street the atom's layout takes (its stalls, and the tent row growing)
const MIN_PAVEMENT := 4.0    # metres from the kerb to the building line on the side the atom stands
const STRAIGHT := 0.966      # a bend sharper than about 15 degrees ends a stretch
const TENT_ROW := 16.0       # metres the tent row may grow along the wall, either way from the tent city
const EDGE := 8.0            # the layout stays this far inside the tile
const MAX_GRADE := 0.10      # the steepest ground (rise over run) a market's stalls and tents stand on: a 10% street
const FAR_PAVEMENT := 3.5    # metres from the kerb to the building line across the street, for stalls to stand there too
const AISLE := 3.0           # on a street paved level (Kerbs.LEVEL, and a living street) a two-sided market's stalls close in to an aisle this wide


## The site on `tile_key` for `layout` ({name: StreetFrame row}, with its "tent" row; the atom's: Atom.LAYOUT) in `district`:
## a StreetFrame site, plus "street" (its name, or "" for the open site). `land` is the tile's Landform (none: flat). With a
## `near` (where the player chose to land) it is the site nearest there, a quieter street counting for NEAR_RANK metres a rank;
## without, the quietest nearest the middle. With a `two_sided` layout (Atom.MARKET), a street with room for it on both sides
## is taken over a one-sided one of the same kind, if it is no more than TWO_SIDED(_NEAR) metres further off: the site then
## says how `far` the building line across is.
const NEAR_RANK := 8.0
const TWO_SIDED := 500.0       # (a rank is 1000)
const TWO_SIDED_NEAR := 60.0   # (where the player chose: worth a short walk, more than a rank or several: NEAR_RANK)


static func pick(district: Dictionary, tile_key: String, layout: Dictionary, land: Landform = null, near := Vector2.INF, two_sided := {}) -> Dictionary:
	var best := _pick(district, tile_key, layout, land, MAX_GRADE, near, two_sided)
	if best.is_empty() and land != null and not land.flat:
		best = _pick(district, tile_key, layout, land, INF, near, two_sided)  # (nowhere level enough: the best street all the same)
	if best.is_empty():
		best = _open(district, tile_key, layout, land, near)
		best["street"] = ""
	return best


const PLAZA_CLEAR := 18.0  # metres from the middle of a ring that hold no wall, water, rail or street (its camps' piles)
const TRACK_HALF := 1.5      # how far a rail track reaches from its middle
const PLAZA_NEAR := 90.0     # a plaza this near the point chosen is taken over any street
const PLAZA_STEP := 3.0      # metres between the middles tried on a square


## A ring's site (StreetFrame.ring_site) on one of the tile's mapped squares or in one of its parks (OsmDressing.is_park), for
## stalls `ring` metres from its middle: those places on the square or the park, nothing of the map's in the way within
## PLAZA_CLEAR (nor a pitch, a playground, an allotment, a hedge or a fence), and level; the nearest `near` (within PLAZA_NEAR
## of it), or without one the nearest the tile's middle. Its way in faces the point chosen, or the nearest street. {} if no
## square has room.
static func plaza(district: Dictionary, tile_key: String, ring: float, land: Landform = null, near := Vector2.INF) -> Dictionary:
	var rect := TileKey.rect(tile_key)
	var inner := rect.grow(-EDGE)
	var want := near if near.is_finite() else rect.get_center()
	var reach := PLAZA_NEAR if near.is_finite() else INF
	var spots: Array = []
	var grounds: Array = district.get("squares", []).map(func(s): return MapSites.pts(s.poly))
	var greens: Array = district.get("green", {}).get("areas", [])
	grounds.append_array(greens.filter(func(a): return a.get("park", false)).map(func(a): return a.poly))
	for poly: PackedVector2Array in grounds:
		var bounds := Geo.bounds(poly).intersection(inner.grow(-PLAZA_CLEAR))
		if not bounds.has_area():
			continue
		var y := bounds.position.y
		while y <= bounds.end.y:
			var x := bounds.position.x
			while x <= bounds.end.x:
				var at := Vector2(x, y)
				if at.distance_to(want) <= reach and inner.grow(-PLAZA_CLEAR).has_point(at) and _on_square(at, poly, ring):
					spots.append(at)
				x += PLAZA_STEP
			y += PLAZA_STEP
	spots.sort_custom(func(a, b): return a.distance_squared_to(want) < b.distance_squared_to(want) or (is_equal_approx(a.distance_squared_to(want), b.distance_squared_to(want)) and _before(a, b)))
	var in_the_way: Array = district.buildings.map(func(b): return MapSites.pts(b.poly))
	in_the_way.append_array(greens.filter(func(a): return a.kind == "pitch").map(func(a): return a.poly))
	in_the_way.append_array(district.get("farms", []).filter(func(f): return f.has("poly")).map(func(f): return f.poly))
	var boxed: Array = in_the_way.map(func(poly): return [Geo.bounds(poly).grow(PLAZA_CLEAR), poly])
	for at in spots:
		var around: Array[PackedVector2Array] = []
		for pair in boxed:  # (only what could reach in: a park's spots are many)
			if (pair[0] as Rect2).has_point(at):
				around.append(pair[1])
		if not _open_ground(at, district, around, land, ring):
			continue
		var entrance: Vector2 = want - at if near.is_finite() and want.distance_to(at) > 3.0 else _to_street(at, district)
		return StreetFrame.ring_site(at, entrance)
	return {}


## Are the ring's stalls, `ring` metres round `at`, all on the square `poly`?
static func _on_square(at: Vector2, poly: PackedVector2Array, ring: float) -> bool:
	for k in 8:
		if not Geometry2D.is_point_in_polygon(at + Vector2.from_angle(TAU * k / 8.0) * ring, poly):
			return false
	return Geometry2D.is_point_in_polygon(at, poly)


## Is the ground within PLAZA_CLEAR of `at` free of buildings, water, rails and streets that aren't for walking, and level?
static func _open_ground(at: Vector2, district: Dictionary, buildings: Array[PackedVector2Array], land: Landform, ring: float) -> bool:
	var water: Dictionary = district.get("water", {})
	for radius in [0.0, 5.0, ring, 13.0, PLAZA_CLEAR]:
		for k in 24:
			var p: Vector2 = at + Vector2.from_angle(TAU * k / 24.0) * radius
			if OsmWater.wet(water, p) or (land != null and not land.flat and land.slope_at(p) > MAX_GRADE):
				return false
			for poly in buildings:
				if Geometry2D.is_point_in_polygon(p, poly):
					return false
	for poly in buildings:  # (and no corner or thin wing poking in between those points)
		for i in poly.size():
			if Geometry2D.get_closest_point_to_segment(at, poly[i], poly[(i + 1) % poly.size()]).distance_to(at) < PLAZA_CLEAR:
				return false
	var lines: Array = district.get("roads", []).filter(func(r): return not str(r.get("class", "")) in ["pedestrian", "footway"]) \
		.map(func(r): return [MapSites.pts(r.pts), float(r.get("w", 7.0)) * 0.5])  # (a street's middle, and how far its edge is from it)
	lines.append_array(district.get("rail", {}).get("tracks", []).map(func(t): return [PackedVector2Array(t.pts), TRACK_HALF]))
	lines.append_array(district.get("street", {}).get("lines", []).map(func(l): return [PackedVector2Array(l.pts), 0.0]))  # (hedges, walls, fences: drawn, if not solid)
	for entry in lines:
		var line: PackedVector2Array = entry[0]
		for i in line.size() - 1:
			if Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1]).distance_to(at) < PLAZA_CLEAR + float(entry[1]):
				return false
	return true


## The way from `at` to the nearest point of a street (south, with none).
static func _to_street(at: Vector2, district: Dictionary) -> Vector2:
	var best := Vector2(0, 1000.0)
	for r in district.get("roads", []):
		var pts := MapSites.pts(r.pts)
		for i in pts.size() - 1:
			var way := Geometry2D.get_closest_point_to_segment(at, pts[i], pts[i + 1]) - at
			if way.length() < best.length() and way.length() > 1.0:
				best = way
	return best


## No street will do: an open site, in the tile's middle. On a hill, the open spot nearest the middle whose layout stands on
## ground no steeper than MAX_GRADE, or failing that the levelest.
const OPEN_STEP := 16.0  # metres between the open spots tried on a hill


static func _open(district: Dictionary, tile_key: String, layout: Dictionary, land: Landform, near := Vector2.INF) -> Dictionary:
	var rect := TileKey.rect(tile_key)
	var middle := near if near.is_finite() else rect.get_center()
	if (land == null or land.flat) and not near.is_finite():
		return StreetFrame.open_site(middle)
	var inner := rect.grow(-EDGE)
	var polys: Array[PackedVector2Array] = []
	for b in district.buildings:
		polys.append(MapSites.pts(b.poly))
	var water: Dictionary = district.get("water", {})
	var best := {}
	var best_key := INF
	var y := inner.position.y
	while y <= inner.end.y:
		var x := inner.position.x
		while x <= inner.end.x:
			var site := StreetFrame.open_site(Vector2(x, y))
			if _fits(site, layout, inner, polys, water):
				var steep := steepest(site, layout, land) if land != null else 0.0
				# (level enough: the nearest the middle; else the least steep, which no level one ever loses to)
				var key: float = (site.point as Vector2).distance_to(middle) if steep <= MAX_GRADE else 1.0e6 + steep * 1000.0
				if key < best_key:
					best_key = key
					best = site
			x += OPEN_STEP
		y += OPEN_STEP
	return best if not best.is_empty() else StreetFrame.open_site(middle)


static func _pick(district: Dictionary, tile_key: String, layout: Dictionary, land: Landform, max_grade: float, near := Vector2.INF, two_sided := {}) -> Dictionary:
	var rect := TileKey.rect(tile_key)
	var inner := rect.grow(-EDGE)
	var middle := rect.get_center()
	var polys: Array[PackedVector2Array] = []
	for b in district.buildings:
		polys.append(MapSites.pts(b.poly))
	var best := {}
	var best_score := -INF
	var water: Dictionary = district.get("water", {})
	for r in district.roads:
		if not RANK.has(r["class"]) or r.get("bridge", false):  # (no market on a bridge)
			continue
		for stretch in _stretches(MapSites.pts(r.pts)):
			var a: Vector2 = stretch[0]
			var b: Vector2 = stretch[1]
			var length := a.distance_to(b)
			if length < MIN_LENGTH:
				continue
			for site in _sites(r, a, b, two_sided):
				var laid: Dictionary = two_sided if site.has("far") else layout
				if not _fits(site, laid, inner, polys, water):
					continue
				if land != null and max_grade < INF and steepest(site, laid, land) > max_grade:
					continue
				var score := float(RANK[r["class"]]) * 1000.0 - (site.point as Vector2).distance_to(middle) + (TWO_SIDED if site.has("far") else 0.0)
				if near.is_finite():
					score = float(RANK[r["class"]]) * NEAR_RANK - (site.point as Vector2).distance_to(near) + (TWO_SIDED_NEAR if site.has("far") else 0.0)
				if score > best_score or (is_equal_approx(score, best_score) and _before(site.point, best.point)):
					best_score = score
					best = site
	return best


## The steepest ground under a site's layout (its stalls and tents, and its tent row as far as it can grow).
static func steepest(site: Dictionary, layout: Dictionary, land: Landform) -> float:
	var most := 0.0
	for p in _spots(site, layout):
		most = maxf(most, land.slope_at(p))
	return most


## The straight stretches of a street's line: [start, end] pairs, where it bends no more than STRAIGHT allows.
static func _stretches(pts: PackedVector2Array) -> Array:
	var out := []
	if pts.size() < 2:
		return out
	var start := pts[0]
	for i in range(1, pts.size()):
		var bends := i + 1 < pts.size() and (pts[i] - pts[i - 1]).normalized().dot((pts[i + 1] - pts[i]).normalized()) < STRAIGHT
		if bends or i == pts.size() - 1:
			out.append([start, pts[i]])
			start = pts[i]
	return out


## The sites in the middle of the stretch a-b of street `r`: the one-sided one, and (with a `two_sided` layout wanted, and
## room across) the two-sided one.
static func _sites(r: Dictionary, a: Vector2, b: Vector2, two_sided: Dictionary) -> Array:
	var one := _site(r, a, b)
	var out := [] if one.is_empty() else [one]
	if two_sided.is_empty():
		return out
	var both := _site(r, a, b, true)
	if not both.is_empty():
		out.append(both)
	return out


## The site in the middle of the stretch a-b of street `r`, the atom on the side whose pavement is wider ({} if neither is wide
## enough). `both`: with the other side too ({} unless it has room): the site's `far`.
static func _site(r: Dictionary, a: Vector2, b: Vector2, both := false) -> Dictionary:
	var dir := (b - a).normalized()
	var nrm := Vector2(-dir.y, dir.x)  # (the street's right-hand side: its pave[1])
	var pave: Array = r.get("pave", [])
	var width := float(r.w)
	var left := float(pave[0]) if pave.size() == 2 else width * 0.5 + 1.7
	var right := float(pave[1]) if pave.size() == 2 else width * 0.5 + 1.7
	var side := 1.0 if right >= left else -1.0
	var line := maxf(left, right)
	if both and (str(r.get("class", "")) in Kerbs.LEVEL or str(r.get("class", "")) == "living_street"):
		width = minf(width, AISLE)
	if line - width * 0.5 < MIN_PAVEMENT or (both and minf(left, right) - width * 0.5 < FAR_PAVEMENT):
		return {}
	var site := {"point": (a + b) * 0.5, "along": dir, "out": nrm * side, "width": width, "line": line, "street": str(r.get("name", ""))}
	if both:
		site["far"] = minf(left, right)
	return site


## Every place `layout` puts something at `site`, and its tent row as far as it can grow.
static func _spots(site: Dictionary, layout: Dictionary) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for name in layout:
		spots.append(StreetFrame.place(site, layout[name]))
	var tent: Array = layout.tent
	for shift in [-TENT_ROW, TENT_ROW]:
		spots.append(StreetFrame.spot(site, float(tent[0]) + shift, tent[1], tent[2]))
	return spots


## Is every place `layout` puts something (and its tent row, as far as it can grow) inside the tile and outside the buildings?
static func _fits(site: Dictionary, layout: Dictionary, inner: Rect2, polys: Array[PackedVector2Array], water := {}) -> bool:
	for p in _spots(site, layout):
		if not inner.has_point(p) or OsmWater.wet(water, p):
			return false
		for poly in polys:
			if Geometry2D.is_point_in_polygon(p, poly):
				return false
	return true


## A fixed order for ties: west first, then north.
static func _before(p: Vector2, q: Vector2) -> bool:
	return p.x < q.x or (is_equal_approx(p.x, q.x) and p.y < q.y)
