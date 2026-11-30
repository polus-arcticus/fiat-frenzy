## Windowed screenshots of a tile's street detail: furniture (StreetThings) by day and by night (the lamps lit), the roofs
## and colours the map gives (OsmImport._looks) from above. The tile's land must be cached (tools/make_tile.gd).
##   godot --path . --script tools/capture_furniture.gd -- <out dir> [key=16/34347/22195]
extends CaptureTool

var key := "16/34347/22195"


func _configure() -> void:
	key = _arg("key", key)
	if "story" in OS.get_cmdline_user_args():  # (the story's Frankfurt: lamps put up along its streets, nothing mapped)
		key = ""
		return
	_land_on(key)


func _run() -> void:
	await _frames(20)
	var things := StreetThings.of(game.landing.district, game.world.kerbs, key)
	for want in ["tram_stop", "bus_stop", "traffic_light", "bike_stand", "lamp"]:
		var t: Array = things.things.filter(func(x): return x.kind == want)
		t.sort_custom(func(a, b): return a.at.distance_to(game.landing.start) < b.at.distance_to(game.landing.start))
		if t.is_empty():
			continue
		var at: Vector2 = t[0].at
		var facing := Vector2(-sin(float(t[0].yaw)), -cos(float(t[0].yaw)))  # (toward the road)
		var from := at + facing * 9.0 + facing.orthogonal() * 6.0
		_from_camera(Vector3(from.x, 1.7, from.y), Vector3(at.x, 1.2, at.y))
		await _shot("1_%s_day" % want, 10)
		game.world.clock.time = 0.65 * Clock.DAY_SECONDS
		await _frames(20)
		_from_camera(Vector3(from.x, 1.7, from.y), Vector3(at.x, 1.2, at.y))
		await _shot("2_%s_night" % want, 10)
		game.world.clock.time = 0.15 * Clock.DAY_SECONDS
		await _frames(10)
		break
	# the roofs and colours, from above
	var roofed: Array = game.landing.district.buildings.filter(func(b): return b.has("roof"))
	if not roofed.is_empty():
		var pts := MapSites.pts(roofed[0].poly)
		var c := Vector2.ZERO
		for p in pts:
			c += p
		c /= pts.size()
		_from_camera(Vector3(c.x + 45, 55, c.y + 60), Vector3(c.x, 10, c.y))
		await _shot("3_roofs", 10)
	quit()
