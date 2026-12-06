## A runner's business (`Drone.runner`, null for anyone else): what they haul with (their level), what is in it, what it has
## carried, the fees it has earned, and the heroes' stakes in it. A runner is a business like a stand: the hero can invest in
## it (see Gun) and takes their share of every fee (see Hauling). Held by the runner and saved with
## them.
##
## It climbs levels as any business does (LADDER, Levels): saved up, it pays the level's price, and then fetches the level's
## materials itself (the bike from a camp set to make them: Hauling.rig_job). At level 3 the player chooses (Levels.choose_rig):
## a passenger buggy, which carries the hero for a fare (Buggies) and hauls no more, or the trailer made faster. The next level
## in mind: an e-bike, taking the buggy further from home.
class_name Runner
extends RefCounted

const CHOICE_AT := 3  # the level whose rig is the player's choice
const BUGGY := "buggy"
const FASTER := "faster"

## A hauler's levels. Stats: the speed they go (metres a second), the units they hold, how far from home they go for a littered
## bin (`litter`: FreightBoard), how far from a stall a business they can keep it supplied from may be (`shelf`:
## Levels.short_supply), and how far from home a buggy takes a fare (`range`: Buggies).
static var LADDER := Ladder.new(
	{"name": "shopping cart", "keeper": "Cart runner", "look": "cart", "stats": {"speed": 1.9, "load": 16, "shelf": 200.0, "litter": 200.0}},
	[{"name": "pedal bike with a trailer", "keeper": "Bike courier", "look": "bike", "materials": {"old_bike": 1},
		"stats": {"speed": 4.5, "load": 40, "shelf": 600.0, "litter": 600.0}},
	{"name": "reworked bike", "materials": {"old_bike": 1}, "stats": {"range": 450.0}}])

## What the buggy changes: it carries only what its driver can by hand (bottles, when short: Collecting), and supplies nobody.
const BUGGY_RIG := {"name": "pedal buggy", "keeper": "Buggy driver", "look": BUGGY, "speed": 4.0, "load": 20, "shelf": 0.0, "litter": 200.0}
const FASTER_BY := 1.4  # the other choice: so much faster with the same trailer

var rank := Rank.new()
var cart := Inventory.new()  # what is in it (salvaged goods on their way, goods bought off a shelf, a runner's bottles)
var parts := Inventory.new()  # what they have fetched toward their own next level
var bought := {}             # item -> the uid of the business that paid for what is in the cart of it, off another's shelf (Hauling)
var delivered_total := 0     # units delivered
var deliveries := 0          # in how many trips
var fees_earned := 0.0       # what the deliveries paid in fees (the heroes' shares included)
var equity := Equity.new()   # the heroes' shares of its fees


## What they haul with now: {name, keeper, look, speed, load, shelf, litter, range}.
func rig() -> Dictionary:
	var out := {"name": LADDER.at(rank.level, "name"), "keeper": LADDER.at(rank.level, "keeper"), "look": LADDER.at(rank.level, "look")}
	for key in ["speed", "load", "shelf", "litter", "range"]:
		out[key] = LADDER.stat(rank.level, key)
	if is_buggy():
		out.merge(BUGGY_RIG, true)
	elif rank.took(FASTER, ""):
		out.name = "tuned bike with a trailer"
		out.speed *= FASTER_BY
	elif rank.level >= CHOICE_AT:
		out.name = LADDER.at(CHOICE_AT - 1, "name")  # (until the player chooses, as it was)
	return out


## Have they taken the passenger buggy? Then they drive the hero and haul no more.
func is_buggy() -> bool:
	return rank.took(BUGGY, "")


## Is their level 3 rig still the player's to choose?
func choice_due() -> bool:
	return rank.level >= CHOICE_AT and not rank.picked(CHOICE_AT)


## What their next level is waiting on, if one is paid for: item -> units still to fetch.
func materials_wanted() -> Dictionary:
	var out := {}
	var next := LADDER.next(rank.level)
	if rank.ordered() and next != null:
		for item in next.materials:
			if parts.count(item) < int(next.materials[item]):
				out[item] = int(next.materials[item]) - parts.count(item)
	return out
