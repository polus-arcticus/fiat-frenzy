## Windowed screenshots of a tile's farm land (OsmFarms): the farm stand nearest the market from the street side, the rows
## from above, the map, and the stand's dealings. The tile's layers must be cached (tools/make_tile.gd); the default is across the Main from the bank,
## by Oberrad.
##   godot --path . --script tools/capture_farms.gd -- <out dir> [key=16/34354/22197]
extends CaptureTool

var key := "16/34354/22197"


func _configure() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("key="):
			key = a.trim_prefix("key=")
	var m: Array = TileKey.middle(key)
	var district := TileSource.district(key)
	game.landing = TileLanding.new(key, district, m[0], m[1], TileSource.landform(key, district))


func _run() -> void:
	await _frames(30)
	var w: World = game.world
	for f in w.farms:
		print("%s: post %s" % [OsmFarms.sign_of(f).replace("\n", ", "), f.post])
	var posted: Array = w.farms.filter(func(f): return (f.post as Vector2).is_finite())
	if posted.is_empty():
		print("no farm with a post on this tile")
		quit()
		return
	w.player.make_needless()
	game.hud.visible = false
	var stalls: Array = w.machines.filter(func(m): return Catalog.machine(m.kind).by_area)
	stalls.sort_custom(func(a, b): return game.landing.market.distance_to(a.pos) < game.landing.market.distance_to(b.pos))
	for m in stalls:
		print("stand: %s, %d plots, %.1f a minute, %d m from the market" % [m.display_name(), m.plots, m.rate_per_min, game.landing.market.distance_to(m.pos)])
	var farm: Dictionary = posted[0]
	if not stalls.is_empty():  # (the stand nearest the market)
		farm = posted.filter(func(f): return f.post == stalls[0].pos)[0]
	var post: Vector2 = farm.post
	var front: Vector2 = farm.front
	_stand(post + front * 5.5 + front.orthogonal() * 2.0, post, 1.2)
	await _shot("1_stand", 60)
	var cam := Camera3D.new()
	cam.far = 3000.0
	game.add_child(cam)
	cam.look_at_from_position(Ground.at(post + front * 60.0, 70.0), Ground.at(post - front * 40.0))
	cam.current = true
	await _shot("2_from_above", 20)
	cam.current = false
	game.player.teleport(Vector3(post.x + front.x * 4.0, Ground.y(post) + 0.1, post.y + front.y * 4.0), 0.0)
	game.map_screen.open()
	await _shot("3_map", 10)
	game.map_screen.close()
	if not stalls.is_empty():
		game.hud.visible = true
		await _frames(5)
		game.inventory.open(w, stalls[0])
		await _shot("4_dealings", 10)
	quit()
