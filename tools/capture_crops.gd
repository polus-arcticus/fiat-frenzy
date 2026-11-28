## Windowed screenshots of a farm's crop in the story's farm town: the teaching bed and field at each stage of the farmer's
## crop, the farmer at work by hand and with the level 2 tractor, the stand's crop calendar and the talk.
##   godot --path . --script tools/capture_crops.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(30)
	var w: World = game.world
	var sc: Scenario = game.scenario
	w.player.make_needless()
	w.clock.time = 0.3 * Clock.DAY_SECONDS  # (by day)
	var waited := 0
	while (game.dressing == null or game.dressing.node == null) and waited < 600:
		await process_frame
		waited += 1
	var city: Machine = sc.farm_market
	_stand(city.pos + city.front * 10.0, city.pos, 1.6)  # (the hero's coming wakes the zone)
	game.advance(1.0)
	w.lodging.add_tent(city, "farmer")
	w.lodging.arrive(city)
	game.advance(1.0)
	var farms: Array = w.zones.machines_in(city.zone).filter(func(x): return x.crop != null)
	if farms.is_empty():
		print("no farmer came: %s" % w.lodging.why_not(city, "farmer"))
		quit()
		return
	var m: Machine = farms[0]
	var farmer: Drone = w.drone(m.owner)
	m.working = true
	farmer.needless = true
	var front: Vector2 = m.front
	var side := front.orthogonal()
	print("farm: %s, %d plots, post %s" % [m.display_name(), m.plots, m.pos])
	var stages: Array = Crops.of(m.item).stages
	game.hud.visible = false
	for i in stages.size():
		m.crop.stage = i
		m.crop.time = 0.0
		m.crop.work = m.crop.work_needed(m) * 0.5
		_stand(m.pos + front * 3.5 + side * 5.0, m.pos - front * 4.0, 0.4)
		await _shot("%d_%s" % [i + 1, stages[i].id], 45)
	m.crop.stage = 0
	m.crop.work = 0.0
	farmer.job = {}
	game.advance(12.0)
	_stand(farmer.pos + front * 5.0 + side * 3.0, farmer.pos, 1.0)
	await _shot("8_at_work_by_hand", 45)
	m.rank.level = 2
	m.refit()
	for k in [0, 3, 6]:
		m.crop.stage = k
		m.crop.work = 0.0
		farmer.job = {}
		game.advance(4.0)
		_stand(farmer.pos - front * 4.5 + side * 3.0, farmer.pos, 1.0)  # (from the field side: the stand is behind them)
		await _shot("9_tractor_%s" % stages[k].tool, 50)
	game.hud.visible = true
	m.crop.stage = 3
	m.crop.work = m.crop.work_needed(m) * 0.4
	_stand(m.pos + front * 3.0, m.pos, 1.2)
	await _frames(10)
	game.inventory.open(w, m)
	await _shot("10_calendar", 15)
	game.inventory.close()
	farmer.job = {}
	farmer.pos = m.post()
	_stand(farmer.pos + front * 3.0 + side * 0.5, farmer.pos, 1.5)
	await _frames(20)
	game.farmer_talk.talk(farmer)
	await _shot("11_talk", 120)
	game.farmer_talk.dialogue.close()
	# Cotton, at a glasshouse's post.
	var glass: Array = w.farms.filter(func(f): return f.crop == "cotton" and (f.post as Vector2).is_finite())
	glass.sort_custom(func(a, b): return city.pos.distance_to(a.post) < city.pos.distance_to(b.post))
	if glass.is_empty():
		print("no cotton land")
		quit()
		return
	var farm: Dictionary = glass[0]
	print("cotton: %s, %d m from the farm town" % [farm.kind, city.pos.distance_to(farm.post)])
	w.build_zone = city.zone
	var grower := w.add_farm("cotton", farm.post, farm.front, farm.plots)
	grower.needless = true
	var c := w.machine_of(grower)
	w.arrivals.append_array([c, grower])
	game.advance(1.0)
	game.hud.visible = false
	var cam := Camera3D.new()
	game.add_child(cam)
	cam.look_at_from_position(Ground.at(c.pos + c.front * 4.0 + c.front.orthogonal() * 3.0, 5.0), Ground.at(c.pos - c.front * 4.0, 0.3))
	cam.current = true
	for k in [1, 2, 3, 4]:
		c.crop.stage = k
		c.crop.time = 0.0
		c.crop.work = c.crop.work_needed(c) * 0.3
		await _shot("12_cotton_%s" % Crops.of("cotton").stages[k].id, 60)
	quit()
