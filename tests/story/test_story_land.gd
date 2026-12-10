## Sim tests: the story's Frankfurt is tiles like any world's (data/story_tiles, cut by tools/story_tiles.gd): its water, green
## and trees, street furniture and tracks, with what the story changes on them (StoryGround).
extends TestCase


func test_a_frame_round_trips_and_a_tile_frame_is_the_tiles() -> void:
	var f := MapFrame.around(50.1086307, 8.6687641, Rect2(), "somewhere")
	check(f.local(50.1086307, 8.6687641).length() < 0.001, "a frame round a point is centred on it")
	var p := Vector2(1234.5, -678.9)
	var ll := f.lat_lon(p)
	check(f.local(ll[0], ll[1]).distance_to(p) < 0.01, "and a point goes to the planet and back to within a centimetre")
	var t := MapFrame.tile(Fixtures.tile_key())
	var region := TileKey.region_of(Fixtures.tile_key())
	check(t.local(50.11, 8.67) == TileKey.local(50.11, 8.67, region) and t.rect == TileKey.rect(Fixtures.tile_key()), "a tile's frame is the tile's region metres and its square, as before")


func test_slow_the_storys_two_markets_keep_their_people_up() -> void:
	var sc := Fixtures.full_story()
	var w := sc.build()
	w.add_player(sc.start, 25.0)
	w.player.make_needless()
	w.passersby.gates.clear()  # (the town's balance is measured by itself: passersby only add to what it sells)
	Atom.grow(w, sc.market_city)
	Atom.grow(w, sc.ecb_market)
	for zone in [StoryGround.HOME_TILE, Scenario.ECB_ZONE]:
		Fixtures.fund(w, zone)  # (both at the start: the one the hero is not in lives on in summary, and tires)
	for pair in [[StoryGround.HOME_TILE, sc.start], [Scenario.ECB_ZONE, sc.ecb_market.pos]]:
		w.player.pos = pair[1]
		var downs := 0
		for i in int(Clock.DAY_SECONDS) * 3:
			w.tick(1.0)
			if i % 60 == 0:
				downs += w.zones.drones_in(pair[0]).filter(func(d): return d.care != "").size()
		check(downs == 0, "funded, nobody of the %s market goes down in three days (%d sightings)" % [pair[0], downs])


func test_the_story_reaches_the_farms_at_baerengarten() -> void:
	var sc := Fixtures.scenario()
	var w := sc.build()
	var gardens := Rect2(StoryPlaces.FARM + Vector2(-264.0, -72.0), Vector2(450.0, 280.0))  # Im Bärengarten, over the Main from the bank
	var there: Array = w.farms.filter(func(f): return gardens.has_point(f.post))
	check(there.any(func(f): return f.kind == "allotment" and f.crop == "grain") and there.any(func(f): return f.kind == "glasshouse"),
		"its allotments and glasshouses are farm land, with posts (%d)" % there.size())
	var huts: Array = sc.district.buildings.filter(func(b): return b.kind == "hut" and gardens.has_point(MapSites.pts(b.poly)[0]))
	check(huts.size() > 10 and huts.all(func(b): return b.h < 3.0), "the gardens' huts are low (%d)" % huts.size())
	var from: Vector2 = StoryPlaces.ECB_GATE
	var best := INF
	for f in there:
		var way := PackedVector2Array([from])
		way.append_array(sc.roads.route(from, f.post))
		var length := 0.0
		var dry: bool = way[way.size() - 2].distance_to(f.post) < 80.0
		for k in way.size() - 1:
			length += way[k].distance_to(way[k + 1])
			for i in int(way[k].distance_to(way[k + 1]) / 2.0):
				dry = dry and not OsmWater.wet(sc.district.water, way[k].move_toward(way[k + 1], i * 2.0 + 1.0))
		if dry:
			best = minf(best, length)
	check(best < 2000.0, "and the streets reach one from the bank's gate, over a bridge (%.0f m)" % best)


func test_tram_11_waits_at_both_ends_of_the_story() -> void:
	var d := Fixtures.district()
	var off := 0.0
	var checked := 0
	for r in d.routes:
		for k in range(0, r.pts.size() - 1, 20):
			var p := Vector2(r.pts[k], r.pts[k + 1])
			var near := INF
			for t in d.rail.tracks:
				for i in t.pts.size() - 1:
					near = minf(near, Geometry2D.get_closest_point_to_segment(p, t.pts[i], t.pts[i + 1]).distance_to(p))
			off = maxf(off, near)
			checked += 1
	check(d.routes.size() == 2 and d.routes.all(func(r): return r.ref == "11" and r.colour == Scenario.TRAM_COLOUR), "the line both ways, in its colour")
	check(checked > 10 and off < 1.0, "its band lies along the mapped tracks (%d places, %.2f m off at worst)" % [checked, off])
	var w := Fixtures.scenario().build()
	for called in ["tram_east", "tram_west"]:
		var tram := w.transit.vehicle(called)
		var way := tram.line.stops.map(func(s): return s.name)
		check(tram.kind == "tram" and tram.line.number == "11" and way.size() == 17 and way[tram.stop] == Scenario.TRAM_WAITS[called], "%s waits at %s (%d stops)" % [called, way[tram.stop], way.size()])
	var east := w.transit.vehicle("tram_east")
	var names: Array = east.line.stops.map(func(s): return s.name)
	var last: Dictionary = east.line.stops[names.find("Riederhöfe")]
	check(names[-1] == "Riederhöfe" and (last.at as Vector2).distance_to(StoryPlaces.HARBOUR) < 600.0, "and out east to Riederhöfe, by the harbour town (%.0f m)" % (last.at as Vector2).distance_to(StoryPlaces.HARBOUR))
	check(names.find("Römer/Paulskirche") > east.stop and names.find("Börneplatz") > names.find("Römer/Paulskirche") and names.find("Ostbahnhof/Sonnemannstraße") > names.find("Börneplatz"),
		"from the station past the Paulskirche and Börneplatz to the bank's stop")
	w.add_player(east.pos, 0.0)
	var streets := w.transit.ride(east)
	var stray := 0.0
	for p in east.path.pts:
		stray = maxf(stray, p.distance_to(east.line.pos_at(east.line._project(p).s)))
	check(streets and stray < 2.0, "and it drives its own track there (%.2f m off at worst)" % stray)


func test_the_story_has_its_green_and_trees() -> void:
	var d := Fixtures.district()
	var green: Dictionary = d.get("green", {})
	check(not green.is_empty() and green.areas.any(func(a): return a.kind == "green") and green.areas.any(func(a): return a.kind == "wood"), "parks and woods: %d areas" % green.get("areas", []).size())
	var trees: PackedVector2Array = green.get("trees", PackedVector2Array())
	check(trees.size() > 1000, "and %d trees in them" % trees.size())
	var walls: Array = d.buildings.map(func(b): return MapSites.pts(b.poly))
	var inside := 0
	for k in range(0, trees.size(), 25):
		if walls.any(func(w): return Geometry2D.is_point_in_polygon(trees[k], w)):
			inside += 1
	check(inside == 0, "none of them in a building")
	var again := Scenario.new(StoryGround.load_tiles()).district
	check(again.green.trees == trees,"the same trees every time, for everyone")
	var kinds := {}
	for pt in d.street.points:
		kinds[pt.kind] = true
	check(kinds.has("lamp") and kinds.has("bench") and kinds.has("bus_stop") and kinds.has("recycling"), "and its street furniture from the map: %s" % [kinds.keys()])


func test_the_main_is_solid_and_where_it_should_be() -> void:
	var d := Fixtures.district()
	var pieces: Array = d.get("water", {}).get("pieces", [])
	check(not pieces.is_empty(), "the Main is in it (%d pieces)" % pieces.size())
	var sc := Fixtures.full_story()
	var near := INF
	for piece in pieces:
		for q in piece:
			near = minf(near, (q as Vector2).distance_to(sc.ecb.door))
	check(near < 300.0, "beside the European Central Bank, which stands on its bank (%.0f m from the door): the land is in the buildings' metres" % near)
	var w := sc.build()
	var biggest: PackedVector2Array = pieces[0]
	for piece in pieces:
		if piece.size() > biggest.size():
			biggest = piece
	var wet := Vector2.ZERO
	var tries := 0
	var box := Rect2(biggest[0], Vector2.ZERO)
	for q in biggest:
		box = box.expand(q)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	while tries < 500:
		tries += 1
		wet = Vector2(rng.randf_range(box.position.x, box.end.x), rng.randf_range(box.position.y, box.end.y))
		if OsmWater.wet(d.water, wet):
			break
	check(OsmWater.wet(d.water, wet) and w.nav.unreachable(Scenario.zone_at(wet), wet),"nobody can walk into it (Navigation)")
	var things: Array = w.machines + w.bins + w.hospitals + w.bottle_depots + w.fires
	var own := {}  # (each tile's water as it has it: past its edge a neighbour's does not know this tile's streets)
	for place in sc.places:
		own[place.key] = place.district.water
	var dry := func(o) -> bool: return not OsmWater.wet(own[Scenario.zone_at(o.pos)], o.pos)
	check(things.all(dry) and w.drones.filter(func(x): return own.has(Scenario.zone_at(x.pos))).all(dry), "nothing and nobody of the story stands in it")
	check(Array(sc.ecb_gate.route).all(func(q): return not OsmWater.wet(d.water, q)), "nor does the shuttle drive through it")
	check(not w.parks.is_empty() and not w.in_park(sc.start), "the parks are the town's (cold for the hero), and the hero doesn't start in one")


func test_the_stations_entrance_is_on_the_front_of_its_outline() -> void:
	var sc := Fixtures.scenario()
	var found: Array = sc.district.buildings.filter(func(b): return int(b.id) == StationHall.BUILDING)
	check(found.size() == 1, "the station is on the map")
	var pieces := StationFrontView.front_pieces(found[0])
	var at := StoryPlaces.STATION_ENTRANCE
	var out := StoryPlaces.STATION_FACES.normalized()
	var covered := func(p: Vector2) -> bool: return pieces.any(func(q): return Geometry2D.is_point_in_polygon(p, q))
	var along := out.orthogonal()
	check([-10.0, 0.0, 10.0].all(func(a): return covered.call(at + along * a - out * 1.0) and not covered.call(at + along * a + out * 1.0)),
		"building behind the entrance's front, open square before it")
	check(at.distance_to(sc.market_site().point) < 90.0,"a walk from the market (%.0f m)" % at.distance_to(sc.market_site().point))


func test_the_stations_hall_is_walked_into_by_its_doors() -> void:
	var sc := Fixtures.scenario()
	var w := sc.build()
	var station: Dictionary = sc.district.buildings.filter(func(b): return int(b.id) == StationHall.BUILDING)[0]
	var room := StationHall.room()
	check(not station.parts.any(func(part): return not Geometry2D.intersect_polygons(MapSites.pts(part.poly), room).is_empty()), "no drawn part of the station stands in the hall")
	var d := w.add_person(StationHall.point(0.0, 12.0))
	d.zone = sc.market_city.zone
	var walk := func(to: Vector2) -> float:
		d.route = PackedVector2Array()
		var steps := 0
		while d.pos.distance_to(to) > 0.3 and steps < 1500:
			w.walking.step(d, to, 0.1)
			steps += 1
		return d.pos.distance_to(to)
	var far := StationHall.point(8.0, -StationHall.DEPTH + 2.0)
	check(walk.call(far) < 0.3, "from the square to the far corner")
	check(walk.call(StationHall.point(0.0, 12.0)) < 0.3, "and back out")
	check(w.nav.blocked(d.zone, StationHall.point(4.0, 0.0)) and not w.nav.blocked(d.zone, StationHall.point(0.0, 0.0)), "by a door, not through the wall between them")
	check(w.nav.blocked(d.zone, StationHall.point(-16.0, -10.0)), "the rest of the station is as solid as before")
	check(w.heating.is_warm(StationHall.point(0.0, -12.0)) and not w.heating.is_warm(StationHall.point(0.0, 6.0)), "and it is warm inside")
	var concourse := StationHall.concourse()
	check(not station.parts.any(func(part): return not Geometry2D.intersect_polygons(MapSites.pts(part.poly), concourse).is_empty()), "no drawn part of the station stands in the concourse")
	var gates := StationHall.point(12.0, StationHall.CONC_TO + 2.0)
	check(walk.call(gates) < 0.3, "the way goes on through the hall's far doorways, round the information desk, to the gates")
	check(walk.call(StationHall.point(-8.0, -44.0)) < 0.3 and walk.call(StationHall.point(0.0, 12.0)) < 0.3, "between the shops and the kiosks, and back out to the square")
	# (the walkers' grid reaches only 60 m past the stands it holds: the concourse is read off the footprint itself)
	var solids := StationHall.solid(MapSites.pts(station.poly))
	var in_way := func(at: Vector2) -> bool:
		return solids.any(func(p): return Geometry2D.is_point_in_polygon(StationHall.point(at.x, at.y), p))
	check(in_way.call(StationHall.DESK), "the desk is in the way")
	check(in_way.call(StationHall.ISLANDS[0]) and in_way.call(StationHall.COLUMNS[0]), "and a kiosk, and a column")
	check(in_way.call(Vector2(-19.0, -45.0)) and in_way.call(Vector2(StationHall.CONC_HALF - 1.0, StationHall.CONC_BAYS[2])), "and the shops' counters")
	check(not in_way.call(Vector2(0.0, -47.0)) and not in_way.call(Vector2(0.0, -28.0)) and in_way.call(Vector2(4.0, -28.0)), "the way between them is open, and through the middle doorway")
	check(w.heating.is_warm(StationHall.point(0.0, -45.0)), "and the concourse is warm too")


func test_the_story_town_has_its_fire_and_a_warm_bank() -> void:
	var sc := Fixtures.scenario()
	var town := sc.build()
	var lift: Vector2 = sc.lift.centre
	check(town.heating.is_warm(lift) and town.heating.is_warm((sc.ecb.door as Vector2) - (sc.ecb.out as Vector2) * 3.0), "the bank is warm inside: upstairs by the lift, and in the hall")
	var home := town.fires.filter(func(f): return f.zone == StoryGround.HOME_TILE)
	check(home.size() == 1 and home[0].pos.distance_to(sc.market_city.pos) < 20.0,"and the first market has its atom's barrel fire, by the tent city (the only fire of the station's zone)")
