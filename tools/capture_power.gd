## Windowed screenshots of power (SolarPanel, Crafting, Phone.banks): a solar panel in the street by day and after dark, and the
## bag with the craft row, before and after the parts are in it.
##   godot --path . --script tools/capture_power.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	w.player.make_needless()
	game.advance(2.0)
	var tent: Machine = w.machine_of(game.scenario.cast.tent)
	var at := tent.pos + tent.front * 8.0
	var panel := w.add_panel(at, tent.front, w.player.zone)
	w.arrivals.append(panel)
	game.advance(0.5)
	_stand(at + tent.front * 4.0 + tent.front.orthogonal() * 1.5, at, 1.1)
	await _shot("1_panel_day", 60)
	w.clock.time = (Clock.NIGHT_FROM + 0.05) * Clock.DAY_SECONDS
	await _shot("2_panel_night", 60)
	w.clock.time = 0.1 * Clock.DAY_SECONDS
	w.player.carry.add("battery", 1)
	game.interaction.open_player()
	await _shot("3_bag_missing", 30)
	w.player.carry.add("battery", 1)
	w.player.carry.add("solar_panel", 1)
	game.interaction.screen.refresh()
	await _shot("4_bag_ready", 30)
	game.interaction.screen.craft_requested.emit(Phone.BANK)
	await _shot("5_bag_made", 30)
	var dealer := w.add_stall("electronics_bench", at + tent.front.orthogonal() * 9.0, tent.front)
	w.arrivals.append(w.machine_of(dealer))
	w.arrivals.append(dealer)
	game.interaction.screen.close()
	game.advance(0.5)
	var bench := w.machine_of(dealer)
	w.loadout.receive(Phone.ITEM)
	w.loadout.receive("old_bike")
	w.player.pos = bench.pedal_pos() + tent.front * 0.8
	_stand(bench.pedal_pos() + tent.front * 2.2 + tent.front.orthogonal() * 1.0, bench.pedal_pos(), 1.0)
	await _shot("6_pedal_machine", 60)
	w.player.pos = bench.pedal_pos()
	w.phone.start_pedalling()
	await _shot("7_pedalling", 40)
	quit()
