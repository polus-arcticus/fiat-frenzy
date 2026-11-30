## Windowed screenshots of the gold glow on people who need help, and the HUD with several goals open together.
##   godot --path . --script tools/capture_aura.gd -- <output dir>
extends CaptureTool


func _configure() -> void:
	window = Vector2i(1200, 700)


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	var cast: Dictionary = game.scenario.cast
	game.sim_paused = true
	var seller: Drone = cast.lemonade
	_stand(seller.pos + Vector2(-1.5, -9.0), seller.pos, 1.4)
	await _frames(10)
	await _shot("1_the_market_glows")
	# fund the baker: his glow goes out, and the feed says what happened
	w.machine_of(cast.bakery).working = true
	await _frames(10)
	await _shot("2_the_baker_is_funded")
	quit(0)
