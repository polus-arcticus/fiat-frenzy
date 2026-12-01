## Sim tests: needs. Each test_* method is run by tests/run.gd, which reseeds the RNG before it.
extends TestCase


func test_hunger_levels() -> void:
	note("hunger stacks in three levels, and a food only fills up to its tier")
	var w := World.new()
	var d := w.add_person(Vector2.ZERO, 20.0)
	d.bars = Fixtures.bars(0.7, 1.0, 1.0)
	check(not w.needs.wants(d, "bread") and w.needs.wants(d, "grain_bread"), "most of the way up the first level: no bread, but a grain loaf")
	d.bars.hunger = 0.4
	w.needs.eat(d, "bread")
	check(is_equal_approx(d.bars.hunger, 0.9), "bread fills it")
	w.needs.eat(d, "bread")
	check(is_equal_approx(d.bars.hunger, 1.0), "and no further than the top of the first level")
	check(Drone.full_levels(d.bars.hunger) == 0 and is_equal_approx(Drone.level_progress(d.bars.hunger), 1.0), "which shows as a full bar, the strip empty")
	check(w.needs.demands(d).is_empty(), "with nothing better on sale, they want nothing")
	w.needs.eat(d, "grain_bread")
	check(is_equal_approx(d.bars.hunger, 1.65) and Drone.full_levels(d.bars.hunger) == 1, "a grain loaf dings into the second")
	check(is_equal_approx(w.needs.eat(d, "bread"), 0.0) and is_equal_approx(d.bars.hunger, 1.65), "where bread does nothing")
	w.needs.decay(d, 60.0)
	check(is_equal_approx(d.bars.hunger, 1.55), "each level lasts as long as the one bar did")
	var m := w.machine_of(w.add_vendor("bakery", Vector2(5, 0), 0.0, true))
	m.output.add("bread", 5)
	d.bars.hunger = 1.2
	check(w.logistics.supply.best_supply(d, "food") == null, "the satiated pass a bread stall by")
	Fixtures.raise(m)  # (a bake shop's loaf)
	m.make("grain_bread")
	m.output.add("grain_bread", 5)
	m.refresh()
	check(w.needs.demands(d) == ["food"] and w.logistics.plan(d)["item"] == "grain_bread", "and go for a grain loaf where there is one")


func test_maslow_demands() -> void:
	note("a drone's demands change with Maslow's order")
	var w := World.new()
	var d := w.add_person(Vector2.ZERO, 20.0)
	d.bars = Fixtures.bars(0.4, 0.1, 1.0)
	check(w.needs.demands(d) == ["drink", "food"], "hungry and thirsty: both, the thirstier first")
	d.bars = Fixtures.bars(1.0, 1.0, 1.0)
	check(w.needs.demands(d).is_empty(), "topped up: nothing")
	d.bars = Fixtures.bars(1.0, 1.0, 0.4)
	check(w.needs.demands(d) == ["warmth"], "cold: warmth")
	d.bars = Fixtures.bars(1.0, 1.0, 0.7)
	check(w.needs.demands(d).is_empty(), "a bit cool in the day: fine")
	w.clock.time = 0.7 * Clock.DAY_SECONDS
	check(w.needs.demands(d) == ["warmth"], "the same drone at night: warmth")
	d.bars = Fixtures.bars(0.3, 1.0, 0.7)
	check(w.needs.demands(d) == ["food", "warmth"], "and food comes first because it is lower")
	w.clock.time = 0.0
	d.bars = Fixtures.bars(1.0, 1.0, 1.0)
	d.wallet = 500.0
	check(w.needs.demands(d).is_empty(), "covered: nothing, however much money it has")
	Fixtures.add_snack_bar()
	var v := w.add_vendor("snack_bar", Vector2(5, 0), 30.0, false)
	v.bars = Fixtures.bars(1.0, 1.0, 1.0)
	check(w.needs.demands(v).is_empty(), "a vendor with a broken stand and too little to fix it: nothing")
	v.wallet = 60.0
	check(w.needs.demands(v) == ["repair"], "enough: repair, which is its vocation")
	v.bars = Fixtures.bars(0.2, 1.0, 1.0)
	check(w.needs.demands(v) == ["food", "repair"], "but food comes before the repair")
	check(w.logistics.plan(v).is_empty() == false and w.logistics.plan(v)["for"] == "repair", "and with no food for sale anywhere it gets on with the repair instead of waiting")
	var stand := w.machine_of(v)
	stand.working = true
	v.bars = Fixtures.bars(1.0, 1.0, 1.0)
	check(w.needs.demands(v).is_empty(), "once it works, it fetches nothing: the runners bring a stand what it is short of")
	Fixtures.remove_snack_bar()


func test_most_pressing_need_goes_first() -> void:
	note("the drone targets the supply for its most pressing need")
	var w := World.new()
	w.add_vendor("bakery", Vector2(10, 0))
	w.add_vendor("lemonade_stand", Vector2(-10, 0))
	var d := w.add_person(Vector2(0, 0), 20.0)
	d.bars = Fixtures.bars(0.4, 0.1, 1.0)
	var job := w.logistics.plan(d)
	check(job["for"] == "drink" and job.target.kind == "lemonade_stand", "thirstier than hungry: lemonade first")
	d.bars = Fixtures.bars(0.1, 0.4, 1.0)
	job = w.logistics.plan(d)
	check(job["for"] == "food" and job.target.kind == "bakery", "hungrier than thirsty: the bakery")


# ---------------------------------------------------------------- night and shelter


func test_night_is_colder_and_tent_docks_drones() -> void:
	note("night: far colder than day, so drones go to their own bed in the tent until they're warm")
	var w := World.new()
	var day_d := w.add_person(Vector2(500, 0))
	var night_d := w.add_person(Vector2(600, 0))
	day_d.bars = Fixtures.bars(1.0, 1.0, 1.0)
	Fixtures.run(w, 100)
	var day_loss: float = 1.0 - day_d.bars.warmth
	w.clock.time = 0.7 * Clock.DAY_SECONDS
	night_d.bars = Fixtures.bars(1.0, 1.0, 1.0)
	Fixtures.run(w, 100)
	var night_loss: float = 1.0 - night_d.bars.warmth
	note("    warmth lost in 100 s: day %.3f, night %.3f" % [day_loss, night_loss])
	check(is_equal_approx(night_loss / day_loss, Needs.DAY_COOLING / Needs.NIGHT_COOLING), "it drains %.1f times as fast after dark" % (Needs.DAY_COOLING / Needs.NIGHT_COOLING))
	var w2 := World.new()
	var tent := w2.machine_of(w2.add_vendor("tent", Vector2(0, 0)))
	var sleeper := w2.add_person(Vector2(12, 0), 20.0)
	w2.lodging.house_everyone(tent)
	sleeper.bars = Fixtures.bars(1.0, 1.0, 0.6)
	w2.clock.time = Clock.NIGHT_FROM * Clock.DAY_SECONDS - 3.0
	check(w2.needs.demands(sleeper).is_empty(), "just before dusk it wants nothing")
	tent.working = true
	Fixtures.run(w2, 200)
	check(sleeper.bars.warmth >= 1.0 and w2.needs.demands(sleeper).filter(func(c): return c == "warmth").is_empty(), "with a tent of its own in a standing tent city, the night never chills it: it needs no fire")
	check(is_equal_approx(sleeper.wallet, 20.0), "it is their home: it cost nothing")
	tent.working = false
	Fixtures.run(w2, 60)
	check(sleeper.bars.warmth < 1.0, "a wrecked tent city keeps nobody warm (%.2f)" % sleeper.bars.warmth)


func test_barrel_fire_is_free_warmth() -> void:
	note("barrel fires: free warmth without a tent, with room for a ring of eight")
	var w := World.new()
	var fire := w.add_fire(Vector2(0, 0))
	check(fire.shelter.capacity == 8, "a fire has room for eight round it")
	for i in 10:
		var d := w.add_person(Vector2(randf_range(-8, 8), randf_range(-8, 8)), 20.0)
		d.bars = Fixtures.bars(1.0, 1.0, 0.3)
	w.clock.time = Clock.NIGHT_FROM * Clock.DAY_SECONDS + 1.0
	Fixtures.run(w, 30)
	check(fire.shelter.berths.size() == 8, "eight stand at the fire")
	var out := w.drones.filter(func(d): return d.sheltered_in == null)
	check(out.size() == 2, "the other two are left out in the cold")
	check(fire.shelter.berths.all(func(d): return d.wallet == 20.0), "it cost nothing")
	var d0: Drone = fire.shelter.berths[0]
	var w0: float = d0.bars.warmth
	Fixtures.run(w, 20)
	check(d0.bars.warmth > w0, "and they warm up (%.2f -> %.2f)" % [w0, d0.bars.warmth])
	var w2 := World.new()
	w2.add_fire(Vector2(0, 0))
	var tent := w2.machine_of(w2.add_vendor("tent", Vector2(20, 0)))
	var housed := []
	for i in 10:
		var d := w2.add_person(Vector2(randf_range(-8, 8), randf_range(-8, 8)), 20.0)
		d.bars = Fixtures.bars(1.0, 1.0, 0.3)
		if i < 4:
			d.bed = tent.uid
			housed.append(d)
	w2.lodging.set_tents(tent, 4)
	w2.clock.time = Clock.NIGHT_FROM * Clock.DAY_SECONDS + 1.0
	Fixtures.run(w2, 30)
	check(w2.fires[0].shelter.berths.size() == 7 and w2.fires[0].shelter.berths.all(func(d): return d.bed == ""), "with a tent too, the seven without a bed in it (six drifters and its keeper) go to the fire (%d there, %d of them with a bed)" % [w2.fires[0].shelter.berths.size(), w2.fires[0].shelter.berths.filter(func(d): return d.bed != "").size()])
	check(housed.all(func(d): return d.bars.warmth >= 1.0), "and those with a tent are warm in it: everyone is under cover")


func test_warmth_falls_off_with_the_square_of_distance() -> void:
	note("warmth: strongest beside a source, falling off by an inverse-square law")
	var sh := Shelter.new(8, 0.02, Vector2.ZERO, true)
	var g0 := sh.gain_at_sq(0.0)
	var g_half := sh.gain_at_sq(Shelter.R0_SQ)
	check(is_equal_approx(g0, 0.02) and is_equal_approx(g_half, 0.01), "full strength at the centre, half at 1.5 m")
	var g3 := sh.gain_at_sq(9.0)
	var g6 := sh.gain_at_sq(36.0)
	var g12 := sh.gain_at_sq(144.0)
	note("    gain at 0 / 1.5 / 3 / 6 / 12 m: %.4f %.4f %.4f %.4f %.4f" % [g0, g_half, g3, g6, g12])
	check(g0 > g_half and g_half > g3 and g3 > g6 and g6 > g12, "and it keeps falling with distance")
	check(g3 / g6 > 3.0 and g3 / g6 < 4.2, "doubling the distance cuts it to about a quarter (%.1fx)" % (g3 / g6))
	var w := World.new()
	w.add_fire(Vector2(0, 0))
	w.clock.time = Clock.NIGHT_FROM * Clock.DAY_SECONDS + 1.0
	var near := w.add_person(Vector2(1, 0))
	var mid := w.add_person(Vector2(4, 0))
	var far := w.add_person(Vector2(11, 0))
	check(w.needs.warmth_gain(near) > 3.0 * w.needs.warmth_gain(mid) and w.needs.warmth_gain(mid) > 0.0 and w.needs.warmth_gain(far) == 0.0, "someone at 1 m feels over three times what someone at 4 m does, and nothing at 11 m")
	var cold := World.new()
	cold.add_fire(Vector2(0, 0))
	cold.clock.time = Clock.NIGHT_FROM * Clock.DAY_SECONDS + 1.0
	var close := cold.add_person(Vector2(1.0, 0))
	var distant := cold.add_person(Vector2(7.0, 0))
	close.bars = Fixtures.bars(1.0, 1.0, 0.3)
	distant.bars = Fixtures.bars(1.0, 1.0, 0.3)
	var t := -1
	for i in 120:
		for d in cold.drones:
			d.bars.hunger = 1.0
			d.bars.thirst = 1.0
		cold.clock.time = Clock.NIGHT_FROM * Clock.DAY_SECONDS + 1.0 + i  # hold it night; they hold still (no stands, no cash)
		cold.drones[0].job = {}
		cold.drones[1].job = {}
		cold.drones[0].pos = Vector2(1.0, 0)
		cold.drones[1].pos = Vector2(7.0, 0)
		cold.needs.decay(close, 1.0)
		cold.needs.decay(distant, 1.0)
		if t < 0 and close.bars.warmth >= 0.9:
			t = i
	note("    from 30%% warmth at night: 1 m from the fire reaches 90%% after %d s; 7 m away it is at %.0f%%" % [t, distant.bars.warmth * 100.0])
	check(t >= 0 and t < 90, "beside the fire a cold person warms through in under 90 s (it took the old fire about 340)")
	check(distant.bars.warmth < 0.3, "seven metres off they just keep getting colder")


func test_the_needier_walk_faster_to_what_they_need() -> void:
	note("pace: a stroll when barely in need, a rush when nearly out; ordinary for every other errand")
	var w := World.new()
	var d := w.add_person(Vector2.ZERO, 20.0)
	d.bars = Fixtures.bars(1.0, 0.45, 1.0)
	var barely := w.needs.pace(d, {"for": "drink"})
	d.bars = Fixtures.bars(1.0, 0.25, 1.0)
	var middling := w.needs.pace(d, {"for": "drink"})
	d.bars = Fixtures.bars(1.0, 0.02, 1.0)
	var nearly_out := w.needs.pace(d, {"for": "drink"})
	note("    drink at 0.45 / 0.25 / 0.02 thirst: x%.2f / x%.2f / x%.2f" % [barely, middling, nearly_out])
	check(barely < middling and middling < nearly_out, "the lower the bar, the faster they go")
	check(barely >= Needs.SLOWEST_PACE and nearly_out <= Needs.FASTEST_PACE, "within the slowest and the fastest")
	check(barely < 0.7 and nearly_out > 1.25, "a real difference: a stroll against a rush")
	check(w.needs.pace(d, {"for": "cash"}) == 1.0 and w.needs.pace(d, {"for": "haul"}) == 1.0 and w.needs.pace(d, {}) == 1.0, "other errands are an ordinary walk")
	d.bars = Fixtures.bars(0.02, 1.0, 1.0)
	check(w.needs.pace(d, {"for": "drink"}) == Needs.SLOWEST_PACE, "and it is the bar the errand answers that counts: not hungry-for-drink")


func test_the_thirstiest_get_to_a_thin_shelf_first() -> void:
	note("two drinkers the same distance from a stand with one drink left: the one who needs it more gets it")
	var w := World.new()
	var seller := w.add_vendor("lemonade_stand", Vector2(0, 0))
	var stand := w.machine_of(seller)
	stand.rate_per_min = 0.0
	stand.output.take(stand.item, stand.stock() - 1)
	var casual := w.add_person(Vector2(30, 0), 10.0)
	casual.bars = Fixtures.bars(1.0, 0.45, 1.0)
	var desperate := w.add_person(Vector2(30, 0), 10.0)
	desperate.bars = Fixtures.bars(1.0, 0.08, 1.0)
	Fixtures.until(w, func(): return stand.sold_total > 0, 120)
	check(stand.sold_total == 1, "the one drink was sold")
	check(desperate.wallet < 10.0 and casual.wallet == 10.0, "to the thirstier one, not to the one who set off from the same spot at the same moment")
