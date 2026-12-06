## A district's street furniture: the small things that make a street read as one, from the map where it has them (points
## and lines from TileSource's "land" layer: `points`), placed where they would stand, and street lamps along the streets
## that are lit where it hasn't mapped each lamp. Only looked at (StreetThingsBuilder), but for what a skateboard or a walker
## bumps into (hedges and walls are solid). Each thing belongs to the tile it stands in, as its buildings do.
##   lamp  bus_stop  tram_stop  stop_sign  give_way  traffic_light  crossing (a zebra across the road)  bike_stand  bench
##   bin  recycling  organics  fountain (some of them have a bin of the sim's in front: MapLitter)
##   outlet (a power socket for the hero's phone: on one lamp in OUTLET_ONE_IN, and on a gas station's walls)
##   and lines: hedge  wall  fence
class_name StreetThings
extends RefCounted

## The Overpass filters for the points (TileSource asks for nodes of each) and the lines (ways).
const NODES := [
	"[\"highway\"~\"^(street_lamp|bus_stop|stop|give_way|traffic_signals|crossing)$\"]",
	"[\"railway\"=\"tram_stop\"]",
	"[\"amenity\"~\"^(bicycle_parking|bench|waste_basket|recycling|drinking_water)$\"]",
]
const LINES := ["[\"barrier\"~\"^(hedge|wall|fence|retaining_wall)$\"]"]
const LAMP_EVERY := 30.0     # metres between the lamps put up along a lit street
const LAMP_IN := 0.5         # metres in from the kerb a lamp stands
const LAMP_NEAR := 14.0      # a mapped lamp this near takes the place of one put up
const STOP_IN := 1.4         # a bus stop's shelter, in from the kerb
const SIGN_IN := 0.4
const MARKED := ["zebra", "marked", "uncontrolled", "traffic_signals"]  # crossings painted on the road
## Where a district's map says nothing of lamps (its `lamps_unmapped`), its streets of these kinds are lit.
const LIT_KINDS := ["primary", "secondary", "tertiary", "residential", "pedestrian", "living_street"]
## How near a road is looked for (further than any is wide): the cells the roads and lamps are sorted into, so that placing
## a thing looks only at what is round it, however big the map.
const ROAD_NEAR := 32.0
const OUTLET_ONE_IN := 3     # so many lamps to one with a socket on its pole (picked by where it stands: the same every time)
const FUEL_OUTLETS := 3      # a gas station building has sockets on this many of its walls, the longest


## The points and lines of a raw answer, by kind, in region metres: {points: [{kind, at, tags}], lines: [{kind, pts}]}. (What
## TileSource keeps in the district, as "street".)
static func points(overpass: Dictionary, tile_key: String) -> Dictionary:
	return points_in(overpass, MapFrame.tile(tile_key))


## The same in any frame (MapFrame: the story's Frankfurt is one of its own).
static func points_in(overpass: Dictionary, frame: MapFrame) -> Dictionary:
	var pts: Array = []
	var lines: Array = []
	for e in overpass.get("elements", []):
		var tags: Dictionary = e.get("tags", {})
		if e.get("type", "") == "node" and e.has("lat"):
			var kind := kind_of(tags)
			if kind != "":
				pts.append({"kind": kind, "at": frame.local(float(e.lat), float(e.lon)), "tags": tags})
		elif e.get("type", "") == "way" and tags.has("barrier"):
			var kind: String = {"hedge": "hedge", "wall": "wall", "retaining_wall": "wall", "fence": "fence"}.get(str(tags.barrier), "")
			var line := OsmDressing.points(e.get("geometry", []), frame)
			if kind != "" and line.size() >= 2:
				lines.append({"kind": kind, "pts": line})
	return {"points": pts, "lines": lines}


## What a mapped point is ("" if nothing we draw).
static func kind_of(tags: Dictionary) -> String:
	match str(tags.get("highway", "")):
		"street_lamp":
			return "lamp"
		"bus_stop":
			return "bus_stop"
		"stop":
			return "stop_sign"
		"give_way":
			return "give_way"
		"traffic_signals":
			return "traffic_light"
		"crossing":
			return "crossing" if str(tags.get("crossing", "")) in MARKED or str(tags.get("crossing:markings", "no")) not in ["no", ""] else ""
	if str(tags.get("railway", "")) == "tram_stop":
		return "tram_stop"
	match str(tags.get("amenity", "")):
		"bicycle_parking":
			return "bike_stand"
		"bench":
			return "bench"
		"waste_basket":
			return "bin"
		"recycling":
			return "organics" if ORGANIC.any(func(k): return str(tags.get(k, "no")) == "yes") else "recycling"
		"drinking_water":
			return "fountain"
	return ""


## A recycling point that takes food or garden waste: the town's organics (WasteBin), not its bottles.
const ORGANIC := ["recycling:organic", "recycling:food_waste", "recycling:compost", "recycling:green_waste"]


## Where each thing stands: {things: [{kind, at, yaw, width}], lines: [{kind, pts}]}, those of `tile_key` only ("" for a map
## that isn't a tile: all of it, the story's). `kerbs` (the district's) puts them on the pavement, facing the road.
static func of(district: Dictionary, kerbs: Kerbs, tile_key := "") -> Dictionary:
	var street: Dictionary = district.get("street", {"points": [], "lines": []})
	var owned := TileKey.rect(tile_key) if tile_key != "" else Rect2(-1e7, -1e7, 2e7, 2e7)
	var things: Array = []
	var lamps := {}  # cell (LAMP_NEAR a side) -> the lamps standing in it
	var roads := _roads_by_cell(district)
	for p in street.points:
		var at: Vector2 = p.at
		if not owned.has_point(at):
			continue
		match p.kind:
			"crossing":
				var road := _nearest_road(roads, at)
				if not road.is_empty() and road.d < float(road.w):
					things.append({"kind": "crossing", "at": road.c, "yaw": _yaw(road.dir), "width": float(road.w)})
			"stop_sign", "give_way", "traffic_light":
				var e := _nearest_kerb(kerbs, at, 12.0)
				if not e.is_empty():
					things.append({"kind": p.kind, "at": e.c + (e.side as Vector2) * SIGN_IN, "yaw": _yaw(-(e.side as Vector2))})
			"bus_stop", "tram_stop":
				var e := _nearest_kerb(kerbs, at, 15.0)
				if not e.is_empty():
					things.append({"kind": p.kind, "at": e.c + (e.side as Vector2) * STOP_IN, "yaw": _yaw(-(e.side as Vector2))})
			_:
				var e := _nearest_kerb(kerbs, at, 3.0)  # (a lamp or a bench mapped in the road: onto the pavement beside it)
				var spot := at
				var yaw := 0.0
				if not e.is_empty():
					yaw = _yaw(-(e.side as Vector2))
					if kerbs.height_at(at) == 0.0 and _in_road(roads, at):
						spot = e.c + (e.side as Vector2) * LAMP_IN
				things.append({"kind": p.kind, "at": spot, "yaw": yaw})
				if p.kind == "lamp":
					_add_lamp(lamps, spot)
	# lamps along the lit streets, where the map hasn't put its own
	var unmapped: bool = district.get("lamps_unmapped", false)  # (a map that says nothing of lamps: its streets are lit by kind)
	for r in district.get("roads", []):
		if not (r.get("lit", false) or (unmapped and str(r.get("class", "")) in LIT_KINDS)):
			continue
		var pts := MapSites.pts(r.pts)
		var half := float(r.w) * 0.5
		var side := 1.0
		for k in pts.size() - 1:
			var a := pts[k]
			var b := pts[k + 1]
			var length := a.distance_to(b)
			if length < 1.0:
				continue
			var dir := (b - a) / length
			var n := Vector2(-dir.y, dir.x)
			var t := LAMP_EVERY * 0.5
			while t < length:
				var at := a + dir * t + n * side * (half + LAMP_IN)
				side = -side
				t += LAMP_EVERY
				if not owned.has_point(at) or (kerbs != null and kerbs.height_at(at) == 0.0 and str(r.get("class", "")) != "pedestrian"):
					continue  # (only on a pavement: not over a junction, not in a building)
				if _lamp_near(lamps, at):
					continue
				_add_lamp(lamps, at)
				things.append({"kind": "lamp", "at": at, "yaw": _yaw(-n * signf(-side)), "made": true})
	var lines: Array = []
	var square := Geo.rect_poly(owned)
	for l in street.lines:
		for piece in Geometry2D.intersect_polyline_with_polygon(l.pts, square):
			if piece.size() >= 2:
				lines.append({"kind": l.kind, "pts": piece})
	for t in things.filter(func(t): return t.kind == "lamp" and has_outlet(t.at)):
		things.append({"kind": "outlet", "at": t.at, "yaw": t.yaw})
	things.append_array(_fuel_outlets(district, owned))
	return {"things": things, "lines": lines}


## Does the lamp standing at `at` have a socket on its pole?
static func has_outlet(at: Vector2) -> bool:
	return posmod(hash(Vector2i(at.round())), OUTLET_ONE_IN) == 0


# The sockets on a gas station's walls (a building the map tags amenity=fuel: OsmImport), in the middle of its longest walls.
# A socket's yaw turns its front back into the wall, so it stands out from it (as one on a lamp stands out from the pole).
static func _fuel_outlets(district: Dictionary, owned: Rect2) -> Array:
	var out: Array = []
	for b in district.get("buildings", []):
		if not b.get("fuel", false):
			continue
		var pts := MapSites.pts(b.poly)
		var walls: Array = []
		for k in pts.size():
			walls.append([pts[k], pts[(k + 1) % pts.size()]])
		walls.sort_custom(func(a, c): return a[0].distance_squared_to(a[1]) > c[0].distance_squared_to(c[1]))
		for wall in walls.slice(0, FUEL_OUTLETS):
			var mid: Vector2 = (wall[0] + wall[1]) * 0.5
			var n: Vector2 = (wall[1] - wall[0]).normalized().orthogonal()
			if Geometry2D.is_point_in_polygon(mid + n * 0.2, pts):
				n = -n
			if owned.has_point(mid):
				out.append({"kind": "outlet", "at": mid, "yaw": _yaw(-n)})
	return out


static func _yaw(facing: Vector2) -> float:
	return atan2(-facing.x, -facing.y)


static func _nearest_kerb(kerbs: Kerbs, at: Vector2, radius: float) -> Dictionary:
	if kerbs == null:
		return {}
	var best := {}
	var best_d := INF
	for i in kerbs.edges_near(at, radius):
		var e: Dictionary = kerbs.edges[i]
		var c := Geometry2D.get_closest_point_to_segment(at, e.a, e.b)
		if c.distance_to(at) < best_d:
			best_d = c.distance_to(at)
			best = {"c": c, "side": e.side}
	return best


# The road segments of the district, sorted into ROAD_NEAR cells: cell -> [[a, b, width]], in the map's order, each in every
# cell it comes within ROAD_NEAR of.
static func _roads_by_cell(district: Dictionary) -> Dictionary:
	var cells := {}
	for r in district.get("roads", []):
		var pts := MapSites.pts(r.pts)
		for k in pts.size() - 1:
			if pts[k].distance_to(pts[k + 1]) <= 0.1:
				continue
			var seg := [pts[k], pts[k + 1], float(r.w)]
			var box := Rect2(pts[k], Vector2.ZERO).expand(pts[k + 1]).grow(ROAD_NEAR)
			var lo := Vector2i((box.position / ROAD_NEAR).floor())
			var hi := Vector2i((box.end / ROAD_NEAR).floor())
			for x in range(lo.x, hi.x + 1):
				for y in range(lo.y, hi.y + 1):
					var c := Vector2i(x, y)
					if not cells.has(c):
						cells[c] = []
					cells[c].append(seg)
	return cells


# The nearest road within ROAD_NEAR of `at` ({c, d, dir, w}), or {}.
static func _nearest_road(roads: Dictionary, at: Vector2) -> Dictionary:
	var best := {}
	var best_d := ROAD_NEAR
	for seg in roads.get(Vector2i((at / ROAD_NEAR).floor()), []):
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var c := Geometry2D.get_closest_point_to_segment(at, a, b)
		if c.distance_to(at) < best_d:
			best_d = c.distance_to(at)
			best = {"c": c, "d": best_d, "dir": (b - a).normalized(), "w": seg[2]}
	return best


static func _in_road(roads: Dictionary, at: Vector2) -> bool:
	var r := _nearest_road(roads, at)
	return not r.is_empty() and r.d < float(r.w) * 0.5


static func _add_lamp(lamps: Dictionary, at: Vector2) -> void:
	var c := Vector2i((at / LAMP_NEAR).floor())
	if not lamps.has(c):
		lamps[c] = []
	lamps[c].append(at)


# Is a lamp standing within LAMP_NEAR of `at`?
static func _lamp_near(lamps: Dictionary, at: Vector2) -> bool:
	var c := Vector2i((at / LAMP_NEAR).floor())
	for x in range(c.x - 1, c.x + 2):
		for y in range(c.y - 1, c.y + 2):
			if lamps.get(Vector2i(x, y), []).any(func(l): return (l as Vector2).distance_to(at) < LAMP_NEAR):
				return true
	return false
