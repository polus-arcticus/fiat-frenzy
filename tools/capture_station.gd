## Windowed screenshots of the station's main entrance and hall (StationFrontView, StationHallView): from across the square,
## up close, from where the hero begins, inside (in from the doors, back toward them, a shop of each kind), and at night.
##   godot --path . --script tools/capture_station.gd -- <output dir>
extends CaptureTool

var MIDDLE := StoryPlaces.STATION_ENTRANCE
var OUT := StoryPlaces.STATION_FACES.normalized()


func _configure() -> void:
	grown = false


func _run() -> void:
	await _frames(30)
	game.sim_paused = true
	game.gun.set_enabled(false)
	game.hud.visible = false
	game.player.camera.far = 2500.0
	var along := OUT.orthogonal()
	print("entrance ", MIDDLE)
	_from_camera(Ground.at(MIDDLE + OUT * 55.0) + Vector3(0, 9.0, 0), Ground.at(MIDDLE) + Vector3(0, 12.0, 0))
	await _shot("1_across_the_square", 90)
	_from_camera(Ground.at(MIDDLE + OUT * 18.0 + along * 5.0) + Vector3(0, 1.7, 0), Ground.at(MIDDLE) + Vector3(0, 6.0, 0))
	await _shot("2_up_close", 40)
	game.player.camera.current = true
	var start: Vector2 = game.scenario.start
	_stand(start, MIDDLE, 4.0)
	await _shot("3_from_the_start", 60)
	_stand(StationHall.point(0.0, -1.5), StationHall.point(0.0, -20.0), 5.0)
	await _shot("5_inside", 60)
	_stand(StationHall.point(1.5, -24.0), StationHall.point(0.0, 0.0), 9.0)
	await _shot("6_inside_looking_out", 40)
	_stand(StationHall.point(-3.0, -8.0), StationHall.point(10.0, -12.0), 2.0)
	await _shot("7_shops", 40)
	_stand(StationHall.point(-1.0, -9.0), StationHall.point(11.0, -1.0), 2.0)
	await _shot("8_front_corner", 40)
	_stand(StationHall.point(0.0, -29.5), StationHall.point(0.0, -50.0), 1.7)
	await _shot("10_concourse_in", 60)
	_stand(StationHall.point(10.0, -54.0), StationHall.point(-8.0, -30.0), 3.0)
	await _shot("11_concourse_back", 40)
	_stand(StationHall.point(-6.0, -33.0), StationHall.point(-18.0, -44.0), 1.7)
	await _shot("12_concourse_shops", 40)
	_stand(StationHall.point(4.0, -33.0), StationHall.point(8.0, -46.0), 1.7)
	await _shot("13_kiosk", 40)
	var w: World = game.world
	while fposmod(w.clock.time / Clock.DAY_SECONDS, 1.0) < Clock.NIGHT_FROM + 0.1:
		game.advance(10.0)
	_from_camera(Ground.at(MIDDLE + OUT * 40.0) + Vector3(0, 5.0, 0), Ground.at(MIDDLE) + Vector3(0, 10.0, 0))
	await _shot("4_night", 90)
	game.player.camera.current = true
	_stand(StationHall.point(0.0, -1.5), StationHall.point(0.0, -20.0), 5.0)
	await _shot("9_inside_at_night", 60)
	_stand(StationHall.point(0.0, -29.5), StationHall.point(0.0, -50.0), 1.7)
	await _shot("14_concourse_at_night", 60)
	quit()
