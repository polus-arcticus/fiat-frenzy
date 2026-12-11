## The data: every kind of item and business, each defined once, with everything about it in one place
## (see ItemDef and MachineDef), so a fact like a price can only be set in one spot.
##
## The town's raw goods are what it throws away, salvaged from its bins (WasteBin): scrap from the garbage, recyclables from
## the recycling (worth a deposit at the bottle depot), leftovers from the organics, and water from the fountains (drunk as
## the stand's cups of water, or made into lemonade with a farm's fruit). Free to
## gather; a stall pays their price on delivery into the town's fund (Deposit.fund), and the runner's fee. Machines turn inputs
## into one output item. A machine's floor price is what its inputs cost it: the salvaged goods' price and the runner's fee,
## and whatever the seller charged for things bought from another business, like bread.
class_name Catalog
extends RefCounted

## What a miner digs, by resource: the pit's name, and what a unit is worth (raw goods are the only authored prices, so these
## are: the dear ones are scarce ones). The smithy, the refining still and the fertilizer works take them.
const MINES := {
	"iron_ore": {"name": "Iron pit", "price": 2.0},
	"copper_ore": {"name": "Copper pit", "price": 3.0},
	"coal": {"name": "Coal pit", "price": 2.5},
	"crude_oil": {"name": "Oil well", "price": 4.0},
	"rare_earth": {"name": "Rare earth pit", "price": 8.0},
	"potash": {"name": "Potash pit", "price": 2.5},
	"phosphate": {"name": "Phosphate pit", "price": 2.5},
}
## How many of a crop one fertilizer makes, put in a farm or garden's store as compost is (three leftovers a grain): it is made of
## two compost (six leftovers), so it goes twice as far.
const FERTILIZER_YIELD := 4
## How many of the compost (leftovers) make one more of a crop (MachineDef.boost), and so what a crop costs: strawberries, the
## top food, take four times grain's; trees and coffee, slow crops, twice.
const COMPOST := {"grain": 3, "cotton": 3, "fruit": 12, "wood": 6, "coffee_beans": 6}
## The crops with a long round (four days): a farm of one gives half as much a minute. And what a farm and a garden of a crop are
## called when it is not its item's name (a coppice farm, a tree garden, a coffee farm).
const SLOW_CROPS := ["wood", "coffee_beans"]
const CROP_NAMES := {"wood": "Coppice", "coffee_beans": "Coffee"}
const GARDEN_NAMES := {"wood": "Tree", "coffee_beans": "Coffee"}
## What the recycling center's sorting line makes of scrap: one piece of one of these, at random, for each raw scrap.
const SORTED := ["metal_scrap", "fabric_scrap", "electronic_scrap", "wood_scrap", "plastic_scrap"]

static var _items: Dictionary[String, ItemDef] = _build_items()
static var _machines: Dictionary[String, MachineDef] = _build_machines()
static var _top_tiers := {}  # cls -> top_tier, kept (cleared when an item is added or taken out)


static func _build_items() -> Dictionary[String, ItemDef]:
	var out: Dictionary[String, ItemDef] = {}
	var defs: Array[ItemDef] = [
		ItemDef.new("bottled_water", "drink", 0.5, 0.5),  # the hero's own to drink (Commerce.START_KIT): no stand sells it
		# Salvaged from the town's bins (WasteBin). Free to gather; what a stall pays for them on delivery (their price) goes
		# into the town's fund, the bottle depot's (Deposit.fund): the
		# town's waste is sold to its stalls, and the takings come back out as the deposit on its bottles.
		# **The raw goods' prices are the only ones authored: everything else is built on them, 30% a step (Pricing.MARKUP).**
		# From the bins they cost nothing to gather but a price into the town's fund, and the runner's 30% on top.
		ItemDef.new("scrap", "material", 0.1),  # from the garbage bins
		ItemDef.new("leftovers", "material", 0.4),  # from the organics bins: what the food stalls make bread of
		ItemDef.new("water", "material", 0.25),  # from the fountains: the water stand's
		ItemDef.new("recyclables", "material", 0.0),  # bottles, from the recycling bins: worth Deposit.DEPOSIT each at the recycling center
		# Scrap sorted at the recycling center (SORTED): no price of their own either, built on the scrap's (_build_machines).
		ItemDef.new("metal_scrap", "material", 0.0),       # the camp's boards and bikes
		ItemDef.new("fabric_scrap", "material", 0.0),      # the thrift stall's coats
		ItemDef.new("electronic_scrap", "material", 0.0),  # the electronics bench's batteries, chips and phones
		ItemDef.new("wood_scrap", "material", 0.0),        # the carpenter's planks and trailers, a camp's board decks, a hostel's timber
		ItemDef.new("plastic_scrap", "material", 0.0),     # the water stand's levels (cups, jugs and taps)
		# Grown from the ground: no price of their own. What a crop costs is what the compost that makes more of it costs,
		# delivered, and the gardener's 30% (see _build_machines: about $2).
		ItemDef.new("grain", "material", 0.0),   # a garden's or farm's (OsmFarms): grain loaves are made of it
		ItemDef.new("cotton", "material", 0.0),  # a farm's: the clothing shop's coats take it
		ItemDef.new("wood", "material", 0.0),    # a tree garden's willow coppice (Crops): what the carpenter's trailers are made of
		# The carpenter's bench's, of scrap or sorted wood scrap and a tree garden's wood: priced up from them (_build_machines).
		ItemDef.new("plank", "material", 0.0),    # tier 0 (nothing asks for one yet)
		ItemDef.new("trailer", "material", 0.0),  # tier 1: for a bike hauler to tow (not yet asked for by Runner.LADDER)
		# The second industries: what the smithy, the refining still, the fertilizer works and the scrap mechanic's upper levels make
		# of the ores and the sorted scrap. No price of their own: built up from their inputs, 30% a step (_build_machines).
		ItemDef.new("copper", "material", 0.0),       # the smithy's: of copper ore, or of two sorted metal scrap
		ItemDef.new("copper_wire", "material", 0.0),  # the smithy's level 2, of copper
		ItemDef.new("steel", "material", 0.0),        # its level 3, of iron ore and coal, or of metal scrap and coal
		ItemDef.new("magnet", "material", 0.0),       # its level 4, of rare earth
		ItemDef.new("fuel", "material", 0.0),         # the refining still's, of crude oil, or of the town's bottles
		ItemDef.new("fertilizer", "material", 0.0),   # the fertilizer works', of potash and phosphate, or of leftovers
		ItemDef.new("motor", "material", 0.0),        # the scrap mechanic's level 3, of copper wire and magnets
		ItemDef.new("engine", "material", 0.0),       # his level 4, of steel, fuel and copper wire
		ItemDef.new("fruit", "food", 0.0, 0.9),   # a garden's strawberries (OsmFarms): food on top of the pyramid, and lemonade is made of them
		ItemDef.new("bread", "food", 2.0, 0.5),  # its price is the bakery's own floor
		ItemDef.new("grain_bread", "food", 2.5, 0.65),  # a bake shop's loaf, of a farm's grain: it goes further
		ItemDef.new("cup_of_water", "drink", 0.0, 0.5),  # the stand's own: the fountain's water, in a cup (its price is the stand's floor)
		ItemDef.new("lemonade", "drink", 0.0, 0.75),  # a lemonade stand's, of water and a farm's fruit: it goes further
		ItemDef.new("coffee", "drink", 0.0, 0.75),  # a coffee stand's (the water stand's level 3), of water and a garden's coffee beans
		ItemDef.new("coffee_beans", "material", 0.0),  # a garden's or farm's (a glasshouse trial here, Crops): coffee is made of them
		# The electronics bench's, of lots of scrap: no price of their own, built up from the scrap's 30% a step (_build_machines).
		ItemDef.new("battery", "material", 0.0),    # tier 0 (the hero's, for a charge bank: no trade asks for one)
		ItemDef.new("flashlight", "light", 0.0),    # tier 1, and carried: gear (FlashlightController)
		ItemDef.new("chip", "material", 0.0),       # tier 2
		ItemDef.new("cellphone", "phone", 0.0),     # tier 3, and the hero's to carry: gear (Phone)
		ItemDef.new("solar_panel", "power", 0.0),   # tier 4: put down in the street, it is a socket by day (SolarPanel, Phone)
		ItemDef.new("charge_bank", "power", 0.0),   # crafted of batteries and a panel (Crafting): gear that boosts the phone (Phone.banks)
		ItemDef.new("bed", "warmth"),
		ItemDef.new("bicycle", "vehicle", 3000.0),  # not food: bought once, and ridden. THE price of a bicycle
		ItemDef.new("skateboard", "board", 120.0),  # a complete board (deck, trucks, wheels), at about what one costs in a shop today
		ItemDef.new("old_skateboard", "board", 15.0),  # a homeless camp's: put together from scrap, cheap and slow
		ItemDef.new("old_bike", "vehicle", 60.0),      # a bike camp's: the same, a bicycle
		ItemDef.new("old_coat", "clothes", 8.0),   # a thrift stall's: stitched from scrap (sacking, tarp, a sleeping bag)
		ItemDef.new("coat", "clothes", 25.0),      # a clothing shop's: a proper coat
		ItemDef.new("letter", "document"),  # carried for a quest, not used up
		ItemDef.new("compost", "material", 0.0),   # the wasteman's, of leftovers: a bag of it (its price is set below)
		ItemDef.new("tent", "camping", 15.0),        # the tent keeper's, of scrap: put down in the street, it founds a tent city
		ItemDef.new("barrel_fire", "camping", 5.0),  # and a barrel to burn scrap in: put down, it is a barrel fire
		ItemDef.new("camp_kit", "camping", 20.0),    # a tarp, a crate and a barrel: put down in a park, a homeless camp (Camp.found)
	]
	for d in defs:
		out[d.id] = d
	for ore in MINES:  # (the miners' goods: raw, so their prices are authored)
		out[ore] = ItemDef.new(ore, "material", float(MINES[ore].price))
	out["grain_bread"].tier = 2  # (satiating: bread only takes the edge off, Drone.BARS)
	out["fruit"].tier = 3        # (and strawberries nourish)
	out["old_skateboard"].speed = 0.6
	out["old_bike"].speed = 0.5
	for g in ["bicycle", "old_bike", "skateboard", "old_skateboard", "old_coat", "coat", "flashlight", "cellphone", "charge_bank"]:
		out[g].gear = true
	for g in ["tent", "barrel_fire", "camp_kit", "solar_panel"]:
		out[g].placeable = true
	out["old_coat"].insulation = 0.3
	out["coat"].insulation = 0.6
	return out


static func _build_machines() -> Dictionary[String, MachineDef]:
	var out: Dictionary[String, MachineDef] = {}
	var bakery := MachineDef.new("bakery", "Bakery", "bread")
	bakery.inputs = {"leftovers": 2}
	bakery.cap = 50
	bakery.tick = 0.10
	bakery.repair = 40.0
	# The drinks trade: a stand of the fountain's water in cups; at level 2 it opens lemonade, of water and a farm's fruit.
	var lemonade := MachineDef.new("water_stand", "Water stand", "cup_of_water")
	lemonade.inputs = {"water": 1}
	lemonade.cap = 20
	lemonade.tick = 0.03
	lemonade.repair = 25.0
	lemonade.stock_crafts = 16  # a runner's cartload of water (a stand sold out all day on six)
	# The town's home and spawn factory, like Planet Crafter's drone bay: tents for one person each, warm and free (see
	# Lodging). Its beds are not for sale (its `item` is only what it is for); its keeper makes and sells tents and barrel fires,
	# of scrap (its wares, at `rate` a minute). `cap` is the most tents it holds at level 1: the atom's worth (see Atom), so
	# growing past it means the next level. The footprint is one tent's.
	var tent := MachineDef.new("tent", "Tent city", "bed")
	tent.rate = 0.5
	tent.wares = {"tent": {"scrap": 4}, "barrel_fire": {"scrap": 2}, "camp_kit": {"scrap": 6}}
	tent.cap = Atom.size()  # (its keeper and the default workers: Workers)
	tent.tick = 0.0
	tent.repair = 30.0
	tent.warm = 0.02
	tent.footprint = {"tent": [0.92, -1.12, 1.85]}
	# A real business, in a real building: it makes nothing, it sells one bicycle at the bicycle's price. Its
	# `repair` is what the business is worth before anyone gives it a cent, so a stake in it costs millions:
	# spraying it with money gets you nowhere. The owner is rich and has no needs.
	var bikes := MachineDef.new("bike_shop", "Bike shop", "bicycle")
	bikes.rate = 0.0
	bikes.cap = 1
	bikes.tick = 0.0
	bikes.repair = 2000000.0
	bikes.flat_price = true
	bikes.rich = true
	bikes.footprint = {"boxes": [[0.0, 0.0, 1.6, 0.45]]}
	# The skate shop, beside the bike shop: the same kind of business (a real building, a rich owner, a flat price), with a
	# few boards on the wall instead of one bicycle.
	var skates := MachineDef.new("skate_shop", "Skate shop", "skateboard")
	skates.rate = 0.0
	skates.cap = 6
	skates.tick = 0.0
	skates.repair = 1000000.0
	skates.flat_price = true
	skates.rich = true
	skates.footprint = {"boxes": [[0.0, 0.0, 1.6, 0.45]]}
	# The salvage trade: a homeless camp among the bike scrap, where someone puts together old boards from scrap the runners
	# bring, or, from level 2, old bikes if the player switches it over. Cheap and slow (ItemDef.speed), at the item's flat price.
	var camp := MachineDef.new("scrap_camp", "Homeless camp", "old_skateboard")
	camp.inputs = {"scrap": 3}
	camp.rate = 0.5
	camp.cap = 3
	camp.tick = 0.0
	camp.repair = 20.0
	camp.flat_price = true
	camp.footprint = tent.footprint
	# The clothing trade: a thrift stall stitches old coats from scrap; at level 2, a clothing shop, it can make proper coats, of
	# scrap and a farm's cotton. Flat prices: the hero is who buys clothes, for now.
	var thrift := MachineDef.new("thrift_stall", "Thrift stall", "old_coat")
	thrift.inputs = {"scrap": 2}
	thrift.rate = 0.5
	thrift.cap = 4
	thrift.tick = 0.0
	thrift.repair = 20.0
	thrift.flat_price = true
	# The electronics trade: a bench among the scrap that builds batteries, of lots of scrap; at level 2 flashlights, at 3 chips
	# and at 4 cellphones. The hero is the one buyer (no level asks for a battery or a chip). Their prices are
	# the scrap's, built up (below). Its footprint is a camp's.
	var bench := MachineDef.new("electronics_bench", "Electronics bench", "battery")
	bench.inputs = {"scrap": 10}
	bench.rate = 0.3
	bench.cap = 10
	bench.tick = 0.05
	bench.repair = 30.0
	bench.footprint = camp.footprint
	bench.port = Vector2(2.1, 0.3)  # a charging post for the hero's phone, beside the bench
	bench.pedal = Vector2(-2.4, 0.5)  # and on its other side a bike on a stand: pedal to charge it, for hunger (Phone)
	bench.ladder = Ladder.new({}, [
		{"name": "Flashlight workshop", "materials": {"scrap": 60}, "opens": ["flashlight"], "keeper": "Lamp maker", "look": "flashlight_workshop", "bio": "Runs the flashlight workshop."},
		{"name": "Chip workshop", "materials": {"scrap": 200}, "opens": ["chip"], "keeper": "Chip maker", "look": "chip_workshop", "bio": "Runs the chip workshop."},
		{"name": "Phone workshop", "materials": {"scrap": 600}, "opens": ["cellphone"], "keeper": "Phone maker", "look": "phone_workshop", "bio": "Runs the phone workshop."},
		{"name": "Solar workshop", "materials": {"scrap": 1200}, "opens": ["solar_panel"], "keeper": "Panel maker", "look": "phone_workshop", "bio": "Runs the solar workshop."}])
	bench.products = {"flashlight": {"inputs": {"scrap": 20}, "rate": 0.2, "cap": 4, "supply": {}},
		"chip": {"inputs": {"scrap": 40}, "rate": 0.15, "cap": 6, "supply": {}},
		"cellphone": {"inputs": {"scrap": 100}, "rate": 0.06, "cap": 3, "supply": {}},
		"solar_panel": {"inputs": {"scrap": 160}, "rate": 0.04, "cap": 2, "supply": {}}}
	_price_up(bench, bench.all_products())
	# The recycling center's sorting line: the depot's attendant (whose wallet is the town's fund) owns it as well, at the kiosk.
	# It does nothing at level 1; at level 2, the recycling center, it sorts the scrap the runners bring into the SORTED kinds,
	# one piece out at random for each in, and sells them off its shelf. What it costs: one kind in SORTED.size(), so a piece of
	# any one costs that many scraps, carried in and sorted.
	var line := MachineDef.new("recycling_center", "Sorting line", "metal_scrap")
	line.sorts = SORTED
	line.inputs = {"scrap": 1}
	line.rate = 3.0
	line.cap = 12
	line.ware_cap = 12
	line.stock_crafts = 40
	line.tick = 0.0
	line.repair = 0.0
	line.flat_price = true
	line.fund = true
	line.footprint = {"boxes": [[0.0, 0.0, 0.1, 0.1]]}  # (the kiosk is the attendant's footprint)
	line.ladder = Ladder.new({}, [{"name": "Sorting line", "materials": {"scrap": 50}, "look": "sorting_line",
		"bio": "Runs the recycling center, which sorts the town's scrap."}])
	for kind in SORTED:
		_items[kind].price = _marked_up(float(SORTED.size()) * _items["scrap"].price)
	# What the other trades make of sorted scrap, when a sorting line works near them: sorted is what their workers will take
	# (ten scrap or three electronic). Priced when a third of the pieces were the right kind; it is a fifth now (README, Open).
	bench.sorted = {"battery": {"electronic_scrap": 3}, "flashlight": {"electronic_scrap": 6}, "chip": {"electronic_scrap": 12}, "cellphone": {"electronic_scrap": 30}, "solar_panel": {"electronic_scrap": 48}}
	camp.sorted = {"old_skateboard": {"metal_scrap": 1, "wood_scrap": 1}, "old_bike": {"metal_scrap": 2}}  # (a board's deck is wood)
	thrift.sorted = {"coat": {"fabric_scrap": 1, "cotton": 1}}
	# The levels (Ladder: level 2 costs $50, each after ten times the last).Each asks for materials,
	# which the runners bring, and opens something new to make. A level is a row here: nothing else knows how many there are.
	# (Where a level asks for scrap, the trade's own sorted kind counts too: MachineDef.level_scrap.)
	bench.level_scrap = "electronic_scrap"
	thrift.level_scrap = "fabric_scrap"
	tent.level_scrap = "wood_scrap"  # (a hostel is built of timber; the tents themselves were fabric)
	for metalwork in [camp, bakery]:
		metalwork.level_scrap = "metal_scrap"
	lemonade.level_scrap = "plastic_scrap"  # (a water stand's cups, jugs and taps are plastic)
	bakery.ladder = Ladder.new({}, [{"name": "Bake shop", "materials": {"scrap": 40}, "opens": ["grain_bread"],
		"look": "bake_shop", "bio": "Runs the bake shop."}])
	# (Real bread, of a farm's grain: three plots' worth of it near, a town's bread.)
	bakery.products = {"grain_bread": {"inputs": {"grain": 1}, "rate": 9.0, "cap": 80, "supply": {"grain": 0.2}}}  # (a garden's worth: one is a few loaves a day)
	lemonade.ladder = Ladder.new({}, [{"name": "Lemonade stand", "materials": {"scrap": 30}, "opens": ["lemonade"],
		"keeper": "Lemonade seller", "look": "lemonade_stop", "bio": "Runs the lemonade stand."},
		{"name": "Coffee stand", "materials": {"scrap": 100}, "opens": ["coffee"], "keeper": "Barista", "look": "coffee_stop", "bio": "Runs the coffee stand."}])
	# (Lemonade: a strawberry and four of water make four glasses, so a glass has a quarter of a strawberry in it. It needs fruit
	# grown near, a garden's worth at the least: a garden is 0.2 a minute.)
	# (Coffee, level 3: four of water and a handful of beans make four cups; it needs a coffee garden's worth of beans near.)
	lemonade.products = {"lemonade": {"inputs": {"water": 4, "fruit": 1}, "makes": 4, "rate": 6.0, "cap": 20, "supply": {"fruit": 0.2}},
		"coffee": {"inputs": {"water": 4, "coffee_beans": 1}, "makes": 4, "rate": 6.0, "cap": 20, "supply": {"coffee_beans": 0.2}}}
	# (A hostel is twice the room. 320 scrap is about 35 days of a garbage bin's, WasteBin.KINDS, with the tents' and barrels' share.)
	tent.ladder = Ladder.new({}, [{"name": "Hostel", "materials": {"scrap": 320}, "keeper": "Hostel keeper", "look": "hostel",
		"bio": "Keeps the hostel, and makes tents and barrels from scrap.", "stats": {"cap": Atom.size() * 2, "warm": 0.03}}])
	# (The scrap mechanic climbs on past the bikes into motors, of the smithy's copper wire and the magnets of rare earth, and into
	# engines: they need the second industries near, or the level cannot be switched to.)
	camp.ladder = Ladder.new({}, [{"name": "Bike camp", "materials": {"scrap": 20}, "opens": ["old_bike"]},
		{"name": "Motor workshop", "materials": {"scrap": 300}, "opens": ["motor"], "keeper": "Motor mechanic", "look": "motor_workshop", "bio": "Winds motors of copper wire and magnets."},
		{"name": "Engine workshop", "materials": {"scrap": 900}, "opens": ["engine"], "keeper": "Engine builder", "look": "engine_workshop", "bio": "Builds engines of steel, fuel and copper wire."}])
	camp.products = {"old_bike": {"inputs": {"scrap": 6}, "rate": 0.3, "cap": 2, "supply": {}},  # (what runners buy: Runner.LADDER)
		"motor": {"inputs": {"copper_wire": 4, "magnet": 2}, "rate": 0.05, "cap": 3, "supply": {"copper_wire": 0.1, "magnet": 0.1}},
		"engine": {"inputs": {"steel": 4, "fuel": 2, "copper_wire": 2}, "rate": 0.03, "cap": 2, "supply": {"steel": 0.1, "fuel": 0.1, "copper_wire": 0.1}}}
	thrift.ladder = Ladder.new({}, [{"name": "Clothing shop", "materials": {"scrap": 20, "cotton": 4}, "opens": ["coat"],
		"keeper": "Tailor", "look": "clothing_shop", "bio": "Runs the clothing shop."}])
	thrift.products = {"coat": {"inputs": {"scrap": 3, "cotton": 1}, "rate": 0.5, "cap": 4, "supply": {"cotton": 0.5}}}
	# The carpenter's trade, chosen like the wasteman (no one comes of their own accord): a bench that planes planks of scrap, or of
	# sorted wood scrap; at level 2 a trailer workshop, which makes bike trailers of wood a tree garden grows and more scrap.
	# The trailer has no buyer yet: Runner.LADDER does not ask for one.
	var carpenter := MachineDef.new("carpenter_bench", "Carpenter's bench", "plank")
	carpenter.inputs = {"scrap": 6}
	carpenter.rate = 0.3
	carpenter.cap = 10
	carpenter.tick = 0.05
	carpenter.repair = 30.0
	carpenter.footprint = camp.footprint
	carpenter.level_scrap = "wood_scrap"
	carpenter.ladder = Ladder.new({}, [
		{"name": "Trailer workshop", "materials": {"scrap": 80}, "opens": ["trailer"], "keeper": "Trailer builder", "look": "trailer_workshop", "bio": "Builds bike trailers of a tree garden's wood."}])
	carpenter.products = {"trailer": {"inputs": {"scrap": 10, "wood": 4}, "rate": 0.05, "cap": 3, "supply": {"wood": 0.2}}}
	carpenter.sorted = {"plank": {"wood_scrap": 2}, "trailer": {"wood_scrap": 3, "wood": 4}}
	# The smithy: copper of the miners' copper ore or, if the town has a sorting line, of two pieces of sorted metal scrap (50 scrap
	# is about ten pieces, five copper); at level 2 it draws copper wire, at 3 makes steel of iron ore and coal (or of metal scrap and
	# coal), at 4 magnets of rare earth. Chosen like the wasteman and the carpenter.
	var smithy := MachineDef.new("metal_smith", "Smithy", "copper")
	smithy.inputs = {"copper_ore": 1}
	smithy.alts = [{"metal_scrap": 2}]
	smithy.rate = 0.3
	smithy.cap = 10
	smithy.tick = 0.05
	smithy.repair = 30.0
	smithy.footprint = camp.footprint
	smithy.level_scrap = "metal_scrap"
	smithy.ladder = Ladder.new({}, [
		{"name": "Wire works", "materials": {"scrap": 60}, "opens": ["copper_wire"], "keeper": "Wire drawer", "look": "wire_works", "bio": "Draws copper into wire."},
		{"name": "Steelworks", "materials": {"scrap": 200}, "opens": ["steel"], "keeper": "Steelmaker", "look": "steelworks", "bio": "Makes steel of iron and coal."},
		{"name": "Magnet works", "materials": {"scrap": 600}, "opens": ["magnet"], "keeper": "Magnet maker", "look": "magnet_works", "bio": "Makes magnets of rare earth."}])
	smithy.products = {"copper_wire": {"inputs": {"copper": 1}, "rate": 0.3, "cap": 10, "supply": {}},
		"steel": {"inputs": {"iron_ore": 2, "coal": 1}, "alts": [{"metal_scrap": 4, "coal": 1}], "rate": 0.2, "cap": 8, "supply": {"coal": 0.1}},
		"magnet": {"inputs": {"rare_earth": 2}, "rate": 0.1, "cap": 6, "supply": {"rare_earth": 0.1}}}
	# The refining still: fuel of crude oil or, where the town's recycling is collected, of ten bottles (the plastic burns). One level.
	var still := MachineDef.new("refining_still", "Refining still", "fuel")
	still.inputs = {"crude_oil": 1}
	still.alts = [{"recyclables": 10}]
	still.rate = 0.3
	still.cap = 10
	still.tick = 0.05
	still.repair = 30.0
	still.footprint = camp.footprint
	# The fertilizer works: fertilizer of the miners' potash and phosphate or, failing them, of two of the wasteman's compost or ten
	# leftovers from the organics bins. Farms and gardens take it as a boost, worth FERTILIZER_YIELD of their crop a piece.
	var works := MachineDef.new("fertilizer_works", "Fertilizer works", "fertilizer")
	works.inputs = {"potash": 1, "phosphate": 1}
	works.alts = [{"compost": 2}, {"leftovers": 10}]
	works.rate = 0.3
	works.cap = 10
	works.tick = 0.05
	works.repair = 30.0
	works.footprint = camp.footprint
	var farms: Array = []
	# A farm's stand, at the edge of its ground (OsmFarms), kept by a farmer chosen for a tent (Workers). Its crop grows in
	# stages, of nothing but the farmer's work, and comes in whole (Crops); every COMPOST[crop] of compost (the bins' leftovers)
	# makes one more of the crop.
	# Level 2, a tractor, does the work four times as fast. Its `repair` is what it is worth before anyone gives it a cent.
	for crop in ["grain", "fruit", "cotton", "wood", "coffee_beans"]:
		var farm := MachineDef.new(crop + "_farm", CROP_NAMES.get(crop, crop.capitalize()) + " farm", crop)
		farm.rate = 0.25 if crop in SLOW_CROPS else 0.5  # (units a minute a plot, averaged over the crop's year: what a harvest brings in; a slow crop's round is twice as long)
		farm.cap = int(farm.rate * Crops.seconds(crop) / 60.0) * 2  # (a plot's shelf holds two harvests)
		farm.tick = 0.0
		farm.repair = 60.0
		farm.flat_price = true
		farm.by_area = true
		farm.boost = {"leftovers": COMPOST[crop], "fertilizer": 1}
		farm.boost_makes = {"fertilizer": FERTILIZER_YIELD}
		farm.boost_cap = 2 * COMPOST[crop]  # (two makings' worth in store)
		farm.level_scrap = "metal_scrap"
		farm.ladder = Ladder.new({}, [{"name": "Mechanised %s farm" % crop, "materials": {"scrap": 60}, "look": "tractor",
			"stats": {"work": 4.0}}])
		farms.append(farm)
	# A victory garden: one small bed of grain or fruit, the animated square behind its stand (FieldView), kept by a gardener
	# chosen for a tent (Workers) on ground a tent city can reach: the park it stands in, or allotment and glasshouse land
	# (Lodging). The real farms are dear: nobody can start one. It is the farm's machinery (Crops, Crop) on a single plot, with
	# nothing to tune but how much it gives; it has no levels yet (a new crop, vegetables, would be its first).
	for crop in ["grain", "fruit", "wood", "coffee_beans"]:
		var garden := MachineDef.new(crop + "_garden", GARDEN_NAMES.get(crop, crop.capitalize()) + " garden", crop)
		garden.rate = 0.2  # (units a minute: a few a day)
		garden.cap = int(garden.rate * Crops.seconds(crop) / 60.0) * 2
		garden.tick = 0.0
		garden.repair = 20.0
		garden.flat_price = true
		garden.by_area = true
		garden.garden = true
		garden.boost = {"leftovers": COMPOST[crop], "fertilizer": 1}
		garden.boost_makes = {"fertilizer": FERTILIZER_YIELD}
		garden.boost_cap = 2 * COMPOST[crop]  # (two makings' worth in store)
		farms.append(garden)
	# The wasteman: a compost toilet that turns what the town throws away into compost, at a flat price. What he does for the
	# ground round him is the point (`area`, Areas): the gardens and farms within 30 m need a third fewer leftovers to make one
	# more of their crop, and a street within 25 m made pretty leaves passers-by a quarter richer. A wrecked toilet does neither.
	var toilet := MachineDef.new("compost_toilet", "Compost toilet", "compost")
	toilet.inputs = {"leftovers": 3}
	toilet.rate = 0.3
	toilet.cap = 4
	toilet.tick = 0.0
	toilet.repair = 25.0
	toilet.flat_price = true
	toilet.area = {"compost": {"radius": 30.0, "amount": 0.5}, "pretty": {"radius": 25.0, "amount": 0.25}}
	_items["compost"].price = _marked_up(3.0 * _items["leftovers"].price)
	# The miners: one pit for each resource, a hobbyist's hole in the ground that a worker digs at a fifth of a unit a minute (a few
	# a day, like a garden), and the levels after it, a small mine and a mine, each a quarter faster (Machine.rate_of). They dig
	# only where there is mining ground (MachineDef.mine, OsmFarms.MINING) and make their item of nothing, sold at its flat price.
	var pits: Array = []
	for ore in MINES:
		var pit := MachineDef.new(ore + "_pit", MINES[ore].name, ore)
		pit.rate = 0.2
		pit.cap = 10
		pit.tick = 0.0
		pit.repair = 20.0
		pit.flat_price = true
		pit.mine = true
		pit.level_scrap = "metal_scrap"
		pit.footprint = camp.footprint
		pit.ladder = Ladder.new({}, [
			{"name": "Small mine", "materials": {"scrap": 60}, "keeper": "Miner", "look": "small_mine", "bio": "Works a small mine."},
			{"name": "Mine", "materials": {"scrap": 300}, "keeper": "Mine foreman", "look": "mine", "bio": "Runs a mine."}])
		pits.append(pit)
	var trades := {toilet: "waste", bakery: "bread", lemonade: "drinks", tent: "lodging", bikes: "bikes", skates: "skates", camp: "salvage", thrift: "clothing", bench: "electronics", line: "money", carpenter: "carpentry", smithy: "smithing", still: "refining", works: "fertilizer"}
	for p in pits:
		trades[p] = "mining"
	for m in farms:
		trades[m] = m.item
		# What a crop costs: its compost, delivered (the runner's 30%), and the grower's 30%.
		_items[m.item].price = _marked_up(COMPOST[m.item] * _items["leftovers"].price)
	# (The second industries' goods and the carpenter's, in the order their inputs are priced: copper before wire before a motor.)
	for made in [[smithy, smithy.all_products()], [still, still.all_products()], [works, works.all_products()], [camp, ["motor", "engine"]],
			[carpenter, carpenter.all_products()]]:
		_price_up(made[0], made[1])
	for m in trades:
		m.trade = trades[m]
		out[m.id] = m
	return out


## What something costs that cost `cost` to make: carried in (the runner's 30%) and made up (the maker's 30%).
static func _marked_up(cost: float) -> float:
	return cost * Pricing.MARKUP * Pricing.MARKUP


## Prices `products` of `m` from their inputs (each priced already), marked up: the one rule for anything made, not authored.
static func _price_up(m: MachineDef, products: Array) -> void:
	for product in products:
		var inputs: Dictionary = m.recipe_of(product).inputs
		var cost := 0.0
		for raw in inputs:
			cost += float(inputs[raw]) * _items[raw].price
		_items[product].price = _marked_up(cost)


## The rule for level 1: everything is made of what the town throws away (salvaged from its bins: WasteBin). A trade whose
## product is not food or drink makes it from scrap (boards, coats, tents); food and drink are made of leftovers (and water,
## from the fountains). Higher levels take other inputs as supply chains grow (test_trades checks it).
## What the keeper of each kind of stand is called as it starts out; a level may rename them (LevelDef.keeper). Every pit,
## farm and garden is kept by the same (keeper_of), so a new ore or crop needs no line here.
const KEEPERS := {"bakery": "Baker", "water_stand": "Water seller", "tent": "Tent keeper",
	"bike_shop": "Bike shop owner", "skate_shop": "Skate shop owner", "scrap_camp": "Scrap mechanic",
	"thrift_stall": "Thrift seller", "carpenter_bench": "Carpenter", "metal_smith": "Smith", "refining_still": "Refiner",
	"fertilizer_works": "Fertilizer maker", "electronics_bench": "Electronics repairer", "recycling_center": "Recycling attendant",
	"compost_toilet": "Wasteman"}


## What the keeper of a stand of `kind` is called as it starts out, or "" if nothing says.
static func keeper_of(kind: String) -> String:
	if KEEPERS.has(kind):
		return KEEPERS[kind]
	if not _machines.has(kind):
		return ""
	var def: MachineDef = _machines[kind]
	if def.mine:
		return "Hobby miner"
	if def.garden:
		return "Gardener"
	return "Farmer" if def.by_area else ""
## The names of the premises that are not machines (see Premises.display_name).
const PREMISES_NAMES := {"bottle_depot": "Recycling center", "first_aid": "First aid post", "medical_tent": "Medical tent",
	"hauler_stall": "Hauler's stall"}


## What a business of `kind` is called (as it starts out: a machine's level may rename it, MachineDef.name_at).
static func name_of(kind: String) -> String:
	if _machines.has(kind):
		return _machines[kind].name
	return PREMISES_NAMES.get(kind, kind)


## The shape of things that are not businesses (see MachineDef.footprint for the format). A drone keeps out of
## these (see Footprint).
const FIXTURE_FOOTPRINTS := {
	"fire": {"circles": [[0.0, 0.0, 0.45]]},
	"solar_panel": {"boxes": [[0.0, 0.0, 1.0, 0.45]]},
	"hauler_stall": {"boxes": [[0.0, 0.15, 1.0, 0.5]]},
	"medical_tent": {"tent": [2.4, -1.8, 1.95]},
	"first_aid": {"tent": [0.92, -1.12, 1.85]},  # (a tent's size: one bed)
}

static func item(id: String) -> ItemDef:
	return _items[id]


## Every kind of item, and every kind of business (for the content checks: test_content).
static func all_items() -> Array:
	return _items.values()


static func all_machines() -> Array:
	return _machines.values()


## Is `id` a kind of item? (A view asked to draw an id it does not know draws a plain one.)
static func knows(id: String) -> bool:
	return _items.has(id)


## Adds a kind of item or business made elsewhere than here (a test's, or content laid out by a generator later). A business on
## no ladder of its own has just the one level.
static func add_item(def: ItemDef) -> void:
	_items[def.id] = def
	_top_tiers.clear()


static func add_machine(def: MachineDef) -> void:
	_machines[def.id] = def


## Takes one out again.
static func remove(id: String) -> void:
	_items.erase(id)
	_machines.erase(id)
	_top_tiers.clear()


static func machine(id: String) -> MachineDef:
	return _machines[id]


## What an item costs before anything has been bought (see ItemDef.price).
static func base_price(id: String) -> float:
	return item(id).price


static func bike_price() -> float:
	return item("bicycle").price


static func class_of(id: String) -> String:
	return item(id).cls


static func restores(id: String) -> float:
	return item(id).restores


## The highest tier of anything of class `cls`: as far up its bar as there is anything to take one.
static func top_tier(cls: String) -> int:
	if _top_tiers.has(cls):  # (asked for every bar of everyone, every tick)
		return _top_tiers[cls]
	var top := 1
	for d in _items.values():
		if d.cls == cls:
			top = maxi(top, d.tier)
	_top_tiers[cls] = top
	return top


## Something a drone can use up (as opposed to a raw input like flour, or a bicycle).
static func is_consumable(id: String) -> bool:
	return _items.has(id) and item(id).consumable()


## Raw goods salvaged from the town's bins, free, for runners to gather (scrap, leftovers, water, recyclables: WasteBin).
static func scavenged_goods() -> Array[String]:
	var out: Array[String] = []
	for d in _items.values():
		if d.scavenged:
			out.append(d.id)
	return out


## The ground shape of a business or fixture, by kind.
static func footprint_of(kind: String) -> Dictionary:
	if _machines.has(kind):
		return _machines[kind].footprint
	return FIXTURE_FOOTPRINTS.get(kind, {})
