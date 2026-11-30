## The story's tutorial, as a list of goals checked against the model (Goals). Goals with nothing in the way are open
## together, so the player can fund the stands in any order. The town grows as the hero puts up tents, choosing who comes to
## each (Workers), and the goals follow whoever has.
class_name Tutorial
extends Goals

var _w: World
var _town: Variant  # who is who, by role (Scenario.cast): a Dictionary, or a Callable that gives one as it is now

## The needs a town must have seen to before the tent goal is done (Workers.NEEDS).
const ESSENTIALS := ["hauling", "drink", "food"]


func _init(world: World, town: Variant, with_pickup := false) -> void:
	_w = world
	_town = town
	title = "Settling the station district"
	var gun := -1
	if with_pickup:
		gun = _goal("gun", "Take the gun", "Pick up the money gun at your feet: aim at it and press E.",
			func(): return _w.player.pos, func(): return _w.gun_owned,
			"You have the money gun. Hold left click to print money.")
	var walk := _goal("walk", "Meet the tent keeper", "Welcome to the station district. It's abandoned: all that is left is a tent city and its keeper, broke, hungry and cold. Walk over to the tent keeper. (Anyone with a gold glow needs your help.)",
		func(): return _pos("tent"), func(p): return p.distance_to(_pos("tent")) < 10.0,
		"", [gun])
	# The town comes a tent at a time, whoever the hero chooses; their stands open goals of their own as they come.
	_goal("tent", "Put up tents", func(): return _tent_line(),
		func(): return _pos("tent"), func(): return _city() != null and _unmet().is_empty() and _city().residence.queue.is_empty(),
		"The town has what it can't do without: a cart runner, drink and food. Put up more tents for whoever else you want.", [walk])
	var fund_lemonade := _goal("lemonade", "Fund the lemonade seller", "Something to drink: the lemonade stand is wrecked. Aim at the seller and hold LEFT CLICK to spray $1 bills (GIFT mode). Every dollar you give fills the green bar over a head; fill it and their business levels up.",
		func(): return _pos("lemonade"), func(): return _working("lemonade"),
		"The lemonade stand is running: water from the fountain and leftovers from the bins become drinks.", [walk], _has.bind("lemonade"))
	var fund_baker := _goal("bakery", "Fund the baker", "Something to eat: the baker's stand is wrecked too. Gift about $50 so they can bake.",
		func(): return _pos("bakery"), func(): return _working("bakery"),
		"The bakery is running: leftovers from the bins become bread.", [walk], _has.bind("bakery"))
	_goal("eat", "Get someone fed", "People need money to buy food. Gift them until someone eats. Bills that miss land in the street: anyone can pick them up, and so can you. Whoever is short of cash takes bottles to the depot.",
		func(): return _nearest_needy(), func(): return _sold() >= 3,
		"Customers are buying: the money you printed is moving through the town.", [fund_lemonade, fund_baker])
	var invest := _goal("invest", "Buy a share of the bakery", "Scroll the mouse wheel to switch to INVEST, aim at the baker and click. The contract buys all you can of the bakery for now, just under half of what it is worth, and the money goes to the baker. When it grows a level it is worth ten times as much: invest again. A contract that misses is void.",
		func(): return _pos("bakery"), func(): return _has("bakery") and _w.machine_of(_who("bakery")).equity.share(_w.ledger.local) > 0.05,
		"You own a share of the bakery: you get that share of everything it sells, forever.", [fund_baker])
	_goal("income", "Earn from your stake", "Every sale now pays you a share of the takings, forever. Keep the town fed until your stake has paid you $2.",
		func(): return null, func(): return _w.ledger.stake_income >= 2.0,
		"Your first income from a stake: the money works for you now.", [invest])
	var bankers := _goal("bankers", "Feed the bankers", "",
		func(): return _nearest_unfed_banker(), func(): return _w.quests.state.has(QuestBook.LETTER),
		"A banker has noticed what you have done for them, and wants a word.", [walk])
	goals[bankers].text = func(): return "Keep the bankers fed (%d of %d have had a meal): fund the stands and the people who sell, until they eat. Any of them will have a favour to ask, once all have." % [_fed_bankers(), _w.quests.bankers().size()]
	var every: Array = range(goals.size())
	_goal("loop", "Explore", "That's the loop. Every building in this district is waiting for someone: explore, and spray responsibly.",
		func(): return null, func(): return false, "", every)


## Who is who now, by role (see `_town`).
func _cast() -> Dictionary:
	return _town.call() if _town is Callable else _town


func _who(role: String) -> Drone:
	return _cast().get(role)


func _has(role: String) -> bool:
	return _who(role) != null


func _pos(role: String) -> Variant:
	var d := _who(role)
	return d.pos if d != null else null


func _working(role: String) -> bool:
	return _has(role) and _w.machine_of(_who(role)).working


## The first market's tent city.
func _city() -> Machine:
	return _w.machine_of(_who("tent")) if _has("tent") else null


## Which of the essentials nobody in the first market sees to, nor is on the way to.
func _unmet() -> Array:
	return _w.lodging.missing(_city()).filter(func(need): return need in ESSENTIALS) if _city() != null else ESSENTIALS


## The tent goal's line: how a tent is put up, what the town still can't do without, and one to choose next.
func _tent_line() -> String:
	var city := _city()
	if city == null:
		return ""
	var unmet := _unmet()
	if unmet.is_empty() and not city.residence.queue.is_empty():
		return "They are on the way to their tents."
	var line := "The town is its tent city: press E at it and put up a tent ($%d of your cash, to its keeper), choosing who comes to live in it." % int(Catalog.base_price("tent"))
	var next := _w.lodging.next_default(city)
	if next != "":
		var row := Workers.row(next)
		line += " It can't do without %s. Try the %s next: %s." % [", ".join(unmet), str(row.title).to_lower(), row.brings]
	return line + " Each comes broke, with their stand wrecked."


func _fed_bankers() -> int:
	return _w.quests.fed_count()


func _nearest_unfed_banker() -> Variant:
	var best: Variant = null
	var bd := INF
	for b in _w.quests.bankers():
		if not _w.quests.fed.has(b.uid) and b.pos.distance_to(_player) < bd:
			bd = b.pos.distance_to(_player)
			best = b.pos
	return best


func _sold() -> int:
	var city := _city()
	if city == null:
		return 0
	var n := 0
	for m in _w.zones.machines_in(city.zone):  # (the first market's: the far one at the bank is not the lesson)
		if m.trade in ["bread", "drinks"]:  # (at whatever level it has reached)
			n += m.sold_total
	return n - _w.passersby.sales  # (the town's own: what a passerby buys on the way through feeds nobody here)


## Whoever of the town is shortest of money, near the market: someone to gift so they can buy.
func _nearest_needy() -> Variant:
	var city := _city()
	if city == null:
		return null
	var best: Drone = null
	for d in _w.lodging.housed(city):
		if d.wallet < 10.0 and (best == null or d.wallet < best.wallet):
			best = d
	return best.pos if best else null
