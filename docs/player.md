# The player: what the hero can do

User space: the hero's controls, screens and vehicles. The engine's rules are in `docs/ENGINE.md`.

## Controls

| key | does |
|---|---|
| WASD, Shift, Space | move, run, jump |
| left mouse | hold to spray $1 bills (gift); click to spit a contract (invest) |
| scroll | switch gift / invest |
| E | open a stand (trading), the tent city (its tents), a tram, bus or shuttle door, the taxi or its stand |
| Tab | your bag |
| Q | talk |
| F | on and off the bike |
| B | on and off the skateboard |
| U | the money gun's upgrade tree |
| V | first or third person |
| M | the map |
| J | the quest log |
| T | time speed |
| F3 | the inspector |
| Esc | close a screen, or free the mouse |

## The gun (`user/gun/`)

- **The upgrade tree** (U, `user/gun/gun_tree.gd`): four branches, each a ladder climbed one step at a time. The story will unlock
  the steps (`GunTree.unlock`); nothing does yet. The first step of each is today's gun.
  - **Bill size:** $1 → $5 → $20 → $100.
  - **Fire rate:** 6 → 9 → 12 a second.
  - **Ammo:** paper → rolled → feather.
  - **Finance modes:** gift, invest → line of credit.
  The gun reads the bill, the rate and its modes from the tree. Rolled and feather bills, and the line of credit, can be owned
  but do nothing yet.
- **Gift** sprays $1 bills, six a second. A bill that hits someone is theirs. One that misses lands in the street as loose cash:
  the hero picks it up by walking over it, and NPCs fetch it within 14 m. That is also how the hero prints money for themselves.
- **Invest**: click, and one contract goes. On a business it buys **all you can for now**: just under half of what the
  business is worth at its level. Over the crosshair it says what that is before you shoot ("invest $24: 48%"). Anywhere else
  it is void.

  | level | worth | the most you can have in it |
  |---|---|---|
  | 1 | $50 | $24 (48%) |
  | 2 | $500 | $249 (49%) |
  | 3 | $5,000 | $2,499 (49%) |

  Gifts don't change what it is worth; they pay for its next level. When it gets there it is worth ten times as much, so the
  same dollars are a tenth of the share (48% of a stand becomes 4%): invest again to buy it back up. A runner (the cart pushers) is a business too: a share of one is a share of its $0.40 delivery fees, paid as it
  delivers. Its card (aim at it) says what they haul with, what the business is worth and how much of it you own.
- **Levelling a business** (`engine/systems/levels.gd`; the table is in `docs/upgrade_trees.md`). Level 2 costs $50, each level
  after ten times more.
  1. **Give the owner the money.** Once they have the price, the materials' worth and $10 to live on, they pay by themselves.
     Their card and stand screen say what it takes and what they have saved.
  2. **The materials come in.** Runners bring them to the stand; the screen counts them ("waiting on 20 of 40 scrap").
  3. **It levels up:** a new name and look, 25% more production, and something new it can make. Switch it under **Makes**. It
     makes one thing at a time; what is already made stays for sale, each in its own slot.
- **A bike for the runner:**
  1. Take the **homeless camp** to level 2 ($50 and 20 scrap) and press **Old Bike** under **Makes**.
  2. Give the **runner** $120 in all: $50 for their level 2, $60 for the bike, $10 to live on. They pay nothing until some camp
     near can make bikes. They then walk over, buy one and hitch a trailer to it: more than twice as fast, 40 units a load
     instead of 16, and out to bins up to 350 m off, which is new supply for the stands.
- Every dollar given is also **experience**, for the person receiving it and for the hero: $50 to level 2, then 1.5× each level
  (`engine/core/growth.gd`). That is your own level, and passersby's; a business owner shows their business's level.
- The heroes together own **under half** of any business (`engine/core/equity.gd`).
- Bills never end up where nobody can reach them: one that lands in a building is put on the nearest open ground
  (`Navigation.nearest_open`).

## Worlds (`user/saves/`, `user/landing/landing_screen.gd`)

The game opens on **your worlds**, the one played last first. Each row plays that world from its newest save, and has:
**Saves** (load or delete any of them: the autosave, quicksave, saved game and the story's chapters), **Tiles** (add tiles to
it; not the story) and **Delete** (press twice: the world and its saves; its maps stay in the cache). Five to a page.

**Create new world** opens the map:
- **Start the story**: shows the story's own tiles in gold; their maps come with the game.
- **Or choose tiles** (up to nine at once, all in one region): each gets its streets from OpenStreetMap and an atom on one of
  them (a tent city and its keeper, its bins and a fire: the rest of the town comes as you put up tents), no story. The hero
  starts by the last one chosen, facing its market.
- **The planet:**
  - drag it to turn it, scroll to zoom, click a tile to choose it and again to take it off (or type "lat, lon"); zoomed too
    far out to see the tiles, a click flies closer;
  - it is a globe, or with **Flat map** an azimuthal equidistant map over the north pole (`PlanetProjection`; both drawn by
    `assets/shaders/planet.gdshader`).
  - Zoomed in, the game's tile grid shows (`TileKey`, zoom 16), with the regions (zoom 10) in gold. Chosen tiles are pink, a
    world's own green when adding to it; the panel counts them and the maps still to fetch.
  - Pins: the story's Frankfurt in gold; small green squares for tiles already mapped on this machine.
- **Tiles added** to a world are fetched, then the world is played from its newest save and they join it
  (`TileLanding.settle`), the hero at the newest.
- **Its pictures** are OpenStreetMap's map tiles (`MapTiles`), fetched two at a time and kept in `user://maptiles`: the whole
  world at zoom 3, and closer tiles where you look. The map is credited in the corner.
- **Create world** fetches whatever maps aren't cached, one request at a time ("FETCHING THE STREETS OF …" over the loading
  picture; "THE MAP SERVER IS BUSY: ASKING AGAIN IN 8 S" while it backs off). If that fails, no world is made: the map stays
  and says why.
- **The loading picture counts the build:** "1 / 7 · READING THE MAP" up to "7 / 7 · WARMING UP" (`GameController.STEPS`). The
  city's geometry is baked on a worker thread (`CityBuilder.bake`, `OffThread`), so the picture keeps moving.
- **Water is solid** (`engine/map/osm_water.gd`), and comes with the streets, before you land: lakes, ponds, river areas, and
  rivers and canals as wide as they're tagged. One rule: all the water merged, then every street cut out of it, so a
  **bridge** is a street over the water, and a street along the bank stays a street. A low stone wall (0.85 m) runs along
  every edge where water meets land: quays along the banks, parapets along the bridges; an unseen wall above it means you
  can't jump in. The town walks round it (Navigation), and the market is never put in it, nor on a bridge. The map shows it.
  It reaches 60 m past the tile's edge, as far as its streets.
- **The street's detail, from the map** (no extra requests: the street's tags, and points in the land request):
  - **Buildings:** mapped roof shapes (gabled, hipped, domed) instead of flat tops, and mapped colours or materials (brick,
    stone, glass) mixed into the watercolour palette (`OsmImport._looks`).
  - **Streets:** what they're paved with (cobbles and setts darker, paving stones), dashed lines between mapped lanes, and
    **cobbles slow a skateboard** to 60% of its top speed (`Kerbs.rough_at`, `Skating.ROUGH`).
  - **Furniture** (`engine/map/street_things.gd`): street lamps (the mapped ones, and one every 30 m along the streets the map
    says are lit; in the story's Frankfurt along its main streets), bus and tram stops (a shelter and a sign, on the
    pavement facing the road), stop and give-way signs, traffic lights, zebra crossings, bike stands, benches, waste baskets,
    recycling containers, organics bins, drinking fountains, and hedges, walls and fences (hedges and walls are solid). Each kind is one small model, instanced
    (`StreetThingsBuilder`: 18 to 90 triangles each; about 7,000 for a whole tile). At night the lamps glow and throw a soft
    pool of light (group `night_lights`, switched by `DayNight`).
  - **Bins:** the town has its own station by the market (garbage, recycling, organics and a fountain), and the whole tile
    is littered with more (`MapLitter`: at the map's bins, and at least one point a block), each giving a little. On a bin you
    see what has gathered in front of it: scrap and an old bike, bottles, leftovers. A runner with a better rig reaches more of
    them.
- **Parks** (the map's green, `World.parks`):
  - **Camps of your own:** the tent keeper makes **camp kits** ($20, of scrap). Put one down in a park (only in a park) and
    a newcomer comes to keep it, by its own fire (`Camp.found`).
  - **The night wind:** after dark a park has no walls to cut it: your warmth lasts 60% as long there (`Cold.PARK_NIGHT`),
    unless you're by a fire. The feed says so as you come in. (Only you: the street's people keep their own cold.)
- **The story's Frankfurt has its land too**: its water (the Main, solid), parks and trees, and street furniture, from one
  Overpass answer kept in `data/raw/story_land.json` (`tools/story_land.gd` fetches it again), cut into the story's tiles
  with the rest (`tools/story_tiles.gd`).
- **The dressing comes in after you land** (`DressingController`): a tile's parks, pitches, woods and trees
  (`OsmDressing`, `DressingBuilder`; each tree's crown one of seven solids at random, the same for everyone in the tile:
  the five Platonic ones, the cuboctahedron and the icosidodecahedron, `Solids`), fetched in the background a few seconds in, baked off the main thread and laid under
  the streets. It's only looked at: nothing walks round it (yet), so a tile plays the same with or without it.

## Screens

- **Trading** (E at a stand, `user/view/ui/inventory_screen.gd`). The bag is on the left; the stand's stock and what it wants are on
  the right. Right-click to buy, or to eat and drink. It is paid from the hero's cash.
- **The tent city** opens on the same trading screen as any stand:
  - **For sale:** its keeper's tents ($15), barrel fires ($5) and camp kits ($20), made from scrap; right-click to buy one
    into the bag. Sold out, they show greyed.
  - **Wants:** scrap, for the wares and, once its keeper has paid for level 2, for the hostel.
  - **A third panel, "Who lives here"** (`user/view/ui/tent_panel.gd`): a slot for every tent it may have at its level, all
    in sight at once (eight; sixteen as a hostel):
    - **lived in:** their picture (their own 3D model's head), their trade's badge, name, trade, and home, out or in care.
      Click for their ID card and story (`id_card.gd`, `npc/agents/biography.gd`);
    - **waiting for arrival:** greyed, with the trade that is on its way, and how long for the next;
    - **open slot:** click for **the table of workers** (`worker_picker.gd`): depot attendant, medic, cart runner, lemonade
      seller, baker, thrift seller, camp keeper and farmer, each with picture, badge and what they bring. Click one to put up
      a tent for them ($15 of your cash, to its keeper). The depot attendant and the medic are **one per town**, and say so;
      the others can be had more than once. One who can't come is greyed and says why (already here, no room, no farm land
      within walking reach). The tent city holds seven besides its keeper until it is a hostel, so choose;
    - what the town is missing ("Nobody brings: drink, care");
    - **Sit by the barrels** to warm up.
- **Right-click in the bag** does what the item is for (`ItemDef.use`, one rule): gear is equipped, food and drink are had, a tent
  or a barrel fire is put down. Anything else is only carried.
- **Putting things down** (`user/hero/placing.gd`, `placement_controller.gd`), as in Planet Crafter: the bag closes and a ghost
  stands where the crosshair meets the ground, within 6 m, green where it fits and red (with the reason) where it doesn't: it
  needs open ground, clear of stands, fires and tent rows. Left click puts it down; right click or Esc puts it back. The gun is
  held meanwhile.
  - A **barrel fire** is lit there: anyone near it warms up.
  - A **tent** founds a tent city of its own at level 1 (`Lodging.found`), its open end toward you, kept by a newcomer who lives
    in it. Put up more tents there (E at it) and choose who comes, as at any tent city.
- **The map** (M): the whole district, places known, the goal, and the hero. It works from a seat.
- **The pause menu** (Esc): resume, the quest log, save, quit. The sim waits.
- **The quest log** (J, or from the pause menu): the goals, each done one ticked and the one in hand in full; in the story the
  quests you know of too, and beside them going back to a chapter and, in a debug build, the developer jumps. The sim waits.
- Screens never switch the controls or the mouse themselves: they register with `ScreenStack`, which does.

## The people

- **Dress** (`npc/view/parts/outfits.gd`): each trade has its own colours and gear (a baker's toque and apron, a runner's cap and
  satchel, a farmer's straw hat); skin and hair go by the person. Passersby are commuters in suits, walkers, or tourists in
  shorts with a backpack and camera.
- **Walks** (`npc/view/parts/gaits.gd`): the town's workers tread as they always did; commuters walk briskly, walkers stroll
  with a bounce, tourists wander and look about.
- **Names** (`engine/core/names.gd`, sources in `docs/names.md`): about half of a trade carry a surname that once meant it,
  from the languages written in Latin letters, and their ID card says what it meant.

## A new tile's quest (`user/quests/town_quest.gd`)

One step at a time, a line in the corner, with the beacon on where to go:

| # | step |
|---|---|
| 1 | meet the tent keeper |
| 2-4 | a tent each for a depot attendant, a medic, a cart runner |
| 5-8 | a tent for a lemonade seller, mend their stand; the same for a baker |
| 9 | get someone fed (three sales to the town) |
| 10 | invest in the bakery |
| 11 | give the baker what it takes to grow |
| 12 | invest again |
| 13 | grow the town (stays) |

What is done is read off the world and kept in the save, a town at a time: a tile added to a world has its own. The story's
tutorial is a quest of the same kind (docs/story.md).

## Farms

- A farm grows **in harvests**. Winter wheat takes 3 game days (30 minutes), cotton under glass 2. Between harvests the shelf
  only empties. While the stall is full, the ripe plants stand in the field until some of it sells.
- **The farmer does the work**: sowing, feeding or tending, and harvest. They walk the rows between eating and drinking. No
  farmer on their feet, no harvest.
- **Watch the field:** the bed behind the stand shows the plants at each stage, and an open field changes colour (bare soil,
  green, gold; cotton flowers and white bolls).
- **The stand screen** has the crop's calendar: each stage with when it really happens, what the crop is waiting for, how long
  to harvest, and a fact.
- **Q at a farmer** (story): they tell you what is happening to the crop now.
- **Compost** (leftovers), brought by runners, adds 2 to a harvest for each load.
- **Level 2** ($50 and 60 scrap) is a tractor: the work goes four times as fast.

## The hero (`user/hero/`)

`Hero` is how the hero is moving: on foot, riding, skating or seated, one at a time, always through `Hero.enter`. Third person
(V) hangs a camera 3.4 m behind on a spring arm. The hero's skin is one nobody else wears.

When a bar reaches 0 the hero collapses. The ambulance takes them to the medical tent, and they wake at 95% but robbed of their
cash (`user/hero/collapse_controller.gd`). In a town with no medic and no ambulance to come, they come round by a fire after
20 seconds, robbed all the same.

## Vehicles

**The taxi** (the story's, once the letter is delivered): an ivory car that waits on the road by the bank's gate and runs
between the bank, the farm town at Im Bärengarten and the harbour town.
- At the car or its stand the prompt lists the places: **1** or **2** takes you there. Free for now.
- At a stand it is away from, **E** calls it: it drives over empty, and the prompt counts it down.
- The ride is about two minutes, warm, and the town carries on: that is about five hours of game time (**T** speeds it up).
  Set off in the afternoon and you arrive after dark.

Rides are **gear**: they live in the loadout (below), so F or B gets on wherever the hero stands.
- **The bike** (`user/bike/`): $3,000 at the shop; about 2.4× walking; no sprint, jump or gun.
- **The skateboard** (`user/skating/`): $120.
  - **Left click** is a push with the foot: +2.4 m/s at once, at most every 0.3 s (the body leans out of a crouch and back).
    W pushes too, smoothly. Up to 12 m/s. S brakes, A/D steer.
  - Holding the crouch (Space) past a full charge pumps the board along, slowly, up to 60% of the top speed: a fallback.
  - **Bail:** into a wall, or a kerb you didn't ollie, faster than 3 m/s, and you're thrown off: over head first, a log roll
    along the ground, and a moment lying on your side in the recovery position, the top leg crossed over; then up and on
    the board again (`Skating.bump`, `SkateController._bail_pose`). Slower, the board just stops.
  - Hold Space and let go to ollie. Tap Space in the air for a kickflip, which strews $5 in five bills 2 to 4 m round where
    you are (printed, and counted).
  - **Style is strewn, not pocketed:** what a trick prints lands out of your reach (`Commerce.PICKUP_REACH`, 1.4 m), for you
    to go back for, or for whoever gets there first.
  - A wall stops it dead.
  - **Kerbs** (`engine/map/kerbs.gd`): pavements are raised 12 cm, with a lighter kerb stone along the drop. Walking and
    the bike step up onto them (`PlayerController.STEP_UP`); a board rolled into one stops dead, so ollie up it.
  - **Grind:** roll along a kerb, ollie, and come down with the board over the kerb line, running along it (within about
    35°): it locks onto the edge and slides (`Skating`). A $1 bill drops every 2 m, strewn on the pavement 2 or so metres
    behind you: a trail to come back for. The edge slows you:
    flat out it's about 30 m and $15. It carries on round a kerb's joins, ends where the kerb does (at a junction) or when
    you've slowed too much, and Space pops you off.
- **Old ones** from the homeless camps: an old board ($15, 60% of the top speed) and an old bike ($60, about half the gain).
  With more than one equipped, the fastest is ridden.

## The loadout (`user/hero/loadout.gd`)

Planet Crafter's exoskeleton, for the street: `Loadout.SLOTS` (4) generic slots above the 12-slot bag, for anything that can be
ridden or worn (`ItemDef.gear`: bikes, boards, coats from the thrift stall).
- Gear that is bought goes straight into a free slot, or into the bag if the loadout is full.
- In the bag screen (Tab), right-click gear in the bag to equip it, and right-click the loadout to take something off. You can't
  take off what you're riding.
- Clothes carry `ItemDef.insulation` (an old coat 0.3, a coat 0.6; added up, at most 0.9). They keep you warm for longer (below).

## The cold (`user/hero/cold.gd`)

The street's people are hardened to it; the hero is new out here. Without clothes, a full warmth bar lasts about **two blocks**
of walking by day (`Cold.DAY_BLOCKS`, a block being 110 m: about 49 s) and **three quarters of a block** at night (about 18 s).
- An old coat takes it 1.4 times as far, a coat 2.5 times, both 10 times.
- A barrel fire fills the bar in a few seconds, standing beside it. At night you must be within about 3 m to gain on the cold.
- Shops, the sage's house, a tram or bus and the bank's shuttle are warm inside.
- The feed warns you when the bar falls past 40%. At 0 you collapse (and are robbed).
- Fires: every town has one by its tent city, one stands on the bank's plaza by the entrance, and in the story they line the
  road from the bank to the farm town, one every 300 m at most. The tent keeper sells more, for the hero to put down. (The
  station's street fires, every 60 m, went with the hand-made market: the hero's cold, tuned against them, is open:
  docs/review.md.)

## What the hero sees

- **The money bar over every head** (`engine/core/wealth.gd`). A notch per order of magnitude ($10, $100, $1,000, $10,000), and the
  bar fills toward the next.
- **Chat bubbles** (`npc/agents/chatter.gd`, `npc/agents/lines.gd`). A few lines per kind of person, said now and then.
- **The sky** (`assets/shaders/sky.gdshader`, `DayNight`). A watercolour wash, toon clouds, a sun; stars at night.
- **Warmth indoors** (`engine/systems/heating.gd`). The shops, Mr. Nobody's house and any vehicle warm whoever is inside.
- **The bottle depot** (`engine/deposit/`): a kiosk under a green PFAND board, its attendant behind the counter and crates of
  empties by the side, one at each market. Its board says what a bottle is worth ($1) and what it has paid out. Whoever is
  short of cash (under $25) walks to the recycling, takes what brings them back up to $25 (a bag holds 20; a runner's cart
  16) and hands it in there: that is how money
  comes into the town, apart from you. The depot pays out of what the stalls paid for their leftovers and water first, and prints
  only when that is empty.
- **Passersby** (the station): people cross the forecourt between the station's doors and the tram's stops, most at morning,
  midday and evening. Each has a little cash (more at higher levels). They grab any bills in the street, and buy food or drink
  from stands near their way. The HUD counts today's sales to them and the lost ones; each dawn the feed sums up yesterday. A
  stand can only sell what the bins and runners can supply.
- **Getting about**: tram 11 runs both ways, a stop each time you get on (E at a door), and past the last stop it comes round
  from the other end of town. The eastbound tram at the station waits for the letter quest. The shuttle runs between the bank's
  gate and its door.

## The inspector (F3, `user/inspector/`)

A free camera over the live world (the sim keeps running). Click anyone, or N and P to step through, and G to fly to them. The
panel shows their wallet, bars, job, target, route, what they want and what the planner would send them to. If they have stood
still more than 5 s on a job, it says they may be stuck.
