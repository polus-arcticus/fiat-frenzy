## The pedal buggies: couriers who took one at level 3 (Runner.is_buggy) drive the hero for a fare, called from the phone. Each
## has a Vehicle of their own ("buggy:<uid>"), which goes where they go; on a fare it drives along the streets (Transit) and the
## driver goes with it, off the town's errands. A fare must begin and end within the driver's range of their home (rig().range),
## is paid as the hero gets in, and goes to the driver's wallet, their business's account (the hero's own stake comes back).
## There is one hero, so one booking at a time: coming -> waiting (at the pickup) -> carrying -> alighting (until the hero is off).
class_name Buggies
extends RefCounted

const BASE_FARE := 0.50     # dollars to get in...
const PER_100M := 0.40      # ...and for each hundred metres, as the crow flies
const WAIT := 120.0         # seconds a buggy waits at the pickup before the driver gives up
const FIT := 0.3            # a driver with a hunger or thirst bar below this takes no fare
const AT := 4.0             # metres: this near, it is there

var driver := ""            # the uid of the booked driver, "" for no booking
var phase := ""             # "coming", "waiting", "carrying", "alighting"
var pickup := Vector2.ZERO
var dest := Vector2.ZERO
var waited := 0.0

var _w: World


func _init(world: World) -> void:
	_w = world


## Every courier who drives a buggy.
func drivers() -> Array:
	return _w.drones.filter(func(d): return d.runner != null and d.runner.is_buggy())


## Where `d`'s range is measured from: the tent city they have their tent in, else where they wait between jobs.
func home_of(d: Drone) -> Vector2:
	var city = _w.thing(d.bed) if d.bed != "" else null
	return city.pos if city != null else (d.home if d.home.is_finite() else d.pos)


## How far from home `d` takes a fare, in metres.
func range_of(d: Drone) -> float:
	return float(d.runner.rig().range)


func cab(d: Drone) -> Vehicle:
	return _w.transit.vehicle("buggy:" + d.uid)


static func fare(from: Vector2, to: Vector2) -> float:
	return snappedf(BASE_FARE + from.distance_to(to) / 100.0 * PER_100M, 0.01)


## The point of the street nearest `at` (`at` itself where there are no streets).
func on_street(at: Vector2) -> Vector2:
	if _w.roads == null or _w.roads.point_count() == 0:
		return at
	return _w.roads.point(_w.roads.nearest(at))


## Who would take the hero from `from` to `to`, and for how much: {driver, fare}, or {why} if nobody can.
func quote(from: Vector2, to: Vector2) -> Dictionary:
	if driver != "":
		return {"why": "You have a buggy booked already."}
	var all := drivers()
	if all.is_empty():
		return {"why": "No courier drives a buggy yet (a courier's level 3)."}
	var here := all.filter(func(d): return home_of(d).distance_to(from) <= range_of(d))
	if here.is_empty():
		return {"why": "You're out of every driver's range."}
	var there := here.filter(func(d): return home_of(d).distance_to(to) <= range_of(d))
	if there.is_empty():
		return {"why": "That's too far from the driver's home."}
	var fit := there.filter(func(d): return _fit(d))
	if fit.is_empty():
		return {"why": "The driver needs to eat and rest first."}
	if from.distance_to(to) <= AT * 3.0:
		return {"why": "That's right here: walk."}
	fit.sort_custom(func(a, b): return a.pos.distance_squared_to(from) < b.pos.distance_squared_to(from))
	var price := fare(from, to)
	if _w.ledger.player_cash < price:
		return {"why": "The fare is $%.2f and you have $%.2f." % [price, _w.ledger.player_cash]}
	return {"driver": fit[0], "fare": price}


func _fit(d: Drone) -> bool:
	return d.care == "" and cab(d) != null and d.bars.hunger >= FIT and d.bars.thirst >= FIT


## Calls a buggy to the hero at `from`, to take them to `to`. Returns why not, or "" if one is on its way.
func book(from: Vector2, to: Vector2) -> String:
	var q := quote(from, to)
	if q.has("why"):
		return q.why
	var d: Drone = q.driver
	var v := cab(d)
	pickup = on_street(from)
	dest = on_street(to)
	if d.sheltered_in != null:
		d.sheltered_in.release(d)
	d.job = {}
	d.route = PackedVector2Array()
	if v.pos.distance_to(pickup) <= AT:
		phase = "waiting"
	elif _w.transit.send(v, pickup, 0.0):
		phase = "coming"
	else:
		return "The buggy can't get there."
	driver = d.uid
	d.aloof = true
	waited = 0.0
	return ""


## Is the booked buggy standing at its pickup, for the hero to get in?
func waiting() -> bool:
	return phase == "waiting"


## The booked driver, or null.
func booked() -> Drone:
	return _w.drone(driver) if driver != "" else null


## What the booked ride will cost.
func booked_fare() -> float:
	return fare(pickup, dest)


## The hero gets in the waiting buggy: they pay, and it sets off. Whether it did.
func ride() -> bool:
	var d := booked()
	if d == null or not waiting():
		return false
	var price := booked_fare()
	if _w.ledger.player_cash < price:
		return false
	if not _w.transit.board(cab(d), dest, [], false, 0.0):
		return false
	_w.ledger.player_cash -= price
	d.runner.fees_earned += price
	d.wallet += _w.ledger.share_out(d.runner.equity, price)
	phase = "carrying"
	return true


## Calls the booking off (not once the hero is aboard).
func cancel() -> void:
	if phase in ["coming", "waiting"]:
		var d := booked()
		if d != null:
			var v := cab(d)
			v.state = Vehicle.State.AT_STOP
			v.speed = 0.0
		_release()


func step(dt: float) -> void:
	for d in drivers():
		if cab(d) == null:
			_make_cab(d)
	var d := booked()
	if driver != "" and (d == null or (d.care != "" and phase != "alighting")):
		cancel()
		d = booked()
	for other in drivers():  # (a buggy not on a booking goes where its driver goes)
		if other.uid != driver:
			_follow(cab(other), other)
	if d == null:
		return
	var v := cab(d)
	d.pos = v.pos  # (on a booking the driver goes with the buggy)
	d.route = PackedVector2Array()
	match phase:
		"coming":
			if v.state != Vehicle.State.DRIVING:
				phase = "waiting"
				waited = 0.0
				_w.events.append("t=%d %s's buggy is waiting for you" % [_w.clock.time, d.label])
		"waiting":
			waited += dt
			if waited >= WAIT:
				_w.events.append("t=%d %s gave up waiting and pedalled off" % [_w.clock.time, d.label])
				cancel()
		"carrying":
			if v.state != Vehicle.State.DRIVING:
				phase = "alighting"
		"alighting":
			if not v.aboard:
				_release()


func _release() -> void:
	var d := booked()
	if d != null:
		d.aloof = false
	driver = ""
	phase = ""


func _follow(v: Vehicle, d: Drone) -> void:
	var moved := d.pos - v.pos
	if moved.length() > 0.01:
		v.heading = moved.angle()
	v.pos = d.pos
	v.state = Vehicle.State.AT_STOP
	v.zone = d.zone


# A buggy of `d`'s own, where they stand. (Not Transit.add: it is open to the air, so it warms nobody.)
func _make_cab(d: Drone) -> void:
	var v := Vehicle.new(d.pos, 0.0, "buggy")
	v.name = "buggy:" + d.uid
	v.zone = d.zone
	_w.mint(v)
	_w.vehicles.append(v)
