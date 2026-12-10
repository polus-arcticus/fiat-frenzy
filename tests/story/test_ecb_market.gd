## Sim tests: the story's towns away from the station, on the real map: one by the European Central Bank's gate, where the hero
## gets off the tram, and one among the farms at Im Bärengarten. Each is found with only its tent city, in a zone of its own
## (so one town's people do not trek to another), asleep until the hero gets there; its places stand clear of the buildings;
## and the way out to the farms has fires along it.
extends TestCase


func _scenario() -> Scenario:
	return Fixtures.scenario()


## The scenario with its bank town grown through the default workers (as the hero would, a tent at a time).
func _grown_bank() -> Array:
	var sc := _scenario()
	var w := sc.build()
	Atom.grow(w, sc.ecb_market)
	return [sc, w]


## The bank town's people, but its attendant (who has no needs).
func _people(w: World, sc: Scenario) -> Array:
	return w.lodging.housed(sc.ecb_market).filter(func(d): return not d.needless)


func _clearance(sc: Scenario, p: Vector2) -> float:
	var best := INF
	for bd in sc.district.buildings:
		var poly := MapSites.pts(bd.poly)
		if Geometry2D.is_point_in_polygon(p, poly):
			return 0.0
		for i in poly.size():
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return best


func test_the_towns_are_found_with_only_their_keepers() -> void:
	var sc := _scenario()
	var w := sc.build()
	for pair in [[Scenario.ECB_ZONE, sc.ecb_market], [Scenario.FARM_ZONE, sc.farm_market], [Scenario.HARBOUR_ZONE, sc.harbour_market]]:
		var zone: String = pair[0]
		var city: Machine = pair[1]
		check(city != null and w.lodging.housed(city).size() == 1 and w.zones.machines_in(zone) == [city] and city.working, "the %s town: a standing tent city and its keeper, nobody else" % zone)
		check(w.zones.bins_in(zone).filter(func(b): return b.source != "litter").size() == 4 and w.zones.fires_in(zone).size() >= 1, "with its bins, fountain and fire (and the tile's litter besides)")
		check(zone == Scenario.zone_at(city.pos) and w.zones.asleep.has(zone), "a zone of its own (the tile its tents stand on), asleep")
	var zones := [StoryGround.HOME_TILE, Scenario.ECB_ZONE, Scenario.FARM_ZONE, Scenario.HARBOUR_ZONE]
	check(zones.all(func(z): return zones.count(z) == 1), "and no two towns share a tile (%s)" % [zones])
	check(w.lodging.room_for(sc.harbour_market) == Scenario.HARBOUR_ROOM - 1 and w.lodging.room_for(sc.farm_market) < Scenario.HARBOUR_ROOM - 1, "the harbour's has room for a works town")


func test_the_bank_town_is_by_the_cart_and_the_tram_stop() -> void:
	var sc := _scenario()
	var w := sc.build()
	var near := w.zones.around(Scenario.ECB_ZONE) + ([Scenario.ECB_ZONE] as Array[String])
	check([sc.ecb_stop.at, sc.ecb.door, sc.ecb_gate.guard, sc.ecb_gate.pad, sc.ecb_gate.entrance].all(func(p): return Scenario.zone_at(p) in near), "the stop, the gate, the shuttle's pad and the door are on its tile or the ones round it, which run with it")
	var east := w.transit.vehicle(Scenario.TRAM_QUEST).line
	var breaks: Vector2 = east.stops[east.stop_called(Scenario.TRAM_BREAKS_AT)].at
	check([sc.start, breaks, sc.sage_house.door].all(func(p): return Scenario.zone_at(p) != Scenario.ECB_ZONE), "its tile is not the first market's, nor where the tram breaks down, nor Mr. Nobody's house")
	var to_pad := sc.ecb_market.pos.distance_to(sc.ecb_gate.pad)
	check(to_pad < 40.0 and sc.ecb_market.pos.distance_to(sc.ecb_stop.at) < 80.0, "the tent city is %.0f m from the cart's pad and %.0f m from the tram's stop" % [to_pad, sc.ecb_market.pos.distance_to(sc.ecb_stop.at)])
	w.lodging.add_tent(sc.ecb_market, "scrap_camp")
	var keeper := w.lodging.arrive(sc.ecb_market)
	var camp := w.machine_of(keeper)
	check(camp.pos == StoryPlaces.BANK_CAMP and camp.pos.distance_to(sc.ecb_gate.pad) < 12.0, "and a camp keeper chosen for it sets up beside the cart (%.0f m)" % camp.pos.distance_to(sc.ecb_gate.pad))


func test_the_towns_stand_clear_of_the_buildings_and_the_water() -> void:
	var sc := _scenario()
	var w := sc.build()
	var way := PackedVector2Array([sc.ecb_gate.pad]) + (sc.ecb_gate.route as PackedVector2Array)
	for city in [sc.ecb_market, sc.farm_market, sc.harbour_market]:
		Atom.grow(w, city)
		var things: Array = w.zones.machines_in(city.zone) + w.zones.bins_in(city.zone).filter(func(b): return b.source != "litter") + w.zones.hospitals_in(city.zone) \
			+ w.zones.fires_in(city.zone).filter(func(f): return not f in sc.route_fires) \
			+ w.bottle_depots.filter(func(o): return o.zone == city.zone)
		for i in Atom.size() * 2:
			things.append({"pos": city.residence.bed_pos(city, i)})
		var least := INF
		var wet := 0
		for o in things:
			least = minf(least, _clearance(sc, o.pos))
			wet += 1 if OsmWater.wet(sc.district.water, o.pos) else 0
		check(least > 1.0 and wet == 0, "the %s town, grown and its tent row out to a hostel's: clear of every building (%.1f m at least) and dry" % [city.zone, least])
	var near := INF
	for m in w.zones.machines_in(Scenario.ECB_ZONE) + w.zones.bins_in(Scenario.ECB_ZONE):
		for k in way.size() - 1:
			near = minf(near, m.pos.distance_to(Geometry2D.get_closest_point_to_segment(m.pos, way[k], way[k + 1])))
	check(near > 3.0, "and nothing of the bank town's is in the shuttle's way (%.1f m)" % near)


func test_the_farm_town_has_farm_land_in_reach() -> void:
	var sc := _scenario()
	var w := sc.build()
	var city := sc.farm_market
	var near: Array = w.farms.filter(func(f): return city.pos.distance_to(f.post) <= Lodging.FARM_REACH)
	var crops := {}
	for f in near:
		crops[f.crop] = true
	check(near.size() >= 4 and crops.has("grain") and crops.has("fruit"), "%d farms within a walk, grain and fruit among them" % near.size())
	check(w.lodging.why_not(city, "fruit_gardener") == "", "a gardener can be chosen for its allotments and glasshouses")
	w.lodging.add_tent(city, "fruit_gardener")
	var gardener := w.lodging.arrive(city)
	var m := w.machine_of(gardener)
	check(gardener != null and m.def().by_area and m.zone == Scenario.FARM_ZONE and gardener.zone == Scenario.FARM_ZONE,"and comes: %s, a %s" % [gardener.label, m.display_name().to_lower()])
	check(w.lodging.why_not(sc.market_city, "grain_gardener") != "" and w.lodging.why_not(sc.harbour_market, "grain_gardener") != "", "while the station and the harbour have no ground in reach")
	check(w.in_park(sc.ecb_market.pos) and w.lodging.why_not(sc.ecb_market, "grain_gardener") == "", "the bank's tents are in a park, and that is ground enough")


func test_the_way_to_the_farms_has_fires_along_it() -> void:
	_check_the_way("farm town", "farm_way", 600.0, 2000.0)


func test_the_way_to_the_harbour_has_fires_along_it() -> void:
	_check_the_way("harbour town", "harbour_way", 1200.0, 2500.0)


func test_the_walk_from_the_tram_down_to_the_harbour_has_a_fire() -> void:
	_check_the_way("harbour town from the tram", "harbour_stop_way", 300.0, 700.0)


# The way `which` of StoryTransit's gives (by the world's streets, so once it is built).
func _check_the_way(to: String, which: String, shortest: float, longest: float) -> void:
	var sc := _scenario()
	var w := sc.build()
	var way: PackedVector2Array = sc.routes.call(which)
	var fires: Array = w.fires.map(func(f): return f.pos)
	var since := 0.0
	var worst := 0.0
	var length := 0.0
	var dry := true
	for k in way.size() - 1:
		var step := way[k].distance_to(way[k + 1])
		length += step
		for i in int(step):
			var p := way[k].move_toward(way[k + 1], i + 0.5)
			since += 1.0
			dry = dry and not OsmWater.wet(sc.district.water, p)
			if fires.any(func(f): return f.distance_to(p) < 14.0):
				since = 0.0
			worst = maxf(worst, since)
	check(length > shortest and length < longest and dry, "the way from the bank's gate to the %s: %.0f m, dry" % [to, length])
	check(worst <= Scenario.ROUTE_FIRE_GAP + 40.0, "never more than %.0f m from the last fire" % worst)
	var cold := Cold.spans().x / (1.0 - Catalog.item("old_coat").insulation)
	check(Scenario.ROUTE_FIRE_GAP <= cold * Cold.WALK + 20.0, "which is a walk in an old coat by day (%.0f m)" % (cold * Cold.WALK))
	var road: Array = sc.route_fires
	check(not road.is_empty() and road.all(func(f): return _clearance(sc, f.pos) > 0.5 and not OsmWater.wet(sc.district.water, f.pos)), "%d fires of its own along the road, on open ground" % road.size())


func test_the_ambulance_fetches_the_hero_from_a_town_with_no_medic() -> void:
	var sc := _scenario()
	var w := sc.build()
	w.add_player(sc.farm_market.pos + sc.farm_market.front * 3.0, 25.0)
	w.tick(0.1)
	check(w.player.zone == Scenario.FARM_ZONE, "the hero is at the farms, where there is no medic yet")
	w.player.bars.warmth = 0.0
	var t := Fixtures.until(w, func(): return w.player.care == "patient", 400)
	check(t >= 0, "collapsed there, the story's ambulance drives out and takes them in (%d s)" % t)


func test_the_heros_zone_follows_where_they_are() -> void:
	var sc := _scenario()
	var w := sc.build()
	w.add_player(sc.start, 25.0)
	check(w.player.zone == StoryGround.HOME_TILE, "at the start, the station's tile")
	for pair in [[sc.ecb_market.pos, Scenario.ECB_ZONE], [sc.ecb.door, Scenario.zone_at(sc.ecb.door)], [sc.farm_market.pos, Scenario.FARM_ZONE], [sc.start, StoryGround.HOME_TILE]]:
		w.player.pos = pair[0]
		w.tick(0.1)
		check(w.player.zone == pair[1], "in the zone of the tile stood on there (%s)" % pair[1])


func test_the_first_markets_people_do_not_go_to_the_banks_stands() -> void:
	var s := _grown_bank()
	var sc: Scenario = s[0]
	var w: World = s[1]
	for m in w.zones.machines_in(Scenario.ECB_ZONE):
		m.working = true
		m.output.add(m.item, 5)
	var hungry: Drone = sc.cast.tent  # (the first market's tent keeper)
	hungry.wallet = 20.0
	hungry.bars = Fixtures.bars(0.2, 0.2, 1.0)
	check(w.logistics.supply.best_supply(hungry, "food") == null and w.logistics.supply.best_supply(hungry, "drink") == null, "with only the bank's stands open, someone at the first market finds nothing to walk to")
	var local := w.add_person(sc.ecb_market.pos + sc.ecb_market.front * 3.0, 20.0)
	local.zone = Scenario.ECB_ZONE
	local.bars = Fixtures.bars(0.2, 0.2, 1.0)
	w.zones.invalidate()
	check(w.logistics.supply.best_supply(local, "drink") != null, "while someone at the bank does")


func test_money_put_into_the_banks_stands_starts_the_economy_there() -> void:
	var s := _grown_bank()
	var sc: Scenario = s[0]
	var w: World = s[1]
	w.add_player(sc.ecb_stop.at, 25.0)
	var lemonade: Drone = sc.cast.ecb_lemonade
	var stand := w.machine_of(lemonade)
	for i in 20:
		w.tick(1.0)
	check(not stand.working, "left alone, the stand stays wrecked")
	var stake := w.gun.invest(lemonade)  # (a new stand is worth $50, and a stranger may have $24 of it: the rest is a gift)
	check(is_equal_approx(stake, 0.48), "the hero can buy into it (a %.0f%% stake)" % (stake * 100.0))
	w.gun.gift(lemonade, 60.0)
	var waited := 0
	while not stand.working and waited < 900:
		w.tick(1.0)
		waited += 1
	check(stand.working, "the seller fixes it up with what was put in (%d s)" % waited)
	var visitors := _people(w, sc).filter(func(d): return d != lemonade)  # (the bank town's own people: anyone thirsty)
	for v in visitors:
		v.bars.thirst = 0.1
		v.wallet = 8.0
	for i in 1500:
		w.tick(1.0)
	check(stand.sold_total > 0 or stand.crafted_total > 0, "it makes lemonade (%d made, %d sold)" % [stand.crafted_total, stand.sold_total])
	check(visitors.any(func(v): return v.bars.thirst > 0.3), "and a thirsty visitor has had a drink (%s)" % [visitors.map(func(v): return snappedf(v.bars.thirst, 0.01))])
	# (The first market's owners may have mended their stands meanwhile, on the deposit on their bottles: but nothing of the hero's.)
	var first_market_untouched := w.zones.drones_in(StoryGround.HOME_TILE).filter(func(d): return d.kind == "vendor" and d.label != "" and not d.needless).all(func(d): return w.machine_of(d) == null or w.machine_of(d).equity.stake == 0.0)
	check(first_market_untouched, "and none of what the hero put in at the bank reached the first market: the zones do not mix")


func test_money_the_hero_prints_at_the_bank_is_for_the_banks_people() -> void:
	var s := _grown_bank()
	var sc: Scenario = s[0]
	var w: World = s[1]
	w.add_player(sc.ecb_market.pos + Vector2(2, 2), 25.0)
	w.tick(0.1)
	var visitor: Drone = sc.cast.ecb_runners[0]  # (one of the bank town's people, who picks up loose money)
	var before := visitor.wallet
	var b := w.gun.fire(2.0, "gift")
	check(b.zone == Scenario.ECB_ZONE, "a bill fired at the bank belongs to the bank's zone")
	w.gun.land(b, visitor.pos + Vector2(1.5, 0))
	for i in 60:
		w.tick(1.0)
	check(visitor.wallet > before or not b.loose, "and a visitor there picks it up (wallet $%.2f -> $%.2f)" % [before, visitor.wallet])
	var far: Drone = sc.cast.tent
	check(far.zone == StoryGround.HOME_TILE and far.wallet == 0.0, "while the first market's people did not take it")


## Everything in `zone`'s bins.
func _heaps(w: World, zone: String) -> int:
	var n := 0
	for b in w.zones.bins_in(zone):
		for item in b.output.counts:
			n += int(b.output.counts[item])
	return n


func test_slow_the_towns_nobody_has_visited_still_run_their_economy() -> void:
	var sc := _scenario()
	var w := sc.build()
	w.add_player(sc.start)
	var cities := [sc.ecb_market, sc.farm_market, sc.harbour_market]
	for city in cities:
		Atom.grow(w, city)
		Fixtures.fund(w, city.zone)
	var heaped := cities.map(func(c): return _heaps(w, c.zone))
	for i in int(Clock.DAY_SECONDS) * 3:
		w.tick(1.0)
	for k in cities.size():
		var zone: String = cities[k].zone
		var now := _heaps(w, zone)
		var down := w.zones.drones_in(zone).filter(func(d): return d.care != "").size()
		check(w.zones.asleep.has(zone) and now != heaped[k] and Fixtures.sold(w, zone) > 20 and down == 0, "%s: asleep to the hero, its people tire and buy (%d sold), its bins go on, nobody goes down (%d)" % [zone, Fixtures.sold(w, zone), down])


func test_the_banks_people_tire_while_the_hero_is_away() -> void:
	var s := _grown_bank()
	var sc: Scenario = s[0]
	var w: World = s[1]
	w.add_player(sc.start)
	var visitors := _people(w, sc)
	var before := visitors.map(func(d): return d.bars.duplicate())
	for i in 600:
		w.tick(1.0)
	check(range(visitors.size()).all(func(i): return visitors[i].bars.hunger <= before[i].hunger and visitors[i].bars.thirst <= before[i].thirst) and range(visitors.size()).any(func(i): return visitors[i].bars.thirst < before[i].thirst) and not w.is_active(Scenario.ECB_ZONE), "before the hero comes, the bank's people hunger and thirst as anyone's in summary")
	w.player.pos = sc.ecb_market.pos
	w.tick(1.0)
	check(w.is_active(Scenario.ECB_ZONE), "and the zone runs from the moment the hero is in it")
	w.player.pos = sc.start
	w.tick(1.0)
	check(not w.zones.asleep.has(Scenario.ECB_ZONE) and not w.is_active(Scenario.ECB_ZONE), "and stays awake when they leave: in summary from far off, as any tile")
