## How far up its Ladder one business is (a machine's `rank`, a hauler's): the level it has reached, the level it has paid for,
## and what it has paid. Paid ahead of reached, it has an order out: it is waiting for that level's materials (see Levels). Saved
## with whoever holds it.
class_name Rank
extends RefCounted

var level := 1
var paid := 1     # the highest level paid for
var spent := 0.0  # dollars paid into levels, all told (sunk, like a repair)
## What the player took at each level that offered a choice (Levels.choose): [level, kind, product].
var picks: Array = []


## Has the choice at `at` been made?
func picked(at: int) -> bool:
	return picks.any(func(p): return int(p[0]) == at)


## Was `kind` of `product` taken, at any level?
func took(kind: String, product: String) -> bool:
	return picks.any(func(p): return p[1] == kind and p[2] == product)


## Is the next level paid for and waiting on its materials?
func ordered() -> bool:
	return paid > level
