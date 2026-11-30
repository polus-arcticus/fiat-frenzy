## Windowed screenshots of a queue at the bakery.
##   godot --path . --script tools/capture_queue.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _physics(20)
	var w: World = game.world
	var seller: Drone = game.scenario.cast.bakery
	var m := w.machine_of(seller)
	m.working = true
	m.output.add(m.item, 20)
	m.refresh()
	for i in 10:
		var d := w.add_person(seller.pos + m.front * (12.0 + i * 0.7), 30.0)
		d.bars.hunger = 0.05
		game.add_drone_view(d)
	game.advance(9.0)
	var perp := Vector2(-m.front.y, m.front.x)
	var mid := m.pos + m.front * 4.0
	var spot := mid + perp * 9.0
	var dir := (mid - spot).normalized()
	game.player.teleport(Vector3(spot.x, 0.1, spot.y), atan2(-dir.x, -dir.y))
	game.advance(0.2)
	print("line: ", m.line.size())
	for d in m.line:
		print("  at %.1f m along the front, %.1f m across" % [(d.pos - m.pos).dot(m.front), (d.pos - m.pos).dot(Vector2(-m.front.y, m.front.x))])
	await _shot("1_queue", 1)
	game.advance(4.0)
	print("line: ", m.line.size())
	await _shot("2_queue_later", 1)
	quit()
