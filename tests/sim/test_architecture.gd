## Sim tests: the shape of the code. It is in four spaces, each a top folder holding its features (README.md):
##   engine/  the simulation             (uses nothing above it)
##   npc/     what agents decide and do   (uses engine)
##   user/    the hero and the screens    (uses engine, npc)
##   story/   quests and the scripted cast (uses anything)
## Presentation is what draws (a view/ folder, or a file named for it: _view, _screen, ...) and what runs the scene (a node in
## a control/ folder or named _controller); everything else is model, and stays headless and rolls only the world's dice.
extends TestCase

const SPACES := ["engine", "npc", "user", "story"]  # in order: each may use the ones before it
## The composition roots, which wire every space together: the world (every space's systems into one model) and the game
## controller (the app: the hero's controls and screens, and the story's controllers and views). The only files allowed to name
## them all.
const ROOTS := ["res://engine/world.gd", "res://user/control/game_controller.gd"]
const VIEWS := ["_view.gd", "_rig.gd", "_model.gd", "_screen.gd", "_body.gd", "_projectile.gd", "crosshair.gd"]
const VIEW_DIR := "/view/"
## Controllers that are not nodes but put nodes up for whoever is one. (Any other such file is held to the models' rules.)
const BUILDERS := ["res://user/control/off_thread.gd", "res://user/control/world_views.gd", "res://user/saves/launch_controller.gd",
	"res://story/control/story_boot.gd", "res://story/control/story_views.gd"]
## Controllers whose own dice change nothing the model keeps count of by them: the aim's spread, the camera's shake, the wait
## before asking a busy map server again. (Every other controller uses the world's, so a game can be played again alike.)
const OWN_DICE := ["res://user/gun/gun_controller.gd", "res://user/hero/player_controller.gd", "res://user/landing/retrying_fetch_controller.gd"]
## What a model must never touch: scene nodes, input, the tree, or the view layer.
const FORBIDDEN := ["extends Node", "extends Control", "Input.", "get_tree()", "add_child(", "Camera3D", "MeshInstance3D", "StandardMaterial3D"]
## And what ties a model to the 3D world or the frame loop: the physics space, the navigation server, the scene's clock, the
## view layer's ground. (Looked for in the code only, not in comments or strings: a model may say what it does not use.)
const FORBIDDEN_CODE := ["Node3D", "Node2D", "PhysicsServer", "intersect_ray", "get_world_3d", "NavigationServer", "Engine.get_main_loop", "Time.get_ticks", "await "]
## (`Ground` the view's, not StoryGround, a model's own.)
const VIEW_GROUND := "(^|[^A-Za-z])Ground\\."
## A query of the hero's body, asked by the controllers (the crosshair's ray): it reads the physics space and keeps nothing.
const BODY_QUERIES := ["res://user/hero/aim.gd"]


func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d)))
	return out


func _is_view(path: String) -> bool:
	return path.contains(VIEW_DIR) or VIEWS.any(func(suffix): return path.ends_with(suffix))


func _is_controller(path: String) -> bool:
	return path.ends_with("_controller.gd") or path.contains("/control/")


func _is_presentation(path: String) -> bool:
	if _is_view(path):
		return true
	if not _is_controller(path):
		return false
	return path in BUILDERS or ClassDB.is_parent_class((load(path) as Script).get_instance_base_type(), "Node")


## Every script in the four spaces.
func _all() -> PackedStringArray:
	var out := PackedStringArray()
	for space in SPACES:
		out.append_array(_files("res://" + space))
	return out


## A script's code with its strings and comments taken out (so a name in a comment or a string is not a use of it).
func _code(path: String) -> String:
	var text := FileAccess.get_file_as_string(path)
	text = RegEx.create_from_string("\"(?:\\\\.|[^\"\\\\])*\"").sub(text, "\"\"", true)
	return RegEx.create_from_string("#[^\\n]*").sub(text, "", true)


func test_models_stay_headless_wherever_they_live() -> void:
	var scanned := 0
	var offenders := []
	for path in _all():
		if _is_presentation(path):
			continue
		scanned += 1
		var text := FileAccess.get_file_as_string(path)
		for bad in FORBIDDEN:
			if text.contains(bad):
				offenders.append("%s uses %s" % [path, bad])
		var code := _code(path)
		if path in BODY_QUERIES:
			continue
		for bad in FORBIDDEN_CODE:
			if code.contains(bad):
				offenders.append("%s uses %s" % [path, bad])
		if RegEx.create_from_string(VIEW_GROUND).search(code, 0) != null:
			offenders.append("%s uses the view's Ground" % path)
	check(scanned > 40, "scanned the model files (%d)" % scanned)
	check(offenders.is_empty(), "no model touches nodes, input or the tree %s" % str(offenders))


## Art is the views': the economy's model holds no colour. (The map's own colours, a route's `colour=`, are map data.) The one
## exception is the trade table, whose `look` section is data for the views (each space reads its own section of a trade's row).
const ECONOMY_MODEL := ["res://engine/core/", "res://engine/systems/"]
const COLOURED_DATA := ["res://engine/core/trades.gd"]


func test_no_model_holds_a_colour() -> void:
	var offenders := []
	for path in _all():
		if _is_presentation(path) or path in COLOURED_DATA or not (ECONOMY_DIRS + ECONOMY_MODEL).any(func(d): return path.begins_with(d)):
			continue
		if _code(path).contains("Color("):
			offenders.append(path.trim_prefix("res://"))
	check(offenders.is_empty(), "no model file names a colour (the views pick them) %s" % [offenders])


## The save names no class of a later space even in a string: what a system leaves out of a save is its own `DERIVED`.
func test_the_save_names_nothing_above_the_engine() -> void:
	var text := RegEx.create_from_string("#[^\\n]*").sub(FileAccess.get_file_as_string("res://engine/core/snapshot.gd"), "", true)
	var named := RegEx.create_from_string("(?m)^class_name\\s+(\\w+)")
	var found := []
	for path in _all():
		if path.begins_with("res://engine/"):
			continue
		var m := named.search(FileAccess.get_file_as_string(path))
		if m != null and RegEx.create_from_string("\\b%s\\b" % m.get_string(1)).search(text) != null:
			found.append(m.get_string(1))
	check(found.is_empty(), "Snapshot names no class of npc, user or story %s" % [found])


## The story adds what it knows to the map and seeds its people; it doesn't run the economy. Only its seeding (the scenario,
## its cast) and the developer's jumps may set a drone needless, fill or empty a stand, mend one, or give money by hand.
const STORY_SEEDING := ["res://story/town/scenario.gd", "res://story/town/cast.gd", "res://story/quests/dev_stage_controller.gd"]
const SIM_WRITES := "make_needless\\(|\\.(input|output)\\.(take|add)\\(|\\.working = |levels\\.give\\("


func test_the_story_seeds_but_does_not_run_the_economy() -> void:
	var writes := RegEx.create_from_string(SIM_WRITES)
	var offenders := []
	for path in _all():
		if path.begins_with("res://story/") and not path in STORY_SEEDING and writes.search(_code(path)) != null:
			offenders.append(path.trim_prefix("res://"))
	check(offenders.is_empty(), "nothing in the story but its seeding writes the economy's state %s" % [offenders])


func test_the_model_rolls_only_its_own_dice() -> void:
	var bare := RegEx.create_from_string("(?<![\\w.])(randf|randi|randf_range|randi_range)\\(|\\.shuffle\\(\\)")
	var offenders := []
	for path in _all():
		if _is_view(path) or path in OWN_DICE:
			continue
		var m := bare.search(_code(path))
		if m != null:
			offenders.append("%s: %s" % [path, m.get_string()])
	check(offenders.is_empty(), "no model or controller calls the global dice; it uses World.rng (or World.random() while seeding) %s" % str(offenders))


func test_a_tile_seeds_the_same_way_whatever_was_built_before_it() -> void:
	var one := World.new()
	one.build_zone = "16/34312/22237"
	var a := one.add_person(Vector2.ZERO, 5.0)
	var two := World.new()
	two.build_zone = "elsewhere"
	two.add_person(Vector2.ZERO, 5.0)
	two.build_zone = "16/34312/22237"
	var b := two.add_person(Vector2.ZERO, 5.0)
	check(a.uid == b.uid and a.uid == "16/34312/22237#0", "the first person of a tile has the same name in both worlds (%s)" % a.uid)
	check(a.bars == b.bars and a.heading == b.heading, "and rolled the same bars and heading")
	one.begin_play()
	var c := one.add_person(Vector2.ZERO)
	check(c.uid.begins_with(one.author + "/"), "after building, newcomers are named after the save's author (%s)" % c.uid)


## The engine on its own (World.new(false)): what a headless run on a map of anywhere needs, with no hero and no story. It has
## none of their systems, every system that takes a turn is the engine's or the people's, and an atom runs on it. (That a town
## keeps itself going for days on an engine-only world is founders.* and tile_landing.it_keeps_itself_going.)
func test_the_engine_runs_without_the_hero_or_the_story() -> void:
	var w := World.new(false)
	var later := _later_systems(World.new()).filter(func(f): return f.space >= 2 and f.name != "cast")  # (the cast: the world holds it for the story)
	var built: Array = later.filter(func(f): return w.get(f.name) != null).map(func(f): return f.name)
	check(later.size() >= 10 and built.is_empty(), "an engine-only world has none of the hero's or the story's %d systems %s" % [later.size(), built])
	var theirs := w._end_of_tick.filter(func(s): return not (s.get_script().resource_path.begins_with("res://engine/") or s.get_script().resource_path.begins_with("res://npc/")))
	check(theirs.is_empty(), "and every system that takes a turn is the engine's or the people's (%s)" % [theirs.map(func(s): return s.get_script().resource_path)])
	Fixtures.grown_atom(w)
	w.begin_play()
	Fixtures.fund(w, "atom")
	for i in 120:
		w.tick(1.0)
	check(Fixtures.sold(w, "atom") > 0 and is_equal_approx(w.total_money(), w.ledger.printed), "an atom trades on it, the money accounted for (%d sold in two minutes)" % Fixtures.sold(w, "atom"))
	var data: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	check(not data.systems.has("gun") and data.systems.has("lodging"), "and it saves only what it has")


## The three concerns, across the spaces: building the world from the map (the map's model and the city's views), the economy
## (people, machines, money and the goods between them), and the story. The world building names no part of the economy and the
## economy no part of the world building: they meet only in the composition roots and in what places things on the map (the
## landings and the tile's atom). Shared ground both may name: the road graph, footprints, tiles, navigation, walking, zones,
## the clock and names; and for views, Ground (the height of the street's surface, that every view stands its things on).
const WORLD_DIRS := ["res://engine/map/", "res://engine/view/world/"]
const ECONOMY_DIRS := ["res://engine/entities/", "res://engine/deposit/", "res://engine/salvage/", "res://engine/lodging/", "res://npc/agents/", "res://npc/medical/"]
const ECONOMY_CORE := ["Equity", "Catalog", "Atom", "Stacks", "Shelter", "MachineDef", "ItemDef", "Inventory", "Pricing", "Wealth", "Levels", "Ladder", "LevelDef", "Rank", "Heating", "Ledger"]
const SHARED := ["Ground"]
## Where they still meet, to be undone (README.md, "Open"): each "file uses Class".
const CONCERN_DEBT := []


func _classes_in(dirs: Array) -> Dictionary:
	var named := RegEx.create_from_string("(?m)^class_name\\s+(\\w+)")
	var out := {}
	for path in _all():
		if dirs.any(func(d): return path.begins_with(d)):
			var m := named.search(FileAccess.get_file_as_string(path))
			if m != null:
				out[m.get_string(1)] = true
	return out


func _uses(paths: Array, classes: Dictionary) -> Array:
	var word := RegEx.create_from_string("\\b[A-Z][A-Za-z0-9]+\\b")
	var out := []
	for path in paths:
		var seen := {}
		for w in word.search_all(_code(path)):
			var cls := w.get_string()
			if classes.has(cls) and not seen.has(cls):
				seen[cls] = true
				out.append("%s uses %s" % [path.trim_prefix("res://"), cls])
	return out


func _report(found: Array, debt: Array, what: String) -> void:
	var fresh := found.filter(func(f): return not debt.has(f))
	var paid := debt.filter(func(f): return not found.has(f))
	for f in fresh:
		note("      new: " + f)
	for f in paid:
		note("      no longer: " + f + " (take it off the list)")
	check(fresh.is_empty(), "%s: nothing new (%d new, %d still owed)" % [what, fresh.size(), debt.size() - paid.size()])
	check(paid.is_empty(), "%s: the list of debts is up to date (%d paid off)" % [what, paid.size()])


func test_world_building_and_the_economy_keep_apart() -> void:
	var economy := _classes_in(ECONOMY_DIRS)
	for c in ECONOMY_CORE:
		economy[c] = true
	var world := _classes_in(WORLD_DIRS)
	for c in SHARED:
		world.erase(c)
	var in_dirs := func(dirs: Array) -> Array: return Array(_all()).filter(func(p): return dirs.any(func(d): return p.begins_with(d)))
	var found := _uses(in_dirs.call(WORLD_DIRS), economy) + _uses(in_dirs.call(ECONOMY_DIRS), world)
	_report(found, CONCERN_DEBT, "world building and the economy")


## What the world `w` holds whose script is in a space: [{name (the field), space (its index in SPACES)}].
func _later_systems(w: World) -> Array:
	var out := []
	for p in w.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v: Variant = w.get(p.name)
			if v is Object and v.get_script() != null:
				out.append({"name": str(p.name), "space": SPACES.find(v.get_script().resource_path.trim_prefix("res://").get_slice("/", 0))})
	return out


## No space reaches into a later one's systems on the world by field: the class rule below can't see `world.quests`. The story's
## are looked for after any dot; the others', after the world. The roots may.
const WORLD_FIELDS_DEBT := []


func test_no_space_reads_a_later_ones_systems() -> void:
	var later := _later_systems(World.new())
	var found := []
	for path in _all():
		if path in ROOTS:
			continue
		var mine := SPACES.find(path.trim_prefix("res://").get_slice("/", 0))
		var code := _code(path)
		for f in later:
			if f.space <= mine:
				continue
			var before := "" if SPACES[f.space] == "story" else "\\b(?:_w|w|_world|world)"
			if RegEx.create_from_string("%s\\.%s\\b" % [before, f.name]).search(code) != null:
				found.append("%s uses world.%s" % [path.trim_prefix("res://"), f.name])
	check(later.size() > 20, "looked at the world's systems (%d)" % later.size())
	_report(found, WORLD_FIELDS_DEBT, "the later spaces' systems")


## Below the story, no place of the story's map by name or number: no OpenStreetMap ids, no Frankfurt names. (The new game's
## map picker may name the city it opens on.)
const STORY_NAMES := "EZB|Frankfurt|Battonn|Kaiserstra|Sonnemann|Hauptbahnhof|Paulskirche|Kaiserdom"
const STORY_LITERALS_DEBT := []


func test_nothing_below_the_story_names_the_storys_places() -> void:
	var id := RegEx.create_from_string("(?<![\\w.])\\d{7,10}(?![\\w.])")
	var place := RegEx.create_from_string(STORY_NAMES)
	var comment := RegEx.create_from_string("(?m)(^\\s*#.*$|\\s\\s#\\s.*$)")
	var found := []
	for path in _all():
		if path.begins_with("res://story/") or path == "res://user/landing/landing_screen.gd":
			continue
		var text := comment.sub(FileAccess.get_file_as_string(path), "", true)
		if id.search(text) != null:
			found.append("%s has an OSM id" % path.trim_prefix("res://"))
		if place.search(text) != null:
			found.append("%s names a story place" % path.trim_prefix("res://"))
	_report(found, STORY_LITERALS_DEBT, "the story's places")


## The rule of the spaces: a script names no class from a space after its own (story may name anything). The composition root
## is the one exception. A planted upward reference makes this fail.
func test_no_space_reaches_up() -> void:
	var space_of := {}  # class name -> the index of its space
	var word := RegEx.create_from_string("\\b[A-Z][A-Za-z0-9]+\\b")
	var named := RegEx.create_from_string("(?m)^class_name\\s+(\\w+)")
	for path in _all():
		var m := named.search(FileAccess.get_file_as_string(path))
		if m != null:
			space_of[m.get_string(1)] = SPACES.find(path.trim_prefix("res://").get_slice("/", 0))
	var offenders := []
	for path in _all():
		if path in ROOTS:
			continue
		var mine := SPACES.find(path.trim_prefix("res://").get_slice("/", 0))
		var seen := {}
		for w in word.search_all(_code(path)):
			var cls := w.get_string()
			if space_of.has(cls) and space_of[cls] > mine and not seen.has(cls):
				seen[cls] = true
				offenders.append("%s uses %s (%s)" % [path.trim_prefix("res://"), cls, SPACES[space_of[cls]]])
	note("    %d upward references" % offenders.size())
	for o in offenders:
		note("      " + o)
	check(offenders.is_empty(), "no script reaches up into a later space (%d do)" % offenders.size())


func test_the_end_of_tick_systems_each_take_their_turn_in_order() -> void:
	var w := World.new()
	check(w._end_of_tick.size() == 14, "fourteen systems take a turn after the drones (%d: the deposit has no turn of its own, it pays when bottles are handed in)" % w._end_of_tick.size())
	check(w._end_of_tick.all(func(s): return s.has_method("step")), "each one has a step")
	check(w._end_of_tick[0] is Hero and w._end_of_tick[1] is Transit and w._end_of_tick[w._end_of_tick.size() - 1] is Attention, "the hero first (their needs, where they are), then the bus; the gold glow last")
	w.add_player(Vector2(5, 5), 10.0)
	w.tick(1.0)
	check(w.clock.time > 0.0, "and a tick still runs them all without a fault")
