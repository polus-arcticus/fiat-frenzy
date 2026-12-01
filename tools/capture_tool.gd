## The shared base of the windowed screenshot tools (tools/capture_*.gd): it opens the game (the intro skipped), takes the output
## folder from the first argument, and gives the steps every capture uses. A capture extends this and writes `_run()`:
##   extends CaptureTool
##   func _run() -> void:
##       await _frames(20)
##       _stand(Vector2(0, 10), Vector2.ZERO)
##       await _shot("1_something")
##       quit()
## What differs from the usual is set in `_configure()`: the window, whether the story's town is grown, the landing.
## (Only the tools that start somewhere else than a game, the intro, the title, a new game, the globe and the wardrobe, don't.)
class_name CaptureTool
extends SceneTree

var out_dir := "/tmp/ff3d_capture"
var window := Vector2i(1300, 750)
var game: Node
## The story's town grown through its founders before the capture starts (the stands and people most captures look at come with
## them). False: the town as found, its tent city alone.
var grown := true
## A camera of the capture's own, for looking from where the hero can't stand (`_from_camera`); made the first time.
var aerial: Camera3D = null


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://main.tscn").instantiate()
	game.skip_intro = true
	_configure()
	root.size = window
	game.grown_at_start = grown
	root.add_child(game)
	_run()


## Anything to set on the game before it is built (its landing, say). Override it.
func _configure() -> void:
	pass


## What the capture does. Override it.
func _run() -> void:
	quit()


## The argument `name=value` after the output folder, or `fallback`.
func _arg(name: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return fallback


## Lands the game on the cached tile `key`, at its middle: flat, or with `hills` on its relief.
func _land_on(key: String, hills := false) -> void:
	var middle: Array = TileKey.middle(key)
	var district := TileSource.district(key)
	game.landing = TileLanding.new(key, district, middle[0], middle[1], TileSource.landform(key, district) if hills else null)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _physics(n: int) -> void:
	for i in n:
		await physics_frame


## Waits (up to `frames`) for the greenery and trees, which come in behind the game (DressingController).
func _wait_for_dressing(frames := 600) -> void:
	var waited := 0
	while (game.dressing == null or game.dressing.node == null) and waited < frames:
		await process_frame
		waited += 1


## A tap of the input `action`.
func _press(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)


## Saves the window as `<name>.png`, after `settle` real frames (things that animate into place need a second or two).
func _shot(name: String, settle := 3) -> void:
	await _frames(settle)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out_dir, name])
	print("saved ", name)


## A place of the story's as its captures note them (metres east and south of the middle of its station:
## tools/story_tiles.gd's origin), in the story world's metres.
func _story(x: float, z: float) -> Vector2:
	var origin: Array = load("res://tools/story_tiles.gd").ORIGIN
	var ll := MapFrame.around(origin[0], origin[1], Rect2(), "story").lat_lon(Vector2(x, z))
	return StoryPlaces.at(ll[0], ll[1])


## The same, `y` metres up.
func _story3(x: float, y: float, z: float) -> Vector3:
	var p := _story(x, z)
	return Vector3(p.x, y, p.y)


## Puts the hero at `at`, looking at `look_at` (`eye` metres up).
func _stand(at: Vector2, look_at: Vector2, eye := 1.6) -> void:
	var to := look_at - at
	game.player.teleport(Vector3(at.x, 0.1, at.y), atan2(-to.x, -to.y))
	game.player.look_toward(Vector3(look_at.x, eye, look_at.y))


## Looks from the capture's own camera, at `from`, toward `at`. (The hero's again: `game.player.camera.current = true`.)
func _from_camera(from: Vector3, at: Vector3, far := 4000.0) -> void:
	if aerial == null:
		aerial = Camera3D.new()
		game.add_child(aerial)
	aerial.far = far
	aerial.look_at_from_position(from, at)
	aerial.current = true
