## Windowed screenshots of the first market's tent city (see Lodging): the tent city as found; its screen (E), a slot a tent; the table of
## workers; tents put up for three of them; and who came.
##   godot --path . --script tools/capture_tent.gd -- <output dir>
extends CaptureTool


func _configure() -> void:
	grown = false


## Stands the hero in the street in front of the tent, far enough back to see all of it.
func _look(tent: Machine, back: float) -> void:
	var mid := tent.pos + Vector2(-tent.front.y, tent.front.x) * tent.residence.wing * (tent.residence.tents - 1) * Residence.TENT_WIDTH * 0.5
	_stand(mid + tent.front * back, mid, 1.0)
	game.advance(0.3)


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	w.player.make_needless()
	var tent: Machine = w.machine_of(game.scenario.cast.tent)
	game.advance(5.0)
	tent.working = true
	w.ledger.player_cash += 100.0
	w.ledger.printed += 100.0
	_look(tent, 9.0)
	await _shot("1_tent", 90)
	_stand(tent.pos + tent.front * 2.0, tent.pos, 1.0)
	game.interaction.open(tent)
	await _shot("2_screen", 60)
	for role in ["runner", "bakery", "bottle_depot"]:
		(game.inventory.find_child("Slot_open_0", true, false) as Button).pressed.emit()
		await _frames(2)
		if role == "bottle_depot":
			await _shot("2b_the_table", 30)
		(game.inventory.find_child("Worker_%s" % role, true, false) as Button).pressed.emit()
		await _frames(2)
	await _shot("3_screen_three_chosen", 60)
	game.inventory.close()
	var before := w.drones.size()
	game.advance(Lodging.ARRIVE_EVERY * 3 + 5.0)
	print("now %d tents; %d came: %s" % [tent.residence.tents, w.drones.size() - before, w.drones.slice(before).map(func(d): return "%s (%s)" % [d.label, w.profession_of(d)])])
	game.interaction.open(tent)
	await _shot("4_screen_arrived", 60)
	(game.inventory.find_child("Slot_open_0", true, false) as Button).pressed.emit()
	await _shot("4b_the_table_again", 30)
	for group in Workers.GROUPS:
		(game.inventory.find_child("Group_%s" % group.id, true, false) as Button).pressed.emit()
		await _shot("4b_%s" % group.id, 15)
	game.inventory._residents.picker.close()
	(game.inventory.find_child(TentPanel.slot_name(w.lodging.housed(tent)[1].uid), true, false) as Button).pressed.emit()
	await _shot("4c_someone", 30)
	game.inventory.close()
	_look(tent, 14.0)
	await _shot("5_grown", 90)
	quit()
