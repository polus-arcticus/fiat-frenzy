## Who can come to live in a tent: the workers a town is made of, one table. The player chooses who each tent they put up is
## for (Lodging.add_tent); each sets up what it keeps (a premises, a stand, a runner's cart) and moves in. The table's order is
## the order a town is grown in when nobody is choosing (Atom.grow: tests and benches). A new worker is
## a row (and its Catalog kind).
##
## A row: role (a Catalog kind, a premises, "runner", or "farmer"), title, brings (what they bring, in words), covers (which of
## a town's NEEDS they see to, or ""), unique (one a town), camp (a stall that works the street's scrap, with its pile beside
## it: Camp.pitch, kept by someone called `title`), farm (they work farm land within walking reach, one a farm).
class_name Workers
extends RefCounted

const TABLE := [
	{"role": "bottle_depot", "title": "Depot attendant", "brings": "takes the town's bottles for cash", "covers": "bottles", "unique": true},
	{"role": "first_aid", "title": "Medic", "brings": "looks after whoever collapses", "covers": "care", "unique": true},
	{"role": "runner", "title": "Cart runner", "brings": "fetches the stands' goods from the bins", "covers": "hauling"},
	{"role": "lemonade_stand", "title": "Lemonade seller", "brings": "lemonade, of water and leftovers", "covers": "drink"},
	{"role": "bakery", "title": "Baker", "brings": "bread, of leftovers", "covers": "food"},
	{"role": "thrift_stall", "title": "Thrift seller", "brings": "old coats, of scrap", "camp": true},
	{"role": "scrap_camp", "title": "Camp keeper", "brings": "old skateboards of scrap, and bikes at level 2", "camp": true},
	{"role": "farmer", "title": "Farmer", "brings": "grain or cotton, off farm land near", "farm": true},
]
## What a town can't do without, as the tent screen names it when nobody sees to it.
const NEEDS := ["hauling", "drink", "food", "bottles", "care"]


## The row of `role`, or {}.
static func row(role: String) -> Dictionary:
	for r in TABLE:
		if r.role == role:
			return r
	return {}


## The role whose trade a business of `kind` is in: its own, but for the farms (a farmer's) and the story's board and bike
## shops (a camp keeper's). Its keeper is named and dressed by it.
static func trade_of(kind: String) -> String:
	if kind.ends_with("_farm"):
		return "farmer"
	return "scrap_camp" if kind in ["skate_shop", "bike_shop"] else kind


## The workers a town grown without choosing is made of, in order: everyone but those who need land of their own.
static func default_roles() -> Array:
	return TABLE.filter(func(r): return not r.get("farm", false)).map(func(r): return r.role)
