## Sim tests: the tent city, a town's spawn factory (see Lodging). Every test that moves money checks it is all accounted
## for.
extends TestCase


func _city(w: World, zone := "town") -> Machine:
	return w.zones.machines_in(zone).filter(func(m): return m.shelter != null)[0]


func _run(w: World, seconds: int) -> void:
	Fixtures.run(w, seconds, true)


func test_everyone_in_an_atom_has_a_tent_of_their_own() -> void:
	var w := World.new()
	var city := Fixtures.grown_atom(w, "town")
	var people := w.zones.drones_in("town")
	check(city.working, "as an atom is found, its tent city is standing (everything else is wrecked)")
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
	check(Fixtures.accounted(w), "the money is accounted for")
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
	check(w.ledger.printed == printed and w.ledger.sunk == sunk and Fixtures.accounted(w), "nothing is printed or spent away: the money only moves")
	check(not w.commerce.put_up_tent(city, "runner").ok and city.residence.tents == Atom.size() + 1 and is_equal_approx(w.ledger.player_cash, 20.0 - price), "and with $5 left there is no second one")


func test_the_hero_places_a_new_workers_stall() -> void:
	var w := World.new()
	var city := Atom.seed(w, "town", Vector2.ZERO)
	Fixtures.raise(city)
	w.begin_play()
	var spot := city.pos + city.front * 12.0
	w.add_player(spot + city.front * 3.0, 40.0)
	check(Lodging.by_hand("runner") and not Lodging.by_hand("fruit_gardener") and Lodging.by_hand("bakery"), "a stall is placed by hand, a runner's too; a garden goes where the land is")
	var far := w.lodging.stall_plan(city, "bakery", city.pos + city.front * (Lodging.TOWN_REACH + 5.0), city.front)
	w.player.pos = (far.at as Vector2) + city.front * 2.0
	check(not w.commerce.put_up_tent(city, "bakery", far).ok and w.ledger.player_cash == 40.0, "not out of the town's reach, and nothing is paid")
	w.player.pos = spot + city.front * 3.0
	var row_end := w.lodging.stall_plan(city, "bakery", city.residence.bed_pos(city, 2), city.front)
	check(w.lodging.why_not_at(city, row_end) != "", "nor where the row of tents grows")
	var plan := w.lodging.stall_plan(city, "bakery", spot, city.front)
	var put := w.commerce.put_up_tent(city, "bakery", plan)
	check(put.ok and w.ledger.player_cash < 40.0, "on open ground by the town: the tent is paid for (%s)" % put.text)
	check(not w.commerce.put_up_tent(city, "water_stand", w.lodging.stall_plan(city, "water_stand", spot, city.front)).ok, "and the spot is theirs: nothing else goes on it")
	var data: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var again := World.new()
	var loaded := Atom.seed(again, "town", Vector2.ZERO)
	again.add_player(Vector2.ZERO, 0.0)
	Snapshot.new(again).apply(data)
	check(loaded.residence.chosen.has("bakery") and (loaded.residence.chosen.bakery[0].at as Vector2).distance_to(spot) < 0.01, "the claim is saved")
	_run(w, int(Lodging.ARRIVE_EVERY) + 2)
	var stalls := w.machines.filter(func(m): return m.kind == "bakery")
	check(stalls.size() == 1 and stalls[0].pos.distance_to(spot) < 0.01 and city.residence.chosen.is_empty(), "and whoever comes sets up just there")
	check(Fixtures.accounted(w), "the money is accounted for")
	var hers := w.lodging.stall_plan(city, "runner", city.pos + city.front * 18.0, city.front)
	w.player.pos = (hers.at as Vector2) + city.front * 3.0
	check(w.commerce.put_up_tent(city, "runner", hers).ok, "a runner's stall goes down the same way")
	_run(w, int(Lodging.ARRIVE_EVERY) + 2)
	var stall: HaulerStall = w.hauler_stalls.back()
	var runner := w.drone(stall.owner)
	check(stall.pos.distance_to(hers.at) < 0.01 and runner.kind == "runner" and runner.home.distance_to(stall.post()) < 0.01 and stall.solid() in w.zones.solids_in("town"), "it stands there, solid, and their runner waits at it")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var third := World.new()
	Atom.seed(third, "town", Vector2.ZERO)
	third.add_player(Vector2.ZERO, 0.0)
	Snapshot.new(third).apply(kept)
	check(third.hauler_stalls.size() == 1 and third.hauler_stalls[0].owner == runner.uid and third.hauler_stalls[0].pos.distance_to(hers.at) < 0.01, "and it is saved")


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


# A tile's atom, grown, its tent city a hostel (room for more tents).
func _tents_build() -> World:
	var w := World.new()
	var tile := Fixtures.tile_key()
	w.zones.add_tile(tile)
	Fixtures.raise(Fixtures.grown_atom(w, tile, TileKey.rect(tile).get_center()))
	return w


func test_tents_and_homes_are_saved() -> void:
	var tile := Fixtures.tile_key()
	var a := _tents_build()
	a.add_player(Vector2.ZERO, 10.0)
	a.gun_owned = true
	a.begin_play()
	for i in 3:
		a.lodging.add_tent(_city(a, tile), "runner")
	for i in 120:
		a.tick(1.0)
	var data: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(a).capture()))
	var fresh := _tents_build()
	fresh.add_player(Vector2.ZERO, 0.0)
	Snapshot.new(fresh).apply(data)
	var city := _city(fresh, tile)
	check(city.residence.tents == Atom.size() + 3 and city.residence.tents == _city(a, tile).residence.tents and fresh.lodging.housed(city).size() == a.lodging.housed(_city(a, tile)).size(), "a loaded save has the tent city's tents and who lives in them (%d tents)" % city.residence.tents)
