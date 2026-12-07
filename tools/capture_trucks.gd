## Windowed screenshots of the tiers above a stand (TierLooks) on the station forecourt, from the street side: each food and
## drink trade's stalls (tiers 4 to 6) and trucks (7 to 9) three to a shot, then every other trade's truck, three to a shot,
## and a close one of the top of the bakery's ladder.
##   godot --path . --script tools/capture_trucks.gd -- <output dir>
extends CaptureTool

const SPACING := 7.0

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
	for kind in Stalls.KINDS:
		for tiers in [[4, 5, 6], [7, 8, 9]]:
			var looks: Array = tiers.map(func(t): return TierLooks.name_of(kind, t))
			_row(looks)
			_look_at_row(looks.size(), 15.0)
			await _shot("%s_tiers_%d_%d" % [kind, tiers[0], tiers[2]], 40)
	var others: Array = Trucks.KINDS.filter(func(k): return not (k in Stalls.KINDS))
	for g in range(0, others.size(), 3):
		var looks: Array = []
		for k in range(g, mini(g + 3, others.size())):
			looks.append(TierLooks.name_of(others[k], 7))
		_row(looks)
		_look_at_row(looks.size(), 15.0)
		await _shot("trucks_%d_%s" % [g / 3 + 1, others[mini(g + 1, others.size() - 1)]], 40)
	_row([TierLooks.name_of("bakery", 6), TierLooks.name_of("bakery", 9)])
	var at := _middle + _along * 0.0
	_from_camera(Ground.at(at + _out * 9.0 + _along * 5.0) + Vector3(0, 2.2, 0), Ground.at(at + _along * 3.0) + Vector3(0, 1.3, 0))
	await _shot("close_bakery_6_9", 40)
	quit()


# Puts the looks in a row on the forecourt (after clearing the last row), the street side toward `_out`.
func _row(looks: Array) -> void:
	for h in _holders:
		h.queue_free()
	_holders.clear()
	var turn := atan2(-_out.x, -_out.y)  # (a stall's street side is -z)
	for k in looks.size():
		var holder := Node3D.new()
		holder.position = Ground.at(_middle + _along * (k - (looks.size() - 1) * 0.5) * SPACING * 1.2)
		holder.rotation.y = turn
		game.add_child(holder)
		TierLooks.build(holder, looks[k])
		_holders.append(holder)


func _look_at_row(count: int, back: float) -> void:
	_from_camera(Ground.at(_middle + _out * (back + count)) + Vector3(0, 3.2, 0), Ground.at(_middle) + Vector3(0, 1.3, 0))
