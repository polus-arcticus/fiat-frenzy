## Windowed screenshots of the night (DayNight, LampLights, FlashlightController): the same spots with the flashlight off
## and on, and the frame rate at the lamp-lit spot with the lamps' real lights and without them.
##   godot --path . --script tools/capture_night.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(30)
	var w: World = game.world
	game.sim_paused = true
	w.gun_owned = true
	game.gun.set_enabled(true)
	game.hud.visible = true
	w.loadout.receive(FlashlightController.ITEM)
	w.clock.time = (Clock.NIGHT_FROM + 0.15) * Clock.DAY_SECONDS

	var tents: Machine = w.machines.filter(func(m): return m.shelter != null)[0]
	var person: Drone = w.drones.filter(func(d): return d.stand != "" and d.pos.distance_to(tents.pos) < 80.0)[0]
	var lamp := _nearest_lamp(tents.pos)
	print("lamps within 40 m of the tent city: %d, within 100 m: %d" % [_lamps_within(tents.pos, 40.0), _lamps_within(tents.pos, 100.0)])
	var spots := {
		"town": [tents.pos + Vector2(14.0, 10.0), tents.pos, 2.0],
		"street": [lamp + Vector2(11.0, 3.0), lamp, 2.4],
		"person": [person.pos + Vector2(3.5, 2.0), person.pos, 1.2],
	}
	for pass_name in ["1_off", "2_on"]:
		game.flashlight_controller.switch(pass_name == "2_on")
		for spot in spots:
			var s: Array = spots[spot]
			_stand(s[0], s[1], s[2])
			await _shot("%s_%s" % [pass_name, spot], 60)
	game.player.set_third_person(true)
	_stand(spots.street[0], spots.street[1], 0.2)  # (open pavement, looking a little down)
	await _shot("3_third_person", 60)
	game.player.set_third_person(false)
	_stand(spots.street[0], spots.street[1], 1.6)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var lamps: LampLights = game.sky.find_children("*", "LampLights", false, false)[0]
	for with_lamps in [true, false, true, false]:
		lamps.process_mode = Node.PROCESS_MODE_INHERIT if with_lamps else Node.PROCESS_MODE_DISABLED
		for light in lamps.get_children():
			(light as Light3D).light_cull_mask = 0xFFFFF if with_lamps else 0
			(light as Light3D).shadow_enabled = with_lamps and light.get_index() < LampLights.SHADOWED
		await _frames(60)
		var from := Time.get_ticks_usec()
		await _frames(300)
		print("lamp lights %s: %.1f ms a frame" % ["on " if with_lamps else "off", (Time.get_ticks_usec() - from) / 300000.0])
	quit()


# Where the lamp nearest `at` stands.
func _nearest_lamp(at: Vector2) -> Vector2:
	var best := Vector2(INF, INF)
	for spot: Vector2 in _lamp_spots():
		if spot.distance_to(at) < best.distance_to(at):
			best = spot
	return best


func _lamps_within(at: Vector2, metres: float) -> int:
	return _lamp_spots().filter(func(s): return s.distance_to(at) <= metres).size()


func _lamp_spots() -> Array:
	var out: Array = []
	for node in get_nodes_in_group("lamp_heads"):
		var many := node as MultiMeshInstance3D
		for i in many.multimesh.instance_count:
			var head := many.global_transform * (many.multimesh.get_instance_transform(i) * StreetThingsBuilder.LAMP_HEAD)
			out.append(Vector2(head.x, head.z))
	return out
