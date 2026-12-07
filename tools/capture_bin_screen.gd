## Windowed screenshots of a bin opened like a chest, a tap, and a stand with water in the bag (the hero hauling it): the right
## panel and the bag's hints, as the hero sees them.
##   godot --path . --script tools/capture_bin_screen.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	w.player.make_needless()
	w.clock.time = 0.3 * Clock.DAY_SECONDS
	var bin: WasteBin = null
	var tap: WasteBin = null
	for b in w.bins:
		if b.zone == w.player.zone:
			if b.kind == "recycling" and bin == null:
				bin = b
			if b.kind == "fountain" and tap == null:
				tap = b
	bin.output.add("recyclables", 14)
	w.player.carry.add("recyclables", 3)
	w.player.carry.add("water", 12)
	_stand(bin.pos + Vector2(1.5, 0.0), bin.pos)
	game.advance(0.3)
	game.interaction.open_bin(bin)
	await _shot("1_bin_open", 6)
	game.interaction.screen.close()
	_stand(tap.pos + Vector2(1.5, 0.0), tap.pos)
	game.advance(0.3)
	game.interaction.open_bin(tap)
	await _shot("2_tap_open", 6)
	game.interaction.screen.close()
	var stand: Machine = null
	for m in w.machines:
		if m.kind == "water_stand" and m.zone == w.player.zone:
			stand = m
	stand.working = true
	_stand(stand.pos + stand.front * 2.5, stand.pos)
	game.advance(0.3)
	game.interaction.open(stand)
	await _shot("3_stand_with_water", 6)
	quit()
