## Sim tests: the estimate of a tile's density and foot traffic (MapTraffic), and passersby walking it (Passersby.walks). A made-up
## tile: a main street running east to west off both edges, a block of flats at its east end, a tram stop at its west end, and a
## dead-end alley off its middle with nothing on it.
extends TestCase


func _at(x: float, y: float) -> Vector2:
	return Fixtures.tile_point(x, y)


func _house(id: int, kind: String, x: float, y: float, side := 20.0, levels := 5) -> Dictionary:
	var c := _at(x, y)
	var half := side * 0.5
	return {"id": id, "kind": kind, "levels": levels, "poly": [c.x - half, c.y - half, c.x + half, c.y - half, c.x + half, c.y + half, c.x - half, c.y + half]}


func _district() -> Dictionary:
	var w := _at(-0.05, 0.5)
	var e := _at(1.05, 0.5)
	var mid := _at(0.5, 0.5)
	var end := _at(0.5, 0.85)
	return {"buildings": [_house(1, "apartments", 0.85, 0.45), _house(2, "apartments", 0.9, 0.55), _house(3, "office", 0.7, 0.45, 20.0, 4)],
		"roads": [{"w": 8.0, "class": "residential", "pts": [w.x, w.y, mid.x, mid.y, e.x, e.y]}, {"w": 3.0, "class": "service", "pts": [mid.x, mid.y, end.x, end.y]}],
		"street": {"points": [{"kind": "tram_stop", "at": _at(0.15, 0.5)}]}}


func test_the_map_says_where_people_are_and_which_streets_they_walk() -> void:
	var t := MapTraffic.of(_district(), Fixtures.tile_key())
	check(is_equal_approx(t.people.residents, 2.0 * 400.0 * 5.0 / MapTraffic.RESIDENT_M2) and is_equal_approx(t.people.workers, 400.0 * 4.0 / MapTraffic.WORKER_M2), "the flats house, the office employs (%s)" % [t.people])
	check(t.density.size() >= 2 and t.density.all(func(d): return d.people > 0.0), "with a figure for each block of buildings")
	check(not t.walks.is_empty() and t.walks.all(func(k): return k.weight > 0.0 and k.path.size() >= 2), "and walks to take, each with its way")
	var main := MapTraffic.at(t.streets, _at(0.4, 0.5))
	var alley := MapTraffic.at(t.streets, _at(0.5, 0.75))
	check(main > 0.03 and alley < main * 0.1, "the main street between the flats and the tram is walked, the dead-end alley not (%.3f, %.3f)" % [main, alley])
	var towers := _district()
	for b in towers.buildings:
		b.levels *= 10
	var tall := MapTraffic.of(towers, Fixtures.tile_key())
	check(MapTraffic.at(tall.streets, _at(0.4, 0.5)) > main * 4.0 and tall.factor > t.factor, "one scale: ten times the storeys, a hotter street and a bigger crowd (%.2f, %.2f)" % [MapTraffic.at(tall.streets, _at(0.4, 0.5)), tall.factor])
	check(MapTraffic.of(_district(), Fixtures.tile_key()).walks.size() == t.walks.size(), "the same map, the same estimate")
	var empty := MapTraffic.of({"buildings": [], "roads": []}, Fixtures.tile_key())
	check(empty.walks.is_empty() and empty.streets.is_empty(), "an empty tile has no traffic")


## A world on the made-up tile, its streets and walks in, one open water stand at `at`. Returns [world, the stand's machine].
func _stand_at(at: Vector2) -> Array:
	var w := World.new()
	var key := Fixtures.tile_key()
	w.roads = RoadGraph.new()
	var district := _district()
	for r in district.roads:
		w.roads.add_polyline(MapSites.pts(r.pts), 8.0)
	var t := MapTraffic.of(district, key)
	w.build_zone = key
	w.passersby.gates.append({"zone": key, "at": _at(0.15, 0.5), "kind": "stop"})
	w.passersby.walks[key] = t.walks
	var owner := w.add_vendor("water_stand", at, 20.0)
	return [w, w.machine_of(owner)]


func test_a_stand_on_a_heavy_street_sells_to_the_crowd_and_one_up_the_alley_does_not() -> void:
	var sold: Array = []
	for at in [_at(0.4, 0.515), _at(0.5, 0.85)]:
		var s := _stand_at(at)
		var w: World = s[0]
		var m: Machine = s[1]
		for i in 200:
			m.output.caps[m.item] = 99
			m.output.add(m.item, 99 - m.stock())
			w.clock.advance(10.0)
			w.passersby.step_summary(Fixtures.tile_key(), 10.0)
		sold.append(m.sold_total)
	check(sold[0] > 10 and sold[0] > 5 * maxi(1, sold[1]), "the stall on the main street sells (%d); the one at the alley's end hardly at all (%d)" % sold)
