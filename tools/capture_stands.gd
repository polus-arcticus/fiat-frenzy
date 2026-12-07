## Windowed screenshots of the trades' first stands (Stands) in a row on the station forecourt, from the street side, then a
## closer pair.
##   godot --path . --script tools/capture_stands.gd -- <output dir>
extends CaptureTool

const SPACING := 4.2

var _out := Vector2.ZERO
var _along := Vector2.ZERO
var _middle := Vector2.ZERO
var _holders: Array[Node3D] = []


func _configure() -> void:
	grown = false


func _run() -> void:
	await _frames(30)
	game.sim_paused = true
	game.gun.set_enabled(false)
	game.hud.visible = false
	game.player.camera.far = 2500.0
	_out = StoryPlaces.STATION_FACES.normalized()
	_along = Vector2(-_out.y, _out.x)
	_middle = StoryPlaces.STATION_ENTRANCE + _out * 38.0
	_row(Stands.KINDS)
	_from_camera(Ground.at(_middle + _out * 13.0) + Vector3(0, 2.6, 0), Ground.at(_middle) + Vector3(0, 1.3, 0))
	await _shot("stands_all", 40)
	_row(["water_stand", "bakery"])
	_from_camera(Ground.at(_middle + _out * 6.0 + _along * 1.0) + Vector3(0, 2.0, 0), Ground.at(_middle) + Vector3(0, 1.4, 0))
	await _shot("stands_water_bakery", 40)
	_row(["thrift_stall", "scrap_camp", "electronics_bench"])
	_from_camera(Ground.at(_middle + _out * 8.0) + Vector3(0, 2.0, 0), Ground.at(_middle) + Vector3(0, 1.4, 0))
	await _shot("stands_trades", 40)
	quit()


func _row(kinds: Array) -> void:
	for h in _holders:
		h.queue_free()
	_holders.clear()
	var turn := atan2(-_out.x, -_out.y)  # (a stand's street side is -z)
	for k in kinds.size():
		var holder := Node3D.new()
		holder.position = Ground.at(_middle + _along * (k - (kinds.size() - 1) * 0.5) * SPACING)
		holder.rotation.y = turn
		game.add_child(holder)
		var kit := Kit.new(holder)
		Stands.build(kit, kinds[k])
		kit.bake("Stand")
		_holders.append(holder)
