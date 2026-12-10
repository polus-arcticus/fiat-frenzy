## Sim tests: a vehicle drives itself along the streets with the hero aboard while the world runs on, and (further down) money
## on its floor: it lies where it fell in the vehicle's own frame and goes where the vehicle goes, nobody but the hero takes
## it, and it all adds up.
extends TestCase


func _stop() -> Array:
	var w := World.new()
	w.roads = Fixtures.l_road()  # along the x axis to (50, 0), then down to (50, 50)
	var bus := w.transit.add("bus", "bus", Vector2(2, 0), 0.0)
	w.add_player(Vector2(2, 3))
	return [w, bus]


func test_the_bus_waits_until_someone_boards() -> void:
	var s := _stop()
	var w: World = s[0]
	var bus: Vehicle = s[1]
	for i in 50:
		w.tick(0.1)
	check(bus.state == Vehicle.State.AT_STOP and bus.pos == Vector2(2, 0), "it stays at its stop")
	check(bus.home == Vector2(2, 0) and w.transit.vehicle("bus") == bus, "which is its home, and it is the world's bus")
	check(not w.transit.board(bus, Vector2(INF, INF)), "it won't go nowhere")


func test_it_drives_the_streets_and_the_hero_goes_with_it() -> void:
	var s := _stop()
	var w: World = s[0]
	var bus: Vehicle = s[1]
	check(w.transit.board(bus, Vector2(50, 50)) and bus.state == Vehicle.State.DRIVING and bus.aboard, "boarding sets it off")
	check(not w.transit.board(bus, Vector2(0, 0)), "and it cannot be boarded again while it is out")
	var passed_corner := false
	var together := true
	var t := 0.0
	while bus.state == Vehicle.State.DRIVING and t < 60.0:
		w.tick(0.1)
		t += 0.1
		if bus.pos.distance_to(Vector2(50, 0)) < 4.0:
			passed_corner = true
		together = together and w.player.pos == bus.pos
	check(together, "the hero is where the bus is, the whole way")
	check(passed_corner, "it went round the street corner, not across the block")
	check(bus.state == Vehicle.State.ARRIVED and bus.pos == Vector2(50, 50), "it arrived exactly where it was going")
	check(t > 12.0 and t < 28.0, "about 100 m, setting off gently, slowing for the corner and braking to a stop: %.1f s" % t)
	check(w.events.any(func(e): return e.contains("pulls out")) and w.events.any(func(e): return e.contains("has stopped")), "and the feed says what it did")
	w.transit.disembark()
	var left := w.player.pos
	w.tick(1.0)
	check(not bus.aboard and bus.state == Vehicle.State.ARRIVED, "getting off leaves the bus where it stopped")
	check(left == Vector2(50, 50), "with the hero beside it")


func test_the_world_keeps_running_during_the_ride() -> void:
	var s := _stop()
	var w: World = s[0]
	var baker := w.add_vendor("bakery", Vector2(20, 5), 0.0, true, true)
	w.machine_of(baker).input.add("leftovers", 20)
	var before := w.machine_of(baker).crafted_total
	w.transit.board(s[1], Vector2(50, 50))
	for i in 100:
		w.tick(0.1)
	check(w.machine_of(baker).crafted_total > before and w.clock.time > 9.0, "the bakery kept baking and the clock ran while the bus was out")


func test_arriving_is_told_to_whoever_listens() -> void:
	var s := _stop()
	var w: World = s[0]
	var bus: Vehicle = s[1]
	var heard: Array = []
	w.transit.arrived.connect(func(v: Vehicle) -> void: heard.append([v, v.flag]))
	w.transit.board(bus, Vector2(50, 50), [], false, 0.0, "got_there")
	Fixtures.until(w, func(): return bus.state == Vehicle.State.ARRIVED, 60)
	check(heard == [[bus, "got_there"]], "its arrival is told once, with what it counts as (%s)" % [heard])
	check(w.quests.done("got_there"), "and the world gives the story's quests the flag (World: the composition root)")


func test_a_first_stretch_that_doubles_back_is_dropped() -> void:
	var w := World.new()
	# a street whose nearest corner to the bus is behind it: (-6, 1), then the way on east
	w.roads = RoadGraph.new()
	w.roads.add_polyline(PackedVector2Array([Vector2(-6, 1), Vector2(30, 1), Vector2(60, 1)]))
	var bus := w.transit.add("bus", "bus", Vector2(0, 0), 0.0)
	w.add_player(Vector2(0, 3))
	check(w.transit.board(bus, Vector2(60, 1)), "it sets off")
	check(bus.path.pts.size() > 1 and bus.path.pts[1].x > 0.0, "and its first stretch is forward, not back to the corner behind it")
	var t := 0.0
	while bus.state == Vehicle.State.DRIVING and t < 60.0:
		w.tick(0.1)
		t += 0.1
	check(bus.state == Vehicle.State.ARRIVED, "and it gets there")


func test_the_ride_is_smooth() -> void:
	var s := _stop()
	var w: World = s[0]
	var bus: Vehicle = s[1]
	w.transit.board(bus, Vector2(50, 50))
	var worst_turn := 0.0
	var worst_accel := 0.0
	var last_speed := 0.0
	var last_heading := bus.heading
	var jump := 0.0
	var steps := 0
	while bus.state == Vehicle.State.DRIVING and steps < 1000:
		w.tick(0.1)
		steps += 1
		worst_turn = maxf(worst_turn, absf(angle_difference(last_heading, bus.heading)))
		if bus.state == Vehicle.State.DRIVING:  # (stopping at the end is not a jolt: it is already crawling)
			worst_accel = maxf(worst_accel, absf(bus.speed - last_speed) / 0.1)
		jump = maxf(jump, bus.pos.distance_to(bus.prev_pos))
		last_heading = bus.heading
		last_speed = bus.speed
	check(worst_turn < 0.25, "its heading never changes by more than a few degrees a tick (%.3f rad)" % worst_turn)
	check(worst_accel < DrivePath.BRAKE + 1.0, "it never speeds up or slows down harder than a bus would (%.2f m/s2)" % worst_accel)
	check(jump <= DrivePath.MAX_SPEED * 0.1 + 0.01, "and never moves more than its top speed allows in a tick (%.2f m)" % jump)


func test_the_path_rounds_the_corners_and_has_a_speed_for_every_point() -> void:
	var route := PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(100, 100)])
	var path := DrivePath.build(route)
	var sharpest := 0.0
	for i in range(1, path.pts.size() - 1):
		var a := (path.pts[i] - path.pts[i - 1]).normalized()
		var b := (path.pts[i + 1] - path.pts[i]).normalized()
		sharpest = maxf(sharpest, acos(clampf(a.dot(b), -1.0, 1.0)))
	check(sharpest < 0.4, "a right angle in the street becomes a curve with no sharp point (%.2f rad)" % sharpest)
	check(path.pos_at(0.0).is_equal_approx(Vector2(0, 0)) and path.pos_at(path.length).is_equal_approx(Vector2(100, 100)), "it still begins and ends where the streets do")
	check(path.speed_at(0.0) < 1.0 and path.speed_at(path.length) < 1.0, "it sets off from rest and comes to rest")
	var corner := path.pos_at(0.0)
	var slowest := INF
	var fastest := 0.0
	for k in 100:
		var v := path.speed_at(path.length * k / 100.0)
		slowest = minf(slowest, v)
		fastest = maxf(fastest, v)
	check(fastest > 8.0 and fastest <= DrivePath.MAX_SPEED + 0.01, "it gets up to a good speed on the straight (%.1f m/s)" % fastest)
	var around := path.speed_at(path.cum[path.cum.size() / 2])
	check(around < fastest and around >= DrivePath.MIN_SPEED - 0.01, "and slows through the bend (%.1f m/s)" % around)
	check(corner == Vector2.ZERO, "(the first point is the bus)")


# ---------------------------------------------------------------- money on its floor


func _riding() -> World:
	var w := World.new()
	w.add_player(Vector2(0, 0), 0.0)
	w.transit.add("bus", "bus", Vector2(0, 0), 0.0)  # at the origin, pointing along +x
	return w


func test_the_bus_has_its_own_coordinates() -> void:
	var w := _riding()
	var bus := w.transit.vehicle("bus")
	check(bus.to_world(Vector2(0, 3)).is_equal_approx(Vector2(3, 0)), "along the bus is the way it points (y is the front)")
	check(bus.to_world(Vector2(1, 0)).is_equal_approx(Vector2(0, -1)), "x is across: positive is to the left of the way it is going, as the view has it")
	bus.pos = Vector2(40, 10)
	bus.heading = 0.7
	var spot := Vector2(0.6, -2.0)
	check(bus.to_local(bus.to_world(spot)).is_equal_approx(spot), "to the world and back gives the same spot, wherever the bus is and however it points")
	check(bus.on_the_floor(Vector2(50, -50)).x < float(bus.spec().width) * 0.5 and bus.on_the_floor(Vector2(50, -50)).y > -float(bus.spec().length) * 0.5, "a spot in a wall is brought in onto the floor")


## A bill fired onto the bus's floor at `local`.
func _drop(w: World, value: float, local: Vector2) -> Bill:
	return w.gun.land_aboard(w.gun.fire(value, "cash"), w.transit.vehicle("bus"), local)


func test_a_bill_on_the_floor_goes_where_the_bus_goes() -> void:
	var w := _riding()
	var b := _drop(w, 10.0, Vector2(0.4, -1.5))
	check(b.aboard and b.loose and b.pos.is_equal_approx(w.transit.vehicle("bus").to_world(Vector2(0.4, -1.5))), "it lies on the floor, where it fell")
	check(w.transit.board(w.transit.vehicle("bus"), Vector2(300, 0)), "the bus sets off")
	for i in 400:
		w.tick(0.1)
	check(w.transit.vehicle("bus").pos.x > 40.0, "and drives a good way (%.0f m)" % w.transit.vehicle("bus").pos.x)
	check(b.local.is_equal_approx(Vector2(0.4, -1.5)) and b.pos.is_equal_approx(w.transit.vehicle("bus").to_world(b.local)), "the bill is still on the same spot of the floor, so it has gone with the bus")
	check(w.bills.has(b) and b.pos.distance_to(Vector2(0.4, -1.5)) > 40.0, "and not left in the street behind it")


func test_nobody_but_the_hero_takes_it() -> void:
	var w := _riding()
	w.add_vendor("bakery", Vector2(-20, 0), 10.0)  # (so there is a grid and a town)
	var d := w.add_person(Vector2(0.5, -1.0), 0.0)
	var b := _drop(w, 10.0, Vector2(0.4, -1.0))
	check(w.cash.nearest_loose(d.pos, 14.0, "district") == null, "someone right beside it does not see it as loose money in the street")
	var seat := w.player.pos
	w.player.pos = Vector2(500, 500)  # (the hero's own tick picks up what is by their feet: they are elsewhere while it waits)
	for i in 100:
		w.tick(0.1)
	check(w.bills.has(b) and d.wallet == 0.0, "and does not pick it up")
	var before := w.ledger.player_cash
	w.player.pos = w.transit.vehicle("bus").to_world(Vector2(0.4, -1.0))
	check(seat.is_finite() and w.commerce.pick_up_cash() == 10.0 and not w.bills.has(b) and w.ledger.player_cash == before + 10.0, "but the hero, standing by it, does")


func test_getting_off_gathers_what_is_on_the_floor() -> void:
	var w := _riding()
	var printed := w.ledger.printed
	_drop(w, 5.0, Vector2(0.3, 3.0))
	_drop(w, 7.0, Vector2(-0.4, -4.0))
	var street := w.gun.land(w.gun.fire(3.0, "cash"), Vector2(50, 50))
	var before := w.ledger.player_cash
	check(w.commerce.scoop_aboard(w.transit.vehicle("bus")) == 12.0 and w.ledger.player_cash == before + 12.0, "the bills on the bus's floor all go to the hero ($12)")
	check(w.bills.has(street) and w.bills.size() == 1, "and the one in the street is left")
	check(w.ledger.printed - printed == 15.0, "the money still adds up: $15 was printed, $12 in the hero's pocket, $3 in the street")


func test_bills_that_land_together_make_a_pile() -> void:
	var w := _riding()
	var a := _drop(w, 5.0, Vector2(0.2, 1.0))
	var b := _drop(w, 5.0, Vector2(0.3, 1.2))
	check(a == b and a.value == 10.0 and w.bills.size() == 1, "two that fall together are one pile of $10")
