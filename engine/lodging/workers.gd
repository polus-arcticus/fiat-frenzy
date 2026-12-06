## Who can come to live in a tent: the workers a town is made of, one table. The player chooses who each tent they put up is
## for (Lodging.add_tent); each sets up what it keeps (a premises, a stand, a runner's cart) and moves in. The table's order is
## the order a town is grown in when nobody is choosing (Atom.grow: tests and benches). A new worker is
## a row (and its Catalog kind).
##
## A row: role (a Catalog kind, a premises, "runner", or a gardener's), group (which of GROUPS the tent screen lists them
## under), title, brings (what they bring, in words), covers (which of a town's NEEDS they see to, or ""), unique (one a town), camp (a stall that works the street's scrap, with its pile beside
## it: Camp.pitch, kept by someone called `title`), farm (a gardener: a victory garden of `crop` on ground within walking
## reach, in the park the tent city is in or on allotment and glasshouse land: Lodging), chosen (only ever chosen: a town
## grown without choosing has none).
class_name Workers
extends RefCounted

const TABLE := [
	{"role": "bottle_depot", "group": "services", "title": "Recycling attendant", "brings": "takes the town's bottles for cash, and sorts its scrap", "covers": "bottles", "unique": true},
	{"role": "first_aid", "group": "services", "title": "Medic", "brings": "looks after whoever collapses", "covers": "care", "unique": true},
	{"role": "runner", "group": "services", "title": "Cart runner", "brings": "fetches the stands' goods from the bins", "covers": "hauling"},
	{"role": "compost_toilet", "group": "services", "title": "Wasteman", "brings": "a compost toilet: gardens near it get more from their compost, and the street looks better", "chosen": true},
	{"role": "water_stand", "group": "food", "title": "Water seller", "brings": "cups of the fountain's water, and lemonade later", "covers": "drink"},
	{"role": "bakery", "group": "food", "title": "Baker", "brings": "bread, of leftovers", "covers": "food"},
	{"role": "thrift_stall", "group": "trades", "title": "Thrift seller", "brings": "old coats, of scrap", "camp": true},
	{"role": "scrap_camp", "group": "trades", "title": "Camp keeper", "brings": "old skateboards of scrap, and bikes at level 2", "camp": true},
	{"role": "electronics_bench", "group": "trades", "title": "Electronics repairer", "brings": "batteries of scrap, then chips and phones", "camp": true},
	{"role": "book_stall", "group": "services", "title": "Doom wizard", "brings": "books off a blanket, and warnings", "camp": true},
	{"role": "grain_gardener", "group": "food", "title": "Grain gardener", "brings": "grain, from a victory garden", "farm": true, "crop": "grain"},
	{"role": "fruit_gardener", "group": "food", "title": "Fruit gardener", "brings": "strawberries, from a victory garden", "farm": true, "crop": "fruit"},
]
## The headings the tent screen lists them under, in order.
const GROUPS := [
	{"id": "services", "title": "Town services"},
	{"id": "food", "title": "Food and drink"},
	{"id": "trades", "title": "Trades"},
]
## What a town can't do without, as the tent screen names it when nobody sees to it.
const NEEDS := ["hauling", "drink", "food", "bottles", "care"]


## The row of `role`, or {}.
static func row(role: String) -> Dictionary:
	for r in TABLE:
		if r.role == role:
			return r
	return {}


## The trade a business of `kind` is in, for naming and dressing its keeper: its own, but for the farms and gardens (a farmer's)
## and the story's board and bike shops (a camp keeper's).
static func trade_of(kind: String) -> String:
	if kind.ends_with("_farm") or kind.ends_with("_garden"):
		return "farmer"
	return "scrap_camp" if kind in ["skate_shop", "bike_shop"] else kind


## The workers a town grown without choosing is made of, in order: everyone but those who need land of their own, and those
## only ever chosen.
static func default_roles() -> Array:
	return TABLE.filter(func(r): return not r.get("farm", false) and not r.get("chosen", false)).map(func(r): return r.role)
