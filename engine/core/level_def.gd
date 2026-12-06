## One level of a business, as data: a row of its Ladder. What it costs is not here but in the one price curve (Ladder.price);
## what a row says is what that level asks for and what it gives.
class_name LevelDef
extends RefCounted

var name := ""        # what the business is called from this level ("" keeps the name below)
var materials := {}   # what is brought to it and used up in reaching it: item -> units (a hauler brings a shop's; a hauler fetches its own)
var education := 0    # the level of education whoever runs it must have before it is started on (Shelf.level: 1 is elementary); no level asks for any yet
var opens: Array = [] # the products it opens (MachineDef.products): the player picks which one the shop makes
var keeper := ""      # what whoever runs it is called from here ("" keeps it)
var bio := ""         # their line on an ID card ("" keeps it)
var look := ""        # which model it wears (machine and cart views; "" keeps it)
## Numbers that change with the level, by name: a tent city's room ("cap") and warmth ("warm"); a hauler's "speed", "load",
## "shelf" and "litter" (see Runner). A level that does not name one keeps the one below.
var stats := {}


## `fields`: any of the above, by name.
func _init(fields := {}) -> void:
	for f in fields:
		assert(f in self, "a level has no '%s'" % f)
		set(f, fields[f])
