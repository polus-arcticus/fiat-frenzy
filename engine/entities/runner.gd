## A runner's business (`Drone.runner`, null for anyone else): what they haul with (their level), what is in it, what it has
## carried, the fees it has earned, and the heroes' stakes in it. A runner is a business like a stand: the hero can invest in
## it (see Gun) and takes their share of every fee (see Hauling). Held by the runner, saved and merged with them, by its own
## MERGE table.
##
## It climbs levels as any business does (LADDER, Levels): saved up, it pays the level's price, and then fetches the level's
## materials itself (the bike from a camp set to make them: Hauling.rig_job). The next levels in mind: a moped, a tuk tuk, a
## delivery vehicle.
class_name Runner
extends RefCounted

const MERGE := {"delivered_total": "sum", "deliveries": "sum", "fees_earned": "sum"}
const CART_VALUE := 20.0  # what a cart is worth on the books, before its runner's experience (Equity.value)

## A hauler's levels. Stats: the speed they go (metres a second), the units they hold, how far from the market they reach for
## bins beyond walking (World.open_round; 0: the town's own only), and how far from a stall a business they can keep it supplied
## from may be (`shelf`: Levels.short_supply).
static var LADDER := Ladder.new(
	{"name": "shopping cart", "keeper": "Cart runner", "look": "cart", "stats": {"speed": 1.9, "load": 16, "reach": 0.0, "shelf": 200.0}},
	[{"name": "pedal bike with a trailer", "keeper": "Bike courier", "look": "bike", "materials": {"old_bike": 1},
		"stats": {"speed": 4.5, "load": 40, "reach": 350.0, "shelf": 600.0}}])

var rank := Rank.new()
var cart := Inventory.new()  # what is in it (salvaged goods on their way, goods bought off a shelf, a runner's bottles)
var parts := Inventory.new()  # what they have fetched toward their own next level
var bought := {}             # item -> the uid of the business that paid for what is in the cart of it, off another's shelf (Hauling)
var delivered_total := 0     # units delivered
var deliveries := 0          # in how many trips
var fees_earned := 0.0       # what the deliveries paid in fees (the heroes' shares included)
var equity := Equity.new()   # the heroes' shares of its fees


## What they haul with now: {name, keeper, look, speed, load, reach, shelf}.
func rig() -> Dictionary:
	var out := {"name": LADDER.at(rank.level, "name"), "keeper": LADDER.at(rank.level, "keeper"), "look": LADDER.at(rank.level, "look")}
	for key in ["speed", "load", "reach", "shelf"]:
		out[key] = LADDER.stat(rank.level, key)
	return out


## What their next level is waiting on, if one is paid for: item -> units still to fetch.
func materials_wanted() -> Dictionary:
	var out := {}
	var next := LADDER.next(rank.level)
	if rank.ordered() and next != null:
		for item in next.materials:
			if parts.count(item) < int(next.materials[item]):
				out[item] = int(next.materials[item]) - parts.count(item)
	return out


## What the business is worth on the books: the cart's, and what every level since has cost, price and materials.
func book_value() -> float:
	var total := CART_VALUE + rank.spent
	for k in range(1, rank.level):
		var materials: Dictionary = LADDER.rows[k].materials
		for item in materials:
			total += Catalog.base_price(item) * int(materials[item])
	return total
