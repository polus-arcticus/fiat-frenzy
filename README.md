# Fiat Frenzy

A first-person game about money, set in Frankfurt's abandoned station district (the Bahnhofsviertel, from OpenStreetMap).
Everyone left is broke, hungry and cold, and the hero has a money gun that cannot be put down. Gift money and people buy food,
fix their stands and get by. Invest and you own a share of what they make. The town is a Planet Crafter-style automation with
people as the drones, and it grows: every business is a trade that climbs levels, with money and materials. The undertone is that the
gun is a curse (see `docs/story.md`).

## Where to read

| doc | what |
|---|---|
| [docs/ENGINE.md](docs/ENGINE.md) | **the rules of the simulation**: agents, assets, levels, needs, prices, money, zones, saves (start here) |
| [docs/balance.md](docs/balance.md) | what the benches measured, and the fixes they led to |
| [docs/upgrade_trees.md](docs/upgrade_trees.md) | every trade's ladder, built and to come |
| [docs/player.md](docs/player.md) | the controls, the gun, the screens and the vehicles |
| [docs/story.md](docs/story.md) | the design note, the map, the places, the quests, the scripted cast |
| [docs/coop.md](docs/coop.md) | tiles, heroes, and co-op to come |
| [docs/review.md](docs/review.md) | the code review: what holds up, the four code spaces, what is still open |

## Run

	~/app-port/Godot_v4.7.2-stable_linux.x86_64 --path .                   # the game (Space skips the intro)
	~/app-port/Godot_v4.7.2-stable_linux.x86_64 --path . -- --skip-intro   # start with the gun in hand
	~/app-port/Godot_v4.7.2-stable_linux.x86_64 --path . -- --skip-intro --stage=gate   # jump ahead (docs/story.md)
	~/app-port/Godot_v4.7.2-stable_linux.x86_64 --path . -- --tiles=16/x/y,16/x/y       # a new game on cached tiles, no world

The keys are in `docs/player.md`: WASD, the mouse to spray, E to use a stand or tent, Tab for the bag, Q to talk, M for the map,
F3 for the inspector.

**Worlds.** The game opens on your worlds, each with its own saves (`user://worlds`): play one, load another of its saves,
add tiles to it or delete it, or create a new one. A new world is the story, or up to nine tiles chosen on a globe (or a flat
map over the north pole) with the game's tile grid on it (`TileKey`: zoom-16 tiles, about 390 m across at Frankfurt).
Everyone who picks a place in the same tile gets the same streets, and the same point in it the same market. The game uses the network
for three things, all public services:
- the picker's map pictures, from `https://tile.openstreetmap.org/{z}/{x}/{y}.png`, two at a time, only where you look, kept
  in `user://maptiles`;
- a tile's map from OpenStreetMap's Overpass (`https://overpass-api.de/api/interpreter`), two requests per tile, ever, both
  before you land (kept in `user://tiles`):
  - its buildings and streets;
  - its land: water (solid), parks (where camps go), farms, tracks and routes, and the street's furniture as points (lamps,
	stops, signs, bike stands, benches, bins and fountains), cut to the tile's box by the server. Trees are scattered with the
	tile's own dice, not fetched. (Its file is named by the version of its query: a tile cached with an older one fetches it
	once more.)
- its hills, as elevation pictures from AWS's public bucket
  (`https://s3.amazonaws.com/elevation-tiles-prod/terrarium/14/x/y.png`), one to four per tile, shared with its neighbours.

Every request backs off exponentially when the server is busy (`Backoff`: 2 s doubling to 60 s, with jitter; `Retry-After`
honoured). Nothing about the player is sent.

## How it is built

**Model, view, controller.**
- The model is headless: no nodes, no input, no rendering. Views only read it. Controllers turn input into calls on it.
  `tests/sim/test_architecture.gd` checks that model files never touch the scene tree, and that models and controllers roll
  only the world's dice (`World.rng`; the views, and three listed controllers, may roll their own).
- `World` (`engine/world.gd`) is the model's composition root. It holds the state and owns the systems. Each system is one rule set, a
  `RefCounted` that takes the world; if it needs a turn each tick, it is in `World._end_of_tick` with a `step(dt)`.
- **The engine runs on its own.** `World.new(false)` is the simulation and its people only. It has none of the hero's or the
  story's systems, and it is what the benches and a map of anywhere run on (`test_the_engine_runs_without_the_hero_or_the_story`).
  The game's world, `World.new()`, adds the hero's and the story's systems. The hero's own turn (their needs, their zone) is the
  `Hero` system's. The engine only knows which zone they are in (`Zones.zone_for`).
- Composition, not inheritance: components (Equity, Shelter, Growth, a runner's `Runner`, a tent city's `Residence`) are held
  by things, null where a thing has no such role, and systems by the world. Money is a
  number, never an item.

**Four spaces, one top folder each**: `engine/` (the simulation), `npc/` (what agents decide and do), `user/` (the hero and the
screens) and `story/` (the scenario, quests and cast); what each holds is in `docs/review.md`. The dependencies point down: a
script names no class from a space after its own, and `test_architecture` fails on an upward reference. Inside a space,
features have their own folders (`user/gun/`, `story/sage/`), with model, view and controller side by side. Presentation is
what draws (a `view/` folder, or a name ending `_view`, `_screen`, ...) and what runs the scene (a node in a `control/` folder or
named `_controller`); everything else is headless model.

**Two composition roots** may name every space: `engine/world.gd` (it owns every system) and `user/control/game_controller.gd`
(it builds the app). Everywhere else, the user space reaches the story only through shapes the user space defines:
- `QuestShelf`, a world's quests as data, which the story fills with its own (`QuestBook`) and their words;
- `InteractionController.add_verb`, which the story's talks use (`StoryVerbs`);
- `PauseScreen.has_log` and its `log_requested`, which the story's quest log answers.

The world holds the story's scripted cast (`World.cast`, a story `Cast`) without looking inside.

**Conventions that keep it honest.**
- **Each fact is defined once.** Prices, rates and costs live in the Catalog (`engine/core/catalog.gd`); each business's levels in its
  ladder (`MachineDef.ladder`, `Runner.LADDER`).
- **Money is conserved.** New money enters only by the gun, the seed or the deposit on bottles, all counted in `Ledger.printed`
  (passersby carry theirs in and out). Every test that moves money checks `total_money == ledger.printed`.
- **Everything has a uid** (`World.mint`): `<zone>#n` while the map is seeded, `<author>/n` in play. References are uids.
- **Screens never switch the controls or the mouse themselves.** They register with `ScreenStack`, which also owns Esc.
- **Conversations are run by a controller** that sets `DialogueScreen.handler`, so two conversations never answer each other's
  screens.

**Adding a feature:**
1. Pick its space (what it may depend on decides it), and make `<space>/<name>/` with its model (a system that takes the
   `World`), its view and its controller.
2. In `engine/world.gd`: add a typed field and a `.new(self)`. If it ticks, add it to `_end_of_tick`. If it has state, add it to
   `World.SAVED`. That one list is what Snapshot saves.
3. Its controller is made in `GameController`. New things it makes in play go in `World.arrivals`, and views appear for them
   (`WorldViews.add`).
4. Run `godot --headless --path . --import` after adding a `class_name`.

## Tests

	tools/test.sh                    # everything, about 35 s: all at once
	tools/test.sh sim --only=levels  # the sim tests whose name contains "levels", in one process
	tools/test.sh scene | intro | menu  # one suite
	tools/test.sh slow               # the slow tier (test_slow_*): the long simulations
	godot --headless --path . --script tests/run.gd -- [--only=x] [--verbose] [--update-manifest] [--shard=i/n] [--slow]

- **The sim suite** (`tests/sim/test_*.gd`, and the story's own in `tests/story/`): one method per test, extending `TestCase` and
  calling `check(ok, what)`, with the builders in `tests/support/fixtures.gd`. The runner reseeds the RNG before each test, so any
  test can run alone, and prints each one's time.
- **The slow tier**: a method named `test_slow_*` runs only with `--slow`. It holds the long simulations (a season, a town in
  summary beside one in full).
- **`tests/expected_checks.json`** holds how many checks each test makes, both tiers. A test that dies partway fails by name. After
  adding tests, run with `--update-manifest` (and `--slow --update-manifest` for the slow tier) and read the diff.
- **The architecture guards** (`test_architecture`): the spaces only reach down, by class name and by the world's fields
  (`world.hero`, `world.quests`...); the world building (engine/map, the city's views) and the economy name no part of each
  other; nothing below the story names its places (OSM ids, Frankfurt's streets). Each has a list of the debts still owed: a new
  one fails, and so does one paid off but left on the list.
- **The scene suite** (`tests/smoke_scene.gd`, sections `tests/scene/s*.gd`) drives the real game headless, and prints its slowest
  sections. **The intro suite** (`smoke_intro.gd`) plays the helicopter crash. **The menu suite** (`smoke_menu.gd`) creates,
  plays, grows and deletes worlds through the title and the map.
- **The story in tests** is littered with bins in its towns only (`LeanStory`, `Fixtures.scenario`), which is much quicker;
  `Fixtures.full_story` and the intro suite build it as the game does.
- **Timing.** Both run with `--fixed-fps 60`, so frames don't wait on the clock. Each process has a 120 s timeout, because a
  script that does not compile leaves Godot waiting instead of quitting.

## Tools

- `tools/probe_camp.gd`, `tools/epoch.gd`, `tools/bench_*.gd`: the economy over days and a year, many towns, hills
  (`docs/balance.md`).
- `tools/capture*.gd`: windowed screenshots of one thing each, `-- <output dir>`. A new one extends `CaptureTool`
  (`tools/capture_tool.gd`) and writes only its `_run()`. **Running the game or a tool by hand writes saves**: give it its own
  `XDG_DATA_HOME` to keep yours.
- `tools/probe_*.gd`: one question each, asked of the model.
- `tools/check_stages.gd`: every developer jump.
- The story's map, from OpenStreetMap (the public Overpass API; each fetch says so first): `tools/story_map.gd` fetches its
  buildings, parts and streets and tram line 11, `tools/story_land.gd` its land (water, green, street furniture, tracks),
  and `tools/story_tiles.gd` cuts them into its tiles, `data/story_tiles/` (no network).
- `tools/make_tile.gd -- lat=… lon=… [days=N] [offline] [png=…]`: fetch (or read from the cache) a tile, put its atom on it
  and run it; `png=` also draws its relief.
- `tools/capture_globe.gd`, `tools/capture_newgame.gd`: the map a world is made on, and the menu walked through.
- `tools/capture_tiles.gd -- <dir> keys=…`: several tiles side by side, their seams, load time and frame rate.
- `tools/capture_grow.gd`: a world started on one tile, saved, then grown by another.
