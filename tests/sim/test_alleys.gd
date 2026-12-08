## Sim tests: the alleys read off a map (MapAlleys), and the skips in them: more than a bin holds, the hero's and the haulers'.
extends TestCase


# A tile's middle with one service lane along x, and houses along it on the sides given.
func _district(sides: Array, extra := {}) -> Dictionary:
	var c := TileKey.rect(Fixtures.tile_key()).get_center()
	var road := {"class": "service", "w": 4, "pts": [c.x - 40.0, c.y, c.x + 40.0, c.y]}
	road.merge(extra, true)
	var buildings: Array = []
	for s in sides:
		var y0: float = c.y + 4.0 * s
		var y1: float = c.y + 14.0 * s
		buildings.append({"id": int(s), "poly": [c.x - 40.0, y0, c.x + 40.0, y0, c.x + 40.0, y1, c.x - 40.0, y1]})
	return {"roads": [road], "buildings": buildings}


func test_a_lane_walled_on_both_sides_is_an_alley() -> void:
	var key := Fixtures.tile_key()
	check(not MapAlleys.of(_district([-1, 1]), key).is_empty(), "walls both sides: skips")
	check(MapAlleys.of(_district([1]), key).is_empty(), "a wall on one side only: none")
	check(not MapAlleys.of(_district([], {"alley": true}), key).is_empty(), "and what the map calls an alley is one")
	check(MapAlleys.of(_district([-1, 1], {"class": "residential"}), key).is_empty(), "a walled street is no alley")


func test_skips_stand_apart_off_the_lane_and_the_same_every_time() -> void:
	var d := _district([-1, 1])
	var found := MapAlleys.of(d, Fixtures.tile_key())
	var c := TileKey.rect(Fixtures.tile_key()).get_center()
	for i in found.size():
		check(absf(absf(found[i].at.y - c.y) - MapAlleys.ASIDE) < 0.05, "beside the lane, not in it")
		if i > 0:
			check(found[i].at.distance_to(found[i - 1].at) >= MapAlleys.APART, "and apart from the last")
	check(found == MapAlleys.of(d, Fixtures.tile_key()), "the same again")
	check(MapAlleys.of(d, Fixtures.tile_key(), found.map(func(f): return f.at)).all(func(f): return found.all(func(o): return o.at.distance_to(f.at) >= MapAlleys.CLEAR)),
		"clear of what already stands there")


func test_haulers_take_from_skips_and_nobody_else_of_the_town_does() -> void:
	var w := World.new()
	Fixtures.grown_atom(w)
	w.add_player(Vector2.ZERO, 0.0)
	w.begin_play()
	Fixtures.fund(w, "atom")
	w.build_zone = "atom"
	for b in w.bins:
		b.output.take(b.item, b.output.count(b.item))
		b.rate = 0.0
		b.refresh()
	var skips: Array = []
	for kind in ["skip_scrap", "skip_bottles", "skip_food"]:
		var b := w.add_skip(kind, Vector2(3.0 + skips.size() * 3.0, 12.0), "atom#skip%d" % skips.size())
		b.rate = 0.0
		b.source = "litter"
		check(b.is_skip() and b.output.count(b.item) > 0, "a %s, with something in it" % WasteBin.label_of(kind))
		skips.append(b)
	var others: Array = w.drones.filter(func(d): return d.runner == null and d != w.player)
	var pockets: Array = others.map(func(d): return d.wallet)
	for d in others:
		d.wallet = 0.0
	check(others.all(func(d): return not (w.logistics.collecting.job(d).get("target") in skips)), "a broke townsperson goes through no skip")
	for i in others.size():
		others[i].wallet = pockets[i]
	for m in w.machines:  # (their shelves bare, so there is something to haul to them)
		for item in m.recipe:
			m.input.take(item, m.input.count(item))
	var food: WasteBin = skips[2]
	var had := food.output.count(food.item)
	Fixtures.run(w, 600)
	check(food.output.count(food.item) < had, "the hauler has carried leftovers out of the skip to the stands")
	w.player.zone = "atom"
	w.player.pos = skips[0].pos + Vector2(1.0, 0.0)
	check(w.foraging.bin_near() == skips[0], "and the hero can search one")


func test_a_tiles_skips_have_names_of_their_own() -> void:
	var landing := Fixtures.tile_landing()
	var w := landing.build()
	var skips := w.bins.filter(func(b): return b.is_skip())
	check(skips.all(func(b): return "#skip" in b.uid), "%d skips in the test tile, none numbered with its other things" % skips.size())
	check(skips.size() <= MapAlleys.MOST, "no more than a tile may have")
