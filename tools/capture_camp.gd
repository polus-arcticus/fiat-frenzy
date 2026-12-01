## Windowed screenshots of the homeless camp in the first market (see Camp): the camp and its pile of scrap; its screen (E);
## then, its keeper at level 2, the switch to bikes, pressed.
##   godot --path . --script tools/capture_camp.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	var camp: Machine = w.machine_of(game.scenario.cast.camp)
	game.advance(5.0)
	var pile: WasteBin = w.bins.filter(func(b): return b.kind == "garbage")[0]
	print("the camp: %s, %d boards, %d scrap; the pile %d" % [camp.display_name(), camp.stock(), camp.input.count("scrap"), pile.output.count("scrap")])
	print("pile %.1f m from the camp; camp front %s" % [pile.pos.distance_to(camp.pos), camp.front])
	var mid := (camp.pos + pile.pos) * 0.5
	_stand(mid + camp.front * 7.0, mid, 0.8)
	await _shot("1_camp", 90)
	_stand(camp.pos + camp.front * 2.0, camp.pos, 1.0)
	game.interaction.open(camp)
	await _shot("2_screen", 30)
	game.interaction.screen.close()
	camp.working = true  # (it starts wrecked)
	game.interaction.open(camp)
	await _shot("2b_level_one", 30)
	game.interaction.screen.close()
	w.levels.give(w.drone(camp.owner), 100.0)
	game.advance(1.0)
	camp.input.counts["scrap"] = camp.input.caps.scrap
	game.advance(1.0)
	game.upgrades.talk(game.scenario.cast.camp)
	await _shot("2c_what_to_build", 20)
	(game.upgrades.screen.find_child("Take_open_old_bike", true, false) as Button).pressed.emit()
	camp.make("old_skateboard")
	game.interaction.open(camp)
	await _shot("3_level_two", 30)
	var button: Button = game.interaction.screen.find_child("Make_old_bike", true, false)
	button.pressed.emit()
	print("after pressing the switch it makes: %s, for sale %s" % [camp.item, camp.for_sale()])
	await _shot("4_set_to_bikes", 30)
	game.interaction.screen.close()
	camp.input.add("scrap", camp.recipe.scrap)
	camp.craft()
	game.advance(1.0)
	_stand(mid + camp.front * 7.0, mid, 0.8)
	await _shot("5_making_bikes", 90)
	quit()
