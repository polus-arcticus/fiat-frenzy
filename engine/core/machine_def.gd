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
## one product at a time, the player's choice (Machine.make); what is on the shelf stays for sale. "makes": how many a craft
## makes, if not one. "supply": what must be made
## near it, units a minute, before it can be set to it: item -> units (Levels.short_supply).
var products := {}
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
## A miner's pit (Catalog.MINES): it digs its item out of the ground, and only stands on mining ground (OsmFarms.MINING: a quarry,
## a mapped shaft or well), whatever the map says that ground holds. It makes its item from nothing, at a flat price, and climbs
## from a hobbyist's pit to a mine by its ladder.
var mine := false
## A victory garden, not a farm: its one bed is the small square behind its stand, and no ground is counted.
var garden := false
## Inputs it works without, and does better with: raw -> how many of it make one more of its item (a farm's or garden's compost:
## three leftovers, one more of the crop: Catalog.COMPOST, Machine.step). Runners bring them only from a bin that has plenty, and when nothing
## needs them more (Hauling).
var boost := {}
var boost_cap := 10  # how many of each it holds
var footprint := {"boxes": [[0.0, 0.0, 1.1, 0.45]]}
## Where its charging post for the hero's phone stands (Phone): x across its front, y toward its customers. ZERO: it has none.
var port := Vector2.ZERO
## What it does to the ground round it while it works (Areas): effect kind -> {radius metres, amount}.
var area := {}
## Where its pedal machine stands (Phone: a bike on a stand that charges the phone, for hunger), same frame. ZERO: it has none.
var pedal := Vector2.ZERO


func _init(machine_id: String, display_name: String, made: String) -> void:
	id = machine_id
	name = display_name
	item = made


## What its level-1 item can be made of instead (inputs -> units, like `inputs`): a smithy's copper of ore, or of sorted metal
## scrap. A list, each one a whole set of inputs (a fertilizer works': leftovers, or compost). A product's own `alts` says the same
## of it. A craft uses `inputs` if it has them, else the first of these it has (Machine.working_recipe), and it holds a store of all.
var alts: Array = []
## What one of a boost input (`boost`) makes of the item, where not one: fertilizer, which is worth several of the compost it
## takes the place of.
var boost_makes := {}


## How `product` is made: {"inputs", "rate", "cap", "supply", and "alts" (the other inputs it may be made of), "makes"}.
func recipe_of(product: String) -> Dictionary:
	return products.get(product, {"inputs": inputs, "alts": alts, "rate": rate, "cap": cap, "supply": {}})


## Everything it can ever make, its level-1 item first.
func all_products() -> Array:
	return [item] + products.keys()


## The sorting line (the recycling center's): the kinds a piece of scrap sorts into, at random, one piece out for one in. It
## sorts only from `sorts_from` (its level). The attendant who owns it is the town's fund, and levels on it (`fund`), needs or none.
var sorts: Array = []
var sorts_from := 2
var fund := false
## What a business makes instead when sorted scrap is to be had near it (a working sorting line: Levels): product -> inputs. A
## product it doesn't name keeps its raw ones.
var sorted := {}
## The sorted scrap its levels take in place of raw ("" for none): a piece counts as SCRAP_WORTH of the scrap a level asks
## for, and the two mix. (A third of what is sorted is of one kind, so a piece costs about three of raw: the saving.)
var level_scrap := ""
const SCRAP_WORTH := 10


## What a business of this kind is called at `level`.
func name_at(level: int) -> String:
	var called: String = ladder.at(level, "name")
	return called if called != "" else name
