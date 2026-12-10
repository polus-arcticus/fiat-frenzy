## One row for each trade the town is made of, so a new trade or a new kind of keeper is one row, not a hunt through eight tables
## (PLAN_industries.md). Plain data, no scene types, so any space may read it; a row has a section for whoever needs it, and
## each space reads its own:
##   role     what the rest of the game calls it: a Catalog kind, a premises, "runner", or a keeper's (Workers' roles, and the
##            keepers of what Workers doesn't list: "tent", "farmer", "attendant", "medic", "person"...)
##   work     the tent screen: who comes to live in a tent for it (Workers): group, title, brings, covers, and unique / camp /
##            farm + crop / chosen (see Workers). A row with no `work` is not offered.
##   names    surnames that began as the trade: [[surname, what it was]] (Names)
##   here     a line on what their work is here (Biography). A business's own ladder row may say better: its `bio`.
##   look     how their keeper is dressed and badged (the npc's Outfits by `outfit`, the badge's colour and picture `item`)
## The order of the rows with a `work` is the order a town is grown in when nobody is choosing (Atom.grow: tests and benches).
## Still elsewhere, to come in: where each stands in a ring or on a street (Atom), and its stand's tiers (Stalls, Trucks).
##
## The surnames: looked up 2026-11-30 in surname dictionaries by web search: each name was named with that meaning in the results,
## searched, not each page read in full. Meanings are cut to one line, though many names have other origins too (Wagner: carter
## or cartwright; Becker was also a maker of bricks). Left out as unconfirmed: Woźniak (also a beadle), Spanish and Portuguese
## bakers (Panadero, Padeiro), Italian and Spanish farmers, innkeepers beyond German, Dutch and English. (A lemonade seller's are
## brewers', nobody's name meaning lemonade; a camp keeper's carpenters' and wheelwrights'.) Sources:
##   https://en.geneanet.org/surnames/Fornaro  https://surnames.behindthename.com/names/description/occupational
##   https://www.familysearch.org/en/blog/what-is-a-wright  https://en.wikipedia.org/wiki/Krawiec
##   https://en.wikipedia.org/wiki/Carpenter_(surname)  https://en.wikipedia.org/wiki/Arzt  https://en.wiktionary.com/wiki/Wirt
##   https://www.ancestry.com/first-name-meaning/fuhrmann  https://www.ancestry.com.au/first-name-meaning/szabo
##   https://discover.23andme.com/last-name/Piekarz
class_name Trades
extends RefCounted

## The trades written out by hand, and the miners' after them (a row for each resource: `_miners`). The rows with a `work` section
## are the tent screen's, in this order.
static var ROWS: Array = BASE_ROWS + _miners()

const BASE_ROWS := [
	{"role": "bottle_depot",
		"work": {"group": "services", "title": "Recycling attendant", "brings": "takes the town's bottles for cash, and sorts its scrap", "covers": "bottles"},
		"names": [["Kaufmann", "German: merchant"], ["Koopman", "Dutch: merchant"], ["Kupiec", "Polish: merchant"],
			["Merchant", "English: merchant"], ["Merchán", "Spanish: merchant, dealer"]],
		"look": {"outfit": "attendant", "colour": Color(0.28, 0.58, 0.36), "item": "recyclables"}},
	{"role": "first_aid",
		"work": {"group": "services", "title": "Medic", "brings": "looks after whoever collapses", "covers": "care"},
		"names": [["Arzt", "German: physician"], ["Dokter", "Dutch: doctor"], ["Leach", "English: physician, an old word"], ["Barbieri", "Italian: barber-surgeon"]],
		"look": {"outfit": "medic", "colour": Color(0.84, 0.24, 0.24), "item": ""}},
	{"role": "runner",
		"work": {"group": "services", "title": "Cart runner", "brings": "fetches the stands' goods from the bins", "covers": "hauling"},
		"names": [["Carter", "English: carter"], ["Fuhrmann", "German: carter, driver of a wagon"], ["Carretero", "Spanish: carter"],
			["Carraro", "Italian: driver of a cart"], ["Furman", "Polish: carter"], ["Woźnik", "Polish: carter"]],
		"here": "Pushes a cart between the bins and the stands.",
		"look": {"outfit": "runner", "colour": Color(0.9, 0.68, 0.14), "item": ""}},
	{"role": "compost_toilet",
		"work": {"group": "services", "title": "Wasteman", "brings": "a compost toilet: gardens near it get more from their compost, and the street looks better", "chosen": true},
		"here": "Keeps the compost toilet, and plants flowers wherever it will let them.",
		"look": {"outfit": "wasteman", "colour": Color(0.36, 0.5, 0.24), "item": "compost"}},
	{"role": "water_stand",
		"work": {"group": "food", "title": "Water seller", "brings": "cups of the fountain's water, and lemonade later", "covers": "drink"},
		"names": [["Brewer", "English: brewer"], ["Brouwer", "Dutch: brewer"], ["Brasseur", "French: brewer"],
			["Cambier", "French: brewer, from an old word"], ["Piwowarczyk", "Polish: the brewer's apprentice"]],
		"here": "Pours cups of the fountain's water, and lemonade once there is fruit.",
		"look": {"outfit": "lemonade", "colour": Color(0.86, 0.78, 0.18), "item": "lemonade"}},
	{"role": "bakery",
		"work": {"group": "food", "title": "Baker", "brings": "bread, of leftovers", "covers": "food"},
		"names": [["Becker", "German: baker"], ["Bakker", "Dutch: baker"], ["Boulanger", "French: baker, who shaped the dough into balls"],
			["Fournier", "French: baker, from the old word for an oven"], ["Fornaro", "Italian: baker, from the Latin for an oven"],
			["Piekarz", "Polish: baker"], ["Pék", "Hungarian: baker"], ["Pekař", "Czech: baker"]],
		"here": "Bakes the town's bread.",
		"look": {"outfit": "bakery", "colour": Color(0.86, 0.5, 0.2), "item": "bread"}},
	{"role": "thrift_stall",
		"work": {"group": "trades", "title": "Thrift seller", "brings": "old coats, of scrap", "camp": true},
		"names": [["Taylor", "English: tailor, from the French for a cutter"], ["Schneider", "German: tailor, a cutter"], ["Sarto", "Italian: tailor"],
			["Sastre", "Spanish: tailor"], ["Krawiec", "Polish: tailor"], ["Szabó", "Hungarian: tailor, who cuts to size"], ["Croitoru", "Romanian: the tailor"]],
		"here": "Stitches old coats from scrap.",
		"look": {"outfit": "thrift", "colour": Color(0.55, 0.36, 0.62), "item": "coat"}},
	{"role": "scrap_camp",
		"work": {"group": "trades", "title": "Scrap mechanic", "brings": "old skateboards of scrap, and bikes at level 2", "camp": true},
		"names": [["Zimmermann", "German: carpenter"], ["Timmerman", "Dutch: carpenter"], ["Charpentier", "French: carpenter"],
			["Carpintero", "Spanish: carpenter"], ["Ács", "Hungarian: carpenter"], ["Kerekes", "Hungarian: wheelwright"],
			["Kołodziej", "Polish: wheelwright"], ["Wagner", "German: carter or cartwright"]],
		"here": "Builds old skateboards and bikes out of scrap.",
		"look": {"outfit": "camp", "colour": Color(0.55, 0.34, 0.24), "item": "skateboard"}},
	{"role": "electronics_bench",
		"work": {"group": "trades", "title": "Electronics repairer", "brings": "batteries of scrap, then chips and phones", "camp": true},
		"names": [["Tinker", "English: a mender of pots and pans"], ["Schmidt", "German: smith"], ["Kovács", "Hungarian: smith"],
			["Ferrari", "Italian: smith"], ["Herrero", "Spanish: smith"], ["Kowalski", "Polish: smith"]],
		"here": "Builds batteries out of the town's scrap, and chips and phones as the bench grows.",
		"look": {"outfit": "electronics", "colour": Color(0.17, 0.44, 0.56), "item": "battery"}},
	{"role": "carpenter_bench",
		"work": {"group": "trades", "title": "Carpenter", "brings": "planks of scrap or sorted wood, then bike trailers of a tree garden's wood", "chosen": true},
		"names": [["Carpenter", "English: carpenter"], ["Joiner", "English: joiner"], ["Schreiner", "German: joiner, a cabinet-maker"],
			["Tischler", "German: joiner, a maker of tables"]],
		"here": "Planes planks, and builds bike trailers as the bench grows.",
		"look": {"outfit": "camp", "colour": Color(0.6, 0.45, 0.28), "item": "plank"}},
	{"role": "metal_smith",
		"work": {"group": "trades", "title": "Smith", "brings": "copper of ore or sorted metal scrap, then wire, steel and magnets", "chosen": true},
		"names": [["Smith", "English: a worker in metal"], ["Schmidt", "German: smith"], ["Kovács", "Hungarian: smith"], ["Kowalski", "Polish: smith"], ["Herrero", "Spanish: smith"]],
		"here": "Smelts copper, and draws wire, makes steel and magnets as the smithy grows.",
		"look": {"outfit": "camp", "colour": Color(0.72, 0.42, 0.22), "item": "copper"}},
	{"role": "refining_still",
		"work": {"group": "trades", "title": "Refiner", "brings": "fuel from crude oil, or from the town's bottles", "chosen": true},
		"here": "Keeps a still that turns crude oil, or bottles, into fuel.",
		"look": {"outfit": "camp", "colour": Color(0.2, 0.24, 0.3), "item": "fuel"}},
	{"role": "fertilizer_works",
		"work": {"group": "trades", "title": "Fertilizer maker", "brings": "fertilizer from potash and phosphate, or from leftovers", "chosen": true},
		"here": "Mixes fertilizer.",
		"look": {"outfit": "camp", "colour": Color(0.5, 0.58, 0.28), "item": "fertilizer"}},
	{"role": "wood_gardener",
		"work": {"group": "food", "title": "Tree gardener", "brings": "wood, from a willow coppice in a victory garden", "farm": true, "crop": "wood"},
		"look": {"outfit": "farmer", "colour": Color(0.5, 0.4, 0.24), "item": "wood"}},
	{"role": "coffee_beans_gardener",
		"work": {"group": "food", "title": "Coffee gardener", "brings": "coffee beans, from a glasshouse trial in a victory garden", "farm": true, "crop": "coffee_beans"},
		"look": {"outfit": "farmer", "colour": Color(0.4, 0.26, 0.2), "item": "coffee_beans"}},
	{"role": "grain_gardener",
		"work": {"group": "food", "title": "Grain gardener", "brings": "grain, from a victory garden", "farm": true, "crop": "grain"},
		"look": {"outfit": "farmer", "colour": Color(0.42, 0.52, 0.2), "item": "grain"}},
	{"role": "fruit_gardener",
		"work": {"group": "food", "title": "Fruit gardener", "brings": "strawberries, from a victory garden", "farm": true, "crop": "fruit"},
		"look": {"outfit": "farmer", "colour": Color(0.72, 0.26, 0.28), "item": "fruit"}},
	# The keepers and premises Workers does not offer.
	{"role": "tent",
		"names": [["Wirth", "German: innkeeper, host"], ["de Weerd", "Dutch: innkeeper"], ["Host", "English: innkeeper, host"]],
		"here": "Keeps the tent city, and makes tents and barrels from scrap.",
		"look": {"outfit": "tent", "colour": Color(0.3, 0.46, 0.7), "item": "tent"}},
	{"role": "farmer",
		"names": [["Bauer", "German: farmer"], ["de Boer", "Dutch: farmer"], ["Farmer", "English: one who rented land to work it"],
			["Kmiecik", "Polish: from the word for a peasant farmer"]],
		"look": {"outfit": "farmer", "colour": Color(0.42, 0.52, 0.2), "item": "grain"}},
	{"role": "person", "here": "Gets by on what the street gives."},
	{"role": "attendant", "here": "Takes in the town's empties at the recycling center, and pays a dollar on each."},
	{"role": "medic", "here": "Patches people up at the first aid post."},
	{"role": "recycling_center", "here": "Sorts the town's scrap into metal, fabric, electronics and wood for its workers."},
	{"role": "wood_garden", "here": "Tends a willow coppice in a victory garden, and takes the town's compost."},
	{"role": "grain_garden", "here": "Tends a victory garden of grain, and takes the town's compost."},
	{"role": "fruit_garden", "here": "Tends a victory garden of strawberries, and takes the town's compost."},
	{"role": "grain_farm", "here": "Grows grain, and takes the town's compost."},
	{"role": "fruit_farm", "here": "Grows strawberries under glass, and takes the town's compost."},
	{"role": "coffee_beans_garden", "here": "Tends a coffee garden, and takes the town's compost."},
	{"role": "coffee_beans_farm", "here": "Grows coffee, and takes the town's compost."},
	{"role": "wood_farm", "here": "Grows a willow coppice, and takes the town's compost."},
	{"role": "cotton_farm", "here": "Grows cotton, and takes the town's compost."},
]

## What each resource's miner wears on their badge, and its colour.
const MINER_LOOKS := {"iron_ore": Color(0.55, 0.3, 0.24), "copper_ore": Color(0.78, 0.45, 0.25), "coal": Color(0.2, 0.2, 0.22),
	"crude_oil": Color(0.15, 0.17, 0.12), "rare_earth": Color(0.6, 0.4, 0.7), "potash": Color(0.85, 0.5, 0.45), "phosphate": Color(0.62, 0.66, 0.3)}


## The miners' rows: one `<resource>_miner` for each of Catalog.MINES, offered on the tent screen under Mining (a pit on mining ground
## within walking reach: Lodging), and the pit's own row for its keeper's line; and the one trade they all follow, `miner`, for
## their names and clothes (Workers.trade_of).
static func _miners() -> Array:
	var out: Array = [
		{"role": "miner",
			"names": [["Bergmann", "German: miner"], ["Miner", "English: miner"], ["Górnik", "Polish: miner"]],
			"here": "Digs the ground for a living.",
			"look": {"outfit": "camp", "colour": Color(0.5, 0.36, 0.26), "item": "iron_ore"}}]
	for ore in Catalog.MINES:
		var name: String = str(Catalog.MINES[ore].name)
		out.append({"role": ore + "_miner",
			"work": {"group": "mining", "title": name.replace(" pit", "").replace(" well", "") + " miner",
				"brings": "%s, dug from a pit on mining ground" % ore.replace("_", " "), "mine": true, "ore": ore},
			"look": {"outfit": "camp", "colour": MINER_LOOKS[ore], "item": ore}})
		out.append({"role": ore + "_pit", "here": "Digs %s from the ground, as a hobby at first." % ore.replace("_", " ")})
	return out


static var _by_role := {}


## The row of `role`, or {}.
static func of(role: String) -> Dictionary:
	if _by_role.is_empty():
		for r in ROWS:
			_by_role[r.role] = r
	return _by_role.get(role, {})


## The tent screen's rows, in order (Workers): each row's `work` with its `role`.
static func workers() -> Array:
	var out := []
	for r in ROWS:
		if r.has("work"):
			var row: Dictionary = (r.work as Dictionary).duplicate()
			row["role"] = r.role
			out.append(row)
	return out


## Every trade's surnames: trade -> [[surname, what it was]] (Names).
static func surnames() -> Dictionary:
	var out := {}
	for r in ROWS:
		if r.has("names"):
			out[r.role] = r.names
	return out
