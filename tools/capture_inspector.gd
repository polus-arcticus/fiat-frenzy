## Windowed screenshot of the inspector on someone with a job.
##   godot --path . --script tools/capture_inspector.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _physics(20)
	var w: World = game.world
	for d in w.drones:
		d.bars.hunger = 0.3
		d.wallet += 30.0
	for m in w.machines:
		m.working = true
	game.advance(40.0)
	var busy: Array = w.drones.filter(func(d): return not d.job.is_empty())
	if busy.is_empty():
		print("nobody has a job")
		quit(1)
		return
	var pick: Drone = busy[0]
	print("picked ", pick.uid, " ", pick.job.get("for"))
	game.inspector.toggle()
	game.inspector.select(pick)
	game.inspector.go_to_selected()
	await _physics(30)
	await _shot("inspector", 1)
	quit()
