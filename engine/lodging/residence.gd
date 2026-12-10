## A tent city's homes (`Machine.residence`, null on any other machine): a row of tents side by side, one person to each, kept
## warm by their barrels (its Shelter), how many tents there are (so how many people the town holds: see Lodging), and the
## side the row grows on. The machine it belongs to still crafts and sells (the keeper's tents and barrel fires); this is what
## makes it a home. Saved with its machine.
class_name Residence
extends RefCounted

const TENT_WIDTH := 2.0  # the tents stand side by side, each this wide

var shelter: Shelter
var tents := 0       # one person to each (at most Machine.tent_room, or `tents_cap`)
var tents_cap := 0   # more room than its level gives, if a scenario laid it out bigger (0: just the level's)
var queue: Array[String] = []  # who has been chosen for a tent and not come yet, first come first (Workers roles)
## Where each worker sets up, by role: {role: {at, front}} (an atom lays them out on its street: Atom.seed). A role with no place
## here, or a second of one, goes wherever there is clear ground along the city's street, a step further out at a time (STEP).
var slots := {}
## Spots the hero picked by hand for workers still on the way, first come first: {role: [{at, front, tent?, pile?}]}
## (Lodging.claim). Nothing else is built on them; whoever comes takes theirs.
var chosen := {}
const STEP := 4.0
var wing := 1.0      # the side the row goes on, along its machine's own x (+1 or -1: down the street, away from the market)
## In a ring (Atom.ring_site) there is no row: the machine's own tent is its keeper's, and everyone else pitches their own
## beside their stall as they come: {drone uid: {at, front}}.
var pitches := {}


## Is this town a ring? Read off the places it keeps (a ring's say where the tent by each goes), so an old save's row
## stays a row.
func ringed() -> bool:
	return slots.values().any(func(s): return s.has("tent"))


## How far the row of tents runs from its machine (a ring has none).
func row_length() -> float:
	return 0.0 if ringed() else tents * TENT_WIDTH


## The tents pitched round a ring, as solid things (none for a row).
func pitched() -> Array[Footprint]:
	var out: Array[Footprint] = []
	if ringed():
		var shape: Array = Catalog.footprint_of("tent").tent
		for p in pitches.values():
			var f := Footprint.new(p.at, p.front)
			f.tent(shape[0], shape[1], shape[2])
			out.append(f)
	return out


## Where someone sleeps in the tent pitched at `pitch`.
static func bed_in(pitch: Dictionary) -> Vector2:
	return (pitch.at as Vector2) - (pitch.front as Vector2) * 0.3


func _init(cap := 1, warm := 0.0, at := Vector2.ZERO) -> void:
	shelter = Shelter.new(cap, warm, at)
	shelter.berth_radius = 0.45  # a tent holds its sleepers inside its walls


## The middle of the `index`th tent in the row of `home` (its machine), where its person sleeps: the tents side by side down
## `wing`. (Well clear of the walls: Navigation holds a margin round every wall, and someone who woke in it couldn't get out.)
func bed_pos(home: Premises, index: int) -> Vector2:
	var along := 0 if ringed() else index  # (a ring's row is the keeper's tent alone: the rest are `pitches`)
	return home.pos + Vector2(-home.front.y, home.front.x) * along * TENT_WIDTH * wing - home.front * 0.3


## The ground the whole row takes up: one long tent, open along the front (its kind's tent shape, stretched).
func footprint(home: Premises) -> Footprint:
	var shape: Array = Catalog.footprint_of(home.kind).tent
	var k := 1 if ringed() else maxi(1, tents)
	var centre := home.pos + Vector2(-home.front.y, home.front.x) * wing * (k - 1) * TENT_WIDTH * 0.5
	var f := Footprint.new(centre, home.front)
	f.tent(float(shape[0]) + (k - 1) * TENT_WIDTH * 0.5, shape[1], shape[2])
	return f
