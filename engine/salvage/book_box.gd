## "Take a book, leave a book": a box in the street with a few books in it. Whoever has finished theirs swaps it here for one
## they haven't read, or leaves it for others (SwapErrand); the hero can take one out or leave one (Books). The boxes of a
## tile are laid out along its streets when it is seeded.
class_name BookBox
extends RefCounted

const CAP := 6         # the books it holds
const START := Vector2i(1, 3)  # what one opens with, at least and at most
const EVERY := 150.0   # metres a side of the squares of a tile each of which has one

var uid := ""  # see World.mint
var zone := "district"
var pos := Vector2.ZERO
var front := Vector2(0, 1)  # (where a reader stands)
var held: Array = []        # the books in it (items: Shelf)


func _init(at := Vector2.ZERO, holding: Array = [], toward := Vector2(0, 1)) -> void:
	pos = at
	held = holding.duplicate()
	front = toward


func room() -> int:
	return CAP - held.size()
