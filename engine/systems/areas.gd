## Areas: what a working business does to the ground round it (MachineDef.area: kind -> {radius, amount}), one list of sources
## for every effect, so a new one is a row in a def and a place that asks. Today:
##   compost  gardens and farms in range need less compost to make one more of their crop: with an amount of 0.5, a third fewer
##            (Machine._compost, by `compost_bonus`, which this keeps up to date)
##   pretty   a passer-by who goes by it is the better for it and carries more: their cash is that much more (Passersby), new
##            money from outside, so it is counted as brought (Ledger.brought)
## A wrecked business does nothing. Effects of the same kind add.
class_name Areas
extends RefCounted

const EVERY := 5.0  # seconds between refreshes of the farms' bonus

var _w: World
var _clock := 0.0


func _init(world: World) -> void:
	_w = world


## The sources of `kind` in `zone`: [{pos, radius, amount}], those that work.
func sources(zone: String, kind: String) -> Array:
	var out: Array = []
	for m: Machine in _w.zones.machines_in(zone):
		var row: Dictionary = m.def().area.get(kind, {})
		if m.working and not row.is_empty():
			out.append({"pos": m.pos, "radius": float(row.radius), "amount": float(row.amount)})
	return out


## What `kind` adds up to at `at`.
func at(zone: String, at_: Vector2, kind: String) -> float:
	var sum := 0.0
	for s in sources(zone, kind):
		if at_.distance_to(s.pos) <= s.radius:
			sum += s.amount
	return sum


## What `kind` adds up to for someone going from `from` to `to`, straight: each source that comes within its radius of the way.
func along(zone: String, from: Vector2, to: Vector2, kind: String) -> float:
	var sum := 0.0
	for s in sources(zone, kind):
		if Geometry2D.get_closest_point_to_segment(s.pos, from, to).distance_to(s.pos) <= s.radius:
			sum += s.amount
	return sum


func step(dt: float) -> void:
	_clock -= dt
	if _clock > 0.0:
		return
	_clock = EVERY
	for z in _w.zones.running():
		for m: Machine in _w.zones.machines_in(z):
			if not m.def().boost.is_empty():
				m.compost_bonus = at(z, m.pos, "compost")
