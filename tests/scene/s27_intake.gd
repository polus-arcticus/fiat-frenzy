## Scene suite section: a water stand's barrel, aimed at, opened and filled.
## Runs in order with the others (tests/smoke_scene.gd), on the same game, so it starts from where the last left off.
extends SceneSection


func run() -> void:
	var w: World = game.world
	var screen: InventoryScreen = game.inventory
	var at: Vector2 = game.scenario.front_of(w.machine_of(game.scenario.cast.bakery), 14.0).pos
	w.build_zone = game.scenario.zone_at(at)
	var water: Machine = w.machine_of(w.add_stall("water_stand", at, Vector2(0, 1), 30.0, true, false))
	WorldViews.add(game, w, water)  # (a stall put up mid-game: as an arrival gets its view)
	for i in 3:
		await tree.process_frame
	var view: MachineView = game.get_children().filter(func(c): return c is MachineView and c.machine == water)[0]
	var intake := Lockers.for_raw(water, "water")
	var barrel: Vector3 = view.to_global(intake.at)
	var beside: Vector3 = view.to_global(intake.at + Vector3(0, 0, -1.9))
	game.player.teleport(Vector3(beside.x, 0.1, beside.z))
	game.player.look_toward(barrel + Vector3(0, 0.8, 0))
	for i in 4:
		await tree.physics_frame
	for i in 2:
		await tree.process_frame
	check(game.interaction.aim.locker().get("machine") == water and game.interaction.aimed_machine() == null, "the barrel behind a water stand is aimed at by itself")
	w.player.carry.counts.clear()
	w.player.carry.add("water", 5)
	water.input.counts.clear()
	game.interaction.click()
	await tree.process_frame
	check(screen.visible and screen.intake == water and screen.machine == null and screen._title.text == "Unfiltered Water", "a click opens it as a container: %s" % screen._title.text)
	var left_click := InputEventMouseButton.new()
	left_click.button_index = MOUSE_BUTTON_LEFT
	left_click.pressed = true
	for c in screen._bag.get_children():
		if c.item == "water":
			c._gui_input(left_click)
			break
	check(water.input.count("water") == 5 and w.player.carry.count("water") == 0 and water.craft_progress < 0.1,
		"a click on the water in the bag pours it in, a fresh craft begun: %s" % screen._message.text)
	screen.close()
	game.interaction.open(water)
	w.player.carry.add("water", 2)
	screen.refresh()
	for c in screen._bag.get_children():
		if c.item == "water":
			c._gui_input(left_click)
			break
	check(w.player.carry.count("water") == 2 and screen._message.text.contains("barrel"), "the counter sends them round to the barrel: %s" % screen._message.text)
	screen.close()

	# a stand that makes of two things has a container for each
	Fixtures.raise(water)
	water.make("lemonade")
	water.input.counts.clear()
	for i in 90:  # (rebuilt at its new level, and grown into it)
		await tree.process_frame
	var stores: Lockers = view.find_children("Lockers", "", true, false)[0]
	var crate: Vector3 = stores.to_global(Lockers.for_raw(water, "fruit").at)
	var by: Vector3 = stores.to_global(Lockers.for_raw(water, "fruit").at + Vector3(0, 0, -1.9))
	game.player.teleport(Vector3(by.x, 0.1, by.z))
	game.player.look_toward(crate + Vector3(0, 0.6, 0))
	for i in 4:
		await tree.physics_frame
	for i in 2:
		await tree.process_frame
	check(game.interaction.aim.locker().get("item") == "fruit", "making lemonade, the second container is the fruit's")
	w.player.carry.counts.clear()
	w.player.carry.add("fruit", 1)
	w.drone(water.owner).wallet = 100.0
	game.interaction.click()
	await tree.process_frame
	for c in screen._bag.get_children():
		if c.item == "fruit":
			c._gui_input(left_click)
			break
	check(water.input.count("fruit") == 1 and screen._status.text.contains("waits for water"), "the fruit goes in, and it waits for the other: %s" % screen._status.text)
	w.player.carry.add("water", 4)
	screen.refresh()
	for c in screen._bag.get_children():
		if c.item == "water":
			c._gui_input(left_click)
			break
	check(w.player.carry.count("water") == 4 and screen._message.text.contains("barrel"), "the crate sends the water to the barrel: %s" % screen._message.text)
	screen.close()

	# and what comes out is sold from a locker of its own, on the other side
	water.output.add("lemonade", 3)
	var fridge: Vector3 = stores.to_global(Lockers.output_of(water).at)
	var near: Vector3 = stores.to_global(Lockers.output_of(water).at + Vector3(0, 0, -1.9))
	game.player.teleport(Vector3(near.x, 0.1, near.z))
	game.player.look_toward(fridge + Vector3(0, 0.7, 0))
	for i in 4:
		await tree.physics_frame
	for i in 2:
		await tree.process_frame
	check(game.interaction.aim.locker().get("out") == true, "the fridge on the other side is the output's")
	w.player.carry.counts.clear()
	w.ledger.player_cash = 50.0
	var had := water.output.count("lemonade")
	game.interaction.click()
	await tree.process_frame
	for c in screen._sale.get_children():
		if c.item == "lemonade":
			c._gui_input(left_click)
			break
	check(screen.outlet == water and w.player.carry.count("lemonade") == 1 and water.output.count("lemonade") == had - 1, "a click there buys one: %s" % screen._message.text)
	screen.close()
