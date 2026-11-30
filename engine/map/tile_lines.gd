## The transit lines of a world of tiles, made from all its maps together, so a line gets longer as tiles are added. The
## map's own routes (OsmRoute: each tile has the part inside it, joined up here) come first, trams before trains before
## buses and those with more stops first, MOST of them. A world whose maps have no routes gets what it did before: a train on
## the railway with the most stops (Line.pick), and a bus between its bus stops along the streets.
class_name TileLines
extends RefCounted

const MOST := 4               # lines running at once
const GAP := 150.0            # metres: a route's way stops where it jumps further than this (a stretch on no tile)
const STOP_REACH := 45.0      # a mapped stop this near the way is on it
const STOPS_APART := 40.0     # stops nearer than this along it are one (the two sides of a road)
const SHORTEST := 150.0
const MODES := {"tram": "tram", "light_rail": "tram", "train": "train", "bus": "bus"}  # route -> the vehicle that runs it
const WANTED := ["tram", "light_rail", "train", "bus"]  # ...in the order they are taken
const BUS_STOP_REACH := 15.0  # a stop this near a made-up bus route is on it


## `places`: the world's tiles ([{key, district}]), the first first; `roads`: its street graph. [{name, kind, line}].
static func of(places: Array, roads: RoadGraph) -> Array:
	var mapped := _mapped(places)
	return mapped if not mapped.is_empty() else _made(places, roads)


static func _mapped(places: Array) -> Array:
	var answers: Array = places.map(func(p): return p.district.get("transit", {}))
	var names: Array = []
	for a in answers:
		names.append_array(a.get("elements", []).filter(func(e): return e.get("type", "") == "node"))
	var region := TileKey.region_of(places[0].key)
	var rect := TileKey.rect(places[0].key)
	for p in places:
		rect = rect.merge(TileKey.rect(p.key))
	var routes := OsmRoute.of(OsmRoute.merged(answers), {"elements": names},
		func(lat: float, lon: float) -> Vector2: return TileKey.local(lat, lon, region), rect, GAP)
	var found := {}  # "kind ref" -> the longest way of it (a route is mapped once each direction, or in variants)
	for r in routes:
		if not MODES.has(r.mode):
			continue
		var way := PackedVector2Array()
		for k in range(0, r.pts.size() - 1, 2):
			way.append(Vector2(r.pts[k], r.pts[k + 1]))
		var stops: Array = r.stops.map(func(s): return {"name": s.name, "at": Vector2(s.at[0], s.at[1])})
		var line := Line.through(way, stops, "", STOP_REACH, STOPS_APART, SHORTEST)
		if line != null:
			line.stops = _once(line.stops)
		if line == null or line.stops.size() < 2:
			continue
		var called := "%s %s" % [str(MODES[r.mode]).capitalize(), r.ref]
		if not found.has(called) or line.length > found[called].line.length:
			line.number = r.ref
			line.name = str(line.stops[line.stops.size() - 1].name)
			if str(r.colour) != "":
				line.colour = Color.from_string(str(r.colour), Color(0, 0, 0, 0))
			found[called] = {"name": called, "kind": MODES[r.mode], "line": line, "mode": WANTED.find(r.mode)}
	var out: Array = found.values()
	out.sort_custom(func(a, b):
		if a.mode != b.mode:
			return a.mode < b.mode
		if a.line.stops.size() != b.line.stops.size():
			return a.line.stops.size() > b.line.stops.size()
		return a.name < b.name)
	return out.slice(0, MOST)


# Stops that follow each other under one name are one (an interchange's several platforms).
static func _once(stops: Array) -> Array:
	var out: Array = []
	for s in stops:
		if out.is_empty() or str(s.name) == "" or str(s.name) != str(out.back().name):
			out.append(s)
	return out


# Where the maps have no routes: a train on the railway, and a bus between the bus stops.
static func _made(places: Array, roads: RoadGraph) -> Array:
	var tracks: Array = []
	var stops: Array = []
	var trams: Array = []
	var buses: Array = []
	for p in places:
		var square := TileKey.rect(p.key)
		var rail: Dictionary = p.district.get("rail", {})
		tracks.append_array(rail.get("tracks", []))
		stops.append_array(rail.get("stops", []).filter(func(s): return square.has_point(s.at)))
		for point in p.district.get("street", {}).get("points", []):
			if point.kind in ["tram_stop", "bus_stop"] and square.has_point(point.at):
				var entry := {"at": point.at, "name": str((point.get("tags", {}) as Dictionary).get("name", ""))}
				(trams if point.kind == "tram_stop" else buses).append(entry)
	var out: Array = []
	var line := Line.pick({"tracks": tracks, "stops": stops}, trams)
	if line != null:
		line.name = str(line.stops[line.stops.size() - 1].name)  # (its sign: where it goes)
		out.append({"name": "train", "kind": "train", "line": line})
	var route := _bus(buses, places[0].get("market", TileKey.rect(places[0].key).get_center()), roads)
	if route != null:
		out.append({"name": "bus", "kind": "bus", "line": route})
	return out


# A bus from the stop nearest `from`, along the streets to the stop furthest from it on foot, stopping at each it passes.
static func _bus(stops: Array, from: Vector2, roads: RoadGraph) -> Line:
	if stops.size() < 2 or roads == null:
		return null
	stops.sort_custom(func(a, b): return (a.at as Vector2).distance_to(from) < (b.at as Vector2).distance_to(from))
	var first: Vector2 = stops[0].at
	var route := PackedVector2Array()
	var longest := 0.0
	for s in stops.slice(1):
		var way := PackedVector2Array([first])
		way.append_array(roads.route(first, s.at))
		var metres := 0.0
		for k in way.size() - 1:
			metres += way[k].distance_to(way[k + 1])
		if metres > longest:
			longest = metres
			route = way
	var line := Line.through(route, stops, "", BUS_STOP_REACH, STOPS_APART, 120.0)
	if line == null or line.stops.size() < 2:
		return null
	line.name = str(line.stops[line.stops.size() - 1].name)
	return line
