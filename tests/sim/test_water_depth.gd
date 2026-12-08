## Sim tests: what the water's depth is drawn from (OsmWater's channel and decks, WaterBuilder): it runs on under a bridge
## while the bridge stays walkable, and the ground is cut away over it, an island's ring and all.
extends TestCase


# A river along x through the middle of the test tile, with a street across it, a bridge or not.
func _water(bridge: bool) -> Dictionary:
	var key := Fixtures.tile_key()
	var c := TileKey.rect(key).get_center()
	var frame := MapFrame.tile(key)
	var geometry: Array = []
	for x in [-100.0, 100.0]:
		var at := TileKey.lat_lon(c + Vector2(x, 0), TileKey.region_of(key))
		geometry.append({"lat": at[0], "lon": at[1]})
	var road := {"class": "residential", "w": 7, "pts": [c.x, c.y - 60.0, c.x, c.y + 60.0], "bridge": bridge}
	return OsmWater.of({"elements": [{"type": "way", "tags": {"waterway": "river", "width": "30"}, "geometry": geometry}]},
		frame, {"roads": [road]})


func _in(polys: Array, p: Vector2) -> bool:
	return polys.any(func(poly): return Geometry2D.is_point_in_polygon(p, poly))


func test_the_water_runs_on_under_a_bridge() -> void:
	var c := TileKey.rect(Fixtures.tile_key()).get_center()
	var w := _water(true)
	check(not _in(w.pieces, c), "the bridge is walked: nothing solid across it")
	check(_in(w.channel, c), "and the water is under it")
	check(not w.decks.is_empty() and w.decks.all(func(d): return d.road == 0), "with a deck over it")
	check(w.edges.any(func(e): return e.over) and w.edges.any(func(e): return not e.over), "parapets along it, quays along the banks")
	var dam := _water(false)
	check(not _in(dam.channel, c) and dam.decks.is_empty() and dam.edges.all(func(e): return not e.over), "a street that is no bridge is land across it")


func test_the_ground_is_cut_away_over_water() -> void:
	var island := PackedVector2Array([Vector2(40, 40), Vector2(60, 40), Vector2(60, 60), Vector2(40, 60)])
	var buf := CityBuilder.Buf.new()
	WaterBuilder.flat_ground(buf, Rect2(0, 0, 100, 100), [[island, Geo.bounds(island)]], Color.WHITE)
	var area := 0.0
	var over := 0
	for k in range(0, buf.i.size(), 3):
		var a := buf.v[buf.i[k]]
		var b := buf.v[buf.i[k + 1]]
		var c := buf.v[buf.i[k + 2]]
		area += (b - a).cross(c - a).length() * 0.5
		if Geometry2D.is_point_in_polygon(Vector2((a.x + b.x + c.x) / 3.0, (a.z + b.z + c.z) / 3.0), island):
			over += 1
	check(absf(area - (10000.0 - 400.0)) < 5.0, "all the square but the pool in the middle of it: %.1f m2" % area)
	check(over == 0, "none of it over the pool")


func test_where_the_water_leaves_the_world_its_end_is_closed() -> void:
	var square := TileKey.rect(Fixtures.tile_key())
	var c := square.get_center()
	var river := PackedVector2Array([Vector2(square.position.x - 50.0, c.y - 10.0), Vector2(square.end.x + 50.0, c.y - 10.0),
		Vector2(square.end.x + 50.0, c.y + 10.0), Vector2(square.position.x - 50.0, c.y + 10.0)])
	var walls := CityBuilder.Buf.new()
	WaterBuilder.ends(Drape.on(null), walls, {"channel": [river]}, square, [Vector2i(1, 0)])
	check(walls.v.size() > 0 and Array(walls.v).all(func(v): return absf(v.x - square.end.x) < 0.01), "a face across it on the side with no tile, and none on the others")
