## Windowed screenshots of the recycling center in the first market: the kiosk at level 1 (the sorting line does nothing), then
## at level 2 with the line drawn, a little sorted scrap on its shelf, and its screen.
##   godot --path . --script tools/capture_recycling.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	var attendant: Drone = game.scenario.cast.depot
	var line: Machine = w.machine_of(attendant)
	var depot: BottleDepot = w.bottle_depots[0]
	game.hud.visible = false
	_stand(depot.pos + depot.front * 7.0 + depot.front.orthogonal() * 3.0, depot.pos, 1.5)
	await _shot("1_level_one", 60)
	Fixtures.raise(line)
	line.input.add("scrap", 20)
	for i in 600:
		line.step(1.0)
	await _frames(30)
	await _shot("2_level_two", 60)
	game.hud.visible = true
	_stand(depot.pos + depot.front * 2.5, depot.pos, 1.2)
	await _frames(10)
	game.interaction.open(line)
	await _shot("3_its_screen", 20)
	quit(0)
