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
	check(Catalog.SORTED.all(func(k): return line.output.count(k) > 3), "of all three kinds, at random: %s" % [Catalog.SORTED.map(func(k): return line.output.count(k))])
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
	check(camp.sorted and camp.recipe == {"metal_scrap": 1}, "and a board a piece of metal")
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


func test_the_prices_follow_from_the_scrap() -> void:
	var scrap := Catalog.base_price("scrap")
	var piece := Catalog.base_price("metal_scrap")
	check(is_equal_approx(piece, 3.0 * scrap * Pricing.MARKUP * Pricing.MARKUP) and is_equal_approx(piece, Catalog.base_price("fabric_scrap")) and is_equal_approx(piece, Catalog.base_price("electronic_scrap")), "a sorted piece costs three scrap, carried in and sorted at 30% each: $%.2f" % piece)
