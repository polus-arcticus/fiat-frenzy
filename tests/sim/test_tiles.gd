## Sim tests: the planet's grid of tiles, and towns on neighbouring tiles.
extends TestCase

const FRANKFURT := [Fixtures.TILE_LAT, Fixtures.TILE_LON]  # the district's origin


func test_a_place_on_the_planet_has_a_tile_and_a_region() -> void:
	var k := TileKey.of(FRANKFURT[0], FRANKFURT[1])
	var region := TileKey.region_of(k)
	check(TileKey.is_tile(k) and k.begins_with("16/") and region.begins_with("10/"), "Frankfurt is in tile %s, region %s" % [k, region])
	var s := TileKey.size_m(region)
	check(s > 380.0 and s < 400.0, "a tile there is about 390 m across (%.1f m)" % s)
	var p := TileKey.local(FRANKFURT[0], FRANKFURT[1], region)
	check(TileKey.rect(k).has_point(p), "the point lies inside its own tile's square (%s in %s)" % [p, TileKey.rect(k)])
	check(TileKey.at(region, p) == k, "and the tile at that point is the same tile")
	var back := TileKey.lat_lon(p, region)
	check(absf(back[0] - FRANKFURT[0]) < 1e-6 and absf(back[1] - FRANKFURT[1]) < 1e-6, "metres go back to the same latitude and longitude")


func test_neighbouring_tiles_line_up_edge_to_edge() -> void:
	var k := TileKey.of(FRANKFURT[0], FRANKFURT[1])
	var n := TileKey.neighbours(k)
	check(n.size() == 4, "a tile inside its region has four neighbours")
	var east := TileKey.key(TileKey.parse(k).x + 1, TileKey.parse(k).y)
	check(east in n, "one of them is the tile to the east")
	check(is_equal_approx(TileKey.rect(k).end.x, TileKey.rect(east).position.x), "whose square starts exactly where this one ends")
	var b := TileKey.border_point(k, east)
	check(is_equal_approx(b.x, TileKey.rect(k).end.x) and TileKey.rect(k).grow(0.01).has_point(b), "the border point is on the shared edge")
	check(not TileKey.border_point(k, TileKey.key(TileKey.parse(k).x + 2, TileKey.parse(k).y)).is_finite(), "tiles that do not touch have no border")


func test_slow_a_dormant_town_lives_in_summary_much_as_it_would_in_full() -> void:
	# (A funded town that keeps going, a grown atom: a town without its bottle depot goes broke and collapses, which is a
	# cascade, not a test of the summary.)
	var full := World.new()
	var summed := World.new()
	for w in [full, summed]:
		Fixtures.grown_atom(w, "a")
		w.begin_play()
		Fixtures.fund(w, "a")
	Fixtures.hero_elsewhere(summed, Vector2(5000, 0))
	summed.ledger.printed = summed.total_money()  # (the fountain prints as it goes: what is in the world is what was printed)
	var where: Array = summed.zones.drones_in("a").map(func(d): return d.pos)
	var leaks := 0
	for i in 3600:
		full.tick(1.0)
		summed.tick(1.0)
		if not is_equal_approx(summed.total_money(), summed.ledger.printed):
			leaks += 1
	var a := Fixtures.sold(full, "a")
	var b := Fixtures.sold(summed, "a")
	check(leaks == 0, "in summary, the money in the world is the same on every tick (%d ticks off)" % leaks)
	check(a > 20 and absf(b - a) <= 0.2 * a, "an hour in summary sells about what an hour in full does (%d in full, %d in summary)" % [a, b])
	var hungry := summed.zones.drones_in("a").filter(func(d): return d.bars.hunger <= 0.0 or d.bars.thirst <= 0.0).size()
	note("starving in full: %d, in summary: %d" % [full.zones.drones_in("a").filter(func(d): return d.bars.hunger <= 0.0 or d.bars.thirst <= 0.0).size(), hungry])
	var people: Array = summed.zones.drones_in("a")
	var strayed := people.filter(func(d): return not d.pos.is_finite() or d.pos.distance_to(Vector2.ZERO) > 400.0)
	check(where.size() == people.size() and strayed.is_empty(), "and everyone is still somewhere on the ground: an errand puts them where it ended (%d strayed)" % strayed.size())


## One hungry person with $20, a bakery `metres` away that is open and has bread, the hero somewhere else: one summary step of
## 10 s on the person's zone. Returns [person, the bakery's owner's machine].
func _hungry_at(metres: float) -> Array:
	var w := World.new()
	var baker := w.add_vendor("bakery", Vector2(metres, 0), 50.0, true)
	var p := w.add_person(Vector2.ZERO)
	p.wallet = 20.0
	p.bars.hunger = 0.1
	Fixtures.hero_elsewhere(w, Vector2(9000, 0))
	TileSummary.new(w).step("district", 10.0)
	return [p, w.machine_of(baker)]


func test_an_errand_in_summary_costs_the_walk_to_it() -> void:
	var near := _hungry_at(8.0)
	var far := _hungry_at(240.0)
	var p_near: Drone = near[0]
	var p_far: Drone = far[0]
	check(near[1].sold_total >= 1 and far[1].sold_total >= 1, "both bought their bread (%d, %d)" % [near[1].sold_total, far[1].sold_total])
	check(p_far.busy > p_near.busy + 20.0 and p_far.busy > 60.0, "the far one is charged the walk: %.0f s against %.0f s" % [p_far.busy, p_near.busy])
	check(p_far.pos.distance_to(Vector2(240, 0)) < 30.0 and p_near.pos.distance_to(Vector2(8, 0)) < 30.0, "and each stands where the errand ended")
	check(p_far.busy > 10.0, "the debt outlasts the step, and is paid off in the next ones")


## Two towns on neighbouring tiles, funded: `a` has no runner and no bins but its garbage (its stands run short), `b` has both.
## Neither has a bottle depot.
func _neighbours() -> Array:
	var a := TileKey.of(FRANKFURT[0], FRANKFURT[1])
	var b := TileKey.key(TileKey.parse(a).x + 1, TileKey.parse(a).y)
	var w := World.new()
	w.zones.add_tile(a)
	w.zones.add_tile(b)
	var short := Atom.seed(w, a, TileKey.rect(a).get_center(), {}, ["garbage"])
	Atom.grow(w, short, -1, ["runner", "bottle_depot"])
	Atom.grow(w, Atom.seed(w, b, TileKey.rect(b).get_center()), -1, ["bottle_depot"])
	w.begin_play()
	for zone in [a, b]:
		Fixtures.fund(w, zone)
	return [w, a, b]


func test_dormant_neighbours_keep_their_goods_and_the_money_adds_up() -> void:
	var n := _neighbours()
	var w: World = n[0]
	w.build_zone = "elsewhere"
	w.add_person(Vector2.ZERO)
	w.zones.active = ["elsewhere"] as Array[String]  # both towns dormant: in summary
	var money := w.total_money()
	var leaks := 0
	for i in 1800:
		w.tick(1.0)
		if not is_equal_approx(w.total_money(), money):
			leaks += 1
	check(leaks == 0, "the money in the world is the same on every tick (%d off)" % leaks)
	check(w.freight.delivered == 0 and w.freight.shipments.is_empty(), "nothing jumps between tiles: the town with no bay is sent nothing")


func test_the_economy_goes_on_in_a_tile_the_hero_is_not_in_with_no_views() -> void:
	var n := _neighbours()
	var w: World = n[0]
	var away: String = n[2]
	w.build_zone = n[1]
	w.add_person(TileKey.rect(n[1]).get_center()).make_needless()  # (the hero's stand-in, on the other tile)
	w.zones.active = [n[1]] as Array[String]
	var where: Array = w.zones.drones_in(away).map(func(d): return d.pos)
	var money := w.total_money()
	var made := w.zones.machines_in(away).map(func(m): return m.crafted_total + m.sold_total)
	var leaks := 0
	for i in 1800:
		w.tick(1.0)
		if not is_equal_approx(w.total_money(), money):
			leaks += 1
	var now := w.zones.machines_in(away).map(func(m): return m.crafted_total + m.sold_total)
	var moved := 0
	var people: Array = w.zones.drones_in(away)
	for i in people.size():
		if people[i].pos != where[i]:
			moved += 1
	check(leaks == 0, "the money adds up on every tick (%d off)" % leaks)
	check(range(made.size()).any(func(i): return now[i] > made[i]), "the other tile's businesses made and sold (%s, was %s)" % [now, made])
	check(moved > 0, "its people and haulers went about their errands, and stand where the last ended (%d moved)" % moved)
	check(not w.is_active(away) and w.zones.running().has(n[1]), "all while only the hero's tile ran in full detail, in a model with no scene")


func test_a_world_of_tiles_knows_which_tile_someone_is_in() -> void:
	var k := TileKey.of(FRANKFURT[0], FRANKFURT[1])
	var east := TileKey.key(TileKey.parse(k).x + 1, TileKey.parse(k).y)
	var w := World.new()
	w.zones.add_tile(k)
	w.zones.add_tile(east)
	var adj := w.zones.adjacent(k)
	check(adj.size() == 1 and adj[0] == east, "two loaded tiles side by side are adjacent")
	var mid_east := TileKey.rect(east).get_center()
	check(w.zones.zone_for(mid_east, k) == east, "walking into the next tile puts you in its zone")
	var far := TileKey.rect(TileKey.key(TileKey.parse(k).x + 5, TileKey.parse(k).y)).get_center()
	check(w.zones.zone_for(far, east) == east, "off the loaded tiles you stay in the zone you were in")
