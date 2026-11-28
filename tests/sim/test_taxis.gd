## Sim tests: the taxi (see Taxis). It has no line: it drives along the streets from wherever it is to a point, empty when called
## or with the hero aboard. A made-up town with two streets and two stands.
extends TestCase


## A long street east with a side street south, stands at its two ends, the taxi at the first, the hero beside it.
func _town() -> World:
	var w := World.new()
	w.roads = RoadGraph.new()
	w.roads.add_polyline(PackedVector2Array([Vector2(0, 0), Vector2(200, 0), Vector2(400, 0), Vector2(600, 0)]), 20.0)
	w.roads.add_polyline(PackedVector2Array([Vector2(400, 0), Vector2(400, 150), Vector2(400, 300)]), 20.0)
	w.transit.add(Taxis.CAB, "taxi", Vector2(0, 3), 0.0)
	w.taxis.add_stand("the gate", Vector2(0, 3), Vector2(0, 7))
	w.taxis.add_stand("the fields", Vector2(600, 3), Vector2(600, 7))
	w.add_player(Vector2(0, 6), 0.0)
	return w


## Ticks until the taxi stands somewhere; returns the seconds it took, or -1.
func _drive(w: World) -> int:
	for i in 600:
		w.tick(0.5)
		if w.taxis.cab().state != Vehicle.State.DRIVING:
			return i / 2
	return -1


func test_no_taxi_runs_until_the_service_opens() -> void:
	var w := _town()
	var far: Vector2 = w.taxis.stands[1].at
	check(w.taxis.why_not(far) == "No taxi runs yet." and not w.taxis.ride_to(far) and w.taxis.call_to(far) != "", "closed, it can't be called or ridden")
	w.taxis.open = true
	check(w.taxis.why_not(far) == "" and w.taxis.here(w.taxis.stands[0].at), "open, it waits at its stand and will go")
	check(w.taxis.destinations(w.taxis.cab().pos).map(func(s): return s.name) == ["the fields"], "from there it goes to the other stand")


func test_it_carries_the_hero_along_the_streets_warm() -> void:
	var w := _town()
	w.taxis.open = true
	var far: Vector2 = w.taxis.stands[1].at
	check(w.taxis.ride_to(far) and w.taxis.cab().aboard, "the hero gets in and it sets off")
	check(w.taxis.why_not(far) == "The taxi is on its way." and w.taxis.seconds_left() > 20, "busy while it drives (about %d s)" % w.taxis.seconds_left())
	w.player.bars.warmth = 0.3
	var stray := 0.0
	var t := -1
	for i in 600:
		w.tick(0.5)
		stray = maxf(stray, absf(w.taxis.cab().pos.y))
		if i == 20:
			check(w.player.pos == w.taxis.cab().pos and w.player.bars.warmth > 0.3 and w.heating.is_warm(w.player.pos), "they go where it goes, warm inside")
		if w.taxis.cab().state != Vehicle.State.DRIVING:
			t = i / 2
			break
	check(t > 0 and w.taxis.here(far) and w.player.pos.distance_to(far) < 1.0 and stray < 8.0, "along the street to the far stand in %d s" % t)


func test_called_it_drives_over_empty() -> void:
	var w := _town()
	w.taxis.open = true
	var far: Vector2 = w.taxis.stands[1].at
	check(w.taxis.call_to(far) == "" and not w.taxis.cab().aboard, "called from the far stand, it sets off with nobody in it")
	var hero := w.player.pos
	check(_drive(w) > 0 and w.taxis.here(far) and w.player.pos == hero, "and arrives, the hero left where they were")
	check(w.taxis.call_to(far) == "The taxi is here already.", "calling it where it stands does nothing")


## Calling one anywhere, later, is the same two calls: a stand is only a point.
func test_any_point_will_do() -> void:
	var w := _town()
	w.taxis.open = true
	var corner := Vector2(397, 280)  # (down the side street, no stand)
	check(w.taxis.call_to(corner) == "" and _drive(w) > 0 and w.taxis.here(corner), "it drives to a point with no stand at it")
	w.player.pos = corner + Vector2(3, 0)
	check(w.taxis.ride_to(Vector2(200, -3)) and _drive(w) > 0 and w.taxis.here(Vector2(200, -3)), "and takes the hero from there to another")
	w.taxis.add_stand("the corner", corner, corner + Vector2(4, 0))
	check(w.taxis.destinations(Vector2(0, 3)).size() == 2, "a third stand is one more place to be taken to, and no more code")


func test_a_save_keeps_the_drive() -> void:
	var w := _town()
	w.taxis.open = true
	w.taxis.ride_to(w.taxis.stands[1].at)
	for i in 40:
		w.tick(0.5)
	var data: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var fresh := _town()
	Snapshot.new(fresh).apply(data)
	check(fresh.taxis.open and fresh.taxis.stands.size() == 2 and fresh.taxis.cab().state == Vehicle.State.DRIVING and fresh.taxis.cab().pos.distance_to(w.taxis.cab().pos) < 0.1, "loaded: open, on the road, with the map's stands")
	check(_drive(fresh) > 0 and fresh.taxis.here(fresh.taxis.stands[1].at), "and it finishes the trip")
