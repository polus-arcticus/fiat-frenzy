## Windowed screenshots of the money gun: each of the guns that work, in hand and firing, what a contract would buy, and an
## investment contract in flight. Needs a real window and GPU.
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
	for id in ["gun_pistol", "gun_smg", "gun_shotgun"]:
		w.gun_tree.unlock(id)
		w.gun_tree.held = id
		game.gun.step(false, 0.1)
		await create_timer(0.6).timeout
		await _shot("%s_idle" % id)
		await _hold(0.5)
		await _shot("%s_firing" % id)
		await create_timer(2.0).timeout
	game.hud.show_target(baker, w)
	game.hud.show_offer(w.gun.offer(baker))
	await _shot("4_the_offer")
	game.gun.step(false, 1.0)
	game.gun.step(false, 0.016, true)
	game.gun.step(false, 0.016)
	game.hud.show_offer({})
	await create_timer(0.12).timeout
	await _shot("6_contract_in_flight")
	await create_timer(0.7).timeout
	await _shot("7_after_the_hit")
	quit(0)
