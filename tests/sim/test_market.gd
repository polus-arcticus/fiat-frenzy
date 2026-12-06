## Sim tests: the two-sided market (Atom.MARKET, SiteFinder's `far`, Atom.market): which streets take one, where its stalls
## stand and face, where latecomers go, and that a town in one still keeps itself going.
extends TestCase


# A level street east through the middle of nowhere, with room both sides: a pedestrian street 12 m wall to wall.
func _site() -> Dictionary:
	return {"point": Vector2.ZERO, "along": Vector2(1, 0), "out": Vector2(0, 1), "width": SiteFinder.AISLE, "line": 6.0, "far": 6.0}


func _town(w: World) -> Machine:
	var city := Atom.seed(w, "atom", Vector2.ZERO, _site())
	Atom.grow(w, city)
	return city


func test_a_street_with_room_across_takes_a_market() -> void:
	var road := {"class": "pedestrian", "w": 6.0, "pts": [], "pave": [6.0, 7.0], "name": "Both"}
	var a := Vector2.ZERO
	var b := Vector2(60, 0)
	var both := SiteFinder._site(road, a, b, true)
	check(both.get("far") == 6.0 and both.line == 7.0 and both.width == SiteFinder.AISLE, "a pedestrian street 13 m across: both sides, over a narrow aisle")
	check(not SiteFinder._site(road, a, b).has("far"), "(asked for one side, one side)")
	road.pave = [4.0, 9.0]
	check(SiteFinder._site(road, a, b, true).is_empty() and not SiteFinder._site(road, a, b).is_empty(), "no room across: one side only")
	check(Atom.layout_for(both) == Atom.MARKET and Atom.layout_for(StreetFrame.open_site(a)) == Atom.LAYOUT, "each its layout")


func test_the_stalls_face_each_other_over_the_aisle() -> void:
	var w := World.new(false)
	var city := _town(w)
	var slots: Dictionary = city.residence.slots
	var near := Vector2(0, -1)  # (toward the street from the tent city's side, which is south)
	check(city.front == near and slots.water_stand.front == near and slots.bakery.front == -near, "drink faces food")
	check(slots.water_stand.at.y > 0.0 and slots.bakery.at.y < 0.0 and is_equal_approx(slots.water_stand.at.x, slots.bakery.at.x), "straight across")
	var across := slots.values().filter(func(s): return s.at.y < -0.1).size()
	check(across == 5, "food and the four trades over the way: %d" % across)
	var market := Atom.market(city)
	check(not market.is_empty() and is_equal_approx(market.half, SiteFinder.AISLE * 0.5 + 0.6) and absf(market.from.y) < 0.01, "an aisle down the middle")
	var one := World.new(false)
	check(Atom.market(Atom.seed(one, "atom", Vector2.ZERO)).is_empty(), "a town along one side has none")


func test_latecomers_set_up_on_either_side_facing_in() -> void:
	var w := World.new(false)
	var city := _town(w)
	city.residence.tents_cap = Atom.size() + 4
	var came: Array = []
	for role in ["book_stall", "compost_toilet", "water_stand", "bakery"]:
		check(w.lodging.add_tent(city, role), "a tent for a %s" % role)
		var d := w.lodging.arrive(city)
		check(d != null, "and they come")
		came.append(w.machine_of(d))
	check(came.all(func(m): return m.front == (city.front if m.pos.y > 0.0 else -city.front)), "each facing the aisle: %s" % [came.map(func(m): return m.pos)])
	check(came.any(func(m): return m.pos.y > 0.0) and came.any(func(m): return m.pos.y < 0.0), "on both sides")


func test_a_market_town_keeps_itself_going() -> void:
	var w := World.new(false)
	_town(w)
	w.begin_play()
	Fixtures.fund(w, "atom")
	Fixtures.run(w, int(Clock.DAY_SECONDS) * 20)
	var down := w.events.filter(func(e): return "collapsed" in e).size()
	check(down == 0 and Fixtures.accounted(w), "twenty days and nobody went down: %d collapses" % down)


func _ring(w: World) -> Machine:
	var city := Atom.seed(w, "atom", Vector2.ZERO, StreetFrame.ring_site(Vector2.ZERO, Vector2(0, 1)))
	Atom.grow(w, city)
	return city


func test_a_plaza_town_is_a_ring_with_each_tent_beside_its_stall() -> void:
	var w := World.new(false)
	var city := _ring(w)
	check(city.residence.ringed() and Atom.market(city).is_empty() and Atom.ring_middle(city).length() < 0.01, "a ring round the middle")
	check(w.fires[0].pos.length() < 0.01, "the fire in it")
	var stalls := w.machines.filter(func(m): return m.residence == null and m.def().sorts.is_empty())
	check(stalls.size() >= 5 and stalls.all(func(m): return absf(m.pos.length() - Atom.RING) < 0.01 and m.front.dot(-m.pos.normalized()) > 0.99), "%d stalls facing in" % stalls.size())
	var others := w.lodging.housed(city).filter(func(d): return d.uid != city.owner)
	check(city.residence.pitches.size() == others.size() and others.size() == Workers.default_roles().size(), "a tent each: %d" % city.residence.pitches.size())
	check(stalls.all(func(m): var bed := w.lodging.bed_of(city, w.drone(m.owner)); return bed.distance_to(m.pos) < 4.0 and absf(bed.length() - Atom.RING) < 2.0), "beside their stall")
	var tents := city.residence.pitched()
	var waded: Array = w.machines.filter(func(m): return m.def().sorts.is_empty() and tents.any(func(f): return not f.clear(Vector2.ZERO, m.pos + m.front * 1.0)))
	check(waded.is_empty(), "and from the fire to any counter is over nobody's home: %s" % [waded.map(func(m): return m.kind)])
	check(w.zones.solids_in("atom").filter(func(s): return s.enclosure != null).size() >= others.size() + 1, "and every tent is solid, with a way in")
	var gap: Vector2 = Vector2(0, Atom.RING)
	check(w.machines.all(func(m): return m.pos.distance_to(gap) > 3.0), "the way in is left open")


func test_a_rings_people_get_to_their_own_beds() -> void:
	var w := World.new(false)
	var city := _ring(w)
	w.begin_play()
	Fixtures.fund(w, "atom")
	var lost: Array = []
	for d in w.lodging.housed(city):
		if d.aloof:
			continue
		var bed := w.lodging.bed_of(city, d)
		d.pos = Vector2.ZERO + Vector2(1.5, 0)
		d.route = PackedVector2Array()
		var steps := 0
		while d.pos.distance_to(bed) > 0.3 and steps < 600:
			w.walking.step(d, bed, 0.1)
			steps += 1
		if d.pos.distance_to(bed) > 0.3:
			lost.append("%s %.1f m short" % [w.lodging.role_of(d), d.pos.distance_to(bed)])
	check(lost.is_empty(), "from the fire to bed: %s" % [lost])


func test_everything_in_a_ring_can_be_walked_up_to() -> void:
	var w := World.new(false)
	var city := _ring(w)
	w.begin_play()
	var d: Drone = w.lodging.housed(city).filter(func(o): return o.kind == "runner")[0]
	var lost: Array = []
	for o in w.bins + w.machines.filter(func(m): return m.def().sorts.is_empty()):
		var spot: Vector2 = o.pos + o.front * (Logistics.SLOT_RADIUS if o is WasteBin else 1.2)
		d.pos = Vector2(1.5, 0)
		d.route = PackedVector2Array()
		var steps := 0
		while d.pos.distance_to(spot) > 0.3 and steps < 900:
			w.walking.step(d, spot, 0.1)
			steps += 1
		if d.pos.distance_to(spot) > 0.3:
			lost.append("%s %.1f m short" % [o.kind, d.pos.distance_to(spot)])
	check(lost.is_empty(), "every counter and every pile: %s" % [lost])


func test_the_storys_first_market_is_a_ring_on_the_forecourt() -> void:
	var sc := Fixtures.scenario()
	var w := sc.build()
	var city := sc.market_city
	var middle := Atom.ring_middle(city)
	check(middle.is_finite(), "a ring")
	var entrance: Vector2 = sc.market_site().out
	check((sc.start - middle).dot(entrance) > Atom.RING + 5.0 and (sc.start - middle).normalized().dot(entrance) > 0.99, "the hero begins outside its way in")
	check(sc.hospital.pos.distance_to(middle) > Atom.RING + 8.0 and sc.wreck_pos.distance_to(middle) > Atom.RING + 20.0, "the medical tent and the wreck stand clear of it")
	w.begin_play()
	Atom.grow(w, city)
	var d: Drone = w.lodging.housed(city).filter(func(o): return o.kind == "runner")[0]
	var lost: Array = []
	for o in w.zones.bins_in(city.zone).filter(func(b): return b.source != "litter") + w.zones.machines_in(city.zone).filter(func(m): return m.residence == null and m.def().sorts.is_empty() and m.pos.distance_to(middle) < Atom.RING + 1.0):
		var spot: Vector2 = o.pos + o.front * (Logistics.SLOT_RADIUS if o is WasteBin else 1.2)
		d.pos = middle + Vector2(1.5, 0)
		d.route = PackedVector2Array()
		var steps := 0
		while d.pos.distance_to(spot) > 0.3 and steps < 900:
			w.walking.step(d, spot, 0.1)
			steps += 1
		if d.pos.distance_to(spot) > 0.3:
			lost.append("%s %.1f m short" % [o.kind, d.pos.distance_to(spot)])
	check(lost.is_empty(), "every counter and pile walked up to from the fire: %s" % [lost])
	var before := city.residence.tents
	city.residence.tents_cap = 18  # (as a levelled-up tent city, twice over)
	for i in 9:
		w.lodging.add_tent(city, ["water_stand", "bakery", "thrift_stall", "runner"][i % 4])
		Fixtures.run(w, ceili(Lodging.ARRIVE_EVERY) + 1)
	var near: Array = []
	for spot in city.residence.pitches.values().map(func(p): return p.at) + w.zones.machines_in(city.zone).map(func(m): return m.pos) + w.zones.bins_in(city.zone).filter(func(b): return b.source != "litter").map(func(b): return b.pos):
		if (spot as Vector2).distance_to(sc.hospital.pos) < 5.0:
			near.append(spot)
	check(city.residence.tents > before and near.is_empty(), "grown to %d tents, nothing is set up on the medical tent: %s" % [city.residence.tents, near])


func test_a_ring_grows_outward() -> void:
	var w := World.new(false)
	var city := _ring(w)
	city.residence.tents_cap = Atom.size() + 3
	for role in ["book_stall", "compost_toilet", "water_stand"]:
		w.lodging.add_tent(city, role)
		var d := w.lodging.arrive(city)
		check(d != null and city.residence.pitches.has(d.uid), "a %s comes and pitches a tent" % role)
		var m := w.machine_of(d)
		check(m.pos.length() >= Atom.RING and m.front.dot(-m.pos.normalized()) > 0.99, "round the middle again, facing it: %.1f m out" % m.pos.length())


func test_a_ring_with_a_couple_more_keeps_itself_going() -> void:
	var w := World.new(false)
	var city := _ring(w)
	city.residence.tents_cap = Atom.size() + 2
	for role in ["compost_toilet", "water_stand"]:  # (more than a couple, with no more hauling, is past what one atom carries)
		w.lodging.add_tent(city, role)
		w.lodging.arrive(city)
	w.begin_play()
	Fixtures.fund(w, "atom")
	Fixtures.run(w, int(Clock.DAY_SECONDS) * 20)
	var down := w.events.filter(func(e): return "collapsed" in e).size()
	check(down == 0 and Fixtures.accounted(w), "twenty days and nobody went down: %d collapses" % down)


func test_a_ring_is_saved_with_its_tents() -> void:
	var w := World.new(false)
	var city := _ring(w)
	w.begin_play()
	var data = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var w2 := World.new(false)
	_ring(w2)
	Snapshot.new(w2).apply(data)
	var back := w2.thing(city.uid) as Machine
	check(back.residence.ringed() and back.residence.pitches == city.residence.pitches, "every tent where it was pitched")


func test_a_square_with_room_takes_a_ring() -> void:
	var key := Fixtures.tile_key()
	var c := TileKey.rect(key).get_center()
	var square := {"poly": [c.x - 16, c.y - 16, c.x + 16, c.y - 16, c.x + 16, c.y + 16, c.x - 16, c.y + 16], "surface": ""}
	var road := {"class": "residential", "pts": [c.x - 60, c.y + 30, c.x + 60, c.y + 30]}
	var district := {"buildings": [], "roads": [road], "squares": [square]}
	var site := SiteFinder.plaza(district, key, Atom.RING)
	check(site.get("plaza", false) and (site.point as Vector2).distance_to(c) < 6.0 and site.out.y > 0.9, "in the middle, its way in toward the street: %s" % [site])
	check(SiteFinder.plaza(district, key, Atom.RING, null, c + Vector2(300, 0)).is_empty(), "not for someone who chose a spot far off")
	road.pts = [c.x - 60, c.y, c.x + 60, c.y]
	check(SiteFinder.plaza(district, key, Atom.RING).is_empty(), "nor with a road through it")
	district.roads = []
	district.buildings = [{"poly": [c.x - 1, c.y - 1, c.x + 1, c.y - 1, c.x + 1, c.y + 1, c.x - 1, c.y + 1]}]
	check(SiteFinder.plaza(district, key, Atom.RING).is_empty(), "or a building on it")


func test_a_park_with_room_takes_a_ring_but_a_cemetery_does_not() -> void:
	check(OsmDressing.is_park({"leisure": "park"}) and OsmDressing.is_park({"landuse": "village_green"}), "parks and village greens")
	check(not OsmDressing.is_park({"landuse": "cemetery"}) and not OsmDressing.is_park({"landuse": "grass"}) \
		and not OsmDressing.is_park({"leisure": "park", "amenity": "grave_yard"}), "not graves or verges")
	var key := Fixtures.tile_key()
	var c := TileKey.rect(key).get_center()
	var square := PackedVector2Array([c + Vector2(-25, -25), c + Vector2(25, -25), c + Vector2(25, 25), c + Vector2(-25, 25)])
	var green := {"kind": "green", "poly": square}
	var district := {"buildings": [], "roads": [], "squares": [], "green": {"areas": [green], "trees": PackedVector2Array()}}
	check(SiteFinder.plaza(district, key, Atom.RING).is_empty(), "plain green is not enough")
	green["park"] = true
	check(not SiteFinder.plaza(district, key, Atom.RING).is_empty(), "a park takes the ring")
	district["street"] = {"points": [], "lines": [{"kind": "fence", "pts": PackedVector2Array([c + Vector2(-30, 0), c + Vector2(30, 0)])}]}
	check(SiteFinder.plaza(district, key, Atom.RING).is_empty(), "not across a fence")
	district.erase("street")
	district.green.areas.append({"kind": "pitch", "poly": square})
	check(SiteFinder.plaza(district, key, Atom.RING).is_empty(), "but not on its pitch")


func test_a_ring_in_a_park_clears_its_trees_and_keeps_gardens_out() -> void:
	var key := Fixtures.tile_key()
	var c := TileKey.rect(key).get_center()
	var park := PackedVector2Array([c + Vector2(-60, -60), c + Vector2(60, -60), c + Vector2(60, 60), c + Vector2(-60, 60)])
	var trees := PackedVector2Array()
	for x in range(-55, 60, 5):
		for y in range(-55, 60, 5):
			trees.append(c + Vector2(x, y))
	var planted := trees.size()
	var district := {"buildings": [], "roads": [], "squares": [], "green": {"areas": [{"kind": "green", "poly": park, "park": true}], "trees": trees}}
	var spot: Array = TileKey.middle(key)
	var landing := TileLanding.new(key, district, spot[0], spot[1])
	check(landing.site.get("plaza", false), "the town goes in the park")
	var middle: Vector2 = landing.site.point
	var left: PackedVector2Array = district.green.trees
	check(left.size() < planted and left.size() > 0 and Array(left).all(func(t): return t.distance_to(middle) > SiteFinder.PLAZA_CLEAR), "%d of %d trees stand, none in the ring" % [left.size(), planted])
	var w := landing.build()
	var city: Machine = w.machines[0]
	var gardens: Array = w.lodging._garden_sites(city, 3)
	check(gardens.size() == 3 and gardens.all(func(g): return (g.at as Vector2).distance_to(middle) >= Atom.RING + Lodging.GARDEN_OFF_RING), "room for gardens, outside the ring: %s" % [gardens.map(func(g): return snappedf(g.at.distance_to(middle), 0.1))])


func test_a_save_from_a_one_sided_town_stays_one_sided() -> void:
	var landing := Fixtures.tile_landing()
	var w := Fixtures.grown_tile(landing)
	w.begin_play()
	var old := World.new(false)
	var city := Atom.seed(old, "atom", Vector2.ZERO)
	var data = JSON.parse_string(JSON.stringify(Snapshot.new(old).capture()))
	var fresh := World.new(false)
	var rebuilt := Atom.seed(fresh, "atom", Vector2.ZERO, _site())
	check(not Atom.market(rebuilt).is_empty(), "built again, the street would take a market")
	Snapshot.new(fresh).apply(data)
	var back := fresh.thing(city.uid) as Machine
	check(back.pos == city.pos and Atom.market(back).is_empty(), "but the saved town stands where it did, along one side")
