## Buying a book, last of all: from whoever sells them (the item "new_book": a bookstall's), when they have money to spare and
## either no book, or one they have finished and could neither swap nor leave anywhere. What they get is a title they haven't
## read, one new to their town's library while there is one (Shelf.fresh). A finished book still in hand is thrown away.
class_name BookBuyErrand
extends BuyErrand

const ID := "buy_book"
const ITEM := "new_book"


func _init(world: World = null) -> void:
	super(world, ITEM)


func id() -> String:
	return ID


func in_summary() -> bool:
	return false


func wants(d: Drone) -> bool:
	return (d.book == "" or d.book in d.books_read) and can_buy(d)


## Is there a book to be had for `d`: someone selling, money over what they keep for food and drink, and a title unread?
func can_buy(d: Drone) -> bool:
	return not d.needless and not d.aloof and d.books_read.size() < Shelf.size() and _seller(d) != null


func job(d: Drone) -> Dictionary:
	var m := _seller(d)
	return {} if m == null else {"for": ID, "target": m, "item": ITEM}


func _use(d: Drone, _item: String) -> void:
	var got := Shelf.fresh(_w, d)
	if got != "":
		d.book = got
		d.reading = 0.0


# The nearest bookstall of their zone with a book they can pay for (not their own).
func _seller(d: Drone) -> Machine:
	var best: Machine = null
	for m: Machine in _w.zones.machines_in(d.zone):
		if m.offers(ITEM) and m.owner != d.uid and m.price_of(ITEM) <= d.wallet - Drone.RESERVE \
				and (best == null or d.pos.distance_squared_to(m.pos) < d.pos.distance_squared_to(best.pos)):
			best = m
	return best
