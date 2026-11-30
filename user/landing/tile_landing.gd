## A landing anywhere on the planet, and the world that grows from it: **a list of tiles** (TileKey), each with its map from
## OpenStreetMap (OsmImport), the first the one the game began on. Every tile starts the same way (`_seed`): a tent keeper's
## camp (an atom: its keeper, its bins and fountain) with a fire on the street nearest the point the player chose, where the
## hero sets foot, and bins littered over the rest of it (MapLitter). Nothing else: who lives there is the player's to choose. Passersby come and go as busy as its map says
## (MapBusy). A tile can be added to a world already played (`add`, then `settle` once the save is laid over the rest), and
## nothing already there is touched. No story: no cast, quests or opening crash; the money gun is in hand from the start.
class_name TileLanding
extends Landing

const STARTS_AT := 1.0 / 24.0  # of a day: 07:00 (the clock's day begins at 06:00)
## What the hero brings: a little food and drink (Commerce.START_KIT) and a barrel fire to put down if the market is far off,
## for the cold bites (see Cold).
const KIT := {"barrel_fire": 1}
const FARMS_MARKED := 6       # farms named on the map, the biggest
const STREET_POINTS := 8.0  # metres between the street graph's points (RoadGraph.add_polyline)
const MARKET_REACH := 45.0  # metres within which the town walks straight (RoadGraph.shortcut): the atom's layout, end to end
const BORDER_WALLS := 60.0  # how far over a border a tile's walkers know the walls
const CARS_APART := 30.0    # two lines' cars don't start this near each other
const STOPS_ONE := 60.0     # stops of one name this near each other are marked once on the map
## Where the hero sets foot beside a tile's camp: so far along its street from its middle, and out from the kerb.
const SPAWN_ALONG := 1.5
const SPAWN_OFF := 2.2

var key := ""        # the first tile, "16/x/y"
var lat := 0.0       # where the player chose to land on it
var lon := 0.0
var site := {}       # where its camp stands (SiteFinder.pick)
var market := Vector2.ZERO
var landform: Landform  # the shape of its land (TileSource.landform): sites keep off the slopes, walkers climb
## Every tile of the world, the first first: [{key, lat, lon, district, landform, site, market, spawn, pending}]. `pending`:
## added to a world that was saved without it, so not seeded until the save is in (`settle`).
var places: Array = []


## `district` is the tile's map (OsmImport.tile of the tile that holds lat, lon); `land` the shape of its land (none: flat, as
## the headless tests have it).
func _init(tile_key: String, map: Dictionary, at_lat: float, at_lon: float, land: Landform = null) -> void:
	var first := add(tile_key, map, at_lat, at_lon, land)
	key = tile_key
	district = map
	lat = at_lat
	lon = at_lon
	landform = first.landform
	site = first.site
	market = first.market


## Another tile for the world: its map, where the player chose to land on it, and the shape of its land. `pending`: the world
## it joins is a save that doesn't have it yet. Returns its place.
func add(tile_key: String, map: Dictionary, at_lat: float, at_lon: float, land: Landform = null, pending := false) -> Dictionary:
	var shape: Landform = land if land != null else Landform.new()
	var chosen := TileKey.local(at_lat, at_lon, TileKey.region_of(tile_key))
	var camp := SiteFinder.pick(map, tile_key, shape, chosen)
	var place := {"key": tile_key, "lat": at_lat, "lon": at_lon, "district": map, "landform": shape, "site": camp,
		"market": Cluster.spot(camp, 0.0, "kerb", 0.6), "spawn": Cluster.spot(camp, SPAWN_ALONG, "kerb", SPAWN_OFF), "pending": pending}
	places.append(place)
	return place


## `add` a tile from the cache (`dir`: TileSource). False if its map isn't there, it is in another region (TileKey) than the
## first, or the world has it already.
func add_cached(tile_key: String, at_lat: float, at_lon: float, pending := false, dir := TileSource.CACHE) -> bool:
	if has(tile_key) or not TileSource.ready(tile_key, dir) or TileKey.region_of(tile_key) != TileKey.region_of(key):
		return false
	var map := TileSource.district(tile_key, dir)
	add(tile_key, map, at_lat, at_lon, TileSource.landform(tile_key, map, dir), pending)
	return true


func has(tile_key: String) -> bool:
	return places.any(func(p): return p.key == tile_key)


## The place of the tile last added: where the newest camp is.
func newest() -> Dictionary:
	return places.back()


## The world a save or a new game asks for ({kind: "world", tiles: [{key, lat, lon}]}, or one {kind: "tile", ...}), from the
## cache; null if the first tile isn't there or any of the others.
static func of_spec(spec: Dictionary, dir := TileSource.CACHE) -> TileLanding:
	var list: Array = spec.get("tiles", [spec])
	var first: Dictionary = list[0]
	if not TileSource.ready(first.key, dir):
		return null
	var map := TileSource.district(first.key, dir)
	var landing := TileLanding.new(first.key, map, float(first.lat), float(first.lon), TileSource.landform(first.key, map, dir))
	for t in list.slice(1):
		if not landing.add_cached(t.key, float(t.lat), float(t.lon), false, dir):
			return null
	return landing


## A new world on the tiles `keys`, each landed on at its middle, from the cache; null if any of them isn't there.
static func of_keys(keys: Array, dir := TileSource.CACHE) -> TileLanding:
	var tiles: Array = []
	for k in keys:
		var at: Array = TileKey.middle(k)
		tiles.append({"key": k, "lat": at[0], "lon": at[1]})
	return of_spec({"kind": "world", "tiles": tiles}, dir)


## Every tile of the world, the first first: [{key, district, landform}] (and the rest of its place).
func tiles() -> Array:
	return places


## The height the views call 0: the land at the first market (0 where it is flat).
func datum() -> float:
	return 0.0 if landform.flat else landform.height_at(market)


func build() -> World:
	var w := World.new()
	w.landform = landform if places.size() == 1 else Landform.joined(places.map(func(t): return [TileKey.rect(t.key), t.landform]))
	w.roads = RoadGraph.new()
	w.roads.shortcut = MARKET_REACH
	w.clock.time = STARTS_AT * Clock.DAY_SECONDS
	w.passersby.near_hero = true
	for place in places:
		_ground(w, place)
	for i in places.size():
		_walls_across(w, places[i])
	for place in places:
		if not place.pending:
			_seed(w, place)
	_run_lines(w)
	var here: Dictionary = places.filter(func(p): return not p.pending).back()
	start = here.spawn
	start_yaw = _facing_camp(here)
	return w


## Seeds the tiles added since the save `w` now holds was made, as a new game seeds a tile, and says what is new to the views
## (World.arrivals). The hero belongs at the newest's `spawn`. Returns whether there was anything to settle.
func settle(w: World) -> bool:
	var any := false
	for place in places:
		if not place.pending:
			continue
		var before := {}
		for list in [w.drones, w.machines, w.bins, w.fires]:
			for o in list:
				before[o] = true
		w.zones.add_tile(place.key)  # (the save knew nothing of it)
		var was := w.seeding
		w.seeding = true  # (named by the tile, as at a new game: "16/x/y#0", ...)
		_seed(w, place)
		w.seeding = was
		for list in [w.drones, w.machines, w.bins, w.fires]:
			for o in list:
				if not before.has(o) and not w.arrivals.has(o):
					w.arrivals.append(o)
		place.pending = false
		start = place.spawn
		start_yaw = _facing_camp(place)
		any = true
	if any:
		_run_lines(w)  # (the lines, longer now: the save's vehicles moved onto them, and any new line's added)
	return any


# What a tile's map gives the world, whoever lives there: its streets, what can't be walked through, its parks, farms and
# passersby. Made again on every build, never saved.
func _ground(w: World, place: Dictionary) -> void:
	var map: Dictionary = place.district
	for r in map.roads:
		w.roads.add_polyline(MapSites.pts(r.pts), STREET_POINTS)  # (a street on two tiles' maps shares its points: one network)
	w.zones.add_tile(place.key)
	for b in map.buildings:
		w.nav.add_static(place.key, MapSites.pts(b.poly))  # (nobody walks through walls)
	for piece in map.get("water", {}).get("pieces", []):
		w.nav.add_static(place.key, piece)  # (nor into the river: over the bridges, which are streets cut out of it: OsmWater)
	for area in map.get("green", {}).get("areas", []):
		if area.kind == "green":
			w.parks.append(area.poly)
	w.farms.append_array(map.get("farms", []))
	var crowd := MapBusy.of(map, place.key)
	w.passersby.busy[place.key] = crowd.factor
	for gate in crowd.gates:
		w.passersby.gates.append({"zone": place.key, "at": gate.at, "kind": gate.kind})


# A tile's start: the camp (a tent keeper, standing, and a fire, with a place along the street kept for each who may come:
# Atom), and the bins all over it, clear of the camp, the places it keeps and its tent row, and the spot the hero lands.
func _seed(w: World, place: Dictionary) -> void:
	var city := Atom.seed(w, place.key, place.site.point, place.site)  # (with its own bins: what one town lives on)
	var taken: Array = [place.spawn]
	for list in [w.machines, w.fires, w.bins]:
		for o in list:
			if o.zone == place.key:
				taken.append(o.pos)
	for i in range(int(Catalog.machine("tent").ladder.stat(Catalog.machine("tent").ladder.top(), "cap", 0)) + 1):
		taken.append(city.residence.bed_pos(city, i))
	for role in city.residence.slots:  # (and where its workers will set up: Workers)
		taken.append(city.residence.slots[role].at)
	for f in place.district.get("farms", []):
		if (f.post as Vector2).is_finite():
			taken.append(f.post)
	var found := MapLitter.of(place.district, place.key, WasteBin.litter_kinds(), taken)
	var count := {}
	for f in found:
		count[f.kind] = int(count.get(f.kind, 0)) + 1
	w.build_zone = place.key
	var made := {}
	for f in found:
		var b := w.add_bin(f.kind, f.at, WasteBin.litter_start(f.kind, count[f.kind]))
		b.front = f.front
		b.source = "litter"
		if not made.has(f.kind):
			made[f.kind] = []
		made[f.kind].append(b)
	for kind in made:
		WasteBin.litter(made[kind])


# The yaw that faces a tile's tent keeper from where the hero lands.
func _facing_camp(place: Dictionary) -> float:
	var tent: Array = Atom.LAYOUT.tent
	var to: Vector2 = Cluster.spot(place.site, tent[0], tent[1], tent[2]) - (place.spawn as Vector2)
	return atan2(-to.x, -to.y)


## A vehicle for each of the world's lines (TileLines), made from all its tiles. A vehicle already there keeps its place: at
## the stop of its line nearest where it stands, the line having maybe grown. (Vehicles are named "line/<name>", the same
## whatever order tiles came in, so a save's are found again.)
func _run_lines(w: World) -> void:
	var lines := TileLines.of(places, w.roads)
	var names := lines.map(func(l): return l.name)
	for v in w.vehicles.duplicate():
		if v.uid.begins_with("line/") and not v.name in names:  # (a line the bigger world no longer runs)
			w.vehicles.erase(v)
			w.heating.vehicles.erase(v)
	for l in lines:
		var v := w.transit.vehicle(l.name)
		if v == null:
			var was := w.build_zone
			w.build_zone = key
			var count: int = w._seeded.get(key, 0)
			v = w.transit.add_on(l.name, l.kind, l.line, _free_stop(w, l.line))
			v.uid = "line/%s" % l.name
			w._seeded[key] = count  # (it took no name of the tile's)
			w.build_zone = was
		else:
			var at := 0
			for k in l.line.stops.size():
				if (l.line.stops[k].at as Vector2).distance_to(v.pos) < (l.line.stops[at].at as Vector2).distance_to(v.pos):
					at = k
			v.going = -1
			v.then = PackedVector2Array()
			v.path = null
			v.speed = 0.0
			v.state = Vehicle.State.AT_STOP
			v.run_on(l.line, at)


# The first stop of `line` with no car standing at it (lines often share their stops), else its first.
func _free_stop(w: World, line: Line) -> int:
	for k in line.stops.size():
		if not w.vehicles.any(func(v): return v.pos.distance_to(line.stops[k].at) < CARS_APART):
			return k
	return 0


# The walls of the tiles round `place` that are near its edge, known to its walkers too: a runner who fetches from over the
# border walks round them.
func _walls_across(w: World, place: Dictionary) -> void:
	var reach := TileKey.rect(place.key).grow(BORDER_WALLS)
	var round := w.zones.around(place.key)
	for other in places:
		if other.key in round:
			for b in other.district.buildings:
				var poly := MapSites.pts(b.poly)
				if reach.has_point(poly[0]):
					w.nav.add_static(place.key, poly)


## The whole world's map as one district, for the map screen: every tile's buildings, streets, water, greens and farms.
func map_district() -> Dictionary:
	if places.size() == 1:
		return district
	var out := {"bounds": district.bounds.duplicate(), "buildings": [], "roads": [], "squares": [], "farms": [],
		"water": {"pieces": [], "edges": []}, "green": {"areas": [], "trees": PackedVector2Array()}, "rail": {"tracks": [], "stops": []},
		"street": district.get("street", {})}
	var seen := {}
	for p in places:
		var d: Dictionary = p.district
		for b in d.buildings:
			if not seen.has(b.get("id", b.poly)):
				seen[b.get("id", b.poly)] = true
				out.buildings.append(b)
		for list in ["roads", "squares", "farms"]:
			out[list].append_array(d.get(list, []))
		for pair in [["water", "pieces"], ["green", "areas"], ["rail", "tracks"]]:
			out[pair[0]][pair[1]].append_array(d.get(pair[0], {}).get(pair[1], []))
		for k in 2:
			out.bounds[k] = minf(out.bounds[k], d.bounds[k])
			out.bounds[k + 2] = maxf(out.bounds[k + 2], d.bounds[k + 2])
	return out


## Metres on foot from `a` to `b` along the town's streets (RoadGraph.route), the way its people go: on a hill, the metres on
## the flat it takes (Walking.effort), so a place up a slope is as far off as it feels.
static func walked(w: World, a: Vector2, b: Vector2) -> float:
	var points: Array = [a]
	points.append_array(Array(w.roads.route(a, b)))
	return w.walking.effort(points)


func landmarks(w: World) -> Array:
	var marks: Array = places.map(func(p): return {"pos": p.market, "label": "market", "color": Color(0.9, 0.7, 0.25)})
	for m in w.machines:
		if m.shelter != null:
			marks.append({"pos": m.pos, "label": "tent city", "color": Color(0.45, 0.35, 0.6)})
	for h in w.hospitals:
		marks.append({"pos": h.pos, "label": "first aid", "color": Color(0.9, 0.25, 0.25)})
	for m in w.machines:
		if m.kind in ["scrap_camp", "thrift_stall"]:
			marks.append({"pos": m.pos, "label": "camp" if m.kind.ends_with("camp") else "stall", "color": Color(0.45, 0.6, 0.35)})
	var posted: Array = w.farms.filter(func(f): return (f.post as Vector2).is_finite())
	for f in posted.slice(0, FARMS_MARKED):  # (the biggest: their fields are drawn on the map anyway)
		marks.append({"pos": f.post, "label": OsmFarms.sign_of(f).get_slice("\n", 0).to_lower(), "color": Color(0.7, 0.55, 0.2)})
	var stops: Array = []
	for v in w.vehicles:
		if v.line != null:
			for s in v.line.stops:
				var called: String = str(s.name) if str(s.name) != "" else v.name
				if not stops.any(func(m): return m.label == called and (m.pos as Vector2).distance_to(s.at) < STOPS_ONE):
					stops.append({"pos": s.at, "label": called, "color": Color(0.25, 0.45, 0.75)})
	marks.append_array(stops)
	return marks


func title() -> String:
	var street := str(site.get("street", ""))
	return "Tile %s%s" % [key, "  ·  the market on " + street if street != "" else ""]


func spec() -> Dictionary:
	return {"kind": "world", "tiles": places.map(func(p): return {"key": p.key, "lat": p.lat, "lon": p.lon})}
