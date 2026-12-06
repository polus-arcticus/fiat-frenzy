## Windowed screenshots of the fourth-tier looks (Trucks): every trade's trailer or truck in a row on the station forecourt,
## three to a shot from the street side, and a close one of the bakery's and the caravan's.
##   godot --path . --script tools/capture_trucks.gd -- <output dir>
extends CaptureTool

const SPACING := 7.0


func _configure() -> void:
	grown = false


func _run() -> void:
	await _frames(30)
	game.sim_paused = true
	game.gun.set_enabled(false)
	game.hud.visible = false
	game.player.camera.far = 2500.0
	var out := StoryPlaces.STATION_FACES.normalized()
	var along := Vector2(-out.y, out.x)
	var middle := StoryPlaces.STATION_ENTRANCE + out * 38.0
	var turn := atan2(-out.x, -out.y)  # (a stall's street side is -z)
	var spots: Array[Vector2] = []
	for k in Trucks.KINDS.size():
		var at := middle + along * (k - (Trucks.KINDS.size() - 1) * 0.5) * SPACING
		spots.append(at)
		var holder := Node3D.new()
		holder.position = Ground.at(at)
		holder.rotation.y = turn
		game.add_child(holder)
		Trucks.build(holder, Trucks.KINDS[k])
	for g in range(0, Trucks.KINDS.size(), 3):
		var centre := spots[mini(g + 1, spots.size() - 1)]
		_from_camera(Ground.at(centre + out * 15.0) + Vector3(0, 3.2, 0), Ground.at(centre) + Vector3(0, 1.3, 0))
		await _shot("trucks_%d_%s" % [g / 3 + 1, Trucks.KINDS[mini(g + 1, spots.size() - 1)]], 40)
	for name in ["bakery", "tent"]:
		var at := spots[Trucks.KINDS.find(name)]
		_from_camera(Ground.at(at + out * 7.0 + along * 4.0) + Vector3(0, 2.0, 0), Ground.at(at) + Vector3(0, 1.2, 0))
		await _shot("close_" + name, 40)
	quit()
