## Scene suite section: Invest mode: a click spits a contract.
## Runs in order with the others (tests/smoke_scene.gd), on the same game, so it starts from where the last left off.
extends SceneSection


func run() -> void:
	var w: World = game.world
	# invest mode: a click spits a contract, which is never left on the ground
	game.gun.cycle_mode(1)
	check(game.gun.mode == "invest" and game.gun.rig.rolling(), "switching mode rolls the gun over")
	await tree.create_timer(0.6).timeout  # real time: the roll is a short animation
	check(not game.gun.rig.rolling() and game.gun.rig.mode == "invest", "and the roll finishes")
	game.player.teleport(Vector3(game.scenario.start.x, 0.1, game.scenario.start.y), game.scenario.start_yaw)
	game.player.look_toward(Vector3(game.scenario.start.x, 40.0, game.scenario.start.y) + Vector3(0, 0, 0))  # up at the sky: it will miss
	var printed1 := w.ledger.printed - w.ledger.issued  # (what the gun printed: the deposit on bottles goes on meanwhile)
	var bills1 := w.bills.size()
	var contracts := func() -> int: return game.get_children().filter(func(c): return c is ContractProjectile).size()
	game.gun.step(true, 0.1)
	check(contracts.call() == 1 and is_equal_approx(w.ledger.printed - w.ledger.issued, printed1), "a click spits a contract, and nothing is printed yet")
	game.gun.step(true, 2.0)
	check(contracts.call() == 1, "holding it down spits no more")
	var baker: Drone = game.scenario.cast.bakery
	var offer: Dictionary = w.gun.offer(baker)
	game.hud.show_offer(offer)
	var said: String = game.hud.crosshair.label.text
	check(said == ("invest $%d: %d%%" % [offer.room, Equity.percent(offer.after)] if offer.room > 0.0 else "%d%%: all you can own for now" % Equity.percent(offer.share)), "by the crosshair: what it would buy (%s)" % said)
	game.hud.show_offer({})
	for i in 400:
		await tree.physics_frame
	check(contracts.call() == 0 and w.bills.size() == bills1 and is_equal_approx(w.ledger.printed - w.ledger.issued, printed1), "a contract that misses is void: nothing left on the ground, nothing printed")
	game.gun.step(false, 0.6)
	game.gun.step(true, 0.016)
	check(contracts.call() == 1, "let go and click again: another")
	for i in 400:
		await tree.physics_frame
	game.gun.step(false, 0.016)
	game.gun.cycle_mode(1)  # and back to gift
	await tree.create_timer(0.5).timeout
	check(game.gun.mode == "gift", "the wheel switches back to gift")

