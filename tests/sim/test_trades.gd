## Sim tests: the trades as data (Catalog: each business, its Ladder and what its levels open) and a grown atom's balance (see
## Atom). The rule that climbs them is test_levels'. Every test that moves money checks that it is all accounted for.
extends TestCase

const TOWN := ["bakery", "water_stand", "tent", "scrap_camp", "thrift_stall", "electronics_bench"]  # (what a grown atom has)
const LEVELLED := TOWN + ["grain_farm", "cotton_farm"]  # (the electronics bench's levels open chips and phones)


func test_every_trade_s_levels_are_sound_data() -> void:
	for id in LEVELLED + ["bike_shop", "skate_shop"]:
		var d := Catalog.machine(id)
		check(d.trade != "" and Catalog.item(d.item) != null and not Catalog.footprint_of(id).is_empty(), "%s is in a trade, makes a known item and has a footprint" % id)
		check((d.ladder.top() > 1) == (id in LEVELLED), "%s: %d levels" % [id, d.ladder.top()])
		var opened := d.ladder.opened(d.ladder.top())
		opened.sort()
		var made: Array = d.products.keys()
		made.sort()
		check(opened == made, "%s: its levels open exactly the products it has recipes for (%s)" % [id, made])
		for level in range(2, d.ladder.top() + 1):
			var row := d.ladder.rows[level - 1]
			check(row.name != "" and not row.materials.is_empty() and row.materials.keys().all(func(g): return Catalog.item(g) != null),
				"%s level %d has a name and asks for known materials (%s)" % [id, level, row.materials])
		for product in made:
			var recipe := d.recipe_of(product)
			check(Catalog.item(product) != null and recipe.inputs.keys().all(func(i): return Catalog.item(i) != null), "%s: %s is made of known goods" % [id, product])
		if not d.inputs.is_empty():
			var salvaged := Catalog.scavenged_goods()
			check(d.inputs.keys().all(func(i): return i in salvaged), "%s: level 1 makes its wares of what is salvaged from the bins (%s)" % [id, d.inputs])
		for ware in d.wares:  # (and what else it sells: the tent city's tents and barrel fires)
			check(Catalog.class_of(ware) in ["food", "drink"] or d.wares[ware].has("scrap"), "%s: its %s is made from scrap (%s)" % [id, ware, d.wares[ware]])
	var w := World.new()
	w.add_bottle_depot(Vector2(20, 0))
	check(w.bottle_depots[0].trade == "money" and w.bottle_depots[0].display_name() == "Recycling center", "the bottle depot is premises too, in its own trade")


func test_each_level_costs_ten_times_the_one_before() -> void:
	check(Ladder.price(1) == 0.0 and Ladder.price(2) == 50.0 and Ladder.price(3) == 500.0 and Ladder.price(4) == 5000.0, "levels 2, 3, 4 cost $50, $500, $5,000")


func test_a_grown_atom_as_it_is_found_and_funded() -> void:
	var w := World.new()
	Fixtures.grown_atom(w, "block")
	var vendors := w.zones.drones_in("block").filter(func(d): return d.kind == "vendor")
	var kinds := vendors.map(func(d): return w.machine_of(d).kind)
	check(kinds.size() == 6 and TOWN.all(func(k): return k in kinds), "an atom grown through its founders: %s" % [kinds])
	check(vendors.all(func(d): return d.wallet == 0.0 and w.machine_of(d).working == (w.machine_of(d).shelter != null)), "as it is found: every stand wrecked but the tent city, every owner broke")
	check(w.bottle_depots.size() == 1 and w.zones.runners_in("block").size() == 1 and w.zones.drones_in("block").size() == Atom.size(), "with the bottle depot, a runner, and nobody without a trade")
	var bins := w.zones.bins_in("block").map(func(b): return b.kind)
	var own := WasteBin.station_kinds() + ["fountain"]
	check(own.all(func(k): return k in bins), "and its own bins, a station and the fountain, besides the camps' scrap piles (%s)" % [bins])
	check(Fixtures.accounted(w), "the books balance")
	w.begin_play()
	Fixtures.fund(w, "block")
	check(vendors.all(func(d): return w.machine_of(d).working or w.needs.demands(d).has("repair")), "funded once, every owner with a wrecked stand can repair it")
	check(vendors.all(func(d): return w.levels.savings_needed(d) == 0.0 or d.wallet - (0.0 if w.machine_of(d).working else w.machine_of(d).repair_cost) < w.levels.savings_needed(d)), "and none has a level's price over its repair: that takes more of the hero's money")
	check(Fixtures.accounted(w), "and the hero's money is counted as printed")


## The balance point, over a season: a grown atom, funded once, run on its own in summary (as a block the hero is not in)
## for 120 days. Nobody goes to the medical tent, it keeps trading and taking its bottles in, and its takings save up the first
## level at most ($50: a wallet is the business's account, README Levels); level 3's $500 is for the hero's money (tools/epoch.gd
## prints the same).
func test_slow_a_season_of_a_grown_atom() -> void:
	var w := World.new()
	Fixtures.grown_atom(w, "block")
	w.begin_play()
	Fixtures.fund(w, "block")
	Fixtures.hero_elsewhere(w)
	var leaks := 0
	var worst := 1 << 30
	for day in 120:
		var before := Fixtures.sold(w, "block")
		for s in int(Clock.DAY_SECONDS):
			w.tick(1.0)
		if not Fixtures.accounted(w):
			leaks += 1
		worst = mini(worst, Fixtures.sold(w, "block") - before)
	var down := w.events.filter(func(e): return "collapsed" in e).size()
	var depot: BottleDepot = w.bottle_depots[0]
	check(down == 0, "120 days on its own and nobody goes to the medical tent (%d collapses)" % down)
	check(worst >= 25, "it sells at least 25 things every day (the worst day: %d)" % worst)
	check(depot.taken_in > 0, "its people took %d bottles in, for $%.2f" % [depot.taken_in, depot.paid_out])
	var up: Array = w.zones.machines_in("block").filter(func(m): return m.level > 1).map(func(m): return "%s %d" % [m.kind, m.level])
	check(w.zones.machines_in("block").all(func(m): return m.level <= 2),
		"and left alone, a business may save up level 2 on its takings, but no further: that is for the hero's money (%s)" % [up])
	check(leaks == 0, "and the money is accounted for every day")


func test_a_trade_is_one_row_whose_sections_each_space_reads() -> void:
	var seen := {}
	for r in Trades.ROWS:
		check(not seen.has(r.role), "%s is one row, not two" % r.role)
		seen[r.role] = true
		var look: Dictionary = r.get("look", {})
		check(look.is_empty() or (look.has("outfit") and look.has("item") and RoleLooks.colour(r.role) != Color(0.55, 0.55, 0.55)),
			"%s: a look is an outfit, a badge item and a colour (its own, or its item's)" % r.role)
		check(look.is_empty() or Outfits.TABLE.has(look.outfit), "%s: its outfit (%s) is one the people can wear" % [r.role, look.get("outfit", "")])
		check(not r.has("names") or (r.names as Array).all(func(n): return n.size() == 2 and str(n[0]) != "" and str(n[1]) != ""), "%s: each surname says what it was" % r.role)
	for row in Workers.TABLE:
		var r := Trades.of(row.role)
		check(row.group in Workers.GROUPS.map(func(g): return g.id) and row.title != "" and row.brings != "", "%s is offered under a heading, with a title and what it brings" % row.role)
		check(r.has("look") and r.has("work"), "and is dressed and badged: %s" % row.role)
	check(Workers.default_roles().size() > 0 and Workers.row("bakery").title == "Baker" and Names.meaning("Anna Becker").begins_with("Becker is"), "the old tables answer as they did")
