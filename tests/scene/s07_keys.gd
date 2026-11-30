## Scene suite section: Keys (Tab, Esc, the wheel) and investing.
## Runs in order with the others (tests/smoke_scene.gd), on the same game, so it starts from where the last left off.
extends SceneSection


func run() -> void:
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	var w: World = game.world
	var baker: Drone = game.scenario.cast.bakery
	var screen: InventoryScreen = game.inventory
	# keys: Tab opens your own inventory (Q is for talking), Esc is one universal back, the wheel is the gun mode
	var tab := InputEventKey.new()
	tab.physical_keycode = KEY_TAB
	tab.pressed = true
	var q_key := InputEventKey.new()
	q_key.physical_keycode = KEY_Q
	q_key.pressed = true
	var esc := InputEventAction.new()
	esc.action = "release"
	esc.pressed = true
	var mode_before: String = game.gun.mode
	game._unhandled_input(q_key)
	check(game.gun.mode == mode_before and not screen.visible, "Q neither changes the gun mode nor opens the bag")
	game.interaction._unhandled_input(tab)
	check(screen.visible and screen.machine == null and not screen._right.visible, "Tab opens just your own inventory: the stand's panel is hidden")
	check(not game.player.controls_enabled and game.screens.depth() == 1, "and it registers with the screen stack")
	w.player.carry.add("bread", 2)
	screen.refresh()
	var eat_slot: SlotView = null
	for c in screen._bag.get_children():
		if c.item == "bread":
			eat_slot = c
			break
	var hungry_before: float = w.player.bars.hunger
	w.player.bars.hunger = 0.3
	eat_slot._gui_input(right_click)
	check(w.player.carry.count("bread") == 1 and is_equal_approx(w.player.bars.hunger, 0.8), "the bag works on its own: right-click eats")
	game.interaction._unhandled_input(tab)
	check(not screen.visible and game.player.controls_enabled and game.screens.depth() == 0, "Tab toggles it closed again")
	game.interaction._unhandled_input(tab)
	game.screens._unhandled_input(esc)
	check(not screen.visible and game.player.controls_enabled and game.screens.depth() == 0, "Esc closes an open screen")
	var freed := [0]
	game.screens.mouse_freed.connect(func(): freed[0] += 1)
	check(freed[0] == 0, "and did not free the mouse")
	game.screens._unhandled_input(esc)
	check(freed[0] == 1 and not screen.visible, "with nothing open, Esc frees the mouse instead")
	check(game.pause.visible, "and opens the pause menu")
	game.pause.close()
	w.player.carry.take("bread", 99)
	w.player.bars.hunger = hungry_before

	# invest mode
	game.gun.toggle_mode()
	var text: String = game.gun.apply(baker, 40.0)
	print("    ", text)
	check(game.gun.mode == "invest" and w.machine_of(baker).equity.stake > 0.0, "invest mode buys a stake in the baker")
	var level := w.machine_of(baker).level
	var maxed: String = game.gun.apply(baker, 1000.0)
	check(w.machine_of(baker).investable() == 0.0 and is_equal_approx(w.machine_of(baker).equity.stake, Equity.most_share(level)) and maxed.begins_with("invested"), "a huge offer buys all that can be had at its level: \"%s\"" % maxed)
	check(game.gun.apply(baker, 10.0).begins_with("you own the most you can"), "and after that the gun refuses, and says why")
	game.hud.show_target(baker, w)
	check(game.hud.card.info.text.contains("the most you can at this level") and game.hud.card.title.text.contains("level %d" % w.levels.shown(baker)) and w.levels.shown(baker) == 2, "the target card shows the bakery's level and that you own the most you can")
	game.gun.apply(game.scenario.cast.lemonade, 40.0)
	var drifter: Drone = w.add_drifter(game.scenario.start + Vector2(2, 2), 0.0)  # (someone with no business: the town has no drifters of its own)
	check(game.gun.apply(drifter, 10.0) == "nothing to invest in", "and there is nothing to invest in on a drifter")

