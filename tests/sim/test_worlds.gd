## Sim tests: the player's worlds (WorldStore): made, listed and deleted, each with saves of its own; which tiles may be chosen
## for one; and a world that has grown since its save, whose new tiles join it (TileLanding).
extends TestCase

const DIR := "user://test_worlds"
const CACHE := "user://test_world_tiles_cache"


func _clean() -> void:
	for e in WorldStore.list(DIR):
		WorldStore.delete(e.world.id, DIR)


func _tile(key: String) -> Dictionary:
	var at: Array = TileKey.middle(key)
	return {"key": key, "lat": at[0], "lon": at[1]}


func test_a_world_is_made_listed_and_deleted_with_its_saves() -> void:
	_clean()
	var a := WorldStore.fresh("", false, [_tile(Fixtures.CACHED[0])], DIR)
	check(a.name == "World" and not a.story and a.tiles.size() == 1 and WorldStore.list(DIR).is_empty(), "a new world is named, and nothing is written yet")
	a.played = 100.0
	check(WorldStore.write(a, DIR) and WorldStore.read(a.id, DIR).tiles[0].key == Fixtures.CACHED[0], "written, it reads back")
	var b := WorldStore.fresh("", false, [_tile(Fixtures.CACHED[1])], DIR)
	check(b.id != a.id and b.name == "World 2", "the next has a folder and a name of its own (%s)" % b.name)
	b.played = 200.0
	WorldStore.write(b, DIR)
	var story := WorldStore.fresh("  My Frankfurt ", true, [_tile(Fixtures.CACHED[0])], DIR)
	check(story.name == "My Frankfurt" and story.tiles.is_empty() and WorldStore.spec(story) == {"kind": "story", "chapter": 1}, "the story's world keeps no tiles of its own, and begins at chapter 1")
	check(WorldStore.spec(a) == {"kind": "world", "tiles": a.tiles}, "any other is built of its tiles")
	check(WorldStore.list(DIR).map(func(e): return e.world.id) == [b.id, a.id], "the one played last is listed first")
	var w := World.new()
	check(SaveStore.write("manual", w, {}, WorldStore.saves_dir(a.id, DIR), WorldStore.spec(a)), "a save goes in the world's own folder")
	var listed := WorldStore.list(DIR)
	check(listed[0].world.id == a.id and listed[0].saves.size() == 1 and listed[1].saves.is_empty(), "which is then the newest, and the only one with a save")
	FileAccess.open(WorldStore.folder(b.id, DIR).path_join("world.json"), FileAccess.WRITE).store_string("{ not json")
	check(WorldStore.list(DIR).size() == 1, "a damaged one is not listed")
	WorldStore.delete("../test_worlds", DIR)
	check(WorldStore.list(DIR).size() == 1, "nothing but a world's own folder can be deleted")
	WorldStore.delete(a.id, DIR)
	check(WorldStore.list(DIR).is_empty() and not DirAccess.dir_exists_absolute(WorldStore.folder(a.id, DIR)), "deleted, it is gone with its saves")
	DirAccess.remove_absolute(WorldStore.folder(b.id, DIR).path_join("world.json"))
	DirAccess.remove_absolute(WorldStore.folder(b.id, DIR))


func test_tiles_are_chosen_from_one_region_so_many_at_once() -> void:
	var have := [_tile(Fixtures.CACHED[0])]
	check(WorldStore.why_not([], [], Fixtures.CACHED[0]) == "", "any tile may be the first")
	check(WorldStore.why_not(have, [], Fixtures.CACHED[0]) != "", "not one the world has")
	check(WorldStore.why_not(have, [], Fixtures.CACHED[1]) == "", "its neighbour may join it")
	var far := TileKey.of(40.0, -74.0)
	check(WorldStore.why_not(have, [], far) != "" and WorldStore.why_not([], have, far) != "", "one from another region may not")
	var nine: Array = Fixtures.tile_keys(WorldStore.MAX_PICK).map(_tile)
	check(WorldStore.why_not([], nine, Fixtures.tile_keys(WorldStore.MAX_PICK + 1).back()) != "", "nor a tenth at once")
	var world := {"id": "x", "name": "x", "story": false, "tiles": have}
	var grown := WorldStore.with_tiles(world, [have[0], _tile(Fixtures.CACHED[1])])
	check(grown.tiles.map(func(t): return t.key) == Fixtures.CACHED.slice(0, 2) and world.tiles.size() == 1, "new tiles go on the end, once, in a copy")


func test_tiles_added_since_a_save_join_it_after_it() -> void:
	Fixtures.cache_tiles(Fixtures.CACHED.slice(0, 2), CACHE)
	var one := {"kind": "world", "tiles": [_tile(Fixtures.CACHED[0])]}
	var two := {"kind": "world", "tiles": [_tile(Fixtures.CACHED[0]), _tile(Fixtures.CACHED[1])]}
	var fresh := TileLanding.of_spec(two, CACHE)
	check(fresh != null and not fresh.places[1].pending, "a new game has all its tiles from the start")
	var first := TileLanding.of_spec(one, CACHE)
	var w := first.build()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var grown := TileLanding.of_spec(two, CACHE, first.spec().tiles)
	check(not grown.places[0].pending and grown.places[1].pending, "a tile the save hasn't is still to join")
	var w2 := grown.build()
	check(w2.zones.machines_in(Fixtures.CACHED[1]).is_empty(), "nothing of it is seeded before the save is in")
	Snapshot.new(w2).apply(saved)
	check(grown.settle(w2) and w2.zones.machines_in(Fixtures.CACHED[1]).size() == 1, "then it is, with its tent city")
	check(w2.zones.machines_in(Fixtures.CACHED[0]).size() == 1, "beside what the save had")
