## Sim tests: the electronics trade (Catalog "electronics_bench"): batteries, then chips, then cellphones, each of more scrap, and
## every other trade's level 2 asking for a battery. Prices are the scrap's, built up 30% a step (Pricing.MARKUP).
extends TestCase


func test_the_bench_builds_up_from_scrap_and_prices_follow() -> void:
	var def := Catalog.machine("electronics_bench")
	check(def.item == "battery" and def.inputs == {"scrap": 10} and def.all_products() == ["battery", "chip", "cellphone"], "a bench makes batteries of ten scrap, and at its levels chips and cellphones")
	var chip: Dictionary = def.recipe_of("chip").inputs
	var phone: Dictionary = def.recipe_of("cellphone").inputs
	check(chip == {"scrap": 40} and phone == {"scrap": 100}, "of forty scrap, and of a hundred")
	var scrap := Catalog.base_price("scrap")
	for pair in [["battery", 10], ["chip", 40], ["cellphone", 100]]:
		check(is_equal_approx(Catalog.base_price(pair[0]), pair[1] * scrap * Pricing.MARKUP * Pricing.MARKUP), "%s is %d scrap, carried and made up at 30%% a step: $%.2f" % [pair[0], pair[1], Catalog.base_price(pair[0])])
	check(Catalog.base_price("battery") < Catalog.base_price("chip") and Catalog.base_price("chip") < Catalog.base_price("cellphone"), "each tier dearer than the last")


func test_the_bench_climbs_to_chips_and_phones() -> void:
	var w := World.new()
	var bench := w.machine_of(w.add_vendor("electronics_bench", Vector2.ZERO, 20.0))
	check(bench.item == "battery" and bench.products() == ["battery"], "it starts making batteries, and that is all")
	Fixtures.raise(bench, 2)
	check(bench.display_name() == "Chip workshop" and bench.products() == ["battery", "chip"] and bench.make("chip"), "level 2 is a chip workshop, which makes chips")
	check(bench.recipe == {"scrap": 40}, "of forty scrap")
	Fixtures.raise(bench, 3)
	check(bench.display_name() == "Phone workshop" and bench.products() == ["battery", "chip", "cellphone"] and bench.make("cellphone") and bench.recipe == {"scrap": 100}, "level 3 a phone workshop, of a hundred")


func test_a_level_two_asks_for_a_battery_and_waits_for_someone_who_makes_them() -> void:
	var w := World.new()
	var baker := w.add_vendor("bakery", Vector2.ZERO, 500.0)
	var shop := w.machine_of(baker)
	check(shop.def().ladder.next(1).materials.has("battery"), "a bake shop's level asks for a battery")
	w.levels.step(1.0)
	check(not shop.rank.ordered() and w.levels.missing_source(baker) == "battery", "with nobody near who makes them, nothing is paid toward it")
	var bench := w.machine_of(w.add_vendor("electronics_bench", Vector2(40, 0), 20.0))
	bench.working = false
	w.levels.step(1.0)
	check(not shop.rank.ordered(), "a wrecked bench does not count")
	bench.working = true
	w.levels.step(1.0)
	check(shop.rank.ordered() and shop.materials_wanted().has("battery"), "a working one near does, and the battery is on order")
	var trades := ["water_stand", "tent", "scrap_camp", "thrift_stall"].filter(func(k): return Catalog.machine(k).ladder.next(1).materials.has("battery"))
	check(trades.size() == 4, "and so is every other trade's level 2")
