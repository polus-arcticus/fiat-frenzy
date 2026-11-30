## Windowed screenshots of the money gun: idle, mid mode-switch, what a contract would buy, and an investment
## contract in flight. Needs a real window and GPU.
##   godot --path . --script tools/capture_gun.gd -- <output dir>
extends CaptureTool


func _configure() -> void:
	window = Vector2i(1100, 650)


## Holds the trigger for `seconds` of real time, stepping the gun each frame.
func _hold(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		var dt := 1.0 / 60.0
		game.gun.step(true, dt)
		t += dt
		await process_frame


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	var sc: Scenario = game.scenario
	var baker: Drone = sc.cast.bakery
	w.machine_of(baker).working = true
	game.sim_paused = true
	game.gun.set_process(false)  # this script holds the trigger itself; there is no real mouse here
	game.player.teleport(Vector3(sc.start.x, 0.1, sc.start.y), sc.start_yaw)  # in the street, the market ahead
	game.player.look_toward(Vector3(baker.pos.x, 1.2, baker.pos.y))
	game.hud.show_target(null, w)
	await _frames(30)
	await _shot("1_gift_idle")
	game.gun.cycle_mode(1)
	await create_timer(0.12).timeout
	await _shot("2_toggle_mid_roll")
	await create_timer(0.5).timeout
	await _shot("3_invest_idle")
	game.hud.show_target(baker, w)
	game.hud.show_offer(w.gun.offer(baker))
	await _shot("4_the_offer")
	game.gun.step(true, 0.016)
	game.gun.step(false, 0.016)
	game.hud.show_offer({})
	await create_timer(0.12).timeout
	await _shot("6_contract_in_flight")
	await create_timer(0.7).timeout
	await _shot("7_after_the_hit")
	quit(0)
