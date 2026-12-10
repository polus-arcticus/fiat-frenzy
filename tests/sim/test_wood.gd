## Sim tests: wood (2026-12-09): the sorting line's fourth kind, the tree garden's willow coppice, and the carpenter's bench, which
## makes planks and (at level 2, of a tree garden's wood) bike trailers. Prices are built up 30% a step (Pricing.MARKUP).
extends TestCase


func test_wood_scrap_is_the_sorting_lines_fourth_kind() -> void:
	check(Catalog.SORTED == ["metal_scrap", "fabric_scrap", "electronic_scrap", "wood_scrap", "plastic_scrap"], "the line sorts metal, fabric, electronic, wood and plastic scrap")
	check(Catalog.item("wood_scrap").cls == "material", "wood scrap is a material")
	var w := World.new()
	var line := w.machine_of(w.add_bottle_depot(Vector2.ZERO, Vector2(0, 1), 100.0))
	Fixtures.raise(line)
	line.input.add("scrap", 40)
	for i in 1600:
		line.step(1.0)
	check(line.output.count("wood_scrap") > 3, "and some of what it sorts comes out wood (%d of 40)" % line.output.count("wood_scrap"))


func test_a_tree_garden_grows_willow_coppice_like_any_garden() -> void:
	var def := Catalog.machine("wood_garden")
	check(def.garden and def.item == "wood" and def.name == "Tree garden" and def.boost.get("leftovers") == 6, "a tree garden is a victory garden of wood, taking six compost for one more")
	check(Crops.has("wood") and Crops.of("wood").stages.size() == 6 and Crops.seconds("wood") == 4.0 * Clock.DAY_SECONDS, "its crop is a coppice round of six stages over four days")
	check(Trades.of("wood_gardener").work.farm and Workers.row("wood_gardener").crop == "wood", "a tree gardener is chosen on the tent screen, for ground like any gardener's")
	check(not "wood_gardener" in Workers.default_roles() and not "carpenter_bench" in Workers.default_roles(), "and neither they nor the carpenter are in an atom grown unchosen")
	var w := World.new()
	var gardener := w.add_garden("wood", Vector2.ZERO)
	var g := w.machine_of(gardener)
	check(g.kind == "wood_garden" and g.item == "wood" and g.plots == 1, "a garden is put up, one small plot")
	check(Catalog.base_price("wood") > Catalog.base_price("grain"), "wood costs more than grain, being slower")


func test_a_carpenters_bench_makes_planks_then_trailers() -> void:
	var def := Catalog.machine("carpenter_bench")
	check(def.item == "plank" and def.inputs == {"scrap": 6} and def.all_products() == ["plank", "trailer"], "a bench makes planks of scrap, and at level 2 trailers")
	check(def.recipe_of("trailer").inputs == {"scrap": 10, "wood": 4}, "a trailer takes scrap and a tree garden's wood")
	var scrap := Catalog.base_price("scrap")
	check(is_equal_approx(Catalog.base_price("plank"), 6.0 * scrap * Pricing.MARKUP * Pricing.MARKUP), "a plank is six scrap, carried and made up at 30% a step")
	var trailer := (10.0 * scrap + 4.0 * Catalog.base_price("wood")) * Pricing.MARKUP * Pricing.MARKUP
	check(is_equal_approx(Catalog.base_price("trailer"), trailer) and Catalog.base_price("trailer") > Catalog.base_price("plank"), "a trailer is its scrap and wood so built up: $%.2f" % trailer)
	var w := World.new()
	var bench := w.machine_of(w.add_vendor("carpenter_bench", Vector2.ZERO, 20.0))
	check(bench.item == "plank" and bench.products() == ["plank"], "it starts making planks, and that is all")
	Fixtures.raise(bench, 2)
	check(bench.display_name() == "Trailer workshop" and bench.make("trailer") and bench.recipe == {"scrap": 10, "wood": 4}, "level 2 is a trailer workshop")


func test_a_carpenter_makes_of_sorted_wood_while_a_sorting_line_works_near() -> void:
	var w := World.new()
	var attendant := w.add_bottle_depot(Vector2(0, 0), Vector2(0, 1), 100.0)
	var line := w.machine_of(attendant)
	var bench := w.machine_of(w.add_vendor("carpenter_bench", Vector2(30, 0), 20.0))
	w.levels.step(1.0)
	check(not bench.sorted and bench.recipe == {"scrap": 6}, "with no sorting line at work, a plank is six scrap")
	Fixtures.raise(line)
	w.levels.step(1.0)
	check(bench.sorted and bench.recipe == {"wood_scrap": 2}, "with one near, two wood scrap")
	check(bench.def().level_scrap == "wood_scrap" and Catalog.machine("tent").level_scrap == "wood_scrap", "the bench's levels and the hostel's count wood scrap")


func test_plastic_scrap_is_the_water_stands_and_the_depot_has_a_locker_for_each_sort() -> void:
	check(Catalog.SORTED.has("plastic_scrap") and Catalog.machine("water_stand").level_scrap == "plastic_scrap", "plastic scrap is sorted, and a water stand's levels count it")
	var w := World.new()
	var line := w.machine_of(w.add_bottle_depot(Vector2.ZERO, Vector2(0, 1), 100.0))
	check(Lockers.of(line).is_empty(), "before its level the kiosk has no lockers")
	Fixtures.raise(line)
	var found := Lockers.of(line)
	check(found.size() == 1 + Catalog.SORTED.size() and not found[0].out and found[0].item == "scrap", "at its level, a locker for the raw scrap in...")
	check(found.slice(1).all(func(c): return c.out) and found.slice(1).map(func(c): return c.item) == Catalog.SORTED, "...and one out for each sort")
	check(Lockers.output_of(line, "plastic_scrap").item == "plastic_scrap" and Lockers.output_of(line, "wood_scrap").item == "wood_scrap", "each found by its sort")
	var stores := Lockers.new().setup(line)
	line.output.add("plastic_scrap", 3)
	stores.show_now()
	check(stores.shows("plastic_scrap") and not stores.shows("metal_scrap"), "and each shows its own")
	stores.free()
	var stand := Node3D.new()
	var kit := Kit.new(stand)
	Stands.build(kit, "carpenter_bench")
	check(kit.bake("Stand") != null and Stands.TRADES.carpenter_bench.words == "TIMBER", "the carpenter's bench has a stand of its own")
	stand.free()
