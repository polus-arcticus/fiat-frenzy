## Windowed screenshots of the shuttle ride from the gate to the bank's door, in real time: from the seat as it sets off, going round
## the market hall, along the plaza, and the receptionist at the door.
##   godot --path . --script tools/capture_shuttle.gd -- <output dir>
extends CaptureTool


func _configure() -> void:
	grown = false


func _run() -> void:
	await _physics(20)
	var w: World = game.world
	game.gun.set_enabled(false)
	for need in Drone.NEEDS:
		w.player.bars[need] = 1.0
	w.quests.state[QuestBook.LETTER] = "active"
	w.player.carry.add("letter", 1)
	for f in ["rode_tram", "repaired", "rode_on", "cleared_gate"]:
		w.quests.set_flag(f)
	w.sage.tell(Stories.FIRST)
	var cart: ShuttleView = game.shuttle
	var k: Vector3 = cart.kerb_point()
	game.player.teleport(Vector3(k.x, 0.1, k.z), 0.0)
	game.advance(0.3)
	await physics_frame
	game.quest_controller.ride("shuttle_first")  # (real time: not awaited, so the shots can be taken during it)
	await create_timer(4.0).timeout
	await _shot("1_setting_off", 1)
	for t in [14.0, 14.0, 14.0, 14.0]:
		await create_timer(t).timeout
		await _shot("2_en_route_%d" % int(w.transit.vehicle("shuttle").s), 1)
		if w.transit.vehicle("shuttle").state != Vehicle.State.DRIVING:
			break
	while w.transit.vehicle("shuttle").state == Vehicle.State.DRIVING:
		await create_timer(1.0).timeout
	await create_timer(5.0).timeout
	await _shot("3_arrived", 1)
	var desk: Drone = w.cast.receptionist
	game.player.look_toward(Vector3(desk.pos.x, 1.5, desk.pos.y))
	await _shot("4_the_receptionist", 1)
	quit()
