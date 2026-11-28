## Windowed screenshots of the taxi (Taxis): at its stand by the bank's gate, the view from its back seat on the way over the
## bridge, getting out at the farm town, and the stand there with the taxi called.
##   godot --path . --script tools/capture_taxi.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(30)
	var w: World = game.world
	w.player.make_needless()
	w.clock.time = 0.35 * Clock.DAY_SECONDS  # (by day)
	var waited := 0
	while (game.dressing == null or game.dressing.node == null) and waited < 600:
		await process_frame
		waited += 1
	w.taxis.open = true
	var bank: Dictionary = w.taxis.stands[0]
	var farm: Dictionary = w.taxis.stands[1]
	var along: Vector2 = (bank.sign - bank.at).orthogonal().normalized()
	_stand(bank.sign + (bank.sign - bank.at).normalized() * 3.0 + along * 6.0, bank.at, 1.3)
	game.advance(1.0)
	await _shot("1_at_the_gate", 90)
	_stand(bank.sign, bank.at, 1.4)
	await _shot("2_the_prompt", 30)
	game.taxi.use()  # (the ride: left to play)
	var cab := w.taxis.cab()
	while cab.state != Vehicle.State.DRIVING:
		await process_frame
	await _frames(240)
	await _shot("3_setting_off")
	var half := cab.path.length * 0.45
	while cab.state == Vehicle.State.DRIVING and cab.s < half:
		game.advance(1.0)
		await _frames(1)
	await _frames(40)
	await _shot("4_on_the_bridge")
	while cab.state == Vehicle.State.DRIVING:
		game.advance(1.0)
		await _frames(1)
	await _frames(100)
	await _shot("5_arrived")
	while game.rides.riding:
		await process_frame
	await _shot("6_out_at_the_farms", 90)
	_stand(farm.sign + (farm.sign - farm.at).normalized() * 4.0 + (farm.sign - farm.at).orthogonal().normalized() * 7.0, farm.at, 1.5)
	await _shot("7_the_farm_stand", 60)
	quit()
