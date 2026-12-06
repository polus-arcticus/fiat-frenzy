## Going to pick up loose money lying near. (Not in summary: they would have to walk to it.)
class_name CashErrand
extends Errand


func id() -> String:
	return "cash"


func in_summary() -> bool:
	return false


func wants(d: Drone) -> bool:
	return _w.cash.nearest_loose(d.pos, Cash.SCAN, d.zone) != null


func job(d: Drone) -> Dictionary:
	var bill: Bill = _w.cash.nearest_loose(d.pos, Cash.SCAN, d.zone)
	return {} if bill == null else {"for": "cash", "target": bill, "item": ""}


func still_valid(_d: Drone, job_: Dictionary) -> bool:
	return job_.target.loose and _w.bills.has(job_.target)


## Bill-fetchers stand a step apart.
func stand(_d: Drone, job_: Dictionary, rank: int) -> Vector2:
	var t: Bill = job_.target
	return t.pos if rank == 0 else t.pos + Vector2.from_angle(TAU * float(rank) / 5.0) * 0.55


func complete(d: Drone, job_: Dictionary) -> void:
	_w.cash.collect(d, job_.target)
