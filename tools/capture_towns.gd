## Windowed screenshots of the story's towns away from the station (Scenario): the bank's from the tram's stop, from the shuttle's
## pad (its camp beside it) and from above; the farm town from its road and from above, with a farmer; a fire on the way; and
## the harbour town from its road and above, its taxi stand, and the taxi's list of places; and the map.
##   godot --path . --script tools/capture_towns.gd -- <output dir>
extends CaptureTool

var cam: Camera3D


func _run() -> void:
	await _frames(30)
	var w: World = game.world
	var sc: Scenario = game.scenario
	w.player.make_needless()
	w.clock.time = 0.35 * Clock.DAY_SECONDS  # (by day)
	var waited := 0
	while (game.dressing == null or game.dressing.node == null) and waited < 600:
		await process_frame
		waited += 1
	_stand(sc.ecb_stop.at, sc.ecb_market.pos, 1.6)  # (the hero's coming wakes the zone)
	game.advance(1.0)
	for pair in [[sc.ecb_market, ["scrap_camp", "runner", "bakery"]], [sc.farm_market, ["farmer", "runner", "lemonade_stand"]], [sc.harbour_market, ["scrap_camp", "runner", "bakery"]]]:
		var city: Machine = pair[0]
		for role in pair[1]:
			w.lodging.add_tent(city, role)
			w.lodging.arrive(city)
	game.advance(1.0)
	await _shot("1_bank_from_the_tram_stop", 90)
	var camp: Machine = w.machine_of(sc.cast.ecb_camp)
	var from_pad: Vector2 = sc.ecb_gate.pad + (sc.ecb_gate.pad - camp.pos).normalized() * 6.0
	_stand(from_pad, camp.pos, 1.4)
	await _shot("2_camp_from_the_pad", 90)
	cam = Camera3D.new()
	cam.far = 4000.0
	game.add_child(cam)
	await _above(sc.ecb_gate.pad.lerp(sc.ecb_market.pos, 0.5), 80.0, "3_bank_from_above")
	var farm := sc.farm_market
	_stand(farm.pos + farm.front * 16.0 + Vector2(-farm.front.y, farm.front.x) * 10.0, farm.pos, 2.0)
	game.advance(1.0)
	await _shot("4_farm_town_from_the_road", 90)
	var stand: Machine = w.zones.machines_in(farm.zone).filter(func(x): return x.crop != null)[0]
	await _above(farm.pos.lerp(stand.pos, 0.5), 150.0, "5_farm_town_from_above")
	_stand(stand.pos + stand.front * 6.0, stand.pos, 1.4)
	await _shot("6_the_farmers_stand", 90)
	var fire: BarrelFire = w.fires.filter(func(f): return f.zone == Scenario.ROUTE_ZONE)[2]
	_stand(fire.pos + Vector2(9, 6), fire.pos, 1.4)
	await _shot("7_a_fire_on_the_way", 90)
	var way := sc.routes.farm_way()
	await _above((sc.ecb_gate.pad + farm.pos) * 0.5, 850.0, "8_the_way_from_above")
	print("the way: %.0f m, %d fires" % [range(way.size() - 1).reduce(func(t, k): return t + way[k].distance_to(way[k + 1]), 0.0), w.fires.filter(func(f): return f.zone == Scenario.ROUTE_ZONE).size()])
	var harbour := sc.harbour_market
	_stand(harbour.pos + harbour.front * 14.0 - Vector2(-harbour.front.y, harbour.front.x) * 14.0, harbour.pos, 2.0)
	game.advance(1.0)
	await _shot("10_harbour_town_from_the_road", 90)
	await _above(harbour.pos, 60.0, "11_harbour_town_from_above")
	await _above(harbour.pos, 420.0, "12_the_harbour_from_high_up")
	var stop: Dictionary = w.taxis.stands[2]
	_stand(stop.sign + (stop.sign - stop.at).normalized() * 7.0 + Vector2(5, 0), stop.at, 1.0)
	game.advance(1.0)
	await _shot("13_harbour_taxi_stand", 90)
	w.taxis.open = true
	var bank: Dictionary = w.taxis.stands[0]
	_stand(bank.sign + (bank.sign - bank.at).normalized() * 2.0, bank.at, 1.0)
	game.advance(1.0)
	await _shot("14_taxi_list", 60)
	_stand(sc.ecb_gate.pad, farm.pos, 1.6)
	game.map_screen.open()
	await _shot("9_map", 20)
	quit()


# A shot looking down on `at` from `height` metres, a little to the south.
func _above(at: Vector2, height: float, called: String) -> void:
	game.hud.visible = false
	cam.current = true
	cam.look_at_from_position(Ground.at(at + Vector2(0, height * 0.5), height), Ground.at(at))
	await _shot(called, 60)
	cam.current = false
	game.hud.visible = true
