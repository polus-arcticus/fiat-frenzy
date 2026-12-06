## A finished book, at a street's box (BookBox): swapped for one in it that they haven't read; or, when no box near has one
## and there is somewhere to buy the next (BookBuyErrand), left there for others. (Someone with no book gets one by buying:
## there is nothing to swap.)
class_name SwapErrand
extends Errand

const REACH := 150.0  # no one walks further than this (straight) for a book
const BESIDE := 0.9   # metres between people at a box


func id() -> String:
	return "swap"


func in_summary() -> bool:
	return false


func wants(d: Drone) -> bool:
	return not job(d).is_empty()


## {item}: the title to take, or "" to leave theirs and take none.
func job(d: Drone) -> Dictionary:
	if d.needless or d.aloof or d.book == "" or not d.book in d.books_read:
		return {}
	var near := _near(d)
	for box: BookBox in near:
		var item := _unread(d, box)
		if item != "" and _there_and_back(d, box):
			return {"for": "swap", "target": box, "item": item}
	if _w.logistics.errand(BookBuyErrand.ID).can_buy(d):
		for box: BookBox in near:
			if box.room() > 0 and _there_and_back(d, box):
				return {"for": "swap", "target": box, "item": ""}
	return {}


func still_valid(d: Drone, job_: Dictionary) -> bool:
	var box: BookBox = job_.target
	if d.book == "" or not d.book in d.books_read:
		return false
	return box.room() > 0 if job_.item == "" else job_.item in box.held


func stand(_d: Drone, job_: Dictionary, rank: int) -> Vector2:
	var box: BookBox = job_.target
	return box.pos + box.front * BESIDE + box.front.orthogonal() * BESIDE * rank


func complete(d: Drone, job_: Dictionary) -> void:
	if not still_valid(d, job_):
		return
	var box: BookBox = job_.target
	if job_.item != "":
		box.held.erase(job_.item)
	box.held.append(d.book)
	d.book = job_.item


# Is there strength to walk to `box` and back again? (Their food and water are where they set out from: asked only for the
# way there, three went out to a far box and went down of thirst on the way home.)
func _there_and_back(d: Drone, box: BookBox) -> bool:
	return _w.needs.can_make(d, [box.pos, d.pos])


func _unread(d: Drone, box: BookBox) -> String:
	for item in box.held:
		if not item in d.books_read:
			return item
	return ""


# The boxes of their zone in reach, nearest first.
func _near(d: Drone) -> Array:
	var near: Array = _w.zones.boxes_in(d.zone).filter(func(b): return d.pos.distance_to(b.pos) <= REACH)
	near.sort_custom(func(a, b): return d.pos.distance_squared_to(a.pos) < d.pos.distance_squared_to(b.pos))
	return near
