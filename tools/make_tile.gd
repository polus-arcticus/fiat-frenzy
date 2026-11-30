## Makes a tile from anywhere: fetches its map from the Overpass API and its relief from AWS's elevation tiles into the tile
## cache (once: see TileSource), imports it with the shape of its land (Landform),
## puts its atom on the street SiteFinder picks, grows and funds the atom, and runs it to see that it keeps itself going.
## Prints what it made. This is the command the MCP server (step 2 of the agentic plan) will wrap.
##   godot --headless --path . --script tools/make_tile.gd -- lat=50.11 lon=8.67 [days=30] [offline] [png=/path/out.png]
##   (or key=16/x/y; `offline` uses only the cache; `png=` also writes the terrain as a picture, dark low and light high,
##   stretched to its own span)
extends SceneTree


func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return fallback


func _initialize() -> void:
	_run()


# How hilly it is: the ground at the middle, how far it runs below and above it over the tile and its margin, and the steepest
# slope; and with `png`, the terrain as a picture there.
func _relief(key: String, land: Landform, png: String) -> void:
	if land.flat:
		return
	var height := land.land_at(TileKey.rect(key).get_center())
	var lo := INF
	var hi := -INF
	for h in land.land:
		lo = minf(lo, h)
		hi = maxf(hi, h)
	var steepest := 0.0
	for j in range(0, land.rows, 2):
		for i in range(0, land.cols, 2):
			steepest = maxf(steepest, land.slope_at(land.point(i, j)))
	print("relief: %.0f m above the sea at the middle; over %.0f m square it runs %.1f m down to %.1f m up; steepest slope %.2f (%.0f degrees)" % [
		height, land.rect.size.x, lo - height, hi - height, steepest, rad_to_deg(atan(steepest))])
	if png != "":
		var img := Image.create(land.cols, land.rows, false, Image.FORMAT_RGB8)
		for j in land.rows:
			for i in land.cols:
				var v := inverse_lerp(lo, maxf(hi, lo + 0.1), land.land[j * land.cols + i])
				img.set_pixel(i, j, Color(v, v, v))
		img.save_png(png)
		print("wrote %s" % png)


func _run() -> void:
	await process_frame  # (the tree is not up yet during _initialize: the request needs it)
	var lat := _arg("lat", "nan").to_float()
	var lon := _arg("lon", "nan").to_float()
	var key := _arg("key", "")
	if key == "":
		key = TileKey.of(lat, lon)
	else:
		var mid: Array = TileKey.lat_lon(TileKey.rect(key).get_center(), TileKey.region_of(key))
		lat = mid[0]
		lon = mid[1]
	print("tile %s (%.5f, %.5f), %.0f m across; ready: %s" % [key, lat, lon, TileKey.size_m(TileKey.region_of(key)), TileSource.ready(key)])
	for layer in TileSource.BEFORE_LANDING:
		if TileSource.cached(key, TileSource.CACHE, layer):
			continue
		if "offline" in OS.get_cmdline_user_args():
			print("its %s layer is not in the cache, and offline" % layer)
			quit(1)
			return
		print("fetching its %s layer from %s ..." % [layer, TileSource.OVERPASS])
		var fetcher := TileFetchController.new()
		root.add_child(fetcher)
		var started := Time.get_ticks_msec()
		var r: Dictionary = await fetcher.fetch(key, TileSource.CACHE, layer)
		fetcher.queue_free()
		print("  %s in %.1f s%s" % ["fetched" if r.ok else "FAILED", (Time.get_ticks_msec() - started) / 1000.0, "" if r.ok else ": " + r.error])
		if not r.ok:
			quit(1)
			return
	if not TileSource.relief_missing(key).is_empty():  # (its hills: Terrarium tiles from AWS's public elevation bucket)
		if "offline" in OS.get_cmdline_user_args():
			print("its relief is not in the cache, and offline")
			quit(1)
			return
		for t in TileSource.relief_missing(key):
			print("fetching its relief from %s ..." % Terrain.url(t))
		var relief := TileFetchController.new()
		root.add_child(relief)
		var got: Dictionary = await relief.fetch_relief(key)
		relief.queue_free()
		if not got.ok:
			print("  FAILED: %s" % got.error)
			quit(1)
			return
	var district := TileSource.district(key)
	var landform := TileSource.landform(key, district)
	var landing := TileLanding.new(key, district, lat, lon, landform)
	var w := Fixtures.grown_tile(landing)  # (its atom grown through all its default workers, as if every tent were up)
	var span := landform.span()
	print("land: %s, %.0f to %.0f m above the sea; the market's ground at most %.0f%% steep" % ["flat" if landform.flat else "relief",
		span.x, span.y, 100.0 * SiteFinder.steepest(landing.site, Atom.LAYOUT, landform)])
	_relief(key, landform, _arg("png", ""))
	print("map: %d buildings, %d streets (%d bridges), water in %d pieces with %d m of bank" % [district.buildings.size(), district.roads.size(),
		district.roads.filter(func(r): return r.get("bridge", false)).size(), district.get("water", {}).get("pieces", []).size(),
		roundi(district.get("water", {}).get("edges", []).reduce(func(s, e): return s + e.a.distance_to(e.b), 0.0))])
	print("atom: on %s at %s (along %s); the hero lands %.0f m from the market" % [landing.site.get("street", "(an open site)"), landing.site.point, landing.site.along, landing.start.distance_to(landing.market)])
	print("people: %s" % ", ".join(w.drones.map(func(d): return "%s (%s)" % [d.label, w.profession_of(d)])))
	var days := _arg("days", "30").to_int()
	w.begin_play()
	Fixtures.fund(w, key)
	var down := 0
	var seen := 0
	for day in days:
		for s in int(Clock.DAY_SECONDS):
			w.tick(1.0)
		for i in range(seen, w.events.size()):
			if "collapsed" in w.events[i]:
				down += 1
			elif "built up" in w.events[i]:
				print("  day %d: %s" % [day + 1, w.events[i]])
		seen = w.events.size()
	var money := 0.0
	for d in w.drones:
		money += d.wallet
	print("%d days, funded once: %d collapses, %d sold, residents' money $%.0f, issued $%.0f" % [days, down, Fixtures.sold(w, key), money, w.ledger.issued])
	quit()
