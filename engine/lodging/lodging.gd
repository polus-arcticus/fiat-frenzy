## Lodging: the tent city, the cluster's spawn factory (as in Planet Crafter, where every drone station is a drone). It is the
## tent keeper's business (the "tent" kind), tents for one person each: everyone in the cluster lives in one (`Drone.bed`),
## and while the tent city stands it keeps them warm, day and night (`is_housed`). How many tents it has is how many people the
## cluster holds, up to what its level allows (Machine.tent_room: a hostel holds twice as many):
##   a tent added   the hero pays for it with the money gun: a tent's price (Catalog "tent"), printed and spent (sunk): the
##                  canvas and the cot. (The keeper also sells tents, of scrap, to take away: one put down in the street
##                  founds a tent city of its own, see `found`.)
##   who comes      the hero chooses, tent by tent (Workers: every one of them brings a trade, so a town never grows mouths
##                  without work: 2026-11-25). While the tent city stands (repaired), whoever was chosen comes, one every
##                  ARRIVE_EVERY seconds, sets up what they keep, moves in and stays. An empty tent nobody was chosen for
##                  stays empty.
## Nobody is turned out: there is no taking a tent away. A wrecked tent city keeps its tents and its people, but nobody new comes,
## and it warms nobody.
## (Barrel fires are things the tent keeper sells, for the hero to place: not part of the tent city.)
class_name Lodging
extends RefCounted

const MERGE := {"waiting": "max"}  # (see Merge)
const RUNNER_PURSE := 20.0  # (a runner's cart is no stall to mend: they come with enough to buy a load off a shelf)
const STALL_ROOM := 2.5      # metres a stall needs clear round it
const SEARCH := 12           # how many steps (Residence.STEP) out along the street a place is looked for, either way
const FARM_REACH := 220.0    # metres from the tent city a farmer will walk to their land
const ARRIVE_EVERY := 30.0   # seconds between arrivals, while someone is awaited
const NEWCOMER_PURSE := 15.0  # what the keeper of a tent city put down in the street brings (`found`)

var waiting := {}  # tent city uid -> seconds an empty tent has waited for its newcomer

var _w: World


func _init(world: World) -> void:
	_w = world


## Everyone who lives in `city`, in the order they came: the `i`th of them has the `i`th tent. (Wherever they are: someone who
## has gone over to the next tile keeps their tent at home, so it is not free for a newcomer.)
func housed(city: Machine) -> Array:
	return _w.drones.filter(func(d): return d.bed == city.uid)


func free_tents(city: Machine) -> int:
	return city.residence.tents - housed(city).size()


## Where `d` sleeps in `city`: the middle of their own tent.
func bed_of(city: Machine, d: Drone) -> Vector2:
	return city.residence.bed_pos(city, maxi(0, housed(city).find(d)))


## A tent in `city` for everyone in its zone who has none, but for `except` (the story's own people, say), putting up as many as
## that takes, free: this is how a cluster is laid out, not something the hero buys.
func house_everyone(city: Machine, except: Array = []) -> void:
	for d in _w.zones.drones_in(city.zone):
		if d.bed == "" and not d in except:
			d.bed = city.uid
	set_tents(city, maxi(city.residence.tents, housed(city).size()))


func set_tents(city: Machine, n: int) -> void:
	city.residence.tents = n
	city.refit()
	_w.zones.invalidate()  # (the row's ground changed: the walkers' grid is redrawn)


## Does `d` have a tent in a tent city that stands? (Then they are warm.)
func is_housed(d: Drone) -> bool:
	if d.bed == "":
		return false
	var city = _w.thing(d.bed)
	return city is Machine and city.working


## How many more tents `city` may have at its level (or as its scenario allowed it: `Residence.tents_cap`).
func room_for(city: Machine) -> int:
	return maxi(0, maxi(city.tent_room(), city.residence.tents_cap) - city.residence.tents)


func next_tent_cost(_city: Machine) -> float:
	return Catalog.base_price("tent")


## Adds a tent to `city` for a worker of `role` (Workers; "" for nobody in particular: it stands empty): false if there is no
## room at its level. (What the hero pays for one: Commerce.put_up_tent; a town grown or laid out at once costs nobody
## anything.)
func add_tent(city: Machine, role := "") -> bool:
	if room_for(city) <= 0:
		return false
	set_tents(city, city.residence.tents + 1)
	if role != "":
		city.residence.queue.append(role)
	_w.events.append("t=%d a tent was put up in the %s%s: %d tents" % [_w.clock.time, city.display_name(),
		" for a %s" % str(Workers.row(role).title).to_lower() if role != "" else "", city.residence.tents])
	return true


## Why `city` can't take a tent for a worker of `role` ("" if it can).
func why_not(city: Machine, role: String) -> String:
	var row := Workers.row(role)
	if row.is_empty():
		return "Nobody does that."
	if room_for(city) <= 0:
		return "No room for another tent at this level."
	if row.get("unique", false) and (resident(city, role) != null or role in city.residence.queue):
		return "Already here."
	if row.get("farm", false):
		if _free_farms(city).size() <= city.residence.queue.count(role):
			return "No free farm land within walking reach."
	elif role != "runner" and _place_for(city, role).is_empty():
		return "No clear ground left for it."
	return ""


## Which of a town's needs (Workers.NEEDS) nobody in `city` sees to, nor is on the way to.
func missing(city: Machine) -> Array:
	var roles: Array = housed(city).map(role_of) + city.residence.queue
	var covered: Array = roles.map(func(r): return Workers.row(r).get("covers", ""))
	return Workers.NEEDS.filter(func(need): return not need in covered)


## The first of the default workers (Workers.default_roles, but for `skip`) that `city` neither has nor awaits, or "" once it
## has them all: how a town is grown when nobody is choosing, and what the tutorial suggests.
func next_default(city: Machine, skip: Array = []) -> String:
	var taken: Array = housed(city).map(role_of) + city.residence.queue
	for role in Workers.default_roles():
		if not role in taken and not role in skip:
			return role
	return ""


## A tent put down in the street at `at`, its open end toward `front`: a tent city of its own, at level 1, standing, with one
## tent, and a newcomer who keeps it and lives in it (a name nobody near has). It grows as any does: a tent put up brings someone
## new. Returns the tent city. (The tent itself was bought: nothing is printed here but the keeper's purse, which they brought.)
func found(at: Vector2, front: Vector2, zone: String) -> Machine:
	var was := _w.build_zone
	_w.build_zone = zone
	var keeper := _w.add_vendor("tent", at, NEWCOMER_PURSE, true, false)
	_w.build_zone = was
	var city := _w.machine_of(keeper)
	city.front = front
	keeper.pos = city.post()
	keeper.bed = city.uid
	keeper.arrived_at = _w.clock.time
	set_tents(city, 1)
	_w.arrivals.append(city)
	_w.arrivals.append(keeper)
	_w.events.append("t=%d a tent city was founded: %s keeps it" % [_w.clock.time, keeper.label])
	return city


func step(dt: float) -> void:
	var taken := {}  # tent city uid -> tents taken (counted once a tick, not once a city)
	for d in _w.drones:
		if d.bed != "":
			taken[d.bed] = int(taken.get(d.bed, 0)) + 1
	for m in _w.machines:
		if m.residence == null or m.zone in _w.zones.asleep:
			continue
		if not m.working or m.residence.queue.is_empty() or m.residence.tents - int(taken.get(m.uid, 0)) <= 0:
			waiting.erase(m.uid)
			continue
		waiting[m.uid] = float(waiting.get(m.uid, 0.0)) + dt
		if waiting[m.uid] >= ARRIVE_EVERY:
			waiting[m.uid] = 0.0
			arrive(m)


## The first of those awaited who can set up comes to `city`'s empty tent now (Atom.grow does not wait for them). Returns who
## came (null if there is no empty tent, nobody awaited, or nowhere for any of them yet: they wait).
func arrive(city: Machine) -> Drone:
	if free_tents(city) <= 0:
		return null
	var queue := city.residence.queue
	for i in queue.size():
		var d := _settle(city, queue[i])
		if d != null:
			queue.remove_at(i)
			return d
	return null


## Who in `city` is its first worker of `role` (Workers), or null if none has come.
func resident(city: Machine, role: String) -> Drone:
	for d in housed(city):
		if role_of(d) == role:
			return d
	return null


## Which worker's role `d` holds (Workers): a business's kind (a bakery levelled up into a bake shop is still a baker's), the
## premises' kind, "runner", or "farmer".
func role_of(d: Drone) -> String:
	match d.kind:
		"runner":
			return "runner"
		"attendant":
			return "bottle_depot"
		"medic":
			return "first_aid"
	var m := _w.machine_of(d)
	if m == null:
		return ""
	return "farmer" if m.def().by_area else m.kind


## Where `city`'s next worker of `role` sets up: the place kept for them (Atom.seed lays one out for each of the default
## workers), or else, for the first of them without one and for every one after, the nearest clear ground along the city's own
## street: either way from it, past the tent row on the side it grows, and off the places still kept for others. {} if none.
func _place_for(city: Machine, role: String) -> Dictionary:
	var res := city.residence
	var taken: Array = housed(city).map(role_of)
	if res.slots.has(role) and not role in taken:
		return res.slots[role]
	if role == "runner":  # (nothing to put down: they wait in front of the city)
		return {"at": city.pos + city.front * STALL_ROOM, "front": city.front}
	var along := Vector2(-city.front.y, city.front.x) * res.wing
	var row_end := maxi(city.tent_room(), res.tents_cap) * Residence.TENT_WIDTH + STALL_ROOM
	for k in range(1, SEARCH + 1):
		for side in [-1.0, 1.0]:
			var out := Residence.STEP * k
			var at: Vector2 = city.pos + along * side * out
			if (side > 0.0 and out < row_end) or _w.nav.blocked(city.zone, at) or not _clear(city.zone, at):
				continue
			if res.slots.keys().any(func(r): return not r in taken and r != role and (res.slots[r].at as Vector2).distance_to(at) < STALL_ROOM):
				continue
			return {"at": at, "front": city.front}
	return {}


## The farm land a farmer of `city` could take up: within walking reach, with a place for a stand, and nobody's yet, nearest
## first.
func _free_farms(city: Machine) -> Array:
	var out: Array = _w.farms.filter(func(f): return (f.post as Vector2).is_finite() and city.pos.distance_to(f.post) <= FARM_REACH \
		and not _w.machines.any(func(m): return m.def().by_area and m.pos.distance_to(f.post) < STALL_ROOM))
	out.sort_custom(func(a, b): return city.pos.distance_squared_to(a.post) < city.pos.distance_squared_to(b.post))
	return out


## A worker of `role` sets up and moves into `city`'s waiting tent: a business wrecked and its keeper broke (the hero's money
## gets it going). Null if there is nowhere for them yet (they wait).
func _settle(city: Machine, role: String) -> Drone:
	var row := Workers.row(role)
	var farm: Dictionary = {}
	var place := {}
	if row.get("farm", false):
		var free := _free_farms(city)
		if free.is_empty():
			return null
		farm = free[0]
		place = {"at": farm.post, "front": farm.front}
	else:
		place = _place_for(city, role)
	if place.is_empty():
		return null
	var at: Vector2 = place.at
	var front: Vector2 = place.front
	var was := _w.build_zone
	_w.build_zone = city.zone
	var keeper: Drone
	var made: Variant = null  # (what they set up, for the views)
	match role:
		"bottle_depot":
			keeper = _w.add_bottle_depot(at, front)
			made = _w.bottle_depots[_w.bottle_depots.size() - 1]
		"first_aid":
			keeper = _w.add_first_aid(at, front)
			made = _w.hospitals[_w.hospitals.size() - 1]
		"runner":
			keeper = _w.add_runner(at, RUNNER_PURSE)
		_:
			var stall: Machine
			if row.get("camp", false):
				stall = Camp.pitch(_w, at, front, 0.0, role, row.title, false, city)
				keeper = _w.drone(stall.owner)
				_w.arrivals.append(_w.bins[_w.bins.size() - 1])  # (its pile)
				_share(city.zone, "garbage")
			else:
				keeper = _w.add_farm(farm.crop, at, front, int(farm.get("plots", 1))) if not farm.is_empty() else _w.add_vendor(role, at, 0.0, false, true)
				stall = _w.machine_of(keeper)
				stall.front = front
				keeper.pos = stall.post()
			stall.working = false  # (found wrecked, like any business: the hero's money mends it)
			stall.refresh()
			made = stall
	_w.build_zone = was
	keeper.bed = city.uid
	keeper.arrived_at = _w.clock.time
	if made != null:
		_w.arrivals.append(made)
	_w.arrivals.append(keeper)
	_w.zones.invalidate()
	_w.events.append("t=%d %s came to live in the %s: %s" % [_w.clock.time, keeper.label, city.display_name(), _w.profession_of(keeper).to_lower()])
	return keeper


## The town's own bins of `kind` in `zone` share one bin's rate (WasteBin.KINDS): a stall's pile beside it shows where the
## scrap lies, but the street throws away no more for it. (Three piles at a full rate each had the hostel built of scrap by
## day 14.) A round's bins and a tile's littered ones are supply of their own.
func _share(zone: String, kind: String) -> void:
	var same := _w.zones.bins_in(zone).filter(func(b): return b.kind == kind and b.far <= 0.0 and b.source != "litter")
	for b in same:
		b.rate = float(WasteBin.KINDS[kind].rate) / same.size()


## Is there room for a stall at `at`: nothing else of the street's within STALL_ROOM of it?
func _clear(zone: String, at: Vector2) -> bool:
	for list in [_w.machines, _w.fires, _w.hospitals, _w.bottle_depots, _w.bins]:
		for o in list:
			if o.zone == zone and o.pos.distance_to(at) < STALL_ROOM:
				return false
	return true
