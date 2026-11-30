## Sim tests: the story's taxi (Scenario, Taxis), on the real map: it opens when the letter is delivered, and drives between the
## bank's gate and the farm town on the streets, over the bridge.
extends TestCase


func test_delivering_the_letter_opens_the_taxi() -> void:
	var sc := Fixtures.scenario()
	var w := sc.build()
	w.add_player(sc.start, 25.0)
	check(not w.taxis.open and w.taxis.stands.map(func(s): return s.name) == [Scenario.TAXI_BANK.name, Scenario.TAXI_FARM.name, Scenario.TAXI_HARBOUR.name], "three stands, and no taxi running yet")
	check(w.taxis.here(w.taxis.stands[0].at) and sc.ecb_region.has_point(w.taxis.cab().pos), "it waits at the bank's gate")
	w.quests.state[QuestBook.LETTER] = "active"
	for flag in ["rode_tram", "repaired", "rode_on", "cleared_gate", "rode_shuttle"]:
		w.quests.set_flag(flag)
	w.player.carry.add("letter", 1)
	w.quests.hear("receptionist")
	check(w.quests.state[QuestBook.LETTER] == "done" and w.taxis.open, "the letter delivered, the service opens")
	check(w.events.any(func(e): return "taxi" in e.to_lower()), "and the feed says so")


func test_the_taxi_drives_the_streets_to_the_farms_and_back() -> void:
	var sc := Fixtures.scenario()
	var w := sc.build()
	w.taxis.open = true
	var cars: Array = sc.district.roads.filter(func(r): return str(r.get("class", "")) != "pedestrian")
	for to in [1, 2, 0]:
		var stand: Dictionary = w.taxis.stands[to]
		check(w.taxis.call_to(stand.at) == "", "called to %s, it sets off" % stand.name)
		var path := w.taxis.cab().path
		var wet := 0
		var off := 0
		for i in range(0, int(path.length), 4):
			var p := path.pos_at(i)
			wet += 1 if OsmWater.wet(sc.district.water, p) else 0
			var on := false
			for r in cars:
				var pts := MapSites.pts(r.pts)
				for k in pts.size() - 1:
					if p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1])) < float(r.w) * 0.5 + 2.0:
						on = true
						break
				if on:
					break
			off += 0 if on else 1
			if not on:
				note("    off the streets at %s, %d m along of %.0f, going to %s" % [p, i, path.length, stand.name])
		check(path.length > 600.0 and path.length < 2800.0 and wet == 0 and off == 0, "%.0f m on the streets, dry (%d places off them, %d wet)" % [path.length, off, wet])
		var t := Fixtures.until(w, func(): return w.taxis.cab().state != Vehicle.State.DRIVING, 600)
		check(t >= 0 and w.taxis.here(stand.at), "and is there in %d s" % t)


func test_the_stands_are_by_the_towns() -> void:
	var sc := Fixtures.scenario()
	var w := sc.build()
	var bank: Vector2 = w.taxis.stands[0].sign
	var farm: Vector2 = w.taxis.stands[1].sign
	check(bank.distance_to(sc.ecb_gate.guard) < 60.0 and bank.distance_to(sc.ecb_market.pos) < 60.0, "by the gate (%.0f m) and the bank town (%.0f m)" % [bank.distance_to(sc.ecb_gate.guard), bank.distance_to(sc.ecb_market.pos)])
	check(farm.distance_to(sc.farm_market.pos) < 80.0 and sc.farm_region.has_point(farm), "and by the farm town (%.0f m)" % farm.distance_to(sc.farm_market.pos))
	var clear: Array = w.machines + w.bins + w.fires
	check(clear.all(func(o): return o.pos.distance_to(bank) > 1.5 and o.pos.distance_to(farm) > 1.5), "with nothing standing on them")
