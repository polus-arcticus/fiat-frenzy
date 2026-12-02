## Windowed screenshots of the electronics bench in the first market (Catalog "electronics_bench"): the stall and its keeper, its
## screen, then at level 2 and 3 (the chip and phone workshops).
##   godot --path . --script tools/capture_electronics.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	var bench: Machine = w.machine_of(game.scenario.cast.electronics)
	bench.working = true
	game.hud.visible = false
	_stand(bench.pos + bench.front * 6.0, bench.pos, 1.5)
	await _shot("1_the_bench", 60)
	game.hud.visible = true
	_stand(bench.pos + bench.front * 2.0, bench.pos, 1.2)
	await _frames(10)
	game.interaction.open(bench)
	await _shot("2_its_screen", 20)
	game.interaction.screen.close()
	game.hud.visible = false
	for level in [2, 3]:
		Fixtures.raise(bench, level)
		await _frames(30)
		_stand(bench.pos + bench.front * 6.0, bench.pos, 1.5)
		await _shot("%d_level_%d" % [level + 1, level], 60)
	quit(0)
