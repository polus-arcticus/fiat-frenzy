# Fiat Frenzy

A first-person game about money, built in Godot 4.7 on real streets from OpenStreetMap. Everyone left is broke, hungry and
cold, and the hero has a money gun. Gift money and people buy food, mend their stands and get by; invest and you own a share
of what they make. Each town is an automation with people as the drones, and it grows by the trades' levels.

**The gun is a curse**, never said outright, and every feature leans that way: it can't be put down; people ask for bills,
never for the gun; collapsing loses the money, not the gun; nobody at the European Central Bank takes or names it. The end is
inflation, however well it is played; what was printed for (learning and the welfare of many, or vice) decides which ending.

## Run

	~/app-port/Godot_v4.7.2-stable_linux.x86_64 --path .                  # the game (Space or Enter skips the intro)
	... --path . -- --skip-intro                       # start with the gun in hand
	... --path . -- --skip-intro --stage=gate          # developer jumps: offer breakdown repaired gate inside desk lift room
	... --path . -- --grown                            # the story's first town with all its workers
	... --path . -- --tiles=16/x/y,16/x/y              # a game on cached tiles, with no world
	... --path . -- --load=autosave                    # a save in user://saves (games with no world)

**Worlds.** The game opens on your worlds, the last played first, each with its own saves (`user://worlds/<id>/`): play it,
load or delete a save, add tiles, or delete it. **Create new world** opens a globe (or a flat map over the north pole) with the
tile grid: start the story, whose 90 tiles come with the game, or choose up to nine tiles in one region.

**The network**, only for maps, with exponential backoff (2 s to 60 s, `Retry-After` honoured) and nothing about the player:
- the globe's pictures, `https://tile.openstreetmap.org/{z}/{x}/{y}.png`, two at a time, where you look (`user://maptiles`);
- each new tile, once, from `https://overpass-api.de/api/interpreter` (streets and buildings; water, farms, green, furniture,
  rails and routes) and `https://s3.amazonaws.com/elevation-tiles-prod/terrarium/14/x/y.png` (hills), kept in `user://tiles`.

## Controls

WASD, Shift, Space: move, run, jump · left mouse: spray bills (gift) or one contract (invest) · scroll: gift or invest ·
E: open a stand or tent city, board a vehicle, call the taxi · Q: talk · Tab: bag · F: bike · B: skateboard · U: gun upgrades ·
V: first or third person · M: map · J: quest log · T: time speed · F5: quicksave · F3: inspector (click anyone; N, P, G) ·
Esc: close, or pause.

## The rules

**The world** (`engine/world.gd`) holds everyone and everything, and owns the systems. A day is 600 s; night is its last 40%.

**People** (`Drone`) have hunger, thirst and warmth bars (`Drone.BARS`), a wallet, a home and perhaps a business. Idle, they
take the first thing they need that their zone can answer (`Needs`, `Logistics`): food, drink, warmth, mending their stand;
a runner's load; bottles to the depot when short; farm work; loose money within 14 m. Nobody sets off on a trip their bars
won't cover. A bar at zero is a collapse: an ambulance or medic takes them in. The hero wakes robbed, by a fire if nobody
comes. The hero feels the cold far more (about two blocks by day without a coat) and less in a coat, indoors or by a fire.

**Hunger** stacks in three levels, famished, satiated and nourished, each a full bar; a red strip over the bar fills by a
third for each one behind. A food fills only up to its tier (`ItemDef.tier`: bread the first, the grain loaf the second),
and is wanted once hunger is 0.5 below that top or lower. So the satiated look for better food, where it is on sale, and
pass bread by.

**Businesses** (`Machine`, data in `Catalog`) turn inputs into goods and sell them. A price rises a tick when the shelf sells
out and falls when a tenth is left, never below what the inputs cost and the 30% it adds (`Pricing.MARKUP`). Gear and crops
sell at flat prices.

**Everything is built on a 30% value-add.** Only the bins' goods have a price of their own
(`Catalog`): scrap $0.10, water $0.25, leftovers $0.40. A crop from the ground has none: it costs its compost (three leftovers
make one more), delivered, and the grower's 30%, so 3 × $0.40 × 1.3 × 1.3 = $2.03 (a gardener's living, at two a day). Each
step adds 30% of what its inputs cost it: a runner's carrying (`Hauling.fee_for`) and a shop's making (`Machine.floor_price`).
So bread is 2 × ($0.40 × 1.3) × 1.3 = $1.35, and a grain loaf ($2.03 × 1.3) × 1.3 = $3.43. Strawberries, the top food,
take four times the compost (twelve leftovers), so cost $8.11 (`Catalog.COMPOST`); lemonade is a strawberry and four of water
for four glasses (`makes`), about $3.

**Levels** (`Levels`): level 2 costs $50 and each after ten times more. With the price, the materials' worth and $10 saved, the
owner pays; runners bring the materials; the business levels up, makes 25% more and holds more. Where the level opens a
product, the shop and its owner glow; talking to the owner (Q) brings up a screen that congratulates the player and holds
the game until they choose what it builds next: that product (which it
can then be switched to and back), or what it makes now **faster** (half as much again) or **leaner** (a third less
material). One choice a level; what isn't taken is passed up. A line with nothing to choose (haulers, tent cities, farms) upgrades by
itself.

| trade | level 1 | level 2 | asks besides $50 | opens |
|---|---|---|---|---|
| bread | bakery | bake shop | 40 scrap, 1 battery | grain loaf (needs grain grown near) |
| drinks | water stand: cups of the fountain's water | lemonade stand | 30 scrap, 1 battery | lemonade (a strawberry and 4 water for 4 glasses, needs fruit grown near) |
| clothing | thrift stall: old coats | clothing shop | 20 scrap, 4 cotton, 1 battery | coat (needs cotton near) |
| salvage | camp: old skateboards | bike camp | 20 scrap, 1 battery | old bike |
| electronics | bench: batteries (10 scrap) | chip workshop (60 scrap) | then 200 scrap for level 3 | chip (40 scrap); at level 3, cellphone (100 scrap) |
| lodging | tent city | hostel | 320 scrap, 1 battery | twice the tents, warmer |
| money | recycling center (bottles, for the deposit) | sorting line | 50 scrap, 1 battery, paid from the fund | sorts scrap into metal, fabric and electronic |
| haulage | cart: 1.9 m/s, holds 16, 200 m for litter | bike: 4.5 m/s, 40, 600 m | 1 old bike | |
| farming | wheat or strawberry farm | tractor | 60 scrap | field work four times as fast |

**Towns.** A town is an **atom** (`Atom`): a tent city and its keeper, a bin station, a fountain and a barrel fire. The hero
pays the keeper $15 a tent and chooses who comes (`Workers`): recycling attendant and medic (one each), cart runner, water
seller, baker, thrift seller, camp keeper, electronics repairer, grain or fruit gardener (one a victory garden, in the park the
tents are in or beside, or on allotments and glasshouses within 220 m). They arrive 30 s apart, broke, stands wrecked.
Nine to a tent city, eighteen to a hostel. **Electronics** are what the other trades' levels are built of: every level 2 asks
for a battery, so a town's shops can't level until a repairer's bench near them works. Chips and cellphones (the higher
levels) have no buyer yet: level 3 rows are still to be written. A tent put down in the street founds another town; a camp kit in a park, a camp.

**Bins** (`WasteBin.KINDS`) are what a town lives on: garbage (scrap), recycling (bottles, filling with the residents),
organics (leftovers) and fountains (water). At level 1 everything is made of these. A tile's **littered** bins give a little
more, for towns and upgrades to grow into. More tent cities on one station bring no more supply.

**Scrap and the recycling center.** The recycling center (the bottle depot, renamed) takes in bottles for the deposit; its
attendant, whose wallet is the town's fund, also runs a **sorting line** that does nothing until its level 2, which the fund pays
for ($50, 50 scrap and a battery). Then runners bring it raw scrap and it sorts each piece, one out for one in, at random,
into metal, fabric or electronic scrap, sold off its shelf at $0.51 (three scraps, carried in and sorted at 30% each). While
a working line is within a runner's reach, the trades make of sorted scrap what they made of raw: a battery is 3 electronic
scrap (10 raw), a chip 12 and a phone 30; a skateboard 1 metal scrap and a bike 2; a coat 1 fabric scrap. A third of the pieces
are the right kind, so it is about the same raw scrap in the end (a tenth fewer for a battery). `tools/probe_sorting.gd` runs it.

**Hauling** (`Hauling`, `FreightBoard`). Runners bring every input, from a bin free or from another shop's shelf, which the
buyer pays. The shop pays the load's worth into the town's fund and 30% of it to the runner (about $5 a day). Running low comes first, then drink,
warmth, food. A town with no runner runs out.

**Money** is a number, never an item. New money is only the gun's (and the board's tricks), the map's seed, and bottle
deposits ($1) once the town's fund is empty (`Deposit`); people under $25 collect bottles. Passersby carry theirs in and out.
`World.total_money() == Ledger.printed`, counting what was sunk or carried in and out, on every tick.

**The gun** (`Gun`). A gift is the other's money, and experience for you both; a miss lies in the street for anyone, which is
also how the hero gets cash. A contract buys into a business just under half of what it is worth by level ($50, then ten
times each: at most $24, $249, $2,499) and pays the owner. Every sale and delivery pays your share. A new level is worth ten
times as much, so your share shrinks to a tenth: invest again.

**Zones** (`Zones`). Everything is in one zone, a tile, and searches stay there but for runners and carts over a border
(`Borders`). The hero's tile and those round it run in full, the rest in summary (`TileSummary`); a story town sleeps until
visited. Passersby (`Passersby`), as many as the map suggests (`MapBusy`), buy from stands and leave. They are only drawn
and walk in the hero's tile; everywhere else (the tiles round them, and those in summary) the same crowd is run virtually
(`Passersby.step_summary`: the same errands and the same sales, no walk, held to what the street holds at once), so a town the
hero has left keeps earning for them: the hero's stakes in it go on paying (`tests/story/test_away.gd`).

**Transport** (`Transit`, `Taxis`): trams, trains and buses run the map's routes (`TileLines`); E rides a stop. The story adds
a golf cart, and a free taxi between named stands. The bike ($3,000) and skateboard ($120) are gear, like coats, in four
loadout slots; the board ollies, kickflips and grinds kerbs, strewing bills.

**Victory gardens and farms** (`OsmFarms`, `Crops`). Real farms are dear, so a town starts with **victory gardens**: one
small animated bed of grain or strawberries, a fifth of a unit a minute, kept by a gardener on ground a tent city can reach:
the park it is in or beside, or the map's allotments and glasshouses (not its fields). A gardener works a crop through its real stages
squeezed into 3 days (wheat) or 2 (strawberries, or cotton where the map says); a full shelf holds the harvest in the field.
Compost simply makes more: every three leftovers that reach a garden or a farm make one more grain (twelve, one more strawberry), on top of a garden's own base speed. **Strawberries are food**, the top tier: people buy
them at the garden's stand, the fruit gardener eats off their own shelf, and lemonade is made of them. Grain stays a raw
input, so a grain gardener lives on little. A garden has no levels yet (vegetables would be its first). It is a few loaves or cups a day: a
town on grain loaves or lemonade needs several, or a second baker or water seller for what the gardens can't make. Nothing
stops the hero switching a shop onto a supply that can't feed the town (`tools/probe_gardens.gd` shows it).

**Saves** (`Snapshot`) lay a world's state over a fresh build of its map; another `Snapshot.VERSION` is not offered. Everything
has a uid (`World.mint`), the map seeds the same way every time, and only the world's dice (`World.rng`) are rolled.

**Balance target:** a town funded once and left alone has no collapses and forms no real capital for a month. Levels are the
hero's money. Measure a change with `tools/epoch.gd` (a year) and `tools/probe_camp.gd` (many towns), at a 0.1 s step.

## Quests and the story

Everything asked of the hero is a quest (`Quests`, written as `QuestShelf` says). A tile has its town's (`TownQuest`): meet
the keeper, five tents, mend two stands, feed, invest, grow, invest again. The story (`story/`, entries in `QuestBook`) opens
at 6:47 on the Hauptbahnhof's forecourt: bankers crash, the gun drops. A **tutorial** brings up that town; once the stands run
and the bankers have eaten, they send a **letter** to the Bank: tram 11, its breakdown by **Mr. Nobody**'s house (stories of
money, `Sage`), the gate, the golf cart, the receptionist, and a lift to a technician. Three more towns wait with only their
keepers: by the Bank's gate, at the farms of Im Bärengarten, and at the harbour; fires line the ways and a taxi opens. Places
are latitude and longitude (`StoryPlaces`).

## How a tile becomes a world

1. **Fetched** (`Launch`, `TileFetchController`) into `TileSource`'s cache, once.
2. **Read** (`OsmImport`, `OsmRoute`) into a district with a margin of its neighbours, and its hills (`Landform`).
3. **Laid out** (`TileLanding`): `SiteFinder` picks a quiet, level street near the chosen point for the atom; then streets,
   walls and water, parks, farms and passersby, each tile's atom and litter (`MapLitter`, a point in every 80 m block), lines.
4. **Drawn** (`TileBake`): each tile from its own map alone, cut at its edges; `DressingController` adds trees afterwards.
5. **Grown:** a tile added to a world is seeded after the save is laid over the rest (`TileLanding.settle`).

The story's `Scenario` is a `TileLanding` over `data/story_tiles/`, changing what it needs (`StoryGround`).

## The code

**Four spaces**, each a top folder of features, depending only downwards:
- `engine/`: the world, data, assets, money, zones, navigation, transport, saves, the map and the city's views;
- `npc/`: what people decide and do, and their views;
- `user/`: the hero, gun, vehicles, screens, landings, worlds and saves, quests, `GameController`;
- `story/`: the scenario, cast, quest book, intro, the sage and the Bank.

The two composition roots, `engine/world.gd` and `user/control/game_controller.gd`, may name anything. Elsewhere the user space
meets the story through its own shapes (`QuestShelf`, `InteractionController.add_verb`, `TileLanding`'s overrides).

**Model, view, controller.** The model is headless (no nodes, input or drawing); views only read it; controllers call it.
Presentation is a `view/` folder, a `_view` or `_screen` name, or a node in `control/` or named `_controller`. Facts are
defined once, as data. Screens register with `ScreenStack` and never switch controls themselves. `World.new(false)` is the
simulation alone, for benches.

**Adding a feature:** a folder in its space; in `World` a field, `_end_of_tick` if it ticks and `SAVED` if it has state; its
controller in `GameController`; new things into `World.arrivals` so `WorldViews` draws them. After a new `class_name`, run
`godot --headless --path . --import`.

## Tests and tools

	tools/test.sh                          # sim, scene, intro and menu at once, about 35 s
	tools/test.sh sim --only=levels        # tests whose name contains it; or: scene, intro, menu
	tools/test.sh slow                     # the long simulations (test_slow_*)
	godot --headless --path . --script tests/run.gd -- [--update-manifest] [--slow]

- Sim tests are `test_*` methods in `tests/sim/` and `tests/story/` (`TestCase`, `Fixtures`). `tests/expected_checks.json`
  counts each one's checks, so a test that dies partway fails; update it after adding tests.
- `test_architecture` holds the spaces, headless models, own dice, and that nothing below the story names its places; what is
  still owed is listed there.
- Story tests litter only the towns (`LeanStory`); `Fixtures.full_story` and the intro suite build it as played.
- Tools: `tools/capture*.gd -- <dir>` (screenshots, on `CaptureTool`), `probe_*.gd`, `bench_*.gd`, `epoch.gd`,
  `check_stages.gd`, `make_tile.gd -- lat=… lon=…`. The story's map: `story_map.gd` and `story_land.gd` fetch from Overpass,
  `story_tiles.gd` cuts the tiles. **A game or tool run by hand writes saves: give it its own `XDG_DATA_HOME`.**

## Open

- The hero's cold was tuned against street fires that are gone: away from a town's fire it is harsh.
- A full town is flat: nothing levels without the hero. A small steady source of new money is the lever in mind.
- `TileSummary` repeats the full tick's rules in coarse steps, and runs people's errands from the engine (listed debt).
- Quests read the economy's internals; `Snapshot.DERIVED` names fields as strings.
- The wreck is only drawn by the intro; `capture_tiles` without `keys=` errors.
- Logistics at scale: plan idle runners less often, match in batches, cache distances, urgency as data on a request.
- Worlds keep to one 25 km region, positions aren't re-centred on the hero, and every tile is drawn at once.
- Designed, not built: the planner's quests after the lift; the seven sins and virtues; block and district tiers; level 3 on
  (café, bakery, hotel, scrap yard, tailor, moped) and new trades (builders, groceries, a sorting yard, a clinic); a phone for
  taxis; merging saves (three-way against the seed, money = host + guest − seed) and co-op (the host simulates, guests send
  commands); banks, rent and credit, parked.
