## A machine, like Planet Crafter's recycler: an input inventory, an output inventory, a recipe.
## Its owner (a vendor drone) keeps the input inventory stocked from suppliers; the recipe turns
## the inputs into the output item at `rate` a minute; the output inventory offers it to drones.
##
## The price follows Pricing.after_craft, and its floor is what the inputs last cost, so a dear
## purchase raises the floor. A craft with an input missing doesn't happen at all.
## A machine that isn't `working` is broken or boarded up: it offers nothing until its owner repairs it.
## It composes an Equity (the player's share), a Rank (how far up its kind's Ladder it is) and, for a tent city, a Residence
## (its homes). Where it is, who owns it and what it is are its Premises. What its level opens, it can be switched to (make).
class_name Machine
extends Premises

var item: String  # what it is making now (one of products())
## How two saves of the same business combine (see Merge): sales add up, it is working if either save repaired it, and its
## rank is merged by Rank's own table (Merge.settle then makes the rest of it agree: see refit).
const MERGE := {"sold_total": "sum", "crafted_total": "sum", "revenue_total": "sum", "working": "any", "price_peak": "max"}  # (a farm's plots are its map's)

var working := false
var input := Inventory.new()
var output := Inventory.new()
var recipe := {}
var wares := {}  # what else it makes and sells, ware -> recipe (MachineDef.wares: the tent city's tents and barrel fires)
var input_cost := {}  # raw -> what a unit cost last time
var rate_per_min := 6.0
var craft_progress := 0.0
var price := 0.0
var kept := {}  # product -> what it sold at when the shop was switched from it (what is left of it sells at that)
var tick := 0.1
var repair_cost := 0.0
var equity := Equity.new()
var growth := Growth.new()  # shared with its owner once it has one (World.add_vendor)
var rank := Rank.new()      # how far up its ladder it is (see Levels)
## The level it has reached. Read only: Levels raises it (Rank). Snapshot.DERIVED.
var level: int:
	get:
		return rank.level
var plots := 1              # a farm: how many plots of its ground it works (MachineDef.by_area)
var crop: Crop = null       # a farm's crop (it grows in stages and comes in whole: Crops); null for any other machine
var residence: Residence = null  # a tent city's homes (see Lodging); null for any other machine
## Its residence's shelter, or null: what warms and beds people, as a barrel fire's does (so whatever treats the two alike asks
## either for its `shelter`). Read only; Snapshot.DERIVED.
var shelter: Shelter:
	get:
		return residence.shelter if residence != null else null

var price_peak := 0.0
var sold_total := 0
var crafted_total := 0
var revenue_total := 0.0
var line: Array[Drone] = []   # the customers queuing for it, the one being served first (see Queueing)
var service_left := -1.0      # how long the one at the front still has to be served; below zero: nobody is being


## `stocked`: starts with half a shelf of leftovers in the output inventory, and two crafts' worth of inputs.
func _init(machine_kind := "bakery", owner_uid := "", at := Vector2.ZERO, is_working := false, stocked := true) -> void:
	owner = owner_uid
	pos = at
	working = is_working
	_take_def(machine_kind)
	output.caps[item] = def().cap
	if stocked and residence == null:  # (a tent city's beds are homes: nothing on its shelf but its wares)
		output.add(item, maxi(capacity() / 2, 1))
	for raw in recipe:
		input_cost[raw] = Catalog.base_price(raw)
		input.add(raw, recipe[raw] * 2)
	for ware in wares:
		output.caps[ware] = def().ware_cap
		output.add(ware, 1)  # (one of each made already, wrecked or not: the keeper had them before the hero came)
	price = Catalog.base_price(item) if def().flat_price else floor_price()  # a flat-price shop keeps the item's price
	price_peak = price
	refit()


## Everything about its kind (Catalog).
func def() -> MachineDef:
	return Catalog.machine(kind)


## What it is called at its level.
func display_name() -> String:
	return def().name_at(level)


# Takes on the numbers of `machine_kind` from the Catalog (what it makes, from what, how fast; its trade).
func _take_def(machine_kind: String) -> void:
	kind = machine_kind
	var d := def()
	trade = d.trade
	item = d.item
	recipe = d.inputs.duplicate()
	wares = d.wares.duplicate(true)
	rate_per_min = d.rate
	tick = d.tick
	repair_cost = d.repair
	if d.warm > 0.0:  # a tent city: its homes
		residence = Residence.new(d.cap, d.warm, pos)
	if d.by_area:
		crop = Crop.new()


## Which model it wears (the machine view's names): its level's, else its kind's.
func look() -> String:
	var worn: String = def().ladder.at(level, "look")
	return worn if worn != "" else kind


## What it can be set to make at its level: its kind's item, then whatever its levels have opened. One entry: nothing to choose.
func products() -> Array:
	return [def().item] + def().ladder.opened(level)


## Switches to making `product`, one of its products(). Returns whether it changed. What it had made stays on the shelf.
func make(product: String) -> bool:
	if product == item or not product in products():
		return false
	kept[item] = price
	item = product
	recipe = def().recipe_of(item).inputs.duplicate()
	for raw in recipe:
		if not input_cost.has(raw):
			input_cost[raw] = Catalog.base_price(raw)
	# (A flat-price shop asks the item's price; any other, no less than what the inputs cost.)
	price = Catalog.base_price(item) if def().flat_price else maxf(float(kept.get(item, _opening_price(item))), floor_price())
	refit()
	return true


## What its next level is waiting on, if one is paid for: item -> units (LevelDef.materials), else nothing.
func materials_wanted() -> Dictionary:
	return def().ladder.next(level).materials if rank.ordered() and def().ladder.next(level) != null else {}


## Units of `raw` it holds toward its order, over what its own crafts keep in hand.
func materials_in(raw: String) -> int:
	return maxi(0, input.count(raw) - per_craft(raw) * crafts_held())


## How many crafts' worth of each input it keeps in hand: one more a level, and (switched to something of a small shelf) no more
## than would fill it.
func crafts_held() -> int:
	var crafts := def().stock_crafts + level - 1
	return mini(crafts, capacity()) if item != def().item else crafts


## Who brings `raw` in: "runner" or "owner". What an order waits on, the runners bring.
func fetched_by(raw: String) -> String:
	return "runner" if materials_wanted().has(raw) else def().fetched_by(raw)


## The most tents a tent city holds at its level.
func tent_room() -> int:
	return int(def().ladder.stat(level, "cap", def().cap))


## What the inputs of one craft cost, at what they last cost.
func floor_price() -> float:
	var t := 0.0
	for raw in recipe:
		t += recipe[raw] * input_cost[raw]
	return t


func stock() -> int:
	return output.count(item)


func capacity() -> int:
	return output.caps[item]


## Is there one of `wanted` to be had: what it makes, one of its wares, or what is left of something it was switched from. (A
## tent city's beds are homes, not for sale.)
func offers(wanted: String) -> bool:
	if not wares.has(wanted) and wanted != item and not wanted in products():
		return false
	return working and (residence == null or wares.has(wanted)) and output.count(wanted) >= 1


## Units of `raw` one round of crafting takes: one of its item and one of each ware (what its input store is sized by).
func per_craft(raw: String) -> int:
	var n: int = recipe.get(raw, 0)
	for ware in wares:
		n += int(wares[ware].get(raw, 0))
	return n


## The tent city takes up the ground of its whole row (Residence.footprint); anything else, its kind's shape.
func solid() -> Footprint:
	if residence == null:
		return super()
	if _solid == null:
		_solid = residence.footprint(self)
	return _solid


## What it has a place for on its counter, sold out or not: its products (a tent city's beds are not for sale), then its wares.
func for_sale() -> Array:
	return ([] if residence != null else products()) + wares.keys()


func price_of(wanted: String) -> float:
	if wares.has(wanted):
		return Catalog.base_price(wanted)
	return price if wanted == item else float(kept.get(wanted, _opening_price(wanted)))


# What it asks for `product` before it has ever made one: the item's price, or what its inputs cost to begin with if more.
func _opening_price(product: String) -> float:
	if def().flat_price:
		return Catalog.base_price(product)
	var inputs: Dictionary = def().recipe_of(product).inputs
	var cost := 0.0
	for raw in inputs:
		cost += inputs[raw] * Catalog.base_price(raw)
	return maxf(Catalog.base_price(product), cost)


## What the business is worth: its rebuild cost plus all the money the player has given it.
func value() -> float:
	return equity.value(repair_cost, growth.xp)


## How many more dollars can be invested before the player owns the most they can (49%).
func investable() -> float:
	return equity.room(repair_cost, growth.xp)


## Puts its numbers to what its level and product say: more output a minute and one more slot of shelf per level above the first
## (a thing a level opened has its own shelf, whatever the level), room for one more craft's worth of each input, room for what
## its order is waiting on, and a tent city's warmth. Called whenever one of those changes.
func refit() -> void:
	var d := def()
	var ground := plots if d.by_area else 1
	rate_per_min = float(d.recipe_of(item).rate) * ground * pow(1.25, level - 1)
	for p in products():
		output.caps[p] = d.cap * ground + Stacks.SIZE * (level - 1) if p == d.item else int(d.products[p].cap)
	input.caps.clear()
	for raw in d.boost:
		input.caps[raw] = d.boost_cap
	if residence != null:
		residence.shelter.capacity = residence.tents  # (a tent city's tents are built, not grown: see Lodging)
		residence.shelter.warm_rate = float(d.ladder.stat(level, "warm", d.warm))
		_solid = null
	var raws := recipe.keys()
	for ware in wares:
		for raw in wares[ware]:
			if not raw in raws:
				raws.append(raw)
	for raw in raws:
		input.caps[raw] = per_craft(raw) * crafts_held()
	var wanted := materials_wanted()
	for raw in wanted:
		input.caps[raw] = per_craft(raw) * crafts_held() + int(wanted[raw])
	refresh()


## Keeps the logistics flags honest: what this machine wants delivered and what it offers.
func refresh() -> void:
	output.offer = {item: stock()} if working and residence == null else {}
	if working:
		for ware in wares:
			output.offer[ware] = output.count(ware)
		if residence == null:
			for p in products():  # (left from before it was switched)
				if p != item and output.count(p) > 0:
					output.offer[p] = output.count(p)
	input.want = {}
	for raw in input.caps:  # (its recipe's inputs, and what its order waits on)
		input.want[raw] = input.room(raw)


## Takes delivery of an input and remembers what it cost. A dearer load lifts the price to the new floor at once (a small
## load carries the runner's flat fee over fewer units), so the shop never sells below what its inputs cost it. A load it has
## paid for already (bought off a shelf) it takes whether or not there is room.
func receive(raw: String, n: int, unit_price: float, paid_for := false) -> void:
	if paid_for:
		input.counts[raw] = input.count(raw) + n
	else:
		input.add(raw, n)
	input_cost[raw] = unit_price
	if not def().flat_price:
		price = maxf(price, floor_price())


## A farm's crop has come in: `n` of its item are on the shelf.
func harvested(n: int) -> void:
	crafted_total += n


func step(dt: float) -> void:
	if working and crop != null:
		crop.step(self, dt)
	elif working:
		craft_progress += rate_per_min * dt / 60.0
		while craft_progress >= 1.0:
			craft_progress -= 1.0
			craft()
	refresh()


func craft() -> void:
	_craft_ware()
	if residence != null or crop != null:
		return  # (a tent city's own item is its beds: nothing to make; a farm's grows, and comes in whole: Crop)
	for raw in recipe:
		if input.count(raw) < recipe[raw]:
			return
	price = Pricing.after_craft(price, floor_price(), tick, stock(), capacity())
	price_peak = maxf(price_peak, price)
	if stock() >= capacity():
		return
	for raw in recipe:
		input.take(raw, recipe[raw])
	output.add(item, 1)
	crafted_total += 1


## One of its wares, if it has any: the one emptiest against its shelf that its inputs can make.
func _craft_ware() -> void:
	var best := ""
	var best_fill := 1.0
	for ware in wares:
		var fill := float(output.count(ware)) / float(output.caps.get(ware, 1))
		if fill >= best_fill:
			continue
		var can := true
		for raw in wares[ware]:
			can = can and input.count(raw) >= int(wares[ware][raw])
		if can:
			best = ware
			best_fill = fill
	if best == "":
		return
	for raw in wares[best]:
		input.take(raw, int(wares[best][raw]))
	output.add(best, 1)
	crafted_total += 1
