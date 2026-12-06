## Scene suite section: putting things down (see Placing, PlacementController), by the real path: E at the tent city, buy a
## barrel fire and a tent, right-click them in the bag, and the ghost; a left click puts it down, a right click puts it back.
## Runs in order with the others (tests/smoke_scene.gd), on the same game, so it starts from where the last left off.
extends SceneSection


func _click(button: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	Input.parse_input_event(e)
	await tree.process_frame
	await tree.process_frame


func _bag_slot(item: String) -> SlotView:
	for c in game.inventory._bag.get_children():
		if c is SlotView and c.tooltip_text != "" and c.item == item:
			return c
	return null


# The slots and the table of workers, by the clicks a player makes (on a copy of the town's count: nothing is bought).
func _tents(screen: InventoryScreen, w: World, city: Machine) -> void:
	var panel: TentPanel = screen._residents
	var someone: Drone = w.lodging.housed(city)[0]
	(panel.grid.find_child(TentPanel.slot_name(someone.uid), false, false) as Button).pressed.emit()
	await tree.process_frame
	check(panel.selected == someone.uid and panel.find_children("*", "IdCard", true, false).size() == 1, "a click on someone's slot shows their card")
	var tents := city.residence.tents
	var room := w.lodging.room_for(city)
	var cap := city.residence.tents_cap
	city.residence.tents_cap = tents + 2  # (room for two more, whatever the town has grown to)
	screen.refresh()
	(panel.grid.find_child("Slot_open_0", false, false) as Button).pressed.emit()
	await tree.process_frame
	var depot := panel.picker.find_child("Worker_bottle_depot", true, false) as Button
	var runner := panel.picker.find_child("Worker_runner", true, false) as Button
	check(panel.picker.visible and panel.picker.find_children("Worker_*", "Button", true, false).size() == Workers.TABLE.size(), "an open slot opens the table: every kind of worker")
	check(depot.disabled and depot.tooltip_text == "Already here." and not runner.disabled, "one a town is greyed once here, and says so; a runner can be had again")
	var baker := panel.picker.find_child("Worker_bakery", true, false) as Button
	(panel.picker.find_child("Group_food", true, false) as Button).pressed.emit()
	await tree.process_frame
	check(baker.is_visible_in_tree() and not runner.is_visible_in_tree(), "the workers are listed a group at a time: the food tab shows the baker, and no runner")
	(panel.picker.find_child("Group_services", true, false) as Button).pressed.emit()
	await tree.process_frame
	var queued := city.residence.queue.duplicate()
	var cash := w.ledger.player_cash
	var working := city.working
	runner.pressed.emit()
	await tree.process_frame
	var waiting := panel.grid.find_child("Slot_waiting_%d" % queued.size(), false, false) as Button
	check(not panel.picker.visible and city.residence.queue.size() == queued.size() + 1 and waiting != null and waiting.disabled, "chosen: the table goes, and their slot is greyed, waiting for arrival")
	check(waiting != null and waiting.get_children().any(func(c): return c is Label and c.text == "waiting for arrival"), "and says so")
	# (put back as it was)
	city.residence.queue.assign(queued)
	w.lodging.set_tents(city, tents)
	city.residence.tents_cap = cap
	w.ledger.player_cash = cash
	screen.refresh()
	check(w.lodging.room_for(city) == room and city.working == working, "(the town as it was)")


func run() -> void:
	var w: World = game.world
	var city: Machine = w.machine_of(game.scenario.cast.tent)
	w.player.make_needless()
	w.player.needless = false
	w.ledger.player_cash += 40.0
	w.ledger.printed += 40.0
	w.player.carry.counts.clear()
	var at: Vector2 = city.pos + city.front * 2.5
	game.player.teleport(Vector3(at.x, 0.1, at.y), 0.0)
	game.player.look_toward(Vector3(city.pos.x, 1.0, city.pos.y))
	for i in 3:
		await tree.physics_frame
	game.interaction.open(city)
	await tree.process_frame
	var screen: InventoryScreen = game.inventory
	check(screen.visible and screen._residents.visible and screen._residents.grid.get_child_count() == city.residence.tents + w.lodging.room_for(city), "E at the tent city opens the trading screen, with a slot for every tent it may have")
	await _tents(screen, w, city)
	for item in ["barrel_fire", "tent"]:
		for c in screen._sale.get_children():
			if c is SlotView and c.item == item and c.tooltip_text.begins_with("Right-click to buy"):
				c.right_clicked.emit()
				break
	check(w.player.carry.count("barrel_fire") == 1 and w.player.carry.count("tent") == 1, "a barrel fire and a tent bought from its shelf, like anything else")
	var slot := _bag_slot("barrel_fire")
	check(slot != null and slot.tooltip_text.contains("put it down"), "in the bag, a barrel fire says it is put down, not eaten")
	slot.right_clicked.emit()
	await tree.process_frame
	await tree.process_frame
	check(not screen.visible and game.placement.placing() and game.player.controls_enabled, "right-clicked: the bag closes and the ghost comes out")
	var street: Vector2 = game.scenario.offset_on_street(game.scenario.start, 14.0, 0.0)
	game.player.teleport(Vector3(street.x, 0.1, street.y), 0.0)
	var ahead: Vector2 = street + game.scenario.street_dir() * 3.0
	game.player.look_toward(Vector3(ahead.x, 0.0, ahead.y))
	for i in 3:
		await tree.process_frame
	await _click(MOUSE_BUTTON_RIGHT)
	check(not game.placement.placing() and w.player.carry.count("barrel_fire") == 1, "a right click puts it back in the bag")
	game.interaction.open_player()
	await tree.process_frame
	_bag_slot("barrel_fire").right_clicked.emit()
	for i in 3:
		await tree.process_frame
	var fires := w.fires.size()
	await _click(MOUSE_BUTTON_LEFT)
	check(w.fires.size() == fires + 1 and w.player.carry.count("barrel_fire") == 0 and not game.placement.placing(), "a left click puts it down: a barrel fire, %.1f m ahead" % w.fires.back().pos.distance_to(street))
	check(game.get_children().any(func(c): return c is FireView and c.fire == w.fires.back()), "and it is drawn")
