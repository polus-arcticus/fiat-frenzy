## Long-distance goods, bay to bay. A runner's stall (HaulerStall) is a **logistics bay**. A business whose own town has no
## source at all of something it needs is sent it from further off: each runner carries it one hop, from their bay to the next,
## as far as their rig reaches (`shelf`: so a better rig lengthens the chain's links). What is near is hauled as ever (Hauling),
## and comes first: a runner relays only when their town wants nothing carried (an outpost's runner the other way about).
##
## A **shipment** is {id, item, qty, source, dest, path: [bay uids], leg, carried, each, fees}. Its `path` is its route: the
## shortest chain of bays from one by the source to one by the business (planned here; a route laid by hand would be the same
## list). The runner of path[leg] takes it from where it is (the source on the first leg, their bay after) to the next bay, or
## on the last leg to the business. Goods in a shipment are in nobody's cart: they are the shipment's until delivered.
##
## Money is as hauling's: a load off a shelf is bought as it is picked up, a salvaged one pays the town's fund on delivery, and
## **every leg earns its own fee**, paid by the business that gets the goods, so the further they come the dearer they are.
class_name Freight
extends RefCounted

const EVERY := 10.0  # seconds between looks for what to send

var shipments: Array = []
var delivered := 0  # units delivered at the end of a route, since the start

var _acc := 0.0
var _sent := 0

var _w: World


func _init(world: World) -> void:
	_w = world


func step(dt: float) -> void:
	if _w.hauler_stalls.size() < 2:
		return
	_acc += dt
	if _acc < EVERY:
		return
	_acc = 0.0
	var zones := {}
	for bay in _w.hauler_stalls:
		zones[bay.zone] = true
	for zone in zones:
		var requests := FreightBoard.requests_of(_w, zone)
		for item in requests:
			if _has_source(zone, item):
				continue
			for request in requests[item]:
				if not request.spare and not _ordered(request.dest.uid, item):
					_send(request, item)


## How far a bay's runner carries from it: their rig's reach (a buggy driver's: nowhere).
func reach(bay: HaulerStall) -> float:
	var d := _w.drone(bay.owner)
	return float(d.runner.rig().shelf) if d != null and d.runner != null else 0.0


## Is `d` a runner whose bay is an outpost, away from their town (placed there for the long hauls: Lodging.BAY_REACH)? They
## relay before they haul for the town.
func outpost(d: Drone) -> bool:
	var city = _w.thing(d.bed) if d.bed != "" else null
	return city != null and d.home.is_finite() and d.home.distance_to(city.pos) > Lodging.TOWN_REACH


## Who can pass goods to whom, each pair of bays once: [{from, to: HaulerStall, both: do both runners reach?}]. (One way
## only: from's runner reaches to's bay, and not the other way about.)
func links() -> Array:
	var out: Array = []
	var bays := _w.hauler_stalls
	for i in bays.size():
		for k in range(i + 1, bays.size()):
			var apart: float = bays[i].pos.distance_to(bays[k].pos)
			var there := apart <= reach(bays[i])
			var back := apart <= reach(bays[k])
			if there or back:
				out.append({"from": bays[i] if there else bays[k], "to": bays[k] if there else bays[i], "both": there and back})
	return out


## The places shipment `s` goes through: its source, its bays, the business. (The first bay is where its runner starts from;
## their load goes straight on to the second.)
func route(s: Dictionary) -> Array:
	var out: Array = [_w.thing(s.source)]
	for k in range(1, s.path.size()):
		out.append(_w.thing(s.path[k]))
	out.append(_w.thing(s.dest))
	return out.filter(func(o): return o != null).map(func(o): return o.pos)


## Where shipment `s`'s goods are now: with the runner carrying them, or waiting.
func where(s: Dictionary) -> Vector2:
	if s.carried:
		return _w.drone(_w.thing(s.path[int(s.leg)]).owner).pos
	return _from(s).pos


## The shipment leg runner `d` has to do now, as a job, or {}.
func leg_job(d: Drone) -> Dictionary:
	for s in shipments.duplicate():
		var bay: HaulerStall = _w.thing(s.path[int(s.leg)])
		if bay == null or bay.owner != d.uid:
			continue
		var dest = _w.thing(s.dest)
		var from = _from(s)
		if dest == null or from == null or _to(s) == null:
			shipments.erase(s)
			continue
		if s.carried:
			return _job(s, "unload", _to(s))
		if not dest.working:
			continue
		if int(s.leg) == 0 and from.output.count(s.item) < 1:
			shipments.erase(s)  # (gone before they got there: nothing was paid, and it can be ordered again)
			continue
		if _w.needs.can_make(d, [from.pos, _to(s).pos, bay.pos]):
			return _job(s, "load", from)
	return {}


## Is `job`'s shipment still there to be carried on?
func live(job: Dictionary) -> bool:
	var s := _shipment(job.shipment)
	if s.is_empty():
		return false
	return s.carried if job.stage == "unload" else not s.carried


## At the target: pick the shipment up, or put it down at the next bay or the business.
func complete(d: Drone, job: Dictionary) -> void:
	var s := _shipment(job.shipment)
	if s.is_empty():
		return
	var item: String = s.item
	var dest: Machine = _w.thing(s.dest)
	var owner: Drone = _w.drone(dest.owner)
	if job.stage == "load":
		if int(s.leg) == 0 and not _buy(s, _from(s), dest, owner):
			shipments.erase(s)
			return
		s.carried = true
		var next := _job(s, "unload", _to(s))
		next["stand"] = _w.logistics.stand_point(d, next)
		d.job = next
		return
	var n := int(s.qty)
	var worth: float = float(s.each) if float(s.each) >= 0.0 else Catalog.base_price(item)
	var fee := minf(Hauling.fee_for(worth, n), maxf(owner.wallet, 0.0))
	owner.wallet -= fee
	d.wallet += _w.ledger.share_out(d.runner.equity, fee)
	d.runner.fees_earned += fee
	d.runner.deliveries += 1
	d.runner.delivered_total += n
	s.fees = float(s.fees) + fee
	if int(s.leg) < s.path.size() - 1:
		s.leg = int(s.leg) + 1
		s.carried = false
		return
	var price := float(s.each)
	if price < 0.0:  # (salvaged: its price goes into the town's fund, where there is one)
		var fund: Drone = _w.deposit.fund(dest.zone)
		price = Catalog.base_price(item) if fund != null else 0.0
		if fund != null:
			var paid := minf(price * n, maxf(owner.wallet, 0.0))
			owner.wallet -= paid
			fund.wallet += paid
	dest.receive(item, n, price + float(s.fees) / n, true)  # (theirs, ordered when there was room: it all goes in)
	delivered += n
	shipments.erase(s)


# Takes the load from its source: off another business's shelf, the buyer pays the seller. False if nothing could be had.
func _buy(s: Dictionary, source, dest: Machine, owner: Drone) -> bool:
	var item: String = s.item
	var qty := mini(int(s.qty), source.output.count(item))
	var each := -1.0
	if source is Machine:
		each = source.price_of(item)
		qty = mini(qty, _w.logistics.hauling.affordable(owner, item, each))
		if qty > 0:
			owner.wallet -= each * qty
			for i in qty:
				_w.logistics.pay_supplier(source, each)
	if qty <= 0 or not dest.working:
		return false
	source.output.take(item, qty)
	source.refresh()
	s.qty = qty
	s.each = each
	return true


func _from(s: Dictionary):
	return _w.thing(s.source) if int(s.leg) == 0 else _w.thing(s.path[int(s.leg)])


func _to(s: Dictionary):
	return _w.thing(s.dest) if int(s.leg) == s.path.size() - 1 else _w.thing(s.path[int(s.leg) + 1])


func _job(s: Dictionary, stage: String, target) -> Dictionary:
	return {"for": "relay", "stage": stage, "target": target, "item": s.item, "shipment": s.id}


func _shipment(id: String) -> Dictionary:
	for s in shipments:
		if s.id == id:
			return s
	return {}


func _ordered(dest: String, item: String) -> bool:
	return shipments.any(func(s): return s.dest == dest and s.item == item)


# Has `zone` a source of its own for `item`, stocked just now or not? Then its runners fetch it, and nothing is sent.
func _has_source(zone: String, item: String) -> bool:
	return _w.zones.bins_in(zone).any(func(b): return b.item == item) \
		or _w.zones.machines_in(zone).any(func(m): return m.working and item in m.for_sale())


# The nearest source of `item` to `bay` within its reach with at least `least` to give, or null.
func _source_by(bay: HaulerStall, item: String, least: int):
	var best = null
	var far := reach(bay)
	for o in _w.zones.bins_in(bay.zone) + _w.zones.machines_in(bay.zone).filter(func(m): return m.working and item in m.for_sale()):
		var away: float = o.pos.distance_to(bay.pos)
		if away <= far and o.output.count(item) >= least and o.offers(item):
			far = away
			best = o
	return best


# Looks out from the business along the bays, nearest first, for one with a source by it, and sends from there.
func _send(request: Dictionary, item: String) -> void:
	var dest: Machine = request.dest
	var far := {}    # bay -> metres from the business along the chain
	var onward := {}  # bay -> the next bay toward the business
	for bay in _w.hauler_stalls:
		if bay.zone == dest.zone and bay.pos.distance_to(dest.pos) <= reach(bay):
			far[bay] = bay.pos.distance_to(dest.pos)
	var done := {}
	while true:
		var here: HaulerStall = null
		for bay in far:
			if not done.has(bay) and (here == null or far[bay] < far[here]):
				here = bay
		if here == null:
			return
		done[here] = true
		var source = _source_by(here, item, request.least)
		if source != null:
			var path: Array = [here]
			while onward.has(path.back()):
				path.append(onward[path.back()])
			if path.size() > 1:
				_order(request, item, source, path)
				return
		for bay in _w.hauler_stalls:  # (whose runner can carry to here)
			var step_: float = bay.pos.distance_to(here.pos)
			if not done.has(bay) and step_ <= reach(bay) and far[here] + step_ < far.get(bay, INF):
				far[bay] = far[here] + step_
				onward[bay] = here


# One shipment down `path`: as much as the business has room for, the source has, every runner can carry, and the owner can
# pay for with a fee a leg.
func _order(request: Dictionary, item: String, source, path: Array) -> void:
	var qty := mini(int(request.short), source.output.count(item))
	for bay in path:
		qty = mini(qty, int(_w.drone(bay.owner).runner.rig().load))
	var shelf: bool = source is Machine
	var worth: float = source.price_of(item) if shelf else Catalog.base_price(item)
	var each := worth + Hauling.fee_for(worth, 1) * path.size()
	if each > 0.0:
		qty = mini(qty, int(maxf(Hauling.spendable(request.owner), 0.0) / each))
	if qty < int(request.least):
		return
	_sent += 1
	shipments.append({"id": "shipment%d" % _sent, "item": item, "qty": qty, "source": source.uid, "dest": request.dest.uid,
		"path": path.map(func(b): return b.uid), "leg": 0, "carried": false, "each": -1.0, "fees": 0.0})
