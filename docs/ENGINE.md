# The engine

The rules of Fiat Frenzy's simulation, stated once, each with the code that implements it. A rule that is not here is either a
detail of one feature (see the feature's own file comment) or story (see `docs/story.md`). Anything marked *(to come)* is designed
and not built.

The engine is headless: no nodes, no input, no rendering (`tests/sim/test_architecture.gd` checks it). Views read it; controllers
call it. Its code is in `engine/`, and what agents decide (needs, errands, hauling) is in `npc/`, on top of it (see "The four spaces" in
`docs/review.md`).

## 1. Things

**1.1 World.** The one container of state and the owner of every system (`engine/world.gd`). It holds lists of agents and assets,
the clock, the ledger, and the systems. Nothing in the engine holds a node.

**1.2 Agent** (`Drone`, `engine/entities/drone.gd`). Someone in the town: the hero, a vendor, a cart runner, the bottle
depot's attendant, a medic, a passerby, a story character. An agent has:
- **needs**: three bars, `hunger`, `thirst` and `warmth`, from 0 to 1 (§3.1);
- a **wallet** (dollars, a plain number);
- a **position** and a **zone** (§6);
- a **job**: the errand it is on (§3.3), or none;
- a **home** (`bed`: the residential asset it sleeps in) and **work** (`stand`: the commercial asset it runs), or none;
- **growth**: a person's experience and level, which is money the hero has given them (`engine/core/growth.gd`). Whoever runs
  a business is shown its level instead (§2).

Flags: `needless` (its bars stay full: the rich shop owners, the depot's attendant, story characters), `aloof` (takes part in no
errands: the hero, whoever stands behind a counter),
`care` (`""` fit, `down`, `carried`, `patient`: §3.6).

What only some agents have is a **component**, null on the rest, saved with its owner: `runner` (a `Runner`: a cart runner's
business, §4.4). What people last said is the chatter's (`Chatter.of`, a `Speech`), not saved.
Assets follow the same rule: a tent city's homes are its `residence` (§3.5).

**1.3 Asset** (`Premises`, `engine/entities/premises.gd`). Property in the town: a stand, a tent, the bottle depot, a first aid post.
Every asset has an `owner` (an agent's uid), a `zone`, a place (`pos`, and `front`, the way it faces the street), and is a
a `kind` (a Catalog id) in a `trade`. A stand also climbs **levels** (§2). Its footprint is solid (`solid()`,
`engine/core/footprint.gd`).

The classes of asset:

| class | what it does | code |
|---|---|---|
| commercial | crafts an item from its inputs and sells it (§3.2, §4) | `Machine` (`engine/entities/machine.gd`) |
| residential | houses agents and warms them at night (§3.5) | `Machine` with a `Residence` (`engine/lodging/residence.gd`: its row of tents and their `Shelter`); it still crafts and sells the keeper's wares |
| money | the bottle depot: pays the deposit on bottles handed in, out of the town's fund (§5.1) | `BottleDepot` (`engine/deposit/bottle_depot.gd`) |
| medical | looks after the collapsed: a medic's first aid post (one bed; the medic tends those down nearby), then the medical tent (beds and an ambulance) | `Hospital` (`npc/medical/hospital.gd`) |
| camp | the salvage trade: a homeless camp turns scrap into an old skateboard, or, at level 2 (a bike camp) and by the player's choice (§4.1), an old bike, which the hero rides and a runner needs for their own level 2. Both are sold at a flat price, cheap and slow (`ItemDef.speed`) | `Machine`, pitched with its pile by `Camp` (`engine/salvage/camp.gd`) |
| clothing | a thrift stall stitches old coats from scrap. At level 2, a clothing shop, it can make coats of scrap and cotton. Flat prices: the hero is the buyer, for now | `Machine`, pitched with its own pile by `Camp.pitch` |

**1.4 Resource.** Something that can be held in an inventory: an **item**, defined once in the Catalog (`ItemDef`), with a
class: `food`, `drink`, `material`, `warmth`, `vehicle`, `board`, `clothes`, `document`.
- An item may *restore* a bar (food, drink).
- It may be *scavenged*: the town's base inputs gather in its bins (§4.3): scrap, recyclables (bottles), leftovers, water.
  Leftovers and water have a worth the stalls pay into the town's fund on delivery; scrap is free; a bottle is worth its deposit.
- It may be **gear** (`gear`): ridden or worn, in a loadout slot (bikes, boards, clothes). A ride has a `speed`, and clothes have
  `insulation`, which makes a warmth bar last longer in the open (§3.1).

**Money is not an item**: it is a number on a wallet, a hero's pocket, or a bill (§5).

**1.4a The one root: what the town throws away.** At level 1 everything is made of what is salvaged from the bins: food and
drink of leftovers and water, everything else (boards, coats, tents) of scrap.
Higher levels take other inputs as supply chains grow. `test_trades` checks this rule.

**1.5 Inventory** (`engine/core/inventory.gd`). Counts of items, with per-item capacities. An asset's output inventory *offers*
items (`offer`) and its input inventory *wants* them (`want`); these flags are what supply searches read. Stacks of ten make
slots (`engine/core/stacks.gd`).

**1.6 Catalog** (`engine/core/catalog.gd`). All data: every item (`ItemDef`) and every kind of asset (`MachineDef`), each fact in one
place. (A bin's kinds are in `WasteBin.KINDS`, the one place their rates are set.) Systems read it and never redefine a number in it.

## 2. Levels

**2.1 One table a business.** Every business that levels has a `Ladder` (`engine/core/ladder.gd`): its rows (`LevelDef`),
level 1 first. A stand's is `MachineDef.ladder` (in the Catalog), a hauler's `Runner.LADDER`. A row says the **materials** the
level asks for, what it **opens** (products), and what changes with it (name, keeper's title, look, tent room, a hauler's speed
and load). A new level, or a new trade's levels, is rows: no code. The whole table is in `docs/upgrade_trees.md`.

**2.2 One price curve** (`Ladder.price`): level 2 costs $50, and each level after ten times the last.

**2.3 The rule** (`Levels`, `engine/systems/levels.gd`):
1. when the owner's savings (their wallet) cover the price, the materials' worth at base prices and their reserve, they **pay
   the price**, sunk (`Ledger.sunk`), like a repair. Nothing is paid while some material can't be had near
   (`Levels.missing_source`: what the bins give always can; anything else wants a business within a runner's reach that makes
   it, or can);
2. that is an **order** (`Rank`: the level reached and the level paid for). The materials are brought: a stand's by the runners,
   into its input store, over what its own crafts keep in hand (`Machine.materials_wanted`, `materials_in`); a hauler fetches
   their own, buying it like any customer (`Hauling.rig_job`, `Runner.parts`);
3. when all are in, they are used up and it **is that level**, at once.

It needs a working business and an owner who is fit and has needs.

**2.4** A levelled business keeps its uid, kind, owner, place, stakes, takings and stock. Each level is 25% more production and
a slot more shelf. Nothing comes back down. There is no rent, no tax, no loan, no repossession.

A person's level (`Growth`) is something else: experience from the money the hero gives, at 1.5× a level. The hero's opens the
sage's stories. Savings are mostly the hero's printed money, since owners stop collecting bottles at `Collecting.ENOUGH` ($25),
under the $60 a level 2 takes to start.

## 3. Agents: what they want and do

**3.1 Needs** (`npc/agents/needs.gd`). Bars fall with time: hunger and thirst in their `Drone.BARS` seconds, warmth
`NIGHT_COOLING / DAY_COOLING` times faster at night. Heat sources add warmth: every barrel fire in range by an inverse-square
falloff (`Shelter.gain_at_sq`), being indoors (`Heating`: shops, houses and vehicles), and lying in one's own bed
(`Shelter.warm_rate`). A bar at 0 is a collapse (§3.6).
- **The cold is per drone** (`Drone.cold_spans`: how many seconds a full bar lasts in the open by day and at night; zero is the
  street's hardened usual, `DAY_COOLING` and `NIGHT_COOLING`). Whoever feels it harder also warms that much faster at a heat
  source, so a fire still fills the bar in moments. The hero's is short (`user/hero/cold.gd`).
- **Clothes** stretch the span: it is divided by `1 - Drone.insulation()` (the gear's `insulation` added up, at most
  `MAX_INSULATION`).
- Every atom has a barrel fire by its market (§8.1); its own people are housed, so it is for strangers. A vendor in need takes one of their own stand's items, free (`Needs._own_shelf`).

The bars are one table, `Drone.BARS`: each bar's class of goods (or errand) that answers it, how long a full one lasts, and
whether a bought item is used up to refill it. A new need is a row there: what drains, demands, eats, and the bars on the screen
read it.

**3.2 Demands** (`Needs.demands`), in order:
1. **survival**: `food`, `drink`, `warmth` (each bar's class, `Drone.BARS`) for each bar below `NEED_BELOW` (warmth also below
   `NIGHT_SEEKS_WARMTH` at night), lowest bar first. What answers one may be a stand's item or one of its wares
   (`Supply.best_offer`);
2. **vocation**: `repair` (a vendor whose stand is wrecked, who can pay for the repair and keep `RESERVE`). Nobody fetches
   their own stock: that is the runners' work;
3. for a runner, `rig` (their level waits on a part they can pay for, §2.3), then `haul`;
4. `collect`: bottles to the depot, for anyone short of cash (`Collecting`, §5.1);
5. `field`: a farmer's crop is waiting on work (§6.6);
6. `cash`: loose money within `Cash.SCAN`.

Survival comes first only when something can answer it: one who is hungry and can't pay for food goes on to the next demand (to
collect bottles, say).

**3.3 Planning** (`Logistics.plan`, `npc/agents/logistics.gd`). An idle agent takes the first demand that some supply in its
own zone can answer, and makes it its job:
- **food or drink**: the open asset with the best value, `price / restores + DISTANCE_COST × distance + WAIT_COST × queue`, that
  the agent can afford (`Supply.best_supply`);
- **warmth**: its own tent, if the tent city is standing, else the nearest fire with a free spot (`Supply.warmth_job`);
- **haul**: a load from a bin to whatever wants it most (`Hauling.haul_job`);
- **collect**: the nearest recycling bin with bottles, then the zone's depot (`Collecting.job`);
- **repair**, **cash**: their own stand, the nearest loose bill.

**The haulers' order of supply** (`Hauling.rank`): among the trips they can get through, a business running low (under half
its shelf) comes before any that isn't; then by what its product is: drink, then warmth (warmth, clothes, camping), then
food, then other goods by their tier (the business's level, and what its next level waits on as the tier after). Among
equals the fuller and nearer trip. Compost comes last. The delivery fee is the same for all.

Nobody sets off on a haul or a bottle run their hunger and thirst won't cover (`Needs.can_make`: the walk the way they
would go it, streets and all, with some to spare; a straight line rules out the hopeless ones first). They stay near the
market and eat first.

**3.4 Carrying out** (`Logistics.act`, `complete`). The agent walks to its stand point (`Walking`, `Navigation`), queues if the
target serves one at a time (`Queueing`), and completes: pays the price (the owner gets it less the heroes' stakes,
`pay_supplier`), takes the item and uses it (`Needs.eat`), or repairs (money sunk), or lies down, or picks up the bill. A job that
is no longer valid (sold out, room gone) is dropped and planned again. Pace follows need (`Needs.pace`). Someone inside a tent
(the medic at the first aid post) leaves by its open front (`Footprint.door`) before the way is planned.

**3.5 Homes: the tent city** (`Lodging`, `engine/lodging/lodging.gd`). The tent keeper's business (the "tent" kind) is a
town's **spawn factory**:
- It is tents for one person each, and it stands from the start.
- Everyone in the zone has a tent in it (`Drone.bed`, `Lodging.house_everyone`), the depot's attendant included and the story's
  scripted cast left out. While it stands, a tent keeps its person warm, day and night (`Lodging.is_housed`).
- Its level holds at most so many tents (`Machine.tent_room`): level 1 an atom's worth (§8.1), the hostel (level 2) twice
  that. A bigger layout gets `Residence.tents_cap`.
- **The hero chooses who comes**, tent by tent. The workers are one table (`Workers.TABLE`, `engine/lodging/workers.gd`):

  | worker | sees to | how many |
  |---|---|---|
  | depot attendant | bottles to cash | one a town |
  | medic | care | one a town |
  | cart runner | hauling | any |
  | lemonade seller | drink | any |
  | baker | food | any |
  | thrift seller | old coats | any |
  | camp keeper | boards and bikes | any |
  | farmer | grain or cotton | one a farm within `FARM_REACH` (220 m) |

- Putting up a tent (`add_tent(city, role)`; the hero pays the keeper `next_tent_cost`, $15, from their cash:
  `Commerce.put_up_tent`) queues that worker
  (`Residence.queue`); one arrives every `ARRIVE_EVERY` seconds while the tent city stands. `why_not` says why a worker can't
  be had (no room, already here, no farm land, no clear ground), and `missing` which needs nobody sees to
  (`Workers.NEEDS`). Choice is free: a town without food or drink collapses.
- Each sets up at the place its tent city keeps for them (`Residence.slots`, laid out by the atom). A second of a trade, or
  anyone with no place kept, takes the nearest clear ground along the city's street (`_place_for`); a farmer takes up the
  nearest free farm land. A business comes wrecked, its keeper broke.
- An empty tent nobody was chosen for stays empty. So a town never grows mouths without work. Nobody is turned out.

- Its keeper makes **tents**, **barrel fires** and **camp kits** from scrap and sells them (its wares, §4.1). A tent put down in
  the street (`Lodging.found`) is a new tent city at level 1, standing, one tent, kept by a newcomer who lives in it; a barrel
  fire put down is a barrel fire; a camp kit put down in a park is a homeless camp with its own fire (`Camp.found`). (The hero
  does the putting down: `user/hero/placing.gd`.)
- Each resident has a story for their ID card (`npc/agents/biography.gd`, from dice seeded with their uid) and `arrived_at`.

**3.6 Collapse and care** (`npc/medical/rescue.gd`). A bar at 0 and the agent is `down`. An idle ambulance carries them to the
medical tent in their zone (the hero also from a zone with no care of its own); a first aid post has no ambulance, and its medic
tends whoever is down in the zone. Care refills the bars and lets them go at 60% (the hero at 95%, five times as fast, but
robbed of their cash). Where nobody would ever come for the hero (no ambulance, no medical tent in their zone), they come round
by a fire after 20 s, robbed all the same (`Hero`, `user/hero/`).

## 4. Production and prices

**4.1 Crafting** (`Machine.step`, `craft`). A working commercial asset makes its item at `rate` crafts a minute (25% more per
level) if every input of the recipe is in its input inventory and its shelf has room. A wrecked one makes and offers nothing.
- **Wares** (`MachineDef.wares`): other things it makes and sells besides its item, each from its own recipe, at the item's flat
  price, on a shelf of `ware_cap`. A craft also makes one ware, the emptiest one its inputs allow. Its input store is sized by
  everything it crafts (`Machine.per_craft`). The tent city and the hostel: tents (4 scrap), barrel fires (2) and camp kits (6).
- **Products** (`MachineDef.products`): other things a business can be switched to **instead of** its item, each opened by a
  level's row, with its own recipe, rate and shelf (that shelf doesn't grow with the level, and no more input is kept in hand
  than fills it). It makes one at a time, the player's choice (`Levels.switch_to`, the **Makes** buttons on its screen); what it
  had made stays for sale at the price it had. A product may need something grown near (its `supply`: a grain loaf wants three
  plots of grain within a runner's reach, `Levels.short_supply`), or it can't be chosen.
- A business with more than one thing for sale has a sell slot for each (`Machine.for_sale`).
- What an item is for, when the hero uses one from the bag, is the item's own (`ItemDef.use`: equip, consume, place).

**4.2 The price rule** (`Pricing.after_craft`, `engine/core/pricing.gd`). Once per craft:
- shelf empty → up one `tick` (it sold out: too cheap);
- at least `BUFFER` (a tenth) of the shelf left over → down one tick, never below the floor;
- otherwise it holds.

The **floor** is what the inputs last cost (`Machine.floor_price`). A dearer delivery raises it. A flat-price asset (the story's
shops) never changes its price.

**4.3 The bins** (`WasteBin`, `engine/salvage/waste_bin.gd`). What the town throws away is what it runs on. Three bins, as a German
street has them, and a fountain, each gathering its item at its rate (a minute), up to a cap, free to take:
- **garbage**: scrap (tents, camps, coats; the materials of most level 2s);
- **recycling**: recyclables, bottles. It fills with what the people round it drink: its rate is a resident's, times the
  zone's residents (`Zones.heads_in`). Bottles are worth their deposit at the depot (§5.1);
- **organics**: leftovers, the food stalls' one input;
- **fountain**: water, the lemonade stand's.

`WasteBin.KINDS` is the table of the town's raw sources: each row its item, rate, cap, label, the street thing that is one on
the map, whether it is in the atom's own station, what a littered one gives and how far out a round of it may be. A new raw
good is a Catalog item and a row here (`WasteBin.add_kind`); the Catalog marks what the rows give as salvaged.
`tests/sim/test_chains.gd` adds wood, a carpenter and a joiner this way and runs the chain.

Bins come to a town in three ways:
- **its own**: an atom lays out a station of the three and a fountain (`Atom.add_bins`). It is what the town lives on;
- **littered** over a tile (`MapLitter`, §8.2): supply on top, for the towns and upgrades to grow into;
- **rounds** (§4.4): bins further out that only a better rig reaches.

A bin at a mapped one draws only what has gathered in front of it: the city draws the container (`StreetThings`).

**4.4 Hauling** (`npc/agents/hauling.gd`). A runner takes a load from a source (up to what their rig holds: a bin's, free, or
a shelf's, bought) and wheels it to the shop that wants it. **Cash on delivery:** the shop pays a bin load's worth into the
town's fund (`Deposit.fund`, the depot's attendant's wallet) and a flat `DELIVERY_FEE` ($0.40) to the runner for the trip,
whatever the load; the fee is the runner's income.
- **Runners bring every input.** One that no bin gives comes off another business's shelf: **the buyer pays the seller there**,
  as the runner loads up (a sale like any other, `Logistics.pay_supplier`), and the load is theirs (`Runner.bought`). So what a
  shop can have brought doesn't depend on the runner's pocket. That is a supply chain: raw goods to parts to products, each leg
  on a cart. A town with no runner runs out.
- The fee goes into what the shop's inputs cost it (`cost + fee / units`), so into its floor price (§4.2): a baker's bread carries
  its share of the walk. A bigger load is cheaper a unit.
- **A runner is a business** (`Drone.runner`, a `Runner`: its rank, load, deliveries, fees and `equity`), worth by its level
  like a stand. The hero can invest in it (§5.4); every fee is then split, the heroes' shares into their pockets.
- **Its levels** (`Runner.LADDER`): the shopping cart (1.9 m/s, holds 16) and, at level 2, the pedal bike with a trailer
  (4.5 m/s, holds 40, reaches 350 m), which asks $50 and an old bike (§2.3: $120 saved to start, of which $60 is the bike). Their
  fees alone barely keep them fed, and a camp doesn't make bikes by itself, so the hero funds both. Next in mind: a moped, a tuk
  tuk, a delivery vehicle: a row and a seller each.
- **Rounds.** Past walking distance the map has more to be had (`SiteFinder.rounds`: the nearest waste baskets, organics bins
  and fountains by turns, food and water first; `WasteBin.far_kinds`). A level whose rig reaches them puts bins there
  (`World.open_round`), each filling at `FAR_SHARE` of its kind's rate on top of the town's own; only a rig that reaches a bin
  fetches from it. It is how the town's supply grows past its station of bins.
- How much a shop holds of each input is `MachineDef.stock_crafts` crafts' worth (6; the lemonade stand 16, a cartload: its
  goods come on separate trips, and at six of each the stand sold out all day), one more a level.
- Scrap goes to whatever has room for it: a camp's input, or an order's (§2.3). The keeper pays only the fee.
- **The freight board** (`npc/agents/freight_board.gd`) is what a runner plans from: the zone's **requests** (each business
  short of an input the runners bring it, less what is already on the way) and **offers** (the bins and shelves holding a good
  somebody asks for). It is read afresh for each search, and each offer is weighed against that good's requests alone, so a
  search costs what is wanted, not every source times every business. A new supply chain needs nothing here: a recipe's inputs
  are on the board because the business is short of them.
- A trip is worth making when the destination is `MIN_LOAD` short and its owner can pay for that much (`Hauling.affordable`).
  What an order waits on goes as the last few of a store's room too: a level is not left waiting on its last pieces.

## 5. Money

**5.1 Where money comes from.** Three places make new money, each counted in `Ledger.printed`; passersby carry theirs in and
out (`Ledger.brought`, `taken`: §6.4):
- **the gun**: the hero's gift and investment (`Gun`), a skateboard's kickflips and grinds;
- **the seed**: what the map is built with;
- **the deposit** (`Deposit`, `engine/deposit/deposit.gd`; the people's side is `Collecting`, `npc/agents/collecting.gd`):
  whoever has less than `ENOUGH` ($25) walks to the recycling, takes up to `CARRY` bottles (a runner, a cartload), and hands
  them in at the zone's bottle depot for `DEPOSIT` ($1) each, taking only what brings them back up to `ENOUGH`. The depot pays out of the town's fund first (what its stalls
  paid for their leftovers and water: §4.4); only when that is empty is it new money (`Ledger.issued`). A vendor goes only
  while their working stand needs it (empty, or they can't pay for its next load); one whose stand is wrecked waits by it for
  the hero. So new money is walked for, by who needs it, and bounded by how fast the recycling fills. An atom left alone holds
  just above baseline (docs/balance.md).
**5.2 Where money goes.** It moves only between wallets, the heroes' pockets (`Ledger.pockets`) and bills. It leaves the town
only into `Ledger.sunk` (repairs, levels, and what the hero is mugged of while out cold) or in a passerby's pocket. A tent the
hero puts up is paid to the tent keeper, a sale like any other.

**5.3 The invariant.** `World.total_money() == Ledger.printed`, on every tick, in every test that moves money (the total counts
what was sunk and taken away, less what was brought in).

**5.4 Stakes** (`engine/core/equity.gd`, bought with the gun's contract: `Gun.invest_ex`, on `Levels.business_of`). A business
is worth, to buy into, what its **level** says: $50 at level 1 and ten times that at each level after ($500, $5,000...). The
heroes together can have the most whole dollars **under half** of it in it ($24, $249, $2,499: 48%, 49%, 49%). A contract buys
all there is room for, printing only what is accepted, **into the owner's wallet**: it is savings towards the next level (§2.3).
A share is the dollars put in over the worth, so reaching a level (`Levels`) leaves each stake a tenth of what it was, to be
bought back up (`Equity.revalue`). Gifts don't change the worth. A sale pays each hero their share into their pocket
(`Ledger.share_out`). A runner is a business too, worth the same by their rig's level, and each delivery fee is split the same
way (§4.4).

## 6. Time and space

**6.1 The tick** (`World.tick`), in this order:
1. clock;
2. dormant zones in summary;
3. assets step (craft; the bins gather);
4. sleepers wake;
5. agents act, in a shuffled order (`World.shuffle`), and their needs decay;
6. the end-of-tick systems, in `World._end_of_tick`: the engine's are rescue, borders, levels, lodging, passersby and chatter
   (the deposit has no turn of its own: it pays when bottles are handed in). The game's world puts the hero first (`Hero`: their
   needs, their zone, the zones' `focus`, coming round) and the vehicles (`Transit`) second, and the story's watchers (sage,
   quests, attention) last.

**6.1a The engine alone.** `World.new(false)` has only the engine's and the people's systems. A headless run needs nothing
else: a bench, the epoch sim, a map of anywhere. Nothing in `engine/` or `npc/` needs a hero. Where one is about, they can
collapse and be rescued like anyone, people talk to them, and the zone they are in wakes when they walk into it
(`Zones.zone_for`, `Zones.wake`, from the hero's system).

A game day is `Clock.DAY_SECONDS` (600 s); night falls at `NIGHT_FROM` of it.

**6.2 Zones** (`engine/systems/zones.gd`). Everything belongs to one zone, and every search looks only in the asker's zone. A zone
runs in one of three ways:
- **full detail**: walking, queues, talk;
- **summary** (`TileSummary`): coarse steps of `COARSE_STEP`, with the same plans and completions without the walk; warmth is kept
  by a fire;
- **asleep**: not at all, until the hero arrives.

`active` (empty means all) says which run in full. Zones meet only through named ways: a lift (`Portals`) and the borders
between tiles (`Borders`: carts of goods). Money crosses only in wallets.

**6.3 Places.** Positions are metres on the ground plane. A tile is a zoom-16 web-map tile, and positions are metres in its
zoom-10 region (`engine/core/tile_key.gd`). Agents walk on half-metre grids per zone that hold every footprint and building
(`Navigation`), along streets when there is a road graph (`Walking`); a short hop the streets would make much longer (across a
square) goes straight (`Walking.way`). The map's kerbs (`World.kerbs`) are flat to walkers; a skateboard grinds them and is
slowed by cobbles.

**6.4 Passersby** (`npc/agents/passersby.gd`). People passing through, from gate to gate (`Passersby.gates`, the landing's to
say: none, and nobody passes). More set out at rush hours (`Passersby.rate`), in clumps from a stop; about 25 at most. Each has
a level, the cash that goes with it, and hunger and thirst. On the way they pick up loose money first, then call at a stand
near their way that sells what they are short of, queuing like anyone; a stand keeps its last few for the town (`KEEP`). One who
leaves still short of what they never had is a lost sale (counted by day, shown on the HUD). They are drones in a list of their
own (`World.visitors`): no errands, no collapsing, no bed, nothing in the bins. Their money is new to the town
(`Ledger.brought`), and what is left leaves with them (`Ledger.taken`). The town's balance is measured without them: they only
add demand, and the bins' rates are what limit how much of it can be met.

How many pass through a tile is read off its map (`MapBusy`): built floor area, stops and stations, pedestrian streets (0.15 to
3 times an ordinary street). Their ways run between its stops and where its streets leave it. In a world of tiles they walk only
on the hero's tile (`Passersby.near_hero`).

**6.5 Transport** (`engine/transport/`). What the hero rides is a `Vehicle` (`World.vehicles`, each by its `name`: a bus, the
bank's golf cart, a train, a tram), driven by `Transit` along a smooth `DrivePath` (corners rounded, speed by the bend), as big
and as able as its kind (`Vehicle.SPECS`: bus, cart, train, tram, taxi; heating, the floor money lies on and a shot fired aboard go by
its size). It goes one of two ways:
- **on a line** (`Line`: a polyline and its stops by distance along it; `Transit.add_on`, `ride`): stop to stop. Most go round
  (`Vehicle.wraps`): from the last stop off the line's end and on at its start, off one edge of the map and in at the other. The
  others (the golf cart) go back and forth, turning in the road. A tile's lines come from its map
  (`TileLanding`): its railway (`Line.pick`, OsmRail) and a bus route through its own bus stops along the streets
  (`Line.through`). A mapped route (`OsmRoute`: a route relation's ways and stops, kept in a district's `routes`) makes a line
  too, with a number and a colour: the colour is drawn between its rails (`RailBuilder`). Pavements are cut clear of a tram's
  track (`Kerbs`). The line is made again with the map on every build, so a save keeps only where each vehicle is on it.
- **sent** (`Transit.board`, with the hero aboard; `Transit.send`, empty): somewhere, through places on the way, by the
  streets or straight (a route laid out by hand).

**Taxis** (`Taxis`, `engine/transport/taxis.gd`) are the sent kind: no line, only points. A **stand** is a named place laid out
by the map (`Taxis.stands`); the service is shut until something opens it. `call_to(point)` drives the empty taxi there along
the streets, `ride_to(point)` takes the hero, and `destinations` is every stand but the one it is at. Nothing in them says a
point must be a stand, so a call from anywhere to anywhere is the same two calls. *(To come: the phone, which calls from where
the hero stands and picks a point on the map; a fare; more taxis. For now there is one, free.)* The hero's side is
`TaxiController` (`user/transit/`): at the taxi or its stand E rides to the other stand, or with more than one to go to, the
number keys pick from the prompt's list; at a stand it is away from, E calls it over.
A landing may keep a vehicle to itself: wholly (`Landing.own_rides`: the story's golf cart), or while it says so
(`Landing.held`: the story's tram, until the letter quest has used it). `Transit.ride` takes it to its next stop, or straight
through to a named one.
Arriving is a signal (`Transit.arrived`) with the vehicle's `flag`; the composition root gives it to the story's quests. The
hero's side (the door, the walk in, the seat, the walk off) is one `RideController` for every ride; a line's vehicles are
boarded through a `LineRideController`, the story's through `QuestController`. A vehicle's sign is its line's name. A bus is drawn
by `BusView`; a tram or train by `TramView` (doors on both sides: whoever gets on uses the side they stand on, and off the side
with a platform); a tram's stops get a sign in its colour (`TramStopView`).

**6.6 Farm land** (`OsmFarms`, `World.farms`). A tile's fields (`landuse=farmland`), glasshouses and allotment or community
gardens, each cut to the tile (so a field over a border is each tile's own part of it), with its area, a crop (the map's `crop`
where it is grain or cotton; else glasshouses cotton, a trial under glass, and fields and allotments wheat) and a post at its
edge nearest a street. A plot mapped
inside another of its kind is not counted again. Greenhouse buildings outside any farm area, taken together where they stand
close, are glasshouses too. A small building on an allotment is a low garden hut (`OsmFarms.lower_huts`). The shapes are asked
for whole (`TileSource.land_query`). The story's Frankfurt has its farm land and posts too (`StoryGround.load_district`).

Land is worked once someone is chosen for it: a **farmer** is a tent's worker (§3.5) who takes up the nearest free farm
within walking reach, with a stand at its post (`World.add_farm`, a `Machine` of `grain_farm` or `cotton_farm`) and a plot for
every 1,000 m² of it, six at most (`OsmFarms.plots_of`). A farmer is one of the town like any keeper: they eat, drink, keep
their takings and need their stand repaired. A stand grows its crop of nothing but their work and sells it off its shelf.

**The crop** (`Crops`, data; `Crop`, `Machine.crop`, saved). A crop is a year in stages, squeezed into a few game days (winter
wheat 3, cotton 2). Each stage lasts its share of that; a stage with **work** (sow, feed or tend, harvest) is not over until
the work is done too, `work` seconds a plot. At the end of the harvest stage the whole crop comes onto the shelf: the farm's
rate over the crop's days (15 grain or 10 cotton a plot); the shelf holds two harvests. While the shelf is full the ripe crop
**stands uncut** (`Crop.held`); what a harvest has no room for waits too (`Crop.standing`), comes in as the shelf sells, and
nothing is sown until it is all in. Nothing grows while the stand is wrecked.

**The farmer's work** is the errand `field` (`Fieldwork`), after needs, repairs and bottles: a spell of `SPELL` seconds at one
spot of the land, rows behind the stand, then they plan again. A town in summary does it too. **Level 2** (a tractor) does the
work four times as fast. **Compost** (the bins' leftovers, `MachineDef.boost`) is never needed: it goes on as the crop is fed,
each load adding two units to that harvest, and runners bring it only from a bin at least half full, after every other trip.

What the player is shown: the field and a teaching bed behind the stand (`FieldView`), the tractor (`TractorView`), the stand
screen's crop calendar (`CropPanel`), and in the story Q at a farmer (`FarmerTalk`). Every fact has its source in
`docs/crops.md`. Grain goes into the bake shop's grain
loaf and the coffee stop's coffee, cotton into the clothing shop's coats (§4.1). While nobody in town buys the crop, the farmer
lives on bottles, as the camp keeper does. Haulers work inside one town, so a farm supplies only its own. *(The story's
town at the station has no farm land within reach.)*

## 7. Determinism, names, saves

**7.1 Dice.** The engine rolls only `World.rng`, and while seeding, a zone's own dice (`World.random()`, seeded by the zone's name).
Never the global `randf` (checked by `test_architecture`).

**7.2 Names** (`World.mint`). Seeded things are `<zone>#<n>`; things made in play are `<author>/<n>`. References between things
are uids.

**7.3 Saves** (`engine/core/snapshot.gd`). The state of a started world, laid over a fresh build of the same map: every script
variable of the things in the world's lists and of the saved systems, by uid. What the map gives (streets, walls, kerbs, land,
farms) is not saved: the build makes it again. A save from another `Snapshot.VERSION` is not offered.

## 8. Towns and tiles

**8.1 The atom** (`Atom`, `engine/core/atom.gd`). The seed of every town, the smallest one that keeps itself going.
`Atom.seed(w, zone, at, site)` puts down only the tent city and its keeper (standing, one tent), its own bins (a station of
garbage, recycling and organics, and a fountain) and a barrel fire, and keeps a place on its street for each default worker
(`Atom.LAYOUT`; where things stand along a street is `StreetFrame`'s). It grows by the one mechanic: each tent the hero puts up
brings the worker chosen for it (§3.5). `Atom.grow` grows it without choosing (tests, benches, tools), in the table's order,
to eight people: the keeper, the depot's attendant, a medic with a one-bed first aid post, a runner, and the keepers of the
lemonade stand, bakery, thrift stall and camp. Its tent city's first level holds exactly them (`Atom.size`). The target, for
one funded once and left alone, is **no collapses**. The story's towns are atoms too, with the story on the first
(docs/story.md).

**8.2 A tile: from the map to a world.** A world is a list of tiles; a save keeps the list (a tile and the point chosen on
it). Several tiles, and adding one to a save, are by launch option until the menu has them (README).
1. **Fetched**, once, before anyone lands (`Launch`, `TileFetchController`, or `tools/make_tile.gd`): two answers
   from Overpass, the streets and buildings, and the land (water, farms, green, street furniture, tracks and routes), and the
   relief it lacks, as elevation pictures. They are kept raw in `user://tiles` (`TileSource`), so a tile is the same every
   time after. A landing without all of them does not start.
2. **Read** (`TileSource.district`: `OsmImport.tile` and `add_land`) into a district, with a margin of its neighbours' streets,
   and its hills into a `Landform`.
3. **Laid out** (`TileLanding`). `SiteFinder.pick` finds the street for the atom: a quiet, straight, level stretch with room
   for its layout, as near the point chosen as can be (the same for the same point, so a save lays over a fresh build). Then
   `build`: the kerbs (`Landing.kerbs`), the street graph, walls and water, parks, farms and passersby of every tile; then each
   tile's seed, its atom and the bins littered over it; then the lines.
4. **Littered** (`MapLitter`): over the tile, the supply that further towns and upgrades grow into. In **every block** (80 m
   square) garbage, recycling and organics stand together, at a mapped bin where the block has one; every other mapped bin is
   one of its own, and fountains fill every 130 m square. They give lightly (`WasteBin.KINDS.share`): scrap and leftovers a
   tenth of a town's rate each (fountains a quarter), a tile's of a kind four towns' worth at most. Bottles are where new money
   comes from, so a tile's littered ones give half a head's worth between them for each resident, on top of the atom's whole
   one. Littered bins alone could not feed a town (94 collapses in 13 runs of 20 days).
5. **Drawn** (`TileBake`, `engine/view/world/`). Each tile is baked from its own map and hills alone and cut at its edges, so it
   looks the same alone or beside others:
   - a building or paved square belongs whole to the tile its middle is in (`OsmImport`);
   - streets, kerbs, water, farm rows and rails are cut at the line (`Drape.clip`, `Kerbs.of_tiles`), worked out with the margin
     each tile's map carries;
   - each tile lays its own ground, and the empty squares round the world get bare ground, each once (`TileBake.grounds`);
   - how high it is anywhere is the tile's landform that holds the place (`Landform.joined`), with one height origin.

   The kerbs drawn are the world's own: what a skateboard grinds (`World.kerbs`). The story's Frankfurt is built by its own
   landing (`Scenario`) and baked as one piece.
6. **Joined.** The tiles of one world share:
   - *streets*: map points shared across a line connect, and a tile's walkers know the walls within 60 m over its edge;
   - *how they run*: the hero's tile and the up to eight round it in full detail, the rest in summary (`Zones.focus`);
   - *runners*: littered bins on the next tile are a runner's too, as far as their rig reaches from home (cart 200 m, bike
     600 m); trade between tiles is `Borders`';
   - *transit* (`TileLines`): each tile keeps its part of the map's tram, train and bus routes (`OsmRoute.raw_in`); a world
     joins them (`OsmRoute.merged`) and runs four lines at most, trams first, a stretch broken where it jumps over 150 m (a tile
     not owned). Without routes: a train on the railway and a bus between the stops. A line's car keeps the stop it stood at as
     the line grows;
   - *the map screen*: the whole world (`Landing.map_district`).
7. **Added to.** Adding a tile to a saved world builds the old tiles, lays the save over them, then seeds the new one
   (`TileLanding.settle`): nothing there is touched.

Not yet: a world is held to one 25 km region, positions are not re-centred on the hero (tiles lie up to about 26 km from the
origin, further than Godot advises for first person), and every tile is loaded and drawn at once.

**8.3 How a town scales.** Nothing grows by itself; the pieces, in the order they bind:
- **People**, a tent at a time: the hero pays for the tent and chooses the trade (§3.5). Eight to a tent city, sixteen to a
  hostel.
- **Levels** (§2): each costs ten times the last, from the owner's savings, plus materials the runners must bring. A level is
  25% more production, a slot of shelf, and often a new product that asks for another trade's goods.
- **Money**: the hero's gifts and contracts go into an owner's wallet, towards that price. A contract buys up to just under half,
  and what a business is worth also rises tenfold a level, so a stake is bought back up at each (§5.4). The town's own money
  comes round by the bottle deposit, which keeps people fed but under the price of a level.
- **Supply** is the ceiling: a town lives on what its bins give. A second tent city beside the first brings no bins. More comes
  from a runner's better rig (further litter, and the rounds' bins), and later from supply chains (farms, more tiles).
- **Distance**: haulers work inside a zone, but for the carts over a border. A town far from the hero runs in summary (§6.2).

**8.4 Its balance** (`docs/balance.md`). With bottles at $1 and the recycling filling per resident, a funded atom runs 120 days
with no collapses and nothing levelled (`tools/epoch.gd`, the season test). Changing what is in it means measuring again.

**8.5 Where more towns stand** *(to come)*. On a map of anywhere, the engine could place towns on the map's own blocks (buildings
with touching walls), each laid out on a street site. A per-block spawner was built once and taken out (2026-11-18). A town
grows by its tents instead, and a tent put down in the street founds another (§3.5).
