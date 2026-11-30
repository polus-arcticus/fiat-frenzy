# Tiles, saves and co-op

The plan is a Planet Crafter-style game where players bring their own part of the world and combine saves. The rules it rests on
are in `docs/ENGINE.md` §6–8.

## Why not a CRDT
Planet Crafter's host owns the world; friends send inputs and get state back. A generic CRDT over the sim's state would break the
invariant that money is only printed (merging two wallets that way makes money). Whatever combines two saves has to do it **three
ways, against their common ancestor**: the tile as its map seeds it. What the sim already keeps for that: every thing has a uid
that two saves can't hand out twice (`World.mint`), and a tile seeds the same way whatever was built before it
(`World.random`).

## Tiles and regions (`engine/core/tile_key.gd`)
- A tile is a web-map tile at zoom 16, about 390 m across at Frankfurt, named `"16/x/y"`. Each tile is a zone.
- Tiles are grouped in zoom-10 regions (64 × 64 tiles, about 25 km). Positions are metres from the region's north-west corner,
  so a `Vector2` stays precise to millimetres.
- Regions will meet through gates (bus, train), not borders.
- Frankfurt's district does not use tiles: it keeps its pinned origin and its own zones (its land is brought into
  those metres by `MapFrame`, as a tile's is into a region's).

## Heroes
A world can hold several heroes (`World.heroes`). Only the local one is present; the others' pockets (`Ledger.pockets`) and
stakes go on earning.

## Borders (`npc/agents/borders.gd`)
Where two loaded tiles touch, goods cross: a cart runner hauls a load from one tile's supplies to the other's short shops, at
most one cart each way every two minutes. People stay in their own town.

## Merging saves (not built)
A first version merged two saves field by field against their seed; it was parked, then taken out on 2026-11-30 (in the git
history: `engine/core/merge.gd`). What it settled, for the next one: shared things add up what each save added to the seed,
levels take the higher, and afterwards stakes are cut to the most that can be owned, stock to shelf room and half-done errands
dropped, so the money is exactly host + guest − seed.

## Co-op, later (not built)
- **Live.** The host runs the sim. Clients send commands (`{hero_uid, verb, args}`) and get their tile's changes back, over
  Godot's `MultiplayerPeer`. This needs the hero-facing systems to take a hero instead of reading `world.player`.
- **Cloud.** Versioned saves, merged headless on push.
- **Your own streets** are in: any tile on Earth, imported from OpenStreetMap (docs/ENGINE.md §8.2).
