## Scene suite section: a click at a bottle depot, with bottles in the bag, hands them in.
## Runs in order with the others (tests/smoke_scene.gd), on the same game, so it starts from where the last left off.
extends SceneSection


func run() -> void:
	var w: World = game.world
	var depot: BottleDepot = w.bottle_depots[0]
	var screen: InventoryScreen = game.inventory
	var beside: Vector2 = depot.pos + depot.front * 2.4
	game.player.teleport(Vector3(beside.x, Ground.at(beside).y + 0.1, beside.y))
	game.player.look_toward(Ground.at(depot.pos) + Vector3(0, 1.2, 0))
	w.player.carry.counts.clear()
	w.player.carry.add(Foraging.BOTTLE, 4)
	for i in 4:
		await tree.physics_frame
	for i in 2:
		await tree.process_frame
	var cash := w.ledger.player_cash
	game.interaction.click()
	await tree.process_frame
	check(w.player.carry.count(Foraging.BOTTLE) == 0 and w.ledger.player_cash == cash + 4.0 and not screen.visible,
		"one click hands the bottles in (screen open: %s, %s)" % [screen.visible, screen._title.text if screen.visible else "-"])
	screen.close()
