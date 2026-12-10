## Where people are, and which streets they walk: an estimate of a tile's population density and its foot traffic, made from its
## map when the tile is built (a pure function of it, so the same for everyone; not saved). A guess, not a census:
##  - **people**: each building's floor area (its outline times its storeys) holds residents or workers by what the map calls it;
##    tram and bus stops, stations and where streets run off the tile are places many walk to and from;
##  - **walks**: from where people live to those places and the shops near them, from the stops to where they work, and through
##    the tile from edge to edge, each walk weighted by how many and thinned with distance;
##  - **traffic**: every walk is laid along the streets (RoadGraph, the way the walkers go), and each stretch counts what passes.
## A market on a heavy stretch is passed by many; a back alley by few. Passersby walk these same walks, and as many of them as
## the walks add up to. The heat is **one scale for every tile** (FULL_STRETCH walkers is full), so places can be compared.
class_name MapTraffic
extends RefCounted

const RESIDENT_M2 := 40.0   # floor area to a resident, and to a worker
const WORKER_M2 := 30.0
## [share of a building's floor that is homes, share that is work], by what the map calls it; any other: MIXED.
const USES := {"apartments": [1.0, 0.0], "residential": [1.0, 0.0], "house": [1.0, 0.0], "detached": [1.0, 0.0], "terrace": [1.0, 0.0],
	"semidetached_house": [1.0, 0.0], "dormitory": [1.0, 0.0], "office": [0.0, 1.0], "commercial": [0.0, 1.0], "retail": [0.0, 1.0],
	"supermarket": [0.0, 1.0], "industrial": [0.0, 0.4], "warehouse": [0.0, 0.2], "school": [0.0, 1.0], "university": [0.0, 1.0],
	"hospital": [0.0, 1.0], "civic": [0.0, 0.7], "public": [0.0, 0.7], "kiosk": [0.0, 1.0], "roof": [0.0, 0.0], "garage": [0.0, 0.0],
	"garages": [0.0, 0.0], "shed": [0.0, 0.0], "hut": [0.0, 0.0], "church": [0.0, 0.1]}
const MIXED := [0.6, 0.3]
const SHOPS := ["retail", "supermarket", "kiosk"]  # a worker here draws SHOP_DRAW times as many callers as one in an office
const SHOP_DRAW := 4.0
## How many people a place on the street draws, as so many workers would.
const STOP_DRAW := 120.0
const STATION_DRAW := 500.0
const EDGE_DRAW := 60.0    # (where a street leaves the tile: the town beyond)
const FADE := 150.0        # metres at which a place draws a quarter of what it does next door
const CHOICES := 4         # how many places a block's walks are shared among
const WALKS := 300         # the most walks kept (the heaviest)
const SPACING := 12.0      # metres between the street graph's points
const BLOCK := 30.0        # buildings are gathered to blocks this size, each walking from the nearest street point
## The two scales, set from the story's Frankfurt tiles (2026-12-10): a tile whose walks add to ORDINARY_TILE sends an ordinary
## crowd (factor 1; its middle tile is about that), and a stretch FULL_STRETCH walk is as hot as heat goes (about 1 in 30 of
## its stretches pass more; half pass under 220).
const ORDINARY_TILE := 3000.0
const FULL_STRETCH := 3000.0
const LEAST := 0.15        # a tile with nothing mapped still sees someone pass now and then
const MOST := 3.0


## {people: {residents, workers}, density: [{at, people}] (a block each), factor (how many pass, against an ordinary tile's 1),
## walks: [{from, to, weight, path}] heaviest first, streets: [{a, b, heat}] with heat 0..1 of FULL_STRETCH}.
static func of(district: Dictionary, tile_key: String) -> Dictionary:
	var square := TileKey.rect(tile_key)
	var graph := RoadGraph.new()
	for r in district.get("roads", []):
		graph.add_polyline(MapSites.pts(r.pts), SPACING)
	var blocks := {}  # cell -> {at (sum), n, residents, workers, draw}
	var residents := 0.0
	var workers := 0.0
	for b in district.get("buildings", []):
		var outline := MapSites.pts(b.poly)
		var middle := _middle(outline)
		if not square.has_point(middle):
			continue
		var floors := Geo.area(outline) * maxf(1.0, float(b.get("levels", 1)))
		var use: Array = USES.get(str(b.get("kind", "")), MIXED)
		var live: float = floors * float(use[0]) / RESIDENT_M2
		var work: float = floors * float(use[1]) / WORKER_M2
		var cell := Vector2i((middle / BLOCK).floor())
		if not blocks.has(cell):
			blocks[cell] = {"sum": Vector2.ZERO, "n": 0, "residents": 0.0, "workers": 0.0, "draw": 0.0}
		var k: Dictionary = blocks[cell]
		k.sum += middle
		k.n += 1
		k.residents += live
		k.workers += work
		k.draw += work * (SHOP_DRAW if str(b.get("kind", "")) in SHOPS else 0.0)
		residents += live
		workers += work
	var places := _places(district, tile_key)  # [{at, draw, kind}]: stops, stations, where the streets leave
	var density: Array = []
	var homes: Array = []  # {at, n}
	var jobs: Array = []
	var shops: Array = []  # {at, draw}
	for cell in blocks:
		var k: Dictionary = blocks[cell]
		var at: Vector2 = k.sum / float(k.n)
		density.append({"at": at, "people": k.residents + k.workers})
		if k.residents > 0.5:
			homes.append({"at": at, "n": k.residents})
		if k.workers > 0.5:
			jobs.append({"at": at, "n": k.workers})
		if k.draw > 0.5:
			shops.append({"at": at, "draw": k.draw})
	var walks: Array = []
	var sinks: Array = places + shops
	for h in homes:
		_share(walks, h.at, h.n, sinks)
	var stops := places.filter(func(p): return p.kind != "street")
	for j in jobs:
		_share(walks, j.at, j.n, stops if not stops.is_empty() else places)
	var edges := places.filter(func(p): return p.kind == "street")
	for i in edges.size():  # through the tile, edge to edge
		for k in range(i + 1, edges.size()):
			walks.append({"from": edges[i].at, "to": edges[k].at, "weight": EDGE_DRAW * 2.0 / float(maxi(1, edges.size() - 1))})
	walks = walks.filter(func(w): return (w.from as Vector2).distance_to(w.to) > SPACING)
	walks.sort_custom(func(a, b): return a.weight > b.weight or (a.weight == b.weight and str(a.from) + str(a.to) < str(b.from) + str(b.to)))
	var everyone := 0.0  # (counted before the light walks are dropped)
	for w in walks:
		everyone += w.weight
	walks = walks.slice(0, WALKS)
	var heat := {}  # stretch -> {a, b, heat}
	for w in walks:
		var path := PackedVector2Array([w.from])
		path.append_array(graph.route(w.from, w.to))
		w["path"] = path
		for i in range(1, path.size() - 2):  # (the first and last legs are the walk to the street, not a street)
			var a := path[i]
			var b := path[i + 1]
			var key := [a, b] if a.x < b.x or (a.x == b.x and a.y < b.y) else [b, a]
			if not heat.has(key):
				heat[key] = {"a": key[0], "b": key[1], "heat": 0.0}
			heat[key].heat += w.weight
	var streets: Array = heat.values()
	for s in streets:
		s.heat = minf(1.0, s.heat / FULL_STRETCH)
	return {"people": {"residents": residents, "workers": workers}, "density": density, "walks": walks, "streets": streets,
		"factor": clampf(everyone / ORDINARY_TILE, LEAST, MOST)}


## How heavy the traffic passing `at` is, 0..1: the busiest stretch within `reach` metres.
static func at(streets: Array, point: Vector2, reach := 15.0) -> float:
	var best := 0.0
	for s in streets:
		if s.heat > best and Geometry2D.get_closest_point_to_segment(point, s.a, s.b).distance_to(point) <= reach:
			best = s.heat
	return best


# `n` people at `from`, shared among the CHOICES places that draw them most from there.
static func _share(walks: Array, from: Vector2, n: float, places: Array) -> void:
	var weighed: Array = []
	for p in places:
		var far := 1.0 + from.distance_to(p.at) / FADE
		weighed.append({"to": p.at, "pull": p.draw / (far * far)})
	weighed.sort_custom(func(a, b): return a.pull > b.pull)
	weighed = weighed.slice(0, CHOICES)
	var all := 0.0
	for c in weighed:
		all += c.pull
	if all <= 0.0:
		return
	for c in weighed:
		walks.append({"from": from, "to": c.to, "weight": n * c.pull / all})


# The places on the street that people walk to and from: stops, stations, and where the walkable streets leave the tile (the
# same places the crowd comes and goes by: MapBusy).
static func _places(district: Dictionary, tile_key: String) -> Array:
	var draws := {"stop": STOP_DRAW, "station": STATION_DRAW, "street": EDGE_DRAW}
	return MapBusy.gates(district, tile_key).map(func(g): return {"at": g.at, "draw": draws[g.kind], "kind": g.kind})


static func _middle(poly: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for p in poly:
		sum += p
	return sum / float(maxi(1, poly.size()))
