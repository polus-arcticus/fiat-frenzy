# Plan: an industry is one row (the Planet Crafter shape)

Goal (the user, 2026-12-06): the architecture should take the upgrading of industries naturally, like Planet Crafter's
autocrafter recipes, drones and lockbox gates. Adding or upgrading a trade should be data, not a hunt through files.

## What is already the right shape (do not rebuild)
| Planet Crafter | Here | Where |
|---|---|---|
| autocrafter recipe | a machine's `inputs` -> item at a `rate`; `products` per level | `MachineDef`, `Catalog` |
| drones fetching | runners and the freight board matching requests to offers | `FreightBoard`, `Hauling` |
| lockbox / unlock | a level's row: price ($50 x10), `materials` hauled in, `opens` a product | `Ladder`, `LevelDef`, `Levels` |
| price | one controller, one markup | `Pricing` |

So the simulation side of an industry is already one table row. The strain is on the other side of it.

## What is scattered
A trade's other facts sit in eight tables across three spaces: `Workers.TABLE` (title, group, brings, covers), `Names`
(surnames), `Biography` (a line), `Outfits` + `RoleLooks` (clothes, badge), `Atom` (where it stands in a ring or street, its
growth order), `MachineView` (its stand), `Stalls` / `Trucks` (its tiers 4-9, each with its own colours and sign). `bakery`
is named in 16 files, `scrap_camp` in 11. A tier's look is not yet reachable from a ladder row.

Also found (2026-12-06): every stall or truck is 40 to 100 separate `MeshInstance3D`s (`Look.box` makes one node a box),
while the city and street furniture are merged (`CityBuilder.Buf`, `MultiMesh`). Eighteen stalls in a market is about a
thousand draws. (Of the "duplicated builder helpers": only `_b` and `_words` in `Stalls` and `Trucks` are true copies; the
`_box`/`_prism`s elsewhere differ in frame and purpose.)

## Status
- Step 1 (Kit) built 2026-12-06: `engine/view/props/kit.gd`; `Stalls`, `Trucks`, `TierLooks` draw through it, one mesh per
  model (a tier-9 bakery 101 nodes -> 1; only the scrap camp's old bikes stay nodes). Lineup screenshots match the old ones
  (vertex colours are linear, so Kit converts from sRGB). `MachineView`'s own stands still use `Look.box`: their loaves,
  heaps and signs move or change with stock, so they move over later, part by part.
- Step 2 (trade table), first slice built 2026-12-06: `engine/core/trades.gd` (`Trades.ROWS`, one row per trade with sections
  `work`, `names`, `here`, `look`). `Workers.TABLE`, `Names.TRADES`, `Biography`'s lines and `RoleLooks` now read it, with
  the same answers (all tests unchanged). Still to come in: `Outfits.TABLE` (what each outfit wears: npc-only detail, keyed by
  the row's `look.outfit`, stays there), `Atom`'s ring/street slots and growth order (`place` section), `Stalls`/`Trucks`
  palettes and sign words (`stand` section, with the tier models), `MachineView`'s stand. Steps 3-5 not started.

- Stands (tier 0 to 3), 2026-12-06: `engine/view/props/stands.gd` (`Stands`): water, bakery, thrift, scrap and electronics each
  have their own silhouette, palette and sign board, one mesh each (`tools/capture_stands.gd`). Book stall (blanket), toilet
  (outhouse) and the farm stands were already their own; the kiosks (level 2 shops) are still one shape, so are next.

## Steps (each leaves the tests green and the lineup unchanged)
1. **Kit.** One builder (`Kit`) that writes boxes, cylinders, words and wheels into a `Buf` and bakes one mesh per model
   (vertex colours, `Watercolor.surface()`), colliders kept separate. `Stalls`, `Trucks` and `MachineView`'s stands move to
   it. Checks: the lineup captures match before and after; a model is a few nodes (a test caps it); `Look.box` stays for
   what really is one node (rigs, outfits).
2. **Trade table.** One neutral data row per trade (`Trades`, in `engine/core` beside `Names` and `Workers`, plain data, no
   scene types): identity (title, group, brings, covers, surnames, bio), look (outfit key, badge colour and item, palette, sign
   word, tier models), placement (ring/street slot, growth order). Each space reads only its own section. The old tables become
   accessors on it, one at a time, with their tests as the lock.
3. **Tier to level.** A level's look comes from the trade's tier models: the highest model at or below the level (stand
   below 4, stall 4-6, truck 7-9, storefront 10+), so a new level row needs no `look` by hand. Needs the user's say on which
   level wears which tier, and on the price curve past level 5 ($50 x10 each).
4. **Render space.** Presentation is half of `engine` (`engine/view` 4.7k + `engine/map` 3.4k of 14.8k lines). Promote it to its
   own space reading the model only (order: engine, npc, view, user, story), `test_architecture` updated. Mechanical.
5. **Set pieces.** One object per story set piece (footprint carve-out, warm rooms, view, placement) instead of the station's
   four wiring points in `Scenario`, `StoryViews` and the world.

Not on the list, deliberately: random inputs, outputs or prices (Markov or otherwise). The economy's determinism is what
makes "a lone atom has zero collapses" testable. A chain belongs on the demand side, when tiered consumers and guests arrive.
