## Windowed screenshots of the landmarks: the ECB (towers and market hall), the Paulskirche, the Kaiserdom and the
## Einheitsdenkmal, each from a distance and close up. Needs a real window and GPU.
##   godot --path . --script tools/capture_landmarks.gd -- <output dir>
extends CaptureTool


func _configure() -> void:
	window = Vector2i(1200, 700)
	grown = false


## The hero's eyes put at `from`, looking at `at`.
func _view(name: String, from: Vector3, at: Vector3) -> void:
	var to := Vector2(at.x - from.x, at.z - from.z)
	game.player.teleport(Vector3(from.x, from.y - 1.6, from.z), atan2(-to.x, -to.y))
	game.player.look_toward(at)
	await _shot(name, 4)


func _run() -> void:
	await _frames(20)
	game.sim_paused = true
	game.gun.set_enabled(false)
	game.hud.visible = false
	game.player.camera.far = 2500.0
	# the ECB: from the gate on the street, then from the south
	var gate: Vector2 = game.scenario.ecb_stop.doorman
	await _view("ecb_from_the_gate", Vector3(gate.x, 2.0, gate.y), _story3(2455, 90, -30))
	await _view("ecb_from_afar", _story3(2300, 30.0, 150), _story3(2455, 80, -40))
	await _view("ecb_hall", _story3(2440, 12.0, 100), _story3(2440, 15, -110))
	# the Paulskirche and the Einheitsdenkmal, the Dom
	await _view("paulskirche", _story3(790, 22.0, -380), _story3(853, 14, -284))
	await _view("einheitsdenkmal", _story3(868, 3.0, -240), _story3(885, 2.5, -257))
	await _view("roemerberg_ostzeile", _story3(930, 2.4, -170), _story3(990, 8, -200))
	await _view("roemerberg_roemer", _story3(975, 2.4, -205), _story3(915, 9, -205))
	await _view("roemerberg_wide", _story3(945, 35.0, -90), _story3(955, 6, -200))
	await _view("justitia", _story3(946, 3.0, -190), _story3(955, 3.2, -198))
	await _view("dom", _story3(1100, 25.0, -150), _story3(1181, 30, -226))
	await _view("dom_close", _story3(1130, 6.0, -300), _story3(1170, 30, -240))
	# the Hauptbahnhof: the reception building from the square, and the halls from above the platforms
	await _view("hbf_front", _story3(-250, 8.0, 260), _story3(-330, 18, 235))
	await _view("hbf_forecourt", _story3(-240, 2.0, 130), _story3(-345, 16, 120))
	await _view("hbf_forecourt_wide", _story3(-200, 25.0, 100), _story3(-380, 14, 130))
	await _view("hbf_halls", _story3(-250, 70.0, 150), _story3(-450, 10, 200))
	await _view("hbf_side", _story3(-380, 40.0, 420), _story3(-450, 10, 250))
	quit(0)
