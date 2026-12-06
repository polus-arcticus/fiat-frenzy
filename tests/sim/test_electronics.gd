## Sim tests: the electronics trade (Catalog "electronics_bench"): batteries, then chips, then cellphones, each of more scrap.
## Prices are the scrap's, built up 30% a step (Pricing.MARKUP). (No level asks for a battery.)
extends TestCase


func test_the_bench_builds_up_from_scrap_and_prices_follow() -> void:
	var def := Catalog.machine("electronics_bench")
	check(def.item == "battery" and def.inputs == {"scrap": 10} and def.all_products() == ["battery", "flashlight", "chip", "cellphone", "solar_panel"], "a bench makes batteries of ten scrap, and at its levels flashlights, chips, cellphones and solar panels")
	check(def.recipe_of("flashlight").inputs == {"scrap": 20}, "a flashlight of twenty scrap")
	check(def.recipe_of("chip").inputs == {"scrap": 40} and def.recipe_of("cellphone").inputs == {"scrap": 100}, "a chip of forty, a phone of a hundred")
	var scrap := Catalog.base_price("scrap")
	for pair in [["battery", 10], ["flashlight", 20], ["chip", 40], ["cellphone", 100], ["solar_panel", 160]]:
		check(is_equal_approx(Catalog.base_price(pair[0]), pair[1] * scrap * Pricing.MARKUP * Pricing.MARKUP), "%s is %d scrap, carried and made up at 30%% a step: $%.2f" % [pair[0], pair[1], Catalog.base_price(pair[0])])
	check(Catalog.base_price("battery") < Catalog.base_price("flashlight") and Catalog.base_price("flashlight") < Catalog.base_price("chip") and Catalog.base_price("chip") < Catalog.base_price("cellphone"), "each tier dearer than the last")


func test_the_bench_climbs_to_flashlights_chips_and_phones() -> void:
	var w := World.new()
	var bench := w.machine_of(w.add_vendor("electronics_bench", Vector2.ZERO, 20.0))
	check(bench.item == "battery" and bench.products() == ["battery"], "it starts making batteries, and that is all")
	Fixtures.raise(bench, 2)
	check(bench.display_name() == "Flashlight workshop" and bench.products() == ["battery", "flashlight"] and bench.make("flashlight") and bench.recipe == {"scrap": 20}, "level 2 is a flashlight workshop, of twenty scrap")
	Fixtures.raise(bench, 3)
	check(bench.display_name() == "Chip workshop" and bench.make("chip") and bench.recipe == {"scrap": 40}, "level 3 a chip workshop, of forty")
	Fixtures.raise(bench, 4)
	check(bench.display_name() == "Phone workshop" and bench.products() == ["battery", "flashlight", "chip", "cellphone"] and bench.make("cellphone") and bench.recipe == {"scrap": 100}, "level 4 a phone workshop, of a hundred")


func test_no_level_asks_for_a_battery() -> void:
	var asking := []
	for kind in ["bakery", "water_stand", "tent", "scrap_camp", "thrift_stall", "recycling_center", "electronics_bench"]:
		for level in range(2, Catalog.machine(kind).ladder.top() + 1):
			if Catalog.machine(kind).ladder.next(level - 1).materials.has("battery"):
				asking.append(kind)
	check(asking.is_empty(), "no trade's level waits on the electronics bench: %s" % [asking])
