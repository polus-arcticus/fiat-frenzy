# Upgrade trees

Every business is a **trade** climbing **levels**, each a row in its ladder (`MachineDef.ladder` in `engine/core/catalog.gd`;
the hauler's is `Runner.LADDER`). A level asks a price and materials, and opens something new. The rule is `docs/ENGINE.md` §2:
the owner pays the price out of savings, the materials are brought, and the business levels up. There is no rent, no tax and no
loan, and nothing comes back down.

## The price

One curve for every trade (`Ladder.price`): **level 2 $50, level 3 $500, level 4 $5,000**, ten times each.

## The table (built: levels 1 and 2)

| trade | level 1 makes | level 2 | asks (with $50) | opens | made of | needs near |
|---|---|---|---|---|---|---|
| Bread | Bakery: bread (leftovers) | Bake shop | 40 scrap | grain loaf ($2.50 to start, fills more) | grain | 3 plots of grain |
| Drinks | Lemonade stand: lemonade (water, leftovers) | Coffee stop | 30 scrap | coffee (fills more) | water, leftovers, grain | 2 plots of grain |
| Clothing | Thrift stall: old coats (scrap) | Clothing shop | 20 scrap, 4 cotton | coat (insulation 0.6) | scrap, cotton | cotton to be level 2; 1 plot to make coats |
| Salvage | Homeless camp: old skateboards (scrap) | Bike camp | 20 scrap | old bike ($60) | scrap | |
| Lodging | Tent city: tents, barrel fires, camp kits | Hostel | 320 scrap | twice the tents, warmer | | |
| Haulage | Cart runner: 1.9 m/s, holds 16 | Bike courier | 1 old bike (bought, $60) | 4.5 m/s, holds 40, bins to 350 m | | a camp that can make bikes |
| Farming | Farm: wheat or cotton, worked by hand | Mechanised farm | 60 scrap | a tractor: field work 4 times as fast | | |

The farm's level 2 opens **no new product**, only speed: the one level that adds no choice yet.

Every level also makes 25% more and adds a slot of shelf. A product opened by a level has a shelf of its own (two bikes, four
coats).

**Adding a level** is a row (name, materials, opens, and any of keeper, bio, look, stats) and, for a new product, its recipe in
`MachineDef.products` and its item. It also wants a look in `MachineView` and an icon in `ItemIcon`.

## What the sims say

`tools/epoch.gd` runs a grown atom for a long time (`docs/balance.md` has the numbers):
- **Nobody levels on takings.** With the bottle depot, everyone is kept at about the line where they stop collecting ($25),
  under the $60 a level 2 takes to start. Levels are the hero's money.
- **The bins are everyone's ceiling.** Level 1 is made of what the bins give; levels above make more and need more coming in:
  the waste trade has to grow with the others, or they starve it.
- **Lodging earns nothing while the barrel fire is free.** It needs something only a roof gives: a cold that a fire can't answer,
  storage, an address.

## Levels to come

Each should add a choice, ask for more kinds of material than the last, and perhaps an item another trade makes.

- **Drinks:** café (3: seats; customers stay, warm, and talk: where rumours and quests spread) → bar (4: the night trade).
- **Bread:** bakery proper (3: an oven in the block; wholesale to cafés) → bread factory (4: employs; flour by the truckload).
- **Lodging:** hotel (3: rooms in the block's building, so newcomers have an address) → real estate (4: sells floors to the other
  trades' shopfronts; a floor is bought once, no rent).
- **Salvage:** scrap yard (3: sells parts to the bike and skate shops).
- **Clothing:** tailor (3: cloth from a textile trade; hats, gloves, boots).
- **Haulage:** moped, tuk tuk, delivery vehicle.
- **Bikes and skates** (the story's shops, no levels yet): cycle workshop → e-bike factory; skate park → board works.

## Not businesses with levels yet

- **Money:** the bottle depot pays the deposit (`Deposit`). Maybe later: a pawn shop, a credit union (needs credit, held back),
  a bank branch (the story's ending in sight).
- **Waste:** the bins (`WasteBin`). A sorting yard would be the business the others most need: more leftovers and scrap out of the
  same waste. Then a recycling plant, and waste-to-energy (warmth a fire can't give).
- **Medical:** first aid post → medical tent → clinic → hospital.

## Trades to come

- **Builders.** A level's price is sunk, paid to the world outside. A builders' trade would be paid instead (handyman → builder →
  construction firm → developer), so levelling keeps money in the town. Storefronts in the buildings come with it.
- **Groceries.** A corner shop → supermarket → **mall complex**.
- **A block level.** Once every trade in a block is high enough the block itself could step up: street market → shopping arcade →
  mall, and neighbouring blocks join into a district.
