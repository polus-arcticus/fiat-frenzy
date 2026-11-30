## The atom: the smallest town that keeps itself going, and the seed of every new tile (a coordinate in, a tile meshed, an atom
## put down on a street of it). It starts as a tent city and its keeper (the spawn factory: Lodging), its bins and a barrel fire,
## and grows by the one mechanic there is: every tent the hero puts up brings the worker the hero chose for it (Workers).
## Grown without choosing (`grow`: tests, benches, the standard cluster), it is these, in this order:
##   money     the bottle depot and its attendant (Deposit: whoever is short of cash takes the town's bottles there)
##   care      a medic and their first aid post (one bed; it grows into the medical tent)
##   supply    a cart runner, who salvages the town's base inputs from its bins (WasteBin) to whatever wants them
##   drink     a lemonade stand
##   food      a bakery (bread needs only leftovers)
##   clothes   a thrift stall (the tailor), of scrap
##   boards    a homeless camp, of scrap
## Each comes as a newcomer does, into the tent the hero put up; a business is found wrecked and its owner broke (the hero's
## money gets it going: Cluster.fund). The tent city's first level holds the keeper and seven more (MachineDef.cap), so a
## second of anything, or a farmer, means doing without something else until it is a hostel.
## Its bins (not a role: what the town runs on): a station of three, garbage (scrap: what the tent city's hostel is built of),
## recycling and organics (leftovers: what the bakery and the lemonade stand make bread and lemonade of), and a water fountain;
## a tile has the map's own bins, littered all over it, on top of these (MapLitter): what its towns grow into. And a barrel fire by the market for whoever is
## not housed (the hero, new to the street, gets only a block or two from one: Cold).
## The Red Cross van is not part of it (that is the story's).
class_name Atom
extends RefCounted

## Where each thing stands on its street: [metres along from the site, across ("kerb", "wall" or "road", see Cluster.spot), by].
## The default workers' places by their role (Workers), and the tent city, the bins (the middle of the station), the fountain
## and the fire. The tent row grows down the street from "tent", so nothing stands beyond it.
const LAYOUT := {
	"tent": [7.0, "wall", 2.0], "lemonade_stand": [2.5, "kerb", 0.6], "bakery": [-2.5, "kerb", 0.6], "fire": [-4.0, "wall", 1.0],
	"runner": [-6.5, "road", 1.5], "fountain": [-10.0, "kerb", 0.6],
	"bottle_depot": [-14.0, "kerb", 0.6], "first_aid": [-19.0, "wall", 2.0], "bins": [-24.0, "wall", 1.5],
	"thrift_stall": [-32.0, "wall", 2.0], "scrap_camp": [-39.0, "wall", 2.0],  # (past the bins: room for a pile beside each)
}


## How many people an atom holds when it has grown: its keeper and the default workers (the first level of its tent city:
## Catalog).
static func size() -> int:
	return 1 + Workers.default_roles().size()


## The atom's own bins on `site`: a station (WasteBin.station_kinds, or `kinds`) against the wall, and a fountain at the kerb, each
## facing the street.
static func add_bins(w: World, site: Dictionary, kinds: Array = []) -> void:
	var street_side: Vector2 = -(site.out as Vector2)
	for b in w.add_bin_station(_at(site, "bins"), site.along, kinds.filter(func(k): return k != "fountain")):
		b.front = street_side
	if kinds.is_empty() or kinds.has("fountain"):
		w.add_bin("fountain", _at(site, "fountain")).front = street_side


static func _at(site: Dictionary, role: String) -> Vector2:
	var l: Array = LAYOUT[role]
	return Cluster.spot(site, l[0], l[1], l[2])


## Puts an atom down in `zone` on `site` (a street frame: see Cluster; an open street through `at` if there is none), as it is
## found: the tent city standing, its keeper in its one tent, its bins and fire, and a place on the street kept for each founder.
## `bins`: the station's kinds (WasteBin.station_kinds unless given; with "fountain" for the fountain), none without
## `own_bins`. Returns the tent city.
static func seed(w: World, zone: String, at: Vector2, site := {}, bins: Array = [], own_bins := true) -> Machine:
	if site.is_empty():
		site = Cluster.open_site(at)
	var street_side: Vector2 = -(site.out as Vector2)
	w.build_zone = zone
	var keeper := w.add_vendor("tent", _at(site, "tent"), 0.0, true, true)
	var city := w.machine_of(keeper)
	city.front = street_side
	keeper.pos = city.post()
	city.residence.wing = signf(Vector2(-street_side.y, street_side.x).dot(site.along))
	for role in Workers.default_roles():
		city.residence.slots[role] = {"at": _at(site, role), "front": street_side}
	if own_bins:  # (a littered tile has its bins already: MapLitter)
		add_bins(w, site, bins)
	w.add_fire(_at(site, "fire"))  # a barrel fire by the market: its people are housed (warm), but a stranger is not (see Cold)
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
