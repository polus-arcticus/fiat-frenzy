## The hero and books (each a title: Shelf): fishing one out of a recycling bin (WasteBin.books), taking or leaving one at a
## street's box (BookBox), and handing one to somebody to read. The controller asks; this decides.
class_name Books
extends RefCounted

const REACH := 2.8  # how close to a bin or a box

var _w: World


func _init(world: World) -> void:
	_w = world


## The titles in the hero's bag.
func titles() -> Array:
	if _w.player == null:
		return []
	return _w.player.carry.counts.keys().filter(func(item): return Shelf.is_book(item) and _w.player.carry.count(item) > 0)


func held() -> int:
	return titles().reduce(func(sum, item): return sum + _w.player.carry.count(item), 0)


## The recycling bin within reach that has a book in it, or null.
func bin_near() -> WasteBin:
	for b in _w.zones.bins_in(_w.player.zone):
		if b.books > 0 and b.pos.distance_to(_w.player.pos) <= REACH:
			return b
	return null


## The box within reach, or null.
func box_near() -> BookBox:
	for box in _w.zones.boxes_in(_w.player.zone):
		if box.pos.distance_to(_w.player.pos) <= REACH:
			return box
	return null


## Returns {ok, text}, as everything below. What has been thrown out is any title at all.
func take_from_bin(bin: WasteBin) -> Dictionary:
	if bin.books <= 0:
		return _no("No book in there.")
	var item := Shelf.id(_w.random().randi_range(0, Shelf.size() - 1))
	if not _pocket(item):
		return _no("Your bag is full.")
	bin.books -= 1
	return _yes("You fish %s out of the recycling." % Shelf.shown(item))


## Takes a title the hero hasn't one of, while the box has such.
func take_from_box(box: BookBox) -> Dictionary:
	if box.held.is_empty():
		return _no("The box is empty.")
	var new_ones := box.held.filter(func(item): return _w.player.carry.count(item) == 0)
	var item: String = new_ones[0] if not new_ones.is_empty() else box.held[0]
	if not _pocket(item):
		return _no("Your bag is full.")
	box.held.erase(item)
	return _yes("You take %s from the box." % Shelf.shown(item))


func leave_in_box(box: BookBox) -> Dictionary:
	if held() <= 0:
		return _no("You have no book to leave.")
	if box.room() <= 0:
		return _no("The box is full.")
	var item: String = titles()[0]
	_w.player.carry.take(item, 1)
	box.held.append(item)
	return _yes("You leave %s for whoever comes by." % Shelf.shown(item))


## Would `d` take a book from the hero: one they haven't read, while they have none they're still on?
func can_give(d: Drone) -> bool:
	return d != null and d != _w.player and d.kind != "passerby" and not d.needless and d.care == "" \
		and (d.book == "" or d.book in d.books_read) and _for(d) != ""


## The finished one they had comes back to the hero, if there's room. Someone who keeps to their post (aloof) has no round
## to read it in, so they read it there and then.
func give(d: Drone) -> Dictionary:
	if not can_give(d):
		return _no("They have no use for it.")
	var item := _for(d)
	_w.player.carry.take(item, 1)
	if d.book != "":
		_pocket(d.book)
	d.book = item
	d.reading = 0.0
	if d.aloof:
		(_w.logistics.errand("read") as ReadErrand).complete(d, {"item": item})
	return _yes("%s takes %s." % [d.shown_name(), Shelf.shown(item)])


# The hero's title for `d`: one they haven't read.
func _for(d: Drone) -> String:
	for item in titles():
		if not item in d.books_read:
			return item
	return ""


# A book into the bag, if there is room.
func _pocket(item: String) -> bool:
	if not Stacks.can_add(_w.player.carry, item, Commerce.CARRY_SLOTS):
		return false
	_w.player.carry.add(item, 1)
	return true


func _yes(text: String) -> Dictionary:
	return {"ok": true, "text": text}


func _no(text: String) -> Dictionary:
	return {"ok": false, "text": text}
