## Windowed screenshots of a world of several tiles (TileBake), from the cache (tools/make_tile.gd): the whole of it from
## above, a few places where a street crosses a line between tiles, from the street and from over it, and what it costs to load
## and draw.
##   godot --path . --script tools/capture_tiles.gd -- <out dir> keys=16/x/y,16/x/y,...
extends CaptureTool

var keys: Array = []
var started := 0


func _configure() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("keys="):
			keys = Array(a.trim_prefix("keys=").split(","))
	grown = false
	started = Time.get_ticks_msec()
	game.landing = TileLanding.of_keys(keys)
	if game.landing == null:
		print("not every one of those tiles is in the cache")
		quit(1)


func _run() -> void:
	if game.landing == null or not game.landing is TileLanding:
		return  # (there is no such world: nothing to measure)
	await process_frame
	print("RESULT %d tiles: first frame after %.1f s" % [keys.size(), (Time.get_ticks_msec() - started) / 1000.0])
	await _frames(90)
	var w: World = game.world
	w.player.make_needless()
	w.clock.time = 0.3 * Clock.DAY_SECONDS
	var tiled: TileLanding = game.landing
	var all := TileKey.rect(keys[0])
	for k in keys:
		all = all.merge(TileKey.rect(k))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var from := Time.get_ticks_usec()
	for i in 200:
		await process_frame
	print("RESULT %d tiles: %.0f frames a second at the start; %.2f M triangles drawn; video memory %d MB" % [keys.size(), 200.0 / ((Time.get_ticks_usec() - from) / 1e6),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576])
	game.hud.visible = false
	await _shot("1_start", 30)
	var cam := Camera3D.new()
	cam.far = 6000.0
	game.add_child(cam)
	cam.current = true
	var mid := all.get_center()
	await _look(cam, mid, maxf(all.size.x, all.size.y) * 1.05, 0.25, "2_the_world_from_above")
	# Where streets cross the lines between the tiles: the widest few, apart from each other.
	var crossings: Array = []
	for t in tiled.tiles():
		var square := TileKey.rect(t.key)
		for r in t.district.roads:
			var pts := MapSites.pts(r.pts)
			for i in pts.size() - 1:
				var here := TileKey.parse(t.key)
				for side in [[Vector2(square.end.x, square.position.y), square.end, Vector2i(1, 0)], [Vector2(square.position.x, square.end.y), square.end, Vector2i(0, 1)]]:
					var at = Geometry2D.segment_intersects_segment(pts[i], pts[i + 1], side[0], side[1])
					var next: Vector2i = here + side[2]
					if at != null and keys.has(TileKey.key(next.x, next.y)):
						crossings.append({"at": at, "w": float(r.w), "dir": (pts[i + 1] - pts[i]).normalized()})
	crossings.sort_custom(func(a, b): return a.w > b.w or (a.w == b.w and (a.at as Vector2).distance_to(mid) < (b.at as Vector2).distance_to(mid)))
	var shown: Array = []
	for c in crossings:
		if shown.any(func(s): return (s as Vector2).distance_to(c.at) < 100.0):
			continue
		shown.append(c.at)
		var n := shown.size()
		await _look(cam, c.at, 40.0, 0.6, "3_%d_seam_from_over_it" % n)
		cam.current = false
		var from_at: Vector2 = (c.at as Vector2) - (c.dir as Vector2) * 14.0
		game.player.teleport(Ground.at(from_at, 0.1), atan2(-c.dir.x, -c.dir.y))
		game.player.look_toward(Ground.at(c.at, 0.5))
		await _shot("4_%d_seam_from_the_street" % n, 45)
		cam.current = true
		if n == 3:
			break
	print("%d places where streets cross a seam" % crossings.size())
	quit()


# A shot looking down on `at` from `height` metres, `south` of the height to the south.
func _look(cam: Camera3D, at: Vector2, height: float, south: float, called: String) -> void:
	cam.look_at_from_position(Ground.at(at + Vector2(0, height * south), height), Ground.at(at))
	await _shot(called, 20)
