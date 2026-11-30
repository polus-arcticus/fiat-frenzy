# Code review (2026-11-25, brought up to date 11-27)

About 41,100 lines: the four spaces 26,400 (engine 11,400, npc 2,600, user 9,100, story 3,200), tests 10,000, tools 4,700. What holds
up, how the code is split, what is still owed. How it got here is in the git history (the reviews of 11-18 and 11-23, and the
refoundation of 11-25: tests, the economy as data, the atom's founders, the transport, the story on the atom).

## Slice assessment (2026-11-30, before the clean-up)

Three read-only audits of the working tree, after the changes to levels, investing, the atom, tiles and transport. About 47,000
lines: the four spaces 30,000, tests 11,500, tools 5,300. Where this section and the older ones below disagree, this one is
right.

| concern | state |
|---|---|
| Space order engine < npc < user < story | Holds by class name. The guard test is blind to duck typing, to `world.hero`, `.gun` and `.player`, and to `_controller` and `_model` files |
| Map rendering and the sim | Mostly clean. Grinding reads kerbs that only the view's bake sets; `SiteFinder` uses `Cluster` and `Atom`; the story and the tiles bake their cities by two paths |
| The sim and the hero | Leaky: coming round after a collapse is in `npc/medical/rescue.gd`; transit, chatter, passersby, zones and levels check for the hero |
| The sim and the story | Leaky: the bankers are spawned by the intro cutscene's controller; chapter slots, voices, the sage's view and a lamp rule are below `story/` |
| The sim and the UI | Panels and goals work out economy rules again (whether a repair is affordable, the restock threshold, a tent's price) |
| The drone and autocrafter economy | The core is sound (a data catalog, ladders, runners, the money invariant). Left over: the Red Cross van, the old Cluster town, owners walking to restock, drifters crossing tiles |
| Duplication | Building a town (`Scenario` and `TileLanding`), setting up a stall, facts about a role, quest goals, business and stake sums, geometry helpers, the UI's paper and ink, vehicle and shop views |
| Dead and stale | About 550 lines no one calls, at least 8 broken or misleading tools (`probe_camp` runs an atom it never grows), 104 MB of tracked screenshots, doc drift. Tests, fixtures and `.uid` files are consistent |

**Baseline before any change:** `tools/test.sh` passes (460 sim tests with 1,910 checks, 292 scene checks, 20 intro) in 52 s;
the slow tier passes (10 tests). The atom grown on each of 11 cached tiles, funded once, run 10 days in full detail at 0.1 s:
0 collapses on every one.

## What holds up

- **The model is headless and deterministic.** It never touches a node and rolls only the world's dice (`test_architecture`).
  Saves and merges rest on it.
- **Money has one invariant** (`total_money == printed`), checked by nearly every test that moves money.
- **Each fact is defined once, as data:** items and businesses (Catalog), raw sources (`WasteBin.KINDS`), needs (`Drone.BARS`),
  the atom's founders and their order (`Lodging.FOUNDERS`), the atom's street layout (`Atom.LAYOUT`), how saves combine (per-class
  `MERGE`), what is saved (`World.SAVED`). A new resource, recipe and business is rows only (`test_chains`).
- **One town layout, one transport.** Every town is an atom grown by its founders (a tile's, the story's, the bank's market, the
  bench cluster). Everything ridden is a `Vehicle` on a `Line` or sent, with one ride controller.
- **The engine runs on its own** (`World.new(false)`): benches, a map of anywhere, the epoch sim.
- **The benches** catch what unit tests cannot (the price ratchet, runners setting out on trips they could not last, a medic and
  an ambulance both taking the hero).

## The spaces and the concerns

| space | holds | may use |
|---|---|---|
| `engine/` | World, the Catalog and data types, assets, ledger, clock, zones, navigation, walking, summary, the economy, the atom and the cluster, transport, snapshot and merge, map geometry, the views of assets and the city | nothing above it |
| `npc/` | what agents decide and do: needs, logistics, supply, queueing, hauling, collecting, borders, chatter, rescue; drone views | `engine/` |
| `user/` | the hero, gun, commerce, riding, skating, the hero's rides, portals, inspector, landings, saves, HUD, screens, `GameController` | `engine/`, `npc/` |
| `story/` | the scenario, quests, tutorial, intro, dev stages, the sage, the bank, dialogue, the cast, the landmark styles | anything |

Two composition roots may name every space: `engine/world.gd` and `user/control/game_controller.gd`. Across the spaces,
`test_architecture` keeps three concerns apart: world building (the map's model, the city's views) and the economy name no part of
each other, and nothing below the story reads its state (`.quests`, `.sage`, `.cast`, `.attention`) or names its places (OSM ids,
Frankfurt's streets). What is still owed is listed in the test; a new debt fails it, and so does one paid off but left listed:
- `SiteFinder` lays its street site out by the atom's `LAYOUT` (the atom should be handed the site);
- `HudPresenter` reads `world.quests.objective()` (an `Objectives` stack handed in instead).

## Open

1. **The hero's cold** (Cold) was tuned against fires every 60 m down Kaiserstraße, gone with the hand-made market: away from the
   market's one fire it is harsh. The scene suite hardens the hero. A decision for the story.
2. **A full town is flat**, not weakly growing: no business levels in a season without the hero. Wants a lever (docs/balance.md).
3. **The story reads the economy's internals** (`Tutorial`, `Quests`: `Machine.working`, `Ledger`, `Residence`): a small read-only
   facade would let them change apart.
4. **`GameController` wires the story by hand** (`scenario != null` branches): a story bootstrap could take them.
5. **`Snapshot.DERIVED` names fields as strings.** A leading underscore could mark them instead.
6. **`tools/` is one drawer** of about 75 scripts; captures move onto `CaptureTool` as they are touched (most already take the
   story's town grown: `--grown`). All of them compile; not all have been run lately.
7. Parked, kept with their tests in the slow tier: merging saves (co-op), dormant zones, crossing between tiles. The Red Cross
   van is reached only through `Cluster.build` (benches and tests).
8. **Logistics at scale: the horizon.** Planet Crafter's autocrafter (every recipe automated, machines pull their inputs) meets
   Factorio's logistic network (requesters and providers with priorities, carriers dispatched to the best match). The first step
   is in: the freight board (`FreightBoard`, docs/ENGINE.md §4.4), matched greedily, one runner at a time, by hand-tuned value
   (`need × 10 − distance`, `MIN_LOAD`). Still to come if a zone must hold more than some 100 people: the idle planning less often
   than every tick, matching in batches, distances cached per source, urgency as data on the request.
9. **Two town builders.** `TileLanding` and `Scenario` each build their world; the shared builder planned for the refoundation
   was not made.
10. **Two kinds of objective.** Quests are data (`QuestBook`); the tutorial's goals are closures of their own.
11. **The city is one mesh a material**, kilometres wide, so nothing out of sight is culled: the story town draws 6.4 million
    triangles a frame, 15 fps on an integrated GPU (tiles: 50 to 65). Left until the procedural meshes are redone.

## Tests

`tools/test.sh` runs the sim, story, scene and intro suites at once in about 43 s; the scene suite sets the pace. The slow tier
(`test_slow_*`, `tools/test.sh slow`) holds the long simulations and the parked machinery. `tests/expected_checks.json` counts
both.
