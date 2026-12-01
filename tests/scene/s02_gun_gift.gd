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
	for i in 40:
		w.tick(0.5)
	check(w.machine_of(baker).working, "the baker too")
	check(w.machine_of(seller).level == 1 and w.machine_of(baker).level == 1 and seller.growth.level == 2, "the $60 given to each is theirs, but a repair out of it leaves them short of a level")
	for m in [w.machine_of(seller), w.machine_of(baker)]:  # (saved up, and its scrap brought)
		w.levels.give(w.drone(m.owner), 100.0)
	w.levels.step(1.0)
	for m in [w.machine_of(seller), w.machine_of(baker)]:
		m.input.counts["scrap"] = m.input.caps.get("scrap", 0)
	w.levels.step(1.0)
	check(w.machine_of(seller).rate_per_min == 7.5 and w.machine_of(baker).capacity() == 60, "with the price paid and the scrap in, both are level 2: 7.5 a minute for the lemonade, a 60-loaf shelf (6 slots) for the bakery")
	for i in 3:
		await tree.process_frame
	var seller_view: DroneView = game.get_children().filter(func(c): return c is DroneView and c.drone == seller)[0]
	var stand_view: MachineView = game.get_children().filter(func(c): return c is MachineView and c.machine == w.machine_of(seller))[0]
	check(seller_view._last_level == 2,"the vendor's view noticed and celebrated (LEVEL UP floats over their head)")
	check(stand_view._size_for(2) > stand_view._size_for(1) and stand_view._grown >= 1.0, "and the stall is growing: %.2f times its first size" % stand_view._size_for(2))
	check(seller_view._caption().contains("Lv 2"), "the name over their head says Lv 2")
	for i in 3:
		await tree.physics_frame
	var done: int = game.world.quests.finished(QuestBook.TUTORIAL)
	check(done >= 3, "the tutorial moved on to the customers (step %d)" % (done + 1))

