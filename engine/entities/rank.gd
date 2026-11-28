## How far up its Ladder one business is (a machine's `rank`, a hauler's): the level it has reached, the level it has paid for,
## and what it has paid. Paid ahead of reached, it has an order out: it is waiting for that level's materials (see Levels). Saved
## and merged with whoever holds it, by its own MERGE table.
class_name Rank
extends RefCounted

const MERGE := {"level": "max", "paid": "max", "spent": "sum"}

var level := 1
var paid := 1     # the highest level paid for
var spent := 0.0  # dollars paid into levels, all told (sunk, like a repair)


## Is the next level paid for and waiting on its materials?
func ordered() -> bool:
	return paid > level
