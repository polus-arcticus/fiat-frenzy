## Windowed screenshots of the first market's tent city (see Lodging): the tent city as found; its screen (E), with a button for
## each worker; tents put up for three of them; and who came.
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
		(game.inventory.find_child("Worker_%s" % role, true, false) as Button).pressed.emit()
		await _frames(2)
	await _shot("3_screen_three_chosen", 60)
	game.inventory.close()
	var before := w.drones.size()
	game.advance(Lodging.ARRIVE_EVERY * 3 + 5.0)
	print("now %d tents; %d came: %s" % [tent.residence.tents, w.drones.size() - before, w.drones.slice(before).map(func(d): return "%s (%s)" % [d.label, w.profession_of(d)])])
	game.interaction.open(tent)
	await _shot("4_screen_arrived", 60)
	game.inventory.close()
	_look(tent, 14.0)
	await _shot("5_grown", 90)
	quit()
