## Windowed screenshots of a world of several tiles joined up (TileLanding), from the cache (tools/make_tile.gd): its
## transit lines and a car of each, a ride, which tiles run in full, and the whole of it on the map screen.
##   godot --path . --script tools/capture_join.gd -- <out dir> --tiles=16/x/y,16/x/y,...
extends CaptureTool


func _configure() -> void:
	grown = false


func _run() -> void:
	await _frames(90)
	var w: World = game.world
	var tiled := game.landing as TileLanding
	if tiled == null:
		print("not a world of tiles")
		quit(1)
		return
	w.player.make_needless()
	w.clock.time = 0.3 * Clock.DAY_SECONDS
	for v in w.vehicles:
		print("RESULT line %s (%s): %.0f m, %d stops: %s" % [v.name, v.kind, v.line.length, v.line.stops.size(), ", ".join(v.line.stops.map(func(s): return s.name))])
	print("RESULT in full: %d of %d tiles" % [w.zones.active.size() if not w.zones.active.is_empty() else tiled.places.size(), tiled.places.size()])
	var cam := Camera3D.new()
	cam.far = 4000.0
	game.add_child(cam)
	var n := 0
	for v in w.vehicles:
		n += 1
		game.hud.visible = false
		cam.current = true
		cam.look_at_from_position(Ground.at(v.pos + Vector2(14, 26), 22.0), Ground.at(v.pos))
		await _shot("%d_a_car_%s" % [n, v.kind], 30)
		cam.current = false
		game.hud.visible = true
		if n == 2:
			break
	if not w.vehicles.is_empty():
		var v: Vehicle = w.vehicles[0]
		var view: VehicleView = game.hub.line_views[0]
		game.player.teleport(Ground.at(v.pos + Vector2(6, 0), 0.1), 0.0)
		view.door_toward(game.player.global_position)
		var door := view.kerb_point()
		game.player.teleport(Vector3(door.x, door.y + 0.1, door.z), 0.0)
		game.player.look_toward(Ground.at(v.pos, 1.2))
		game.player.controls_enabled = true
		await _frames(30)
		print("RESULT at the door: '%s'" % game.hub.prompt())
		await _shot("3_at_the_door", 10)
		var from := v.pos
		var furthest := v.line.stops.size() - 1 if v.stop < v.line.stops.size() / 2 else 0
		var tiles_seen := {}
		var legs := 0
		game.rides.fast = true
		while legs < 6 and v.stop != furthest and game.hub.prompt() != "":  # (boarding stop by stop, as the hero does)
			await game.hub.board()
			tiles_seen[w.player.zone] = true
			legs += 1
			var kerb := view.kerb_point()
			game.player.teleport(Vector3(kerb.x, kerb.y + 0.1, kerb.z), 0.0)
			await _frames(5)
		game.rides.fast = false
		print("RESULT ridden %d legs to %s: %.0f m away; the hero was on %s; in full now %s" % [legs, v.line.stops[v.stop].name, from.distance_to(v.pos), tiles_seen.keys(), w.zones.active])
	game.map_screen.open()
	await _shot("4_map", 15)
	game.map_screen._scale *= 0.45
	game.map_screen._root.queue_redraw()
	await _shot("5_map_zoomed_out", 15)
	quit()
