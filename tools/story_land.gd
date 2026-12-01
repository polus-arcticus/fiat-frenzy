## Fetches the story's Frankfurt's "land" layer (its water, green, street furniture and tracks: TileSource.land_query) for all
## of its tiles, in one request to the public Overpass API (TileSource.OVERPASS), with the game's generic User-Agent and
## nothing else about anyone, asked again with backoff while the server is busy. The raw answer is kept as it came in
## data/raw/story_land.json, beside the other extracts; tools/story_tiles.gd cuts them into the story's tiles. Run it again
## only to refresh it (then cut again).
##   godot --headless --path . --script tools/story_land.gd
extends SceneTree

const OUT := "res://data/raw/story_land.json"
const MARGIN := 60.0  # metres round the bounds (TileSource.MARGIN)
const TIMEOUT := 180  # seconds the server may take: it is about thirty tiles' worth


func _initialize() -> void:
	_run()


func _run() -> void:
	var keys: Array = load("res://tools/story_tiles.gd").keys_of_the_story()
	var region := TileKey.region_of(keys[0])
	var all := TileKey.rect(keys[0])
	for k in keys:
		all = all.merge(TileKey.rect(k))
	all = all.grow(MARGIN)
	var nw: Array = TileKey.lat_lon(all.position, region)
	var se: Array = TileKey.lat_lon(all.end, region)
	var box := "%.6f,%.6f,%.6f,%.6f" % [se[0], nw[1], nw[0], se[1]]  # (south, west, north, east)
	print("asking %s for the land in %s" % [TileSource.OVERPASS, box])
	var http := RetryingFetchController.new()
	http.timeout = TIMEOUT + 30.0
	root.add_child(http)
	await process_frame  # (in the tree before it can ask)
	var headers := PackedStringArray(["User-Agent: " + TileSource.AGENT, "Content-Type: application/x-www-form-urlencoded"])
	var body := "data=" + TileSource.land_query(box, TIMEOUT).uri_encode()
	var got: Dictionary = await http.fetch(TileSource.OVERPASS, headers, HTTPClient.METHOD_POST, body)
	var text := (got.body as PackedByteArray).get_string_from_utf8()
	var parsed = JSON.parse_string(text) if got.ok else null
	if not (parsed is Dictionary and parsed.has("elements")):
		printerr("no answer (%s, code %d, %d attempts)" % [got.error, got.code, got.attempts])
		quit(1)
		return
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("kept %d elements (%d KB) in %s" % [parsed.elements.size(), text.length() / 1024, OUT])
	quit()
