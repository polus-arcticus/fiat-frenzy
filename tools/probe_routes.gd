## Headless probe: can people walk between the places they actually go (every stand of the grown first market, the bins, the
## medical tent's door, the tram stop, where the bankers land), in the real scenario with its street graph? Reports the trips
## that never arrive.
##   godot --headless --path . --script tools/probe_routes.gd
extends SceneTree


func _initialize() -> void:
	var sc := Scenario.new(StoryGround.load_tiles())
	var w := sc.build()
	Atom.grow(w, sc.market_city)
	var spots := {}
	for m in w.zones.machines_in(sc.market_city.zone):  # (the first market's: the other towns are kilometres off)
		spots[m.display_name()] = m.pos + m.front * 1.6
	for b in w.zones.bins_in(sc.market_city.zone).filter(func(x): return x.source != "litter"):
		spots["%s bin" % b.kind] = b.pos + b.front * 1.6
	spots["Medical tent door"] = w.hospitals[0].solid().door
	spots["Tram stop"] = w.transit.vehicle(Scenario.TRAM_QUEST).home
	for k in Crash.BANKER_SPOTS.size():  # where the helicopter's bankers land: east of the medical tent
		var spot: Vector2 = Crash.BANKER_SPOTS[k]
		spots["banker %d" % k] = sc.offset_on_street(sc.wreck_pos, spot.x, spot.y)
	spots["Start"] = sc.start
	spots.erase("Bike shop")  # the shops' counters are inside their buildings: not somewhere to walk to
	spots.erase("Skate shop")
	var names := spots.keys()
	var stuck := 0
	var trips := 0
	for a in names:
		for b in names:
			if a == b:
				continue
			var d := w.add_person(spots[a], 0.0)
			trips += 1
			var t := 0
			while t < 3000 and d.pos.distance_to(spots[b]) > 0.8:
				w.walking.step(d, spots[b], 0.1)
				t += 1
			if d.pos.distance_to(spots[b]) > 0.8:
				stuck += 1
				print("STUCK %s -> %s: %.1f m short, at %s" % [a, b, d.pos.distance_to(spots[b]), d.pos])
	print("trips %d, never arrived %d" % [trips, stuck])
	quit()
