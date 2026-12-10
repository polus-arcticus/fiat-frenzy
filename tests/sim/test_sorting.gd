## Sim tests: the recycling center's sorting line (Catalog "recycling_center"): at its level 2 it sorts the scrap runners bring
## into metal, fabric and electronic scrap, which the other trades make of instead of raw scrap while it works near them.
extends TestCase


func _town() -> Array:
	var w := World.new()
	var attendant := w.add_bottle_depot(Vector2(0, 0), Vector2(0, 1), 100.0)
	var line := w.machine_of(attendant)
	var bench := w.machine_of(w.add_vendor("electronics_bench", Vector2(30, 0), 20.0))
	var camp := w.machine_of(w.add_vendor("scrap_camp", Vector2(-30, 0), 20.0))
	return [w, line, bench, camp, attendant]


func test_a_depot_has_a_sorting_line_that_does_nothing_at_level_one() -> void:
	var t := _town()
	var line: Machine = t[1]
	check(line.kind == "recycling_center" and line.level == 1 and not line.active(), "the attendant runs a sorting line, inert until level 2")
	line.input.counts["scrap"] = 10
	for i in 600:
		line.step(1.0)
	check(line.crafted_total == 0 and line.output.counts.is_empty(), "which sorts nothing")
	check(not line.input.caps.has("scrap") or int(line.input.caps["scrap"]) == 0, "and asks for no scrap yet")


func test_the_recycling_center_sorts_one_piece_for_each_scrap_at_random() -> void:
	var t := _town()
	var w: World = t[0]
	var line: Machine = t[1]
	Fixtures.raise(line)
	check(line.active() and line.display_name() == "Sorting line" and line.input.caps.get("scrap", 0) >= 40, "at level 2 it sorts, and holds scrap to")
	line.input.add("scrap", 30)
	for i in 1200:
		line.step(1.0)
	var pieces := 0
	for kind in Catalog.SORTED:
		pieces += line.output.count(kind)
	check(pieces == 30 and line.input.count("scrap") == 0, "thirty scrap in, thirty pieces out (%d)" % pieces)
	check(Catalog.SORTED.all(func(k): return line.output.count(k) > 0), "of all five kinds, at random: %s" % [Catalog.SORTED.map(func(k): return line.output.count(k))])
	check(Catalog.SORTED.all(func(k): return line.offers(k)), "each for sale off its shelf")


func test_trades_make_of_sorted_scrap_while_a_sorting_line_works_near() -> void:
	var t := _town()
	var w: World = t[0]
	var line: Machine = t[1]
	var bench: Machine = t[2]
	var camp: Machine = t[3]
	w.levels.step(1.0)
	check(not bench.sorted and bench.recipe == {"scrap": 10}, "with no sorting line at work, a battery is ten scrap")
	Fixtures.raise(line)
	w.levels.step(1.0)
	check(bench.sorted and bench.recipe == {"electronic_scrap": 3}, "with one near, three electronic scrap")
	check(camp.sorted and camp.recipe == {"metal_scrap": 1, "wood_scrap": 1}, "and a board a piece of metal and a piece of wood")
	check(bench.input.caps.has("electronic_scrap") and not bench.input.caps.has("scrap"), "the bench now asks for the sorted kind, not scrap")
	line.working = false
	w.levels.step(1.0)
	check(not bench.sorted and bench.recipe == {"scrap": 10}, "and when the line stops, back to ten scrap")
	var far := World.new()
	var attendant := far.add_bottle_depot(Vector2.ZERO, Vector2(0, 1), 100.0)
	Fixtures.raise(far.machine_of(attendant))
	var out_of_reach := far.machine_of(far.add_vendor("electronics_bench", Vector2(5000, 0), 20.0))
	far.levels.step(1.0)
	check(not out_of_reach.sorted, "a bench out of a runner's reach has no sorted scrap to make of")


func test_a_sorted_piece_counts_as_ten_scrap_toward_a_level() -> void:
	var w := World.new()
	var baker := w.add_vendor("bakery", Vector2.ZERO, 50.0)
	var shop := w.machine_of(baker)
	w.levels.step(1.0)
	check(shop.input.room("scrap") == 40 and shop.input.room("metal_scrap") == 4, "a bake shop's 40 scrap: room for 40, or for 4 metal")
	shop.receive("metal_scrap", 2, 1.0)
	check(w.levels.waiting_on(baker) == {"scrap": 20} and shop.input.room("scrap") == 20 and shop.input.room("metal_scrap") == 2, "two metal in: 20 scrap to go, or 2 more metal")
	shop.receive("scrap", 15, 1.0)
	check(w.levels.waiting_on(baker) == {"scrap": 5} and shop.input.room("metal_scrap") == 1, "and 15 scrap: the two mix")
	shop.receive("metal_scrap", 1, 1.0)
	w.levels.step(1.0)
	check(shop.level == 2 and shop.input.count("metal_scrap") == 0 and shop.input.count("scrap") == 5, "the pieces are used first, and the raw scrap over is kept")
	var stall := Catalog.machine("thrift_stall")
	check(stall.level_scrap == "fabric_scrap" and Catalog.machine("tent").level_scrap == "wood_scrap" and Catalog.machine("electronics_bench").level_scrap == "electronic_scrap" and Catalog.machine("water_stand").level_scrap == "plastic_scrap" and Catalog.machine("bakery").level_scrap == "metal_scrap", "each trade its own kind")


func test_raw_scrap_goes_only_to_the_depot_where_there_is_one() -> void:
	var w := World.new()
	var attendant := w.add_bottle_depot(Vector2.ZERO, Vector2(0, 1), 100.0)
	var line := w.machine_of(attendant)
	var baker := w.machine_of(w.add_vendor("bakery", Vector2(20, 0), 100.0))
	w.add_bin("garbage", Vector2(10, 5))
	w.levels.step(1.0)  # (its wallet holds level 2's price: it wants forty scrap, or four metal)
	var runner := w.add_runner(Vector2(10, 0), 5.0)
	var asked := FreightBoard.read(w, runner, runner.zone, runner.zone).requests
	check(asked.get("scrap", []).any(func(r): return r.dest == baker), "with no sorting line at work, a shop asks for raw scrap")
	Fixtures.raise(line)
	w.levels.step(1.0)
	asked = FreightBoard.read(w, runner, runner.zone, runner.zone).requests
	var raw: Array = asked.get("scrap", []).map(func(r): return r.dest)
	check(line in raw and not baker in raw, "with the depot's line at work it takes the raw scrap, and the shop is not asked to be fed any: %s" % [raw.map(func(m): return m.kind)])
	check(asked.get("metal_scrap", []).any(func(r): return r.dest == baker), "the shop asks for the sorted kind instead, from the depot's shelf")
	line.working = false
	asked = FreightBoard.read(w, runner, runner.zone, runner.zone).requests
	check(asked.get("scrap", []).any(func(r): return r.dest == baker), "and when the line stops, the shop asks for raw scrap again")


func test_a_runner_brings_a_level_its_sorted_scrap_first() -> void:
	var w := World.new()
	var attendant := w.add_bottle_depot(Vector2.ZERO, Vector2(0, 1), 100.0)
	var line := w.machine_of(attendant)
	Fixtures.raise(line)
	line.output.add("metal_scrap", 4)
	line.input.counts["scrap"] = line.input.caps["scrap"]  # (fed: it would come first, being what it lives on)
	line.refresh()
	var baker := w.add_vendor("bakery", Vector2(20, 0), 100.0)
	w.add_bin("garbage", Vector2(10, 5))
	w.levels.step(1.0)
	var runner := w.add_runner(Vector2(10, 0), 5.0)
	for d in w.drones:
		d.bars = Fixtures.bars(1.0, 1.0, 1.0)
	var job := w.logistics.hauling.haul_job(runner)
	check(job.get("item") == "metal_scrap" and job.dest == w.machine_of(baker) and job.qty == 4, "four pieces off the line's shelf, over forty scrap from the bin: %s" % [job.get("item")])


func test_the_prices_follow_from_the_scrap() -> void:
	var scrap := Catalog.base_price("scrap")
	var piece := Catalog.base_price("metal_scrap")
	check(is_equal_approx(piece, float(Catalog.SORTED.size()) * scrap * Pricing.MARKUP * Pricing.MARKUP) and Catalog.SORTED.all(func(k): return is_equal_approx(piece, Catalog.base_price(k))), "a sorted piece costs a scrap for each kind there is (five), carried in and sorted at 30%% each: $%.2f" % piece)
