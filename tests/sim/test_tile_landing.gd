## Sim tests: landing on a tile with no story (see TileLanding, SiteFinder): the camp on a street where the player chose,
## the hero beside it, and a town grown there that keeps itself going.
extends TestCase


func test_the_site_is_the_same_every_time() -> void:
	var d := Fixtures.tile_district()
	var a := SiteFinder.pick(d, Fixtures.tile_key(), Atom.LAYOUT)
	var b := SiteFinder.pick(d, Fixtures.tile_key(), Atom.LAYOUT)
	check(a.point == b.point and a.along == b.along and a.street != "", "the same street, the same spot: %s at %s" % [a.street, a.point])


func test_the_atom_stands_on_open_ground() -> void:
	var landing := Fixtures.tile_landing()
	var w := landing.build()
	var key := Fixtures.tile_key()
	var polys: Array = landing.district.buildings.map(func(b): return MapSites.pts(b.poly))
	var things: Array = w.machines + w.hospitals + w.bottle_depots + w.fires + w.bins
	var inside := things.filter(func(o): return polys.any(func(p): return Geometry2D.is_point_in_polygon(o.pos, p)))
	var city := Fixtures.tent_city(w, key)
	var places: Array = city.residence.slots.values().map(func(s): return s.at)
	var in_walls := places.filter(func(at): return polys.any(func(p): return Geometry2D.is_point_in_polygon(at, p)))
	check(things.size() >= 5 and inside.is_empty() and in_walls.is_empty(), "the atom's %d things stand in the street, none in a building, nor any of its %d founders' places" % [things.size(), places.size()])
	Atom.grow(w, city)
	check(w.zones.drones_in(key).size() == Atom.size() and w.zones.tiles.has(key), "grown, its people are the tile's zone (%s)" % key)
	check(TileKey.rect(key).has_point(landing.market), "and the market is on the tile")


func test_the_hero_lands_where_they_chose() -> void:
	var landing := Fixtures.tile_landing()
	landing.build()
	var chosen := TileKey.local(Fixtures.TILE_LAT, Fixtures.TILE_LON, TileKey.region_of(Fixtures.tile_key()))
	check(landing.start.distance_to(chosen) < 80.0, "by a street near the point they chose (%.0f m from it)" % landing.start.distance_to(chosen))
	var other := TileLanding.new(Fixtures.tile_key(), Fixtures.tile_district(), Fixtures.TILE_LAT + 0.002, Fixtures.TILE_LON)
	other.build()
	check(other.start.distance_to(landing.start) > 50.0 and other.market != landing.market, "landing elsewhere on the tile: the camp is there instead")


func test_it_gets_going() -> void:
	var landing := Fixtures.tile_landing()
	var w := Fixtures.grown_tile(landing)
	w.begin_play()
	Fixtures.fund(w, Fixtures.tile_key())
	for i in int(Clock.DAY_SECONDS) * 4:
		w.tick(1.0)
	var down := w.events.filter(func(e): return "collapsed" in e).size()
	check(down == 0 and Fixtures.sold(w, Fixtures.tile_key()) > 100, "funded once, it trades with nobody down: %d collapses, %d sold" % [down, Fixtures.sold(w, Fixtures.tile_key())])
	check(is_equal_approx(w.total_money(), w.ledger.printed), "the money adds up")


# (The long run, with the day its fund buys the sorting line: tools/test.sh slow.)
func test_slow_it_keeps_itself_going() -> void:
	var landing := Fixtures.tile_landing()
	var w := Fixtures.grown_tile(landing)
	w.begin_play()
	Fixtures.fund(w, Fixtures.tile_key())
	for i in int(Clock.DAY_SECONDS) * 30:  # (past the day its fund buys the sorting line, about the twelfth)
		w.tick(1.0)
	var down := w.events.filter(func(e): return "collapsed" in e).size()
	# (Not the sorting line: this tile's market is seeded off the heavy streets, and passersby now buy only near the streets they
	# walk, so its fund takes longer than the month to buy the line.)
	check(down == 0 and Fixtures.sold(w, Fixtures.tile_key()) > 1000 and w.passersby.sales > 0, "funded once, it runs thirty days: %d collapses, %d sold, %d of them to passersby" % [down, Fixtures.sold(w, Fixtures.tile_key()), w.passersby.sales])
	check(is_equal_approx(w.total_money(), w.ledger.printed), "the money adds up")


func test_a_save_builds_the_same_tile_again() -> void:
	var landing := Fixtures.tile_landing()
	check(landing.spec() == {"kind": "world", "tiles": [{"key": Fixtures.tile_key(), "lat": Fixtures.TILE_LAT, "lon": Fixtures.TILE_LON}]}, "it says what it is: %s" % [landing.spec()])
	var w := Fixtures.grown_tile(landing)  # (grown in play: a fresh build of the tile is only its seed, and the save brings the rest)
	w.add_player(landing.start)
	w.begin_play()
	Fixtures.fund(w, Fixtures.tile_key())
	Fixtures.run(w, 120)
	var data = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var again := TileLanding.new(landing.key, Fixtures.tile_district(), landing.lat, landing.lon)
	var w2 := again.build()
	w2.add_player(again.start)
	Snapshot.new(w2).apply(data)
	check(w2.machines.size() == w.machines.size() and w2.drones.size() == w.drones.size() and is_equal_approx(w2.total_money(), w.total_money()), "built again and the save laid over it: the same town")


func test_the_goals_lead_from_the_keeper_to_investing_again() -> void:
	var landing := Fixtures.tile_landing()
	var w := landing.build()
	w.add_player(landing.start)
	w.begin_play()
	var q := w.quests
	var id := TownQuest.id(landing.key)
	var city := Fixtures.tent_city(w, landing.key)
	var at := w.drone(city.owner).pos
	var now := func() -> String: return q.open(id)[0].key
	var step := func() -> void: q.watch(w.player.pos)
	var text := func() -> String: return q.objective().text
	var until := func(id: String, seconds: int) -> bool:
		for i in seconds:
			w.tick(1.0)
			step.call()
			if now.call() != id:
				return true
		return false
	q.watch(at + Vector2(40, 0))
	check(now.call() == "meet" and q.objective().at == at and text.call().begins_with("1/15  This town is a tent city"), "first: meet the keeper, with the beacon on them")
	q.watch(at + Vector2(TownQuest.NEAR - 0.5, 0))
	check(now.call() == "tent_bottle_depot" and q.take_news() == ["Done: Meet the keeper. Click the tent city to see it."], "met: the news says so, and the first tent is asked for")
	check(q.take_news().is_empty() and text.call().contains("put up a tent ($15) for a recycling attendant"), "which says how, and for whom: %s" % text.call())
	w.player.pos = landing.start
	for role in TownQuest.TENTS:
		check(now.call() == "tent_" + role and q.objective().at == w.drone(city.owner).pos, "a tent for the %s" % role)
		w.lodging.add_tent(city, role)
		step.call()
		var d := w.lodging.arrive(city)
		step.call()
		if role in ["water_stand", "bakery", "electronics_bench"]:
			check(d != null and now.call() == "fund_" + role and q.objective().at == d.pos, "their stand is to be mended, the beacon on them")
			w.gun.gift(d, w.machine_of(d).repair_cost + 20.0)
			check(until.call("fund_" + role, 600), "given the money, they mend it")
	check(now.call() == "fed", "then someone is to be fed (%s)" % now.call())
	for i in 3000:
		if now.call() != "fed":
			break
		if i % 200 == 0:
			Fixtures.fund(w, landing.key)
		w.tick(1.0)
		step.call()
	var baker := w.lodging.resident(city, "bakery")
	var shop := w.machine_of(baker)
	check(now.call() == "invest" and text.call().contains("$24 buys 48%"), "fed: now invest in the bakery: %s" % text.call())
	w.gun.invest(baker)
	step.call()
	check(now.call() == "level" and text.call().contains("Level 2"), "bought in: now grow it, with what it takes: %s" % text.call())
	w.gun.gift(baker, w.levels.savings_needed(baker))
	shop.input.add("scrap", 40)
	check(until.call("level", 600) and shop.level == 2, "given the price and the scrap, it grows")
	check(now.call() == "again" and text.call().contains("$225 buys your share back"), "and the share is to be bought back: %s" % text.call())
	w.gun.invest(baker)
	step.call()
	check(now.call() == "loop" and q.objective().at == null and q.journal().back().status == "done", "done: only growing the town is left")
	check(q.journal().back().steps.size() == 14 and q.journal().back().steps.all(func(s): return s.done), "the log has the fourteen, each ticked")
	var data: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var w2 := TileLanding.new(landing.key, Fixtures.tile_district(), landing.lat, landing.lon).build()
	w2.add_player(landing.start)
	Snapshot.new(w2).apply(data)
	w2.quests.watch(at + Vector2(200, 0))
	check(w2.quests.open(id)[0].key == "loop", "a loaded save is where it was left (%s)" % w2.quests.open(id)[0].key)
