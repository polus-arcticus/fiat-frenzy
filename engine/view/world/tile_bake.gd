## VIEW. A world of tiles drawn. Each tile's square is baked from its own map and hills and nothing else (CityBuilder,
## StreetThingsBuilder, RailBuilder), cut at its edges, so a tile looks the same alone as beside any other and two tiles meet
## exactly: a building or a paved square belongs whole to the tile its middle is in (OsmImport), and streets, kerbs, water,
## rows and rails are cut at the line between them. (A tile's map carries a margin of its neighbours' streets and buildings, so
## a junction by the edge is cut the same from both sides.) The empty squares round the world get bare ground. In two halves, as
## its builders are: `bake` makes plain arrays and may run on a worker thread; `assemble` makes the nodes.
class_name TileBake
extends RefCounted


## `tiles`: [{key, district (its map: TileSource.district), landform}]. `datum`: the height the views call 0 (Ground.datum), one
## for the whole world. `joined`: the world's kerbs, as its landing made them (TileLanding.kerbs,which leaves each tile's own on
## it); none, and they are made here. Sets what things stand on (Ground) to the tiles' land and kerbs, and returns {tiles:
## [baked], land, kerbs} for `assemble` and for whoever stands things on them.
static func bake(tiles: Array, datum := 0.0, joined: Kerbs = null, openings := {}) -> Dictionary:
	if joined == null:
		joined = Kerbs.of_tiles(tiles, openings)
	var land: Landform = tiles[0].landform if tiles.size() == 1 else Landform.joined(tiles.map(func(t): return [TileKey.rect(t.key), t.landform]))
	Ground.landform = land  # (before anything is stood on it)
	Ground.datum = datum
	Ground.kerbs = joined
	var margins := grounds(tiles.map(func(t): return t.key))
	var here := {}
	for t in tiles:
		here[TileKey.parse(t.key)] = true
	var out: Array = []
	out.resize(tiles.size())
	# (Each on its own: they are baked on as many worker threads as there are, a world having many tiles. Nothing a builder
	# reads is written meanwhile.)
	var one := func(i: int):
		var key: String = tiles[i].key
		var district: Dictionary = tiles[i].district
		var own: Landform = tiles[i].landform
		var square := TileKey.rect(key)
		var kerbs: Kerbs = tiles[i].kerbs  # (its own, with the margin)
		out[i] = {"key": key,
			"city": CityBuilder.bake(district, openings, kerbs, own, datum, square, margins[i], land if tiles.size() > 1 else null),
			"things": StreetThingsBuilder.bake(StreetThings.of(district, kerbs, key)),
			"rails": RailBuilder.bake(district.get("rail", {}), own, datum, district.get("routes", []), square)}
		var open: Array = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)].filter(
			func(step): return not here.has(TileKey.parse(key) + step))
		WaterBuilder.ends(Drape.on(own, datum), out[i].city.layers.Walls, district.get("water", {}), square, open)
	var group := WorkerThreadPool.add_group_task(one, tiles.size())
	WorkerThreadPool.wait_for_group_task_completion(group)
	return {"tiles": out, "land": land, "kerbs": joined}


## The squares of bare ground each of the tiles `keys` lays: its own, and those of the empty squares round the world (the eight
## about each tile) that it is the first to border. So every square is laid once.
static func grounds(keys: Array) -> Array:
	var taken := {}
	for key in keys:
		taken[TileKey.parse(key)] = true
	var out: Array = []
	for key in keys:
		var at := TileKey.parse(key)
		var square := TileKey.rect(key)
		var mine: Array = [square]
		for x in [-1, 0, 1]:
			for y in [-1, 0, 1]:
				var next := at + Vector2i(x, y)
				if not taken.has(next):
					taken[next] = true
					mine.append(Rect2(square.position + Vector2(x, y) * square.size, square.size))
		out.append(mine)
	return out


## The nodes, under one Node3D "City": a child a tile ("Tile_x_y"), and "LitWindows" holding every tile's, for the night to
## switch (DayNight).
static func assemble(baked: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "City"
	var lit := Node3D.new()
	lit.name = "LitWindows"
	lit.visible = false
	root.add_child(lit)
	for i in baked.tiles.size():
		var t: Dictionary = baked.tiles[i]
		var node := CityBuilder.assemble(t.city, i == 0)
		var at := TileKey.parse(t.key)
		node.name = "Tile_%d_%d" % [at.x, at.y]
		var windows: Node3D = node.get_node("LitWindows")
		node.remove_child(windows)
		windows.name = "Windows_%d_%d" % [at.x, at.y]
		windows.visible = true
		lit.add_child(windows)
		node.add_child(StreetThingsBuilder.assemble(t.things))  # (lamps, stops, signs, benches, hedges: StreetThings)
		node.add_child(RailBuilder.assemble(t.rails))           # (the tracks: OsmRail)
		root.add_child(node)
	return root
