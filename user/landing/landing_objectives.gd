## The goals on a tile with no story, for the town of the tile just landed on: meet its keeper, put up tents for the five it
## can't do without, mend the two stands that feed it, see people fed, then the way to grow rich: invest in a stand, give it
## what it takes to reach its next level, and invest again (Equity). One at a time, a short line each. What is done is read
## off the world, so a loaded save is where it was left.
class_name LandingObjectives
extends Goals

const NEAR := 4.0   # metres from the keeper that count as having met them
const FED := 3      # sales to the town's own people that count as someone fed
## Who the town can't do without, in the order the goals bring them: the order a town grows in by itself (Workers).
const TENTS := ["bottle_depot", "first_aid", "runner", "lemonade_stand", "bakery"]

var _w: World
var _zone := ""


func _init(world: World, landing: TileLanding) -> void:
	_w = world
	_zone = landing.newest().key  # (the tile just landed on)
	title = "Getting a town going"
	var last := _goal("meet", "Meet the keeper", "This town is a tent city and its keeper. Walk over to them.",
		func(): return _keeper_at(), func(p): return _grown() or (_keeper_at() != null and p.distance_to(_keeper_at()) <= NEAR),
		"Press E at the tent city to see it.")
	for role in TENTS:
		var row := Workers.row(role)
		last = _goal("tent_" + role, "A tent for the %s" % str(row.title).to_lower(), _tent_line.bind(row),
			func(): return _keeper_at(), func(): return _city() != null and not row.covers in _w.lodging.missing(_city()),
			"They are on their way to their tent.", [last])
		if role == "lemonade_stand":
			last = _fund(role, "lemonade stand", last)
		elif role == "bakery":
			last = _fund(role, "bakery", last)
	last = _goal("fed", "Get someone fed", func(): return "Wait for the town to buy %d times (%d so far). Anyone short of money can be sprayed some." % [FED, mini(_sold(), FED)],
		func(): return null, func(): return _sold() >= FED, "Your money is going round the town.", [last])
	last = _goal("invest", "Invest in the bakery", func(): return "Scroll to INVEST, aim at the baker and click: $%d buys %d%% of every sale." % [Equity.most(1), Equity.percent(Equity.most_share(1))],
		func(): return _at("bakery"), func(): return _stake("bakery") > 0.0, "Part of every sale there is yours now.", [last])
	last = _goal("level", "Grow the bakery", _level_line,
		func(): return _at("bakery"), func(): return _machine("bakery") != null and _machine("bakery").level > 1,
		"It is worth ten times as much, so your share is a tenth of what it was.", [last])
	last = _goal("again", "Invest again", func(): return "Click INVEST on the baker again: $%d buys your share back up." % _room("bakery"),
		func(): return _at("bakery"), func(): return _bought_back(), "Invest, spray, grow, invest again: that is the way up.", [last])
	_goal("loop", "Grow the town", "Upgrade the other stands and buy into them. The bins in every block are there to grow into.",
		func(): return null, func(): return false, "", [last])


# The goal of mending `role`'s stand.
func _fund(role: String, stand: String, after: int) -> int:
	return _goal("fund_" + role, "Mend the %s" % stand, func(): return "GIFT mode: hold left click on the %s until the stand is mended." % str(Workers.row(role).title).to_lower(),
		func(): return _at(role), func(): return _machine(role) != null and _machine(role).working,
		"The %s is open." % stand, [after])


# What a tent goal says: how, who, what for, and where the money comes from if the hero is short of it.
func _tent_line(row: Dictionary) -> String:
	var price := int(Catalog.base_price("tent"))
	var line := "E at the tent city: put up a tent ($%d) for a %s (%s)." % [price, str(row.title).to_lower(), row.brings]
	if _w.ledger.player_cash < price:
		line += " Short of cash: spray bills at the ground and walk over them."
	return line


# What the bakery's next level is waiting on, as things stand.
func _level_line() -> String:
	var owner := _resident("bakery")
	var step := LevelText.next_step(_w, owner) if owner != null else ""
	return "Spray the baker until the bakery grows.\n%s" % step


func _city() -> Machine:
	for m in _w.zones.machines_in(_zone):
		if m.residence != null:
			return m
	return null


func _keeper_at() -> Variant:
	var city := _city()
	var keeper := _w.drone(city.owner) if city != null else null
	return keeper.pos if keeper != null else null


# Has anyone but the keeper been put up (so a save loaded away from the camp is not sent back to meet them)?
func _grown() -> bool:
	return _city() != null and _w.lodging.housed(_city()).size() > 1


func _resident(role: String) -> Drone:
	return _w.lodging.resident(_city(), role) if _city() != null else null


func _machine(role: String) -> Machine:
	var d := _resident(role)
	return _w.machine_of(d) if d != null else null


func _at(role: String) -> Variant:
	var d := _resident(role)
	return d.pos if d != null else null


func _stake(role: String) -> float:
	var m := _machine(role)
	return m.equity.share(_w.ledger.local) if m != null else 0.0


func _room(role: String) -> int:
	var m := _machine(role)
	return int(m.investable()) if m != null else 0


# The bakery bought back up at its new level: nothing left to buy of it.
func _bought_back() -> bool:
	var m := _machine("bakery")
	return m != null and m.level > 1 and m.investable() <= 0.0 and _stake("bakery") > 0.0


# Sales of food and drink on the tile to its own people (what a passerby buys on the way through feeds nobody here).
func _sold() -> int:
	var n := 0
	for m in _w.zones.machines_in(_zone):
		if m.trade in ["bread", "drinks"]:
			n += m.sold_total
	return n - _w.passersby.sales
