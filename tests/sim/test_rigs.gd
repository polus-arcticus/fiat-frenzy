## Sim tests: what runners haul with (Runner.LADDER): the level a runner pays for and the part they fetch for it from a
## business that sells it, what it carries and how fast it goes, and how much further it takes them for a littered bin.
extends TestCase


## A funded atom, and a littered organics bin further out than someone pushing a cart goes.
func _town() -> World:
	var w := World.new()
	var city := Fixtures.grown_atom(w)
	Fixtures.fund(w, "atom")
	w.build_zone = "atom"
	var far := w.add_bin("garbage", city.pos + Vector2(250, 0))  # (the camp's scrap)
	far.source = "litter"
	w.begin_play()
	return w


func _runner(w: World) -> Drone:
	return w.zones.runners_in("atom")[0]


func _litter(w: World) -> WasteBin:
	return w.bins.filter(func(b): return b.source == "litter")[0]


## The town's homeless camp, at level 2 and switched to bikes, with one made.
func _bike_camp(w: World) -> Machine:
	var camp: Machine = w.machines.filter(func(m): return m.kind == "scrap_camp")[0]
	camp.working = true  # (an atom's stalls start wrecked)
	Fixtures.raise(camp)
	camp.make("old_bike")
	camp.input.add("scrap", camp.recipe.scrap)
	camp.craft()
	return camp


func test_a_runner_saves_up_pays_and_fetches_a_bike_from_a_camp_making_them() -> void:
	var w := _town()
	var d := _runner(w)
	var need := Ladder.price(2) + Catalog.base_price("old_bike") + Drone.RESERVE
	check(is_equal_approx(w.levels.savings_needed(d), need), "level 2 asks the price, a bike's worth and the reserve ($%.0f)" % need)
	w.levels.give(d, need - d.wallet)
	w.levels.step(1.0)
	check(not d.runner.rank.ordered() and w.levels.missing_source(d) == "old_bike", "with only a homeless camp about, there is no bike to be had: nothing is paid")
	var camp := _bike_camp(w)
	check(camp.item == "old_bike" and camp.offers("old_bike"), "the camp a level up and switched over, there is a bike on its shelf")
	d.wallet = need - 1.0
	w.levels.step(1.0)
	check(not d.runner.rank.ordered() and w.profession_of(d) == "Cart runner", "a dollar short: not yet")
	d.wallet = need
	var sold := camp.sold_total
	w.levels.step(1.0)
	check(d.runner.rank.ordered() and is_equal_approx(d.wallet, need - Ladder.price(2)) and w.logistics.hauling.rig_job(d).get("target") == camp, "with it saved they pay the price, and the errand is to the camp for the bike")
	for i in 200:
		w.tick(1.0)
		if d.runner.rank.level > 1:
			break
	check(d.runner.rank.level == 2 and camp.sold_total == sold + 1 and d.runner.parts.count("old_bike") == 0, "they walk over, buy it, and are at level 2")
	check(is_equal_approx(w.total_money(), w.ledger.printed), "and the books balance")
	check(d.speed > 4.0 and int(d.runner.rig().load) == 40 and w.profession_of(d) == "Bike courier", "faster, a bigger load, and a new name for what they do")
	check(Equity.value(d.runner.rank.level) == 500.0 and w.events.any(func(e): return e.contains("has a pedal bike")), "their business is worth ten times what it was, and the feed says so")


func test_only_a_rig_that_goes_that_far_fetches_from_a_littered_bin() -> void:
	var w := _town()
	var d := _runner(w)
	var far := _litter(w)
	far.output.add(far.item, 30)
	far.refresh()
	for b in w.bins:
		if b != far:
			b.output.take(b.item, b.output.count(b.item))
			b.rate = 0.0
			b.refresh()
	for m in w.machines:
		m.input.counts.clear()
	for need in Drone.NEEDS:
		d.bars[need] = 1.0  # (fresh: nobody sets off on a long trip half empty)
	check(w.logistics.hauling.haul_job(d).is_empty(), "with the near bins bare, someone pushing a cart has nothing to fetch")
	Fixtures.raise_runner(w, d)
	var job := w.logistics.hauling.haul_job(d)
	check(not job.is_empty() and job.target == far, "on a bike they go out for it")
	check(job.qty > 16 or job.qty == job.target.output.count(job.item) or job.qty == job.dest.input.room(job.item), "and bring back more than a cart holds, if there is more to bring and room for it (%d)" % job.get("qty", 0))


func test_a_pile_at_a_new_camp_leaves_the_littered_supply_alone() -> void:
	var w := _town()
	var far := _litter(w)
	var rate := far.rate
	w.lodging._share("atom", far.kind)
	check(is_equal_approx(far.rate, rate), "the near bins share their rate among themselves; a littered one's is its own")


func test_a_save_keeps_the_rig() -> void:
	var w := _town()
	var d := _runner(w)
	Fixtures.raise_runner(w, d)
	var doc: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var fresh := _town()
	Snapshot.new(fresh).apply(doc)
	var again := _runner(fresh)
	check(again.runner.rank.level == 2 and is_equal_approx(again.speed, d.speed), "still on the bike")
