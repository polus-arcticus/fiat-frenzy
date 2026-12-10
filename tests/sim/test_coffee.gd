## Sim tests: coffee (2026-12-09): a crop like the others (a garden, a farm, a gardener on the tent screen), and the water stand's
## level 3, a coffee stand that makes coffee of water and a garden's beans.
extends TestCase


func test_coffee_is_a_crop_with_a_garden_a_farm_and_a_gardener() -> void:
	check(Crops.has("coffee_beans") and Crops.of("coffee_beans").stages.size() == 5 and Crops.seconds("coffee_beans") == 4.0 * Clock.DAY_SECONDS, "coffee beans are a crop of five stages over four days")
	var garden := Catalog.machine("coffee_beans_garden")
	check(garden.garden and garden.item == "coffee_beans" and garden.name == "Coffee garden" and garden.boost.get("leftovers") == 6, "a coffee garden is a victory garden, taking six compost for one more")
	check(Catalog.machine("coffee_beans_farm").name == "Coffee farm" and Catalog.machine("coffee_beans_farm").rate == 0.25, "and a coffee farm gives half a fast crop's a minute")
	check(Workers.row("coffee_beans_gardener").crop == "coffee_beans" and not "coffee_beans_gardener" in Workers.default_roles(), "a coffee gardener is chosen, like the others")
	check(OsmFarms.crop_of("field", {"crop": "coffee"}) == "coffee_beans", "and a field the map says is coffee grows it")
	var w := World.new()
	var g := w.machine_of(w.add_garden("coffee_beans", Vector2.ZERO))
	check(g.kind == "coffee_beans_garden" and g.item == "coffee_beans" and g.plots == 1, "a garden is put up, one plot")


func test_the_water_stand_opens_coffee_at_level_three() -> void:
	var def := Catalog.machine("water_stand")
	check(def.all_products() == ["cup_of_water", "lemonade", "coffee"] and def.ladder.top() == 3, "a water stand makes water, lemonade and, at level 3, coffee")
	check(def.recipe_of("coffee").inputs == {"water": 4, "coffee_beans": 1} and def.products["coffee"].makes == 4, "four cups of coffee from four of water and a handful of beans")
	var w := World.new()
	var stand := w.machine_of(w.add_vendor("water_stand", Vector2.ZERO, 20.0))
	Fixtures.raise(stand, 3)
	check(stand.display_name() == "Coffee stand" and stand.look() == "coffee_stop" and stand.make("coffee") and stand.recipe == {"water": 4, "coffee_beans": 1}, "level 3 is a coffee stand")
	check(Lockers.of(stand).map(func(c): return c.item) == ["water", "coffee_beans", "coffee"], "with a locker for each: water and beans in, coffee out")
