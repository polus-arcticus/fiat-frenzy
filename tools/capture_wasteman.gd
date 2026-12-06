## Windowed screenshots of the wasteman (Areas, MachineView._spruce): his compost toilet close to, the flowers and petals over
## his area from further off, and the same after the toilet is wrecked.
##   godot --path . --script tools/capture_wasteman.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	w.player.make_needless()
	game.advance(2.0)
	var tent: Machine = w.machine_of(game.scenario.cast.tent)
	var at := tent.pos + tent.front * 12.0
	var keeper := w.add_stall("compost_toilet", at, tent.front, 5.0)
	w.arrivals.append(w.machine_of(keeper))
	w.arrivals.append(keeper)
	keeper.aloof = true  # (stands for the picture)
	game.advance(1.0)
	var toilet := w.machine_of(keeper)
	_stand(at + tent.front * 4.5 + tent.front.orthogonal() * 1.5, at, 1.3)
	await _shot("1_toilet", 90)
	_stand(at + tent.front * 14.0 + tent.front.orthogonal() * 6.0, at, 2.2)
	await _shot("2_area", 120)
	toilet.working = false
	await _shot("3_wrecked", 60)
	quit()
