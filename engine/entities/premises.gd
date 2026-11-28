## Premises: where a business is, who runs it, and what it is. Every business in the game is one of these: a stand, the bottle
## depot, a shop. `kind` is the key of everything about it in the Catalog; `trade` the line of business it is in. A stand climbs
## levels (Machine.rank, Levels); its kind stays what it was.
##
## (A class that extends this has its own MERGE table.)
class_name Premises
extends RefCounted

var uid := ""          # see World.mint
var kind := ""         # what it is: a Catalog id ("first_aid", "bottle_depot")
var trade := ""        # the line of business ("drinks", "bread", "money"...)
var owner := ""        # the uid of whoever runs it (a vendor, the medic, the depot's attendant)
var zone := "district" # which patch of the map it stands in (its owner's zone)
var pos := Vector2.ZERO
var front := Vector2(0, 1):  # unit vector from it toward its customers (set by whoever places it)
	set(v):
		front = v
		_solid = null
var _solid: Footprint = null


## What it takes up on the ground, for keeping drones out of it (by its kind's footprint).
func solid() -> Footprint:
	if _solid == null:
		_solid = Footprint.of(kind, pos, front)
	return _solid


## Where whoever runs it stands: behind the counter.
func post() -> Vector2:
	return pos - front * 1.2


func display_name() -> String:
	return Catalog.name_of(kind)
