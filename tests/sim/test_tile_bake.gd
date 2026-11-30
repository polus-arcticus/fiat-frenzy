## Sim tests: a world of tiles drawn (TileBake): each tile cut at its edges, the same alone or beside others, and nothing
## drawn twice. Two made-up tiles side by side, with a street across the line between them, a side street by it, a house each,
## a pond across it, and a track.
extends TestCase


func _keys() -> Array:
	var a := Fixtures.tile_key()
	var at := TileKey.parse(a)
	return [a, TileKey.key(at.x + 1, at.y)]


## The two tiles' maps as TileSource would give them: each its own buildings, both the streets, water and rails (a margin).
func _tiles() -> Array:
	var keys := _keys()
	var a := TileKey.rect(keys[0])
	var seam := a.end.x
	var y := a.get_center().y
	var road := func(from: Vector2, to: Vector2) -> Dictionary:
		return {"pts": [from.x, from.y, to.x, to.y], "w": 8.0, "class": "residential", "pave": [7.0, 7.0], "lanes": 2}
	var house := func(id: int, x: float) -> Dictionary:
		return {"id": id, "h": 10.0, "kind": "yes", "levels": 3, "poly": [x, y - 40.0, x + 12.0, y - 40.0, x + 12.0, y - 28.0, x, y - 28.0]}
	var out: Array = []
	for i in 2:
		var square := TileKey.rect(keys[i])
		var district := {"bounds": [square.position.x, square.position.y, square.end.x, square.end.y],
			"buildings": [house.call(10 + i, seam - 30.0 if i == 0 else seam + 18.0)], "squares": [],
			"roads": [road.call(Vector2(seam - 60.0, y), Vector2(seam + 60.0, y)), road.call(Vector2(seam - 3.0, y - 20.0), Vector2(seam - 3.0, y + 40.0))],
			"water": {"pieces": [PackedVector2Array([Vector2(seam - 20.0, y + 60.0), Vector2(seam + 20.0, y + 60.0), Vector2(seam + 20.0, y + 80.0), Vector2(seam - 20.0, y + 80.0)])], "edges": []},
			"rail": {"tracks": [{"kind": "tram", "pts": PackedVector2Array([Vector2(seam - 50.0, y + 1.5), Vector2(seam + 50.0, y + 1.5)])}], "stops": []},
			"street": {"points": [], "lines": []}, "green": {}}
		out.append({"key": keys[i], "district": district, "landform": Landform.new()})
	return out


## A bake sets what things stand on (Ground), which the next test mustn't find.
func _done() -> void:
	Ground.landform = null
	Ground.kerbs = null
	Ground.datum = 0.0


## The area of a baked layer seen from above (its flat faces), and whether all of it lies in `square`.
func _area(buf: CityBuilder.Buf) -> float:
	var total := 0.0
	for k in range(0, buf.i.size(), 3):
		var a := buf.v[buf.i[k]]
		var b := buf.v[buf.i[k + 1]]
		var c := buf.v[buf.i[k + 2]]
		total += absf((Vector2(b.x, b.z) - Vector2(a.x, a.z)).cross(Vector2(c.x, c.z) - Vector2(a.x, a.z))) * 0.5
	return total


func _within(buf: CityBuilder.Buf, square: Rect2) -> bool:
	var wide := square.grow(0.01)
	return Array(buf.v).all(func(v): return wide.has_point(Vector2(v.x, v.z)))


func test_each_tile_draws_its_own_square_and_nothing_twice() -> void:
	var tiles := _tiles()
	var baked := TileBake.bake(tiles)
	var both: Rect2 = TileKey.rect(tiles[0].key).merge(TileKey.rect(tiles[1].key))
	var whole := CityBuilder.bake(tiles[0].district, {}, null, null, 0.0, both, [both])
	for layer in ["Streets", "Pavements"]:
		var parts := 0.0
		for i in 2:
			var buf: CityBuilder.Buf = baked.tiles[i].city.layers[layer]
			check(buf.v.size() > 0 and _within(buf, TileKey.rect(tiles[i].key)), "%s of tile %d: there, and all in its square" % [layer.to_lower(), i])
			parts += _area(buf)
		var one := _area(whole.layers[layer])
		check(absf(parts - one) < 0.5, "the two tiles' %s are one map's, no more and no less (%.1f against %.1f m2)" % [layer.to_lower(), parts, one])
	for i in 2:
		check(_within(baked.tiles[i].rails.rails, TileKey.rect(tiles[i].key)) and baked.tiles[i].rails.rails.v.size() > 0, "and each its own length of track")
	_done()


func test_a_tile_bakes_the_same_alone_or_beside_others() -> void:
	var tiles := _tiles()
	var alone: Dictionary = TileBake.bake([tiles[0]]).tiles[0]
	var beside: Dictionary = TileBake.bake(tiles).tiles[0]
	for layer in ["Streets", "Pavements", "Walls", "Windows", "Roofs"]:
		check(alone.city.layers[layer].v == beside.city.layers[layer].v, "%s: the same" % layer.to_lower())
	check(alone.rails.rails.v == beside.rails.rails.v and alone.things.places == beside.things.places, "and its track and furniture")
	_done()


func test_the_ground_is_laid_once_all_round_the_world() -> void:
	var keys := _keys()
	var laid := TileBake.grounds(keys)
	var squares: Array = []
	for mine in laid:
		squares.append_array(mine)
	check(laid[0][0] == TileKey.rect(keys[0]) and laid[1][0] == TileKey.rect(keys[1]), "each tile its own square first")
	check(squares.size() == 12, "two side by side: they and the ten empty squares round them (%d)" % squares.size())
	var twice := 0
	for i in squares.size():
		for j in range(i + 1, squares.size()):
			var over: Rect2 = (squares[i] as Rect2).intersection(squares[j])
			twice += 1 if over.size.x > 0.01 and over.size.y > 0.01 else 0
	check(twice == 0, "none laid over another")


func test_the_kerbs_of_two_tiles_join_at_the_seam() -> void:
	var tiles := _tiles()
	var baked := TileBake.bake(tiles)
	var whole := Kerbs.of(tiles[0].district)
	var seam := TileKey.rect(tiles[0].key).end.x
	var y := TileKey.rect(tiles[0].key).get_center().y
	var differ := 0
	var raised := 0
	for dx in range(-30, 31, 2):
		for dy in range(-10, 11):
			var p := Vector2(seam + dx + 0.13, y + dy + 0.17)
			differ += 1 if baked.kerbs.height_at(p) != whole.height_at(p) else 0
			raised += 1 if whole.height_at(p) > 0.0 else 0
	check(raised > 20 and differ == 0, "the pavement stands where it would on one map, both sides of the line (%d places, %d differ)" % [raised, differ])
	var length := func(k: Kerbs) -> float: return k.edges.reduce(func(t, e): return t + (e.a as Vector2).distance_to(e.b), 0.0)
	var both: Rect2 = TileKey.rect(tiles[0].key).merge(TileKey.rect(tiles[1].key))
	check(absf(length.call(baked.kerbs) - length.call(whole.cut(both))) < 0.5, "and no kerb line twice")
	_done()


func test_the_land_of_several_tiles_answers_by_the_tile() -> void:
	var low := Landform.new()
	var high := Landform.new()
	for f in [low, high]:
		f.flat = false
		f.cols = 2
		f.rows = 2
		f.rect = Rect2(0, 0, Landform.CELL, Landform.CELL)
	low.surface = PackedFloat32Array([1, 1, 1, 1])
	high.surface = PackedFloat32Array([5, 5, 5, 5])
	var both := Landform.joined([[Rect2(0, 0, 100, 100), low], [Rect2(100, 0, 100, 100), high]])
	check(not both.flat and both.surface_at(Vector2(50, 50)) == 1.0 and both.surface_at(Vector2(150, 50)) == 5.0, "each place by its own tile")
	check(both.surface_at(Vector2(260, 50)) == 5.0 and both.surface_at(Vector2(-40, 50)) == 1.0, "and beyond them all, by the nearest")


## Two tiles on slopes that meet: the empty squares round them are laid on one land, so no two of them part.
func test_the_bare_ground_round_a_hilly_world_has_no_cracks() -> void:
	var keys := _keys()
	var tiles := _tiles()
	for i in 2:
		var square := TileKey.rect(keys[i])
		var f := Landform.new()
		f.flat = false
		var origin := ((square.position - Vector2(64, 64)) / Landform.CELL).floor() * Landform.CELL
		f.rect = Rect2(origin, square.size + Vector2(144, 144))
		f.cols = ceili(f.rect.size.x / Landform.CELL) + 1
		f.rows = ceili(f.rect.size.y / Landform.CELL) + 1
		f.rect.size = Vector2(f.cols - 1, f.rows - 1) * Landform.CELL
		for field in [f.land, f.surface, f.ground]:
			field.resize(f.cols * f.rows)
		var hill := func(p: Vector2) -> float: return p.x * 0.02 + sin(p.y * 0.03) * 4.0  # (the one hillside both are of)
		var heights := PackedFloat32Array()
		for j in f.rows:
			for c in f.cols:
				heights.append(hill.call(f.point(c, j)))
		f.land = heights
		f.surface = heights.duplicate()
		f.ground = heights.duplicate()
		tiles[i].landform = f
	var baked := TileBake.bake(tiles)
	var at := {}  # a place on the ground (to a centimetre) -> the heights laid there
	for t in baked.tiles:
		var buf: CityBuilder.Buf = t.city.layers.Ground
		for v in buf.v:
			var key := Vector2i(roundi(v.x * 100.0), roundi(v.z * 100.0))
			if not at.has(key):
				at[key] = []
			at[key].append(v.y)
	var shared := 0
	var parted := 0
	for key in at:
		var heights: Array = at[key]
		if heights.size() > 1:
			shared += 1
			parted += 1 if heights.max() - heights.min() > 0.02 else 0
	check(shared > 200 and parted == 0, "wherever two squares of ground meet they are at one height (%d places, %d apart)" % [shared, parted])
	_done()


func test_the_green_lies_on_a_hill() -> void:
	var f := Landform.new()
	f.flat = false
	f.cols = 3
	f.rows = 3
	f.rect = Rect2(0, 0, Landform.CELL * 2, Landform.CELL * 2)
	f.ground = PackedFloat32Array([0, 4, 8, 0, 4, 8, 0, 4, 8])  # (a slope rising to the east)
	f.surface = f.ground.duplicate()
	f.land = f.ground.duplicate()
	var square := PackedVector2Array([Vector2(1, 1), Vector2(15, 1), Vector2(15, 15), Vector2(1, 15)])
	var buf: CityBuilder.Buf = DressingBuilder.bake({"areas": [{"kind": "wood", "poly": square}]}, "t", Drape.on(f, 2.0)).ground
	var off := Array(buf.v).map(func(v): return absf(v.y - DressingBuilder.HEIGHT.wood - (f.ground_at(Vector2(v.x, v.z)) - 2.0)))
	check(buf.v.size() > 12 and off.max() < 0.001, "every corner of it on the slope, from the height the views call 0 (%d corners)" % buf.v.size())


func test_a_world_of_tiles_comes_only_from_the_cache() -> void:
	check(TileLanding.of_keys(_keys(), "user://no_such_tiles") == null, "a tile that isn't in the cache: no world")
