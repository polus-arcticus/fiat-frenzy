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


## The site on `tile_key` for `layout` ({name: StreetFrame row}, with its "tent" row; the atom's: Atom.LAYOUT) in `district`:
## a StreetFrame site, plus "street" (its name, or "" for the open site). `land` is the tile's Landform (none: flat). With a
## `near` (where the player chose to land) it is the site nearest there, a quieter street counting for NEAR_RANK metres a rank;
## without, the quietest nearest the middle.
const NEAR_RANK := 8.0


static func pick(district: Dictionary, tile_key: String, layout: Dictionary, land: Landform = null, near := Vector2.INF) -> Dictionary:
	var best := _pick(district, tile_key, layout, land, MAX_GRADE, near)
	if best.is_empty() and land != null and not land.flat:
		best = _pick(district, tile_key, layout, land, INF, near)  # (nowhere level enough: the best street all the same)
	if best.is_empty():
		best = _open(district, tile_key, layout, land, near)
		best["street"] = ""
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


static func _pick(district: Dictionary, tile_key: String, layout: Dictionary, land: Landform, max_grade: float, near := Vector2.INF) -> Dictionary:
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
			var site := _site(r, a, b)
			if site.is_empty() or not _fits(site, layout, inner, polys, water):
				continue
			if land != null and max_grade < INF and steepest(site, layout, land) > max_grade:
				continue
			var score := float(RANK[r["class"]]) * 1000.0 - (site.point as Vector2).distance_to(middle)
			if near.is_finite():
				score = float(RANK[r["class"]]) * NEAR_RANK - (site.point as Vector2).distance_to(near)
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


const ROUND_FROM := 40.0    # a round's places are at least this far from the market (nearer ones are the town's own)...
const ROUND_REACH := 600.0  # ...and no further than anything yet reaches
const ROUND_APART := 12.0   # and this far from each other
const PILE_OUT := 1.6       # metres in front of a bin on the map that what it gathers lies


## Where more bins are to be had round a market (World.rounds): for each kind of `kinds` ({bin kind: [StreetThings kinds that
## give it]}) in turn, the nearest places of the map not yet taken, `most` of each. [{zone, kind, at, front, walk}], the same
## every time.
static func rounds(district: Dictionary, zone: String, market: Vector2, kinds: Dictionary, most: int) -> Array:
	var water: Dictionary = district.get("water", {})
	var points: Array = district.get("street", {}).get("points", []).filter(func(p):
		var far: float = market.distance_to(p.at)
		return far >= ROUND_FROM and far <= ROUND_REACH and not OsmWater.wet(water, p.at))
	points.sort_custom(func(a, b):
		var x: float = market.distance_to(a.at)
		var y: float = market.distance_to(b.at)
		return x < y or (is_equal_approx(x, y) and _before(a.at, b.at)))
	var out: Array = []
	var counts := {}
	for turn in most:
		for kind in kinds:
			for p in points:
				if p.kind not in kinds[kind] or out.any(func(o): return (o.spot as Vector2).distance_to(p.at) < ROUND_APART):
					continue
				var front := Geo.toward_street(p.at, district.roads)
				out.append({"zone": zone, "kind": kind, "spot": p.at, "at": p.at + front * PILE_OUT, "front": front, "walk": market.distance_to(p.at)})
				break
	return out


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


## The site in the middle of the stretch a-b of street `r`, the atom on the side whose pavement is wider ({} if neither is wide
## enough).
static func _site(r: Dictionary, a: Vector2, b: Vector2) -> Dictionary:
	var dir := (b - a).normalized()
	var nrm := Vector2(-dir.y, dir.x)  # (the street's right-hand side: its pave[1])
	var pave: Array = r.get("pave", [])
	var width := float(r.w)
	var left := float(pave[0]) if pave.size() == 2 else width * 0.5 + 1.7
	var right := float(pave[1]) if pave.size() == 2 else width * 0.5 + 1.7
	var side := 1.0 if right >= left else -1.0
	var line := maxf(left, right)
	if line - width * 0.5 < MIN_PAVEMENT:
		return {}
	return {"point": (a + b) * 0.5, "along": dir, "out": nrm * side, "width": width, "line": line, "street": str(r.get("name", ""))}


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
