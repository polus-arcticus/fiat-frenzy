## Windowed screenshots of the town's people as they are dressed (Outfits), standing in a row: the workers, the passersby
## (every variant), and each way of walking (Gaits) frozen at points through a stride beside the models' own. Needs a window.
##   godot --path . --script tools/capture_wardrobe.gd -- <output dir>
extends SceneTree

var out_dir := "/tmp/ff3d_wardrobe"
var _stage: Node3D
var _camera: Camera3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 600)
	_run()


func _run() -> void:
	await process_frame
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.5, 0.0)
	root.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(0.8, 0.82, 0.86)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.85, 0.84, 0.9)
	air.environment.ambient_light_energy = 0.7
	root.add_child(air)
	var workers: Array = ["builder", "bakery", "lemonade", "thrift", "camp", "tent", "farmer", "runner", "attendant", "medic"]
	await _row("1_workers", workers.map(func(o): return [o, o, "w%d" % workers.find(o), "Idle", 0.0]), 0.45)
	await _row("2_workers_behind", workers.map(func(o): return [o, o, "w%d" % workers.find(o), "Idle", 0.0]), PI - 0.5)
	var people: Array = []
	for outfit in ["tourist", "walker", "commuter"]:
		var seen := {}
		for i in 200:
			var uid := "p%d" % i
			var picks := Outfits.key(outfit, uid).split("|")
			var variant := picks[1]
			if not seen.has(variant) and int(picks[2]) == (int(variant) + people.size() / 4) % Outfits.SKINS.size():  # (a spread of skins to look at)
				seen[variant] = true
				people.append([outfit, outfit, uid, "Idle", 0.0])
	await _row("3_passersby", people, 0.45)
	for gait in [["Walk", "builder"], ["Shamble", "drifter"], ["gait/Stroll", "walker"], ["gait/Brisk", "commuter"], ["gait/Wander", "tourist"]]:
		var frames: Array = []
		for k in 8:
			frames.append([gait[0].trim_prefix("gait/") if k == 0 else "", gait[1] if gait[1] != "drifter" else "builder", "g3", gait[0], k / 8.0])
		await _row("4_walk_%s" % gait[0].trim_prefix("gait/").to_lower(), frames, PI * 0.5)
	quit()


# One row: [label, outfit, uid, clip, how far through the clip's first stride], each turned `yaw` from facing the camera.
func _row(name: String, who: Array, yaw: float) -> void:
	if _stage != null:
		_stage.free()
	_stage = Node3D.new()
	root.add_child(_stage)
	for i in who.size():
		var model := Outfits.model(who[i][1], who[i][2])
		model.position = Vector3((i - (who.size() - 1) * 0.5) * 0.95, 0, 0)
		model.rotation.y = yaw
		_stage.add_child(model)
		var anim: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
		Gaits.add_to(anim, model.find_child("Skeleton3D", true, false))
		var clip: String = who[i][3]
		var stride := anim.get_animation(clip).length
		if Gaits.TABLE.has(clip.trim_prefix("gait/")):
			stride = Gaits.TABLE[clip.trim_prefix("gait/")].stride
		anim.play(clip)
		anim.seek(stride * float(who[i][4]), true)
		anim.pause()
		var label := Label3D.new()
		label.text = who[i][0]
		label.font_size = 36
		label.pixel_size = 0.003
		label.modulate = Color(0.1, 0.1, 0.15)
		label.outline_size = 0
		label.position = model.position + Vector3(0, -0.18, 0.5)
		_stage.add_child(label)
	_camera.size = maxf(2.9, who.size() * 0.95 * 600.0 / 1600.0)
	_camera.look_at_from_position(Vector3(0, 1.35, 8.0), Vector3(0, 0.95, 0))
	_camera.current = true
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out_dir, name])
	print("saved ", name)
