## A fingerprint of what the simulation does: a few worlds built and run headless, each saved (Snapshot) with every value at
## full precision, keys sorted. A refactor that should change nothing must leave every line the same; a diff of two runs'
## files shows what moved.
##   godot --headless --path . --script tools/fingerprint.gd -- [out=<dir>] [only=<name>]
## The worlds:
##   atoms  two grown atoms on the engine alone, one in full detail and one in summary, two game days
##   tile   the Bahnhofsviertel tile (no story), its atom grown and funded, half a day
##   story  the story's first town grown and funded, the hero investing, half a day
## Prints one line a world: its name, a hash of the save, the money, how many things, and how long it took (which is not
## hashed). With out=, writes <out>/<name>.json for diffing.
extends SceneTree


func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return fallback


func _initialize() -> void:
	var out := _arg("out", "")
	var only := _arg("only", "")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	for name in ["atoms", "tile", "story"]:
		if only != "" and only != name:
			continue
		var from := Time.get_ticks_msec()
		var w: World = call("_" + name)
		var doc := Snapshot.new(w).capture()
		doc["fingerprint"] = {"printed": w.ledger.printed, "total": w.total_money(), "time": w.clock.time,
			"drones": w.drones.size(), "visitors": w.visitors.size(), "machines": w.machines.size(), "bins": w.bins.size(),
			"road_points": w.roads.point_count() if w.roads != null else 0}
		var text := JSON.stringify(doc, "\t", true, true)
		if out != "":
			FileAccess.open(out.path_join(name + ".json"), FileAccess.WRITE).store_string(text)
		print("%-6s %s  printed $%.2f  total $%.2f  %d drones  %d machines  %d bins  (%.1f s)" % [name, text.md5_text(),
			w.ledger.printed, w.total_money(), w.drones.size(), w.machines.size(), w.bins.size(), (Time.get_ticks_msec() - from) / 1000.0])
	quit()


## Two grown atoms on the engine alone: "a" runs in full detail, "b" (far off) in summary.
func _atoms() -> World:
	var w := World.new(false)
	w.author = "fingerprint"
	Fixtures.grown_atom(w, "a", Vector2.ZERO)
	Fixtures.grown_atom(w, "b", Vector2(3000, 0))
	w.begin_play()
	Fixtures.fund(w, "a")
	Fixtures.fund(w, "b")
	w.zones.active = ["a"] as Array[String]
	for i in int(2 * Clock.DAY_SECONDS / 0.5):
		w.tick(0.5)
	return w


## A tile of the map with no story: its atom grown through its founders and funded, as a new game on it would be.
func _tile() -> World:
	var w := Fixtures.grown_tile(Fixtures.tile_landing())
	w.author = "fingerprint"
	w.begin_play()
	Fixtures.fund(w, Fixtures.tile_key())
	for i in int(0.5 * Clock.DAY_SECONDS / 0.5):
		w.tick(0.5)
	return w


## The story's first town, grown and funded, the hero investing in its baker and water seller (as test_away's town).
func _story() -> World:
	var sc := Fixtures.scenario()
	var w := sc.build()
	w.author = "fingerprint"
	w.add_player(sc.start, 25.0)
	Atom.grow(w, sc.market_city)
	w.begin_play()
	Fixtures.fund(w, w.zones.home_town)
	for d in [w.lodging.resident(sc.market_city, "bakery"), w.lodging.resident(sc.market_city, "water_stand")]:
		w.machine_of(d).working = true
		w.levels.give(d, 30.0)
		w.gun.invest(d)
	w.player.make_needless()
	for i in int(0.5 * Clock.DAY_SECONDS / 0.5):
		w.tick(0.5)
	return w
