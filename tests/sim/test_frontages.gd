## Sim tests: shopfronts, cafés and crates (MapFrontages): where they go, that their heights can be climbed, and that a café's
## rail is ground like any other.
extends TestCase


# Twenty long buildings along a pedestrian street (whose walls are 6 m off its middle).
func _district(kind := "pedestrian") -> Dictionary:
	var buildings: Array = []
	for i in 20:
		var x := i * 40.0
		buildings.append({"id": 100 + i, "h": 12.0, "levels": 4, "kind": "yes", "poly": [x, 6, x + 30, 6, x + 30, 20, x, 20]})
	return {"roads": [{"pts": [-10, 0, 810, 0], "w": 6, "class": kind}], "buildings": buildings}


func test_shops_face_busy_streets_and_only_those() -> void:
	var fronts := MapFrontages.of(_district())
	check(fronts.size() >= 10 and fronts.all(func(f): return f.out == Vector2.UP and is_equal_approx(f.a.y, 6.0)), "most walls on the street are shops, none of the others (%d)" % fronts.size())
	check(MapFrontages.of(_district("residential")).size() < fronts.size() and MapFrontages.of(_district("service")).is_empty(), "fewer on a quiet street, none on a service lane")
	check(MapFrontages.of(_district()) == fronts, "the same every time")
	var first: int = fronts[0].id
	check(not MapFrontages.of(_district(), {first: {}}).any(func(f): return f.id == first), "a building with its own door keeps its own front")
	check(fronts.any(func(f): return f.cafe) and fronts.any(func(f): return f.crates), "some have a café, some crates")


func test_the_way_up_can_be_jumped() -> void:
	var jump := 4.6 * 4.6 / (2.0 * 9.8)  # (PlayerController.jump_velocity)
	check(MapFrontages.CRATE < jump and MapFrontages.AWNING_HIGH - 2.0 * MapFrontages.CRATE < jump, "ground to crate, crate to crate, crate to awning: each within a jump")
	check(MapFrontages.RAIL_GAP < Skating.GRIND_LINK, "a grind carries over the way into a café")
	for f in MapFrontages.of(_district()):
		if f.crates and MapFrontages.bays(f)[0].x < MapFrontages.crates(f)[1].at.x - f.a.x - MapFrontages.CRATE:
			check(false, "an awning over its crates")
			return
	check(true, "the awnings start where the crates end")


func test_a_cafe_rail_is_ground_to_its_end_and_let_go_once() -> void:
	var district := _district()
	var kerbs := Kerbs.of(district)
	var ledges := kerbs.grindable.filter(func(e): return e.kind == "ledge")
	check(not ledges.is_empty() and kerbs.cut(Rect2(-100, -100, 1000, 200)).grindable.size() == kerbs.grindable.size(), "the rails are with what a board grinds, in a world of tiles too (%d)" % ledges.size())
	var rail: Array = MapFrontages.rails(MapFrontages.of(district).filter(func(f): return f.cafe)[0])
	var a: Vector2 = rail[0][0]
	var along: Vector2 = (rail[0][1] - a).normalized()
	var end: Vector2 = rail[rail.size() - 1][1]
	var w := Fixtures.skater(kerbs, a + along * 0.5)
	var out := w.skating.step(0.016, Fixtures.coming_down(0.7, along), false, a + along * 0.5)
	check(out.grind and w.skating.last_trick == "Ledge grind" and is_equal_approx(out.grind_top, MapFrontages.RAIL_TOP), "it catches")
	w.skating.speed = Skating.TOP_SPEED
	for i in 400:
		out = w.skating.step(0.016, {}, false, a)
		if not out.grind:
			break
	var steel := 0.0
	for r in rail:
		steel += (r[0] as Vector2).distance_to(r[1])
	check(not out.grind and w.skating.grind_metres > steel - 1.0, "slides the whole café, over its gaps (%.1f of %.1f m of rail)" % [w.skating.grind_metres, steel])
	w.skating.step(0.016, Fixtures.coming_down(0.7, along), false, end)
	check(not w.skating.grinding and w.skating.grinds == 1, "and off the end it is not caught again")


func test_terraces_go_out_by_the_kerb_where_the_pavement_is_wide() -> void:
	var wide := _district("residential")
	wide.roads[0].pave = [12, 12]
	for b in wide.buildings:  # (12 m from the street's middle: 9 m of pavement)
		b.poly = [b.poly[0], 12, b.poly[2], 12, b.poly[4], 26, b.poly[6], 26]
	var fronts := MapFrontages.of(wide)
	var terraces := fronts.filter(func(f): return f.terrace)
	check(fronts.size() > MapFrontages.of(_district("residential")).size() and not terraces.is_empty(), "a quiet street with a boulevard's pavement has its shops, and terraces (%d of %d)" % [terraces.size(), fronts.size()])
	check(terraces.all(func(f): return f.table_out > 4.0 and f.rail_out <= 9.0 - MapFrontages.TREE_STRIP + 0.01), "out by the kerb, a way past by the wall, the trees' strip left")
	var trees := MapAvenues.of(wide)
	check(trees.size() > 60 and trees.all(func(t): return is_equal_approx(absf(t.at.y), 3.0 + MapAvenues.IN)), "a row of trees down each kerb (%d)" % trees.size())
	check(trees.all(func(t): return t.colour == trees[0].colour) and MapAvenues.of(wide) == trees, "all of a street's one colour, the same every time")
	check(MapAvenues.of(_district("service")).is_empty(), "none down a service lane")
	var bins := [{"at": trees[0].at}, {"at": MapFrontages.tables(terraces[0])[0]}, {"at": Vector2(5, 8)}]
	MapFrontages.shift_clear(bins, wide, Fixtures.tile_key())
	check(bins[1].at != MapFrontages.tables(terraces[0])[0] and not MapFrontages.occupied(bins[1].at, fronts, []) and bins[2].at == Vector2(5, 8), "a bin in a terrace moves clear of it; one that is clear stays")


func test_nothing_stands_across_a_lane_or_a_tram_track() -> void:
	var wide := _district("residential")
	wide.roads[0].pave = [12, 12]
	for b in wide.buildings:
		b.poly = [b.poly[0], 12, b.poly[2], 12, b.poly[4], 26, b.poly[6], 26]
	var lane := wide.duplicate(true)
	lane.roads.append({"pts": [-10, 11, 810, 11], "w": 3, "class": "tertiary"})  # (a lane right under the walls)
	check(MapFrontages.of(lane).all(func(f): return not f.cafe), "no tables the far side of a lane from their shop")
	var tram := wide.duplicate(true)
	tram.rail = {"tracks": [{"pts": PackedVector2Array([Vector2(-10, 7), Vector2(810, 7)])}]}
	var fronts := MapFrontages.of(tram)
	check(not fronts.is_empty() and fronts.all(func(f): return not f.terrace), "nor beyond a tram track (%d shops)" % fronts.size())
