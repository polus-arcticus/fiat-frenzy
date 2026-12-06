## A vendor mending their own wrecked stand, from behind it, once they can pay for it.
class_name RepairErrand
extends Errand


func id() -> String:
	return "repair"


func wants(d: Drone) -> bool:
	var m = _w.machine_of(d)
	return m != null and not m.working and d.wallet >= m.repair_needs()


func job(d: Drone) -> Dictionary:
	return {"for": "repair", "target": _w.machine_of(d), "item": ""}


func still_valid(_d: Drone, job_: Dictionary) -> bool:
	return not job_.target.working


func stand(_d: Drone, job_: Dictionary, _rank: int) -> Vector2:
	return job_.target.post()


func complete(d: Drone, job_: Dictionary) -> void:
	var t: Machine = job_.target
	if d.wallet < t.repair_cost:
		return
	d.wallet -= t.repair_cost
	_w.ledger.sunk += t.repair_cost
	t.working = true
	t.refresh()
	_w.events.append("t=%d the %s is repaired" % [_w.clock.time, t.display_name()])
