## The money gun, as the player uses it. Two modes for now (lines of credit come later):
##   gift    money for nothing, sprayed as bills; whoever it reaches keeps it, and thinks better of the player
##   invest  one shot spits an investment contract: it buys all that can still be bought of a vendor's business, or of a
##           runner's cart (just under half, of what its level is worth: Equity). The money goes to them and the player gets
##           that share of the machine's takings on every sale (of the runner's delivery fees), forever.
## All the money the player hands over, either way, is experience for whoever gets it (see Growth).
##
## Firing a bill prints it: it exists in the world straight away. If it hits someone it is delivered (hit);
## if it misses it lands in the street as loose cash (land) for anyone to pick up. A contract is not money
## and is never left lying about: it buys a stake if it reaches a business (hit_contract), and otherwise
## it is void (discard), with nothing printed. `gift` and `invest` do the whole thing in one go, for scripted use.
class_name Gun
extends RefCounted

const PILE_RADIUS := 0.9  # bills landing this close to each other make one pile (not a MERGE table: see Merge)

var _w: World


func _init(world: World) -> void:
	_w = world


## Whose gun it is: the local hero (the one whose pocket the ledger reads as `player_cash`).
func _hero() -> String:
	return _w.ledger.local


## Prints a bill and puts it in the world, in flight. `mode` is "gift" for a bill meant for someone.
func fire(value: float, mode: String) -> Bill:
	var b: Bill = _w.mint(Bill.new(value, mode))
	b.zone = _w.player.zone if _w.player != null else _w.build_zone
	_w.ledger.printed += value
	_w.bills.append(b)
	return b


## The bill hit `d`. Returns {result, amount, stake, overflow}:
##   "gift"     their wallet (and experience, and rep)
##   "dropped"  anything else: it falls at their feet as loose cash
func hit(b: Bill, d: Drone) -> Dictionary:
	if b.mode == "gift":
		_w.bills.erase(b)
		_deliver_gift(d, b.value)
		return {"result": "gift", "amount": b.value, "stake": 0.0, "overflow": 0.0}
	land(b, d.pos)
	return {"result": "dropped", "amount": b.value, "stake": 0.0, "overflow": 0.0}


## The bill came down at `pos` (or, if that is somewhere no one could stand, at the nearest open ground). It becomes loose
## cash, joining a pile if one is right there. Returns
## the bill that is now lying there.
func land(b: Bill, pos: Vector2) -> Bill:
	if _w.nav.unreachable(b.zone, pos):
		pos = _w.nav.nearest_open(b.zone, pos)  # it came down on a roof or in a stand: it ends up in the street, where it can be picked up
	for o in _w.bills:
		if o != b and o.loose and o.pos.distance_to(pos) <= PILE_RADIUS:
			o.value += b.value
			_w.bills.erase(b)
			return o
	b.loose = true
	b.mode = "cash"
	b.pos = pos
	if not _w.bills.has(b):
		_w.bills.append(b)
	return b


## The bill came down on the floor of the vehicle `v`, at `local` in its own coordinates. It lies there and goes where it goes;
## only the hero picks it up (see Cash). Joins a pile if one is right there. Returns the bill now lying there.
func land_aboard(b: Bill, v: Vehicle, local: Vector2) -> Bill:
	local = v.on_the_floor(local)
	for o in _w.bills:
		if o != b and o.aboard and o.ride == v.name and o.local.distance_to(local) <= PILE_RADIUS:
			o.value += b.value
			_w.bills.erase(b)
			return o
	b.loose = true
	b.mode = "cash"
	b.aboard = true
	b.ride = v.name
	b.local = local
	b.pos = v.to_world(local)
	if not _w.bills.has(b):
		_w.bills.append(b)
	return b


## Spits a contract. Nothing is printed yet.
func fire_contract() -> Contract:
	return Contract.new()


## The contract reached `d`. Returns {result, amount, stake}:
##   "invest"  a stake in their business: everything that was left to buy, `amount` of it, which is printed now
##   "void"    nothing to buy into (no business, or already the most that can be owned)
## `stake` is the player's share afterwards, or -1 if they have no business.
func hit_contract(_c: Contract, d: Drone) -> Dictionary:
	var r := invest_ex(d)
	return {"result": "invest" if r.accepted > 0.0 else "void", "amount": r.accepted, "stake": r.stake}


## The contract missed: it is void. Nothing was printed, so there is nothing to account for.
func discard(_c: Contract) -> void:
	pass


func gift(d: Drone, amount: float) -> void:
	_w.ledger.printed += amount
	_deliver_gift(d, amount)


## Money the hero gives away is experience for the hero too: a gift delivered, a contract accepted (only the dollars that were
## taken), a bed paid for. Bills they pick up, or that others pick up, are not.
func credit_hero(amount: float) -> void:
	if _w.player == null or amount <= 0.0:
		return
	var gained := _w.player.growth.add(amount)
	if gained > 0:
		_w.events.append("t=%d you reached level %d" % [_w.clock.time, _w.player.growth.level])


## Buys into `d`'s business: all there is room for, or up to `amount`, printing only what is spent. Returns {accepted,
## stake}: the dollars that went in, and the player's stake afterwards; stake is -1 if there is no business to buy into.
func invest_ex(d: Drone, amount := INF) -> Dictionary:
	var b := business_of(d)
	if b.is_empty():
		return {"accepted": 0.0, "stake": -1.0}
	var accepted := _invest_core(d, b, amount)
	_w.ledger.printed += accepted
	return {"accepted": accepted, "stake": b.equity.share(_hero())}


## What a contract would do on `d` now: {room (dollars it would put in), after (the share the player would have), share (the
## one they have), level}, or {} if they have no business.
func offer(d: Drone) -> Dictionary:
	var b := business_of(d)
	if b.is_empty():
		return {}
	var room: float = b.equity.room(b.level)
	var share: float = b.equity.share(_hero())
	return {"room": room, "after": share + room / Equity.value(b.level), "share": share, "level": b.level}


## What a contract can buy into of `d`'s: their machine (a share of its takings), or a runner's cart (a share of its delivery
## fees: see Hauling). {equity, level}: its stakes and its level, which says what it is worth; or {}.
func business_of(d: Drone) -> Dictionary:
	var m = _w.machine_of(d)
	if m != null:
		return {"equity": m.equity, "level": m.level}
	if d.runner != null:
		return {"equity": d.runner.equity, "level": d.runner.rank.level}
	return {}


## The player's stake afterwards, or -1 if the target has no business to buy into.
func invest(d: Drone, amount := INF) -> float:
	return invest_ex(d, amount).stake


func _deliver_gift(d: Drone, amount: float) -> void:
	_w.levels.receive(d, amount)
	credit_hero(amount)
	_w.chatter.say(d, Lines.GIFT)


## Buys the stake, hands the vendor what was accepted, and counts it as experience for them. Returns the dollars accepted.
func _invest_core(d: Drone, b: Dictionary, amount: float) -> float:
	var accepted: float = (b.equity as Equity).buy(amount, b.level, _hero())
	if accepted > 0.0:
		d.wallet += accepted
		_w.levels.award(d, accepted)
		credit_hero(accepted)
		_w.chatter.say(d, Lines.INVEST)
	return accepted
