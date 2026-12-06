## Windowed screenshots of the phone (Phone) and the pedal buggy (Buggies): a socket on a lamppost, plugging in, the phone out,
## the taxi app with a place picked, the buggy waiting, the ride, the dealer's charging post, and a courier's level 3 choice.
##   godot --path . --script tools/capture_phone.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(30)
	var w: World = game.world
	w.player.make_needless()
	w.ledger.player_cash = 40.0
	w.clock.time = 0.3 * Clock.DAY_SECONDS  # (by day)
	await _wait_for_dressing()
	w.phone.dev_grant()
	var driver: Drone = w.buggies.drivers()[0]
	game.advance(2.0)

	# a socket on a lamp near the market
	var lamps: Array = game.landing.outlets_near(w.player.pos)
	lamps.sort_custom(func(a, b): return a.distance_to(w.player.pos) < b.distance_to(w.player.pos))
	var socket: Vector2 = lamps[0]
	for off in [Vector2(1.4, 0.6), Vector2(-1.4, 0.6), Vector2(0.6, -1.4)]:
		_stand(socket + off, socket, 0.9)
		await _frames(20)
		await _shot("1_socket_%d" % int(off.x * 10.0 + off.y))
	_stand(socket + Vector2(1.4, 0.6), socket, 0.9)
	game.advance(0.2)
	game.phone_controller._use_outlet()
	await _shot("2_plugged", 40)

	var home: Vector2 = w.buggies.home_of(driver)
	_stand(home + Vector2(6, 4), home, 1.6)
	game.advance(0.5)
	game.phone_controller.toggle()
	await _shot("3_home_screen", 50)
	game.phone_controller.screen.open_taxi()
	var to: Vector2 = w.buggies.on_street(home + Vector2(150, 40))
	game.phone_controller.screen.pick(to)
	await _shot("4_taxi_app", 30)
	game.phone_controller._on_booked(to)
	await _shot("5_booked", 30)
	game.phone_controller.toggle()
	for i in 90:
		if w.buggies.waiting():
			break
		game.advance(1.0)
		await _frames(1)
	var cab := w.buggies.cab(driver)
	var side := Vector2.from_angle(cab.heading).orthogonal()
	_stand(cab.pos + side * 3.0, cab.pos, 1.0)
	await _shot("6_waiting", 40)
	game.buggy_controller.board()
	while cab.state != Vehicle.State.DRIVING:
		await process_frame
	await _frames(150)
	await _shot("7_riding")
	while game.rides.riding:
		game.advance(0.5)
		await _frames(1)

	w.clock.time = Clock.DAY_SECONDS * 1.3  # (by day again)
	for m in w.machines:
		if m.kind == "electronics_bench":
			m.working = true
			var post := m.port_pos()
			_stand(m.pos + m.front * 5.0 + m.front.orthogonal() * 1.0, m.pos + m.front.orthogonal() * 1.0, 1.2)
			await _shot("8_dealer_post", 40)
	driver.runner.rank.picks.clear()
	game.upgrades.talk(driver)
	await _shot("9_courier_choice", 30)
	quit()
