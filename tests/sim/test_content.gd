## Sim tests: the content tables hold together, so that a new item, crop, ore or tier is added in its table and nothing else.
## Every made thing has a price; every made thing is taken by someone, or is on the known list of those still waiting for a
## buyer; every item draws (ItemLooks, ItemIcon, a stand's lockers), whether it has a look of its own or not.
extends TestCase

## Made, and not yet taken by any trade, craft or person (README: the trade table). A new one here is a dead end to look at.
const UNCONSUMED := ["chip", "plank", "trailer", "motor", "engine"]


## Made, and priced by their stand rather than up from their inputs: the drinks (Pricing), and a tent city's bed (rent).
const STAND_PRICED := ["cup_of_water", "lemonade", "coffee", "bed"]


func test_every_made_thing_has_a_price() -> void:
	var free := []
	for m in Catalog.all_machines():
		for product in m.all_products():
			if Catalog.base_price(product) <= 0.0 and not product in STAND_PRICED:
				free.append(product)
	check(free.is_empty(), "everything a business makes costs something (but what its stand prices): %s" % [free])


## Everything that takes an item: a business's inputs (and their alternatives), its sorted stand-ins, its boosts, its levels'
## materials and the sorted kind they take for scrap; a runner's rig; the hero's crafts; and a person who eats, drinks, wears,
## rides, carries or puts it down.
func _taken() -> Dictionary:
	var out := {}
	for m in Catalog.all_machines():
		for product in m.all_products():
			var recipe: Dictionary = m.recipe_of(product)
			for need in [recipe.inputs] + Array(recipe.get("alts", [])):
				for raw in need:
					out[raw] = true
		for alt in m.alts:
			for raw in alt:
				out[raw] = true
		for product in m.sorted:
			for raw in m.sorted[product]:
				out[raw] = true
		for raw in m.boost:
			out[raw] = true
		if m.level_scrap != "":
			out[m.level_scrap] = true
		for row in m.ladder.rows:
			for raw in row.materials:
				out[raw] = true
	for row in Runner.LADDER.rows:
		for raw in row.materials:
			out[raw] = true
	for made in Crafting.RECIPES:
		for part in Crafting.RECIPES[made]:
			out[part] = true
	for d in Catalog.all_items():
		if d.consumable() or d.gear or d.placeable or d.scavenged or d.cls in ["light", "phone", "power", "warmth", "document"]:
			out[d.id] = true
	return out


func test_every_made_thing_is_taken_or_listed() -> void:
	var taken := _taken()
	var waiting := []
	for m in Catalog.all_machines():
		for product in m.all_products():
			if not taken.has(product) and not product in waiting:
				waiting.append(product)
	waiting.sort()
	var known := UNCONSUMED.duplicate()
	known.sort()
	check(waiting == known, "what is made and taken by nobody is the known list %s (found %s)" % [known, waiting])
	check(UNCONSUMED.all(func(id): return Catalog.knows(id)), "and the list names only real items")


func test_every_item_has_a_look() -> void:
	var grey := []
	for d in Catalog.all_items():
		if ItemLooks.tint(d.id) == ItemLooks.GREY:
			grey.append(d.id)
	check(grey.is_empty(), "every item is drawn in a colour of its own or its class's (grey: %s)" % [grey])
	var ores_and_crops := Catalog.MINES.keys() + Catalog.COMPOST.keys() + Catalog.SORTED
	check(ores_and_crops.all(func(id): return ItemLooks.TINTS.has(id)), "every ore, crop and sorted kind has its own colour")


func test_a_new_item_draws_without_a_look_of_its_own() -> void:
	var def := ItemDef.new("test_widget", "material", 3.0)
	Catalog.add_item(def)
	var maker := MachineDef.new("test_widget_bench", "Widget bench", "test_widget")
	maker.inputs = {"test_widget": 1, "scrap": 2}
	Catalog.add_machine(maker)
	check(ItemLooks.tint("test_widget") == ItemLooks.CLASS_TINTS.material and ItemLooks.sign("test_widget") == "test widget",
		"a new material is drawn in the materials' colour, and its sign is its name")
	check(ItemLooks.vessel_in("test_widget") == "crate" and ItemLooks.piece("test_widget") == "box", "kept in a crate, and stood on a shelf as a box")
	var icon := ItemIcon.new("test_widget")
	icon.size = Vector2(48, 48)
	check(icon.item == "test_widget", "its pictogram is made (a crate in its colour, drawn when shown)")
	icon.free()
	check(ItemLooks.tint("no_such_thing") == ItemLooks.GREY, "and an id nobody knows is grey, not an error")
	var w := World.new(false)
	var m := w.machine_of(w.add_stall("test_widget_bench", Vector2(0, 0), Vector2(0, 1), 5.0))
	check(m != null and m.item == "test_widget", "a stand can be put down to make it")
	Catalog.remove("test_widget")
	Catalog.remove("test_widget_bench")
