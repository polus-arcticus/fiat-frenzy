## Sim tests: how a town grows (Workers, Lodging). Each tent the hero puts up in a tent city is for a worker the hero chooses,
## who comes, sets up what they keep (a business wrecked, its keeper broke) and moves in. Some there can only be one of, and a
## farmer needs land in walking reach. Grown without choosing (Atom.grow) it is the default workers, in their order.
extends TestCase

const ORDER := ["bottle_depot", "first_aid", "runner", "water_stand", "bakery", "thrift_stall", "scrap_camp", "electronics_bench", "book_stall"]


func _atom() -> Array:
	var w := World.new(false)
	var city := Atom.seed(w, "atom", Vector2.ZERO)
	return [w, city]


## The hero puts up a tent for a `role` and waits for whoever comes for it. Returns who came (the new drone).
func _arrival(w: World, city: Machine, role: String) -> Drone:
	var before := w.drones.size()
	w.lodging.add_tent(city, role)
	Fixtures.run(w, int(Lodging.ARRIVE_EVERY) + 1, true)
	return w.drones[before] if w.drones.size() > before else null


func _role(w: World, d: Drone) -> String:
	if d == null:
		return "nobody"
	return w.lodging.role_of(d)


## A piece of farm land at `at`, as the map gives one (OsmFarms): `kind` "field", "allotment" or "glasshouse".
func _farm(at: Vector2, plots := 3, crop := "grain", kind := "allotment") -> Dictionary:
	return {"crop": crop, "kind": kind, "post": at, "front": Vector2(0, 1), "plots": plots, "area": plots * 1000.0}


func test_an_atom_starts_as_a_tent_city_and_its_keeper() -> void:
	var s := _atom()
	var w: World = s[0]
	var city: Machine = s[1]
	check(w.drones.size() == 1 and w.drones[0].bed == city.uid and city.working, "one person: the tent keeper, in the one tent of a standing tent city")
	check(w.bins.size() == 4 and w.fires.size() == 1 and w.bottle_depots.is_empty() and w.hospitals.is_empty(), "its bins and a fire, and nothing else yet")
	check(w.lodging.free_tents(city) == 0 and w.lodging.room_for(city) == ORDER.size(), "nobody comes until the hero puts up a tent; there is room for %d" % w.lodging.room_for(city))
	check(Workers.default_roles() == ORDER and city.residence.slots.keys() == ORDER, "a place on the street is kept for each of the default workers")
	check(w.lodging.missing(city) == Workers.NEEDS, "and it has none of what a town can't do without (%s)" % [w.lodging.missing(city)])


func test_the_tent_brings_whoever_the_hero_chose() -> void:
	var s := _atom()
	var w: World = s[0]
	var city: Machine = s[1]
	var came: Array = []
	for role in ["scrap_camp", "bakery", "runner"]:
		var d := _arrival(w, city, role)
		came.append(_role(w, d))
		check(d != null and d.bed == city.uid, "the %s lives in the tent put up for them" % role)
	check(came == ["scrap_camp", "bakery", "runner"], "in the order chosen: %s" % [came])
	var stalls := w.machines.filter(func(m): return m.residence == null)
	check(stalls.size() == 2 and stalls.all(func(m): return not m.working and w.drone(m.owner).wallet == 0.0), "every business came wrecked, its keeper broke")
	check(w.lodging.missing(city) == ["drink", "bottles", "care"], "the town still lacks %s" % [w.lodging.missing(city)])
	check(is_equal_approx(w.total_money(), w.ledger.printed), "the money adds up (putting up the tents printed nothing)")


func test_those_awaited_come_one_at_a_time_and_an_empty_tent_waits_for_nobody() -> void:
	var s := _atom()
	var w: World = s[0]
	var city: Machine = s[1]
	w.lodging.add_tent(city, "runner")
	w.lodging.add_tent(city, "bakery")
	w.lodging.add_tent(city)
	check(city.residence.queue == ["runner", "bakery"] and w.lodging.missing(city) == ["drink", "bottles", "care"], "two are on the way, and count toward what the town has")
	Fixtures.run(w, int(Lodging.ARRIVE_EVERY) + 1, true)
	check(w.drones.size() == 2 and city.residence.queue == ["bakery"], "the first one first")
	Fixtures.run(w, int(Lodging.ARRIVE_EVERY) * 3, true)
	check(w.drones.size() == 3 and city.residence.queue.is_empty() and w.lodging.free_tents(city) == 1, "then the other; the tent put up for nobody stays empty")


func test_what_can_t_be_chosen_says_why() -> void:
	var s := _atom()
	var w: World = s[0]
	var city: Machine = s[1]
	check(w.lodging.why_not(city, "bottle_depot") == "" and w.lodging.why_not(city, "grain_gardener").contains("victory garden"), "a depot can be had; a gardener wants ground in reach")
	w.lodging.add_tent(city, "bottle_depot")
	check(w.lodging.why_not(city, "bottle_depot") == "Already here.", "one depot a town, from the moment it is on the way")
	w.farms = [_farm(Vector2(Lodging.FARM_REACH + 20.0, 0))]
	check(w.lodging.why_not(city, "grain_gardener") != "", "land too far to walk to doesn't count")
	w.farms = [_farm(Vector2(60, 40), 3, "grain", "field")]
	check(w.lodging.why_not(city, "grain_gardener") != "", "nor does an open field: a farm is dear, and a garden isn't one")
	w.farms = [_farm(Vector2(60, 40))]
	check(w.lodging.why_not(city, "grain_gardener") == "" and w.lodging.why_not(city, "fruit_gardener") == "", "allotments near do, for either crop")
	w.lodging.add_tent(city, "fruit_gardener")
	check(w.lodging.why_not(city, "grain_gardener") != "", "one gardener a garden, whichever they grow")
	Atom.grow(w, city)
	check(w.lodging.room_for(city) == 0 and w.lodging.why_not(city, "runner").contains("No room"), "and a full tent city takes nobody more")


func test_a_gardener_is_one_of_the_town() -> void:
	var s := _atom()
	var w: World = s[0]
	var city: Machine = s[1]
	w.farms = [_farm(Vector2(60, 40), 4, "grain", "allotment")]
	var d := _arrival(w, city, "fruit_gardener")
	var m := w.machine_of(d)
	check(_role(w, d) == "fruit_gardener" and m.kind == "fruit_garden" and m.pos == Vector2(60, 40) and m.plots == 1, "a gardener takes up the allotments: a garden of what they were chosen for, at their post, one small plot")
	check(m.def().garden and is_equal_approx(m.rate_per_min, 0.2), "a victory garden is the one small bed: a fifth of a unit a minute")
	check(d.bed == city.uid and not d.needless and not d.aloof and d.wallet == 0.0 and not m.working, "housed, hungry like anyone, broke, and the stand wrecked")
	w.lodging.add_tent(city)
	check(w.lodging.why_not(city, "grain_gardener") != "", "the land is theirs")


func test_gardens_go_in_the_park_a_tent_city_is_in() -> void:
	var s := _atom()
	var w: World = s[0]
	var city: Machine = s[1]
	check(w.lodging.why_not(city, "grain_gardener") != "", "a tent city on the street, with no park or allotments, has no ground for gardens")
	var park := PackedVector2Array([Vector2(-40, -40), Vector2(120, -40), Vector2(120, 80), Vector2(-40, 80)])
	w.parks = [park]
	check(w.lodging.why_not(city, "grain_gardener") == "" and w.lodging.why_not(city, "fruit_gardener") == "", "in a park, gardeners can be chosen")
	var first := w.machine_of(_arrival(w, city, "grain_gardener"))
	var second := w.machine_of(_arrival(w, city, "fruit_gardener"))
	check(first != null and second != null and first.kind == "grain_garden" and second.kind == "fruit_garden", "one grows grain and one fruit")
	var back1: Vector2 = -first.front
	check(Geometry2D.is_point_in_polygon(first.pos, park) and Geometry2D.is_point_in_polygon(first.pos + back1 * Lodging.BED_DEEP, park), "the garden and its bed are in the park")
	check(first.pos.distance_to(second.pos) >= Lodging.GARDEN_ROOM and first.front.dot((city.pos - first.pos).normalized()) > 0.9, "a garden from the next, and its stand faces the tents")
	w.parks = [PackedVector2Array([Vector2(-300, -300), Vector2(-290, -300), Vector2(-290, -290)])]
	check(w.lodging.why_not(city, "grain_gardener") != "", "a park far off is no help")


func test_a_second_of_a_trade_sets_up_on_clear_ground() -> void:
	var s := _atom()
	var w: World = s[0]
	var city: Machine = s[1]
	Atom.grow(w, city, 5)
	var first := w.machine_of(w.lodging.resident(city, "bakery"))
	var d := _arrival(w, city, "bakery")
	var second := w.machine_of(d)
	check(second != null and second != first and second.kind == "bakery", "a second baker comes")
	var others := w.machines.filter(func(m): return m != second and m.residence == null) + w.bins + w.fires + w.bottle_depots + w.hospitals
	check(others.all(func(o): return o.pos.distance_to(second.pos) >= Lodging.STALL_ROOM), "and sets up clear of everything else")
	check(_arrival(w, city, "runner") != null and w.zones.runners_in("atom").size() == 2, "a second runner too")


func test_grown_without_choosing_it_is_the_default_town() -> void:
	var s := _atom()
	var w: World = s[0]
	var city: Machine = s[1]
	var came := Atom.grow(w, city)
	check(came.map(func(d): return _role(w, d)) == ORDER, "Atom.grow brings the default workers in order, without the wait")
	check(w.lodging.missing(city).is_empty() and Atom.grow(w, city).is_empty(), "with nothing missing, and no more once they are all there")


func test_a_second_tent_city_is_a_town_of_its_own() -> void:
	var s := _atom()
	var w: World = s[0]
	var city: Machine = s[1]
	Atom.grow(w, city, 3)  # (the depot, the medic and a runner)
	var second := w.lodging.found(Vector2(60, 20), Vector2(0, -1), "atom")
	check(w.lodging.why_not(second, "bottle_depot") == "", "it may have a bottle depot of its own")
	var came: Array = []
	for role in ["bottle_depot", "first_aid", "runner"]:
		came.append(_role(w, _arrival(w, second, role)))
	check(came == ["bottle_depot", "first_aid", "runner"], "and its own people come: %s" % [came])
	check(w.bottle_depots.size() == 2 and is_equal_approx(w.total_money(), w.ledger.printed), "two depots, and the money still adds up")


## A place throws away what it throws away: more tent cities share it. (More is to be had only further out, in the tile's
## littered bins.)
func test_more_tent_cities_throw_nothing_more_away() -> void:
	var s := _atom()
	var w: World = s[0]
	var city: Machine = s[1]
	Atom.grow(w, city)
	var bins := func() -> Dictionary:
		var out := {}
		for b in w.bins:
			out[b.item] = float(out.get(b.item, 0.0)) + b.rate
		for item in out:
			out[item] = snappedf(out[item], 0.001)  # (summed first: three thirds make one)
		return out
	var one: Dictionary = bins.call()
	Atom.grow(w, w.lodging.found(Vector2(60, 20), Vector2(0, -1), "atom"))
	check(bins.call() == one, "with a second tent city grown beside the first, the bins give what they gave (%s, then %s)" % [one, bins.call()])


func test_a_park_camp_is_not_the_towns_own() -> void:
	var s := _atom()
	var w: World = s[0]
	var city: Machine = s[1]
	w.build_zone = "atom"
	Camp.pitch(w, Vector2(-40, 30), Vector2(0, -1), Camp.KEEPER_WALLET, "scrap_camp", "Camp keeper", true)  # (with its own fire: its keeper lives by it)
	Atom.grow(w, city)
	check(w.machines.filter(func(m): return m.kind == "scrap_camp").size() == 2, "the atom still brings its own camp: the park's keeper is not housed in its tent city")


func test_who_is_awaited_is_saved() -> void:
	var s := _atom()
	var w: World = s[0]
	var city: Machine = s[1]
	w.lodging.add_tent(city, "bakery")
	var data: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var fresh := _atom()
	Snapshot.new(fresh[0]).apply(data)
	var again: Machine = fresh[0].machines[0]
	check(again.residence.queue == ["bakery"] and again.residence.tents == 2, "a save keeps the tent and who is on the way")
	Fixtures.run(fresh[0], int(Lodging.ARRIVE_EVERY) + 1, true)
	check(fresh[0].machines.any(func(m): return m.kind == "bakery"), "and they come")
