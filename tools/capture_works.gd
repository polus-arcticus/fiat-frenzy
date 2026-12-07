## Windowed screenshots of the first-level stands' works (StandWorks) on the station forecourt, each part stocked and at work.
##   godot --path . --script tools/capture_works.gd -- <output dir>
extends CaptureTool

var _holder: Node3D


func _configure() -> void:
	grown = false


func _run() -> void:
	await _frames(30)
	game.sim_paused = true
	game.gun.set_enabled(false)
	game.hud.visible = false
	var out := StoryPlaces.STATION_FACES.normalized()
	var middle := StoryPlaces.STATION_ENTRANCE + out * 38.0
	for shot in StandWorks.LOOKS + ["water_stand:lemonade", "thrift_stall:coat"]:
		var kind: String = shot.get_slice(":", 0)
		if _holder != null:
			_holder.queue_free()
		var m := Machine.new(kind, "", middle, true, false)
		m.front = out  # (so what is placed by its front, the bench's port and pedals, stands where it would)
		if ":" in shot:
			Fixtures.raise(m)
			m.make(shot.get_slice(":", 1))
		m.input.counts.clear()
		for raw in m.recipe:
			m.input.add(raw, int(m.recipe[raw]) * 3)
		m.output.add(m.item, maxi(1, m.capacity() * 2 / 3))
		var view := MachineView.new().setup(m, game.world, atan2(-out.x, -out.y))
		view.position = Ground.at(middle)
		view._board.visible = false
		_holder = view
		game.add_child(view)
		_from_camera(Ground.at(middle + out * 6.4) + Vector3(0, 2.0, 0), Ground.at(middle) + Vector3(0, 1.1, 0))
		await _shot("works_" + shot.replace(":", "_"), 90)
	quit()
