## The player's worlds: a folder each in `user://worlds/<id>/`, holding `world.json` (what the world is) and its own saves
## (`saves/`, SaveStore's). A world is the story, or a list of tiles that can grow:
## {id, name, story: bool, tiles: [{key, lat, lon}] (empty for the story, whose tiles are its own), created, played, and for a
## story its chapter: the one it begins at}.
## The tiles' order matters: the first is the one the world is called after, and new ones go on the end. Their maps are not
## kept here but in the tile cache, shared by every world (TileSource).
class_name WorldStore
extends RefCounted

const DIR := "user://worlds"
const MAX_PICK := 9  # tiles chosen at once, for a new world or to add to one
const FIRST_CHAPTER := 1    # where a new story world begins (StoryChapters.FIRST)
const OPENING_CHAPTER := 2  # where a story world with no chapter recorded began: at the crash (StoryChapters.SETTLING)


static func folder(id: String, dir := DIR) -> String:
	return dir.path_join(id)


## Where the world's saves are (SaveStore).
static func saves_dir(id: String, dir := DIR) -> String:
	return folder(id, dir).path_join("saves")


## A new world, not written yet (Launch writes it once its map is all here): the story, or `tiles` of the player's choosing.
## Without a name of its own it is given one.
static func fresh(name: String, story: bool, tiles: Array, dir := DIR) -> Dictionary:
	var now := Time.get_unix_time_from_system()
	var id := "world-%d" % int(now)
	var n := 1
	while DirAccess.dir_exists_absolute(folder(id, dir)):
		n += 1
		id = "world-%d-%d" % [int(now), n]
	var called := name.strip_edges()
	if called == "":
		called = _unused("The story" if story else "World", dir)
	var out := {"id": id, "name": called, "story": story, "tiles": [] if story else tiles.duplicate(true), "created": now, "played": now}
	if story:
		out["chapter"] = FIRST_CHAPTER  # ("Begin story" starts the story at its first chapter; a record with none began at the crash: OPENING_CHAPTER)
	return out


# `base`, or the first of "base 2", "base 3", ... that no world is called.
static func _unused(base: String, dir: String) -> String:
	var taken := list(dir).map(func(e): return e.world.name)
	var out := base
	var n := 1
	while out in taken:
		n += 1
		out = "%s %d" % [base, n]
	return out


## `world` with the tiles `more` on the end (those it lacks).
static func with_tiles(world: Dictionary, more: Array) -> Dictionary:
	var out := world.duplicate(true)
	for t in more:
		if not out.tiles.any(func(h): return h.key == t.key):
			out.tiles.append(t.duplicate())
	return out


## Why the tile `key` can't be chosen, for a world that has the tiles `have` and with `picks` chosen already ("" when it can):
## a world keeps to one region (its positions are metres in it: TileKey), and only so many are chosen at once.
static func why_not(have: Array, picks: Array, key: String) -> String:
	if have.any(func(t): return t.key == key):
		return "The world has that tile already."
	var all := have + picks
	if not all.is_empty() and TileKey.region_of(all[0].key) != TileKey.region_of(key):
		return "That tile is in another grid square: a world keeps to one, about 25 km across."
	if picks.size() >= MAX_PICK:
		return "Up to %d tiles at once. Click a chosen one to take it off." % MAX_PICK
	return ""


## What the game builds the world from (TileLanding.spec's shape).
static func spec(world: Dictionary) -> Dictionary:
	if world.story:
		return {"kind": "story", "chapter": int(world.get("chapter", OPENING_CHAPTER))}
	return {"kind": "world", "tiles": world.tiles}


## Writes the world's record (to a temporary file, then renamed over the old one).
static func write(world: Dictionary, dir := DIR) -> bool:
	var into := folder(world.id, dir)
	DirAccess.make_dir_recursive_absolute(into)
	var final := into.path_join("world.json")
	var f := FileAccess.open(final + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(world, "\t"))
	f.close()
	return DirAccess.rename_absolute(final + ".tmp", final) == OK


## The record of the world `id`, or {} if it is missing or damaged.
static func read(id: String, dir := DIR) -> Dictionary:
	var file := folder(id, dir).path_join("world.json")
	if not FileAccess.file_exists(file):
		return {}
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not (doc is Dictionary and doc.has("name") and doc.has("story") and doc.has("tiles")):
		return {}
	if not doc.story and (doc.tiles as Array).is_empty():
		return {}
	doc["id"] = id
	return doc


## Every world, the one played or saved last first: [{world (its record), saves (SaveStore.list, newest first)}].
static func list(dir := DIR) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for id in DirAccess.get_directories_at(dir):
		var world := read(id, dir)
		if not world.is_empty():
			out.append({"world": world, "saves": SaveStore.list(saves_dir(id, dir))})
	var last := func(e: Dictionary) -> float:
		return maxf(float(e.world.get("played", 0.0)), 0.0 if e.saves.is_empty() else float(e.saves[0].saved_at))
	out.sort_custom(func(a, b): return last.call(a) > last.call(b))
	return out


## Deletes the world `id` with all its saves. (Nothing else: its tiles stay in the cache.)
static func delete(id: String, dir := DIR) -> void:
	if id == "" or not id.is_valid_filename():
		return
	for inner in [saves_dir(id, dir), folder(id, dir)]:
		if DirAccess.dir_exists_absolute(inner):
			for f in DirAccess.get_files_at(inner):
				DirAccess.remove_absolute(inner.path_join(f))
			DirAccess.remove_absolute(inner)
