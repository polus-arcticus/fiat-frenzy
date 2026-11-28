## Sim tests: the tent city, the cluster's spawn factory (see Lodging). Every test that moves money checks it is all accounted
## for.
extends TestCase


func _accounted(w: World) -> bool:
	return is_equal_approx(w.total_money(), w.ledger.printed)


func _city(w: World, zone := "town") -> Machine:
	return w.zones.machines_in(zone).filter(func(m): return m.shelter != null)[0]


func _run(w: World, seconds: int) -> void:
	Fixtures.run(w, seconds, true)


func test_everyone_in_a_cluster_has_a_tent_of_their_own() -> void:
	var w := World.new()
	Cluster.found(w, "town", Vector2.ZERO)
	var city := _city(w)
	var people := w.zones.drones_in("town")
	check(city.working, "as a cluster is found, its tent city is standing (everything else is wrecked)")
	var home := city.residence
	check(people.all(func(d): return d.bed == city.uid) and home.tents == people.size(), "a tent each for its %d people" % people.size())
	check(people.any(func(d): return d.kind == "attendant" and d.bed == city.uid), "the bottle depot's attendant too")
	check(city.shelter.capacity == home.tents and people.all(func(d): return w.lodging.is_housed(d)), "each is housed, and so kept warm")
	var spots := people.map(func(d): return w.lodging.bed_of(city, d))
	check(Fixtures.spread(spots) >= Residence.TENT_WIDTH - 0.01, "each sleeps in their own tent, side by side (%.1f m apart)" % Fixtures.spread(spots))
	check(city.solid().enclosure.half.x > (home.tents - 1) * Residence.TENT_WIDTH * 0.5, "and the row's ground takes in every tent")
	check(w.machines.all(func(m): return (m.residence != null) == (m == city)), "the tent city is the one machine with homes (a Residence); the stalls have none")


func test_a_new_tent_brings_someone_new() -> void:
	var w := World.new()
	var city := Atom.seed(w, "town", Vector2.ZERO)
	w.begin_play()
	var before := w.drones.size()
	_run(w, int(Lodging.ARRIVE_EVERY) + 2)
	check(w.drones.size() == before, "every tent lived in: nobody new comes")
	city.working = false
	w.lodging.add_tent(city, "bakery")
	_run(w, int(Lodging.ARRIVE_EVERY) * 2)
	check(w.drones.size() == before, "nor while the tent city is wrecked, even with a tent empty")
	city.working = true
	_run(w, int(Lodging.ARRIVE_EVERY) + 2)
	var newcomer: Drone = w.drones.back()
	check(w.drones.size() == before + 1 and newcomer.bed == city.uid and newcomer.zone == "town", "a tent empty in a standing tent city: someone new comes to live in it (%s, %s)" % [newcomer.label, w.profession_of(newcomer)])
	check(w.lodging.free_tents(city) == 0 and newcomer in w.arrivals, "and takes it (and is there for the views)")
	check(_accounted(w), "the money is accounted for")
	_run(w, int(Lodging.ARRIVE_EVERY) * 2)
	check(w.drones.size() == before + 1, "and no more come")


## (Who comes, in what order, and that a funded atom then runs on its own: test_founders, tile_landing.it_keeps_itself_going.)
func test_a_tent_city_holds_an_atoms_worth_until_it_is_built_up() -> void:
	var w := World.new()
	var city := Fixtures.grown_atom(w)
	w.begin_play()
	check(city.residence.tents == Atom.size() and w.lodging.room_for(city) == 0, "a grown atom's tent city is full at its first level: %d tents, its keeper's and its founders'" % city.residence.tents)
	w.add_player(city.pos + city.front * 2.0, 20.0)
	var keeper := w.drone(city.owner)
	var had := keeper.wallet
	check(not w.commerce.put_up_tent(city, "runner").ok and city.residence.tents == Atom.size() and w.ledger.player_cash == 20.0, "so no tent can be put up, and nothing is paid")
	Fixtures.raise(city)
	check(w.lodging.room_for(city) == Atom.size(), "a hostel at level 2, it has room for an atom's worth more")
	var printed := w.ledger.printed
	var sunk := w.ledger.sunk
	var price := Catalog.base_price("tent")
	check(w.commerce.put_up_tent(city, "runner").ok and city.residence.tents == Atom.size() + 1, "a tent costs $%.0f" % price)
	check(is_equal_approx(w.ledger.player_cash, 20.0 - price) and is_equal_approx(keeper.wallet, had + price), "out of the hero's cash and into the keeper's wallet")
	check(w.ledger.printed == printed and w.ledger.sunk == sunk and _accounted(w), "nothing is printed or spent away: the money only moves")
	check(not w.commerce.put_up_tent(city, "runner").ok and city.residence.tents == Atom.size() + 1 and is_equal_approx(w.ledger.player_cash, 20.0 - price), "and with $5 left there is no second one")


func test_the_medic_tends_whoever_is_down() -> void:
	var w := World.new()
	Fixtures.grown_atom(w)
	var post: Hospital = w.hospitals[0]
	var people := w.zones.drones_in("atom").filter(func(d): return d.kind != "medic")
	people[0].bars.hunger = 0.0
	people[1].bars.thirst = 0.0
	w.tick(1.0)
	check(post.patients.size() == 1 and people[0].care == "patient" or people[1].care == "patient", "the medic takes the first of the two who went down into the one bed")
	check(people.filter(func(d): return d.care == "down").size() == 1, "the other waits, down, for the bed")


func _tents_build(tiles: Array) -> World:
	var w := World.new()
	for k in tiles:
		w.zones.add_tile(k)
		Cluster.build(w, k, TileKey.rect(k).get_center())
	return w


# Two saves of one tile: `a` with three more tents put up, `b` without; both run two minutes.
func _tents_saves(tile: String) -> Array:
	var a := _tents_build([tile])
	var b := _tents_build([tile])
	for w in [a, b]:
		w.add_player(Vector2.ZERO, 10.0)
		w.gun_owned = true
		w.begin_play()
	for i in 3:
		a.lodging.add_tent(_city(a, tile), "runner")
	for i in 120:
		a.tick(1.0)
		b.tick(1.0)
	return [a, b]


func _tents_tile() -> String:
	var t0 := TileKey.parse(TileKey.of(50.1086307, 8.6687641))
	return TileKey.key(t0.x, t0.y)


func test_tents_and_homes_are_saved() -> void:
	var tile := _tents_tile()
	var a: World = _tents_saves(tile)[0]
	var data: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(a).capture()))
	var fresh := _tents_build([tile])
	fresh.add_player(Vector2.ZERO, 0.0)
	Snapshot.new(fresh).apply(data)
	var city := _city(fresh, tile)
	check(city.residence.tents == _city(a, tile).residence.tents and fresh.lodging.housed(city).size() == a.lodging.housed(_city(a, tile)).size(), "a loaded save has the tent city's tents and who lives in them (%d tents)" % city.residence.tents)


func test_slow_tents_and_homes_are_merged() -> void:
	var tile := _tents_tile()
	var saves := _tents_saves(tile)
	var a: World = saves[0]
	var b: World = saves[1]
	var m := Merge.combine(Snapshot.new(a).capture(), Snapshot.new(b).capture(), _tents_build)
	var merged := _city(m, tile)
	check(merged.residence.tents == _city(a, tile).residence.tents and merged.shelter.capacity == merged.residence.tents, "merged, the tent city has the tents the save that put them up had (Residence's MERGE: the most)")
	check(_accounted(m), "and the money is accounted for")
