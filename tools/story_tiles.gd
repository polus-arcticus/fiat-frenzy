## Cuts the story's map into tiles: from the extracts tools/story_map.gd and tools/story_land.gd fetched, a file a tile and
## layer under data/story_tiles/, in the tile cache's own format (TileSource), and tiles.json, the list of them. The story is
## then read like any world of tiles (TileSource.district). What the game never reads is left out, to keep the files small.
## Offline. Run it again after fetching the extracts anew, or when a layer's query changes version (TileSource.VERSIONS).
##   godot --headless --path . --script tools/story_tiles.gd -- [out dir]
extends SceneTree

const RAW := {"osm": ["res://data/raw/story_district_raw.json"],
	"land": ["res://data/raw/story_land.json", "res://data/raw/tram11_raw.json"]}
const OUT := "res://data/story_tiles"
## The square the story's map covers, in metres east and south of ORIGIN: the station and the old town, the bank, over the
## Main Im Bärengarten's glasshouses and allotments, further east the harbour's recycling firms, steel traders and compost
## works, and north as far as tram 11's stop at Riederhöfe. Every tile that touches it is one of the story's.
## tools/story_map.gd fetches this square.
const ORIGIN := [50.1086307, 8.6687641]
const RECT := Rect2(-603.9, -1109.5, 5563.9, 1749.5)
## Tags nothing reads, by how they start. (Cut tiles are checked against uncut ones when this changes: the same districts.)
const UNREAD := ["addr:", "name:", "parking", "check_date", "operator", "network", "tactile_paving", "wikidata", "wikipedia",
	"website", "phone", "email", "opening_hours", "contact:", "source", "note", "fixme", "smoothness", "maxspeed", "sidewalk",
	"traffic_signals:", "start_date", "survey", "description", "image", "url", "payment", "brand", "old_name", "alt_name",
	"int_name", "official_name", "short_name", "ref:", "created_by", "wheelchair", "internet_access", "electrified", "voltage",
	"frequency", "maxweight", "zone:", "mapillary", "heritage", "public_transport:version"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else OUT
	DirAccess.make_dir_recursive_absolute(out)
	var keys := keys_of_the_story()
	var reach := {}  # key -> the metres its files take in: the tile and the margin a query asks for round it
	for k in keys:
		reach[k] = TileKey.rect(k).grow(TileSource.MARGIN)
	var region := TileKey.region_of(keys[0])
	var bytes := 0
	for layer in RAW:
		var parts := {}
		for k in keys:
			parts[k] = PackedStringArray()
		for file in RAW[layer]:
			var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
			for e in doc.elements:
				if layer == "osm" and not _in_the_city(e):
					continue
				var box := _box(e, region)
				if not box.has_area() and box.position == Vector2.INF:
					continue
				var text := ""
				for k in keys:
					if (reach[k] as Rect2).intersects(box, true):
						if text == "":
							text = _json(e)
						parts[k].append(text)
		for k in keys:
			var written := "{\"elements\":[\n%s\n]}\n" % ",\n".join(parts[k])
			bytes += written.to_utf8_buffer().size()
			var f := FileAccess.open(TileSource.path(k, out, layer), FileAccess.WRITE)
			f.store_string(written)
			f.close()
	var list := FileAccess.open(out.path_join("tiles.json"), FileAccess.WRITE)
	list.store_string(JSON.stringify(keys))
	list.close()
	print("%d tiles in %s, %.1f MB" % [keys.size(), out, bytes / 1048576.0])
	quit()


## The tiles that touch the story's square, row by row from the north-west.
static func keys_of_the_story() -> Array:
	var frame := MapFrame.around(ORIGIN[0], ORIGIN[1], RECT, "story")
	var nw: Array = frame.lat_lon(RECT.position)
	var se: Array = frame.lat_lon(RECT.end)
	var a := TileKey.parse(TileKey.of(nw[0], nw[1]))
	var b := TileKey.parse(TileKey.of(se[0], se[1]))
	var keys: Array = []
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			keys.append(TileKey.key(x, y))
	return keys


# Is it something the importer draws or walks (OsmImport.area)?
func _in_the_city(e: Dictionary) -> bool:
	var tags: Dictionary = e.get("tags", {})
	return tags.has("building") or tags.has("building:part") or OsmImport.ROAD_WIDTH.has(str(tags.get("highway", ""))) \
		or OsmImport._paved_area(tags)


# The metres of `region` an element covers (position INF if it has no place).
func _box(e: Dictionary, region: String) -> Rect2:
	var pts: Array = []
	if e.has("lat"):
		pts.append(e)
	pts.append_array(e.get("geometry", []))
	for m in e.get("members", []):
		if m.has("lat"):
			pts.append(m)
		pts.append_array(m.get("geometry", []))
	var box := Rect2(Vector2.INF, Vector2.ZERO)
	for p in pts:
		if p == null:
			continue
		var at := TileKey.local(p.lat, p.lon, region)
		box = Rect2(at, Vector2.ZERO) if box.position == Vector2.INF else box.expand(at)
	return box.grow(0.01) if box.position != Vector2.INF else box


# An element as compact JSON: coordinates to seven places (as OpenStreetMap keeps them), ids whole, no node lists or boxes.
func _json(e: Variant) -> String:
	if e is Dictionary:
		var out := PackedStringArray()
		for k in e:
			if k in ["nodes", "bounds"]:
				continue
			var value: Variant = e[k]
			if k == "tags":
				value = _read(value)
			var text: String
			if k in ["lat", "lon"]:
				text = "%.7f" % value
			elif k in ["id", "ref"] and value is float:
				text = "%d" % int(value)
			else:
				text = _json(value)
			out.append("%s:%s" % [JSON.stringify(k), text])
		return "{%s}" % ",".join(out)
	if e is Array:
		return "[%s]" % ",".join(PackedStringArray((e as Array).map(_json)))
	return JSON.stringify(e)


func _read(tags: Dictionary) -> Dictionary:
	var out := {}
	for k: String in tags:
		if not UNREAD.any(func(start): return k.begins_with(start)):
			out[k] = tags[k]
	return out
