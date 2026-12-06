## The atom: the smallest town that keeps itself going, and the seed of every new tile (a coordinate in, a tile meshed, an atom
## put down on a street of it). It starts as a tent city and its keeper (the spawn factory: Lodging), its bins and a barrel fire,
## and grows by the one mechanic there is: every tent the hero puts up brings the worker the hero chose for it (Workers).
## Grown without choosing (`grow`: tests and benches), it is these, in this order:
##   money     the bottle depot and its attendant (Deposit: whoever is short of cash takes the town's bottles there)
##   care      a medic and their first aid post (one bed; it grows into the medical tent)
##   supply    a cart runner, who salvages the town's base inputs from its bins (WasteBin) to whatever wants them
##   drink     a lemonade stand
##   food      a bakery (bread needs only leftovers)
##   clothes   a thrift stall (the tailor), of scrap
##   boards    a homeless camp, of scrap
##   electronics an electronics bench, of scrap
##   books     a doom wizard with a blanket of old books, bound out of scrap
## Each comes as a newcomer does, into the tent the hero put up; a business is found wrecked and its owner broke (the hero's
## money gets it going). The tent city's first level holds the keeper and these (`size`), so a
## second of anything, or a farmer, means doing without something else until it is a hostel.
## Its bins (not a role: what the town runs on): a station of three, garbage (scrap: what the tent city's hostel is built of),
## recycling and organics (leftovers: what the bakery and the lemonade stand make bread and lemonade of), and a water fountain;
## a tile has the map's own bins, littered all over it, on top of these (MapLitter): what its towns grow into. And a barrel fire by the market for whoever is
## not housed (the hero, new to the street, gets only a block or two from one: Cold).
class_name Atom
extends RefCounted

## Where each thing stands on its street: [metres along from the site, across ("kerb", "wall" or "road", see StreetFrame), by,
## true for the far side]. The default workers' places by their role (Workers), and the tent city, the bins (the middle of the
## station), the fountain and the fire. The tent row grows down the street from "tent", so nothing stands beyond it.
## LAYOUT is for a street with room on one side only; MARKET for one with room on both: stalls facing each other over an aisle
## (food across from drink, the trades across from the care and the bins), so the town reads as one popup market.
const LAYOUT := {
	"tent": [7.0, "wall", 2.0], "water_stand": [2.5, "kerb", 0.6], "bakery": [-2.5, "kerb", 0.6], "fire": [-4.0, "wall", 1.0],
	"runner": [-6.5, "road", 1.5], "fountain": [-10.0, "kerb", 0.6],
	"bottle_depot": [-14.0, "kerb", 0.6], "first_aid": [-19.0, "wall", 2.0], "bins": [-24.0, "wall", 1.5],
	"thrift_stall": [-32.0, "wall", 2.0], "scrap_camp": [-39.0, "wall", 2.0], "electronics_bench": [-46.0, "wall", 2.0],  # (past the bins: room for a pile beside each)
	"book_stall": [-53.0, "wall", 2.0],
}
const MARKET := {
	"tent": [7.0, "wall", 2.0], "water_stand": [2.5, "kerb", 0.6], "bakery": [2.5, "kerb", 0.6, true], "fire": [-4.0, "wall", 1.0],
	"runner": [-6.5, "road", 1.5], "fountain": [-8.0, "kerb", 0.6],
	"bottle_depot": [-12.0, "kerb", 0.6], "first_aid": [-17.0, "wall", 2.0], "bins": [-24.0, "wall", 1.5],
	"thrift_stall": [-4.0, "wall", 2.0, true], "scrap_camp": [-13.0, "wall", 2.0, true], "electronics_bench": [-23.0, "wall", 2.0, true],  # (a camp's pile lies down the street from it)
	"book_stall": [-32.0, "wall", 2.0, true],
}


## The layout a street `site` takes (StreetFrame).
static func layout_for(site: Dictionary) -> Dictionary:
	return MARKET if site.has("far") else LAYOUT


## In a plaza (a site with "plaza": SiteFinder.plaza) the town is a ring: every stall faces the fire in the middle, and its
## keeper's tent stands beside it, its door to the fire too, so whoever comes to a counter walks over nobody's home.
## RING_PLACES are the places round it, in RING_STEPS to a turn from the way in (the site's "out"), which is kept open between
## food and drink; the tent city's own tent is across from it.
const RING := 12.5        # metres from the middle to the stalls
const BESIDE := 2.4        # from a stall along the ring to the middle of its keeper's tent
const BESIDE_WIDE := {"first_aid": 3.6, "electronics_bench": 3.6}  # (room for the medical tent, and for the charging post)
const SET_BACK := 0.4      # a tent stands this much further out than its stall
const PILE_BEHIND := 4.8   # a camp's pile, out behind it: room to stand and load between them (closer, a runner stood at the wall)
const RING_STEPS := 13
const RING_PLACES := {"water_stand": 1, "bottle_depot": 2, "first_aid": 3, "fountain": 4, "bins": 5, "tent": 6,
	"runner": 7, "electronics_bench": 8, "scrap_camp": 9, "thrift_stall": 10, "book_stall": 11, "bakery": 12}
const RING_PILES := ["thrift_stall", "scrap_camp", "electronics_bench", "book_stall"]  # (the camps: a pile of scrap each)


## A ring's stall `turn` radians round from `middle`, its keeper's tent `beside` it (toward the next place round): {at, front,
## tent}, and with `piled` "pile" (where a camp's scrap lies: out behind it).
static func around(middle: Vector2, turn: float, radius := RING, piled := false, beside := BESIDE) -> Dictionary:
	var out := Vector2.from_angle(turn)
	var place := {"at": middle + out * radius, "front": -out, "tent": middle + out * radius + beside_of(-out, beside)}
	if piled:
		place["pile"] = middle + out * (radius + PILE_BEHIND)
	return place


## Where the tent of a stall facing `front` stands, from the stall.
static func beside_of(front: Vector2, beside := BESIDE) -> Vector2:
	return front.orthogonal() * beside - front * SET_BACK


## Where `role` (a worker's, or "tent", "bins", "fountain", "fire") stands on `site`: {at, front}, and in a ring what `around`
## says.
static func spot(site: Dictionary, role: String) -> Dictionary:
	if not site.has("plaza"):
		var row: Array = layout_for(site)[role]
		return {"at": StreetFrame.place(site, row), "front": StreetFrame.facing(site, row)}
	var middle: Vector2 = site.point
	if role == "fire":
		return {"at": middle, "front": site.out}
	var turn: float = (site.out as Vector2).angle() + TAU * RING_PLACES[role] / RING_STEPS
	var place := around(middle, turn, RING, role in RING_PILES, BESIDE_WIDE.get(role, BESIDE))
	var out := Vector2.from_angle(turn)
	if role == "tent":  # (the keeper's own tent, which is their counter too)
		place = {"at": middle + out * (RING + SET_BACK), "front": -out}
	elif role == "runner":  # (no counter: they wait inside the ring, their tent where a stall would be)
		place = {"at": middle + out * (RING - 2.0), "front": -out, "tent": middle + out * (RING + SET_BACK)}
	return place


## The middle of `city`'s ring, if its town is one (Residence.ringed), or Vector2.INF.
static func ring_middle(city: Machine) -> Vector2:
	if not city.residence.ringed():
		return Vector2.INF
	var drink: Dictionary = city.residence.slots.water_stand
	return (drink.at as Vector2) + (drink.front as Vector2) * RING


## The aisle of `city`'s market, if it stands on both sides of its street: {from, to: the ends of the middle line, side: the way
## across to the far stalls, half: from the middle line to the stalls on each side, tents: how far across from the tent row
## the far wall's places are (a vector)}; else {}. Read off the places it keeps (the two stalls that face each other), so a
## town laid out along one side, an old save's say, has none.
static func market(city: Machine) -> Dictionary:
	var slots: Dictionary = city.residence.slots
	if city.residence.ringed() or not (slots.has("water_stand") and slots.has("bakery") and slots.has("electronics_bench")) or (slots.bakery.front as Vector2).dot(city.front) > -0.9:
		return {}
	var side: Vector2 = city.front
	var half: float = ((slots.bakery.at as Vector2) - (slots.water_stand.at as Vector2)).dot(side) * 0.5
	var middle: Vector2 = (slots.water_stand.at as Vector2) + side * half
	var along := side.orthogonal()
	var ends: Array = slots.values().map(func(s): return ((s.at as Vector2) - middle).dot(along))
	return {"from": middle + along * ends.min(), "to": middle + along * ends.max(), "side": side, "half": half,
		"tents": side * ((slots.electronics_bench.at as Vector2) - city.pos).dot(side)}


## How many people an atom holds when it has grown: its keeper and the default workers (the first level of its tent city:
## Catalog).
static func size() -> int:
	return 1 + Workers.default_roles().size()


## The atom's own bins on `site`: a station (WasteBin.station_kinds, or `kinds`) against the wall, and a fountain at the kerb, each
## facing the street.
static func add_bins(w: World, site: Dictionary, kinds: Array = []) -> void:
	var bins := spot(site, "bins")
	var along: Vector2 = (bins.front as Vector2).orthogonal() if site.has("plaza") else site.along
	for b in w.add_bin_station(bins.at, along, kinds.filter(func(k): return k != "fountain")):
		b.front = bins.front
	if kinds.is_empty() or kinds.has("fountain"):
		var fountain := spot(site, "fountain")
		w.add_bin("fountain", fountain.at).front = fountain.front


## Puts an atom down in `zone` on `site` (a StreetFrame site; an open street through `at` if there is none), as it is
## found: the tent city standing, its keeper in its one tent, its bins and fire, and a place on the street kept for each founder.
## `bins`: the station's kinds (WasteBin.station_kinds unless given; with "fountain" for the fountain), none without
## `own_bins`. Returns the tent city.
static func seed(w: World, zone: String, at: Vector2, site := {}, bins: Array = [], own_bins := true) -> Machine:
	if site.is_empty():
		site = StreetFrame.open_site(at)
	var home := spot(site, "tent")
	var street_side: Vector2 = home.front
	w.build_zone = zone
	var city := w.machine_of(w.add_stall("tent", home.at, street_side))
	city.residence.wing = signf(Vector2(-street_side.y, street_side.x).dot(site.along))
	for role in Workers.default_roles():
		city.residence.slots[role] = spot(site, role)
	if own_bins:  # (a littered tile has its bins already: MapLitter)
		add_bins(w, site, bins)
	w.add_fire(spot(site, "fire").at)  # a barrel fire by the market: its people are housed (warm), but a stranger is not (see Cold)
	w.lodging.house_everyone(city)
	return city


## Grows `city` through the default workers at once, as the hero would by putting up a tent for each (at no cost):
## the next `n` of them (all, unless given), but for the roles in `skip` (a town laid out without them). Returns who came.
static func grow(w: World, city: Machine, n := -1, skip: Array = []) -> Array[Drone]:
	var came: Array[Drone] = []
	var left := Workers.default_roles().size() if n < 0 else n
	while left > 0 and w.lodging.next_default(city, skip) != "":
		if not w.lodging.add_tent(city, w.lodging.next_default(city, skip)):
			break
		var d := w.lodging.arrive(city)
		if d == null:
			break
		came.append(d)
		left -= 1
	return came
