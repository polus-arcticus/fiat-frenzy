## Windowed screenshots of the third-person view: standing, walking, aiming at someone, and with a wall behind (the arm
## pulls in). Needs a real window and GPU.
##   godot --path . --script tools/capture_view.gd -- <output dir>
extends CaptureTool


func _configure() -> void:
	window = Vector2i(1200, 700)


func _run() -> void:
	await _frames(20)
	var sc: Scenario = game.scenario
	var p: PlayerController = game.player
	game.sim_paused = true
	p.teleport(Vector3(sc.start.x, 0.1, sc.start.y), 0.0)
	var seller: Drone = sc.cast.bakery
	p.look_toward(Vector3(seller.pos.x, 1.4, seller.pos.y))
	p.set_third_person(true)
	await _shot("1_standing", 40)
	Input.action_press("move_forward")
	await _shot("2_walking", 45)
	Input.action_release("move_forward")
	await _frames(20)
	# the camera behind them against a wall: stand with their back to a building
	var door: Vector2 = sc.bike_shop.door
	var out: Vector2 = sc.bike_shop.out
	var at: Vector2 = door + out * 2.0 + (sc.bike_shop.along as Vector2) * 5.0
	p.teleport(Vector3(at.x, 0.1, at.y), atan2(out.x, out.y))  # facing out: the wall behind them
	p.level_gaze()
	await _shot("3_back_to_a_wall", 50)
	p.set_third_person(false)
	await _shot("4_first_person_again", 30)
	quit(0)
