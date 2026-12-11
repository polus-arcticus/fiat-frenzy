## Where a game begins and the world that grows from it: **a list of tiles** (TileKey), each with its map from OpenStreetMap
## (OsmImport), the first the one the game began on. Every tile starts the same way (`_seed`): a tent keeper's camp (an atom:
## its keeper, its bins and fountain) with a fire on the street nearest the point the player chose, where the hero sets foot,
## and bins littered over the rest of it (MapLitter). Nothing else: who lives there is the player's to choose. Passersby come and
## go as busy as its map says (World.add_crowd). A tile can be added to a world already played (`add`, then `settle` once the save is
## laid over the rest), and nothing already there is touched. No cast, quests or opening crash; the money gun is in hand from
## the start.
##
## The story is such a world too (Scenario): its own tiles, with what it changes of them said by overriding the methods for it
## (`_site`, `_seed`, `_run_lines`, `_start`, `_quests`, `openings`).
class_name TileLanding
extends RefCounted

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
const RING_SPAWN := 2.5   # and in a ring, so far from the fire toward its way in
const TREE_CROWN := 2.0   # how far past a ring's clear ground a tree must stand, for its crown

var key := ""        # the first tile, "16/x/y"
var lat := 0.0       # where the player chose to land on it
var lon := 0.0
var site := {}       # where its camp stands (SiteFinder.pick)
var market := Vector2.ZERO
var landform: Landform  # the shape of its land (TileSource.landform): sites keep off the slopes, walkers climb
var district := {}   # the first tile's map (the story's: all of its tiles', joined)
var facing := {}     # a thing in the world -> the yaw it faces (for its view)
var start := Vector2.ZERO  # where the hero begins
var start_yaw := 0.0
## Every tile of the world, the first first: [{key, lat, lon, district, landform, site, market, spawn, pending, kerbs}].
## `pending`: added to a world that was saved without it, so not seeded until the save is in (`settle`). `site`, `market` and
## `spawn` are those of its camp ({} and unused for a tile with none).
var places: Array = []
var _kerbs: Kerbs
var _outlets := {}  # tile key -> the positions of its sockets (StreetThings), worked out when first asked


## `district` is the tile's map (OsmImport.tile of the tile that holds lat, lon); `land` the shape of its land (none: flat, as
## the headless tests have it). With no `tile_key`, a world with no tiles yet: whoever makes it adds them, then calls `_first`.
func _init(tile_key := "", map := {}, at_lat := 0.0, at_lon := 0.0, land: Landform = null) -> void:
	if tile_key != "":
		add(tile_key, map, at_lat, at_lon, land)
		_first()


# The world's first tile is the one it is called after.
func _first() -> void:
	var first: Dictionary = places[0]
	key = first.key
	district = first.district
	lat = first.lat
	lon = first.lon
	landform = first.landform
	site = first.site
	market = first.market


## Another tile for the world: its map, where the player chose to land on it, and the shape of its land. `pending`: the world
## it joins is a save that doesn't have it yet. Returns its place.
func add(tile_key: String, map: Dictionary, at_lat: float, at_lon: float, land: Landform = null, pending := false) -> Dictionary:
	var shape: Landform = land if land != null else Landform.new()
	var camp := _site(map, tile_key, shape, TileKey.local(at_lat, at_lon, TileKey.region_of(tile_key)))
	if camp.has("plaza"):
		_fell(map, camp.point)
	var place := {"key": tile_key, "lat": at_lat, "lon": at_lon, "district": map, "landform": shape, "site": camp,
		"market": Vector2.ZERO, "spawn": Vector2.ZERO, "pending": pending}
	if not camp.is_empty():
		place.market = market_of(camp)
		if camp.has("plaza"):  # (inside the ring, between its way in and the fire, looking across)
			place.spawn = (camp.point as Vector2) + (camp.out as Vector2) * RING_SPAWN
		else:
			place.spawn = StreetFrame.spot(camp, SPAWN_ALONG, "kerb", SPAWN_OFF)
	places.append(place)
	_kerbs = null  # (the world's are longer now)
	return place


# No trees where a ring is pitched round `middle` (OsmDressing scattered them over the park before anyone came).
func _fell(map: Dictionary, middle: Vector2) -> void:
	var green: Dictionary = map.get("green", {})
	if not green.has("trees"):
		return
	var standing := PackedVector2Array()
	for tree in green.trees:
		if tree.distance_to(middle) > SiteFinder.PLAZA_CLEAR + TREE_CROWN:
			standing.append(tree)
	green["trees"] = standing


# Where a tile's camp stands: a plaza with room for a ring near the point chosen, or else the street nearest it with room.
func _site(map: Dictionary, tile_key: String, shape: Landform, chosen: Vector2) -> Dictionary:
	return camp_for(map, tile_key, shape, chosen)


## The camp a tile gets for the point `chosen` on it: what a landing builds, and what SiteScreen shows before it does.
static func camp_for(map: Dictionary, tile_key: String, shape: Landform, chosen: Vector2) -> Dictionary:
	var plaza := SiteFinder.plaza(map, tile_key, Atom.RING, shape, chosen)
	return plaza if not plaza.is_empty() else SiteFinder.pick(map, tile_key, Atom.LAYOUT, shape, chosen, Atom.MARKET)


## Where that camp's market is (Vector2.INF with no camp).
static func market_of(camp: Dictionary) -> Vector2:
	if camp.is_empty():
		return Vector2.INF
	return camp.point if camp.has("plaza") else StreetFrame.spot(camp, 0.0, "kerb", 0.6)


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


## The world a save or a new game asks for ({kind: "world", tiles: [{key, lat, lon}]}), from the
## cache; null if the first tile isn't there or any of the others. `saved`: the tiles of the save about to be laid over it
## (empty for a new game); any it lacks has joined the world since, and is `pending` (`settle`).
static func of_spec(spec: Dictionary, dir := TileSource.CACHE, saved: Array = []) -> TileLanding:
	var list: Array = spec.get("tiles", [spec])
	var first: Dictionary = list[0]
	if not TileSource.ready(first.key, dir):
		return null
	var map := TileSource.district(first.key, dir)
	var landing := TileLanding.new(first.key, map, float(first.lat), float(first.lon), TileSource.landform(first.key, map, dir))
	for t in list.slice(1):
		var since: bool = not saved.is_empty() and not saved.any(func(s): return s.key == t.key)
		if not landing.add_cached(t.key, float(t.lat), float(t.lon), since, dir):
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


## Where a game starts, on the map: each tile's camp. (Their surroundings are dressed up: Jewels.)
func starting_areas() -> PackedVector2Array:
	var out := PackedVector2Array()
	for place in places:
		if not place.site.is_empty():
			out.append(place.market)
	return out


## Which buildings get a door cut into them (CityBuilder): {building id: {edge, t, width, height}}.
func openings() -> Dictionary:
	return {}


## The raised pavements and kerb lines of every tile, each cut to its square, and joined (each tile's own is kept on its place):
## the world's (what a board grinds and rolls rough on), and what the views draw and stand things on. Made once. (May be asked
## first on the thread that bakes the city, before the world is built.)
func kerbs() -> Kerbs:
	if _kerbs == null:
		_kerbs = Kerbs.of_tiles(places, openings())
	return _kerbs


## The world on these tiles, as it is when the game begins.
func build() -> World:
	var w := World.new()
	w.kerbs = kerbs()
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
	_start()
	_quests(w)
	w.phone.mains = outlets_near
	_banks(w)
	return w


# The ways up to an upgrade room: each tile's banks (BankBranches), and the one room they lead to.
func _banks(w: World) -> void:
	var doors: Array = []
	var bounds := TileKey.rect(places[0].key)
	for place in places:
		bounds = bounds.merge(TileKey.rect(place.key))
		if _has_branch(place):
			doors.append_array(BankBranches.of(place.district, place.key))
	w.banks.build(doors, bounds)


# Do this tile's banks have a way up? (The story's own tiles have the ECB's instead.)
func _has_branch(_place: Dictionary) -> bool:
	return true


## The map's power sockets in the tile `at` is in (Phone): on its lamps and gas stations, as they are drawn (TileBake).
func outlets_near(at: Vector2) -> Array:
	for place in places:
		if not TileKey.rect(place.key).has_point(at):
			continue
		if not _outlets.has(place.key):
			var things: Array = StreetThings.of(place.district, place.get("kerbs"), place.key).things
			_outlets[place.key] = things.filter(func(t): return t.kind == "outlet").map(func(t): return t.at)
		return _outlets[place.key]
	return []


# What the world's quests are: the way up for the town of the tile last landed on.
func _quests(w: World) -> void:
	var zone: String = newest().key
	w.quests.book.add(TownQuest.id(zone), TownQuest.entry(w, zone))


# The hero begins beside the camp of the tile last landed on.
func _start() -> void:
	var here: Dictionary = places.filter(func(p): return not p.pending).back()
	start = here.spawn
	start_yaw = _facing_camp(here)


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
	walls_and_parks(w, map, func(outline: PackedVector2Array): w.nav.add_static(place.key, outline), openings(), outlines)
	w.farms.append_array(map.get("farms", []))
	w.add_crowd(place.key, place.district)


## What `map` gives `w` that walkers and the cold read: every outline nobody walks through (its buildings, but for the `hollow`
## ones, then its water: over a river by the bridges, which are streets cut out of it) goes to `wall`, and its parks (cold for
## the hero, and where a camp may go) to the world.
static func walls_and_parks(w: World, map: Dictionary, wall: Callable, hollow := {}, outlines_of := Callable()) -> void:
	for b in map.buildings:
		if hollow.is_empty() or not hollow.has(int(b.id)):
			for outline in (outlines_of.call(b) if outlines_of.is_valid() else [MapSites.pts(b.poly)]):
				wall.call(outline)
	for piece in map.get("water", {}).get("pieces", []):
		wall.call(piece)
	for area in map.get("green", {}).get("areas", []):
		if area.kind == "green":
			w.parks.append(area.poly)


# A tile's start: the camp (a tent keeper, standing, and a fire, with a place along the street kept for each who may come:
# Atom), and the bins all over it, clear of the camp and the spot the hero lands.
func _seed(w: World, place: Dictionary) -> void:
	var city := Atom.seed(w, place.key, place.site.point, place.site)  # (with its own bins: what one town lives on)
	_litter(w, place, [place.spawn] + _around(w, city))


# What a bin littered round the camp of `city` keeps clear of: what stands there, the places it keeps and its tent row.
func _around(w: World, city: Machine) -> Array:
	var taken: Array = w.zones.standing_in(city.zone).map(func(o): return o.pos)
	for i in range(int(Catalog.machine("tent").ladder.stat(Catalog.machine("tent").ladder.top(), "cap", 0)) + 1):
		taken.append(city.residence.bed_pos(city, i))
	for role in city.residence.slots:  # (and where its workers will set up: Workers)
		var slot: Dictionary = city.residence.slots[role]
		for key in ["at", "tent", "pile"]:  # (a ring's places have a tent behind, and a camp's a pile)
			if slot.has(key):
				taken.append(slot[key])
	return taken


# Bins all over a tile (MapLitter), clear of `taken` and of its farms' posts.
func _litter(w: World, place: Dictionary, taken: Array) -> void:
	for f in place.district.get("farms", []):
		if (f.post as Vector2).is_finite():
			taken.append(f.post)
	var found := MapLitter.of(place.district, place.key, WasteBin.litter_kinds(), taken)
	MapFrontages.shift_clear(found, place.district, place.key, openings())  # (out of the cafés and off the trees)
	var count := {}
	for f in found:
		count[f.kind] = int(count.get(f.kind, 0)) + 1
	w.build_zone = place.key
	var made := {}
	for f in found:
		var b := w.add_bin(f.kind, f.at, WasteBin.litter_start(f.kind, count[f.kind]))
		b.front = f.front
		b.source = "litter"
		b.mapped = f.mapped
		if not made.has(f.kind):
			made[f.kind] = []
		made[f.kind].append(b)
	for kind in made:
		WasteBin.litter(made[kind])
	_skips(w, place, taken + found.map(func(f): return f.at))


# The skips in a tile's alleys (MapAlleys), clear of `taken`, each of a kind that is its own place's. One nobody could walk to
# from a street (a yard shut in by its buildings) is left out: a hauler sent there would never arrive.
func _skips(w: World, place: Dictionary, taken: Array) -> void:
	var spots := MapAlleys.of(place.district, place.key, taken)
	var made: Array = []
	for i in spots.size():
		var kind: String = WasteBin.SKIPS[absi(hash(Vector2i(spots[i].at))) % WasteBin.SKIPS.size()]
		var b := w.add_skip(kind, spots[i].at, "%s#skip%d" % [place.key, i])
		b.front = spots[i].front
		b.source = "litter"  # (not the town's own: Lodging, the atom's bins)
		made.append(b)
	var streets: Array = place.district.roads.filter(func(r): return r["class"] != "service")
	if streets.is_empty():
		return
	for b: WasteBin in made:
		var street: Vector2 = w.nav.nearest_open(place.key, Geo.nearest_on_roads(b.pos, streets).on)
		if w.nav.path(place.key, street, b.pos + b.front * 1.2).is_empty():
			w.bins.erase(b)
			w.zones.invalidate()


# The yaw that faces a tile's tent keeper from where the hero lands.
func _facing_camp(place: Dictionary) -> float:
	var to: Vector2 = Atom.spot(place.site, "tent").at - (place.spawn as Vector2)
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
	var hollow := openings()
	for other in places:
		if other.key in round:
			for b in other.district.buildings:
				if reach.has_point(MapSites.pts(b.poly)[0]) and not hollow.has(int(b.id)):
					for outline in outlines(b):
						w.nav.add_static(place.key, outline)


## What nobody walks through of `building`: its outline.
func outlines(building: Dictionary) -> Array:
	return [MapSites.pts(building.poly)]


## The whole world's map as one district, for the map screen: every tile's buildings, streets, water, greens and farms.
func map_district() -> Dictionary:
	if places.size() == 1:
		return district
	return join(places.map(func(p): return p.district))


## The districts of several tiles as one: their buildings (each once), streets, squares, farms, water, greens and their trees,
## street furniture and rail, and the box round them all. (What lies in two tiles' margins is there twice.)
static func join(maps: Array) -> Dictionary:
	var out := {"bounds": maps[0].bounds.duplicate(), "buildings": [], "roads": [], "squares": [], "farms": [],
		"water": {"pieces": [], "edges": []}, "green": {"areas": [], "trees": PackedVector2Array()}, "rail": {"tracks": [], "stops": []},
		"street": {"points": [], "lines": []}}
	var seen := {}
	for d: Dictionary in maps:
		for b in d.buildings:
			if not seen.has(b.get("id", b.poly)):
				seen[b.get("id", b.poly)] = true
				out.buildings.append(b)
		for list in ["roads", "squares", "farms"]:
			out[list].append_array(d.get(list, []))
		for pair in [["water", "pieces"], ["water", "edges"], ["green", "areas"], ["green", "trees"], ["rail", "tracks"], ["rail", "stops"],
				["street", "points"], ["street", "lines"]]:
			var more: Variant = d.get(pair[0], {}).get(pair[1])
			if more != null:
				var all: Variant = out[pair[0]][pair[1]]
				all.append_array(more)
				out[pair[0]][pair[1]] = all  # (a packed array is a copy: put it back)
		for k in 2:
			out.bounds[k] = minf(out.bounds[k], d.bounds[k])
			out.bounds[k + 2] = maxf(out.bounds[k + 2], d.bounds[k + 2])
	return out


## The places the map screen marks: [{pos, label, kind (MapScreen.MARKS: how it is coloured)}], with a `color` of its own
## where the place has one.
func landmarks(w: World) -> Array:
	var marks: Array = places.map(func(p): return {"pos": p.market, "label": "market", "kind": "market"})
	for m in w.machines:
		if m.shelter != null:
			marks.append({"pos": m.pos, "label": "tent city", "kind": "tents"})
	for h in w.hospitals:
		marks.append({"pos": h.pos, "label": "first aid", "kind": "aid"})
	for m in w.machines:
		if m.kind in ["scrap_camp", "thrift_stall"]:
			marks.append({"pos": m.pos, "label": "camp" if m.kind.ends_with("camp") else "stall", "kind": "stall"})
	var posted: Array = w.farms.filter(func(f): return (f.post as Vector2).is_finite())
	for f in posted.slice(0, FARMS_MARKED):  # (the biggest: their fields are drawn on the map anyway)
		marks.append({"pos": f.post, "label": OsmFarms.sign_of(f).get_slice("\n", 0).to_lower(), "kind": "farm"})
	var stops: Array = []
	for v in w.vehicles:
		if v.line != null:
			for s in v.line.stops:
				var called: String = str(s.name) if str(s.name) != "" else v.name
				if not stops.any(func(m): return m.label == called and (m.pos as Vector2).distance_to(s.at) < STOPS_ONE):
					stops.append({"pos": s.at, "label": called, "kind": "stop"})
	marks.append_array(stops)
	for door in w.banks.doors:
		marks.append({"pos": door.at, "label": "bank" if door.name == "bank" else "bank offices", "kind": "bank"})
	return marks


## What the map screen calls the place.
func title() -> String:
	var street := str(site.get("street", ""))
	return "Tile %s%s" % [key, "  ·  the market on " + street if street != "" else ""]


## Whether this is the story (its cast, quests, rides and opening crash are built), or a sandbox.
func story() -> bool:
	return false


## The vehicles (by name: Vehicle.name) that are wholly the world's own: its controllers draw and ride them (the story's golf
## cart).
func own_rides() -> Array:
	return []


## Is the vehicle called `called` the world's own to ride just now, so nobody gets on it at its door (a quest has it: the
## story's tram)?
func held(_w: World, _called: String) -> bool:
	return false


## What a save needs to build this world again: {kind: "world", tiles: [{key, lat, lon}]}, or {kind: "story"}.
func spec() -> Dictionary:
	return {"kind": "world", "tiles": places.map(func(p): return {"key": p.key, "lat": p.lat, "lon": p.lon})}
