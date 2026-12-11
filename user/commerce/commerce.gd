## The hero's dealings with the town, as the rules: buy an item at a stand (right-click its stock), consume one they carry
## (right-click their own), pick up loose money by walking over it (and scoop up what lies on a vehicle's floor), and sit by a
## tent's barrels. The UI only asks; this decides.
##
## The hero pays out of their cash flow (the money their stakes earn), because the gun prints money for other people, not for
## them.
class_name Commerce
extends RefCounted

const REACH := 5.0       # how close the player must be to a stand to trade with it
const CARRY_SLOTS := 12  # the player's bag
const HANDFUL := Stacks.SIZE  # what one click moves in or out of a container
const PICKUP_REACH := 1.4  # the hero picks up loose money from this close
const TENT_WARMS := 0.6    # warmth the hero gets from a sit by a standing tent's barrels (free)
## What the player starts with in their bag.
const START_KIT := {"bread": 2, "bottled_water": 2}

## What the hero has done by hand, for the lessons that count it (ChapterGettingBy):
var hauled := {}    # item -> units delivered to a stand (deliver)
var supplied := {}  # a stand's kind -> units delivered to it (deliver)
var bought := {}    # item -> units bought at a stand (buy)

var _w: World


func _init(world: World) -> void:
	_w = world


## The hero picks up every loose bill within reach. Returns the total.
func pick_up_cash() -> float:
	if _w.player == null:
		return 0.0
	var got := 0.0
	for b in _w.bills.duplicate():
		if b.loose and b.pos.distance_to(_w.player.pos) <= PICKUP_REACH:
			got += b.value
			_w.bills.erase(b)
	_w.ledger.player_cash += got
	return got


## The hero gets off `v` with whatever is lying on its floor. Returns the total.
func scoop_aboard(v: Vehicle) -> float:
	var got := 0.0
	for b in _w.bills.duplicate():
		if b.aboard and b.ride == v.name:
			got += b.value
			_w.bills.erase(b)
	_w.ledger.player_cash += got
	return got


## The hero sits a while by `tent`'s barrels: warmer, free, if it is standing. Returns what it says.
func warm_at(tent: Machine) -> String:
	if not tent.working:
		return "The tent is wrecked: its barrels are cold."
	_w.player.bars.warmth = minf(1.0, _w.player.bars.warmth + TENT_WARMS)
	return "You sit a while by the barrels: warmth +%d%%." % roundi(TENT_WARMS * 100.0)


func can_reach(m: Machine) -> bool:
	return _w.player != null and _w.player.pos.distance_to(m.pos) <= REACH


## Returns {ok, text}: whether it happened, and a line to show the player either way.
func buy(m: Machine, item: String) -> Dictionary:
	var p: Drone = _w.player
	if not can_reach(m):
		return _no("Too far away.")
	if not m.working:
		return _no("It's wrecked: nothing for sale.")
	if not m.offers(item):
		return _no("Sold out.")
	var price := m.price_of(item)
	if _w.ledger.player_cash < price:
		return _no("Not enough cash: it's $%.2f and you have $%.2f." % [price, _w.ledger.player_cash])
	var gear: bool = Catalog.item(item).gear and _w.loadout.has_room()  # (gear goes straight into a free loadout slot)
	if not gear and not Stacks.can_add(p.carry, item, CARRY_SLOTS):
		return _no("Your bag is full.")
	m.output.take(item, 1)
	bought[item] = int(bought.get(item, 0)) + 1
	_w.ledger.player_cash -= price
	_w.logistics.pay_supplier(m, price)
	if _w.loadout.receive(item) == "gear":
		var how: String = {"vehicle": " Press F to ride it, wherever you are.", "board": " Press B to ride it.",
			"phone": " Press C to take it out.", "light": " Press L to switch it on.", "power": " It boosts your phone while it's there."}.get(Catalog.class_of(item), "")
		var a := "an" if _name(item).left(1) in ["a", "e", "i", "o", "u"] else "a"
		return _yes("Bought %s %s for $%.2f: it's in your loadout.%s" % [a, _name(item), price, how])
	return _yes("Bought 1 %s for $%.2f." % [_name(item), price])


## Why the hero can't put up a tent in `city` for `role`, at `place` if one is picked ("" if they can).
func why_no_tent(city: Machine, role: String, place := {}) -> String:
	if place.is_empty():
		if not can_reach(city):
			return "Too far away."
	elif _w.player == null or _w.player.pos.distance_to(place.at) > Placing.REACH:
		return "Too far away."
	var why := _w.lodging.why_not(city, role, place)
	return why if why != "" else why_no_money(city)


## Why the hero can't pay for a tent in `city` just now, or has no room in it ("" if neither).
func why_no_money(city: Machine) -> String:
	if _w.lodging.room_for(city) <= 0:
		return "No room for another tent at this level."
	if not can_afford_tent(city):
		return "Not enough cash: a tent is $%.2f and you have $%.2f." % [_w.lodging.next_tent_cost(city), _w.ledger.player_cash]
	return ""


## Has the hero the cash for another tent in `city`?
func can_afford_tent(city: Machine) -> bool:
	return _w.ledger.player_cash >= _w.lodging.next_tent_cost(city)


## The hero pays for another tent in the tent city `city`: the price comes out of their cash and goes to its keeper, as any
## sale's takings do (the hero's own stake in it comes back to them). With `place` (Lodging.stall_plan), whoever comes sets up
## there: the hero stands by that spot, not by the tents.
func put_up_tent(city: Machine, role: String, place := {}) -> Dictionary:
	var why := why_no_tent(city, role, place)
	if why != "":
		return _no(why)
	var price := _w.lodging.next_tent_cost(city)
	_w.lodging.add_tent(city, role)
	if not place.is_empty():
		_w.lodging.claim(city, role, place)
	_w.ledger.player_cash -= price
	_w.logistics.pay_supplier(city, price)
	_w.gun.credit_hero(price)  # (money the hero puts in is experience for them too)
	return _yes("A tent is up: $%.2f paid to its keeper. %s" % [price, "A %s will come to live in it." % str(Workers.row(role).title).to_lower() if city.working else "Nobody will come while the tent city is wrecked."])


func consume(item: String) -> Dictionary:
	var p: Drone = _w.player
	if p.carry.count(item) < 1:
		return _no("You don't have any.")
	if Catalog.item(item).use() != "consume":
		return _no("You can't eat or drink that.")
	var bar: String = Drone.need_of().get(Catalog.class_of(item), "")
	if p.bars[bar] >= Catalog.item(item).tier and Catalog.item(item).tier < int(Drone.BARS[bar].levels):
		return _no("You're past that: %s only fills the first %d of your %s." % [_name(item), Catalog.item(item).tier, bar])
	var amount: float = _w.needs.eat(p, item)
	p.carry.take(item, 1)
	return _yes("Had 1 %s: %s +%d%%." % [_name(item), bar, roundi(amount * 100.0)])


## The hero moves a handful (a stack) of `item` out of the open container `bin` into their bag. The bag holds any item at all, as
## the stacks go (Stacks); what doesn't fit stays where it was. Returns {ok, text}.
func take_from(bin: WasteBin, item: String) -> Dictionary:
	var p: Drone = _w.player
	if p.pos.distance_to(bin.pos) > Foraging.REACH + 1.0:
		return _no("Too far away.")
	if bin.output.count(item) <= 0:
		return _no("There is none left.")
	var n := 0
	while n < HANDFUL and bin.output.count(item) > 0 and Stacks.can_add(p.carry, item, CARRY_SLOTS):
		p.carry.add(item, 1)
		bin.output.take(item, 1)
		n += 1
	bin.refresh()
	if n == 0:
		return _no("Your bag is full.")
	return _yes("You take %d %s." % [n, _name(item)])


## The hero puts a handful of `item` into the container `bin`, if it is the sort of thing the bin keeps (a recycling bin takes
## bottles). Returns {ok, text}.
func put_in(bin: WasteBin, item: String) -> Dictionary:
	var p: Drone = _w.player
	if p.pos.distance_to(bin.pos) > Foraging.REACH + 1.0:
		return _no("Too far away.")
	if item != bin.item or bin.kind == "fountain":
		return _no("A %s bin keeps %s, not %s." % [WasteBin.label_of(bin.kind), _name(bin.item), _name(item)])
	var n := bin.output.add(item, mini(HANDFUL, p.carry.count(item)))
	if n == 0:
		return _no("It is full.")
	p.carry.take(item, n)
	bin.refresh()
	return _yes("You put %d %s in." % [n, _name(item)])


## The hero hauls `item` from their bag into the working stand `m` that wants it: the runner's own rule (Hauling.complete's drop):
## the stand's owner pays the goods' price into the town's fund and the flat fee to the hauler, cash on delivery, so it takes
## what the owner can find. A stand with more room or money takes more next time. Returns {ok, text}.
func deliver(m: Machine, item: String) -> Dictionary:
	var p: Drone = _w.player
	var owner := _w.drone(m.owner)
	if not can_reach(m) or owner == null:
		return _no("Too far away.")
	if not m.working:
		return _no("It's wrecked: nothing can be delivered until it is mended.")
	if not m.input.caps.has(item):
		return _no("The %s has no use for %s." % [m.display_name().to_lower(), _name(item)])
	var have := p.carry.count(item)
	if have <= 0:
		return _no("You have none.")
	if m.input.room(item) <= 0:
		return _no("It is stocked up with %s." % _name(item))
	var fund: Drone = _w.deposit.fund(m.zone)
	var worth := Catalog.base_price(item)
	var n := mini(mini(have, m.input.room(item)), _w.logistics.hauling.affordable(owner, item))
	if n <= 0:
		return _no("%s can't pay for any just now: the stand needs to earn first." % owner.label)
	var price := worth if fund != null else 0.0  # (no fund to pay it into: the goods are free)
	var fee := Hauling.fee_for(worth, n)
	if fund != null:
		owner.wallet -= price * n
		fund.wallet += price * n
	var idle := not m.making()
	p.carry.take(item, n)
	m.receive(item, n, price + fee / float(n))
	if idle:
		m.craft_progress = 0.0  # (a stand that stood still starts on a whole craft, so the hero sees it run its course)
	owner.wallet -= fee
	_w.ledger.player_cash += fee
	hauled[item] = int(hauled.get(item, 0)) + n
	supplied[m.kind] = int(supplied.get(m.kind, 0)) + n
	return _yes("You deliver %d %s to %s and are paid $%.2f." % [n, _name(item), owner.label, fee])


func _name(item: String) -> String:
	return item.replace("_", " ")


func _yes(text: String) -> Dictionary:
	return {"ok": true, "text": text}


func _no(text: String) -> Dictionary:
	return {"ok": false, "text": text}
