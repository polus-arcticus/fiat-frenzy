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
	... --path . -- --skip-intro --grown --phone       # developer: a phone, and the first courier on a buggy
	... --path . -- --skip-intro --guns                # developer: every built gun, to scroll through
	... --path . -- --skip-intro --grown --night       # developer: a flashlight, and a new game starting after dusk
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

WASD, Shift, Space: move, run, jump · left mouse: use what you face in melee range (a stand, a bin, a door, someone), else spray bills (a gift) · right mouse: one contract (invest) · scroll: change gun ·
Click (the same left mouse, in melee range): open a stand or tent city, a bin or tap, board a vehicle, call the taxi, take a bank's lift, use its cradle, talk ·
Tab: bag · F: bike · B: skateboard · C: phone · L: flashlight · U: the gun's tree ·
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

**First-level stands show their work** (`StandWorks`): seen from the street, materials on the left, the work in the middle
(moving only while there are materials and shelf room: `Machine.making`), goods on the right. Water is boiled and dripped, bread
kneaded and baked, coats stitched, boards hammered together, cells soldered, compost tumbled. The tent keeper's wares, farms and
levels 2 and up do not yet.

**Stands have lockers** (`Lockers`), read from the street: what goes in on the left (peach signs: a barrel for unfiltered water,
a crate for the rest, one to a material), what comes out on the right (sage signs: a fridge for drinks, a cabinet for the rest),
with a line to and from the work, a piece going in as a craft begins and one coming out as it ends. Open an input to pour in
(paid as a delivery), the output to buy. The six first-level stands, the lemonade stand and the clothing shop have them. The
counter still sells, and takes what a next level asks. Other looks (bake shop, workshops, farms) do it all at the counter.

**Everything is built on a 30% value-add.** Only the bins' goods have a price of their own
(`Catalog`): scrap $0.10, water $0.25, leftovers $0.40. A crop from the ground has none: it costs its compost (three leftovers
make one more), delivered, and the grower's 30%, so 3 × $0.40 × 1.3 × 1.3 = $2.03 (a gardener's living, at two a day). Each
step adds 30% of what its inputs cost it: a runner's carrying (`Hauling.fee_for`) and a shop's making (`Machine.floor_price`).
So bread is 2 × ($0.40 × 1.3) × 1.3 = $1.35, and a grain loaf ($2.03 × 1.3) × 1.3 = $3.43. Strawberries, the top food,
take four times the compost (twelve leftovers), so cost $8.11 (`Catalog.COMPOST`); lemonade is a strawberry and four of water
for four glasses (`makes`), about $3.

**Levels** (`Levels`): only businesses have them. An owner's wallet is the business's account. Level 2 costs $50 and each after
ten times more. When the wallet holds the price, the materials are ordered and bought out of it, on top; the owner glows silver
with what is still wanted pictured overhead (`OrderSign`). Once they are all in **and** the wallet still holds the price, it is
paid and the business levels up, makes 25% more and holds more (so a $50 level takes some $55 or more, or the takings to make it
back; a tent city's rent doesn't make back a hostel's scrap). The green bar over an owner fills to the price and dings, a notch
in the dark strip for each level; anyone else's fills to $50, $500, $5,000 and on (`Wealth`, room for $50 quadrillion; floats are
exact to the dollar up to about $9 quadrillion). The gold bar under it is your share. There is no reputation and no personal level. Where the level opens a
product, the shop and its owner glow; talking to the owner (a click) brings up a screen that congratulates the player and holds
the game until they choose what it builds next: that product (which it
can then be switched to and back), or what it makes now **faster** (half as much again) or **leaner** (a third less
material). One choice a level; what isn't taken is passed up. A line with nothing to choose (haulers, tent cities, farms) upgrades by
itself.

The price is the same for every trade (`Ladder.price`): $50 to reach level 2, $500 for level 3, $5,000 for level 4. Materials come on top.
Where a level asks for scrap, **one piece of the trade's own sorted kind counts as 10 scrap** (`MachineDef.level_scrap`), and
the two mix; a sorted piece costs about five scraps (`Catalog.SORTED`: five kinds), so it is a discount for a town with a
sorting line.

| trade | level 1 | level 2 and on (scrap asked besides the price) | sorted kind | opens |
|---|---|---|---|---|
| bread | bakery | bake shop (40) | metal | grain loaf (needs grain grown near) |
| drinks | water stand: cups of the fountain's water | lemonade stand (30); coffee stand (100) | plastic | lemonade (a strawberry and 4 water for 4 glasses, needs fruit near); coffee (4 water and beans for 4 cups) |
| clothing | thrift stall: old coats | clothing shop (20, and 4 cotton) | fabric | coat (needs cotton near) |
| salvage | camp: old skateboards | bike camp (20); motor workshop (300); engine workshop (900) | metal | old bike; motor (copper wire, magnets); engine (steel, fuel, copper wire) |
| electronics | bench: batteries (10 scrap) | flashlight (60); chip (200); phone (600); solar (1,200) workshop | electronic | flashlight; chip; cellphone; solar panel |
| lodging | tent city | hostel (320) | wood | twice the tents, warmer |
| money | recycling center (bottles, for the deposit) | sorting line (50, paid from the fund) | | sorts scrap into the five sorted kinds |
| carpentry | carpenter's bench: planks | trailer workshop (80) | wood | bike trailer (scrap and 4 wood) |
| smithing | smithy: copper (copper ore, or 2 metal scrap) | wire works (60); steelworks (200); magnet works (600) | metal | copper wire; steel (iron ore and coal); magnet (rare earth) |
| refining | refining still: fuel (crude oil, or 10 bottles) | | | |
| fertilizer | fertilizer works (potash and phosphate, or compost, or leftovers) | | | |
| mining | hobby miner's pit, one of seven resources | small mine (60); mine (300) | metal | a quarter faster each |
| haulage | cart: 1.9 m/s, holds 16, 200 m for litter | bike: 4.5 m/s, 40, 600 m (1 old bike; level 3 another) | | at level 3, a pedal buggy (taxi) or a faster trailer |
| farming | a farm of a mapped crop | tractor (60) | metal | field work four times as fast |

Nothing yet asks for a chip, a plank, a trailer, a motor or an engine: they are made, and wait for a trade that takes them
(`test_content` lists them, so a new dead end shows).

**Towns.** A town is an **atom** (`Atom`): a tent city and its keeper, a bin station, a fountain and a barrel fire. The hero
pays the keeper $15 a tent and chooses who comes (`Workers`), from a tab for each group, which says what the town still
lacks: **town services** (recycling attendant and medic, one each; cart runner; wasteman), **food and drink** (water seller, baker,
grain or fruit gardener: one a victory garden, in the park the tents are in or beside, or on allotments and glasshouses
within 220 m) and **trades** (thrift seller, scrap mechanic, electronics repairer). They arrive 30 s apart, broke, stands wrecked.
Nine to a tent city (the keeper and eight founders), eighteen to a hostel. **Electronics** have one buyer, the hero: batteries
(for a charge bank), the flashlight, the cellphone and solar panels. No level asks for a battery or a chip, so the bench climbs on
the hero's money. The carpenter, the smith, the refiner, the fertilizer maker and the wasteman come only when chosen. A tent put
down in the street founds another town; a camp kit in a park, a camp.

**Bins** (`WasteBin.KINDS`) are what a town lives on: garbage (scrap), recycling (bottles, filling with the residents),
organics (leftovers) and fountains (water). At level 1 everything is made of these. A tile's **littered** bins give a little
more, for towns and upgrades to grow into. More tent cities on one station bring no more supply.

**Skips** stand in a tile's alleys (`MapAlleys`: service lanes walled in on both sides, tagged alleys, back-yard ways), 10 a
tile at most, many tiles none. Scrap, bottles or leftovers, more than a bin holds and slow to fill, for the **hero and the haulers**
(`WasteBin.is_skip`): a runner carries from one as from any littered bin in their rig's reach; other townspeople leave them. Small green squares on the map.

**Areas and the wasteman** (`Areas`, `MachineDef.area`). A working business may do something to the ground round it: one list
of sources, each a kind, a radius and an amount, and a place that asks. The **wasteman** (`compost_toilet`, only ever chosen
for a tent) keeps a compost toilet that makes compost of leftovers and sells it at $2; what he does for the street is the
point. **Compost** (30 m): a garden or farm in range needs a third fewer leftovers to make one more of its crop (two, not
three, for grain: a modifier, not free supply). **Pretty** (25 m): a passer-by who goes by it carries a quarter more, once,
which is new money from outside and is counted as brought (`Passersby.prettified`); a crowd in summary gets it by whether
its way runs within the radius. A wrecked toilet does neither. He dresses his street: bunting, planters and a compost heap
at the hut, 64 flowers and shrubs scattered over his area, and petals drifting up over it (they go when he is wrecked).

**Scrap and the recycling center.** The recycling center (the bottle depot, renamed) takes in bottles for the deposit; its
attendant, whose wallet is the town's fund, also runs a **sorting line** that does nothing until its level 2, which the fund pays
for ($50 and 50 scrap). Then runners bring it raw scrap and it sorts each piece, one out for one in, at random,
into metal, fabric, electronic, wood or plastic scrap, sold off its shelf at $0.85 (five scraps, carried in and sorted at 30%
each). While a working line is within a runner's reach, the trades make of sorted scrap what they made of raw: a battery is 3
electronic scrap (10 raw), a chip 12 and a phone 30; a skateboard 1 metal and 1 wood scrap, a bike 2 metal; a coat 1 fabric
scrap; a plank 2 wood. Only a fifth of the pieces are the right kind, so a sorted recipe now takes more raw scrap in the end than
its raw one (see Open). **Raw scrap goes only to the line** while one is within a runner's reach (`Levels.takes_raw_scrap`, read by
`FreightBoard`): a shop with a level or a sorted recipe to feed is asked only for the sorted kind, so a hauler never chooses
between shop and depot; one whose recipe or wares are raw scrap (the tent keeper's) still takes it. The line has a locker for raw
scrap in and a cabinet out for each sort (`Lockers.SORTING`). `tools/probe_sorting.gd` runs it.

**Hauling** (`Hauling`, `FreightBoard`). Runners bring every input, from a bin free or from another shop's shelf, which the
buyer pays. The shop pays the load's worth into the town's fund and 30% of it to the runner (about $5 a day). Running low comes first, then drink,
warmth, food. A town with no runner runs out. A load no shop will take just now stays aboard while they carry other things
round it; with no room left for a load, it is tipped out (never one a shop has paid for). The fund's own sorting line has
only the fee to find on its scrap.

**Money** is a number, never an item. New money is only the gun's (and the board's tricks), the map's seed, and bottle
deposits ($1) once the town's fund is empty (`Deposit`); people under $25 collect bottles. Passersby carry theirs in and out.
`World.total_money() == Ledger.printed`, counting what was sunk or carried in and out, on every tick.

**The gun** (`Gun`). A gift is the other's money; a miss lies in the street for anyone, which is
also how the hero gets cash. What the hero gives away is counted, and opens more of Mr. Nobody's stories. A contract buys into a business just under half of what it is worth by level ($50, then ten
times each: at most $24, $249, $2,499) and pays the owner. Every sale and delivery pays your share. A new level is worth ten
times as much, so your share shrinks to a tenth: invest again.

**The guns** (`GunTree`): one to a note, each tier printing ten times as much a second, since levels cost ten times more.

| gun | note | fires | a second | earned by giving away |
|---|---|---|---|---|
| pistol | $1 | 6 a second | $6 | (yours) |
| submachine gun | $5 | 12 a second | $60 | $200 |
| shotgun | $10 | 1.5 blasts of 40 notes, in 5 wads | $600 | $2,000 |

The rest are listed and not built: assault rifle ($20), machine gun ($50), sniper rifle ($100), rocket launcher ($500),
drone swarm ($1,000).

**Upgrade rooms** (`Banks`, `BankBranches`). A gun is **earned** by giving away, then **fitted**: lay yours in the cradle in
a bank's room. On a tile, every mapped bank has a lift door on a wall by the street; with none mapped, its largest commercial
or office building does. All of a world's doors lead to one room, and its lift goes back to the door you came in by. The
story's tiles use the room upstairs at the ECB. Banks are on the map (M). A tile cached before bank points were asked for
knows only the buildings tagged as banks until its land is fetched again.

**Zones** (`Zones`). Everything is in one zone, a tile, and searches stay there but for runners picking over the next tile's bins
and shipments hopping between logistics bays (`Freight`). The hero's tile and those round it run in full, the rest in summary (`TileSummary`); a story town sleeps until
visited. Passersby (`Passersby`), as many as the map suggests (`MapBusy`), buy from stands and leave. They are only drawn
and walk in the hero's tile; everywhere else (the tiles round them, and those in summary) the same crowd is run virtually
(`Passersby.step_summary`: the same errands and the same sales, no walk, held to what the street holds at once), so a town the
hero has left keeps earning for them: the hero's stakes in it go on paying (`tests/story/test_away.gd`).

**Transport** (`Transit`, `Taxis`): trams, trains and buses run the map's routes (`TileLines`); E rides a stop. The story adds
a golf cart, and a free taxi between named stands. The bike ($3,000) and skateboard ($120) are gear, like coats, in four
loadout slots; the board ollies, kickflips and grinds kerbs, tram rails and café rails, strewing bills.

**Shopfronts** (`MapFrontages`, drawn by `FrontageBuilder`): walls on busier streets may be shops under awnings, picked by
the street's kind (the map names few real shops), with a café where the pavement has room and crates to climb. It is all to
play on: ground to crate to tall crate to awning is a jump each, café tables are stood on and café rails ground. A wide
pavement (as Kaiserstraße's, though the map calls it residential) gets shops too, and **terraces** out by the kerb under
umbrellas (leapt onto from an awning), and rows of **trees** (`MapAvenues`), one colour to a street. Littered bins move
clear of both (`MapFrontages.shift_clear`). Only the
hero bumps into them: townspeople walk through.

**The look** is polished and pearly, like epoxy over one clean colour (`watercolor_surface.gdshader`, named for the paper look
it replaced): smooth light, warm sun against violet-blue shade (`DayNight`), a pink-to-aqua pearl at glancing angles, wet
roads that mirror the shop windows at night, and a dark night. No noise textures or screen filter on surfaces:
they blotched and flickered. Overlapping streets lie a hair apart for the same reason.

**Jewels** (`Jewels`, `jewel.gdshader`): within 170 m of where a game starts (`TileLanding.starting_areas`) upper windows are
cut gems, one stone to a building, one in three lit from behind, and tree crowns are crystal. At night they glow, are the only
thing that blooms, and each crystal street tree throws a pool of its colour. A street tree's head is one big and two smaller
solids, each any of the seven in `Solids`.

**Depth** (`FacadeDetail`): upper windows have a sill, lintel and jambs standing off the wall, and one building in four has
balconies; they are drawn only within 130 m or so, and are not solid.

**The neon night** (`NeonNight`, `neon.gdshader`): one pass over the picture, faded in at dusk. The city's edges are traced pink
and violet over a grid, people and things (any mesh on `Watercolor.surface`, the city being on `scenery`) keep their own colours
inside cyan lines, and what lamps and the flashlight light still shows.

**The phone** (`Phone`) is gear too, bought of an electronics bench at level 4 and held up in first person (C). Its charge
(the yellow bar) lasts 1,800 s in the pocket and 300 s looked at, and a call takes 3%. E plugs it in at a yellow socket: one
street lamp in three, a mapped gas station's walls (`StreetThings`), the post beside a working electronics bench, or by day
a **solar panel** the hero has put down. It fills in 200 s of the world's time, so T fills it sooner.

**Power** (`SolarPanel`, `Crafting`). The electronics bench's fifth level (1,200 scrap) is a solar workshop, which makes
**solar panels**: placed in the street like a barrel fire, a panel is a socket for the phone while the sun is up (its lamps
go red at night, and a phone plugged into it is pulled out at dusk). The bag screen has a **Craft** row: 2 batteries and 1 solar
panel make a **solar charge bank**, gear that takes a loadout slot. Each bank in the loadout makes a full battery last as long
again, charges the phone twice as fast at an outlet, and charges it a little by day by itself (a bank alone fills an empty
phone in 900 s of sun). Batteries are the bench's first product, so they are cheap; the panel is the dear part.
Beside every electronics bench there is also a **pedal machine**, an old bike on a stand: with any bike in the loadout, E
there pedals the phone full in 60 s (an outlet takes 200 s), and hunger runs down three times as fast meanwhile (about a
fifth of a bar for a full charge). It stops when the phone is full, at a hunger bar under a quarter, or if you step off.
Without a bike the machine says it takes one.

**The night** is dark under its neon (`DayNight`): what there is to see by are the street lamps (the 24 nearest give real light:
`LampLights`), the fires and **the flashlight** (`FlashlightController`, L), gear from the electronics bench's level 2, with
no battery yet. Names, need bars, gold glows and lit windows still show through the dark. NPCs need no light.

**Buggies** (`Buggies`) are the phone's taxi. A courier's level 3 is the player's choice: a pedal buggy, or the trailer made
1.4 times faster. A buggy driver hauls no more (the town wants another runner) and takes the hero wherever they pick on the
phone's map, pickup and drop-off both within 450 m of the driver's home: $0.50 and $0.40 per 100 m as the crow flies, paid
on getting in, to the driver's wallet (the hero's stake comes back). Next: an e-bike, widening the range.

**Victory gardens and farms** (`OsmFarms`, `Crops`). Real farms are dear, so a town starts with **victory gardens**: one
small animated bed of grain or strawberries, a fifth of a unit a minute, kept by a gardener on ground a tent city can reach:
the park it is in or beside, or the map's allotments and glasshouses (not its fields). A gardener works a crop through its real stages
squeezed into 3 days (wheat) or 2 (strawberries, or cotton where the map says); a full shelf holds the harvest in the field.
Compost simply makes more: every three leftovers that reach a garden or a farm make one more grain (twelve, one more strawberry), on top of a garden's own base speed. **Strawberries are food**, the top tier: people buy
them at the garden's stand, the fruit gardener eats off their own shelf, and lemonade is made of them. Grain stays a raw
input, so a grain gardener lives on little. A garden has no levels yet (vegetables would be its first). It is a few loaves or cups a day: a
town on grain loaves or lemonade needs several, or a second baker or water seller for what the gardens can't make. Nothing
stops the hero switching a shop onto a supply that can't feed the town (`tools/probe_gardens.gd` shows it).
Crops are data (`Crops`, `Catalog.COMPOST`, `SLOW_CROPS`: a crop is a table entry, a garden, a farm and a gardener row; the
facts are sourced in `crops.gd`). Besides grain, fruit and cotton: a **tree garden** grows a willow coppice (wood, six stages over
four days, six compost for one more) and a **coffee garden** a glasshouse trial of coffee beans (five stages over four days); a
map field tagged `crop=coffee` grows it. **Fertilizer** (the fertilizer works') goes in a farm or garden's store as compost does
and makes four of its crop a piece.

**Mining** (`Catalog.MINES`). The map's mining ground joins the farm land (`OsmFarms`, `World.farms`, marked `mining`):
`landuse=quarry` areas, and mineshafts, adits and oil wells (`man_made=*`, nodes made a 14 m square), each with a post and a
sign. A miner (the tent screen's **Mining** tab, only on mining ground within 220 m: `Lodging._mine_sites`) may dig any of seven
resources there, the player's pick: iron ore, copper ore, coal, crude oil, rare earth, potash, phosphate. A pit digs its item of
nothing at a flat authored price, a fifth of a unit a minute, a quarter faster at each level. The smithy, the refining still and
the fertilizer works take them (each with a fallback of the town's own: sorted scrap, bottles, compost or leftovers). Frankfurt's
map has no mines of these, only sand, gravel and stone pits.

**Saves** (`Snapshot`) lay a world's state over a fresh build of its map; another `Snapshot.VERSION` is not offered. Everything
has a uid (`World.mint`), the map seeds the same way every time, and only the world's dice (`World.rng`) are rolled.

**Balance target:** a town funded once and left alone has no collapses and forms no real capital for a month. Levels are the
hero's money. Measure a change with `tools/epoch.gd` (a year) and `tools/probe_camp.gd` (many towns), at a 0.1 s step.

## Quests and the story

The story is told in **chapters** (`StoryChapters`; each its own guide in `story/quests/`). A new story world ("Begin story" in the
menu) begins at **chapter 1, Getting by** (`ChapterGettingBy`): the hero wakes on Kaiserstraße with $0, no gun and a heel of bread,
a barrel fire at their feet and fires all the way down to the square, and is the only hauler (no cart runner; each vendor has
the float to mend their own stand). They learn the economy with their hands, one shop at a time, water first: haul water to the
seller in the first block and drink at the tap, carry leftovers to the baker one street down and buy a loaf with the 30% fee,
hand bottles in at a depot a block further on ($1 each; the tent city keeps its own), haul scrap to the tailor and buy a coat,
then on down the street scrap to the mechanic (and a board), scrap to the repairer (and a battery) and leftovers to the
wasteman, then walk to the tent city. A first aid post just north of the water is kept for the hero (`Hospital.for_hero`):
passing out anywhere, they come round there, not robbed. The street sellers have no needs (nobody to buy from until the hero
hauls), and the tent city has none of those trades of its own: just its keeper, a depot and a medic. Chapter 2 (the crash, the
gun, the tent city funded) is what the story used to begin with; a world with no chapter recorded still begins there, and
`--chapter=N` jumps a developer there. **The hand-off** (`ChapterHandoff`): the last lesson done, rotors, dark, and the game is
built again at chapter 2 with its own opening; the record moves on, the hero keeps all they had (`StoryChapters.pack`: money,
bag, gear, needs), a save of chapter 1
still loads as one (`StoryChapters.of`), and chapter 2 is checkpointed as it begins. Bins and taps open like chests on the bag screen (click to move an item across; left click does what E and Q do, at what you are facing and close to, until you hold the
gun).

Everything asked of the hero is a quest (`Quests`, written as `QuestShelf` says). A tile has its town's (`TownQuest`): meet
the keeper, five tents, mend two stands, feed, invest, grow, invest again. The story (`story/`, entries in `QuestBook`) opens
at 6:47 on the Hauptbahnhof's forecourt: bankers crash, the gun drops. Its first town is a ring on that square, as a plaza's
is anywhere (`Scenario.market_site`, hand-placed: the map has no area for it). The station's front and main entrance are the
story's own drawing (`StationFrontView`: the map draws only a building's parts, and none is its front). Behind the three
doors is a warm entrance hall (`StationHall` the model: its size, and the notch it cuts in what walkers treat as solid;
`StationHallView` the vault, window and shopfronts, which are dressing and sell nothing). Through its far doorways is the
concourse (`StationConcourseView`: glass and iron roof, shops down both walls in the same bays the stalls will move to,
two kiosks, the information desk, gates to the platforms, shut). The walkers' grid reaches only 60 m past the stands it
holds, so the concourse's walls count for walkers only once stands are inside it. Above a stand (tiers 1 to 3) a
business is drawn as a committed stall (4 to 6, `Stalls`: the food and drink trades), a trailer or truck (7 to 9, `Trucks`,
every trade) and, to come, a storefront (10 up). A level's `look: "<kind>_t<tier>"` names one (`TierLooks`;
`tools/capture_trucks.gd` shows them); no level row wears one yet. A **tutorial** brings up that town; once the stands run
and the bankers have eaten, they send a **letter** to the Bank: tram 11, its breakdown by **Mr. Nobody**'s house (stories of
money, `Sage`), the gate, the golf cart, the receptionist, and a lift to a technician and the first gun cradle. Three more towns wait with only their
keepers: by the Bank's gate, at the farms of Im Bärengarten, and at the harbour; fires line the ways and a taxi opens. Places
are latitude and longitude (`StoryPlaces`).

## How a tile becomes a world

1. **Fetched** (`Launch`, `TileFetchController`) into `TileSource`'s cache, once.
2. **Read** (`OsmImport`, `OsmRoute`) into a district with a margin of its neighbours, and its hills (`Landform`).
3. **Laid out** (`TileLanding`): a mapped square or park (`OsmDressing.is_park`: parks, village greens, recreation grounds;
   not cemeteries, verges or gardens) with room within 90 m of the chosen point takes the atom as a **ring**
   (`SiteFinder.plaza`, `Atom.around`): stalls 11.5 m from the fire and facing it, each keeper's tent beside their stall with
   its door to the fire (so no customer walks over a home), camp piles out behind, the way in left open, latecomers on a
   wider ring (`Residence.pitches`; 18 m clear of walls, water, rails, road edges, hedges, fences, pitches, playgrounds and
   allotments; trees there are felled, and victory gardens are dug outside it). Otherwise `SiteFinder` picks a quiet,
   level street near the chosen point; then streets,
   walls and water, parks, farms and passersby, each tile's atom and litter (`MapLitter`, a point in every 80 m block), lines.
   Where the street has room on both sides (3.5 m of pavement across), the atom is a **popup market** (`Atom.MARKET`): stalls
   facing each other over an aisle, food across from drink, latecomers on either side, bunting, bulbs and banners over it
   (`MarketView`; the bulbs light it at night). A level street's aisle is 3 m. Otherwise the stalls line one side
   (`Atom.LAYOUT`). Saved towns stay as they were.
4. **Drawn** (`TileBake`): each tile from its own map alone, cut at its edges; `DressingController` adds trees afterwards.
   Water lies 2.2 m under its banks (`WaterBuilder`), the ground cut away over it, quays down into it, rippling. A street the
   map tags `bridge` stands over it on a deck and piers, the water running on beneath (`OsmWater`'s `channel`); one that
   isn't tagged is land across it. Only a view: water is solid to walk as before.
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

**The simulation runs without the 3D world.** The economy never depends on a view, a body or a scene: a `World`
is a `RefCounted`, movement is model data (`Walking`, `RoadGraph`, `Navigation`, `Footprint`), and `test_architecture` forbids the
physics space, navigation server, scene clock and the view's `Ground` in any model file. Only the hero's position is pushed in
by the controller; what it *does* (crossing a doorway, picking up money, noting objectives: `Hero.step`, `Quests.step`) is the
tick's. What runs where:
- the hero's tile and its eight neighbours run in full detail; every other tile, and every tile nobody has visited yet
  (`Zones.asleep`), runs in **summary** (`TileSummary`, 10 s jumps): businesses, bins and crops produce, runners haul, people buy,
  levels climb, shipments hop between bays. An unvisited tile's people hunger and buy like anyone's;
- summary has no walking, but an errand is **charged its walk**: the legs from where the drone stands, by the streets and over
  the hills (`Walking.walk`), at its pace, into `Drone.busy`; the drone then stands where the errand ended, so far trips are
  slower than near ones and the next is measured from there. An errand is done as it begins, so what it brings is up to one trip early;
- `Crop.step` is independent of `dt`, so a long jump grows what many short ones would.
Not yet: catching a world up by the real time spent away from the save, and several worlds at once. Cost of a 0.1 s tick
(`tools/bench_zones.gd`, 9 people and 7 businesses a market; measured 2026-12-10): 1 market 0.4 ms; 4: 1.6 ms in one zone, 1.5 a
zone each, **0.5 with one running and the rest in summary**; 8: 3.9 / 3.1 / **0.75**; 16: 12.0 / 6.7 / **1.2**. A zone alone
still grows a little worse than linearly: everyone content asks each tick whether better food or drink is on sale, of the
zone's stands that could sell it (`Supply.sellers`); fencing zones and summarising the rest keeps it flat.

**The crowd.** Part of the simulation, built for every tile of every world by `World.add_crowd` from its map; no
landing or story makes its own (a story puts what it knows on the map: `doors`, the station's). `MapTraffic` estimates **density**
(each building's floor area as residents or workers by its kind) and **foot traffic**: walks from homes to stops and shops, from
stops to work and through the tile, laid along the streets and weighted. Passersby take those walks and buy only within 25 m of
the streets they walk (`Passersby.walk_in`, `_off_way`), so a stall on a heavy street sells and one up a back alley hardly does.
How many pass is what a tile's walks add up to (3000: an ordinary crowd), and the map (M) washes the heavy streets raspberry on
one scale for every tile (3000 on a stretch: full), so places compare. Both scales were set from the story's Frankfurt tiles; the
other numbers (floor per person, what a stop draws, fade with distance) are guesses. **The player picks the market's spot** on each
new tile (`SiteScreen`, after its map is fetched, before the world is built): the same wash, the figure under the pointer, and
where the camp would stand for a click (`TileLanding.camp_for`; it needs room, so it may move off the click).

**Placing a new worker.** Choosing someone with a stall at the tent screen closes it for the ghost (as for a barrel
fire): their stall, with the tent beside it in a ring and a camp's pile. Within 6 m of the hero, 60 m of the tents, on open level
ground; paid as it goes down, a sign there until they come (`Lodging.claim`). Gardens and pits are not placed. A stall once down
can't be moved. A **runner** has a stall too (`HaulerStall`, their place to wait; to grow into a depot, not built: no stock yet).

**Logistics bays.** A runner's stall is a bay. A business whose town has **no source at all** of something it needs
is sent it from further off (`Freight`): each runner carries it one hop, bay to bay, as far as their rig reaches (200 m by cart,
600 m with a trailer), and only when their own town wants nothing carried. Every leg earns its own fee, paid by the business that
gets the goods, so far goods are dearer. A shipment keeps its route as a list of bays (`path`): a hand-laid route would be the
same list (not built). Part of the simulation, so it runs in towns out of sight. Goods leave a tile no other way. A runner's
stall may go up to 250 m from its tents, inside their tile, as an **outpost** (`Lodging.BAY_REACH`): its runner relays first, and
walks back to shop. The map (M) shows bays, how far each carries, their links, and shipments on the way. Crossing empty tiles
is left to planes, boats and trains, later. Not yet: stock held at a bay, cargo drawn on the runner (they look empty-handed).

**Adding a feature:** a folder in its space; in `World` a field, `_end_of_tick` if it ticks and `SAVED` if it has state (a new
list of things in `World.LISTS`); fields a save must leave out (computed, or rebuilt with the map) in the class's own
`const DERIVED`; its controller in `GameController`; new things into `World.arrivals` so `WorldViews` draws them. After a new
`class_name`, run `godot --headless --path . --import`.

**Adding an item, crop, ore or tier:** its row in `Catalog` (an authored price only for a raw good: a made one is priced up
from its inputs, `_price_up`), a recipe or ladder row on the business that makes it, and its trade's row in `Trades`. That
runs. To be seen well, a colour and a sign in `ItemLooks` and a pictogram in `ItemIcon`; without them it draws as a crate in
its class's colour. `test_content` checks prices, buyers and looks.

**Adding an errand** (something people go and do): a class on `Errand` (who wants it, the job, whether it is still there,
where to stand, what happens, whether a dormant tile does it) and a place in `Logistics`' lists, which also set the order
vocations are asked in. The errands are in `npc/agents/errands/`; hauling, collecting and field work are their own.

## Tests and tools

	tools/test.sh                          # sim, scene, intro and menu at once, about a minute
	tools/test.sh sim --only=levels        # tests whose name contains it; or: scene, intro, menu
	tools/test.sh slow                     # the long simulations (test_slow_*)
	godot --headless --path . --script tests/run.gd -- [--update-manifest] [--slow]

- Sim tests are `test_*` methods in `tests/sim/` and `tests/story/` (`TestCase`, `Fixtures`). `tests/expected_checks.json`
  counts each one's checks, so a test that dies partway fails; update it after adding tests.
- `test_architecture` holds the spaces, headless models, own dice, that nothing below the story names its places, that the
  economy's model holds no colour (but the trade table's looks), that the save names no class above the engine, and that only
  the story's seeding writes the economy's state; what is still owed is listed there.
- `tools/fingerprint.gd -- out=<dir>` saves three worlds run headless, at full precision: a change meant to alter nothing must
  leave its files the same.
- Story tests litter only the towns (`LeanStory`); `Fixtures.full_story` and the intro suite build it as played.
- Tools: `tools/capture*.gd -- <dir>` (screenshots, on `CaptureTool`, one subject each), `probe_*.gd`, `bench_zones.gd`,
  `epoch.gd`, `fingerprint.gd`, `check_stages.gd`, `make_tile.gd -- lat=… lon=…`; arguments are `name=value` (`ToolArgs`). A
  probe whose question is answered is deleted (git keeps it). The story's map: `story_map.gd` and `story_land.gd` fetch from Overpass,
  `story_tiles.gd` cuts the tiles. **A game or tool run by hand writes saves: give it its own `XDG_DATA_HOME`.**

## Not yet in the story

A running list for the story's next redo and re-render: what was added since it moved onto tiles (2026-11-30). Add to it.

- Stacked hunger, food tiers, grain loaves and strawberries, victory gardens, compost.
- The wallet as the business's account, $50 × 10 levels, order signs, the choice made at each level.
- Characters: outfits, walks, tourists, trade surnames.
- The electronics bench (batteries, chips, phones); the recycling center's sorting line and sorted scrap.
- The cellphone (now the bench's level 4), power outlets, pedal buggies.
- The nearly black night and the flashlight (the bench's level 2): no quest tells of either.
- The gun tiers, right click to invest, the scroll wheel.
- Upgrade rooms: the ECB's cradle works, but no quest leads the player to fit a gun.
- Re-render: the story's maps were fetched before bank points were asked for.
- Re-render: street lamps are missing where the night needs them (none within 40 m of the first tent city).

## Directions

Agreed as directions, none of it built.

- **Relics, for the story.** Rare finds in the scrap (old coins, notes of dead currencies, a jester's playing card) that carry
  the thread of money dying long before the ending.
- **Hazards.** Police and fire each need a hazard to answer (crime, spreading fire). Not planned.
- **Power.** A pedalling keeper: an NPC who pedals for pay, a socket where there is none.
- **Areas.** The wasteman's area is one radius and one level: a second level, a second trade that makes an area (a bench, a
  shrine, a lamp: `MachineDef.area` is a row), and the solar panels joining the same list.
- **Materials.** Glass; metal for trailers; a buyer for each good nothing asks for yet (a trailer for the bike hauler's level,
  `Runner.LADDER`; chips, planks, motors, engines).
- **Placing.** An auto/manual choice at founding, a Q build menu, a tight-space auto layout (agreed 2026-12-10).

## Open

- The hero's cold was tuned against street fires that are gone: away from a town's fire it is harsh.
- A full town is flat: nothing levels without the hero. A small steady source of new money is the lever in mind.
- `TileSummary` (the people's, `npc/agents/`) warms by a fire anywhere in the zone, where the full tick warms by distance.
- The wreck is only drawn by the intro; `capture_tiles` without `keys=` errors.
- Logistics at scale: plan idle people and runners less often (a behaviour change: the rest of a big zone's tick), match in
  batches, cache distances, urgency as data on a request.
- Worlds keep to one 25 km region, positions aren't re-centred on the hero, and every tile is drawn at once.
- Sorted recipes were priced when a third of the line's pieces were the right kind; with five kinds it is a fifth, so a sorted
  recipe takes more raw scrap than its raw one. Price them again.
- Tier to level: a level's look should come from its trade's tier model (stand below 4, stall 4-6, truck 7-9, storefront 10+;
  `TierLooks`, `Stalls`, `Trucks` are drawn, `tools/capture_trucks.gd`, but no level wears one). Needs the say on which level
  wears which tier, and the price curve past level 5.
- `MachineView`'s stands still build their changing parts (loaves, heaps, signs) as one node each (`Look.box`), not through `Kit`.
- Presentation is half of `engine/` (`engine/view`, `engine/map`): it could be a space of its own, reading the model only.
- The station's set pieces are wired in four places (`Scenario`, `StoryViews`, the world): one object per set piece.
- The mining pit's art (a windlass and a heap of ore) has not been looked at in a screenshot.
- Designed, not built: the planner's quests after the lift; the seven sins and virtues; block and district tiers; level 3 on
  (café, bakery, hotel, scrap yard, tailor, e-bike) and new trades (builders, groceries, a sorting yard, a clinic); merging saves (three-way against the seed, money = host + guest − seed) and co-op (the host simulates, guests send
  commands); banks, rent and credit, parked.
