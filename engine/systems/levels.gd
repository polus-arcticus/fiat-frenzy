## Levels, both kinds.
##
## **A business's level** (a stand's, a hauler's) is how far up its Ladder it is, and there is one rule for all of them:
##   1. when its owner's savings (their wallet: mostly money the hero printed, takings count too) cover the next level's price,
##      its materials' worth and the reserve everyone keeps, they pay the price, sunk, like a repair;
##   2. that is an order: the level's materials are brought in (the runners bring a shop's; a hauler fetches its own);
##   3. when they are all in, they are used up and the business is that level, at once. A level that opens a product then
##      waits on the player's choice (choose): that product, or what it makes now made faster or leaner. Until then it goes on
##      as it was, at its new level.
## A level is only paid for while its materials can be had somewhere near: money isn't sunk into a bike nobody can make.
##
## **A person's level** is experience: every dollar the player gives someone (a gift, an investment, a bill they pick up) counts
## (Growth). For whoever runs a business, the number shown is the business's (shown).
class_name Levels
extends RefCounted

var _w: World


func _init(world: World) -> void:
	_w = world


func award(d: Drone, amount: float) -> void:
	if amount <= 0.0 or d.growth.add(amount) == 0 or d.runner != null or _w.machine_of(d) != null:
		return
	_w.events.append("t=%d the %s grew to level %d" % [_w.clock.time, d.shown_name(), d.growth.level])


## `d` is given `amount` of money that already exists (a bill that hit them): into their wallet, a little more regard for the
## giver, and experience.
func receive(d: Drone, amount: float) -> void:
	d.wallet += amount
	d.rep = minf(1.0, d.rep + _w.rng.randf() * amount / (amount + 25.0) * 0.1)
	award(d, amount)


## `d` is given `amount` of new money (printed, as the gun prints it): how a headless run funds someone with no hero about
## (the tests' Fixtures.fund), and the core of the gun's gift.
func give(d: Drone, amount: float) -> void:
	_w.ledger.printed += amount
	receive(d, amount)


# ---------------------------------------------------------------- a business's ladder

## The business `d` runs, a stand or a hauler's cart: {ladder, rank (how far up it), equity (the heroes' stakes in it),
## machine (null for a hauler)}, or {} if they run none.
func business_of(d: Drone) -> Dictionary:
	if d.runner != null:
		return {"ladder": Runner.LADDER, "rank": d.runner.rank, "equity": d.runner.equity, "machine": null}
	var m := _w.machine_of(d)
	return {"ladder": m.def().ladder, "rank": m.rank, "equity": m.equity, "machine": m} if m != null else {}


## The number shown over `d`'s head: their business's level if they run one that has levels, else their own.
func shown(d: Drone) -> int:
	var b := business_of(d)
	return b.rank.level if not b.is_empty() and b.ladder.top() > 1 else d.growth.level


## What `d`'s savings must come to before the next level is paid for: its price, its materials at base prices, and the reserve.
## 0 at the top.
func savings_needed(d: Drone) -> float:
	var b := business_of(d)
	var next: LevelDef = null if b.is_empty() else b.ladder.next(b.rank.level)
	if next == null:
		return 0.0
	var total: float = Ladder.price(b.rank.level + 1) + Drone.RESERVE
	for item in next.materials:
		total += Catalog.base_price(item) * int(next.materials[item])
	return total


## The first of the next level's materials that can't be had near `d`'s business, or "": what the bins give can always be had;
## anything else wants a working business of the zone that makes it, or has it, within a runner's reach.
func missing_source(d: Drone) -> String:
	var b := business_of(d)
	var next: LevelDef = null if b.is_empty() else b.ladder.next(b.rank.level)
	if next == null:
		return ""
	for item in next.materials:
		if not Catalog.item(item).scavenged and _sources(d.zone, d.pos, item).is_empty():
			return item
	return ""


## Why `m` can't be set to make `product` ("" if it can): its level hasn't opened it, or too little of what it lives on is made
## within a runner's reach (MachineDef.products "supply": a grain loaf with no farm near would leave the town without bread).
func why_not_make(m: Machine, product: String) -> String:
	if not product in m.products():
		var at := m.def().ladder.opening(product)
		if at > m.level:
			return "Opens at level %d." % at
		return "Not taken at level %d." % at if m.rank.picked(at) else "Talk to the owner (Q) to choose what to build."
	var short := short_supply(m, product)
	return "" if short == "" else "Not enough %s is grown within a runner's reach." % short.replace("_", " ")


## Switches `m` over to `product`. Returns why not, or "" if it was switched.
func switch_to(m: Machine, product: String) -> String:
	var why := why_not_make(m, product)
	if why == "":
		m.make(product)
	return why


## The first level `m` has reached that opens a product and still waits on the player's choice, or 0.
func choice_due(m: Machine) -> int:
	for at in range(2, m.level + 1):
		if not m.def().ladder.rows[at - 1].opens.is_empty() and not m.rank.picked(at):
			return at
	return 0


## A working business waiting on a choice, or null.
func next_to_choose() -> Machine:
	for m in _w.machines:
		if m.working and choice_due(m) > 0:
			return m
	return null


## What can be chosen for `m` now, as {kind, product}: each product the level opens ("open"), then what it makes made
## "faster" or "leaner". Empty if nothing is due.
func choices(m: Machine) -> Array:
	var at := choice_due(m)
	if at == 0:
		return []
	var out: Array = m.def().ladder.rows[at - 1].opens.map(func(p): return {"kind": "open", "product": p})
	for kind in ["faster", "leaner"]:
		out.append({"kind": kind, "product": m.item})
	return out


## Takes one of `m`'s choices. A product opened is switched to at once, if enough of what it lives on is made near. Returns
## why not, or "" if it was taken.
func choose(m: Machine, kind: String, product: String) -> String:
	if not {"kind": kind, "product": product} in choices(m):
		return "That isn't on offer."
	m.rank.picks.append([choice_due(m), kind, product])
	if kind == "open":
		switch_to(m, product)
	m.refit()
	_w.zones.invalidate()
	return ""


## The first thing `product` lives on that isn't made enough of near `m`, or "".
func short_supply(m: Machine, product: String) -> String:
	var needs: Dictionary = m.def().recipe_of(product).get("supply", {})
	for raw in needs:
		var made := 0.0
		for o in _sources(m.zone, m.pos, raw):
			if o.item == raw:
				made += o.rate_per_min
		if made < float(needs[raw]):
			return raw
	return ""


# The working businesses of `zone` that make `item`, or can be switched to it, within the best rig's reach of `at`.
func _sources(zone: String, at: Vector2, item: String) -> Array:
	var reach: float = Runner.LADDER.stat(1, "shelf")
	for d in _w.zones.runners_in(zone):
		reach = maxf(reach, float(d.runner.rig().shelf))
	return _w.zones.machines_in(zone).filter(func(m): return m.working and (item in m.products() or m.output.count(item) > 0) \
		and m.pos.distance_to(at) <= reach)


## Is there sorted scrap to be had near `m`: a working sorting line (the recycling center's, at its level) within a runner's reach?
func sorted_near(m: Machine) -> bool:
	var reach: float = Runner.LADDER.stat(1, "shelf")
	for d in _w.zones.runners_in(m.zone):
		reach = maxf(reach, float(d.runner.rig().shelf))
	return _w.zones.machines_in(m.zone).any(func(o): return o.working and not o.def().sorts.is_empty() and o.active() and o.pos.distance_to(m.pos) <= reach)


## It runs everywhere that is not asleep, dormant zones too (a town in summary grows as it would in full detail).
func step(_dt: float) -> void:
	for m in _w.machines:  # (what is made of sorted scrap where there is a sorting line near, and of raw where there is not)
		if not m.def().sorted.is_empty() and not m.zone in _w.zones.asleep:
			m.set_sorted(sorted_near(m))
	for m in _w.machines:
		if m.working and not m.zone in _w.zones.asleep and m.def().ladder.top() > m.level:
			_climb(_w.drone(m.owner))
	for d in _w.drones:
		if d.runner != null and not d.zone in _w.zones.asleep and Runner.LADDER.top() > d.runner.rank.level:
			_climb(d)


# One business's turn: pay for the next level if it can, and reach it if its materials are all in.
func _climb(d: Drone) -> void:
	if d == null or d.care != "":
		return
	var b := business_of(d)
	if d.needless and not (b.machine != null and b.machine.def().fund):  # (the rich owners never level; the fund's, at the recycling center, does)
		return
	var rank: Rank = b.rank
	var m: Machine = b.machine
	if not rank.ordered():
		if d.wallet < savings_needed(d) or missing_source(d) != "":
			return
		var price := Ladder.price(rank.level + 1)
		d.wallet -= price
		_w.ledger.sunk += price
		rank.spent += price
		rank.paid = rank.level + 1
		if m != null:
			m.refit()  # (room in its store for the materials)
	var next: LevelDef = b.ladder.next(rank.level)
	for item in next.materials:
		var held: int = m.materials_in(item) if m != null else d.runner.parts.count(item)
		if held < int(next.materials[item]):
			return
	var was: String = m.display_name() if m != null else d.label
	for item in next.materials:
		(m.input if m != null else d.runner.parts).take(item, int(next.materials[item]))
	rank.level += 1
	var equity: Equity = b.equity
	equity.revalue(rank.level - 1, rank.level)
	if equity.share(_w.ledger.local) > 0.0:
		_w.events.append("t=%d the %s is worth $%d now: your share is %d%%, and $%d more buys it back up" % [_w.clock.time,
			m.display_name() if m != null else d.label + "'s " + str(d.runner.rig().name), Equity.value(rank.level),
			Equity.percent(equity.share(_w.ledger.local)), equity.room(rank.level)])
	if m != null:
		m.refit()
		_w.zones.invalidate()
		_w.events.append("t=%d the %s reached level %d: %s" % [_w.clock.time, was, rank.level, m.display_name()])
	else:
		_equip(d)


# A hauler's new level: faster, a bigger load, and further to go for it.
func _equip(d: Drone) -> void:
	var rig := d.runner.rig()
	d.speed = rig.speed
	_w.events.append("t=%d %s has a %s (level %d): faster, carrying %d" % [_w.clock.time, d.label, rig.name, d.runner.rank.level, rig.load])
