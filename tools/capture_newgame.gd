## Windowed screenshots of the menu as a player walks it: the title with no worlds, a new world on the map (two tiles chosen),
## the game it starts, then the title with the world listed, its saves, the map to add to it, and the story chosen on the map.
## The tiles should be in the cache (tools/make_tile.gd), or they are fetched from Overpass and the elevation server. It makes
## worlds: give it an XDG_DATA_HOME of its own.
##   godot --path . --script tools/capture_newgame.gd -- <out dir> [keys=16/34347/22195,16/34348/22195] [offline]
extends SceneTree

var out_dir := "/tmp/ff3d_capture"
var keys := ["16/34347/22195", "16/34348/22195"]
var offline := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	for a in args:
		if a.begins_with("keys="):
			keys = Array(a.trim_prefix("keys=").split(","))
	offline = "offline" in args  # (no map pictures asked for)
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1300, 750)
	change_scene_to_file("res://title.tscn")
	_run()


func _run() -> void:
	await _frames(30)
	var title: TitleScreen = current_scene
	await _shot("1_title_no_worlds")
	var picker := await _map(title, {})
	for key in keys:
		var m: Array = TileKey.middle(key)
		picker.choose(Vector2(m[0], m[1]))
	var first: Array = TileKey.middle(keys[0])
	picker._fly(Vector2(first[0], first[1]), picker._k_for_tile_px(160.0, first[0]))
	await _real(6.0)
	await _shot("2_new_world_two_tiles")
	picker._on_go()
	var t0 := Time.get_ticks_msec()
	var asked := 0
	while asked < keys.size() and Time.get_ticks_msec() - t0 < 120000:  # (each new tile asks where its market goes)
		await process_frame
		for site in root.get_children().filter(func(c): return c is SiteScreen and not c.is_queued_for_deletion()):
			await _frames(5)
			if asked == 0:
				await _shot("2b_found_your_market")
			asked += 1
			site.confirm()
	await _until_built()
	print("built after %d ms" % (Time.get_ticks_msec() - t0))
	await _real(6.0)
	var game := current_scene
	print("landed on: ", game.record.name, " ", game.landing.spec())
	await _shot("3_landed")
	game.saves.save("manual")
	game._to_title()
	await _frames(30)
	title = current_scene
	await _shot("4_title_with_the_world")
	var world: Dictionary = WorldStore.list()[0].world
	title._show_saves(world)
	await _frames(5)
	await _shot("5_its_saves")
	title._show_main()
	picker = await _map(title, world)
	await _real(4.0)
	await _shot("6_adding_to_it")
	picker.back.emit()
	await _frames(5)
	picker = await _map(title, {})
	picker.toggle_story()
	await _real(6.0)
	await _shot("7_the_story_chosen")
	quit()


func _map(title: TitleScreen, world: Dictionary) -> LandingScreen:
	title._show_landing(world)
	await _frames(5)
	var picker: LandingScreen = title.get_children().filter(func(c): return c is LandingScreen and not c.is_queued_for_deletion())[0]
	picker.fetcher.online = not offline
	return picker


func _until_built() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		await process_frame
		if current_scene != null and current_scene.get("is_built") == true and Launch.loading == null:
			return


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(secs: float) -> void:
	var until := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out_dir, name])
	print("saved ", name)
