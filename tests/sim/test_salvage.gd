## Sim tests: scrap and the homeless camps (see WasteBin, Camp). Scrap gathers in the garbage bins, free; runners gather it and pool it
## into what wants it: a camp's input, or the materials of a level (a tent city's hostel). A camp sells the hero cheap, slow
## boards, and from level 2 cheap, slow bikes.
extends TestCase


## A camp with its pile, a runner, and the hero beside the counter with `cash`.
func _camp(cash := 100.0) -> Array:
	var w := World.new()
	var camp := Camp.pitch(w, Vector2.ZERO, Vector2(0, 1), 50.0)
	var runner := w.add_runner(Vector2(4, 3), 5.0)
	w.add_player(camp.pos + camp.front * 2.0, 0.0)
	w.player.carry.counts.clear()
	w.player.make_needless()  # (the hero waits about while the camp works: these tests are not about the hero's hunger)
	w.ledger.player_cash = cash
	w.ledger.printed += cash
	for d in w.drones:
		d.bars = Fixtures.bars(1.0, 1.0, 1.0)
	return [w, camp, runner]


func test_scrap_gathers_in_the_garbage() -> void:
	var w := World.new()
	var pile := w.add_bin("garbage", Vector2.ZERO, 0)
	var k: Dictionary = WasteBin.KINDS.garbage
	w.add_person(Vector2(5, 0)).make_needless()  # (someone about, so the zone runs)
	Fixtures.run(w, 600)
	check(pile.output.count("scrap") == int(k.rate * 10), "a garbage bin gathers %d scrap in ten minutes" % pile.output.count("scrap"))
	Fixtures.run(w, 6000)
	check(pile.output.count("scrap") == k.cap, "up to %d" % k.cap)
	check("scrap" in Catalog.scavenged_goods() and is_equal_approx(pile.price_of("scrap"), 0.0) and Catalog.base_price("scrap") > 0.0, "the bin gives it free, and it has a raw price: what a shop pays the fund, and the runner's 30% is on")


func test_a_runner_gathers_scrap_for_the_camp() -> void:
	var c := _camp()
	var w: World = c[0]
	var camp: Machine = c[1]
	var runner: Drone = c[2]
	var job := w.logistics.hauling.haul_job(runner)
	check(not job.is_empty() and job.target is WasteBin and job.dest == camp and job.item == "scrap", "the runner plans a trip: the garbage bin to the camp")
	var keeper := w.drone(camp.owner)
	var wallet := keeper.wallet
	Fixtures.run(w, 300, true)
	check(camp.input.count("scrap") > 0 or camp.crafted_total > 0, "the scrap reaches the camp (%d in hand, %d boards made)" % [camp.input.count("scrap"), camp.crafted_total])
	check(runner.runner.delivered_total > 0 and keeper.wallet < wallet and Fixtures.accounted(w), "the keeper pays the runner for it, and the fund its raw price")


func test_the_camp_sells_a_cheap_slow_board() -> void:
	var c := _camp()
	var w: World = c[0]
	var camp: Machine = c[1]
	Fixtures.run(w, 900, true)
	check(camp.offers("old_skateboard"), "the camp has put an old board together")
	var r: Dictionary = w.commerce.buy(camp, "old_skateboard")
	check(r.ok and w.player.gear.count("old_skateboard") == 1 and is_equal_approx(w.ledger.player_cash, 100.0 - Catalog.item("old_skateboard").price), "the hero buys it for $%.0f, into the loadout: %s" % [Catalog.item("old_skateboard").price, r.text])
	check(w.skating.why_not() == "", "and can ride it")
	check(is_equal_approx(w.skating.top_speed(), Skating.TOP_SPEED * Catalog.item("old_skateboard").speed), "but it is slow: %.1f m/s flat out" % w.skating.top_speed())
	w.player.gear.add("skateboard", 1)
	check(is_equal_approx(w.skating.top_speed(), Skating.TOP_SPEED), "with a shop's board too, the good one is ridden")


func test_a_camp_at_level_two_can_be_switched_to_bikes_and_its_bike_is_slow() -> void:
	var c := _camp(500.0)
	var w: World = c[0]
	var camp: Machine = c[1]
	var keeper := w.drone(camp.owner)
	check(camp.products() == ["old_skateboard"] and not camp.make("old_bike") and camp.item == "old_skateboard", "at level 1 it makes boards and nothing else")
	w.levels.give(keeper, 100.0)
	w.levels.step(1.0)
	camp.input.counts["scrap"] = camp.input.caps.scrap
	w.levels.step(1.0)
	check(camp.level == 2 and camp.products() == ["old_skateboard"] and w.levels.choice_due(camp) == 2, "money from the hero and its scrap make it a bike camp, level 2, waiting on the choice of what to build")
	check(w.levels.choose(camp, "open", "old_bike") == "" and camp.products() == ["old_skateboard", "old_bike"] and camp.make("old_skateboard"), "bikes taken, and switched back to boards for now")
	Fixtures.run(w, 900, true)
	var boards := camp.output.count("old_skateboard")
	check(boards > 0 and camp.output.count("old_bike") == 0, "boards, no bikes (%d)" % boards)
	check(camp.make("old_bike") and camp.recipe == {"scrap": 6} and is_equal_approx(camp.price, Catalog.item("old_bike").price), "switched over: a bike's scrap, at a bike's price")
	check(camp.capacity() == 2 and camp.input.caps.scrap == 12, "room for two bikes whatever the level, and no more scrap kept than builds them")
	Fixtures.run(w, 900, true)
	check(camp.offers("old_bike") and camp.output.count("old_skateboard") == boards, "it puts old bikes together, and makes no more boards")
	check(camp.for_sale() == ["old_skateboard", "old_bike"] and camp.offers("old_skateboard"), "the boards left on the shelf are still for sale")
	var board: Dictionary = w.commerce.buy(camp, "old_skateboard")
	check(board.ok and is_equal_approx(w.ledger.player_cash, 500.0 - Catalog.item("old_skateboard").price), "a board at a board's price: %s" % board.text)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var again := _camp()
	Snapshot.new(again[0]).apply(saved)
	var loaded: Machine = again[0].machines.filter(func(m): return m.uid == camp.uid)[0]
	check(loaded.item == "old_bike" and loaded.recipe == camp.recipe and loaded.output.count("old_bike") == camp.output.count("old_bike"), "a save keeps what it was set to")
	check(camp.make("old_skateboard") and camp.make("old_bike"), "and it can be switched back and forth")
	var r: Dictionary = w.commerce.buy(camp, "old_bike")
	check(r.ok and w.riding.bike() == "old_bike", "the hero buys it: %s" % r.text)
	var on := w.riding.mount()
	check(on.ok and w.riding.speed_factor() > 1.0 and w.riding.speed_factor() < Riding.RIDE_FACTOR, "it is faster than walking but slower than a shop's bike (x%.2f; %s)" % [w.riding.speed_factor(), on.text])


func test_slow_runners_build_a_tent_city_up_with_scrap() -> void:
	var w := World.new(false)
	var city := Fixtures.grown_atom(w)
	w.begin_play()
	Fixtures.fund(w, "atom")
	var wares := city.per_craft("scrap") * Catalog.machine("tent").stock_crafts
	Fixtures.run(w, 120, true)  # (the stands are mended)
	w.levels.give(w.drone(city.owner), 100.0)
	w.levels.step(1.0)
	check(city.input.caps.get("scrap", 0) == 320 + wares, "given the money, a tent city wants the scrap its hostel is built of, and its tents' and barrels' (%d)" % city.input.caps.get("scrap", 0))
	var keeper := w.drone(city.owner)
	var day := Fixtures.until(w, func(): return city.level == 2 or w.levels.waiting_on(keeper).is_empty(), int(Clock.DAY_SECONDS) * 60)
	check(day > 0, "the runner pools it all in from the street (day %d)" % (day / int(Clock.DAY_SECONDS) + 1))
	if city.level == 1:  # (rent doesn't earn back what the scrap cost: the hero makes up the price)
		w.levels.give(keeper, maxf(0.0, Ladder.price(2) - keeper.wallet))
		w.levels.step(1.0)
	check(city.level == 2, "and holding the $50 with it all in, it is a hostel")
	check(w.lodging.room_for(city) == Atom.size() and Fixtures.accounted(w), "with room for an atom's worth more")
