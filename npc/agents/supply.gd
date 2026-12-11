## Where a drone can get what it needs: the open stand whose goods answer a demand at the best value,
## and a bed or a free place at a fire.
class_name Supply
extends RefCounted

const DERIVED := ["_sellers", "_sellers_at"]  # what a save leaves out: rebuilt (Snapshot)

var _w: World
var _sellers := {}      # "zone|class" -> the zone's stands whose kind can ever sell that class, in the zone's order
var _sellers_at := -1   # the Zones.version they were listed at
static var _could := {} # "kind|class" -> whether a stand of that kind can ever sell it (what it makes at any level, its wares)


func _init(world: World) -> void:
	_w = world


## The stands in `zone` that could sell something of `cls`: only those are asked what they have on their counter now. (A stand
## sells only what its kind makes: MachineDef. The list is made again when anything is added or moves: Zones.version.)
func sellers(zone: String, cls: String) -> Array:
	if _sellers_at != _w.zones.version:
		_sellers.clear()
		_sellers_at = _w.zones.version
	var key := zone + "|" + cls
	if not _sellers.has(key):
		_sellers[key] = _w.zones.machines_in(zone).filter(func(m): return could_sell(m.kind, cls))
	return _sellers[key]


static func could_sell(kind: String, cls: String) -> bool:
	var key := kind + "|" + cls
	if not _could.has(key):
		var def := Catalog.machine(kind)
		_could[key] = (def.all_products() + def.wares.keys() + def.sorts).any(func(it): return Catalog.class_of(it) == cls)
	return _could[key]


## The open machine whose output answers `cls`, that this drone can afford: best value, which is
## dollars per unit of the bar plus a little for the walk. In its own zone, or in `zone`.
func best_supply(d: Drone, cls: String, zone := "") -> Machine:
	return best_offer(d, cls, zone).get("machine")


## The same, with what to buy there: {machine, item} ({} if nothing answers it). Anything it has on its counter (what it makes,
## what it was switched from, its wares: Machine.for_sale), whichever answers `cls`.
func best_offer(d: Drone, cls: String, zone := "") -> Dictionary:
	var best := {}
	var best_value := INF
	for m in sellers(zone if zone != "" else d.zone, cls):
		if m.owner == d.uid:
			continue
		for it in answering(m, cls):
			var price: float = m.price_of(it)
			if not m.offers(it) or price > d.wallet or not _w.needs.wants(d, it):
				continue
			var value: float = price / Catalog.restores(it) + Logistics.DISTANCE_COST * d.pos.distance_to(m.pos) + Queueing.WAIT_COST * _w.logistics.queues.length(m)
			if value < best_value:
				best_value = value
				best = {"machine": m, "item": it}
	return best


## Is anything of `cls` on sale in their zone that they want and can pay for? (The cheap question, without choosing.)
func on_sale(d: Drone, cls: String) -> bool:
	for m: Machine in sellers(d.zone, cls):  # (asked of everyone, every tick: loops, not a list per stand)
		if m.owner == d.uid:
			continue
		if m.residence == null:
			for it in m.products():
				if _buys_here(d, m, it, cls):
					return true
		for it in m.wares:
			if _buys_here(d, m, it, cls):
				return true
	return false


func _buys_here(d: Drone, m: Machine, it: String, cls: String) -> bool:
	return Catalog.class_of(it) == cls and m.offers(it) and m.price_of(it) <= d.wallet and _w.needs.wants(d, it)


## What `m` sells that answers `cls`, in the order of its counter.
func answering(m: Machine, cls: String) -> Array:
	return m.for_sale().filter(func(thing): return Catalog.class_of(thing) == cls)


## Their own bed, if they have one in a tent that is standing (it is free: see Lodging); otherwise the nearest barrel fire with
## a free spot.
func warmth_job(d: Drone) -> Dictionary:
	if d.bed != "":
		var home = _w.thing(d.bed)
		if home is Machine and home.working and home.zone == d.zone and home.shelter.has_room():
			return {"for": "warmth", "target": home, "item": ""}
	var best := {}
	var best_value := INF
	for f in _w.zones.fires_in(d.zone):
		var value: float = Logistics.DISTANCE_COST * d.pos.distance_to(f.pos)
		if f.shelter.has_room() and value < best_value:
			best_value = value
			best = {"for": "warmth", "target": f, "item": ""}
	return best
