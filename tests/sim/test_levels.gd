## Sim tests: levels (see Levels): a business's, paid for and then built of materials, and a person's, from the money the hero
## gives. Each test_* method is run by tests/run.gd, which reseeds the RNG before it.
extends TestCase


## A bakery whose owner has `wallet`, fed by hand. Its level 2 asks $50 and 40 scrap.
func _bakery(wallet: float) -> Array:
	var w := World.new()
	var v := w.add_vendor("bakery", Vector2.ZERO, wallet)
	v.bars = Fixtures.bars(1.0, 1.0, 1.0)
	w.add_vendor("electronics_bench", Vector2(60, 0), 20.0)  # (every level 2 asks for a battery: someone near makes them)
	return [w, v, w.machine_of(v)]


func test_a_business_pays_when_it_has_saved_enough_then_waits_on_its_materials() -> void:
	var worth := 40.0 * Catalog.base_price("scrap") + Catalog.base_price("battery")  # (what it will want, at the raw prices)
	var s := _bakery(59.0 + worth)
	var w: World = s[0]
	var v: Drone = s[1]
	var m: Machine = s[2]
	check(is_equal_approx(w.levels.savings_needed(v), Ladder.price(2) + Drone.RESERVE + worth), "level 2 asks $50 over the reserve everyone keeps, and the scrap's worth")
	w.levels.step(1.0)
	check(m.level == 1 and not m.rank.ordered() and is_equal_approx(v.wallet, 59.0 + worth) and not m.input.caps.has("scrap"), "a dollar short: nothing paid, no scrap asked for")
	w.gun.gift(v, 1.0)
	w.levels.step(1.0)
	check(m.rank.ordered() and m.level == 1 and is_equal_approx(v.wallet, Drone.RESERVE + worth), "saved up: the $50 is paid, and it is still a bakery")
	check(is_equal_approx(w.ledger.sunk, 50.0) and is_equal_approx(m.rank.spent, 50.0) and Fixtures.accounted(w), "sunk, and accounted for")
	check(m.materials_wanted() == {"scrap": 40, "battery": 1} and m.input.room("scrap") == 40 and m.input.room("battery") == 1, "now it has room for 40 scrap and a battery, for the runners to bring")
	m.input.add("battery", 1)
	v.wallet += 100.0
	w.ledger.printed += 100.0
	w.levels.step(1.0)
	check(is_equal_approx(w.ledger.sunk, 50.0), "paid once, whatever it saves meanwhile")
	m.input.add("scrap", 39)
	w.levels.step(1.0)
	check(m.level == 1, "39 is not enough")
	m.input.add("scrap", 1)
	w.levels.step(1.0)
	check(m.level == 2 and m.display_name() == "Bake shop" and m.input.count("scrap") == 0 and not m.rank.ordered(), "the last one in: a bake shop at once, the scrap used up")
	check(is_equal_approx(m.rate_per_min, 6.0 * 1.25) and m.capacity() == 60 and m.input.caps["leftovers"] == 14, "it bakes faster, with a bigger shelf and store")
	check(m.products() == ["bread"] and w.levels.choice_due(m) == 2 and w.profession_of(v) == "Baker", "what to build next waits on a choice; until then it goes on with bread")
	check(w.levels.choices(m).map(func(c): return "%s %s" % [c.kind, c.product]) == ["open grain_bread", "faster bread", "leaner bread"], "the new loaf, or bread faster, or bread on less")
	check(w.events.any(func(e): return "reached level 2: Bake shop" in e), "and the town hears of it")
	w.levels.step(1.0)
	check(w.levels.savings_needed(v) == 0.0 and not m.rank.ordered(), "there is no level 3 yet")


func test_who_does_not_level() -> void:
	var wrecked := _bakery(1000.0)
	wrecked[2].working = false
	wrecked[0].levels.step(1.0)
	check(not wrecked[2].rank.ordered(), "a wrecked stand is repaired first")
	var rich := World.new()
	var shop := rich.machine_of(rich.add_vendor("bike_shop", Vector2.ZERO, 1e6, true, true))
	rich.levels.step(1.0)
	check(shop.level == 1 and not shop.rank.ordered(), "the bike shop has no levels")
	var s := _bakery(1000.0)  # (a thrift stall's level 2 takes a farm's cotton)
	var w: World = s[0]
	var stall := w.add_vendor("thrift_stall", Vector2(30, 0), 1000.0)
	w.levels.step(1.0)
	check(not w.machine_of(stall).rank.ordered() and w.levels.missing_source(stall) == "cotton" and stall.wallet == 1000.0, "with no cotton grown near, nothing is paid toward what can't be built")
	w.add_farm("cotton", Vector2(40, 0), Vector2(0, 1), 3)
	w.levels.step(1.0)
	check(w.machine_of(stall).rank.ordered(), "with a cotton farm near, it is")


func test_the_runners_build_it_up_out_of_the_street() -> void:
	var s := _bakery(200.0)
	var w: World = s[0]
	var m: Machine = s[2]
	for k in 3:  # (plenty of scrap about: the electronics bench makes batteries of it too, and is first on the board)
		w.add_bin("garbage", Vector2(10 + k * 2, 0))
	w.add_bin("organics", Vector2(12, 0))
	var runner := w.add_runner(Vector2(4, 3), 5.0)
	var t := -1
	for i in 6000:
		for d in [s[1], runner]:
			d.bars = Fixtures.bars(1.0, 1.0, 1.0)
		w.tick(1.0)
		if m.level == 2:
			t = i
			break
	check(t > 0 and runner.runner.delivered_total >= 40 and Fixtures.accounted(w), "given the money, the scrap comes in off the street and it is a bake shop (after %d s)" % t)


func test_a_level_ordered_is_saved() -> void:
	var s := _bakery(100.0)
	var w: World = s[0]
	w.levels.step(1.0)
	s[2].input.add("scrap", 10)
	var data: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var fresh := _bakery(0.0)
	Snapshot.new(fresh[0]).apply(data)
	var m: Machine = fresh[0].machines[0]
	check(m.rank.ordered() and m.level == 1 and m.input.count("scrap") == 10 and m.input.room("scrap") == 30, "paid for, with ten scrap in and room for thirty")
	m.input.add("scrap", 30)
	m.input.add("battery", 1)
	fresh[0].levels.step(1.0)
	check(m.level == 2 and is_equal_approx(fresh[0].ledger.sunk, 50.0), "and it finishes where it left off, without paying again")


func test_the_current_product_can_be_made_faster_or_on_less_instead() -> void:
	var w := World.new()
	var m := w.machine_of(w.add_vendor("bakery", Vector2.ZERO, 20.0))
	var lean := w.machine_of(w.add_vendor("bakery", Vector2(20, 0), 20.0))
	for b in [m, lean]:
		b.rank.level = 2
		b.rank.paid = 2
		b.refit()
	var rate := m.rate_per_min
	var floor := lean.floor_price()
	check(w.levels.choose(m, "faster", "bread") == "" and is_equal_approx(m.rate_per_min, rate * Machine.FASTER), "faster: half as much again a minute")
	check(m.products() == ["bread"] and w.levels.choice_due(m) == 0 and w.levels.why_not_make(m, "grain_bread") == "Not taken at level 2.", "and the grain loaf is passed up")
	check(w.levels.choose(m, "leaner", "bread") != "", "one choice a level")
	check(w.levels.choose(lean, "leaner", "bread") == "" and is_equal_approx(lean.floor_price(), floor * 2.0 / 3.0), "leaner: a third off what a loaf's materials cost")
	lean.input.add("leftovers", 100)
	var had := lean.input.count("leftovers")
	var made := lean.crafted_total
	for i in 6:
		lean.output.take("bread", 1)
		lean.craft()
	check(lean.crafted_total == made + 6 and had - lean.input.count("leftovers") == 8, "six loaves of 8 leftovers, where they took 12 (%d)" % (had - lean.input.count("leftovers")))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var fresh := World.new()
	fresh.add_vendor("bakery", Vector2.ZERO, 20.0)
	fresh.add_vendor("bakery", Vector2(20, 0), 20.0)
	Snapshot.new(fresh).apply(saved)
	var again: Machine = fresh.thing(m.uid)
	check(again.rank.took("faster", "bread") and fresh.levels.choice_due(again) == 0 and is_equal_approx(again.rate_per_min, m.rate_per_min), "and a save keeps the choice")


## A new trade needs rows, not code: three levels, each opening something, the last asking for a thing another business makes.
func test_a_trade_added_as_data_climbs_all_its_levels() -> void:
	var def := Fixtures.add_snack_bar()
	def.ladder = Ladder.new({}, [{"name": "Diner", "materials": {"scrap": 5}, "opens": ["old_coat"]},
		{"name": "Hall", "materials": {"old_skateboard": 1}}])
	def.products = {"old_coat": {"inputs": {"scrap": 2}, "rate": 1.0, "cap": 3, "supply": {}}}
	var w := World.new()
	var v := w.add_vendor("snack_bar", Vector2.ZERO, 62.0)
	var m := w.machine_of(v)
	w.levels.step(1.0)
	m.input.add("scrap", m.per_craft("scrap") * m.crafts_held() + 5)
	w.levels.step(1.0)
	check(m.level == 2 and m.display_name() == "Diner" and w.levels.choose(m, "open", "old_coat") == "" and "old_coat" in m.products(), "level 2 from its rows")
	m.make(def.item)
	v.wallet = 524.0
	w.levels.step(1.0)
	check(not m.rank.ordered(), "level 3 costs ten times as much, and a board's worth: $524 is short")
	v.wallet = 600.0
	w.levels.step(1.0)
	check(not m.rank.ordered() and w.levels.missing_source(v) == "old_skateboard", "and wants someone near who makes boards")
	w.add_vendor("scrap_camp", Vector2(20, 0))
	w.levels.step(1.0)
	check(m.rank.ordered() and m.input.room("old_skateboard") == 1 and is_equal_approx(v.wallet, 100.0), "paid; a runner is to bring the board")
	var runner := w.add_runner(Vector2(10, 3), 0.0)
	for d in w.drones:
		d.bars = Fixtures.bars(1.0, 1.0, 1.0)
	var job := w.logistics.hauling.haul_job(runner)
	check(job.get("item") == "old_skateboard" and job.dest == m, "the runner plans the trip with empty pockets")
	var wallet := v.wallet
	w.logistics.complete(runner, job)
	check(is_equal_approx(wallet - v.wallet, 15.0) and runner.wallet == 0.0, "the buyer pays for the board at the shelf, not the runner")
	w.logistics.complete(runner, runner.job)
	w.levels.step(1.0)
	check(m.level == 3 and m.display_name() == "Hall" and is_equal_approx(runner.wallet, Hauling.fee_for(15.0, 1)), "delivered: level 3, and the runner has the fee, 30% of the board's $15")
	Fixtures.remove_snack_bar()


func test_a_person_s_level_is_the_money_they_are_given() -> void:
	check(Growth.need(1) == 50.0 and Growth.need(2) == 75.0 and Growth.total_for(3) == 125.0 and is_equal_approx(Growth.total_for(4), 237.5), "for people: $50, $75 more, $112.50 more")
	var g := Growth.new()
	check(g.add(49.9) == 0 and g.level == 1 and g.progress() > 0.99, "$49.90 in: still level 1, the bar almost full")
	check(g.add(0.1) == 1 and g.level == 2 and is_equal_approx(g.progress(), 0.0), "the next dime fills it: level 2, the bar empty again")
	check(Growth.new().add(100000.0) == Growth.MAX_LEVEL - 1, "there is a top level (%d)" % Growth.MAX_LEVEL)
	var dw := World.new()
	var drifter := dw.add_person(Vector2.ZERO)
	dw.gun.gift(drifter, 55.0)
	check(drifter.growth.level == 2 and dw.levels.shown(drifter) == 2 and dw.events.size() == 1, "a drifter levels up with it")
	var s := _bakery(0.0)
	var w: World = s[0]
	var v: Drone = s[1]
	w.gun.gift(v, 55.0)
	check(w.levels.shown(v) == 1 and not w.events.any(func(e): return "grew to level" in e), "a baker's level is the bakery's, not the money's")
	w.logistics.pay_supplier(s[2], 3.0)
	check(is_equal_approx(v.growth.xp, 55.0) and s[2].value() == Equity.value(s[2].level), "takings are not experience, and neither changes what the business is worth: that goes by its level")
	var pw := World.new()
	var pickup := pw.add_person(Vector2.ZERO)
	var loose := pw.gun.fire(30.0, "gift")
	pw.gun.land(loose, Vector2(0, 0.5))
	pw.cash.collect(pickup, loose)
	check(is_equal_approx(pickup.growth.xp, 30.0), "a bill an NPC picks up is experience for them: it is the player's money")


func test_gifts_do_not_change_what_a_business_is_worth() -> void:
	note("invest: a business is worth what its level says, however much it has been given")
	var w := World.new()
	var fresh := w.add_vendor("bakery", Vector2(0, 0))
	var funded := w.add_vendor("bakery", Vector2(20, 0))
	w.gun.gift(funded, 200.0)
	check(w.machine_of(fresh).value() == 50.0 and w.machine_of(funded).value() == 50.0, "both are worth $50")
	check(is_equal_approx(w.gun.invest(fresh), w.gun.invest(funded)) and w.machine_of(funded).investable() == 0.0, "and the same $24 buys 48% of either")


# ---------------------------------------------------------------- the whole town


func test_giving_money_levels_the_hero_up() -> void:
	note("the hero: every dollar they give away is experience for them, on the same curve as everyone")
	var w := World.new()
	w.add_player(Vector2(0, 0), 0.0)
	var vendor := w.add_vendor("bakery", Vector2(10, 0), 0.0, false, false)
	var drifter := w.add_person(Vector2(20, 0), 0.0)
	check(w.player.growth.level == 1 and w.player.growth.xp == 0.0, "the hero starts at level 1 with no experience")
	w.gun.gift(drifter, 30.0)
	check(is_equal_approx(w.player.growth.xp, 30.0) and w.player.growth.level == 1, "a $30 gift is $30 of experience")
	w.gun.gift(drifter, 30.0)
	check(w.player.growth.level == 2 and is_equal_approx(w.player.growth.xp, 60.0) and is_equal_approx(w.player.growth.progress(), 10.0 / 75.0), "$60 in all takes them past the $50 for level 2, with $10 of the next $75 done")
	check(w.events.any(func(e): return "you reached level 2" in e), "and the town is told")
	var r := w.gun.hit_contract(w.gun.fire_contract(), vendor)
	check(is_equal_approx(w.player.growth.xp, 60.0 + r.amount), "an accepted contract counts, but only the accepted $%.0f" % r.amount)
	var xp := w.player.growth.xp
	var b := w.gun.fire(5.0, "gift")
	w.gun.land(b, Vector2(3, 3))
	w.player.pos = Vector2(3, 3)
	w.commerce.pick_up_cash()
	w.cash.collect(drifter, w.gun.fire(2.0, "gift"))
	check(w.player.growth.xp == xp, "picking up loose money, or others doing so, is not experience for the hero")
	check(Growth.total_for(3) == 125.0, "the curve is the one everyone has (level 3 at $125 in all)")
