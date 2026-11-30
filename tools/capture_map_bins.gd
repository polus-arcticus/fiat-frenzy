## Windowed screenshots of a tile's bins (MapLitter's, and the atom's own station): the first of each kind and source, with
## what has gathered in front of it. The tile's land must be cached at its current version (TileSource.VERSIONS).
##   godot --path . --script tools/capture_map_bins.gd -- <out dir> [key=16/34347/22195]
extends CaptureTool

var key := "16/34347/22195"


func _configure() -> void:
	key = _arg("key", key)
	_land_on(key)


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	w.clock.time = 0.3 * Clock.DAY_SECONDS  # (by day)
	var shown := {}
	for b in w.bins.filter(func(x): return x.zone == key):
		var name := "%s_%s" % [b.kind, b.source]
		if shown.has(name):
			continue
		shown[name] = true
		var side := Vector2(-b.front.y, b.front.x)
		var from: Vector2 = b.pos + b.front * 6.0 + side * 3.0
		_from_camera(Vector3(from.x, 2.6, from.y), Vector3(b.pos.x, 0.6, b.pos.y))
		await _shot(name, 10)
	quit()
