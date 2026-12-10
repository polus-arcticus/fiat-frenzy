## Who can come to live in a tent: the workers a town is made of, one table. The player chooses who each tent they put up is
## for (Lodging.add_tent); each sets up what it keeps (a premises, a stand, a runner's cart) and moves in. The table's order is
## the order a town is grown in when nobody is choosing (Atom.grow: tests and benches). A new worker is
## a row (and its Catalog kind).
##
## A row: role (a Catalog kind, a premises, "runner", or a gardener's), group (which of GROUPS the tent screen lists them
## under), title, brings (what they bring, in words), covers (which of a town's NEEDS they see to, or ""), camp (a stall that works the street's scrap, with its pile beside
## it: Camp.pitch, kept by someone called `title`), farm (a gardener: a victory garden of `crop` on ground within walking
## reach, in the park the tent city is in or on allotment and glasshouse land: Lodging), mine (a miner: a pit digging `ore` on
## mining ground within walking reach, a quarry or a mapped shaft or well: Lodging), chosen (only ever chosen: a town
## grown without choosing has none).
class_name Workers
extends RefCounted

## The rows, in order: each trade's `work` section (Trades), with its role. (A new worker is a row there.)
static var TABLE: Array = Trades.workers()
## The headings the tent screen lists them under, in order.
const GROUPS := [
	{"id": "services", "title": "Town services"},
	{"id": "food", "title": "Food and drink"},
	{"id": "trades", "title": "Trades"},
	{"id": "mining", "title": "Mining"},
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
	if kind.ends_with("_pit"):  # (a miner's: every resource's)
		return "miner"
	return "scrap_camp" if kind in ["skate_shop", "bike_shop"] else kind


## The workers a town grown without choosing is made of, in order: everyone but those who need land of their own, and those
## only ever chosen.
static func default_roles() -> Array:
	return TABLE.filter(func(r): return not r.get("farm", false) and not r.get("mine", false) and not r.get("chosen", false)).map(func(r): return r.role)
