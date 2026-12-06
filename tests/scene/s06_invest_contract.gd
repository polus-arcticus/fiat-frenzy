## Scene suite section: Investing: a right click spits a contract.
## Runs in order with the others (tests/smoke_scene.gd), on the same game, so it starts from where the last left off.
extends SceneSection


func run() -> void:
	var w: World = game.world
	# a right click spits a contract, which is never left on the ground
	game.gun.step(false, 1.0)  # (nothing held)
	game.player.teleport(Vector3(game.scenario.start.x, 0.1, game.scenario.start.y), game.scenario.start_yaw)
	game.player.look_toward(Vector3(game.scenario.start.x, 40.0, game.scenario.start.y) + Vector3(0, 0, 0))  # up at the sky: it will miss
	var printed1 := w.ledger.printed - w.ledger.issued  # (what the gun printed: the deposit on bottles goes on meanwhile)
	var bills1 := w.bills.size()
	var contracts := func() -> int: return game.get_children().filter(func(c): return c is ContractProjectile).size()
	game.gun.step(false, 0.1, true)
	check(contracts.call() == 1 and is_equal_approx(w.ledger.printed - w.ledger.issued, printed1), "a right click spits a contract, and nothing is printed yet")
	check(game.gun.rig.mode == "invest", "the panel tips up for it")
	game.gun.step(false, 2.0, true)
	check(contracts.call() == 1 and game.gun.rig.mode == "gift", "holding it down spits no more, and the panel lies flat again")
	var baker: Drone = game.scenario.cast.bakery
	var offer: Dictionary = w.gun.offer(baker)
	game.hud.show_offer(offer)
	var said: String = game.hud.crosshair.label.text
	check(said == ("right click: invest $%d: %d%%" %[offer.room, Equity.percent(offer.after)] if offer.room > 0.0 else "%d%%: all you can own for now" % Equity.percent(offer.share)), "by the crosshair: what it would buy (%s)" % said)
	game.hud.show_offer({})
	for i in 400:
		await tree.physics_frame
	check(contracts.call() == 0 and w.bills.size() == bills1 and is_equal_approx(w.ledger.printed - w.ledger.issued, printed1), "a contract that misses is void: nothing left on the ground, nothing printed")
	game.gun.step(false, 0.6)
	game.gun.step(false, 0.016, true)
	check(contracts.call() == 1, "let go and click again: another")
	for i in 400:
		await tree.physics_frame
	game.gun.step(false, 0.016)
	game.gun.set_suppressed(true)
	game.gun.set_suppressed(false)
	game.gun.step(false, 1.0, true)
	check(contracts.call() == 0, "a button already down as the gun comes out spits nothing")
	game.gun.step(false, 0.016)

