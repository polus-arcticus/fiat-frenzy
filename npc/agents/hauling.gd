## The cart runners' trade: salvage a load of the town's base inputs from its bins (WasteBin: scrap from the garbage, leftovers
## from the organics, water from a fountain: free to gather) and wheel it to whatever is most short of it (a shop's inputs, or
## the materials its next level waits on). Cash on delivery: the shop pays the goods' price into the town's fund
## (Deposit.fund: the bottle depot's, paid back out as deposits) and the runner's fee, the 30% hauling adds to the goods' price
## (`fee_for`); both go into what its inputs cost it (so into its floor price: a baker's bread carries its share of the runner's
## walk). A load off
## another business's shelf is the buying shop's from the shelf on: it pays the seller as the runner loads up, and the runner
## only the fee on delivery, so what a shop can have brought doesn't depend on what is in the runner's pocket. A trip is only
## planned when it is worth the walk.
##
## A runner is a business too (its cart, Drone.runner: Runner): the hero can invest in one (see Gun), and then takes their share of every
## fee.
class_name Hauling
extends Errand

## A trip waits for this much (at $2 for two, a tent city's keeper went hungry paying for it), or a store smaller than that
## filled. Only what a level waits on goes as the last few of what a
## store has room for (Machine.materials_wanted). (Topping every stall up a unit or two at a time, the runners made three times
## the trips the town needed, each paying a fee: they banked $6 a day each, and the welfare office of the day printed it.)
const MIN_LOAD := 6
## What a business does without but does better with (MachineDef.boost: a farm's compost) comes only from a bin at least this
## full, so the stalls that need it are not left short, and only when no other trip is worth taking.
const SPARE_SHARE := 0.5
const BOOST_LAST := 1000.0
const SORTED_FIRST := 10.0  # worth so much more than a like trip with raw scrap (500 m of walking: DISTANCE_COST)
## **The haulers' order of supply.** A business running low (under LOW of its shelf) comes before any that isn't; among those,
## what its product is: the classes of ORDER first, in turn, then goods by their tier (the business's level; the materials a
## level waits on count as the next tier). Among equals, the fuller and nearer trip. Compost, which nothing needs, comes last.
const ORDER := [["drink"], ["warmth", "clothes", "camping"], ["food"]]
const LOW := 0.5

func id() -> String:
	return "haul"


func wants(d: Drone) -> bool:  # (a buggy driver hauls only what they had aboard; whether there is anything is the planner's)
	return d.kind == "runner" and (not d.runner.is_buggy() or d.runner.cart.counts.values().any(func(n): return n > 0))


func job(d: Drone) -> Dictionary:
	return haul_job(d)


func still_valid(d: Drone, job_: Dictionary) -> bool:
	var t = job_.target
	var dest = job_.dest if job_.stage == "pickup" else t
	if job_.stage == "drop" and d.runner.bought.get(job_.item, {}).get("dest") == dest.uid:
		return true  # (the shop's own load, paid for: it goes in, room or not)
	if not dest.working or dest.input.room(job_.item) < 1:
		return false
	return t.offers(job_.item) if job_.stage == "pickup" else true


## A part runner `d`'s next level waits on that they can pay for now, over the reserve everyone keeps, or "" (Runner: a hauler
## fetches their own materials).
func part_wanted(d: Drone) -> String:
	if d.runner == null or d.needless:
		return ""
	for item in d.runner.materials_wanted():
		if d.wallet >= Catalog.base_price(item) + Drone.RESERVE:
			return item
	return ""


## The errand to fetch it: to the nearest business of their zone with one on its shelf, or {} while none sells it.
func rig_job(d: Drone) -> Dictionary:
	var item := part_wanted(d)
	if item == "":
		return {}
	var best: Machine = null
	for m in _w.zones.machines_in(d.zone):
		if m.offers(item) and m.price_of(item) <= d.wallet and (best == null or d.pos.distance_to(m.pos) < d.pos.distance_to(best.pos)):
			best = m
	return {"for": "rig", "target": best, "item": item} if best != null else {}


## What a runner should do next. Carrying a load: take it to the shop that wants it most. A load no shop will take just now
## stays aboard while they go on with other work in the room left over (a runner who waited on it left their town to die of
## thirst), and if that is less than a load, it is tipped out (_tip). A buggy driver only delivers. Otherwise read the freight board
## (FreightBoard) and plan the best trip on it: fetch a load at a source, wheel it to a shop asking for it. A source is a bin
## (salvaged, free) or another business's shelf: the buyer
## pays for the load there. A shop is only on the board if it is short a load (MIN_LOAD, or all the room it has left, counting
## what other runners are already bringing); the trip is only taken if its owner can pay for it and the fee.
## The sources are looked for in `from_zone` and the shops in `to_zone` (both the runner's own unless given: Borders gives them
## to plan a load across the border between two tiles).
func haul_job(d: Drone, from_zone := "", to_zone := "") -> Dictionary:
	if d.runner == null:
		return {}
	var cart := d.runner.cart
	var aboard := 0  # units held that nobody will take just now
	for item in cart.counts:
		var carried: int = cart.count(item)
		if carried <= 0:
			continue
		var dest: Machine = _bound_for(d, item) if d.runner.bought.has(item) else best_destination(d, item)
		if dest != null:
			return {"for": "haul", "stage": "drop", "target": dest, "item": item, "qty": carried}
		aboard += carried
	if aboard > 0 and d.runner.is_buggy():
		return {}
	var free := int(d.runner.rig().load) - aboard
	if aboard > 0 and free < MIN_LOAD:
		free += _tip(d)
	var trips: Array = []  # [value, job, stops]
	var board := FreightBoard.read(_w, d, from_zone if from_zone != "" else d.zone, to_zone if to_zone != "" else d.zone)
	for offer in board.offers:
		var source = offer[0]
		var item: String = offer[1]
		var bought: float = offer[2]
		if cart.count(item) > 0:
			continue  # (they hold some already, which nobody here will take)
		for request in board.requests[item]:
			var dest: Machine = request.dest
			var spare: bool = request.spare
			if dest == source or (spare and not (source is WasteBin and source.output.count(item) >= int(source.output.caps[item] * SPARE_SHARE))):
				continue
			var qty := mini(mini(request.short, free), source.output.count(item))
			qty = mini(qty, affordable(request.owner, item, bought if source is Machine else -1.0))
			if qty < request.least:
				continue
			var need: float = float(request.short) / float(dest.input.caps[item])
			var trip: float = _w.walking.effort([d.pos, source.pos, dest.pos])  # (metres on the flat: a hill counts for more)
			if to_zone == "" and not _w.needs.would_last(d, trip):
				continue  # (not half empty, that far: eat and drink first. A load over the border is Borders' to judge.)
			var value := need * 10.0 - Logistics.DISTANCE_COST * trip - (BOOST_LAST if spare else 0.0)
			if item != "scrap" and item == Catalog.machine(dest.kind).level_scrap and dest.ordering(item):
				value += SORTED_FIRST  # (a level's sorted scrap, where there is some, over carrying ten times the raw)
			trips.append([rank(dest, item, spare) + [-value], {"for": "haul", "stage": "pickup", "target": source, "dest": dest, "item": item, "qty": qty}, [source.pos, dest.pos]])
	trips.sort_custom(func(a, b): return a[0] < b[0])
	for t in trips:  # (the best of those they can get through on what they have eaten and drunk)
		if to_zone != "" or _w.needs.can_make(d, t[2]):
			return t[1]
	return {}


## Throws away what `d` holds that no shop has paid for, and so cost nobody anything. Returns the room it frees.
func _tip(d: Drone) -> int:
	var freed := 0
	for item in d.runner.cart.counts.keys():
		var n: int = d.runner.cart.count(item)
		if n > 0 and not d.runner.bought.has(item):
			d.runner.cart.take(item, n)
			freed += n
	return freed


## Where taking `item` to `dest` comes in the haulers' order: [0 if it is running low, 1 if not, 2 for what nothing needs;
## its class's place]. Lower first.
static func rank(dest: Machine, item: String, spare := false) -> Array:
	if spare:
		return [2, 0]
	var tiers := ORDER.size()
	if dest.ordering(item) and dest.per_craft(item) <= 0:  # (only its next level wants it)
		return [1, tiers + dest.level]
	var low := 0 if running_low(dest) else 1
	var cls := Catalog.class_of(dest.item)
	for k in ORDER.size():
		if cls in ORDER[k]:
			return [low, k]
	return [low, tiers + dest.level - 1]


## Is `dest` short of what it sells: its shelf (and its wares') under LOW full?
static func running_low(dest: Machine) -> bool:
	var held := 0
	var room := 0
	if dest.residence == null:  # (a tent city's own item is its beds, not something on a shelf)
		held = dest.stock()
		room = dest.capacity()
	for ware in dest.wares:
		held += dest.output.count(ware)
		room += int(dest.output.caps.get(ware, 0))
	return held < room * LOW


## The business that has paid for the `item` in `d`'s cart, if it is in their zone.
func _bound_for(d: Drone, item: String) -> Machine:
	var dest = _w.thing(d.runner.bought[item].dest)
	return dest if dest is Machine and dest.zone == d.zone else null


## The shop that most wants `item` and can pay for it, for a runner already carrying some salvaged.
func best_destination(d: Drone, item: String) -> Machine:
	var best: Machine = null
	var best_value := -INF
	for dest in _w.zones.machines_in(d.zone):
		if not dest.working or not dest.input.caps.has(item) or dest.owner == "" or dest.input.room(item) < 1:
			continue
		if affordable(_w.drone(dest.owner), item) < 1:
			continue
		var need: float = float(dest.input.room(item)) / float(dest.input.caps[item])
		var value := need * 10.0 - Logistics.DISTANCE_COST * d.pos.distance_to(dest.pos) - (BOOST_LAST if Catalog.machine(dest.kind).boost.has(item) else 0.0)
		if value > best_value:
			best_value = value
			best = dest
	return best


## What a shop's owner can spend on a delivery: their wallet less the reserve every agent keeps back for food and drink
## (Drone.RESERVE). (Cash on delivery once took the baker's last dollar, and the baker went thirsty.)
static func spendable(owner: Drone) -> float:
	return owner.wallet - (0.0 if owner.needless else Drone.RESERVE)


## What a runner is paid to move `n` units that cost `each` a unit: the value hauling adds (Pricing.MARKUP over their cost).
static func fee_for(each: float, n: int) -> float:
	return each * float(n) * (Pricing.MARKUP - 1.0)


## How many of `item` the shop's owner can pay for, with the runner's fee, at `price` a unit (its price on the shelf it comes
## off; unless given, the salvaged good's price into the town's fund). For the keeper of that fund (its sorting line) a
## salvaged good's price comes straight back, so only the fee has to be found.
func affordable(owner: Drone, item: String, price := -1.0) -> int:
	var left := spendable(owner)
	if left < 0.0:
		return 0
	var each := price * Pricing.MARKUP
	if price < 0.0:
		price = Catalog.base_price(item)
		each = fee_for(price, 1) if owner == _w.deposit.fund(owner.zone) else price * Pricing.MARKUP
	return ANY_AMOUNT if price <= 0.0 else int(left / each)


const ANY_AMOUNT := 100000  # (free goods: as many as can be carried)


## At the bin: take the load (free). At another business's shelf: the buyer pays the seller for it. At the shop: hand it over;
## the shop pays a salvaged load's price into the town's fund, and the flat fee to the runner, cash on delivery, less the heroes'
## shares of the fee (see Equity: each into their own pocket).
func complete(d: Drone, job: Dictionary) -> void:
	var item: String = job.item
	var r := d.runner
	if job.stage == "pickup":
		var source = job.target
		var qty := mini(job.qty, source.output.count(item))
		if source is Machine:
			var each: float = source.price_of(item)
			var buyer: Drone = _w.drone(job.dest.owner)
			qty = mini(qty, affordable(buyer, item, each))
			if qty <= 0:
				return
			buyer.wallet -= each * qty
			for i in qty:
				_w.logistics.pay_supplier(source, each)
			r.bought[item] = {"dest": job.dest.uid, "each": each}
		elif qty <= 0:
			return
		source.output.take(item, qty)
		source.refresh()
		r.cart.add(item, qty)
		var drop := {"for": "haul", "stage": "drop", "target": job.dest, "item": item, "qty": qty}
		drop["stand"] = _w.logistics.stand_point(d, drop)
		d.job = drop  # and now wheel it over
		return
	var dest: Machine = job.target
	var owner: Drone = _w.drone(dest.owner)
	var paid_for: bool = r.bought.has(item) and r.bought[item].dest == dest.uid
	var n := r.cart.count(item)
	var price := 0.0  # what a unit of it costs the shop
	var fee := 0.0
	if paid_for:  # (theirs already: it all goes in, and the fee is what they can find of it)
		price = float(r.bought[item].each)
		fee = minf(fee_for(price, n), maxf(owner.wallet, 0.0))
	else:
		var fund: Drone = _w.deposit.fund(dest.zone)
		var worth := Catalog.base_price(item)  # (the runner's 30% is on this, fund or none)
		price = worth if fund != null else 0.0  # (no fund to pay it into: the goods are free)
		n = mini(mini(n, dest.input.room(item)), affordable(owner, item))
		fee = fee_for(worth, n)
		if fund != null and n > 0:
			owner.wallet -= price * n
			fund.wallet += price * n
	if n <= 0:
		return
	r.cart.take(item, n)
	if r.cart.count(item) == 0:
		r.bought.erase(item)
	dest.receive(item, n, price + fee / n, paid_for)  # what they cost, and the fee, become what the shop's input costs it
	owner.wallet -= fee
	r.delivered_total += n
	r.deliveries += 1
	r.fees_earned += fee
	d.wallet += _w.ledger.share_out(r.equity, fee)
