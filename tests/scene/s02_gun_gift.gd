## Scene suite section: The gun in gift mode on the vendor.
## Runs in order with the others (tests/smoke_scene.gd), on the same game, so it starts from where the last left off.
extends SceneSection


func run() -> void:
	var w: World = game.world
	var seller: Drone = game.scenario.cast.lemonade
	# use the gun on the vendor, in gift mode
	var before := seller.wallet
	game.gun.apply(seller, 60.0)
	check(seller.wallet == before + 60.0 and w.ledger.printed >= 60.0, "a gift lands in the vendor's wallet")
	for i in 10:
		await tree.physics_frame
	for i in 40:
		w.tick(0.5)
	check(w.machine_of(seller).working,"and with the money he repairs his stand")
	var baker: Drone = game.scenario.cast.bakery
	game.gun.apply(baker, 60.0)
	for i in 80:  # (he may have the ring to cross)
		w.tick(0.5)
	check(w.machine_of(baker).working, "the baker too")
	check(w.machine_of(seller).level == 1 and w.machine_of(baker).level == 1 and seller.wallet < 50.0, "the $60 given to each is theirs, but a repair out of it leaves them short of a level")
	for m in [w.machine_of(seller), w.machine_of(baker)]:  # (saved up, and its scrap brought)
		w.levels.give(w.drone(m.owner), 100.0)
	w.levels.step(1.0)
	for m in [w.machine_of(seller), w.machine_of(baker)]:
		m.input.counts["scrap"] = m.input.caps.get("scrap", 0)
	w.levels.step(1.0)
	check(w.machine_of(seller).rate_per_min == 7.5 and w.machine_of(baker).capacity() == 60, "with the price paid and the scrap in, both are level 2: 7.5 a minute for the lemonade, a 60-loaf shelf (6 slots) for the bakery")
	for i in 3:
		await tree.process_frame
	var screen: UpgradeScreen = game.upgrades.screen
	check(not screen.visible and not game.sim_paused, "a new level puts nothing up by itself")
	var halo := func(m: Machine) -> bool: return game.get_children().any(func(c): return c is MachineView and c.machine == m and c._halo.visible)
	check(seller.aura and baker.aura and halo.call(w.machine_of(seller)) and halo.call(w.machine_of(baker)), "the shops and their owners glow")
	var stand := w.machine_of(seller)
	seller.pos = stand.post()
	var others := {}  # drone -> where they were: nobody else about to be aimed at instead (customers queue in front)
	for d in w.drones:
		if d != seller and d.pos.distance_to(stand.pos) < 8.0:
			others[d] = d.pos
			d.pos += Vector2(200, 200)
	var front: Dictionary = game.scenario.front_of(stand, 2.0)
	game.player.teleport(Vector3(front.pos.x, 0.1, front.pos.y), front.yaw)
	game.player.look_toward(Vector3(seller.pos.x, 1.2, seller.pos.y))
	game.sim_paused = true  # (so they stay at the counter to be aimed at)
	for i in 30:
		await tree.physics_frame
		await tree.process_frame
	check(game.hud._prompt.text.begins_with("Click") and game.interaction.click(), "aiming at the owner over their counter, a click opens their stand")
	var offered: Array = game.inventory._offers.get_children().filter(func(b): return not b.is_queued_for_deletion() and b.text.contains("upgrade"))
	check(offered.size() == 1, "and the stand's screen offers to talk about the upgrade")
	offered[0].pressed.emit()
	for d in others:
		d.pos = others[d]
	game.sim_paused = false
	var first := screen.machine
	check(screen.visible and game.sim_paused and not game.player.controls_enabled, "talking to the owner opens the upgrade screen: the world holds still and the controls are taken")
	check(screen._cards.get_child_count() == 3, "three things to build: the new product, or this one faster, or on less")
	var escape := InputEventAction.new()
	escape.action = "release"
	escape.pressed = true
	Input.parse_input_event(escape)
	for i in 3:
		await tree.process_frame
	check(screen.visible and screen.machine == first and game.screens.depth() == 1, "Esc does not put it away")
	for owner in [seller, baker]:
		if not screen.visible:
			game.upgrades.talk(owner)
		var shown := screen.machine
		var product: String = shown.def().ladder.rows[1].opens[0]
		(screen.find_child("Take_open_%s" % product, true, false) as Button).pressed.emit()
		check(shown.products().has(product), "taken: the %s can be switched to %s" % [shown.display_name().to_lower(), product])
		for i in 3:
			await tree.process_frame
	for i in 10:
		await tree.physics_frame
	check(not screen.visible and not game.sim_paused and game.player.controls_enabled, "with both chosen it is gone, and the clock and the controls are back")
	check(not halo.call(w.machine_of(seller)) and not halo.call(w.machine_of(baker)) and not seller.aura, "and the glow goes out")
	var seller_view: DroneView = game.get_children().filter(func(c): return c is DroneView and c.drone == seller)[0]
	var stand_view: MachineView = game.get_children().filter(func(c): return c is MachineView and c.machine == w.machine_of(seller))[0]
	check(seller_view._last_level == 2,"the vendor's view noticed and celebrated (LEVEL UP floats over their head)")
	check(stand_view._size_for(2) > stand_view._size_for(1) and stand_view._grown >= 1.0, "and the stall is growing: %.2f times its first size" % stand_view._size_for(2))
	check(seller_view._caption().contains("Lv 2"), "the name over their head says Lv 2")
	for i in 3:
		await tree.physics_frame
	var done: int = game.world.quests.finished(QuestBook.TUTORIAL)
	check(done >= 3, "the tutorial moved on to the customers (step %d)" % (done + 1))

