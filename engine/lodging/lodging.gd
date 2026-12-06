## Lodging: the tent city, a town's spawn factory (as in Planet Crafter, where every drone station is a drone). It is the
## tent keeper's business (the "tent" kind), tents for one person each: everyone in the town lives in one (`Drone.bed`),
## and while the tent city stands it keeps them warm, day and night (`is_housed`). How many tents it has is how many people the
## town holds, up to what its level allows (Machine.tent_room: a hostel holds twice as many):
##   a tent added   the hero pays a tent's price (`next_tent_cost`) from their cash to the keeper, a sale like any other
##                  (Commerce.put_up_tent). (The keeper also sells tents, of scrap, to take away: one put down in the street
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

const RUNNER_PURSE := 20.0  # (a runner's cart is no stall to mend: they come with enough to buy a load off a shelf)
const STALL_ROOM := 2.5      # metres a stall needs clear round it
const SEARCH := 12           # how many steps (Residence.STEP) out along the street a place is looked for, either way
const RING_OUT := 9.0        # how much wider each further ring of a plaza's town is
const FARM_REACH := 220.0    # metres from the tent city a gardener will walk to their garden
const PARK_NEAR := 25.0      # a tent city this close to a park's edge is in it, as far as its gardeners go
const GARDEN_ROOM := 10.0    # metres between one victory garden's stand and the next
const BED_HALF := 3.8        # a garden's bed (FieldView), behind its stand: half as wide as that...
const BED_DEEP := 8.0        # ...and this deep
const GARDEN_OFF_RING := 8.0 # how far outside a ring's stalls a garden is dug (past its tents and piles)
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
	if city.residence.pitches.has(d.uid):
		return Residence.bed_in(city.residence.pitches[d.uid])
	return city.residence.bed_pos(city, maxi(0, housed(city).find(d)))


## In a ring, `d` of `city` pitches their tent at `at`, its open end toward `front`. (A row's tents are the row.)
func pitch_tent(city: Machine, d: Drone, at: Vector2, front: Vector2) -> void:
	if city.residence.ringed():
		city.residence.pitches[d.uid] = {"at": at, "front": front}
		_w.zones.invalidate()


## A place in a ring for someone with none kept: round it again further out (or in a gap of the first), facing the middle,
## the stall's spot and its tent's beside it both clear. `piled`: a camp's, with its pile. {} if none.
func _ring_place(city: Machine, piled := false) -> Dictionary:
	var middle := Atom.ring_middle(city)
	var kept: Array = []
	var taken: Array = housed(city).map(role_of)
	for role in city.residence.slots:
		if not role in taken:
			kept.append(city.residence.slots[role].at)
	for k in 5:
		var radius := Atom.RING + RING_OUT * k
		for step in Atom.RING_STEPS * 2:
			var turn: float = city.front.angle() + PI / Atom.RING_STEPS * (step + 0.5)
			var place := Atom.around(middle, turn, radius, piled)
			var spots: Array = [place.at, place.tent] + ([place.pile] if piled else [])
			if spots.all(func(p): return not _w.nav.blocked(city.zone, p) and _clear(city.zone, p)) \
					and not kept.any(func(p): return (p as Vector2).distance_to(place.at) < STALL_ROOM):
				return place
	return {}


## A tent in `city` for everyone in its zone who has none, but for `except` (the story's own people, say), putting up as many as
## that takes, free: this is how a town is laid out, not something the hero buys.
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


## Seconds until the next newcomer comes to `city`, while someone is awaited.
func next_arrival_in(city: Machine) -> float:
	return ARRIVE_EVERY - float(waiting.get(city.uid, 0.0))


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
		var awaited: int = city.residence.queue.filter(func(r): return Workers.row(r).get("farm", false)).size()
		if _garden_sites(city, awaited + 1).size() <= awaited:
			return "No ground for a victory garden within reach: a park the tents are in, or allotments."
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
	var keeper := _w.add_stall("tent", at, front, NEWCOMER_PURSE, true, false)
	_w.build_zone = was
	var city := _w.machine_of(keeper)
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
## premises' kind, "runner", or a gardener's (of the crop they grow).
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
	return m.item + "_gardener" if m.def().by_area else m.kind


## Where `city`'s next worker of `role` sets up: the place kept for them (Atom.seed lays one out for each of the default
## workers), or else, for the first of them without one and for every one after, the nearest clear ground along the city's own
## street: either way from it, past the tent row on the side it grows, and off the places still kept for others; in a market
## (Atom.market) on either side of the street, facing in. {} if none.
func _place_for(city: Machine, role: String) -> Dictionary:
	var res := city.residence
	var taken: Array = housed(city).map(role_of)
	if res.slots.has(role) and not role in taken:
		return res.slots[role]
	if res.ringed():
		return _ring_place(city, Workers.row(role).get("camp", false))
	if role == "runner":  # (nothing to put down: they wait in front of the city)
		return {"at": city.pos + city.front * STALL_ROOM, "front": city.front}
	var along := Vector2(-city.front.y, city.front.x) * res.wing
	var row_end := maxi(city.tent_room(), res.tents_cap) * Residence.TENT_WIDTH + STALL_ROOM
	var market := Atom.market(city)
	for k in range(1, SEARCH + 1):
		for side in [-1.0, 1.0]:
			for far in ([false] if market.is_empty() else [false, true]):
				var out := Residence.STEP * k
				var at: Vector2 = city.pos + along * side * out + (market.tents if far else Vector2.ZERO)
				if (not far and side > 0.0 and out < row_end) or _w.nav.blocked(city.zone, at) or not _clear(city.zone, at):
					continue
				if res.slots.keys().any(func(r): return not r in taken and r != role and (res.slots[r].at as Vector2).distance_to(at) < STALL_ROOM):
					continue
				return {"at": at, "front": -city.front if far else city.front}
	return {}


## Where `city`'s gardeners could set up, nearest first, as many as `want` of them: [{at, front}]. Allotments and glasshouses
## within walking reach (their land is the map's: OsmFarms; open fields are farms, and a farm is dear), and the park the tent
## city is in or beside, a garden at a time on clear ground. Each is somewhere nobody's garden is yet.
func _garden_sites(city: Machine, want: int) -> Array:
	var out: Array = _w.farms.filter(func(f): return f.kind != "field" and (f.post as Vector2).is_finite() \
		and city.pos.distance_to(f.post) <= FARM_REACH and not _w.machines.any(func(m): return m.def().by_area and m.pos.distance_to(f.post) < STALL_ROOM))
	out.sort_custom(func(a, b): return city.pos.distance_squared_to(a.post) < city.pos.distance_squared_to(b.post))
	var sites: Array = out.map(func(f): return {"at": f.post, "front": f.front})
	var park := _w.park_at(city.pos, PARK_NEAR)
	if not park.is_empty():
		var chosen: Array = sites.map(func(s): return s.at)
		while sites.size() < want * 2:  # (the park's, past the land: all that is looked at is that there are enough)
			var site := _park_site(city, park, chosen)
			if site.is_empty():
				break
			chosen.append(site.at)
			sites.append(site)
	sites.sort_custom(func(a, b): return city.pos.distance_squared_to(a.at) < city.pos.distance_squared_to(b.at))
	return sites.slice(0, want)


## The nearest clear ground in `park` for a garden, facing the tent city: its stand and the bed behind it all in the park, clear
## of walls and water, off the stands about and of the gardens `chosen` (stand places), and outside a town's ring. {} if there
## is none within reach.
func _park_site(city: Machine, park: PackedVector2Array, chosen: Array) -> Dictionary:
	var ring := Atom.ring_middle(city)
	for k in range(1, int(FARM_REACH / 4.0)):
		var radius := 4.0 + 4.0 * k
		for step in 24:
			var at: Vector2 = city.pos + Vector2.from_angle(TAU * step / 24.0) * radius
			var back: Vector2 = (at - city.pos).normalized()
			var side := back.orthogonal()
			var fits := _clear(city.zone, at) and not _w.nav.blocked(city.zone, at)
			for part in [[0.0, 0.0], [0.0, BED_HALF], [0.0, -BED_HALF], [BED_DEEP * 0.5, 0.0], [BED_DEEP, BED_HALF], [BED_DEEP, -BED_HALF]]:
				var p: Vector2 = at + back * part[0] + side * part[1]
				fits = fits and Geometry2D.is_point_in_polygon(p, park) and not _w.nav.blocked(city.zone, p)
				fits = fits and not (ring.is_finite() and p.distance_to(ring) < Atom.RING + GARDEN_OFF_RING)
			fits = fits and not chosen.any(func(c): return (c as Vector2).distance_to(at) < GARDEN_ROOM)
			fits = fits and not _w.machines.any(func(m): return m.def().by_area and m.pos.distance_to(at) < GARDEN_ROOM)
			if fits:
				return {"at": at, "front": -back}
	return {}


## A worker of `role` sets up and moves into `city`'s waiting tent: a business wrecked and its keeper broke (the hero's money
## gets it going). Null if there is nowhere for them yet (they wait).
func _settle(city: Machine, role: String) -> Drone:
	var row := Workers.row(role)
	var place := {}
	if row.get("farm", false):
		var sites := _garden_sites(city, 1)
		if sites.is_empty():
			return null
		place = sites[0]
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
			_w.arrivals.append(_w.machine_of(keeper))  # (and its sorting line, which draws nothing until its level)
		"first_aid":
			keeper = _w.add_first_aid(at, front)
			made = _w.hospitals[_w.hospitals.size() - 1]
		"runner":
			keeper = _w.add_runner(at, RUNNER_PURSE)
		_:
			var stall: Machine
			if row.get("camp", false):
				stall = Camp.pitch(_w, at, front, 0.0, role, row.title, false, city, place.get("pile", Vector2.INF))
				keeper = _w.drone(stall.owner)
				_w.arrivals.append(_w.bins[_w.bins.size() - 1])  # (its pile)
				_share(city.zone, "garbage")
			else:
				keeper = _w.add_garden(row.crop, at, front) if row.has("crop") else _w.add_stall(role, at, front, 0.0, false)
				stall = _w.machine_of(keeper)
			stall.working = false  # (found wrecked, like any business: the hero's money mends it)
			stall.refresh()
			made = stall
	_w.build_zone = was
	keeper.bed = city.uid
	keeper.arrived_at = _w.clock.time
	if city.residence.ringed():  # (their tent: beside their stall; a gardener's, out at their garden, a spare one by the ring)
		var spare := place if place.has("tent") else _ring_place(city)
		if not spare.is_empty():
			pitch_tent(city, keeper, spare.tent, spare.front)
	if made != null:
		_w.arrivals.append(made)
	_w.arrivals.append(keeper)
	_w.zones.invalidate()
	_w.events.append("t=%d %s came to live in the %s: %s" % [_w.clock.time, keeper.label, city.display_name(), _w.profession_of(keeper).to_lower()])
	return keeper


## The town's own bins of `kind` in `zone` share one bin's rate (WasteBin.KINDS): a stall's pile beside it shows where the
## scrap lies, but the street throws away no more for it. (Three piles at a full rate each had the hostel built of scrap by
## day 14.) A tile's littered bins are supply of their own.
func _share(zone: String, kind: String) -> void:
	var same := _w.zones.bins_in(zone).filter(func(b): return b.kind == kind and b.source != "litter")
	for b in same:
		b.rate = float(WasteBin.KINDS[kind].rate) / same.size()


## Is there room for a stall at `at`: nothing else of the street's within STALL_ROOM of it?
func _clear(zone: String, at: Vector2) -> bool:
	return _w.zones.standing_in(zone).all(func(o): return o.pos.distance_to(at) >= STALL_ROOM \
		and (not o is Machine or o.residence == null or o.residence.pitches.values().all(func(p): return (p.at as Vector2).distance_to(at) >= STALL_ROOM)))
