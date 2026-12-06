## Reading the book they have with them (Drone.book), near the bottom of what anyone wants: asked after every other vocation
## but getting the next one (SwapErrand, BookBuyErrand). A spell at a time, so whatever they need comes first as soon as the
## spell is over, and the book keeps their place (Drone.reading). A keeper reads at their stall, a hauler at home, anyone
## else where they are. Finishing it is worth its shelf's points, once.
class_name ReadErrand
extends Errand

const TIME := 30.0    # seconds to read a book through
const SPELL := 10.0   # ...taken this long at a sitting


func id() -> String:
	return "read"


func in_summary() -> bool:  # (a dormant tile's rounds have no clock to read by: there, nobody reads)
	return false


func wants(d: Drone) -> bool:
	return not d.needless and not d.aloof and d.book != "" and not d.book in d.books_read


func job(d: Drone) -> Dictionary:
	return {"for": "read", "target": d, "item": d.book, "left": SPELL}


func still_valid(d: Drone, job_: Dictionary) -> bool:
	return d.book == job_.item and wants(d)


func stand(d: Drone, _job: Dictionary, _rank: int) -> Vector2:
	var m := _w.machine_of(d)
	if m != null:
		return m.post()
	return d.home if d.kind == "runner" and d.home.is_finite() else d.pos


func work(d: Drone, job_: Dictionary, dt: float) -> bool:
	job_.left = float(job_.left) - dt
	d.reading += dt
	if d.reading >= TIME:
		complete(d, job_)
		return true
	return job_.left <= 0.0


## The book read through.
func complete(d: Drone, job_: Dictionary) -> void:
	var item: String = job_.item
	d.reading = 0.0
	if item in d.books_read:
		return
	d.books_read.append(item)
	var was := Shelf.level(d.education)
	d.education += Shelf.points(item)
	if Shelf.level(d.education) > was:
		_w.events.append("t=%d %s has an %s education" % [_w.clock.time, d.shown_name(), Shelf.NAMES[was]])
