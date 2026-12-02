## Windowed screenshots of victory gardens (Lodging): the bank's tent city stands in a park, so a grain gardener and a fruit gardener
## can be chosen for it; each sets up a small garden in the park, facing the tents. The gardens from across the park, close up,
## and a garden's own screen.
##   godot --path . --script tools/capture_gardens.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(30)
	var w: World = game.world
	var sc: Scenario = game.scenario
	w.player.make_needless()
	w.clock.time = 0.3 * Clock.DAY_SECONDS  # (by day)
	await _wait_for_dressing()
	var city: Machine = sc.ecb_market
	_stand(city.pos + city.front * 10.0, city.pos, 1.6)  # (the hero's coming wakes the zone)
	game.advance(1.0)
	print("in a park: %s; may choose: %s / %s" % [w.in_park(city.pos), w.lodging.why_not(city, "grain_gardener") == "", w.lodging.why_not(city, "fruit_gardener") == ""])
	var gardens: Array[Machine] = []
	for role in ["grain_gardener", "fruit_gardener"]:
		w.lodging.add_tent(city, role)
		var d := w.lodging.arrive(city)
		if d == null:
			print("nobody came for %s: %s" % [role, w.lodging.why_not(city, role)])
			continue
		var g := w.machine_of(d)
		g.working = true
		d.needless = true
		gardens.append(g)
		print("%s: %s at %s, %.0f m from the tents, facing them %.2f" % [role, g.display_name(), g.pos, g.pos.distance_to(city.pos), g.front.dot((city.pos - g.pos).normalized())])
	game.advance(2.0)
	game.hud.visible = false
	if gardens.is_empty():
		quit()
		return
	var mid := (city.pos + gardens[0].pos) * 0.5
	_stand(city.pos + city.front * 18.0 + city.front.orthogonal() * 8.0, mid, 2.2)
	await _shot("1_the_park_gardens", 60)
	for g in gardens:
		var front: Vector2 = g.front
		g.crop.stage = 2
		g.crop.work = g.crop.work_needed(g) * 0.5
		_stand(g.pos + front * 3.5 + front.orthogonal() * 4.0, g.pos - front * 4.0, 1.0)
		await _shot("2_%s" % g.kind, 60)
	game.hud.visible = true
	var first := gardens[0]
	_stand(first.pos + first.front * 3.0, first.pos, 1.2)
	await _frames(10)
	game.inventory.open(w, first)
	await _shot("3_the_garden_screen", 20)
	quit()
