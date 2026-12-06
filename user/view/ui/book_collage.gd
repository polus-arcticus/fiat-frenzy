## VIEW. The collage: every title of the shelf (Shelf) in its place, the covers of those held filled in. One person's is the
## books they have read; a bookstall's is its town's library, all that is in circulation there.
class_name BookCollage
extends Control

const ACROSS := 25
const TILE := Vector2(14, 19)
const GAP := 2.0

var _held := {}  # item -> true


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(ACROSS * (TILE.x + GAP), ceili(float(Shelf.size()) / ACROSS) * (TILE.y + GAP))


func show_books(items: Array) -> void:
	var held := {}
	for item in items:
		held[item] = true
	if held.hash() != _held.hash():
		_held = held
		queue_redraw()


func _draw() -> void:
	for n in Shelf.size():
		var at := Vector2(n % ACROSS, n / ACROSS) * (TILE + Vector2(GAP, GAP))
		BookCover.paint(self, Rect2(at, TILE), n, _held.has(Shelf.id(n)))
