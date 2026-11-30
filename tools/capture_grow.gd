## Windowed screenshots of a world growing: run once to start a world on a tile and save it, then again to load it with a tile
## added (the game's own --load and --add), both from the cache (tools/make_tile.gd). Writes the save slot "grow": give it a
## XDG_DATA_HOME of its own.
##   godot --path . --script tools/capture_grow.gd -- <out dir> --tiles=16/x/y
##   godot --path . --script tools/capture_grow.gd -- <out dir> --load=grow --add=16/x/y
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
	var added := Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--add="))
	var called := "2_added" if added else "1_new"
	var place := tiled.newest()
	var hero: Vector2 = game.player.ground_pos()
	print("RESULT %s: %d tiles; people %d, bins %d (%s); the hero %.0f m from the newest tile's keeper; %s" % [called, tiled.places.size(), w.drones.size(), w.bins.size(),
		", ".join(tiled.places.map(func(p): return "%s: %d" % [p.key, w.zones.bins_in(p.key).size()])),
		hero.distance_to(w.zones.machines_in(place.key)[0].pos),
		", ".join(tiled.places.map(func(p): return "passersby %.2f" % w.passersby.busy[p.key]))])
	await _shot(called + "_at_the_spawn", 30)
	var cam := Camera3D.new()
	cam.far = 3000.0
	game.add_child(cam)
	game.hud.visible = false
	cam.current = true
	cam.look_at_from_position(Ground.at(hero + Vector2(0, 45), 60.0), Ground.at(hero))
	await _shot(called + "_from_above", 30)
	cam.current = false
	game.hud.visible = true
	game.map_screen.open()
	await _shot(called + "_map", 10)
	game.map_screen.close()
	if not added:
		game.saves.save("grow")
	quit()
