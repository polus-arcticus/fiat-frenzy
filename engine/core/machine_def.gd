## Everything the game knows about one kind of business, in one place: what it makes, what that takes, how
## fast, what it costs to get running, and the shape it takes up on the ground. Built by Catalog.
##
## item, inputs, rate, cap: what it makes at level 1, from how much of what a craft, crafts a minute, and its shelf (10 items
## to a slot, so the bakery's 50 is 5 slots); for a tent city, the most tents it holds. tick: MIN_TICK of the price rule.
## repair: what it costs its owner to get it running (and so what a stake in it costs). warm: warmth a second for a drone
## sheltering there (tents). flat_price: it sells at the item's price and never changes it (the bike shop). rich: its owner
## has no needs. trade: the line of business it is in ("bread", "drinks").
## ladder: its levels (Ladder); products: what those open besides its `item`.
##
## footprint: [x, z, half-width, half-depth] boxes and [x, z, radius] circles in its own frame (x across the
## front, z back; the front is -z); a tent is "tent": [half-width, z of the open end, z of the back wall].
class_name MachineDef
extends RefCounted

var id := ""
var name := ""
var item := ""
var inputs := {}
var rate := 6.0
var cap := 10
var tick := 0.1
var repair := 40.0
var warm := 0.0
var flat_price := false
var rich := false
var trade := ""
## Its levels, bottom up: what each asks for, opens and changes. A business with one row never levels.
var ladder := Ladder.new()
## The other things it can make once a level opens them (LevelDef.opens): item -> {"inputs", "rate", "cap", "supply"}. It makes
## one product at a time, the player's choice (Machine.make); what is on the shelf stays for sale. "supply": what must be made
## near it, units a minute, before it can be set to it: item -> units (Levels.short_supply).
var products := {}
## Who brings each input in: "runner" (the cart runners haul it, from a bin or from another business's shelf: Hauling) or
## "owner" (the owner walks over and buys it, a unit at a time: Supply.restock_job). An input not named here: the runners bring
## what the bins give, the owner buys the rest (fetched_by).
var fetch := {}
## How many crafts' worth of each input it holds (one more per level). Six, so a van visit or a runner's trip goes further; more
## where a craft takes two goods that come on two trips (lemonade: one load of each makes a cart's worth).
var stock_crafts := 6
## Other things it makes and sells besides its `item`: ware -> its recipe (the tent city's tents and barrel fires, of scrap). Each
## sells at its flat price (ItemDef.price), on a shelf of `ware_cap`; a craft makes one, the emptiest (see Machine.craft).
var wares := {}
var ware_cap := 3
## A farm: its rate and shelf are for one plot of its ground (OsmFarms.PLOT), and it works as many as it has (Machine.plots).
## It crafts nothing: its crop grows in stages and comes in whole (Crops, Crop); the rate is what that averages.
var by_area := false
## Inputs it works without, and does better with: raw -> the extra units of its item one of them adds to the harvest (a farm's
## compost, put on as its crop is fed). Runners bring them only from a bin that has plenty, and when nothing needs them more
## (Hauling).
var boost := {}
var boost_cap := 6  # how many of each it holds
var footprint := {"boxes": [[0.0, 0.0, 1.1, 0.45]]}


func _init(machine_id: String, display_name: String, made: String) -> void:
	id = machine_id
	name = display_name
	item = made


## How `product` is made: {"inputs", "rate", "cap", "supply"}.
func recipe_of(product: String) -> Dictionary:
	return products.get(product, {"inputs": inputs, "rate": rate, "cap": cap, "supply": {}})


## Everything it can ever make, its level-1 item first.
func all_products() -> Array:
	return [item] + products.keys()


## What a business of this kind is called at `level`.
func name_at(level: int) -> String:
	var called: String = ladder.at(level, "name")
	return called if called != "" else name


## Who brings `raw` in: "runner" or "owner" (see `fetch`).
func fetched_by(raw: String) -> String:
	if fetch.has(raw):
		return fetch[raw]
	var def := Catalog.item(raw)
	return "runner" if def != null and def.scavenged else "owner"
