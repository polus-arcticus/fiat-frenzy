## Sim tests: the tiles of a world joined up (TileLanding): which run in full, runners over the border, one set of transit
## lines made from every tile's map, vehicles keeping their place as the world grows, and the whole world on the map. The
## second tile is the fixture tile's map moved one tile east.
extends TestCase


func _keys(n := 2) -> Array:
	var a := Fixtures.tile_key()
	var at := TileKey.parse(a)
	return range(n).map(func(i): return TileKey.key(at.x + i, at.y))


# The fixture tile's map, `by` metres over.
func _moved(thing: Variant, by: Vector2, key := "") -> Variant:
	if thing is Vector2:
		return thing + by
	if thing is PackedVector2Array:
		return Transform2D(0.0, by) * (thing as PackedVector2Array)
	if thing is Dictionary:
		var out := {}
		for k in thing:
			out[k] = _moved(thing[k], by, str(k))
		return out
	if thing is Array:
		if key in ["poly", "pts", "bounds"] and not thing.is_empty() and (thing[0] is float or thing[0] is int):
			var flat: Array = thing.duplicate()
			for i in range(0, flat.size() - 1, 2):
				flat[i] += by.x
				flat[i + 1] += by.y
			return flat
		return thing.map(func(v): return _moved(v, by, key))
	return thing


func _map(i: int) -> Dictionary:
	var map: Dictionary = _moved(Fixtures.tile_district(), Vector2(TileKey.rect(Fixtures.tile_key()).size.x * i, 0.0))
	map.buildings = map.buildings.map(func(b): return b.merged({"id": int(b.id) + i * 100000000000}, true))  # (each its own)
	return map


# A raw route answer cut to tile `i` of a straight tram line through the middle of `n` tiles, with a stop in each.
func _route(i: int, n: int, ref := "7") -> Dictionary:
	var keys := _keys(n)
	var region := TileKey.region_of(keys[0])
	var members: Array = []
	var nodes: Array = []
	for t in n:
		var square := TileKey.rect(keys[t])
		var geometry: Array = []
		for k in 5:
			var p := Vector2(square.position.x + square.size.x * (k + 0.5) / 5.0, square.get_center().y)
			var ll := TileKey.lat_lon(p, region)
			geometry.append({"lat": ll[0], "lon": ll[1]} if t == i else null)  # (cut to the tile's box: the rest empty)
		members.append({"type": "way", "ref": 100 + t, "role": "", "geometry": geometry} if t == i else {"type": "way", "ref": 100 + t, "role": ""})
		var stop := TileKey.lat_lon(square.get_center(), region)
		var node := {"type": "node", "ref": 200 + t, "role": "stop"}
		if t == i:
			node["lat"] = stop[0]
			node["lon"] = stop[1]
			nodes.append({"type": "node", "id": 200 + t, "tags": {"name": "Stop %d" % t}})
		members.append(node)
	var relation := {"type": "relation", "id": 9, "tags": {"type": "route", "route": "tram", "ref": ref, "colour": "#ff0000"}, "members": members}
	return {"elements": [relation] + nodes}


# A landing on the first of `n` tiles, with the rest beside it, each with its part of the tram line.
func _world(n: int, pending_from := 99) -> TileLanding:
	var keys := _keys(n)
	var first := _map(0)
	first["transit"] = _route(0, n)
	var landing := TileLanding.new(keys[0], first, Fixtures.TILE_LAT, Fixtures.TILE_LON)
	for i in range(1, n):
		var map := _map(i)
		map["transit"] = _route(i, n)
		var at: Array = TileKey.middle(keys[i])
		landing.add(keys[i], map, at[0], at[1], null, i >= pending_from)
	return landing


func test_the_hero_s_tile_and_those_round_it_run_in_full() -> void:
	var landing := _world(4)
	var keys := _keys(4)
	var w := landing.build()
	w.add_player(landing.places[0].spawn)
	w.begin_play()
	w.tick(0.1)
	check(w.is_active(keys[0]) and w.is_active(keys[1]) and not w.is_active(keys[2]) and not w.is_active(keys[3]), "on the first: it and the next run in full, the far two in summary")
	w.player.pos = TileKey.rect(keys[2]).get_center()
	w.tick(0.1)
	check(w.player.zone == keys[2] and w.is_active(keys[1]) and w.is_active(keys[3]) and not w.is_active(keys[0]), "walk on, and it follows")
	var one := _world(1)
	var alone := one.build()
	alone.add_player(one.start)
	alone.begin_play()
	alone.tick(0.1)
	check(alone.zones.active.is_empty(), "a world of one tile runs as before")


func test_a_tile_far_off_still_lives() -> void:
	var landing := _world(4)
	var keys := _keys(4)
	var w := landing.build()
	Atom.grow(w, Fixtures.tent_city(w, keys[3]))
	w.add_player(landing.places[0].spawn)
	w.player.needless = true
	w.begin_play()
	Fixtures.fund(w, keys[3])
	var rate: float = w.zones.bins_in(keys[3])[0].rate
	var before: Array = w.zones.drones_in(keys[3]).map(func(d): return d.bars.hunger)
	for i in 120:
		w.tick(1.0)
	check(not w.is_active(keys[3]) and rate > 0.0, "the far tile is a marker: nobody walks there")
	check(w.zones.drones_in(keys[3]).map(func(d): return d.bars.hunger) != before, "but its people live on (their needs run)")
	check(is_equal_approx(w.total_money(), w.ledger.printed), "and the money adds up")


func test_a_runner_fetches_from_over_the_border() -> void:
	var landing := _world(2)
	var keys := _keys(2)
	var w := landing.build()
	var seam := TileKey.rect(keys[0]).end.x
	var y := TileKey.rect(keys[0]).get_center().y
	for b in w.bins.duplicate():
		w.bins.erase(b)
	w.zones.invalidate()
	w.build_zone = keys[0]
	var keeper := w.add_vendor("tent", Vector2(seam - 30.0, y), 40.0, true, true)
	var city := w.machine_of(keeper)
	var runner := w.add_runner(city.pos + Vector2(2, 2), 20.0)
	runner.bed = city.uid
	var over := w.add_bin("organics", Vector2(seam + 40.0, y), 40)
	over.zone = keys[1]
	over.source = "litter"
	var far := w.add_bin("organics", Vector2(seam + 300.0, y), 40)
	far.zone = keys[1]
	far.source = "litter"
	w.zones.invalidate()
	var camp := w.add_vendor("bakery", city.pos + Vector2(6, 0), 40.0)
	w.machine_of(camp).input.take("leftovers", 100)
	var offered: Array = FreightBoard.read(w, runner, keys[0], keys[0]).offers.map(func(o): return o[0])
	check(over in offered and not far in offered, "a bin 70 m from home over the line is theirs; one 330 m off is not")
	runner.bars = Fixtures.bars(1.0, 1.0, 1.0)
	var job := w.logistics.hauling.haul_job(runner)
	check(not job.is_empty() and job.target == over, "and they set off for it")
	var had := w.machine_of(camp).input.count("leftovers")
	for i in 2400:
		runner.bars = Fixtures.bars(1.0, 1.0, 1.0)
		w.logistics.act(runner, 0.1)
		if w.machine_of(camp).input.count("leftovers") > had:
			break
	check(w.machine_of(camp).input.count("leftovers") > had and runner.zone == keys[0], "the load comes home, and so does the runner")


func test_walkers_know_the_walls_over_the_border() -> void:
	var landing := _world(2)
	var keys := _keys(2)
	var w := landing.build()
	var seam := TileKey.rect(keys[1]).position.x
	var near: Array = landing.places[1].district.buildings.filter(func(b): return b.poly[0] < seam + 40.0 and b.poly[0] > seam)
	w.build_zone = keys[0]
	w.add_vendor("tent", Vector2(seam - 10.0, near[0].poly[1] if not near.is_empty() else TileKey.rect(keys[0]).get_center().y), 0.0, true, true)
	var inside := 0
	for b in near.slice(0, 5):
		var poly := MapSites.pts(b.poly)
		var middle := Vector2.ZERO
		for p in poly:
			middle += p / poly.size()
		if Geometry2D.is_point_in_polygon(middle, poly) and w.nav.blocked(keys[0], middle):
			inside += 1
	check(not near.is_empty() and inside > 0, "a building just over the line is solid to the first tile's walkers (%d of %d tried)" % [inside, mini(5, near.size())])


func test_one_line_is_made_from_every_tile_s_part_of_it() -> void:
	var one := TileLines.of(_world(1).places, RoadGraph.new())
	var three := _world(3)
	var lines := TileLines.of(three.places, RoadGraph.new())
	var tram: Dictionary = lines[0]
	var width := TileKey.rect(_keys()[0]).size.x
	check(lines.size() == 1 and tram.name == "Tram 7" and tram.kind == "tram" and tram.line.number == "7", "the map's tram, by its number")
	check(tram.line.length > width * 2.5 and tram.line.stops.size() == 3, "three tiles: %.0f m of it, %d stops" % [tram.line.length, tram.line.stops.size()])
	check(tram.line.stops.map(func(s): return s.name) == ["Stop 0", "Stop 1", "Stop 2"] or tram.line.stops.map(func(s): return s.name) == ["Stop 2", "Stop 1", "Stop 0"], "its stops by name, in order")
	check(tram.line.colour == Color.from_string("#ff0000", Color.BLACK), "in its own colour")
	check(one.size() == 1 and one[0].line.length < tram.line.length, "on one tile, a shorter one")
	var w := three.build()
	check(w.vehicles.size() == 1 and w.vehicles[0].name == "Tram 7" and w.vehicles[0].uid == "line/Tram 7", "with a car on it")


func test_the_car_keeps_its_place_as_the_world_grows() -> void:
	var small := _world(2)
	var w := small.build()
	w.add_player(small.start)
	w.begin_play()
	var tram := w.transit.vehicle("Tram 7")
	tram.run_on(tram.line, tram.line.stops.size() - 1)
	var at := tram.pos
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var grown := _world(3, 2)
	var w2 := grown.build()
	w2.add_player(grown.start)
	Snapshot.new(w2).apply(saved)
	grown.settle(w2)
	var car := w2.transit.vehicle("Tram 7")
	check(w2.vehicles.filter(func(v): return v.name == "Tram 7").size() == 1, "the one car, not a second")
	check(car.line.stops.size() == 3 and car.pos.distance_to(at) < 1.0 and car.line.stops[car.stop].at.distance_to(at) < 1.0, "on the longer line, at the stop where it stood")
	check(w2.heating.vehicles.has(car), "still a warm one")
	w2.add_player(car.pos)
	check(w2.transit.ride(car), "and it can be ridden on to the new tile")


func test_lines_that_share_stops_start_their_cars_apart_and_are_marked_once() -> void:
	var landing := _world(3)
	for i in 3:  # (a second route, by another number, along the very same way)
		var routes: Dictionary = landing.places[i].district.transit
		var second: Dictionary = _route(i, 3, "8").elements[0]
		second.id = 10
		routes.elements.append(second)
	var w := landing.build()
	check(w.vehicles.size() == 2 and w.vehicles[0].pos.distance_to(w.vehicles[1].pos) > TileLanding.CARS_APART, "two cars, %.0f m apart" % w.vehicles[0].pos.distance_to(w.vehicles[1].pos))
	var marked: Array = landing.landmarks(w).filter(func(m): return m.label == "Stop 1")
	check(marked.size() == 1, "and their stop is on the map once (%d)" % marked.size())


func test_the_map_shows_the_whole_world() -> void:
	var landing := _world(2)
	var whole := landing.map_district()
	var one: Dictionary = landing.district
	check(whole.buildings.size() > one.buildings.size() and whole.roads.size() > one.roads.size() and whole.bounds[2] > one.bounds[2] + 300.0, "both tiles' buildings and streets, out to the far edge")
	check(_world(1).map_district() == _world(1).district, "a world of one: its own")
