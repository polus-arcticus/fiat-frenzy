## What the title screen tells the game it is about to start: a world (WorldStore), and the save of it to load, or "" for a new
## game of it. The game reads them once, in its _ready, and clears them. Tests and tools that make the game themselves never
## set them, so they start fresh.
class_name Launch
extends RefCounted

const MAIN := "res://main.tscn"

static var slot := ""
## A new game, with the opening crash (false: straight in, gun in hand: the --skip-intro way).
static var skip_intro := false
## A chapter has just handed on to the next in this run (ChapterHandoff): a developer's `--chapter=` was for the first one.
static var handed_on := false
## What the hero takes into the chapter being launched (StoryChapters.pack); {} for a fresh start.
static var carried := {}


## The world to play (its record: WorldStore). {} for none: the story, saved in SaveStore.DIR.
static var world := {}

## The loading picture while a game is being built from here (the game counts its steps on it: GameController.STEPS); null
## otherwise, and then the game builds all at once.
static var loading: LoadingScreen


## Takes the pending world (and forgets it).
static func take_world() -> Dictionary:
	var w := world
	world = {}
	return w


## Takes what the hero carries over (and forgets it).
static func take_carried() -> Dictionary:
	var c := carried
	carried = {}
	return c


## Takes the pending slot (and forgets it).
static func take_slot() -> String:
	var s := slot
	slot = ""
	return s


## Shows the loading cinematic over everything, builds the game behind it step by step, and lets the cinematic play out. The
## screen is a layer on the tree's root, so it outlives the change of scene.
## Plays `record` (a world; {} for none) from `saved_slot` of it, or anew. Whatever of its tiles' maps isn't in the cache is
## fetched first (TileFetchController, one request at a time, with backoff), under the cinematic; then the world's record is
## written. If either fails nothing starts, nothing is written, and the reason is returned ("" when all is well).
static func begin(tree: SceneTree, record := {}, saved_slot := "") -> String:
	var screen := LoadingScreen.new()
	tree.root.add_child(screen)
	var why := await _fetch(tree, screen, record)
	if why == "" and not record.is_empty():
		why = await _found(tree, record)
	if why == "" and not record.is_empty():
		record.played = Time.get_unix_time_from_system()
		if not WorldStore.write(record):
			why = "The world couldn't be written to disk."
	if why != "":
		screen.queue_free()
		return why
	slot = saved_slot
	world = record
	screen.holding = false
	ResourceLoader.load_threaded_request(MAIN)
	var started := Time.get_ticks_msec()
	while true:  # (at least until the skater has left the ground: the picture needs its moment)
		await tree.process_frame
		var progress: Array = []
		var status := ResourceLoader.load_threaded_get_status(MAIN, progress)
		screen.progress = progress[0] if not progress.is_empty() else 0.0
		if status == ResourceLoader.THREAD_LOAD_LOADED and Time.get_ticks_msec() - started > 2100:
			break
	screen.holding = true  # hold the best frame while the game is built, counting its steps
	loading = screen
	await tree.process_frame
	var packed: PackedScene = ResourceLoader.load_threaded_get(MAIN)
	tree.change_scene_to_packed(packed)
	while tree.current_scene == null or tree.current_scene.get("is_built") != true:
		await tree.process_frame
	loading = null
	screen.release()
	return ""


# For each tile new to the world, the player picks where its market goes (SiteScreen, on its map and foot traffic): the spot
# becomes the tile's lat and lon. (The story has no tiles of its own to pick.) "" when all are chosen.
static func _found(tree: SceneTree, record: Dictionary) -> String:
	var had: Array = WorldStore.read(record.id).get("tiles", [])
	for t in record.get("tiles", []):
		if had.any(func(h): return h.key == t.key):
			continue
		var picker := SiteScreen.new().setup(t)
		tree.root.add_child(picker)
		var spot: Vector2 = await picker.done
		picker.queue_free()
		if spot == Vector2.INF:
			return "Nothing was started: no spot was chosen for the market."
		t.lat = spot.x
		t.lon = spot.y
	return ""


# Fetches what the cache lacks of the maps of `record`'s tiles (none for the story, whose tiles come with the game). "" when
# all of them are there.
static func _fetch(tree: SceneTree, screen: LoadingScreen, record: Dictionary) -> String:
	var lacking: Array = record.get("tiles", []).filter(func(t): return not TileSource.ready(t.key))
	if lacking.is_empty():
		return ""
	screen.holding = true
	var fetcher := TileFetchController.new()
	fetcher.waiting.connect(func(s: float, _a: int): screen.caption = "THE MAP SERVER IS BUSY: ASKING AGAIN IN %d S..." % ceili(s))
	tree.root.add_child(fetcher)
	var why := ""
	for i in lacking.size():
		var key: String = lacking[i].key
		var which := "%s (%d OF %d)" % [key, i + 1, lacking.size()] if lacking.size() > 1 else key
		for layer in TileSource.BEFORE_LANDING:  # (one after another: the server is asked one thing at a time)
			screen.caption = ("FETCHING THE STREETS OF %s..." if layer == "osm" else "FETCHING THE WATER AND PARKS OF %s...") % which
			var got: Dictionary = await fetcher.fetch(key, TileSource.CACHE, layer)
			if not got.ok:
				why = "The map of %s couldn't be fetched: %s." % [key, got.error]
				break
		if why == "" and not TileSource.relief_missing(key).is_empty():  # (the lie of the land: where its market goes depends on it)
			screen.caption = "FETCHING THE HILLS OF %s..." % which
			var got: Dictionary = await fetcher.fetch_relief(key)
			if not got.ok:
				why = "The hills of %s couldn't be fetched: %s." % [key, got.error]
		if why != "":
			break
	fetcher.queue_free()
	screen.caption = LoadingScreen.PRINTING
	return why
