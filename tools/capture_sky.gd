## Windowed screenshots of the sky at dawn, morning, noon, dusk and night. Needs a real window and GPU.
##   godot --path . --script tools/capture_sky.gd -- <output dir>
extends CaptureTool


func _configure() -> void:
	window = Vector2i(1200, 700)
	grown = false


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	var sc: Scenario = game.scenario
	var p: PlayerController = game.player
	game.sim_paused = true
	game.gun.set_enabled(false)
	game.hud.visible = false
	p.camera.far = 900.0
	var dir: Vector2 = sc.street_dir()
	p.teleport(Vector3(sc.start.x, 0.1, sc.start.y), atan2(-dir.x, -dir.y))
	p.look_toward(Vector3(sc.start.x + dir.x * 50.0, 22.0, sc.start.y + dir.y * 50.0))
	for pair in [["1_dawn", 0.033], ["2_morning", 0.2], ["3_noon", 0.5], ["4_dusk", 0.585], ["5_night", 0.9]]:
		w.clock.time = float(pair[1]) * Clock.DAY_SECONDS
		await _shot(pair[0], 6)
	quit(0)
