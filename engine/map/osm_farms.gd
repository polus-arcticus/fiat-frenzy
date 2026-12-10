## OpenStreetMap to a tile's farm land: the fields, glasshouses and allotment gardens the town grows its crops on, each with a
## crop and a place for its farm stand at its edge nearest a street (`post`). Nothing here is solid. The land is worked by the
## plot (`plots_of`): so many a farmer, however much of it there is.
##
## Greenhouses mapped only as buildings, with no farm area round them, are glasshouses too: those standing close together are
## one (`built`), its area their floors'.
##
## Everything is in region metres and cut to the tile's square, so a field over a border is each tile's own part of it. The
## shapes are asked for whole (TileSource: not cut to the box by the server, which drops the corners outside it, and with
## them most of a big field's area).
##
## An area mapped inside another of its kind (a numbered plot inside its allotment society's ground) is part of that one, not
## counted again.
class_name OsmFarms
extends RefCounted

## The Overpass filters (TileSource asks for ways and relations of each, whole).
const FILTERS := [
	"[\"landuse\"~\"^(farmland|allotments|greenhouse_horticulture)$\"]",
	"[\"leisure\"=\"garden\"][\"garden:type\"~\"^(allotment|community)$\"]",
	"[\"landuse\"=\"quarry\"]",  # (mining ground, below: quarries and pits, whatever they are tagged to give)
]
## Mining ground mapped as points: mineshafts, adits and oil wells (TileSource asks for these nodes too). Each stands on a small
## square of ground (MINE_SQUARE metres across) for its post.
const POINTS := ["[\"man_made\"~\"^(mineshaft|adit|petroleum_well)$\"]"]
## What a farm of each kind is called, and the smallest piece of one in a tile worth a post (square metres).
const KINDS := {
	"field": {"label": "field", "min": 1000.0},
	"glasshouse": {"label": "glasshouse", "min": 200.0},
	"allotment": {"label": "allotments", "min": 200.0},
	"quarry": {"label": "quarry", "min": 400.0},
	"mine": {"label": "mine", "min": 100.0},
}
## The kinds of ground that are mining ground, not farm land: a miner may set up on any of them (Lodging), whatever it is mapped
## to hold, and nothing else grows or digs there. They are in the same list as the farm land: their posts, signs and ground are
## the same.
const MINING := ["quarry", "mine"]
const MINE_SQUARE := 14.0  # metres across the ground made round a mapped shaft or well
## `crop=*` values that say which of ours it is.
const MAPPED_CROPS := {"cotton": "cotton", "coffee": "coffee_beans", "strawberry": "fruit", "strawberries": "fruit", "grain": "grain", "cereal": "grain", "wheat": "grain", "barley": "grain",
	"rye": "grain", "oat": "grain", "oats": "grain", "corn": "grain", "maize": "grain"}
const INSIDE := 0.8       # this much of an area inside a bigger one of its kind makes it part of that one
const POST_IN := 1.5      # metres a post stands in from the field's edge
const POST_STEP := 5.0    # metres between the places tried along an edge
const POST_CLEAR := 1.0   # metres a post keeps off a street's carriageway
const STREETS_NEAR := 150.0  # metres round a farm that its post's nearest street is looked for
const PLOT := 1000.0      # square metres of ground one plot is
const TILE_PLOTS := 6     # plots one farmer works at most
const NEAR := 12.0        # greenhouses this near each other are one glasshouse
const APRON := 4.0        # metres of ground round a built glasshouse, where its stand goes
const HUT_AREA := 65.0    # square metres: a building no bigger than this on an allotment is a garden hut


## What a farm's post says: what it is, and how big ("Grain field\n1.2 ha").
static func sign_of(farm: Dictionary) -> String:
	var what := "%s %s" % [str(farm.crop).capitalize(), KINDS[farm.kind].label] if farm.kind != "allotment" else "Allotments (%s)" % farm.crop
	if farm.kind in MINING:  # ("Quarry (sand)": what the map says it holds, if it says)
		what = str(KINDS[farm.kind].label).capitalize() + (" (%s)" % str(farm.resource).replace("_", " ") if str(farm.get("resource", "")) != "" else "")
	var area := float(farm.area)
	return "%s\n%s" % [what, "%.1f ha" % (area / 10000.0) if area >= 10000.0 else "%d m²" % roundi(area)]


## "field", "glasshouse", "allotment" or "" for what `tags` make.
static func kind_of(tags: Dictionary) -> String:
	match str(tags.get("landuse", "")):
		"farmland": return "field"
		"greenhouse_horticulture": return "glasshouse"
		"allotments": return "allotment"
		"quarry": return "quarry"
	if str(tags.get("man_made", "")) in ["mineshaft", "adit", "petroleum_well"]:
		return "mine"
	if tags.get("leisure", "") == "garden" and str(tags.get("garden:type", "")) in ["allotment", "community"]:
		return "allotment"
	return ""


## What grows there: what the map says, where it is one of ours (a field it tags as cotton is believed). Otherwise glasshouses
## grow strawberries (much of Germany's early crop is under cover: Crops), and fields and allotments grow wheat.
static func crop_of(kind: String, tags: Dictionary) -> String:
	if kind in MINING:
		return ""  # (nothing grows there)
	var mapped := str(tags.get("crop", ""))
	if MAPPED_CROPS.has(mapped):
		return MAPPED_CROPS[mapped]
	return "fruit" if kind == "glasshouse" else "grain"


## The farm land of `tile_key` from the raw "land" answer, given the tile's district (posts face its streets and keep out of its
## buildings and water): [{id, kind, crop, poly, area, post, front}], the largest first. `post` is Vector2.INF where the piece
## has nowhere to stand one; `front` is the way a post faces, toward its street.
static func tile(overpass: Dictionary, tile_key: String, district: Dictionary) -> Array:
	return of(overpass, MapFrame.tile(tile_key), district)


static func of(overpass: Dictionary, frame: MapFrame, district: Dictionary) -> Array:
	var rect := frame.rect
	var square := Geo.rect_poly(rect)
	var pieces: Array = []
	for e in overpass.get("elements", []):
		var tags: Dictionary = e.get("tags", {})
		var kind := kind_of(tags)
		if kind == "":
			continue
		var rings: Array = []
		if e.get("type", "") == "node":  # (a mapped shaft or well: a small square of ground round it)
			if e.has("lat") and e.has("lon"):
				var at := OsmDressing.points([{"lat": e.lat, "lon": e.lon}], frame)
				if at.size() == 1:
					rings.append(Geo.rect_poly(Rect2(at[0] - Vector2.ONE * MINE_SQUARE * 0.5, Vector2.ONE * MINE_SQUARE)))
		elif e.get("type", "") == "way":
			var pts := OsmDressing.points(e.get("geometry", []), frame)
			if pts.size() > 3 and pts[0].is_equal_approx(pts[pts.size() - 1]):
				pts = pts.slice(0, pts.size() - 1)
			if pts.size() >= 3:
				rings.append(pts)
		elif e.get("type", "") == "relation":
			rings = OsmDressing.rings(e.get("members", []), frame)
		for ring in rings:
			for part in Geometry2D.intersect_polygons(ring, square):
				var area := absf(Geo.signed_area(part))
				if area >= float(KINDS[kind].min):
					var id := int(e.get("id", 0))
					pieces.append({"id": id, "kind": kind, "crop": crop_of(kind, tags), "poly": part, "area": area, "resource": str(tags.get("resource", "")), "mining": kind in MINING})
	pieces.sort_custom(func(a, b): return a.area > b.area or (is_equal_approx(a.area, b.area) and a.id < b.id))
	var out: Array = []
	for p in pieces:
		if not out.any(func(o): return o.kind == p.kind and _shared(p.poly, o.poly) >= p.area * INSIDE):
			out.append(p)
	var streets := _streets(district)
	var walls: Array[PackedVector2Array] = []
	for b in district.get("buildings", []):
		walls.append(MapSites.pts(b.poly))
	out.append_array(_glasshouses(district, square, out))
	out.sort_custom(func(a, b): return a.area > b.area or (is_equal_approx(a.area, b.area) and a.id < b.id))
	var wall_boxes: Array = walls.map(func(w): return Geo.bounds(w))
	for farm in out:
		# Only what is round the farm is looked at (the story's map is a whole city): the streets within STREETS_NEAR of its
		# box, all of them if there are none, and the buildings over it.
		var box := Geo.bounds(farm.poly)
		var round_it := box.grow(STREETS_NEAR)
		var near_streets := streets.filter(func(s): return round_it.intersects(Rect2(s.a, Vector2.ZERO).expand(s.b).grow(0.1)))
		var over: Array[PackedVector2Array] = []
		for k in walls.size():
			if box.intersects(wall_boxes[k]):
				over.append(walls[k])
		var spot := _post(farm.poly, rect.grow(-POST_IN), streets if near_streets.is_empty() else near_streets, over, district.get("water", {}))
		farm["post"] = spot.get("at", Vector2.INF)
		farm["front"] = spot.get("front", Vector2(0, 1))
		farm["plots"] = plots_of(farm)
	return out


## The plots one farmer works on `farm`: one for every PLOT of its ground (at least one), TILE_PLOTS at most.
static func plots_of(farm: Dictionary) -> int:
	return clampi(int(float(farm.area) / PLOT), 1, TILE_PLOTS)


## The small buildings on `farms`' allotment gardens made the low huts they are, in `district`: the map mostly calls them
## just buildings, which would stand them up as houses.
static func lower_huts(district: Dictionary, farms: Array) -> void:
	for b in district.get("buildings", []):
		var poly := MapSites.pts(b.poly)
		var area := absf(Geo.signed_area(poly))
		if area <= HUT_AREA and farms.any(func(f): return f.kind == "allotment" and _shared(poly, f.poly) >= area * INSIDE):
			b["kind"] = "hut"
			b["levels"] = 1
			b["h"] = OsmImport.LOW_KINDS.hut


## The tile's greenhouse buildings that stand on none of `farms`, those within NEAR of each other taken together: a glasshouse
## each where they have its least floor between them, round the lot a hull APRON out.
static func _glasshouses(district: Dictionary, square: PackedVector2Array, farms: Array) -> Array:
	var loose: Array = []
	for b in district.get("buildings", []):
		if str(b.get("kind", "")) != "greenhouse":
			continue
		var poly := MapSites.pts(b.poly)
		if farms.any(func(f): return _shared(poly, f.poly) >= absf(Geo.signed_area(poly)) * INSIDE):
			continue
		loose.append({"id": int(b.id), "poly": poly, "area": absf(Geo.signed_area(poly)), "reach": Geometry2D.offset_polygon(poly, NEAR * 0.5)})
	var out: Array = []
	while not loose.is_empty():
		var group: Array = [loose.pop_back()]
		var k := 0
		while k < group.size():
			for o in loose.duplicate():
				if _touch(group[k].reach, o.reach):
					group.append(o)
					loose.erase(o)
			k += 1
		var area := 0.0
		var id: int = group[0].id
		var corners := PackedVector2Array()
		for g in group:
			area += g.area
			id = mini(id, g.id)
			corners.append_array(g.poly)
		if area < float(KINDS.glasshouse.min):
			continue
		var hull := Geometry2D.convex_hull(corners)
		hull.remove_at(hull.size() - 1)  # (the hull repeats its first corner)
		for grown in Geometry2D.offset_polygon(hull, APRON):
			for part in Geometry2D.intersect_polygons(grown, square):
				out.append({"id": id, "kind": "glasshouse", "crop": crop_of("glasshouse", {}), "poly": part, "area": area, "built": true})
	return out


static func _touch(a: Array, b: Array) -> bool:
	return a.any(func(p): return b.any(func(q): return not Geometry2D.intersect_polygons(p, q).is_empty()))


static func _streets(district: Dictionary) -> Array:
	var out: Array = []
	for r in district.get("roads", []):
		var pts := MapSites.pts(r.pts)
		for k in pts.size() - 1:
			out.append({"a": pts[k], "b": pts[k + 1], "half": float(r.w) * 0.5})
	return out


## Where `poly`'s post stands: just inside its edge, at the place nearest a street that is clear of the carriageways, the
## buildings and the water: {at, front}, or {} if there is none. With no streets at all, the first clear place.
static func _post(poly: PackedVector2Array, inner: Rect2, streets: Array, walls: Array[PackedVector2Array], water: Dictionary) -> Dictionary:
	var best := {}
	var best_gap := INF
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var length := a.distance_to(b)
		if length < 0.5:
			continue
		var inward := (b - a).orthogonal() / length
		if not Geometry2D.is_point_in_polygon((a + b) * 0.5 + inward * 0.2, poly):
			inward = -inward
		var n := maxi(1, int(length / POST_STEP))
		for k in n:
			var at := a.lerp(b, (k + 0.5) / n) + inward * POST_IN
			if not inner.has_point(at) or not Geometry2D.is_point_in_polygon(at, poly):
				continue
			var gap := INF
			var toward := -inward
			var blocked := false
			for s in streets:
				var c := Geometry2D.get_closest_point_to_segment(at, s.a, s.b)
				var d := at.distance_to(c)
				if d < float(s.half) + POST_CLEAR:
					blocked = true
					break
				if d - float(s.half) < gap:
					gap = d - float(s.half)
					toward = (c - at) / d
			if blocked or (not best.is_empty() and gap >= best_gap):
				continue
			if OsmWater.wet(water, at) or walls.any(func(w): return Geometry2D.is_point_in_polygon(at, w)):
				continue
			best = {"at": at, "front": toward}
			best_gap = gap
	return best


## How much of `a` lies inside `b`, in square metres.
static func _shared(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var s := 0.0
	for part in Geometry2D.intersect_polygons(a, b):
		s += absf(Geo.signed_area(part))
	return s
