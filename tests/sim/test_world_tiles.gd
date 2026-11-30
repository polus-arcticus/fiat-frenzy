## Sim tests: a world of tiles (TileLanding): how each tile starts (a camp by the spawn, bins littered over it, passersby as
## busy as its map), adding a tile to a saved world, runners' reach, and coming round where there is no medic. The second tile
## is the fixture tile's map moved one tile east.
extends TestCase


func _keys() -> Array:
	var a := Fixtures.tile_key()
	var at := TileKey.parse(a)
	return [a, TileKey.key(at.x + 1, at.y)]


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


func _second() -> Dictionary:
	var keys := _keys()
	return _moved(Fixtures.tile_district(), Vector2(TileKey.rect(keys[0]).size.x, 0.0))


func _add_second(landing: TileLanding, pending := false) -> Dictionary:
	var at: Array = TileKey.middle(_keys()[1])
	return landing.add(_keys()[1], _second(), at[0], at[1], null, pending)


func test_a_new_tile_has_a_keeper_and_a_fire_where_the_hero_lands() -> void:
	var landing := Fixtures.tile_landing()
	var w := landing.build()
	var key := Fixtures.tile_key()
	check(w.machines.size() == 1 and w.machines[0].residence != null and w.machines[0].working and w.drones.size() == 1, "a tent keeper in a standing tent city, and nobody else")
	var near: float = landing.start.distance_to(w.machines[0].pos)
	check(near < 15.0 and w.fires.size() == 1 and landing.start.distance_to(w.fires[0].pos) < 15.0, "%.0f m from the hero, and the fire %.0f m" % [near, landing.start.distance_to(w.fires[0].pos)])
	check(w.hospitals.is_empty() and w.bottle_depots.is_empty() and w.zones.tiles.has(key), "no depot, no medic: those are for the player to bring")
	var polys: Array = landing.district.buildings.map(func(b): return MapSites.pts(b.poly))
	check(not polys.any(func(p): return Geometry2D.is_point_in_polygon(landing.start, p)), "and the hero stands in no building")


func test_bins_are_littered_all_over_it() -> void:
	var landing := Fixtures.tile_landing()
	var w := landing.build()
	var square := TileKey.rect(landing.key)
	var polys: Array = landing.district.buildings.map(func(b): return MapSites.pts(b.poly))
	var own: Array = w.bins.filter(func(b): return b.source != "litter")
	var kinds: Array = own.map(func(b): return b.kind)
	kinds.sort()
	check(kinds == ["fountain", "garbage", "organics", "recycling"] and own.all(func(b): return b.pos.distance_to(w.machines[0].pos) < 45.0), "the camp has its own bins and fountain by it: %s" % [kinds])
	var bins: Array = w.bins.filter(func(b): return b.source == "litter")
	check(bins.all(func(b): return square.has_point(b.pos) and not polys.any(func(p): return Geometry2D.is_point_in_polygon(b.pos, p))), "and %d littered, all on the tile, none in a building" % bins.size())
	var blocks := maxi(1, roundi(square.size.x / WasteBin.BLOCK))
	var side := square.size.x / blocks
	var with_point := 0
	var built := 0  # (blocks with anywhere at all to stand: a street, outside the buildings and the water)
	for j in blocks:
		for i in blocks:
			var cell := Rect2(square.position + Vector2(i, j) * side, Vector2(side, side))
			built += 1 if landing.district.roads.any(func(r): return Array(MapSites.pts(r.pts)).any(func(p): return cell.grow(-8.0).has_point(p))) else 0
			var here: Array = bins.filter(func(b): return cell.has_point(b.pos))
			var point := here.any(func(g): return g.kind == "garbage" and here.any(func(r): return r.kind == "recycling" and r.pos.distance_to(g.pos) < 5.0) \
				and here.any(func(o): return o.kind == "organics" and o.pos.distance_to(g.pos) < 5.0))
			with_point += 1 if point else 0
	check(with_point >= built and built > blocks, "garbage, recycling and organics together in every block with a street (%d of %d, %d with streets)" % [with_point, blocks * blocks, built])
	for kind in WasteBin.litter_kinds():
		var of: Array = bins.filter(func(b): return b.kind == kind)
		var halves := {}
		for b in of:
			halves[Vector2i(((b.pos - square.position) / (square.size / 2.0)).floor())] = true
		check(of.size() >= 4 and halves.size() == 4, "%s: %d, in every quarter of the tile" % [kind, of.size()])
	var again := Fixtures.tile_landing().build()
	check(again.bins.map(func(b): return b.pos) == w.bins.map(func(b): return b.pos), "the same places every time")
	var camp: Array = [landing.start] + w.machines.map(func(m): return m.pos) + w.fires.map(func(f): return f.pos)
	check(bins.all(func(b): return camp.all(func(p): return p.distance_to(b.pos) >= MapLitter.CLEAR)), "clear of the camp and the spawn")


func test_more_bins_are_more_supply_but_no_more_money() -> void:
	var w := Fixtures.tile_landing().build()
	var total := func(kind: String) -> float: return w.bins.filter(func(b): return b.kind == kind and b.source == "litter").reduce(func(t, b): return t + b.rate, 0.0)
	var share := func(kind: String) -> float: return float(WasteBin.KINDS[kind].share)
	for kind in ["garbage", "organics", "fountain"]:
		var n: int = w.bins.filter(func(b): return b.kind == kind and b.source == "litter").size()
		var worth := minf(share.call(kind) * n, WasteBin.LITTER_MOST)
		check(is_equal_approx(total.call(kind), float(WasteBin.KINDS[kind].rate) * worth), "%s: %d bins give %.2f towns' worth" % [kind, n, worth])
		check(worth > 1.0, "%s: more than another town's worth besides the camp's" % kind)
		var camp: Array = w.bins.filter(func(b): return b.kind == kind and b.source != "litter")
		check(camp.size() == 1 and is_equal_approx(camp[0].rate, WasteBin.KINDS[kind].rate), "%s: the camp's own gives its full rate" % kind)
	var bottles: Array = w.bins.filter(func(b): return b.kind == "recycling" and b.source != "litter")
	check(bottles.size() == 1 and is_equal_approx(bottles[0].rate, WasteBin.KINDS.recycling.rate), "the bottles: a head's worth each resident at the camp")
	check(is_equal_approx(total.call("recycling"), WasteBin.KINDS.recycling.rate * share.call("recycling")), "and half as much again between all the littered ones, however many")
	var few: Array = [WasteBin.new("garbage"), WasteBin.new("garbage")]
	WasteBin.litter(few)
	check(is_equal_approx(few[0].rate, WasteBin.KINDS.garbage.rate * share.call("garbage")) and few[0].output.caps.scrap >= WasteBin.LITTER_CAP, "two bins: each its own share, with room for a cart's load")


func test_a_scrap_pile_shares_the_camp_s_bin() -> void:
	var w := Fixtures.tile_landing().build()
	w.begin_play()
	var city := Fixtures.tent_city(w, Fixtures.tile_key())
	var scrap := func(littered: bool) -> float: return w.bins.filter(func(b): return b.kind == "garbage" and (b.source == "litter") == littered).reduce(func(t, b): return t + b.rate, 0.0)
	var own: float = scrap.call(false)
	var litter: float = scrap.call(true)
	w.lodging.add_tent(city, "scrap_camp")
	check(w.lodging.arrive(city) != null, "a camp keeper comes")
	check(is_equal_approx(scrap.call(false), own) and is_equal_approx(scrap.call(true), litter), "their pile takes a share of the camp's bin, no more supply for it; the littered ones are as they were")


func test_a_runner_fetches_from_the_bins_within_reach_of_home() -> void:
	var w := Fixtures.tile_landing().build()
	var key := Fixtures.tile_key()
	var city := Fixtures.tent_city(w, key)
	w.build_zone = key
	var runner := w.add_runner(city.pos + Vector2(2, 0), 20.0)
	runner.bed = city.uid
	var camp := w.add_vendor("scrap_camp", city.pos + Vector2(6, 0), 40.0)
	w.machine_of(camp).input.take("scrap", 100)
	for b in w.bins.filter(func(b): return b.kind == "garbage"):
		w.bins.erase(b)
	w.zones.invalidate()
	var near := w.add_bin("garbage", city.pos + Vector2(180, 0), 20)
	var far := w.add_bin("garbage", city.pos + Vector2(320, 0), 20)
	for b in [near, far]:
		b.source = "litter"
	var sources := func() -> Array: return FreightBoard.read(w, runner, key, key).offers.map(func(o): return o[0])
	check(near in sources.call() and not far in sources.call(), "with a cart: the bin 180 m from home, not the one at 320 m")
	runner.runner.rank.level = 2
	check(near in sources.call() and far in sources.call(), "on a bike: both")


## A lone runner takes the load the town can least do without: drink, then warmth, then food, then goods by their tier,
## and whoever is running low before anyone who isn't.
func test_haulers_supply_in_order() -> void:
	var w := World.new()
	w.add_bottle_depot(Vector2(0, -20))
	var shops := {}
	var x := 0.0
	for kind in ["lemonade_stand", "thrift_stall", "bakery", "scrap_camp"]:
		x += 6.0
		var m := w.machine_of(w.add_vendor(kind, Vector2(x, 0), 60.0))
		m.input.counts.clear()
		m.output.take(m.item, m.stock())
		shops[kind] = m
	for kind in ["fountain", "organics", "garbage"]:
		var bin := w.add_bin(kind, Vector2(30, 12 + x), 60)
		x += 3.0
		bin.output.caps[bin.item] = 60
		bin.output.add(bin.item, 60)
		bin.refresh()
	var runner := w.add_runner(Vector2(2, 3), 20.0)
	runner.bars = Fixtures.bars(1.0, 1.0, 1.0)
	var next := func() -> Machine: return w.logistics.hauling.haul_job(runner).dest
	check(Hauling.rank(shops.lemonade_stand, "water") < Hauling.rank(shops.thrift_stall, "scrap") and Hauling.rank(shops.thrift_stall, "scrap") < Hauling.rank(shops.bakery, "leftovers") \
		and Hauling.rank(shops.bakery, "leftovers") < Hauling.rank(shops.scrap_camp, "scrap"), "drink, then warmth, then food, then goods")
	check(next.call() == shops.lemonade_stand, "all short: the drink first")
	var drinks: Machine = shops.lemonade_stand
	drinks.output.add(drinks.item, drinks.capacity())
	check(next.call() == shops.thrift_stall, "its shelf full, the lemonade waits behind whoever is running low")
	var coats: Machine = shops.thrift_stall
	coats.output.add(coats.item, coats.capacity())
	check(next.call() == shops.bakery, "then the bread")
	var camp: Machine = shops.scrap_camp
	var level_one := Hauling.rank(camp, "scrap")
	Fixtures.raise(camp)
	check(Hauling.rank(camp, "scrap") > level_one, "goods of a higher tier come after those of a lower")
	check(Hauling.rank(shops.bakery, "leftovers", true)[0] > Hauling.rank(camp, "scrap")[0], "and compost, which nothing needs, after all of them")


func test_adding_a_tile_leaves_the_world_as_it_was() -> void:
	var landing := Fixtures.tile_landing()
	var w := Fixtures.grown_tile(landing)
	w.add_player(landing.start)
	w.begin_play()
	Fixtures.fund(w, landing.key)
	Fixtures.run(w, 240)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var grown := Fixtures.tile_landing()
	var place := _add_second(grown, true)
	var w2 := grown.build()
	w2.add_player(grown.start)
	check(w2.bins.all(func(b): return b.zone == landing.key), "built for loading, the new tile is ground only")
	Snapshot.new(w2).apply(saved)
	var money := w2.total_money()
	var printed := w2.ledger.printed
	check(grown.settle(w2), "the new tile is settled once the save is in")
	var old: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w2).capture()))
	var plain := func(thing: Dictionary) -> Dictionary:  # (without the caches a thing may or may not have made: _solid)
		var p: Dictionary = (thing.get("p", {}) as Dictionary).duplicate()
		for k in p.keys():
			if str(k).begins_with("_"):
				p.erase(k)
		return {"cls": thing.get("cls"), "p": p}
	var changed: Array = saved.things.keys().filter(func(uid): return plain.call(old.things.get(uid, {})) != plain.call(saved.things[uid]))
	check(changed.is_empty(), "everything that was there is as it was (%d changed: %s)" % [changed.size(), changed.slice(0, 3)])
	check(is_equal_approx(w2.total_money(), money) and is_equal_approx(w2.ledger.printed, printed), "and not a dollar more or less")
	var key: String = _keys()[1]
	var new_ones: Array = old.things.keys().filter(func(uid): return not saved.things.has(uid))
	check(not new_ones.is_empty() and new_ones.all(func(uid): return uid.begins_with(key + "#")), "what is new is the new tile's own, named by it (%d)" % new_ones.size())
	check(w2.zones.tiles.size() == 2 and w2.zones.drones_in(key).size() == 1 and w2.zones.bins_in(key).size() > 10 and w2.zones.fires_in(key).size() == 1, "a keeper, a fire and its bins")
	check(grown.start == place.spawn and TileKey.rect(key).has_point(grown.start) and not grown.settle(w2), "the hero belongs at its spawn; settling again does nothing")
	var spec := grown.spec()
	check(spec.tiles.map(func(t): return t.key) == _keys(), "the world now lists both")
	var third := Fixtures.tile_landing()
	_add_second(third)
	var w3 := third.build()
	w3.add_player(third.start)
	Snapshot.new(w3).apply(old)
	check(w3.drones.size() == w2.drones.size() and w3.bins.size() == w2.bins.size() and is_equal_approx(w3.total_money(), w2.total_money()), "and saved again, it builds as one world")


func test_two_tiles_share_a_street_network() -> void:
	var landing := Fixtures.tile_landing()
	_add_second(landing)
	var w := landing.build()
	check(w.roads.point_count() > 0 and w.farms.size() >= 0 and w.passersby.busy.size() == 2, "both tiles' streets and passersby are in the one world")


func test_a_busy_map_sends_more_passersby() -> void:
	var key := Fixtures.tile_key()
	var square := TileKey.rect(key)
	var empty := {"buildings": [], "roads": [], "street": {"points": [], "lines": []}, "rail": {}}
	var dense := empty.duplicate(true)
	var side := square.size.x
	var a := square.position
	dense.buildings = [{"poly": [a.x, a.y, a.x + side * 0.7, a.y, a.x + side * 0.7, a.y + side * 0.7, a.x, a.y + side * 0.7], "levels": 4}]
	for k in 5:
		dense.street.points.append({"kind": "tram_stop", "at": a + Vector2(40 + k * 60, 40)})
	var quiet := MapBusy.of(empty, key)
	var busy := MapBusy.of(dense, key)
	check(quiet.word == "quiet" and busy.word == "busy" and busy.factor > quiet.factor * 5.0, "a quiet tile %.2f, a busy one %.2f" % [quiet.factor, busy.factor])
	check(busy.gates.filter(func(g): return g.kind == "stop").size() == 5, "people step off at its stops")
	check(Passersby.most(busy.factor) > Passersby.most(1.0) and Passersby.most(quiet.factor) < Passersby.most(1.0), "and more of them are about at once")
	var real := MapBusy.of(Fixtures.tile_district(), key)
	check(real.factor > 1.0 and real.gates.size() >= 2, "the middle of a city is busy (%.2f, %d ways in)" % [real.factor, real.gates.size()])


func test_passersby_come_only_where_the_hero_is() -> void:
	var landing := Fixtures.tile_landing()
	_add_second(landing)
	var w := landing.build()
	w.add_player(landing.places[0].spawn)
	w.player.needless = true
	w.begin_play()
	w.tick(0.1)
	w.clock.time = 12.0 / 24.0 * Clock.DAY_SECONDS
	var zones := {}
	for i in 600:
		w.tick(0.5)
		for d in w.visitors:
			zones[d.zone] = true
	check(zones.size() == 1 and zones.has(landing.key), "walking past on the hero's tile only (%s)" % [zones.keys()])


func test_with_no_medic_the_hero_comes_round_by_a_fire() -> void:
	var landing := Fixtures.tile_landing()
	var w := landing.build()
	w.add_player(landing.start + Vector2(30, 0))
	w.begin_play()
	w.ledger.player_cash += 12.0
	w.ledger.printed += 12.0
	w.player.bars.warmth = 0.0
	w.tick(0.1)
	check(w.player.care == "down", "the hero collapses")
	var t := Fixtures.until(w, func(): return w.player.care == "", 60)
	check(t >= int(Rescue.COME_ROUND_AFTER) - 2 and t <= int(Rescue.COME_ROUND_AFTER) + 2, "and comes round after %d s, nobody to fetch them" % t)
	check(w.player.pos.distance_to(w.fires[0].pos) < 3.0 and w.player.bars.warmth >= Rescue.COME_ROUND_WITH - 0.05, "by the fire, thawed")
	check(w.ledger.player_cash == 0.0 and is_equal_approx(w.total_money(), w.ledger.printed), "their pockets empty, the money still all there")
