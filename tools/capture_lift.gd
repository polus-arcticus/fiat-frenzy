## Windowed screenshots of the bank's lift in the plaza and the instrument room upstairs. Needs a window.
##   godot --path . --script tools/capture_lift.gd -- <output dir>
extends CaptureTool


func _configure() -> void:
	window = Vector2i(1200, 700)
	grown = false


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	game.gun.set_enabled(false)
	await game.dev_stages.go("lift")
	game.sim.speed = 1.0
	var lift := w.cast.lift
	_stand(lift.pos + lift.normal * 6.0, lift.pos, 1.5)
	await _shot("1_lift_plaza", 10)
	await game.dev_stages.go("room")
	var room: Dictionary = game.scenario.lift
	var c: Vector2 = room.centre
	game.player.teleport(Vector3(c.x + 3.0, 0.1, c.y + 5.0), 0.0)
	game.player.look_toward(Vector3(c.x, 1.3, c.y - 4.0))
	await _shot("2_room_toward_bench", 10)
	game.player.look_toward(Vector3(c.x, 1.5, c.y + 7.0))
	await _shot("3_room_toward_lift", 5)
	quit()
