## Windowed screenshots of the story's Frankfurt with its land (StoryGround.load_district): from the hero's eyes where the story
## begins, from above the park nearest the start, and from above the European Central Bank on the Main.
##   godot --path . --script tools/capture_story_land.gd -- <output dir>
extends CaptureTool


func _configure() -> void:
	grown = false


func _run() -> void:
	await _physics(20)
	var w: World = game.world
	var sc: Scenario = game.scenario
	w.player.make_needless()
	w.clock.time = 0.3 * Clock.DAY_SECONDS  # (by day)
	await _wait_for_dressing()
	print("dressed: %s" % (game.dressing != null and game.dressing.node != null))
	game.hud.visible = false
	# the hero's eyes, down Kaiserstraße
	await _shot("1_start")
	# above the nearest park
	var best: Dictionary = {}
	var gap := INF
	for a in sc.district.green.areas:
		if a.kind != "green":
			continue
		var c := Vector2.ZERO
		for q in a.poly:
			c += q
		c /= a.poly.size()
		if c.distance_to(sc.start) < gap and a.poly.size() > 6:
			gap = c.distance_to(sc.start)
			best = {"at": c}
	var park: Vector2 = best.at
	_from_camera(Vector3(park.x, 55.0, park.y + 45.0), Vector3(park.x, 0, park.y))
	await _shot("2_nearest_park_%.0f_m_off" % gap)
	_from_camera(Vector3(park.x + 8.0, 6.0, park.y + 22.0), Vector3(park.x, 2.0, park.y))
	await _shot("3_in_the_park")
	# above the bank and the river
	var door: Vector2 = sc.ecb.door
	_from_camera(Vector3(door.x, 160.0, door.y - 120.0), Vector3(door.x, 0, door.y + 60.0))
	await _shot("4_the_bank_and_the_main")
	quit()
