## Levels: only businesses have them (a stand's, a hauler's). An owner's wallet is their business's account, and one rule climbs
## its Ladder:
##   1. when the wallet holds the next level's price ($50, then ten times each: Ladder), the level's
##      materials are ordered: the runners bring a shop's (a hauler fetches its
##      own), bought out of the same wallet, on top of the price;
##   2. when they are all in and the wallet still holds the price, the price is paid (sunk, like a repair), the materials used
##      up, and the business is that level, at once;
##   3. a level that opens a product then waits on the player's choice (choose): that product, or what it makes now made faster
##      or leaner. Until then it goes on as it was, at its new level.
## A business waiting on materials glows silver, with them pictured (OrderSign).
class_name Levels
extends RefCounted

var _w: World


func _init(world: World) -> void:
	_w = world


## `d` is given `amount` of money that already exists (a bill that hit them): into their wallet, which is their business's
## account if they run one.
func receive(d: Drone, amount: float) -> void:
	d.wallet += amount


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


## The level shown over `d`'s head: their business's, or 0 if they run none (people have no level of their own).
func shown(d: Drone) -> int:
	var b := business_of(d)
	return b.rank.level if not b.is_empty() and b.ladder.top() > 1 else 0


## `d`'s money bar: {tier, progress}. A business owner's wallet is its account, so their bar is toward the price of its next
## level, with a notch in the strip for each level behind them; full, it waits there until the level is reached. Anyone else's
## runs mark to mark (Wealth: $50, $500, ...). A business at its top keeps its notches, and gains more as its wallet passes
## further marks.
func money_bar(d: Drone) -> Dictionary:
	var behind: int = business_of(d).rank.level - 1 if shown(d) > 0 else 0
	var price := savings_needed(d)
	if price > 0.0:
		return {"tier": behind, "progress": clampf(d.wallet / price, 0.0, 1.0)}
	if Wealth.tiers(d.wallet) > behind:
		return {"tier": Wealth.tiers(d.wallet), "progress": Wealth.progress(d.wallet)}
	return {"tier": behind, "progress": clampf(d.wallet / Wealth.mark(behind + 1), 0.0, 1.0)}


## How much of `d`'s business the local hero owns, 0 to 1, or -1 if `d` runs none.
func share_of(d: Drone) -> float:
	var b := business_of(d)
	return -1.0 if b.is_empty() else b.equity.share(_w.ledger.local)


## The materials `d`'s business has ordered and not yet got: item -> how many more. {} if it is waiting on none.
func waiting_on(d: Drone) -> Dictionary:
	var b := business_of(d)
	if b.is_empty() or not b.rank.ordered() or b.ladder.next(b.rank.level) == null:
		return {}
	var m: Machine = b.machine
	var wanted: Dictionary = b.ladder.next(b.rank.level).materials
	var out := {}
	for item in wanted:
		var short: int = int(wanted[item]) - (m.materials_held(item) if m != null else d.runner.parts.count(item))
		if short > 0:
			out[item] = short
	return out


## What `d` must hold for their business's next level (its price: its materials are bought on top). 0 at the top.
func savings_needed(d: Drone) -> float:
	var b := business_of(d)
	if b.is_empty() or b.ladder.next(b.rank.level) == null:
		return 0.0
	return Ladder.price(b.rank.level + 1)


## The first of the next level's materials (still wanted, once ordered) that can't be had near `d`'s business, or "": what the
## bins give can always be had; anything else wants a working business of the zone that makes it, or has it, within a runner's
## reach.
func missing_source(d: Drone) -> String:
	var b := business_of(d)
	var next: LevelDef = null if b.is_empty() else b.ladder.next(b.rank.level)
	if next == null:
		return ""
	for item in (waiting_on(d) if b.rank.ordered() else next.materials):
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
		return "Not taken at level %d." % at if m.rank.picked(at) else "Click the owner to choose what to build."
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


## Takes `d`'s level 3 rig (Runner.BUGGY or Runner.FASTER). Returns why not, or "" if it was taken. A buggy's driver gives up
## hauling, so what they supplied waits on another runner.
func choose_rig(d: Drone, kind: String) -> String:
	if d.runner == null or not d.runner.choice_due() or not kind in [Runner.BUGGY, Runner.FASTER]:
		return "That isn't on offer."
	d.runner.rank.picks.append([Runner.CHOICE_AT, kind, ""])
	d.speed = d.runner.rig().speed
	_w.zones.invalidate()
	return ""


## Does `d` (a stand's owner or a hauler) wait on the player's choice of what their new level builds?
func awaits_choice(d: Drone) -> bool:
	if d.runner != null:
		return d.runner.choice_due()
	var m := _w.machine_of(d)
	return m != null and m.working and choice_due(m) > 0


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
	var reach := runner_reach(m.zone)
	return sorting_lines(m.zone).any(func(o): return o.pos.distance_to(m.pos) <= reach)


## The working sorting lines of `zone` (the recycling center's, at its level).
func sorting_lines(zone: String) -> Array:
	return _w.zones.machines_in(zone).filter(func(o): return o.working and not o.def().sorts.is_empty() and o.active())


## How far from a stall the best rig of `zone`'s runners will fetch a business's goods.
func runner_reach(zone: String) -> float:
	var reach: float = Runner.LADDER.stat(1, "shelf")
	for d in _w.zones.runners_in(zone):
		reach = maxf(reach, float(d.runner.rig().shelf))
	return reach


## Does a runner bring raw scrap to `m` at all? Not when a sorting line is near and it can be had sorted instead: the line's depot
## takes every raw scrap, and what `m` needs of it (a level's, or a recipe's) is carried to it as sorted pieces. That is one source
## for scrap, a sorting line, and the haulers need never choose between shop and depot. A sorting line takes the raw scrap itself;
## a business whose own recipe or wares are raw scrap (the tent keeper's) still takes it.
func takes_raw_scrap(m: Machine, lines: Array, reach: float) -> bool:
	var def := m.def()
	if not def.sorts.is_empty() or def.level_scrap == "" or not def.wares.is_empty() or m.recipe.has("scrap"):
		return true
	return not lines.any(func(o): return o.pos.distance_to(m.pos) <= reach)


## It runs everywhere, dormant zones too (a town in summary grows as it would in full detail).
func step(_dt: float) -> void:
	var near := {}  # zone -> [its runners' reach, its sorting lines]: the same for every stand of the zone (sorted_near)
	for m in _w.machines:  # (what is made of sorted scrap where there is a sorting line near, and of raw where there is not)
		if not m.def().sorted.is_empty():
			if not near.has(m.zone):
				near[m.zone] = [runner_reach(m.zone), sorting_lines(m.zone)]
			var reach: float = near[m.zone][0]
			m.set_sorted(near[m.zone][1].any(func(o): return o.pos.distance_to(m.pos) <= reach))
	for m in _w.machines:
		if m.working and m.def().ladder.top() > m.level:
			_climb(_w.drone(m.owner))
	for d in _w.drones:
		if d.runner != null and Runner.LADDER.top() > d.runner.rank.level:
			_climb(d)


# One business's turn: order the next level's materials once its wallet holds the price, and reach it (paying the price) once
# they are all in and the wallet still holds it. The materials are bought on top, out of the same wallet.
func _climb(d: Drone) -> void:
	if d == null or d.care != "":
		return
	var b := business_of(d)
	if d.needless and not (b.machine != null and b.machine.def().fund):  # (the rich owners never level; the fund's, at the recycling center, does)
		return
	var rank: Rank = b.rank
	var m: Machine = b.machine
	var price := Ladder.price(rank.level + 1)
	if not rank.ordered():
		if d.wallet < price:
			return
		rank.ordered_to = rank.level + 1
		if m != null:
			m.refit()  # (room in its store for the materials)
	var next: LevelDef = b.ladder.next(rank.level)
	for item in next.materials:
		var held: int = m.materials_held(item) if m != null else d.runner.parts.count(item)
		if held < int(next.materials[item]):
			return
	if d.wallet < price:
		return
	d.wallet -= price
	_w.ledger.sunk += price
	rank.spent += price
	var was: String = m.display_name() if m != null else d.label
	for item in next.materials:
		if m != null:
			m.use_materials(item, int(next.materials[item]))
		else:
			d.runner.parts.take(item, int(next.materials[item]))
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
	if d.runner.choice_due():
		_w.events.append("t=%d %s reached level %d: click them to choose their bike" % [_w.clock.time, d.label, d.runner.rank.level])
		return
	_w.events.append("t=%d %s has a %s (level %d): faster, carrying %d" % [_w.clock.time, d.label, rig.name, d.runner.rank.level, rig.load])
