## Shared builders for the sim tests: little towns, a clinic, the Frankfurt map, and ways to run the clock.
class_name Fixtures
extends RefCounted

static var _district := {}
static var _joined := {}
static var _first: Scenario  # whose kerbs the rest share


## The story's tiles, read once per test process (parsing them again in every test that needs them was most of their time).
## Treat them as read-only.
static func story_tiles() -> Dictionary:
	if _district.is_empty():
		_district = StoryGround.load_tiles()
	return _district


## The story's scenario on its tiles, littered only where its towns are (LeanStory).
static func scenario() -> Scenario:
	return _with_kerbs(LeanStory.new(story_tiles()))


## The story as the game builds it.
static func full_story() -> Scenario:
	return _with_kerbs(Scenario.new(story_tiles()))


## The story's tiles as one map (StoryGround.amended, joined), made once per test process. Read-only.
static func district() -> Dictionary:
	if _joined.is_empty():
		_joined = scenario().district
	return _joined


# The story's kerbs are the same every time and nothing writes them: made for the first scenario, shared with the rest.
static func _with_kerbs(sc: Scenario) -> Scenario:
	if _first == null:
		sc.kerbs()
		_first = sc
	sc._kerbs = _first.kerbs()
	for i in sc.places.size():
		sc.places[i].kerbs = _first.places[i].kerbs  # (each tile's own, which the city is drawn from)
	return sc


## A tile with no story, offline: the zoom-16 tile round the Bahnhofsviertel, imported from the raw OpenStreetMap extract the
## Frankfurt map was made from (it covers the whole tile). Where the hero lands: TILE_LAT, TILE_LON.
const TILE_LAT := 50.1086307
const TILE_LON := 8.6687641
static var _tile_raw := {}


static func tile_key() -> String:
	return TileKey.of(TILE_LAT, TILE_LON)


static func tile_raw() -> Dictionary:
	if _tile_raw.is_empty():
		_tile_raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/raw/bahnhofsviertel_raw.json"))
	return _tile_raw


static func tile_district() -> Dictionary:
	return OsmImport.tile(tile_raw(), tile_key())


static func tile_landing() -> TileLanding:
	return TileLanding.new(tile_key(), tile_district(), TILE_LAT, TILE_LON)


## The point a fraction (`fx`, `fy`) of the way across the fixture tile's square.
static func tile_point(fx: float, fy: float) -> Vector2:
	var r := TileKey.rect(tile_key())
	return r.position + r.size * Vector2(fx, fy)


## Three neighbouring tiles of the story's, for worlds that need their maps in a cache.
const CACHED := ["16/34345/22195", "16/34346/22195", "16/34347/22195"]


## Puts the maps of the tiles `keys` (some of the story's) in the cache `dir` as if fetched, on flat ground: what a world
## needs before anyone lands on it, offline.
static func cache_tiles(keys: Array, dir := TileSource.CACHE) -> void:
	var flat := Image.create_empty(Terrain.PIXELS, Terrain.PIXELS, false, Image.FORMAT_RGB8)
	flat.fill(Color8(128, 0, 0))  # (Terrarium's sea level)
	var png := flat.save_png_to_buffer()
	for k in keys:
		for layer in TileSource.BEFORE_LANDING:
			TileSource.store(k, FileAccess.get_file_as_string(TileSource.path(k, StoryGround.TILES, layer)), dir, layer)
		for t in TileSource.relief_missing(k, dir):
			TileSource.store_relief(t, png, dir)


## The keys of `n` tiles in a row going east, the fixture tile first.
static func tile_keys(n := 2) -> Array:
	var at := TileKey.parse(tile_key())
	return range(n).map(func(i): return TileKey.key(at.x + i, at.y))


## `thing` (a district, or anything in one) with every point of it `by` metres over: a neighbouring tile's map, made of the
## fixture tile's.
static func moved(thing: Variant, by: Vector2, key := "") -> Variant:
	if thing is Vector2:
		return thing + by
	if thing is PackedVector2Array:
		return Transform2D(0.0, by) * (thing as PackedVector2Array)
	if thing is Dictionary:
		var out := {}
		for k in thing:
			out[k] = moved(thing[k], by, str(k))
		return out
	if thing is Array:
		if key in ["poly", "pts", "bounds"] and not thing.is_empty() and (thing[0] is float or thing[0] is int):
			var flat: Array = thing.duplicate()
			for i in range(0, flat.size() - 1, 2):
				flat[i] += by.x
				flat[i + 1] += by.y
			return flat
		return thing.map(func(v): return moved(v, by, key))
	return thing


## An atom in `zone` grown through all its founders (as the hero would, a tent at a time: Atom.grow). Returns its tent city.
static func grown_atom(w: World, zone := "atom", at := Vector2.ZERO) -> Machine:
	var city := Atom.seed(w, zone, at)
	Atom.grow(w, city)
	return city


const FUND_OVER := 5.0  # what the hero gives an owner over their repair and reserve


## The hero gets `zone`'s found town going: each owner is given (new money, as the gun gives it: Levels.give) what it takes to
## repair their stand if it is wrecked, keep their reserve, and a little over. Call after World.begin_play (or before, to seed
## it with the money).
static func fund(w: World, zone: String) -> void:
	for d in w.zones.drones_in(zone):
		if d.kind == "vendor" and not d.needless:  # (a farmer lives on nothing)
			var m := w.machine_of(d)
			w.levels.give(d, (0.0 if m.working else m.repair_cost) + Drone.RESERVE + FUND_OVER)


## The tile's world, its atom grown through all its founders.
static func grown_tile(landing: TileLanding) -> World:
	var w := landing.build()
	Atom.grow(w, tent_city(w, landing.key))
	return w


## `m` at `level`, as if it had paid for it and had its materials (the rule itself is test_levels').
static func raise(m: Machine, level := 2) -> void:
	m.rank.level = level
	m.rank.ordered_to = level
	for at in range(2, level + 1):  # (and takes what each level opens, as the player might)
		for p in m.def().ladder.rows[at - 1].opens:
			m.rank.picks.append([at, "open", p])
	m.refit()


## Runner `d` at their next level: paid for, the parts in hand, and Levels takes it from there.
static func raise_runner(w: World, d: Drone) -> void:
	var next := Runner.LADDER.next(d.runner.rank.level)
	d.runner.rank.ordered_to = d.runner.rank.level + 1
	d.wallet += Ladder.price(d.runner.rank.level + 1)  # (the price is paid as the level is reached)
	for item in next.materials:
		d.runner.parts.add(item, int(next.materials[item]))
	w.levels.step(1.0)


## The tent city of `zone` (its first).
static func tent_city(w: World, zone: String) -> Machine:
	return w.zones.machines_in(zone).filter(func(m): return m.residence != null)[0]


static func run(w: World, seconds: int, keep_fed := false) -> void:
	for i in seconds:
		if keep_fed:
			for d in w.drones:
				d.bars = {"hunger": 1.0, "thirst": 1.0, "warmth": 1.0}
		w.tick(1.0)


## Ticks until `done` is true; returns the seconds it took, or -1.
static func until(w: World, done: Callable, max_seconds: int) -> int:
	for i in max_seconds:
		w.tick(1.0)
		if done.call():
			return i
	return -1


static func bars(h: float, t: float, wm: float) -> Dictionary:
	return {"hunger": h, "thirst": t, "warmth": wm}


## Every dollar in the world is one that was printed: none made or lost on the way.
static func accounted(w: World) -> bool:
	return is_equal_approx(w.total_money(), w.ledger.printed)


## Puts the zones made so far out of the hero's sight, so they go on in summary: someone with no needs far off at `at`, in a
## zone of their own that is the only active one. (What is built after this belongs to that zone.)
static func hero_elsewhere(w: World, at := Vector2(9000, 0)) -> void:
	w.build_zone = "elsewhere"
	w.add_person(at).make_needless()
	w.zones.active = ["elsewhere"] as Array[String]


## A skater at `at` on the board, rolling at 8 m/s in the air over `kerbs`, about to come down.
static func skater(kerbs: Kerbs, at: Vector2, cash := 0.0) -> World:
	var w := World.new()
	w.add_player(at, cash)
	w.player.gear.add("skateboard", 1)
	w.kerbs = kerbs
	w.skating.mount()
	w.skating.speed = 8.0
	w.skating.in_air = true
	return w


## The skating input of a board coming down `height` up, going `heading`.
static func coming_down(height := 0.4, heading := Vector2.RIGHT) -> Dictionary:
	return {"height": height, "heading": heading, "falling": true}


# ---------------------------------------------------------------- the foundation


static func sold(w: World, zone: String) -> int:
	var n := 0
	for m in w.zones.machines_in(zone):
		n += m.sold_total
	return n


static func shop_world() -> Array:
	var w := World.new()
	var baker := w.add_vendor("bakery", Vector2(3, 0))
	var p := w.add_player(Vector2(0, 0))
	p.carry.counts.clear()  # these tests are about buying; the starting kit has its own test
	return [w, baker, w.machine_of(baker), p]


static func spread(points: Array) -> float:
	var low := INF
	for i in points.size():
		for j in range(i + 1, points.size()):
			low = minf(low, (points[i] as Vector2).distance_to(points[j]))
	return low


## A bakery short of what its bread is made of, an organics bin full of it, and a runner between, and a bottle depot (whose
## fund the leftovers' worth is paid into): [w, bin, baker, bakery, runner, attendant].
static func runner_world(owner_wallet := 40.0, runner_wallet := 20.0) -> Array:
	var w := World.new()
	var clerk := w.add_bottle_depot(Vector2(-20, 0))
	var bin := w.add_bin("organics", Vector2(0, 0), 40)
	var baker := w.add_vendor("bakery", Vector2(30, 0), owner_wallet)
	var bakery := w.machine_of(baker)
	bakery.input.take("leftovers", bakery.input.count("leftovers"))  # its leftovers are out
	var runner := w.add_runner(Vector2(2, 3), runner_wallet)
	for d in w.drones:
		d.bars = Fixtures.bars(1.0, 1.0, 1.0)
	return [w, bin, baker, bakery, runner, clerk]


static func l_road() -> RoadGraph:
	var g := RoadGraph.new()
	g.add_polyline(PackedVector2Array([Vector2(0, 0), Vector2(25, 0), Vector2(50, 0), Vector2(50, 25), Vector2(50, 50)]))
	return g


static func clinic() -> World:
	var w := World.new()
	w.add_hospital(Vector2(0, 20), Vector2(0, -1))  # a tent at (0,20), the street to its north
	return w


## A business that buys from another: a snack bar that makes a roll of the bakery's bread and some leftovers (no
## business in the game does, yet). Added to the Catalog by this, and taken out again by `remove_snack_bar`.
static func add_snack_bar() -> MachineDef:
	Catalog.add_item(ItemDef.new("roll", "food", 0.0, 0.9))
	var bar := MachineDef.new("snack_bar", "Snack bar", "roll")
	bar.inputs = {"bread": 1, "leftovers": 1}
	bar.cap = 20
	bar.repair = 40.0
	Catalog.add_machine(bar)
	return bar


static func remove_snack_bar() -> void:
	Catalog.remove("roll")
	Catalog.remove("snack_bar")


static func empty_shops(w: World) -> void:
	for m in w.machines:
		for raw in m.recipe:
			m.input.take(raw, 1000)


static func hungry_crowd(w: World, n: int) -> void:
	for i in n:
		var d := w.add_person(Vector2(randf_range(-10, 10), randf_range(5, 15)), 20.0)
		d.bars = Fixtures.bars(0.2, 1.0, 1.0)


static func made(w: World) -> int:
	var n := 0
	for m in w.machines:
		n += m.crafted_total
	return n


## A Landform over `rect` whose ground is `height` (a callable of the point), with no streets or buildings of its own: hills
## for the sim's tests, without elevation tiles.
static func landform(rect: Rect2, height: Callable) -> Landform:
	var f := Landform.new()
	f.flat = false
	var origin := (rect.position / Landform.CELL).floor() * Landform.CELL
	f.cols = ceili((rect.end.x - origin.x) / Landform.CELL) + 1
	f.rows = ceili((rect.end.y - origin.y) / Landform.CELL) + 1
	f.rect = Rect2(origin, Vector2(f.cols - 1, f.rows - 1) * Landform.CELL)
	f.land.resize(f.cols * f.rows)
	for j in f.rows:
		for i in f.cols:
			f.land[j * f.cols + i] = float(height.call(f.point(i, j)))
	f.surface = f.land.duplicate()
	f.ground = f.land.duplicate()
	f._mark_plain()
	return f


## A plane rising `rise` (rise over run, x east and y south) over `rect`.
static func tilted(rect: Rect2, rise: Vector2) -> Landform:
	return landform(rect, func(p: Vector2) -> float: return 100.0 + rise.dot(p - rect.position))
