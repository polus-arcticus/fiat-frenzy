## Windowed screenshots of the map (M): at the start, zoomed out over the whole district, and out at Battonnstraße.
## Needs a real window and GPU.   godot --path . --script tools/capture_map.gd -- <output dir>
extends CaptureTool


func _configure() -> void:
	window = Vector2i(1400, 800)
	grown = false


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	game.sim_paused = true
	game.hud.visible = false
	game.map_screen.open()
	await _frames(5)
	await _shot("1_at_the_start")
	game.map_screen._scale = 0.36
	game.map_screen._center = Vector2(700, -200)
	await _shot("2_whole_district")
	var sage: Drone = game.scenario.cast.sage
	game.player.teleport(Vector3(sage.pos.x - 60, 0.1, sage.pos.y + 20), PI * 0.5)  # facing west, near the sage
	game.advance(0.1)
	game.map_screen._center = game.player.ground_pos()
	game.map_screen._scale = 1.4
	await _shot("3_at_battonnstrasse")
	quit(0)
