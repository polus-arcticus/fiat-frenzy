## Where two loaded tiles meet (see TileKey, Zones.adjacent), and what crosses between them: goods. A cart runner (from either
## side) takes a load from one tile's supplies to the other tile's short shops, by the ordinary hauling rules
## (Hauling.haul_job), at most one cart each way per border every CARTS_EVERY seconds (the trip is long). Money only moves in
## wallets, as it always does, so the world's total is unchanged. Flows die away by themselves once nobody is short over the
## border.
class_name Borders
extends RefCounted

const EVERY := 10.0            # seconds between looks across the borders
const CARTS_EVERY := 120.0     # one cartload across each border, each way, this often

var carts := 0       # cartloads traded across a border, since the start
var _acc := 0.0
var _cart_clock := {}  # "to<from" -> seconds since a cart last went that way

var _w: World


func _init(world: World) -> void:
	_w = world


func step(dt: float) -> void:
	if _w.zones.tiles.size() < 2:
		return
	_acc += dt
	if _acc < EVERY:
		return
	var span := _acc
	_acc = 0.0
	for a in _w.zones.tiles:
		if a in _w.zones.asleep:
			continue
		for b in _w.zones.adjacent(a):
			if b in _w.zones.asleep:
				continue
			_trade(a, b, span)


# One cartload from `from`'s supplies to `to`'s short shops, if one is due and worth it.
func _trade(to: String, from: String, span: float) -> void:
	var key := "%s<%s" % [to, from]
	_cart_clock[key] = float(_cart_clock.get(key, CARTS_EVERY)) + span
	if _cart_clock[key] < CARTS_EVERY:
		return
	for r in _w.zones.runners_in(from) + _w.zones.runners_in(to):
		if r.unconscious() or not r.job.is_empty() or r.runner.cart.counts.values().any(func(n): return n > 0):
			continue
		var job := _w.logistics.hauling.haul_job(r, from, to)
		if job.is_empty():
			continue
		_w.logistics.complete(r, job)  # buys the load (and sets up the drop)...
		if not r.job.is_empty():
			_w.logistics.complete(r, r.job)  # ...and delivers it over the border
		r.job = {}
		carts += 1
		_cart_clock[key] = 0.0
		return
