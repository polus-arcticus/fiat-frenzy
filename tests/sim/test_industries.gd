## Sim tests: the second industries (2026-12-09): a smithy (copper, wire, steel, magnets), a refining still (fuel), a fertilizer
## works, and the scrap mechanic's motors and engines, each made of the miners' ores or, where there is a sorting line, of sorted
## scrap and the town's own leftovers and bottles (MachineDef.alt, Machine.working_recipe).
extends TestCase


func _make(kind: String) -> Machine:
	var w := World.new()
	var m := w.machine_of(w.add_vendor(kind, Vector2.ZERO, 50.0))
	m.input.counts.clear()
	m.output.counts.clear()
	return m


func test_a_craft_is_made_of_its_inputs_or_failing_them_of_the_alternative() -> void:
	var m := _make("metal_smith")
	check(m.recipe == {"copper_ore": 1} and m.alts() == [{"metal_scrap": 2}] and m.input.caps.has("copper_ore") and m.input.caps.has("metal_scrap"), "copper is a copper ore, or two metal scrap, and it holds a store of each")
	check(not m.making(), "with neither it makes nothing")
	m.input.add("metal_scrap", 1)
	check(not m.making(), "nor with one piece of scrap, a craft being two")
	m.input.add("metal_scrap", 3)
	m.craft()
	m.craft()
	check(m.stock() == 2 and m.input.count("metal_scrap") == 0 and m.input.count("copper_ore") == 0, "four metal scrap make two copper")
	m.input.add("copper_ore", 1)
	m.input.add("metal_scrap", 2)
	m.craft()
	check(m.stock() == 3 and m.input.count("copper_ore") == 0 and m.input.count("metal_scrap") == 2, "with both, the ore goes first and the scrap is kept")
	var drawn := _make("metal_smith")
	Fixtures.raise(drawn, 3)
	check(drawn.make("steel") and drawn.recipe == {"iron_ore": 2, "coal": 1} and drawn.alts() == [{"metal_scrap": 4, "coal": 1}], "steel is two iron ore and a coal, or four metal scrap and a coal")
	drawn.input.add("metal_scrap", 4)
	check(not drawn.making(), "the coal is wanted either way")
	drawn.input.add("coal", 1)
	check(drawn.making(), "and with it, scrap makes steel")


func test_fifty_scrap_become_about_ten_metal_and_five_copper() -> void:
	var w := World.new()
	var line := w.machine_of(w.add_bottle_depot(Vector2.ZERO, Vector2(0, 1), 100.0))
	Fixtures.raise(line)
	line.input.add("scrap", 40)
	for i in 1200:
		line.step(1.0)
	line.input.add("scrap", 10)
	for i in 600:
		line.step(1.0)
	var metal := line.output.count("metal_scrap")
	check(Catalog.SORTED.size() == 5 and metal >= 2 and metal <= 20, "fifty scrap sort into about ten pieces of metal (%d)" % metal)
	var smith := _make("metal_smith")
	smith.input.add("metal_scrap", 10)
	for k in 5:
		smith.craft()
	check(smith.stock() == 5 and smith.input.count("metal_scrap") == 0, "and ten metal scrap make five copper")


func test_haulers_bring_a_smithy_ore_and_sorted_metal_but_no_raw_scrap_where_there_is_a_depot() -> void:
	var w := World.new()
	var line := w.machine_of(w.add_bottle_depot(Vector2.ZERO, Vector2(0, 1), 100.0))
	Fixtures.raise(line)
	line.output.add("metal_scrap", 6)
	var smith := w.machine_of(w.add_vendor("metal_smith", Vector2(20, 0), 100.0))
	smith.input.counts.clear()
	smith.refresh()
	w.add_bin("garbage", Vector2(10, 5))
	w.levels.step(1.0)
	var runner := w.add_runner(Vector2(10, 0), 5.0)
	var asked := FreightBoard.read(w, runner, runner.zone, runner.zone).requests
	check(asked.get("copper_ore", []).any(func(r): return r.dest == smith) and asked.get("metal_scrap", []).any(func(r): return r.dest == smith), "the smithy asks for its ore and for sorted metal, either one")
	check(not asked.get("scrap", []).any(func(r): return r.dest == smith), "and for no raw scrap, which goes to the depot's line")


func test_the_still_and_the_fertilizer_works_take_a_town_s_own_waste() -> void:
	var still := _make("refining_still")
	check(still.recipe == {"crude_oil": 1} and still.alts() == [{"recyclables": 10}], "fuel is a crude oil, or ten bottles")
	still.input.add("recyclables", 20)
	still.craft()
	still.craft()
	check(still.stock() == 2 and still.input.count("recyclables") == 0, "twenty bottles make two fuel")
	var works := _make("fertilizer_works")
	check(works.recipe == {"potash": 1, "phosphate": 1} and works.alts() == [{"compost": 2}, {"leftovers": 10}], "fertilizer is a potash and a phosphate, or ten leftovers")
	works.input.add("compost", 2)
	works.craft()
	check(works.stock() == 1 and works.input.count("compost") == 0, "two compost make one fertilizer")
	works.output.counts.clear()
	works.input.add("leftovers", 10)
	works.craft()
	check(works.stock() == 1 and works.input.count("leftovers") == 0, "ten organics collapse into one fertilizer")
	works.output.counts.clear()
	works.input.add("potash", 1)
	works.craft()
	check(works.stock() == 0, "a potash alone is not enough")
	works.input.add("phosphate", 1)
	works.craft()
	check(works.stock() == 1, "with a phosphate it is")


func test_every_input_stream_has_its_own_locker_and_line() -> void:
	var cases := {"metal_smith": ["copper_ore", "metal_scrap", "copper"], "fertilizer_works": ["potash", "phosphate", "compost", "leftovers", "fertilizer"],
		"refining_still": ["crude_oil", "recyclables", "fuel"]}
	for kind in cases:
		var m := _make(kind)
		var found := Lockers.of(m)
		check(found.map(func(c): return c.item) == cases[kind] and found.slice(0, -1).all(func(c): return not c.out) and found[-1].out, "%s: a locker in for each input, one out" % kind)
		var spots := found.map(func(c): return c.at)
		check(spots.size() == (spots.duplicate().filter(func(a): return spots.count(a) == 1)).size(), "%s: no two on one spot" % kind)
		check(found.all(func(c): return not Lockers.for_raw(m, c.item).is_empty() or c.out), "%s: each input is found by its own raw" % kind)
	var smith := _make("metal_smith")
	Fixtures.raise(smith, 3)
	smith.make("steel")
	check(Lockers.of(smith).map(func(c): return c.item) == ["iron_ore", "coal", "metal_scrap", "steel"], "steel's three streams are three lockers: iron ore, coal and scrap")
	for look in ["wire_works", "steelworks", "magnet_works", "motor_workshop", "engine_workshop", "trailer_workshop", "carpenter_bench"]:
		check(Lockers.LOOKS.has(look), "%s has lockers" % look)


func test_fertilizer_feeds_gardens_and_farms_further_than_compost() -> void:
	var w := World.new()
	for kind in ["grain_garden", "fruit_farm"]:
		var g := w.machine_of(w.add_vendor(kind, Vector2.ZERO, 50.0))
		check(g.input.caps.has("fertilizer") and g.def().boost.has("fertilizer"), "%s takes fertilizer into store" % kind)
		g.output.counts.clear()
		g.input.counts.clear()
		g.input.add("fertilizer", 1)
		g._compost()
		check(g.stock() == Catalog.FERTILIZER_YIELD and g.input.count("fertilizer") == 0, "%s: one fertilizer is %d of the crop on the shelf" % [kind, Catalog.FERTILIZER_YIELD])
	var grain := w.machine_of(w.add_vendor("grain_garden", Vector2.ZERO, 50.0))
	grain.output.counts.clear()
	grain.input.counts.clear()
	grain.input.add("leftovers", 6)
	grain._compost()
	check(grain.stock() == 2 and Catalog.FERTILIZER_YIELD > 2, "six leftovers as compost make two grain, but as fertilizer four")


func test_the_chain_to_motors_and_engines_and_what_each_costs() -> void:
	var smith := Catalog.machine("metal_smith")
	check(smith.all_products() == ["copper", "copper_wire", "steel", "magnet"] and smith.ladder.top() == 4, "the smithy makes copper, then wire, steel and magnets at its levels")
	check(smith.recipe_of("copper_wire").inputs == {"copper": 1} and smith.recipe_of("magnet").inputs == {"rare_earth": 2}, "wire of copper, magnets of rare earth")
	var camp := Catalog.machine("scrap_camp")
	check(camp.ladder.top() == 4 and camp.ladder.at(3, "name") == "Motor workshop" and camp.ladder.at(4, "name") == "Engine workshop", "the scrap mechanic climbs past his bikes to motors and engines")
	check(camp.recipe_of("motor").inputs == {"copper_wire": 4, "magnet": 2} and camp.recipe_of("engine").inputs == {"steel": 4, "fuel": 2, "copper_wire": 2}, "a motor of wire and magnets, an engine of steel, fuel and wire")
	check(camp.all_products().slice(0, 2) == ["old_skateboard", "old_bike"] and Catalog.item("old_bike").price == 60.0, "and his bikes are as they were")
	var up := func(a: String, b: String): return Catalog.base_price(a) < Catalog.base_price(b)
	check(up.call("copper_ore", "copper") and up.call("copper", "copper_wire") and up.call("coal", "steel") and up.call("rare_earth", "magnet") and up.call("copper_wire", "motor") and up.call("steel", "engine") and up.call("crude_oil", "fuel"), "every step is dearer than what it was made of")
	check(is_equal_approx(Catalog.base_price("copper"), Catalog.base_price("copper_ore") * Pricing.MARKUP * Pricing.MARKUP) and is_equal_approx(Catalog.base_price("fertilizer"), (Catalog.base_price("potash") + Catalog.base_price("phosphate")) * Pricing.MARKUP * Pricing.MARKUP), "each is its inputs built up 30% a step")
	for role in ["metal_smith", "refining_still", "fertilizer_works"]:
		check(Workers.row(role).get("chosen", false) and not role in Workers.default_roles() and Catalog.machine(role).trade != "", "%s is a chosen trade, in no atom grown unchosen" % role)
