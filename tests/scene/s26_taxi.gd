## Scene suite section: the taxi (Taxis, TaxiController, RideController): ridden from the bank's gate to the farm town through the
## game's own boarding prompt, and called back from the stand there.
## Runs in order with the others (tests/smoke_scene.gd), on the same game, so it starts from where the last left off.
extends SceneSection


func run() -> void:
	var w: World = game.world
	var p: PlayerController = game.player
	for need in Drone.NEEDS:
		w.player.bars[need] = 1.0
	w.taxis.open = true  # (the letter's delivery opens it: s11 may have, already)
	var bank: Dictionary = w.taxis.stands[0]
	var farm: Dictionary = w.taxis.stands[1]
	if not w.taxis.here(bank.at):
		w.taxis.call_to(bank.at)
		_drive_over()
	p.stand()
	p.controls_enabled = true
	p.teleport(Vector3(bank.sign.x, 0.1, bank.sign.y), 0.0)
	game.advance(0.2)
	await tree.process_frame
	var harbour: Dictionary = w.taxis.stands[2]
	check(game.hub.prompt().begins_with("Taxi to:") and game.hub.prompt().contains("1   %s" % farm.name) and game.hub.prompt().contains("2   %s" % harbour.name), "at the stand by the gate the prompt lists the rides (%s)" % game.hub.prompt())
	await game.hub.board()
	check(w.taxis.cab().state != Vehicle.State.DRIVING, "E alone picks neither")
	game.rides.fast = true
	await game.hub.taxi.use(0)
	game.rides.fast = false
	check(w.taxis.here(farm.at) and not w.taxis.cab().aboard and p.controls_enabled and not p.is_seated(), "it takes the hero to the farms, and lets them out")
	check(p.ground_pos().distance_to(farm.sign) < 8.0 and w.player.zone == Scenario.zone_at(w.player.pos), "by the stand there, in the farm town (%.1f m)" % p.ground_pos().distance_to(farm.sign))
	w.taxis.call_to(bank.at)  # (sent away: as if the hero had gone off and it was fetched elsewhere)
	_drive_over()
	for need in Drone.NEEDS:
		w.player.bars[need] = 1.0
	p.teleport(Vector3(farm.sign.x, 0.1, farm.sign.y), 0.0)
	game.advance(0.2)
	await tree.process_frame
	check(game.hub.prompt() == "E   call a taxi", "with the taxi away, the stand offers to call it")
	await game.hub.board()
	check(w.taxis.cab().state == Vehicle.State.DRIVING and game.hub.prompt().begins_with("A taxi is on its way"), "and it is on its way")
	_drive_over()
	await tree.process_frame
	check(w.taxis.here(farm.at) and game.hub.prompt().contains("1   %s" % bank.name), "it arrives, and offers the ride back")
	p.teleport(Vector3(game.scenario.start.x, 0.1, game.scenario.start.y), 0.0)
	for need in Drone.NEEDS:
		w.player.bars[need] = 1.0
	game.advance(0.2)
	await tree.process_frame


# Runs the game until the taxi has stopped (400 s at most).
func _drive_over() -> void:
	for i in 80:
		if game.world.taxis.cab().state != Vehicle.State.DRIVING:
			return
		game.advance(5.0)
