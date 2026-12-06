## Sim tests: navigation. Paths round everything solid, built to change: things can be stamped on and off while the game runs,
## and walkers whose way was changed under them find a new one.
extends TestCase


func _walk(w: World, d: Drone, goal: Vector2, max_steps := 1500) -> int:
	var steps := 0
	while d.pos.distance_to(goal) > 0.6 and steps < max_steps:
		w.walking.step(d, goal, 0.1)
		steps += 1
	return steps


func test_a_short_hop_does_not_go_round_by_the_streets() -> void:
	var w := World.new()
	w.roads = RoadGraph.new()  # three sides of a square, 30 m across: nothing inside it
	w.roads.add_polyline(PackedVector2Array([Vector2(0, 0), Vector2(0, 40), Vector2(30, 40), Vector2(30, 0)]))
	check(w.walking.way(Vector2(1, 5), Vector2(29, 5)) == PackedVector2Array([Vector2(29, 5)]), "28 m across it, where the streets go 98: straight")
	check(w.walking.way(Vector2(0, 5), Vector2(1, 38)).size() > 1, "along a side, the street is hardly longer: by the street")
	w.roads = Fixtures.l_road()
	check(w.walking.way(Vector2(0, 0), Vector2(50, 50)).size() > 1, "and a long walk keeps to the streets, round the corner")


func test_a_clear_way_is_one_straight_line_and_a_blocked_one_goes_round() -> void:
	var w := World.new()
	w.add_fire(Vector2(0, 0))
	check(w.nav.path("district", Vector2(-10, 5), Vector2(10, 5)) == PackedVector2Array([Vector2(10, 5)]), "with nothing in the way it is one straight line")
	var round := w.nav.path("district", Vector2(-10, 0.05), Vector2(10, 0.05))
	check(round.size() >= 2 and round[round.size() - 1] == Vector2(10, 0.05), "with a fire in the way it goes round and ends where asked")
	var clean := true
	for p in round:
		clean = clean and not w.nav.blocked("district", p)
	check(clean, "and none of the points it walks through is in the fire's way")
	var length := 0.0
	var at := Vector2(-10, 0.05)
	for p in round:
		length += at.distance_to(p)
		at = p
	check(length < 21.5, "and it is pulled straight, not a staircase (%.2f m for a 20 m crossing)" % length)


func test_everything_is_cells_so_every_shape_is_walked_round_the_same_way() -> void:
	var w := World.new()
	w.add_vendor("bakery", Vector2(0, 0), 5.0)        # a box
	w.add_fire(Vector2(8, 0))                          # a circle
	w.add_vendor("tent", Vector2(-9, 0), 5.0)          # three walls
	var arrived := 0
	var tries := 0
	for goal in [Vector2(14, 0.2), Vector2(-14, 0.1), Vector2(4, -6), Vector2(-4, 6)]:
		for start in [Vector2(-4, 0.2), Vector2(4, 0.1), Vector2(0, 7), Vector2(12, -3)]:
			var d := w.add_person(start, 0.0)
			tries += 1
			if _walk(w, d, goal) < 1500:
				arrived += 1
	check(arrived == tries, "round a stand, a fire and a tent, from everywhere to everywhere (%d of %d)" % [arrived, tries])


func test_a_tents_open_end_is_just_free_cells() -> void:
	var w := World.new()
	var keeper := w.add_vendor("tent", Vector2(0, 0), 5.0)
	var m := w.machine_of(keeper)
	m.front = Vector2(0, 1)
	var inside := Vector2(0.3, -0.9)
	var behind := Vector2(0, -8)
	check(not w.nav.blocked("district", inside), "the inside of the tent is walkable")
	check(w.nav.blocked("district", Vector2(-0.95, -0.5)), "its side wall is not")
	var way := w.nav.path("district", inside, behind)
	check(not way.is_empty() and way[0].y > 0.8, "from inside to behind it, the way goes out of the open end first (via %s)" % str(way[0] if not way.is_empty() else null))
	# (that walkers then get out and there: footprints.someone_inside_a_tent_leaves_by_the_open_end)


func test_a_wall_can_be_built_and_taken_down_and_the_way_follows() -> void:
	var w := World.new()
	w.add_fire(Vector2(0, 30))  # (a solid somewhere, so the zone has a grid)
	var from := Vector2(-10, 0)
	var to := Vector2(10, 0)
	var v0 := w.nav.version("district")
	check(w.nav.path("district", from, to) == PackedVector2Array([to]), "an open lane: a straight line")
	w.nav.imprint("district", "wall", PackedVector2Array([Vector2(-0.4, -6), Vector2(0.4, -6), Vector2(0.4, 6), Vector2(-0.4, 6)]))
	check(w.nav.version("district") > v0, "building something changes the version: everyone's plans are out of date")
	var around := w.nav.path("district", from, to)
	var length := 0.0
	var at := from
	for p in around:
		length += at.distance_to(p)
		at = p
	check(around.size() >= 2 and length > 22.0, "with a wall across the lane, the way goes round the end of it (%.1f m)" % length)
	check(w.nav.blocked("district", Vector2(0, 0)) and not w.nav.blocked("district", Vector2(0, 9)), "the wall's cells are taken, the ground past its end is not")
	w.nav.release("district", "wall")
	check(w.nav.path("district", from, to) == PackedVector2Array([to]) and not w.nav.blocked("district", Vector2(0, 0)), "taking it down gives the straight line back")


func test_two_things_on_one_cell_keep_it_taken_until_both_are_gone() -> void:
	var w := World.new()
	w.add_fire(Vector2(0, 30))
	var square := func(c: Vector2) -> PackedVector2Array:
		return PackedVector2Array([c + Vector2(-1, -1), c + Vector2(1, -1), c + Vector2(1, 1), c + Vector2(-1, 1)])
	w.nav.imprint("district", "a", square.call(Vector2(0, 0)))
	w.nav.imprint("district", "b", square.call(Vector2(0.5, 0)))
	w.nav.release("district", "a")
	check(w.nav.blocked("district", Vector2(0.4, 0)), "with one gone the other still holds the cell")
	w.nav.release("district", "b")
	check(not w.nav.blocked("district", Vector2(0.4, 0)), "and when both are gone it is free")


func test_a_walker_whose_way_is_built_over_finds_another() -> void:
	var w := World.new()
	w.add_fire(Vector2(0, 30))
	var d := w.add_person(Vector2(-10, 0), 0.0)
	var goal := Vector2(10, 0)
	for i in 30:
		w.walking.step(d, goal, 0.1)  # a few steps along the open lane
	check(d.pos.x > -9.0 and d.pos.x < -2.0, "(under way: %s)" % str(d.pos))
	w.nav.imprint("district", "wall", PackedVector2Array([Vector2(-0.4, -6), Vector2(0.4, -6), Vector2(0.4, 6), Vector2(-0.4, 6)]))
	var steps := _walk(w, d, goal)
	check(steps < 1500 and d.pos.distance_to(goal) <= 0.6, "built over mid-walk, they replan and get there anyway")


func test_a_goal_with_no_way_gives_no_path_and_buildings_are_walked_round() -> void:
	var w := World.new()
	w.add_fire(Vector2(0, 30))
	# a walled yard: four thick walls all round a spot
	var yard := [
		PackedVector2Array([Vector2(-5, -5), Vector2(5, -5), Vector2(5, -3), Vector2(-5, -3)]),
		PackedVector2Array([Vector2(-5, 3), Vector2(5, 3), Vector2(5, 5), Vector2(-5, 5)]),
		PackedVector2Array([Vector2(-5, -5), Vector2(-3, -5), Vector2(-3, 5), Vector2(-5, 5)]),
		PackedVector2Array([Vector2(3, -5), Vector2(5, -5), Vector2(5, 5), Vector2(3, 5)]),
	]
	for k in yard.size():
		w.nav.imprint("district", "yard%d" % k, yard[k])
	check(w.nav.path("district", Vector2(-20, 0), Vector2(0, 0)).is_empty(), "no way into a closed yard: an empty path")
	w.nav.release("district", "yard3")
	check(not w.nav.path("district", Vector2(-20, 0), Vector2(0, 0)).is_empty(), "knock a wall down and there is")
	# a building told about once, off to one side of the fire
	var w2 := World.new()
	w2.add_fire(Vector2(0, 0))
	w2.nav.add_static("district", PackedVector2Array([Vector2(-6, 8), Vector2(6, 8), Vector2(6, 20), Vector2(-6, 20)]))
	check(w2.nav.blocked("district", Vector2(0, 14)), "a building's outline is solid")
	var way := w2.nav.path("district", Vector2(-12, 14), Vector2(12, 14))
	check(way.size() >= 3, "and the way across is round it, not through (%d points)" % way.size())


func test_zones_keep_their_own_grids() -> void:
	var w := World.new()
	w.add_fire(Vector2(0, 0))
	w.build_zone = "far"
	w.add_fire(Vector2(500, 0))
	check(not w.nav.blocked("district", Vector2(500, 0)) and w.nav.blocked("far", Vector2(500, 0)), "a fire is solid in its own zone and not in another")


func test_a_walker_pinned_to_a_wall_by_a_stale_leg_plans_it_again() -> void:
	var w := World.new()
	var m := w.machine_of(w.add_vendor("tent", Vector2(0, 0), 5.0))
	m.front = Vector2(0, 1)
	var d := w.add_runner(Vector2(0, -10), 20.0)
	var goal := Vector2(5, -6)
	d.pos = Vector2(-0.7, -0.7)  # (inside the tent by a side wall, with a leg already checked that now runs out through it)
	d.route = PackedVector2Array([goal])
	d.route_goal = goal
	d.route_nav = w.nav.version("district")
	var start := d.pos
	w.walking.step(d, goal, 1.0)
	check(d.pos == start, "the walls hold them: the leg goes nowhere")
	var steps := _walk(w, d, goal)
	check(steps < 1500, "so it is planned again, and they get there (%.1f m short after %d steps)" % [d.pos.distance_to(goal), steps])


func test_a_next_point_deep_in_a_building_does_not_stop_a_walker_dead() -> void:
	var w := World.new()
	w.add_fire(Vector2(0, 20))  # (something solid, so the zone has a grid)
	w.nav.add_static("district", PackedVector2Array([Vector2(1, -9), Vector2(15, -9), Vector2(15, 9), Vector2(1, 9)]))
	var d := w.add_runner(Vector2(-3, 0), 20.0)
	var inside := Vector2(4.6, 0.1)  # (a street point under a building, as a passage through one is mapped)
	var beside := w.nav.nearest_open("district", inside)  # (the open ground nearest it: where a walker ends up)
	d.pos = beside
	check(w.nav.blocked("district", inside) and beside.distance_to(inside) > 2.0 * Navigation.END_SLACK, "a point %.1f m into a building, and the walker on the open cell nearest it" % beside.distance_to(inside))
	var way := w.nav.path("district", beside, inside)
	check(not way.is_empty() and way[0].distance_to(beside) > 0.05, "the way to it does not begin where they already stand: %s" % [way])
	for i in 60:
		w.walking.step(d, inside, 0.1)
	check(d.pos.distance_to(inside) < 0.1, "and they get there (%.2f m short)" % d.pos.distance_to(inside))


func test_a_street_point_sealed_off_is_passed_over() -> void:
	var w := World.new()
	w.add_fire(Vector2(0, 30))  # (something solid, so the zone has a grid)
	w.roads = RoadGraph.new()
	w.roads.add_polyline(PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(20, 0)]))
	for wall in [Rect2(7, -3, 6, 1), Rect2(7, 2, 6, 1), Rect2(7, -3, 1, 6), Rect2(12, -3, 1, 6)]:  # (a closed yard round the middle point)
		w.nav.add_static("district", PackedVector2Array([wall.position, Vector2(wall.end.x, wall.position.y), wall.end, Vector2(wall.position.x, wall.end.y)]))
	var d := w.add_runner(Vector2(0.2, 0.3), 20.0)
	check(w.nav.path("district", d.pos, Vector2(10, 0)).is_empty() and not w.nav.path("district", d.pos, Vector2(20, 0)).is_empty(), "no way to the point in the yard, but there is one round it")
	var through := 0
	for i in 600:  # (a stall in the street would hold them against its side for good: walls here, which nothing clips, they would cross)
		w.walking.step(d, Vector2(20, 0), 0.1)
		through += 1 if Rect2(8, -2, 4, 4).has_point(d.pos) else 0
	check(d.pos.distance_to(Vector2(20, 0)) <= 0.6 and through == 0, "so they pass it over and get there, round the yard (%.2f m short, %d steps in it)" % [d.pos.distance_to(Vector2(20, 0)), through])


func test_a_camp_keeper_behind_their_stall_goes_round_to_mend_it() -> void:
	var got := 0
	var tried := 0
	for turn in 8:
		var front := Vector2.from_angle(TAU * turn / 8.0 + 0.64)
		for corner in [1.22, -1.22]:  # (a back corner: the post is just through the wall)
			var w := World.new()
			var camp := Camp.pitch(w, Vector2(0.17, 0.31), front, 0.0, "scrap_camp", "Camp keeper")
			var d := w.drone(camp.owner)
			d.pos = camp.pos + Vector2(-front.y, front.x) * corner - front * 2.01
			for i in 150:
				w.walking.step(d, camp.post(), 0.1)
			tried += 1
			got += 1 if d.pos.distance_to(camp.post()) < 0.1 else 0
	check(got == tried, "from either back corner, whichever way it faces, they get to their post (%d of %d)" % [got, tried])
