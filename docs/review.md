# Code review (2026-11-30, after the clean-up)

About 44,000 lines: the four spaces 29,000 (engine 12,100, npc 2,900, user 10,400, story 3,600), tests 11,200, tools 3,900.
What holds up, how the code is split, what is still owed. How it got here is in the git history (the reviews of 11-18, 11-23
and 11-27, the refoundation of 11-25, and the clean-up of 11-30).

## The clean-up (2026-11-30)

Three read-only audits found the economy's core sound and a layer of leftovers round it. Done in five stages:
1. **Dead code and files** that nothing called, unread data and models, tracked screenshots, old tools.
2. **Parked systems, deleted** (in the git history if wanted back): the Red Cross van, the old `Cluster` town, merging saves,
   people crossing between tiles, ring portals, owners walking to restock. The atom is the one town.
3. **One home for each thing** in the sim and the map (`Geo`, `StreetFrame`, walls and parks, stalls, role looks, stake sums);
   the scenario split into ground, transit and town.
4. **The same for the hero's side and the story** (town goals, the UI kit, vehicle and shop views, the game controller split into
   rides, saves and story wiring), screenshot tools on one base, shared test helpers.
5. **Separation faults fixed:** kerbs belong to the model, the crash is a story model (`Crash`), coming round is the hero's, and
   story data moved up into `story/`; the architecture test tightened.

## What holds up

- **The model is headless and deterministic.** It never touches a node and rolls only the world's dice (`test_architecture`).
  Saves rest on it.
- **Money has one invariant** (`total_money == printed`), checked by nearly every test that moves money.
- **Each fact is defined once, as data:** items and businesses (Catalog), their levels (ladders), raw sources
  (`WasteBin.KINDS`), needs (`Drone.BARS`), workers and their order (`Workers.TABLE`), the atom's street layout (`Atom.LAYOUT`),
  quests (`QuestBook`), what is saved (`World.SAVED`). A new resource, recipe and business is rows only (`test_chains`).
- **One town, one transport.** Every town is an atom grown by its founders (a tile's, the story's four). Everything ridden is a
  `Vehicle` on a `Line` or sent, with one ride controller.
- **The engine runs on its own** (`World.new(false)`): benches, a map of anywhere, the epoch sim.
- **The benches** catch what unit tests cannot (the price ratchet, runners setting out on trips they could not last, a medic and
  an ambulance both taking the hero).

## The spaces and the concerns

| space | holds | may use |
|---|---|---|
| `engine/` | World, the Catalog and data types, assets, ledger, clock, zones, navigation, walking, summary, levels, the atom and lodging, transport, the snapshot, the map's model and the views of the city | nothing above it |
| `npc/` | what agents decide and do: needs, logistics, supply, queueing, hauling, collecting, fieldwork, borders, passersby, chatter, rescue; drone views | `engine/` |
| `user/` | the hero, gun, commerce, riding, skating, the hero's rides, inspector, landings, saves, HUD, screens, `GameController` | `engine/`, `npc/` |
| `story/` | the scenario, the crash, quests, tutorial, intro, dev stages, the sage, the bank, dialogue, the cast, the landmark styles | anything |

Two composition roots may name every space: `engine/world.gd` and `user/control/game_controller.gd`. `test_architecture`
checks:
- no script names a class from a later space, nor reads a later space's systems off the world (`world.hero`, `.quests`...);
- world building (the map's model, the city's views) and the economy name no part of each other;
- nothing below the story names its places (OSM ids, Frankfurt's streets);
- models stay headless. A file in `control/` or named `_controller` counts as presentation only if it is a node, or is one of
  the listed builders; only views and three listed controllers may roll their own dice.

What is still owed is listed in the test; a new debt fails it, and so does one paid off but left listed:
- `TileSummary` (engine) runs the people's errands, needs and rescue (npc): it belongs with them, or they must be handed to it;
- `HudPresenter` reads `world.quests.objective()` (an `Objectives` stack handed in instead).

## Open

1. **The hero's cold** (Cold) was tuned against fires every 60 m down Kaiserstraße, gone with the hand-made market: away from the
   market's one fire it is harsh. The scene suite hardens the hero. A decision for the story.
2. **A full town is flat**, not weakly growing: no business levels in a season without the hero. Wants a lever (docs/balance.md).
3. **Is a tent a sale?** The hero's $15 goes to the tent keeper and counts as their sale (stakes share it). Earlier notes had it
   sunk. The code is as it was; the docs describe the code.
4. **Two sets of rules for a town.** `TileSummary` repeats what the full tick does, in coarse steps; making them one would change
   outcomes.
5. **Two town builders and two city bakes.** `Scenario` and `TileLanding` share the pieces but each puts its world together, and
   the story's map is not baked through `TileBake` (a different extent and clipping).
6. **Two kinds of objective.** Quests are data (`QuestBook`); the goals (`TownGoals`) are closures.
7. **The story reads the economy's internals** (`Tutorial`, `Quests`: `Machine.working`, `Ledger`, `Residence`): a small
   read-only facade would let them change apart.
8. **`Snapshot.DERIVED` names fields as strings.** A leading underscore could mark them instead.
9. **Logistics at scale: the horizon.** Planet Crafter's autocrafter (every recipe automated, machines pull their inputs) meets
   Factorio's logistic network (requesters and providers with priorities, carriers dispatched to the best match). The first step
   is in: the freight board (`FreightBoard`, docs/ENGINE.md §4.4), matched greedily, one runner at a time, by hand-tuned value
   (`need × 10 − distance`, `MIN_LOAD`). Still to come if a zone must hold more than some 100 people: the idle planning less often
   than every tick, matching in batches, distances cached per source, urgency as data on the request.
10. **The city is one mesh a material**, kilometres wide, so nothing out of sight is culled: the story town draws 6.4 million
    triangles a frame, 15 fps on an integrated GPU (tiles: 50 to 65). Left until the procedural meshes are redone.
11. **Small ones:** the helicopter's wreck is only drawn by the intro, so a loaded game has bankers and no wreck;
    `capture_tiles` without `keys=` stops with a script error; building the story's world headless takes about 0.8 s longer
    since it makes the kerbs.

## Tests

`tools/test.sh` runs the sim, story, scene and intro suites at once in about 40 s; the sim runs in four shards. The slow tier
(`test_slow_*`, `tools/test.sh slow`) holds the long simulations. `tests/expected_checks.json` counts both.
