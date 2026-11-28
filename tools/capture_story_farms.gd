## Windowed screenshots of the story's farms, over the Main from the European Central Bank: the way there from above, Im
## Bärengarten from above, the post of the allotments nearest the bank from its street, the bridge, and the map.
##   godot --path . --script tools/capture_story_farms.gd -- [out dir]
extends CaptureTool

const GARDENS := Vector2(3330.0, 480.0)  # the middle of Im Bärengarten's allotments and glasshouses


func _run() -> void:
	await _frames(30)
	var w: World = game.world
	var sc: Scenario = game.scenario
	w.player.make_needless()
	w.clock.time = 0.3 * Clock.DAY_SECONDS  # (by day)
	var waited := 0
	while (game.dressing == null or game.dressing.node == null) and waited < 600:
		await process_frame
		waited += 1
	game.hud.visible = false
	var posted: Array = w.farms.filter(func(f): return (f.post as Vector2).is_finite())
	posted.sort_custom(func(a, b): return GARDENS.distance_squared_to(a.post) < GARDENS.distance_squared_to(b.post))
	var farm: Dictionary = posted[0]
	var post: Vector2 = farm.post
	var front: Vector2 = farm.front
	print("nearest the gardens' middle: %s at %s" % [OsmFarms.sign_of(farm).replace("\n", ", "), post])
	_stand(post + front * 6.0 + front.orthogonal() * 2.0, post, 1.2)
	await _shot("1_a_post", 60)
	var cam := Camera3D.new()
	cam.far = 4000.0
	game.add_child(cam)
	cam.current = true
	cam.look_at_from_position(Ground.at(GARDENS + Vector2(-40.0, 230.0), 190.0), Ground.at(GARDENS))
	await _shot("2_baerengarten", 30)
	var from: Vector2 = sc.ecb.door
	var half := from.lerp(GARDENS, 0.5)
	cam.look_at_from_position(Ground.at(half + Vector2(-100.0, 800.0), 700.0), Ground.at(half))
	await _shot("3_bank_to_gardens", 30)
	cam.current = false
	game.player.teleport(Vector3(post.x + front.x * 4.0, Ground.y(post) + 0.1, post.y + front.y * 4.0), 0.0)
	game.map_screen.open()
	await _shot("4_map", 10)
	quit()
