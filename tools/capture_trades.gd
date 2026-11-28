## Windowed screenshots of the first market's three stands: at level 1 (repaired), with level 2 paid for and its materials
## part in, and at level 2 (see Levels).
##   godot --path . --script tools/capture_trades.gd -- <output dir>
extends CaptureTool


## Stands the hero in the street in front of the stands, looking at them.
func _look(stands: Array) -> void:
	var mid := Vector2.ZERO
	for m in stands:
		mid += m.pos / stands.size()
	var spot: Vector2 = mid + (stands[0].front as Vector2) * 9.0
	_stand(spot, mid)
	game.advance(0.3)


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	w.player.make_needless()
	var cast: Dictionary = game.scenario.cast
	var stands: Array = ["bakery", "lemonade", "tent"].map(func(k): return w.machine_of(cast[k]))
	for m in stands:
		w.gun.gift(w.drone(m.owner), m.repair_cost + Drone.RESERVE + 5.0)
	game.advance(30.0)  # (they walk round and repair)
	_look(stands)
	await _shot("1_level_one", 120)  # (real frames: a stand that was repaired takes a second to stand up)
	for m in stands:
		w.gun.gift(w.drone(m.owner), w.levels.savings_needed(w.drone(m.owner)))
	game.advance(1.0)
	for m in stands:
		for item in m.materials_wanted():
			m.input.add(item, int(m.materials_wanted()[item]) / 2)
	_stand(stands[0].pos + stands[0].front * 2.0, stands[0].pos, 1.0)
	game.interaction.open(stands[0])
	await _shot("2_ordered_screen", 30)
	game.interaction.screen.close()
	for m in stands:
		m.input.counts[m.materials_wanted().keys()[0]] = m.input.caps[m.materials_wanted().keys()[0]]
	game.advance(1.0)
	print("now: %s" % [stands.map(func(m): return "%s, level %d" % [m.display_name(), m.level])])
	_look(stands)
	await _shot("3_level_two", 120)
	_stand(stands[0].pos + stands[0].front * 2.0, stands[0].pos, 1.0)
	game.interaction.open(stands[0])
	await _shot("4_level_two_screen", 30)
	game.interaction.screen.close()
	quit()
