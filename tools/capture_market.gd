## Windowed screenshots of a town's popup market (MarketView) on a bundled map. A two-sided street (Atom.MARKET): down the
## aisle from one end and the other, from above, and at night. A ring in a plaza (Atom.ring_site): from its way in, from above,
## from outside the ring, and at night.
##   godot --path . --script tools/capture_market.gd -- <output dir> [tile=16/34348/22194]
extends CaptureTool


func _configure() -> void:
	var key := _arg("tile", "16/34348/22194")  # (Neue Kräme, a pedestrian street)
	var raw = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.osm.json" % [StoryGround.TILES, key.replace("/", "_")]))
	var middle: Array = TileKey.middle(key)
	var district := OsmImport.tile(raw, key)
	var land = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.land7.json" % [StoryGround.TILES, key.replace("/", "_")]))
	OsmImport.add_land(district, land, MapFrame.tile(key))
	game.landing = TileLanding.new(key, district, middle[0], middle[1])


func _run() -> void:
	await _frames(30)
	await _wait_for_dressing()  # (a park's trees come in behind the game)
	var w: World = game.world
	w.player.make_needless()
	game.advance(3.0)
	var city: Machine = w.machines.filter(func(m): return m.residence != null)[0]
	var market := Atom.market(city)
	var ring := Atom.ring_middle(city)
	if market.is_empty() and not ring.is_finite():
		print("no market on this tile")
		quit()
		return
	Atom.grow(w, city)
	for m in w.machines:  # (mended, for the picture)
		m.working = true
		m.refresh()
	game.advance(2.0)
	if ring.is_finite():
		await _ring_shots(w, city, ring)
		quit()
		return
	var along: Vector2 = (market.to - market.from).normalized()
	var middle: Vector2 = market.from.lerp(market.to, 0.5)
	_stand(market.to + along * 5.0, middle, 1.8)
	await _shot("1_from_one_end", 120)
	_stand(market.from - along * 5.0, middle, 1.8)
	await _shot("2_from_the_other", 90)
	var up: Vector2 = market.to + along * 9.0
	_from_camera(Ground.at(up) + Vector3(market.side.x * 3.0, 14.0, market.side.y * 3.0), Ground.at(middle))
	await _shot("3_from_above", 60)
	_to_night(w)
	game.player.camera.current = true
	_stand(market.to + along * 5.0, middle, 1.8)
	await _shot("4_night", 90)
	quit()


func _ring_shots(w: World, city: Machine, ring: Vector2) -> void:
	var entrance := (ring - city.pos).normalized()  # (the tent city's own tent is straight across from the way in)
	_stand(ring + entrance * (Atom.RING + 5.0), ring, 1.8)
	await _shot("1_from_the_way_in", 120)
	var up := ring + entrance * 20.0
	_from_camera(Ground.at(up) + Vector3(0, 24.0, 0), Ground.at(ring))
	await _shot("2_from_above", 60)
	game.player.camera.current = true
	var side := entrance.orthogonal()
	_stand(ring + side * (Atom.RING + 10.0), ring, 1.6)
	await _shot("3_from_outside", 90)
	_to_night(w)
	_stand(ring + entrance * (Atom.RING + 5.0), ring, 1.8)
	await _shot("4_night", 90)


func _to_night(w: World) -> void:
	while fposmod(w.clock.time / Clock.DAY_SECONDS, 1.0) < Clock.NIGHT_FROM + 0.1:
		game.advance(10.0)
