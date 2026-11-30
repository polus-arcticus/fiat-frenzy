# Balance: what was measured

Every number here comes from a bench in `tools/`, run headless. The rules are in `docs/ENGINE.md`. When a rule or the atom
changes, run the bench again and update the table.

**The target (the user's, for every atom left alone after one funding):** an expected value of zero collapses, and no real
capital formed for at least a month.

## The benches

| tool | what it runs | how long |
|---|---|---|
| `tools/probe_camp.gd -- [atoms=8] [days=60] [camp=0\|1] [founders=N] [full]` | atoms grown through their founders and funded once, with or without a park camp, over many dice; collapses, sales, everyone's money | seconds to minutes |
| `tools/epoch.gd -- [days=365] [every=10] [dt=1] [full] [csv=<path>] [noup] [nofund] [tents=N]` | one grown atom for a long time: levels, owners' money, the books | a year in about 12 s (summary) |
| `tools/bench_zones.gd` | many towns, as one zone or a zone each, for the cost of a tick | seconds |
| `tools/bench_hills.gd -- [key=…] [crowd=200] [minutes=60]` | what hills cost a tick | a minute |
| `tools/make_tile.gd -- lat=… lon=… [days=N]` | a tile from anywhere, its atom put down and run | a minute |

**Older entries below** speak of the *standard cluster* (an atom with a second runner, more organics and the Red Cross van's
stop) and of `bench_economy` and `probe_atomic`. All were taken out on 2026-11-30: the atom is the one town measured now, with
`probe_camp` and `epoch`. Their numbers stay as history.

## 2026-11-30: after the clean-up

The funded atom: **0 collapses** in 120 days (`epoch`), $292 printed ($200 from the hero, $92 of bottle deposits), nothing
levelled. On each of 11 cached tiles, funded once and run 10 days in full detail at 0.1 s: **0 collapses** on every one.

## 2026-11-28: levels bought with money and materials

Measured again after levels replaced the dawn build-ups (`docs/ENGINE.md` §2): the funded atom had 0 collapses in 60 days (full
detail and summary) and 28–30 sales a day; the standard cluster 0 collapses in 120 days, 33–35 sales a day, $106 of new money.
**Nothing levels left alone** (the tent city no longer becomes a hostel by itself): owners end with $13–26, and a level 2 takes
$60 to start. The "built" rows below are history.

## 2026-11-28: workers chosen, farmers as townspeople

The default town is unchanged (0 collapses in 60 days; the cluster 0 in 120). Towns with a farmer, funded once, 60 days in
summary: with a depot, runner, lemonade stand and bakery, **0 collapses**, the farmer ending with $18–24 and selling nothing
(nobody there takes grain yet: they live on bottles). Without a depot, 5 collapses; a farmer alone, 2.

## 2026-11-28: crops in harvests

The farm town with a 4-plot wheat farmer, funded once, 60 days in summary. With a depot, medic, runner, lemonade stand and
bakery (with or without the thrift stall): **0 collapses**, **18 harvests of the 20** the calendar allows (sowing and harvest
by hand take longer than their stages), the farmer ending with $19–22, selling nothing, and the shelf full (120) after two
harvests, so the later ones are lost. Without a depot: 5 collapses, 2 harvests. A farmer alone: 2 collapses, none.
(Since then a full shelf holds the rest of the crop in the field: nothing is lost, and the farm stops until it sells.)

## Earlier (2026-11-27, the meat trade removed)

An atom grown through its founders (eight people: the keeper, the depot's attendant, a medic, a runner, and the keepers of the
lemonade stand, bakery, thrift stall and camp), funded once:

| | atom, 60 days, full detail | atom, 90 days, summary | standard cluster, 120 days, summary |
|---|---|---|---|
| collapses | **0** | **0** (2 with the hot dog stand) | **0** |
| sales a day | 26–29 | 28–30 (45–47 before) | 33 at day 120 (52 before) |
| residents' money | each about $15–30, flat | the same | flat |
| new money | | | $98 |
| first build-ups (of scrap) | bike camp day 43, hostel day 51 | bike camp day 42, hostel day 51 | the same |
| built with money | nothing | nothing | nothing in 120 days |

The camp no longer builds up by itself (since 2026-11-27, and 11-28 bikes are a level the hero buys): a 90-day atom in summary
had 0 collapses, 28–30 sales a day, and its hostel on day 42, the scrap the camp used to pool going to the tent city. The other
columns have not been measured again.

Sales fell more than the one mouth explains because the loaves the hot dog stand bought off the bakery counted as sales too.

## The levers, and what went wrong without each

The money:
- **The deposit carries the town's money round.** What people spend at the stalls goes into the bottle depot's fund as the goods'
  worth (leftovers $0.75, water $0.50) and comes back out only as deposits, about $7 a resident a day. So the recycling fills
  per resident (`WasteBin.KINDS.recycling.per_head`: 0.83 bottles a minute a head, at $1 each). A fixed trickle left an atom's
  fund full and its people collapsing; fewer bottles starved it (at a quarter of today's rate in dollars, 148 to 465 collapses in
  60 days). $1 a bottle, a quarter as many as at $0.25, is the same money for a quarter of the trips.
- **The deposit is a net, not savings** (`Collecting.ENOUGH`, $25): nobody collects with a few days' food money in hand, nor more
  than brings them back up to it. A bin with fewer than `MIN_PICK` (2) isn't worth the walk.
- **A vendor collects only while the working stand needs it** (empty, or unable to pay for a load); one whose stand is wrecked
  waits for the hero. But **the keeper of a stand nobody in town buys from** (the thrift stall, the camp: the hero is their only
  customer) collects whenever short of food money (`Collecting._sells_to_the_town`), and only then (below `Drone.RESERVE`): left
  out, they starved with full shelves; up to $25, they drained the recycling and the only drink's seller went short.
- **A delivery keeps the shop owner's reserve** (`Hauling.spendable`): cash on delivery once took the baker's last dollar.
- **The delivery fee is $0.40 a trip**: at $1 the runner hoarded it and new money had to be printed. A trip waits for `MIN_LOAD`
  (6): topping stalls up a unit at a time, runners made three times the trips.
- **The price ratchet** (`Pricing.BUFFER`): a price once came down only when the shelf was full, and over a season bread went from
  $2.60 to $20. Now a tenth of the shelf left over brings it down.

The people:
- **The town is its founders.** Residents with no trade outgrow the producers: six of them beside the founders were 100+
  collapses a season. Growth must bring producers (every worker a tent brings has a trade).
- **Owners eat from their own shelf** (`Needs._own_shelf`): the lemonade seller collapsed of thirst with money in hand.
- **Nobody sets off on a trip they won't last** (`Needs.would_last`): runners went down on the way back from far bins.
- **The recycling is near:** it stands in the atom's own station, since people walk there for their next meal; the runners,
  who wheel their loads, are the ones who go further (litter and rounds).
- **Beds and posts keep clear of walls, and a tent is left by its door** (`Residence.bed_pos`, `Footprint.door`): whoever woke in a
  wall's margin couldn't plan a way out and starved in place.

The goods:
- **A town's own garbage bins share one bin's rate** (`Lodging._share`): the thrift stall's and the camp's piles at a full rate
  each had the hostel built of scrap by day 14. A park camp has no pile of its own for the same reason.
- **The hostel takes 320 scrap** (about 35 days of a garbage bin, with the tent keeper's wares taking some), after its $50.
- **The organics set the food supply** (the old cluster's two bins shared 1.2 bins' worth): one bin starved a block, 1.5
  left every stall at its floor.

## Cost of a tick (`tools/bench_zones.gd`, 2026-11-27)

Cost per 0.1 s tick, for markets of 8 people and 5 businesses:

| markets (people) | one big zone | a zone each, all running | a zone each, only the first running |
|---|---|---|---|
| 1 (8) | 0.24 ms | 0.23 ms | 0.23 ms |
| 4 (32) | 1.1 ms | 0.9 ms | 0.26 ms |
| 8 (64) | 3.1 ms | 1.9 ms | 0.27 ms |
| 16 (128) | 13 ms (59 before) | 4.0 ms | 0.33 ms |

The freight board (a runner weighs offers against the requests for that good only), counting claimed bottles once a search,
and testing a walker only against the solids within their step took one zone of 128 from 59 to 13 ms, with every outcome of
seeded runs unchanged. It still climbs faster than the population: the next lever is how often the idle plan again (every
tick, ten times a second), which would change outcomes. An hour in summary sells within about 20% of the same hour in full
detail.

## Crowding one place (2026-11-28, 8 days, seeded)

A place throws away what it throws away: a second tent city founded beside the first brings no bins (`test_founders`), so more
tent cities share the same food and water. Intended: more of it is to be had by upgrading the runners (further bins), and later
by supply chains.

| tent cities sharing one station of bins | collapses | sales a day |
|---|---|---|
| 1 (8 people) | 0 | 27 |
| 2, carts | 6 | 53 |
| 4, carts | 202 | 55 |
| 2, bikes (9 further bins) | 0 | 54 |
| 4, bikes (9 further bins) | 15 | 106 |

At the game's step (0.1 s). Carts at 4 are plain shortage: mostly vendors and medics out of thirst with money in hand.

- **Fixed 11-28:** a runner delivering to a tent city was sent to a bed in it and could stick against its wall until they
  collapsed (8 runner collapses with 2 on bikes, 13 with 4). Only a sleeper going to their own bed goes inside now.
- **Measure walking at 0.1 s:** a coarser step moves a bike several metres at once (`tools` probes often use 1 s).
- **Unexplained:** markets 120 m apart in one zone, each with **its own** bins (the benchmark's layout, which play doesn't make),
  collapse too: 11 in 4 markets, 85 in 8, mostly broke and 300 to 500 m from home. Sending bottles to the nearest depot rather
  than the zone's first did not help (tried at a 1 s step).

## Still open

- **A full town is flat**: no business levels in a season; growth is the hero's money. Wanted: a weak,
  steady growth (one lever: a small share of every deposit printed new).
- No downgrades, credit, repossession or foreclosure (undecided).
- A stand that runs out of inputs doesn't change its price (prices only move when something is made).
