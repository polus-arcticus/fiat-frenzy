## A machine, like Planet Crafter's recycler: an input inventory, an output inventory, a recipe.
## Its owner (a vendor drone) keeps the input inventory stocked from suppliers; the recipe turns
## the inputs into the output item at `rate` a minute; the output inventory offers it to drones.
##
## The price follows Pricing.after_craft, and its floor is what the inputs last cost, so a dear
## purchase raises the floor. A craft with an input missing doesn't happen at all.
## A machine that isn't `working` is broken or boarded up: it offers nothing until its owner repairs it.
## It composes an Equity (the player's share), a Rank (how far up its kind's Ladder it is) and, for a tent city, a Residence
## (its homes). Where it is, who owns it and what it is are its Premises.
##
## A level that opens a product asks the player to choose (Rank.picks, Levels.choose): take the new product, which it can then
## be switched to and back (make), or work on what it makes now, FASTER by that much or LEANER on materials.
class_name Machine
extends Premises

const DERIVED := ["shelter", "level", "compost_bonus", "_products", "_products_for", "_products_rank",
	"_products_level", "_products_picks", "_products_n"]  # what a save leaves out: computed (Snapshot)

const LOW_CRAFTS := 3  # an input shows as low under this many crafts' worth (low_on)
const FASTER := 1.5        # a product worked on to be faster is made this many times as fast
const LEANER := 1.0 / 3.0  # one worked on to be leaner saves this share of its materials

var item: String  # what it is making now (one of products())
var working := false
var input := Inventory.new()
var output := Inventory.new()
var recipe := {}
var wares := {}  # what else it makes and sells, ware -> recipe (MachineDef.wares: the tent city's tents and barrel fires)
var input_cost := {}  # raw -> what a unit cost last time
var rate_per_min := 6.0
var craft_progress := 0.0
var compost_bonus := 0.0  # how much further a wasteman's area makes its compost go (Areas; kept up to date, not saved)
var spared := {}  # raw -> the part of a unit a lean recipe has saved up toward the next whole one
var sorted := false  # it makes what it makes of sorted scrap (MachineDef.sorted: Levels sets it when a sorting line works near)
var _rng: RandomNumberGenerator = null  # a sorting line's own dice (seeded by its uid: the same every run)
var price := 0.0
var kept := {}  # product -> what it sold at when the shop was switched from it (what is left of it sells at that)
var tick := 0.1
var repair_cost := 0.0
var equity := Equity.new()
var rank := Rank.new()      # how far up its ladder it is (see Levels)
## The level it has reached. Read only: Levels raises it (Rank). Not saved (DERIVED).
var level: int:
	get:
		return rank.level
var plots := 1              # a farm: how many plots of its ground it works (MachineDef.by_area)
var crop: Crop = null       # a farm's crop (it grows in stages and comes in whole: Crops); null for any other machine
var residence: Residence = null  # a tent city's homes (see Lodging); null for any other machine
## Its residence's shelter, or null: what warms and beds people, as a barrel fire's does (so whatever treats the two alike asks
## either for its `shelter`). Read only; not saved (DERIVED).
var shelter: Shelter:
	get:
		return residence.shelter if residence != null else null

var sold_total := 0
var crafted_total := 0
var revenue_total := 0.0
var line: Array[Drone] = []   # the customers queuing for it, the one being served first (see Queueing)
var service_left := -1.0      # how long the one at the front still has to be served; below zero: nobody is being
var _products: Array = []     # products(), kept, and what it was worked out for
var _products_for := ""
var _products_rank: Rank = null
var _products_level := 0
var _products_picks: Array = []
var _products_n := 0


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
	if not def().sorts.is_empty():  # (a sorting line starts empty: it has sorted nothing yet)
		output.counts.clear()
		input.counts.clear()
	price = Catalog.base_price(item) if def().flat_price else floor_price()  # a flat-price shop keeps the item's price
	refit()


## Everything about its kind (Catalog).
func def() -> MachineDef:
	return Catalog.machine(kind)


## Where its charging post stands, or Vector2(INF, INF) for a kind with none (MachineDef.port).
func port_pos() -> Vector2:
	var at: Vector2 = def().port
	return Vector2(INF, INF) if at == Vector2.ZERO else pos + front.orthogonal() * at.x + front * at.y


## Where its pedal machine stands, or Vector2(INF, INF) for a kind with none (MachineDef.pedal).
func pedal_pos() -> Vector2:
	var at: Vector2 = def().pedal
	return Vector2(INF, INF) if at == Vector2.ZERO else pos + front.orthogonal() * at.x + front * at.y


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
	for sorted_kind in d.sorts:  # (the sorting line sells each kind it sorts off its shelf, the first as its item)
		if sorted_kind != item:
			wares[sorted_kind] = {}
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


## What it can be set to make: its kind's item, then whatever of its levels' products the player has taken (and what it is
## making, however it came to). One entry: nothing to switch between.
## (Asked of every stand by everyone who shops, so it is kept until what it depends on changes: read it, never change it.)
func products() -> Array:
	# (Kept for this item, rank, level and list of picks; the size too, as a pick is appended to the same list.)
	if _products_for == item and is_same(_products_rank, rank) and _products_level == rank.level \
			and is_same(_products_picks, rank.picks) and _products_n == rank.picks.size() and not _products.is_empty():
		return _products
	var out: Array = [def().item]
	for p in def().ladder.opened(level):
		if rank.took("open", p) or p == item:
			out.append(p)
	_products = out
	_products_for = item
	_products_rank = rank
	_products_level = rank.level
	_products_picks = rank.picks
	_products_n = rank.picks.size()
	return out


## How many times a minute it would make `product` at its level.
func rate_of(product: String) -> float:
	var d := def()
	var ground := plots if d.by_area else 1
	return float(d.recipe_of(product).rate) * ground * pow(1.25, level - 1) * (FASTER if rank.took("faster", product) else 1.0)


## The share of `product`'s materials it saves.
func saving(product: String) -> float:
	return LEANER if rank.took("leaner", product) else 0.0


## Switches to making `product`, one of its products(). Returns whether it changed. What it had made stays on the shelf.
func make(product: String) -> bool:
	if product == item or not product in products():
		return false
	kept[item] = price
	item = product
	recipe = inputs_of(item).duplicate()
	for raw in recipe:
		if not input_cost.has(raw):
			input_cost[raw] = Catalog.base_price(raw)
	# (A flat-price shop asks the item's price; any other, no less than what the inputs cost.)
	price = Catalog.base_price(item) if def().flat_price else maxf(float(kept.get(item, _opening_price(item))), floor_price())
	refit()
	return true


## What `product` takes now: its sorted inputs if sorted scrap is to be had near it (`sorted`, set by Levels), else its raw ones.
func inputs_of(product: String) -> Dictionary:
	if sorted and def().sorted.has(product):
		return def().sorted[product]
	return def().recipe_of(product).inputs


## Sorted scrap has come within reach (or gone): it makes what it makes of that, or of the raw scrap, from now on.
func set_sorted(on: bool) -> void:
	if on == sorted:
		return
	sorted = on
	recipe = inputs_of(item).duplicate()
	for raw in recipe:
		if not input_cost.has(raw):
			input_cost[raw] = Catalog.base_price(raw)
	if not def().flat_price:
		price = maxf(price, floor_price())
	refit()


## Does it do its work? Everything does, but a sorting line before its level (it is the kiosk, until then).
func active() -> bool:
	return def().sorts.is_empty() or level >= def().sorts_from


## What its next level is waiting on, if one is paid for: item -> units (LevelDef.materials), else nothing.
func materials_wanted() -> Dictionary:
	return def().ladder.next(level).materials if rank.ordered() and def().ladder.next(level) != null else {}


## Units of `raw` it holds toward its order, over what its own crafts keep in hand.
func materials_in(raw: String) -> int:
	return maxi(0, input.count(raw) - per_craft(raw) * crafts_held())


## Is `raw` something its order is waiting on: a material its next level names, or the sorted scrap that stands in for scrap?
func ordering(raw: String) -> bool:
	var wanted := materials_wanted()
	return wanted.has(raw) or (raw == def().level_scrap and wanted.has("scrap"))


## How much of the level material `raw` it holds, in that material's units: sorted scrap counts toward "scrap" at
## MachineDef.SCRAP_WORTH a piece.
func materials_held(raw: String) -> int:
	var held := materials_in(raw)
	if raw == "scrap" and def().level_scrap != "":
		held += materials_in(def().level_scrap) * MachineDef.SCRAP_WORTH
	return held


## Uses up `n` of the level material `raw`: for scrap, its sorted pieces first, then raw for the rest.
func use_materials(raw: String, n: int) -> void:
	if raw == "scrap" and def().level_scrap != "":
		var pieces := mini(materials_in(def().level_scrap), ceili(float(n) / MachineDef.SCRAP_WORTH))
		input.take(def().level_scrap, pieces)
		n = maxi(0, n - pieces * MachineDef.SCRAP_WORTH)
	input.take(raw, n)


## How many crafts' worth of each input it keeps in hand: one more a level, and (switched to something of a small shelf) no more
## than would fill it.
func crafts_held() -> int:
	if not active():
		return 0  # (a sorting line before its level wants nothing but what its level waits on)
	var crafts := def().stock_crafts + level - 1
	return mini(crafts, capacity()) if item != def().item else crafts


## The most tents a tent city holds at its level.
func tent_room() -> int:
	return int(def().ladder.stat(level, "cap", def().cap))


## How many a craft makes: one, unless its recipe says (lemonade: four glasses from a strawberry and four of water).
func makes() -> int:
	return int(def().recipe_of(item).get("makes", 1))


## What one unit costs to make: the inputs of a craft at what they last cost (delivered), shared among what it makes, and the
## value its making adds (Pricing.MARKUP).
func floor_price() -> float:
	var t := 0.0
	for raw in recipe:
		t += recipe[raw] * input_cost[raw]
	return t * (1.0 - saving(item)) * Pricing.MARKUP / float(makes())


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


## What else its item can be made of (MachineDef.alts, or its product's `alts`): [] if nothing.
func alts() -> Array:
	return def().recipe_of(item).get("alts", [])


## What it makes of now: its recipe, unless it has not got a craft's worth of that and has of an alternative (alts()), the first
## of which it has then does instead. (All are held in store: Machine.refit, per_craft.)
func working_recipe() -> Dictionary:
	if _has_for(recipe):
		return recipe
	for other in alts():
		if _has_for(other):
			return other
	return recipe


## Every input it takes, one stream each: its recipe's, then those only an alternative names (Lockers gives each its own
## container, and a line from it to the work).
func streams() -> Array:
	var out: Array = recipe.keys()
	for other in alts():
		for raw in other:
			if not raw in out:
				out.append(raw)
	return out


func _has_for(r: Dictionary) -> bool:
	return r.keys().all(func(raw): return input.count(raw) >= int(r[raw]))


## Units of `raw` one round of crafting takes: one of its item and one of each ware (what its input store is sized by).
func per_craft(raw: String) -> int:
	var n: int = int(recipe.get(raw, 0))
	for other in alts():
		n = maxi(n, int(other.get(raw, 0)))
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


## What its owner must have to mend it: the repair, and what they keep back for groceries.
func repair_needs() -> float:
	return repair_cost + Drone.RESERVE


## Is it running low on the input `raw` (under LOW_CRAFTS crafts' worth in hand)? What the panels warn of.
func low_on(raw: String) -> bool:
	return input.count(raw) < int(recipe.get(raw, 0)) * LOW_CRAFTS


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
	var inputs: Dictionary = inputs_of(product)
	var cost := 0.0
	for raw in inputs:
		cost += inputs[raw] * Catalog.base_price(raw)
	return maxf(Catalog.base_price(product), cost * Pricing.MARKUP / float(def().recipe_of(product).get("makes", 1)))


## What the business is worth to buy into: by its level (Equity).
func value() -> float:
	return Equity.value(level)


## How many more dollars can be invested before the player owns the most they can: just under half (Equity).
func investable() -> float:
	return equity.room(level)


## Puts its numbers to what its level and product say: more output a minute and one more slot of shelf per level above the first
## (a thing a level opened has its own shelf, whatever the level), room for one more craft's worth of each input, room for what
## its order is waiting on, and a tent city's warmth. Called whenever one of those changes.
func refit() -> void:
	var d := def()
	var ground := plots if d.by_area else 1
	rate_per_min = rate_of(item)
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
	for other in alts():
		for raw in other:
			if not raw in raws:
				raws.append(raw)
	for ware in wares:
		for raw in wares[ware]:
			if not raw in raws:
				raws.append(raw)
	for raw in raws:
		input.caps[raw] = per_craft(raw) * crafts_held()
	var wanted := materials_wanted()
	for raw in wanted:
		input.caps[raw] = per_craft(raw) * crafts_held() + int(wanted[raw])
	_share_scrap_room()
	refresh()


# While a level waits on scrap that a sorted kind can stand in for, either will do: the room for each is what the other has
# not brought. Redone whenever either's store changes (a delivery, a craft).
func _share_scrap_room() -> void:
	var kind := def().level_scrap
	var wanted := materials_wanted()
	if kind == "" or not wanted.has("scrap"):
		return
	var asked := int(wanted.scrap)
	input.caps["scrap"] = per_craft("scrap") * crafts_held() + maxi(0, asked - materials_in(kind) * MachineDef.SCRAP_WORTH)
	input.caps[kind] = per_craft(kind) * crafts_held() + ceili(float(maxi(0, asked - materials_in("scrap"))) / MachineDef.SCRAP_WORTH)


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
	_share_scrap_room()
	refresh()
	if not def().flat_price:
		price = maxf(price, floor_price())


## A farm's crop has come in: `n` of its item are on the shelf.
func harvested(n: int) -> void:
	crafted_total += n


## Compost in the store makes more of the crop, whatever stage it is in: so many of a boost input (MachineDef.boost) make one
## more of the item, as long as there is room on the shelf (what does not fit waits in the store).
func _compost() -> void:
	var boost := def().boost
	for raw in boost:
		var per := maxi(1, ceili(float(boost[raw]) / (1.0 + compost_bonus)))  # (a wasteman near makes it go further: Areas)
		var gives: int = int(def().boost_makes.get(raw, 1))
		while input.count(raw) >= per and stock() + gives <= capacity():
			input.take(raw, per)
			harvested(output.add(item, gives))


func step(dt: float) -> void:
	if working and crop != null:
		crop.step(self, dt)
		_compost()
	elif working and active():
		craft_progress += rate_per_min * dt / 60.0 / float(makes())  # (the rate is units a minute: a craft may make several)
		while craft_progress >= 1.0:
			craft_progress -= 1.0
			craft()
	refresh()


## The sorting line's craft: a scrap in, a piece of a random kind out (of those with room on their shelf).
func _sort() -> void:
	if input.count("scrap") < 1:
		return
	var kinds: Array = def().sorts.filter(func(k): return output.count(k) < int(output.caps.get(k, 0)))
	if kinds.is_empty():
		return
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = uid.hash()
	input.take("scrap", 1)
	harvested(output.add(kinds[_rng.randi_range(0, kinds.size() - 1)], 1))


## Is there a craft under way: working, with the materials for the next one and room on the shelf for what it makes? (What
## a stand's view animates by.) Not a farm, a home or a sorting line, which make nothing this way.
func making() -> bool:
	if not working or not active() or crop != null or residence != null or not def().sorts.is_empty():
		return false
	var r := working_recipe()
	return stock() + makes() <= capacity() and r.keys().all(func(raw): return input.count(raw) >= int(r[raw]) - floori(float(spared.get(raw, 0.0)) + r[raw] * saving(item) + 0.001))


func craft() -> void:
	if not def().sorts.is_empty():
		_sort()
		return
	_craft_ware()
	_share_scrap_room()
	if residence != null or crop != null:
		return  # (a tent city's own item is its beds: nothing to make; a farm's grows, and comes in whole: Crop)
	var use := {}  # raw -> the whole units this craft takes
	var left := {}
	var made_of := working_recipe()
	for raw in made_of:
		var owed: float = float(spared.get(raw, 0.0)) + made_of[raw] * saving(item)
		var whole := floori(owed + 0.001)
		use[raw] = int(made_of[raw]) - whole
		left[raw] = owed - whole
		if input.count(raw) < use[raw]:
			return
	price = Pricing.after_craft(price, floor_price(), tick, stock(), capacity())
	if stock() + makes() > capacity():
		return
	for raw in made_of:
		input.take(raw, use[raw])
		spared[raw] = left[raw]
	output.add(item, makes())
	crafted_total += makes()
	_share_scrap_room()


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
