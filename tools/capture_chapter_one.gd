## Windowed screenshots of chapter 1's start: where the hero wakes, the water stall and tap in the first block, the baker in the next the bottle depot after, the bed by the water, the tailor and the last three.
##   godot --path . --script tools/capture_chapter_one.gd -- <output dir> --chapter=1
extends CaptureTool


func _configure() -> void:
	grown = false  # (the chapter builds its own town)


func _run() -> void:
	await _frames(30)
	var w: World = game.world
	var stall: Machine = w.machines.filter(func(m): return m.kind == "water_stand")[0]
	print("CHAPTER ", game.scenario.chapter, " cash ", w.ledger.player_cash, " gun ", w.gun_owned, " stall ", snappedf(stall.pos.distance_to(w.player.pos), 0.1), " m")
	await _shot("1_wake", 10)
	_stand(stall.pos + stall.front * 3.0, stall.pos)
	await _shot("2_stall", 10)
	stall.input.add("water", 10)  # (as hauled in, to see it at work, from either end of the front)
	stall.output.add("cup_of_water", 7)
	var side := Vector2(-stall.front.y, stall.front.x)
	game.hud.visible = false
	for k in [1.0, -1.0]:
		_from_camera(Ground.at(stall.pos + stall.front * 3.6 + side * k * 2.4) + Vector3(0, 2.2, 0), Ground.at(stall.pos) + Vector3(0, 1.2, 0))
		await _shot("3_barrel_%s" % ("a" if k > 0.0 else "b"), 90)
	var bakery: Machine = w.machine_of(game.scenario.cast.get("bakery"))
	print("BAKER ", snappedf(bakery.pos.distance_to(game.scenario.start), 0.1), " m")
	bakery.input.add("leftovers", 12)
	bakery.output.add("bread", 20)
	var beside := Vector2(-bakery.front.y, bakery.front.x)
	_from_camera(Ground.at(bakery.pos + bakery.front * 7.0) + Vector3(0, 2.4, 0), Ground.at(bakery.pos) + Vector3(0, 1.2, 0))
	await _shot("4_baker", 90)
	for k in [1.0, -1.0]:
		_from_camera(Ground.at(bakery.pos + bakery.front * 3.5 + beside * k * 7.0) + Vector3(0, 3.0, 0), Ground.at(bakery.pos) + Vector3(0, 1.2, 0))
		await _shot("5_baker_%s" % ("a" if k > 0.0 else "b"), 20)
	var depot: BottleDepot = w.bottle_depots.back()
	_from_camera(Ground.at(depot.pos + depot.front * 7.5 + Vector2(-depot.front.y, depot.front.x) * 2.0) + Vector3(0, 2.4, 0), Ground.at(depot.pos) + Vector3(0, 1.2, 0))
	await _shot("6_depot", 30)
	var bed: Hospital = w.hospitals.filter(func(h): return h.for_hero)[0]
	_from_camera(Ground.at(stall.pos + Vector2(3.0, 5.0)) + Vector3(0, 4.0, 0), Ground.at(stall.pos.lerp(bed.pos, 0.6)) + Vector3(0, 0.8, 0))
	await _shot("7_bed", 30)
	var tailor: Machine = w.machine_of(game.scenario.cast.get("thrift"))
	tailor.input.add("scrap", 10)
	_from_camera(Ground.at(tailor.pos + tailor.front * 7.0) + Vector3(0, 2.4, 0), Ground.at(tailor.pos) + Vector3(0, 1.2, 0))
	await _shot("8_tailor", 60)
	for role in ["camp", "electronics", "wasteman"]:
		var m: Machine = w.machine_of(game.scenario.cast.get(role))
		m.input.add(m.recipe.keys()[0], 10)
		_from_camera(Ground.at(m.pos + m.front * 8.0 + Vector2(-m.front.y, m.front.x) * 2.0) + Vector3(0, 2.6, 0), Ground.at(m.pos) + Vector3(0, 1.2, 0))
		await _shot("9_" + role, 60)
	quit()
