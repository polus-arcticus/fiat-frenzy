## Scene suite section: saving and loading in the real game. A save written mid-game and loaded again puts back the money, the
## hero and the people who turned up later, with views for them, and a menu on Esc holds the game still.
extends SceneSection


func run() -> void:
	var p: PlayerController = game.player
	var w: World = game.world
	p.teleport(Vector3(w.player.pos.x + 3.0, 0.1, w.player.pos.y), 1.25)
	game.advance(0.2)
	var late := w.add_person(w.player.pos + Vector2(4, 4), 9.0)
	late.label = "Latecomer"
	game.add_drone_view(late)
	var cash := w.ledger.player_cash
	var where: Vector2 = p.ground_pos()
	var drones := w.drones.size()
	check(game.saves.save("scene_test"), "the game saves where the hero stands")
	w.ledger.player_cash = 0.0
	p.teleport(Vector3(where.x + 200.0, 0.1, where.y), 0.0)
	w.drones.pop_back()
	check(game.saves.load_slot("scene_test"), "and loads again")
	await tree.process_frame
	check(is_equal_approx(w.ledger.player_cash, cash), "the money is back (%.2f)" % w.ledger.player_cash)
	check(p.ground_pos().distance_to(where) < 0.5 and is_equal_approx(p.rotation.y, 1.25), "so is the hero, facing the way they were")
	check(w.drones.size() == drones and w.drones[-1].label == "Latecomer", "and the latecomer")
	var views := 0
	for c in game.get_children():
		if c is DroneView and c.drone == w.drones[-1]:
			views += 1
	check(views >= 1, "who has a body in the street again")
	SaveStore.delete("scene_test")
	check(SaveStore.read("scene_test").is_empty(), "a deleted save is gone")
	var esc := InputEventAction.new()
	esc.action = "release"
	esc.pressed = true
	game._unhandled_input(esc)
	game.screens._unhandled_input(esc)
	check(game.pause.visible and game.sim.paused(), "Esc opens the pause menu, and the sim waits")
	game.pause.close()
	check(not game.sim.paused() and p.controls_enabled, "closing it sets the game going again")
	var slot := "chapter-bank"
	var had := FileAccess.file_exists(SaveStore.path(slot))
	check(SaveStore.write(slot, w, game.saves.hero_state(), SaveStore.DIR, game.landing.spec(), QuestBook.CHAPTERS[slot]), "a chapter checkpoint is an ordinary save")
	game.pause.open()
	check(game.pause.offered() == ["Resume", "Quest Log", "Save Game", "Quit to Title", "Quit to Desktop"], "the pause menu is short: %s" % [game.pause.offered()])
	game.pause.log_requested.emit()
	check(game.quest_log.visible and not game.pause.visible and game.sim.paused() and game.screens.depth() == 1, "its Quest Log opens the log in its place, the sim still waiting")
	var buttons := 0
	for b in game.quest_log._chapters.get_children():
		if b is Button and QuestBook.CHAPTERS[slot] in b.text:
			buttons += 1
	check(buttons == 1, "and the log offers to go back to the chapter")
	check(game.quest_log._stages.get_children().filter(func(c): return c is Button).size() == DevStageController.STAGES.size(), "with the developer's jumps beside it")
	var titles: Array = game.quest_log._entries.get_children().filter(func(c): return c is Label).map(func(l): return l.text)
	check(titles.any(func(t): return t.begins_with("A letter for the bank")) and titles.any(func(t): return t.begins_with("Settling the station district")), "it lists the quests and the tutorial")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_J
	key.pressed = true
	game._unhandled_input(key)
	check(not game.quest_log.visible and not game.sim.paused() and p.controls_enabled, "J closes it, and the game goes on")
	game._unhandled_input(key)
	check(game.quest_log.visible, "and J opens it from the street")
	game.screens._unhandled_input(esc)
	check(not game.quest_log.visible and not game.pause.visible and p.controls_enabled, "Esc closes it, and nothing else")
	if not had:
		SaveStore.delete(slot)
