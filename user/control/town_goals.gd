## Goals about one town, as it is brought up a tent at a time: what the story's tutorial (Tutorial) and a tile's goals
## (LandingObjectives) both read off it. Each says which town (`_city`) and who in it follows a role, by its own names for them
## (`_who`).
class_name TownGoals
extends Goals

var _w: World


## The town's tent city, or null before there is one.
func _city() -> Machine:
	return null


## Whoever in the town is `role`, or null while nobody is.
func _who(_role: String) -> Drone:
	return null


func _has(role: String) -> bool:
	return _who(role) != null


## The business `role` runs, or null.
func _stand(role: String) -> Machine:
	var d := _who(role)
	return _w.machine_of(d) if d != null else null


## Where `role` is, for the beacon (null while nobody is).
func _pos(role: String) -> Variant:
	var d := _who(role)
	return d.pos if d != null else null


## Is `role`'s business open?
func _working(role: String) -> bool:
	var m := _stand(role)
	return m != null and m.working


## The hero's share of `role`'s business (0 with none).
func _stake(role: String) -> float:
	var m := _stand(role)
	return m.equity.share(_w.ledger.local) if m != null else 0.0


## What a tent costs, as the goals say it.
func _tent_price() -> int:
	return int(_w.lodging.next_tent_cost(_city()))


## Sales of food and drink (at whatever level) in the town to its own people: what a passerby buys on the way through feeds
## nobody here.
func _sold() -> int:
	var city := _city()
	if city == null:
		return 0
	var n := 0
	for m in _w.zones.machines_in(city.zone):
		if m.trade in ["bread", "drinks"]:
			n += m.sold_total
	return n - _w.passersby.sales
