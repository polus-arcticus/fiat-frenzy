## Sim tests: long-distance goods, hopping bay to bay (Freight).
extends TestCase


# A bakery in town "a" with leftovers nowhere near, a source of them in town "c" `apart` * 2 metres off, and a bay in a, b
# and c (b between), each `apart` from the next.
func _chain(apart := 150.0) -> Array:
	var w := World.new()
	var runners: Array[Drone] = []
	for i in 3:
		w.build_zone = ["a", "b", "c"][i]
		var at := Vector2(apart * i, 0)
		var d := w.add_runner(at, 10.0)
		w.add_hauler_stall(d, at)
		runners.append(d)
	w.build_zone = "a"
	var baker := w.add_vendor("bakery", Vector2(12, 6), 60.0)
	var bakery := w.machine_of(baker)
	bakery.input.take("leftovers", bakery.input.count("leftovers"))
	w.build_zone = "c"
	var bin := w.add_bin("organics", Vector2(apart * 2 + 12, 6), 40)
	w.begin_play()
	return [w, bakery, bin, runners]


func test_goods_hop_bay_to_bay_to_a_town_with_no_source() -> void:
	var made := _chain()
	var w: World = made[0]
	var bakery: Machine = made[1]
	var runners: Array[Drone] = made[3]
	var had := bakery.input.count("leftovers")
	var wallets := runners.map(func(d): return d.wallet)
	Fixtures.run(w, 12, true)
	check(w.freight.shipments.size() == 1 and w.freight.shipments[0].path.size() == 3, "too far for one runner (300 m): sent through all three bays")
	var links := w.freight.links()
	check(links.size() == 2 and links.all(func(l): return l.both), "for the map: two links, a to b and b to c, and none across the 300 m")
	var road := w.freight.route(w.freight.shipments[0])
	check(road.size() == 4 and road[0] == made[2].pos and road[3] == bakery.pos, "its route from the bin by way of the bays to the bakery")
	var sent: int = w.freight.shipments[0].qty if not w.freight.shipments.is_empty() else 0
	var seen := {}
	for i in 900:
		Fixtures.run(w, 1, true)
		for s in w.freight.shipments:
			seen[int(s.leg)] = true
		if w.freight.delivered > 0:
			break
	check(seen.has(0) and seen.has(1) and seen.has(2), "a leg at a time")
	check(w.freight.delivered == sent and bakery.input.count("leftovers") + bakery.output.count("bread") > had, "and it arrives (%d units)" % w.freight.delivered)
	check(range(3).all(func(i): return runners[i].wallet > wallets[i]), "each of the three runners paid for their leg")
	check(Fixtures.accounted(w), "the money is accounted for")


func test_the_hero_places_an_outpost_bay_and_its_runner_gets_by() -> void:
	var w := World.new()
	var city := Fixtures.grown_atom(w, "town")
	Fixtures.raise(city)
	w.begin_play()
	Fixtures.fund(w, "town")
	var spot := city.pos + city.front * 180.0
	w.add_player(spot + city.front * 3.0, 100.0)
	w.player.make_needless()
	var far := w.lodging.stall_plan(city, "runner", city.pos + city.front * (Lodging.BAY_REACH + 10.0), city.front)
	check(w.lodging.why_not_at(city, far, Lodging.reach_of("runner")) != "" and Lodging.reach_of("bakery") == Lodging.TOWN_REACH, "a bay goes further from the tents than a stall, but not anywhere at all")
	var plan := w.lodging.stall_plan(city, "runner", spot, city.front)
	var put := w.commerce.put_up_tent(city, "runner", plan)
	check(put.ok, "an outpost, 180 m out (%s)" % put.text)
	Fixtures.run(w, int(Lodging.ARRIVE_EVERY) + 2)
	var stall: HaulerStall = w.hauler_stalls.back()
	var runner := w.drone(stall.owner)
	check(stall.pos.distance_to(spot) < 0.01 and w.freight.outpost(runner), "their runner is an outpost's")
	var fell := false
	for i in int(Clock.DAY_SECONDS) * 3:
		w.tick(1.0)
		fell = fell or runner.unconscious()
	check(not fell,"and in three days they never go down for want of a way to the shops")


func test_a_chain_with_a_link_too_long_sends_nothing() -> void:
	var w: World = _chain(Runner.LADDER.stat(1, "shelf") + 50.0)[0]
	Fixtures.run(w, 60, true)
	check(w.freight.shipments.is_empty() and w.freight.delivered == 0, "a bay out of every cart's reach: nothing is sent")


func test_the_hops_run_in_towns_out_of_sight_and_survive_a_save() -> void:
	var made := _chain()
	var w: World = made[0]
	var active: Array[String] = ["a"]
	w.zones.active = active
	Fixtures.run(w, 40, true)
	var data: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var again: World = _chain()[0]
	again.zones.active = active.duplicate()
	again.add_player(Vector2.ZERO, 0.0)
	Snapshot.new(again).apply(data)
	check(again.freight.shipments.size() == w.freight.shipments.size() and not again.freight.shipments.is_empty() and again.freight.shipments[0].path.size() == 3, "a shipment on the road is saved with its route")
	Fixtures.run(again, 900, true)
	check(again.freight.delivered > 0, "and arrives, its far legs run in summary (%d units)" % again.freight.delivered)
