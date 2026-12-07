## The story's ways about town: tram 11 along its own tracks, the golf cart's line inside the bank's gate, the taxi between
## the gate and the towns, and the walks out to those towns, with the barrel fires along them. It reads where everything is from
## the scenario it belongs to (Scenario.routes).
class_name StoryTransit
extends RefCounted

var _sc: WeakRef  # (the scenario holds this: no cycle)
var sc: Scenario:
	get:
		return _sc.get_ref()


func _init(scenario: Scenario) -> void:
	_sc = weakref(scenario)


static func eastbound(route: Dictionary) -> bool:
	return float(route.pts[route.pts.size() - 2]) > float(route.pts[0])


## Tram line 11, both ways, along its own tracks (the district's `routes`): a car each way, waiting where TRAM_WAITS says.
func add_trams(w: World) -> void:
	for r in sc.district.get("routes", []):
		if str(r.ref) != Scenario.TRAM:
			continue
		var way := MapSites.pts(r.pts)
		var places: Array = r.stops.map(func(s): return {"name": str(s.name), "at": Vector2(s.at[0], s.at[1])})
		var line := Line.through(way, places, "%s %s" % [Scenario.TRAM, str(r.to).get_slice(" ", 0)], Scenario.TRAM_STOP_REACH, 30.0)
		if line == null:
			continue
		line.number = Scenario.TRAM
		line.colour = Scenario.TRAM_COLOUR
		var called := Scenario.TRAM_QUEST if eastbound(r) else "tram_west"
		var at := maxi(0, line.stop_called(Scenario.TRAM_WAITS[called]))
		w.build_zone = Scenario.zone_at(line.stops[at].at)
		w.transit.add_on(called, "tram", line, at)


## The tram's stops by the station, one each way: where passersby come and go.
func station_stops() -> Array:
	var out: Array = []
	for called in [Scenario.TRAM_QUEST, "tram_west"]:
		for r in sc.district.get("routes", []):
			if str(r.ref) != Scenario.TRAM or eastbound(r) != (called == Scenario.TRAM_QUEST):
				continue
			for s in r.stops:
				if str(s.name) == Scenario.TRAM_WAITS[Scenario.TRAM_QUEST]:
					out.append(Vector2(s.at[0], s.at[1]))
	return out


## The shuttle, waiting inside the gate. Its line is laid out by hand (SecurityGate.plan): from its pad inside the gate, round
## the market hall and along the plaza, to the bank's door; and back.
func add_shuttle(w: World) -> void:
	var gate := sc.ecb_gate
	var way := PackedVector2Array([gate.pad])
	way.append_array(PackedVector2Array(gate.route))
	way.append(gate.entrance)
	var line := Line.through(way, [{"at": gate.pad, "name": "the gate"}, {"at": gate.entrance, "name": "the main entrance"}], "", 1.0, 20.0, 10.0)
	var cart := w.transit.add_on("shuttle", "cart", line) if line != null else null
	if cart == null:
		cart = w.transit.add("shuttle", "cart", gate.pad, gate.pad_heading)
	cart.heading = gate.pad_heading
	cart.prev_heading = cart.heading


## The taxi's stands, the bank's first (where the taxi waits to begin with).
func taxi_rows() -> Array:
	return [StoryPlaces.TAXI_BANK, StoryPlaces.TAXI_FARM, StoryPlaces.TAXI_HARBOUR]


## The taxi between the bank's gate and the towns further out (once the story opens the service).
func add_taxi(w: World) -> void:
	if sc.ecb_gate.is_empty():
		return
	for row in taxi_rows():
		var stand := _kerbside(row.near, row.side)
		w.taxis.add_stand(row.name, stand.at, stand.sign)
		if w.taxis.cab() == null:
			w.build_zone = Scenario.zone_at(stand.at)
			w.transit.add(Taxis.CAB, "taxi", stand.at, (stand.along as Vector2).angle())


# The kerb of the carriageway nearest `near`, on its side toward `side`: {at (where a car stands, in its outer lane), sign (on
# the pavement beside it), along (the way the street runs)}.
func _kerbside(near: Vector2, side: Vector2) -> Dictionary:
	var best := Geo.nearest_on_roads(near, sc.district.roads.filter(func(r): return str(r.get("class", "")) != "pedestrian"))
	var out: Vector2 = (best.along as Vector2).orthogonal()
	if out.dot(side - (best.on as Vector2)) < 0.0:
		out = -out
	# (In its outer lane; on a narrow street out onto the verge, far enough from the middle that turning round from there ends on
	# the road again: Transit.u_turn.)
	var half := float(best.road.w) * 0.5
	var off := maxf(half - 2.5, float(Vehicle.SPECS.taxi.uturn) - half - 2.0)
	return {"at": best.on + out * off, "sign": best.on + out * (maxf(half, off + 1.8) + 1.0), "along": best.along}


## The way from the bank's gate out to the farm town, along the streets.
func farm_way() -> PackedVector2Array:
	return _from_the_gate(Scenario.FARM_SITE)


## The way from the bank's gate out to the harbour town, along the streets.
func harbour_way() -> PackedVector2Array:
	return _from_the_gate(Scenario.HARBOUR_SITE)


# Out of the bank's grounds by the gate, to the road, and along the streets to the town on `site`.
func _from_the_gate(site: Dictionary) -> PackedVector2Array:
	if sc.ecb_gate.is_empty():
		return PackedVector2Array()
	var way := PackedVector2Array([StoryPlaces.ECB_GATE])
	way.append_array(sc.roads.route(StoryPlaces.ECB_GATE, StoryGround.town_places(site)[0]))
	return way


## The walk from the tram's stop above the harbour down to its town: from whichever of its two platforms is the shorter way.
func harbour_stop_way() -> PackedVector2Array:
	var best := PackedVector2Array()
	for r in sc.district.get("routes", []):
		for s in r.stops:
			if str(r.ref) == Scenario.TRAM and str(s.name) == Scenario.HARBOUR_STOP:
				var at := Vector2(s.at[0], s.at[1])
				var way := PackedVector2Array([at])
				way.append_array(sc.roads.route(at, StoryGround.town_places(Scenario.HARBOUR_SITE)[0]))
				if best.is_empty() or Geo.length(way) < Geo.length(best):
					best = way
	return best


## Barrel fires along the ways to the farms and the harbour, and from the tram's stop down to the harbour town,
## ROUTE_FIRE_GAP apart at most: it is a long way in the cold.
func add_route_fires(w: World) -> void:
	var put: Array[Vector2] = []
	for way in [farm_way(), harbour_way(), harbour_stop_way()]:
		_add_fires_along(w, way, put)


## Barrel fires along `way` (a route of points), as along the ways to the farms: a cold walk made in hops from one to the next.
func add_fires_along(w: World, way: PackedVector2Array, gap := Scenario.ROUTE_FIRE_GAP) -> void:
	var put: Array[Vector2] = []
	_add_fires_along(w, way, put, gap)


# Fires along `way`, but none where one of `put` (those already lit for a way) stands near.
func _add_fires_along(w: World, way: PackedVector2Array, put: Array[Vector2], gap := Scenario.ROUTE_FIRE_GAP) -> void:
	var since := 0.0  # metres since the last warm place (the bank town's fire, near the gate)
	for k in way.size() - 1:
		var length := way[k].distance_to(way[k + 1])
		var along := (way[k + 1] - way[k]).normalized()
		var from := 0.0
		while since + (length - from) >= gap * 0.9:
			from += gap * 0.9 - since
			since = 0.0
			var at := _beside_the_road(way[k] + along * from, along.orthogonal())
			if put.all(func(p): return p.distance_to(at) > Scenario.ROUTE_FIRE_APART):
				put.append(at)
				w.build_zone = Scenario.zone_at(at)
				var fire := w.add_fire(at)
				sc.facing[fire] = 0.0
				sc.route_fires.append(fire)
		since += length - from


# The nearest dry ground off the carriageways and out of the buildings, to one side or the other of `p` on a street.
func _beside_the_road(p: Vector2, across: Vector2) -> Vector2:
	var district := sc.district
	var walls: Array = district.buildings.map(func(b): return MapSites.pts(b.poly))
	for slide in [0.0, 12.0, -12.0, 24.0, -24.0]:  # (further along, where the way runs through a building)
		for by in [4.0, -4.0, 6.0, -6.0, 8.0, -8.0, 10.0, -10.0]:
			var at: Vector2 = p + across * by + across.orthogonal() * slide
			if OsmWater.wet(district.get("water", {}), at) or walls.any(func(poly): return Geometry2D.is_point_in_polygon(at, poly)):
				continue
			if district.roads.all(func(r): return _off_road(at, r)):
				return at
	return p + across * 3.0


func _off_road(at: Vector2, road: Dictionary) -> bool:
	var pts := MapSites.pts(road.pts)
	for k in pts.size() - 1:
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, pts[k], pts[k + 1])) < float(road.w) * 0.5 + 0.6:
			return false
	return true
