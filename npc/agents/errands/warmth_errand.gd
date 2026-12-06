## To a barrel fire, or into their own bed. (Not in summary: it would move people into berths.)
class_name WarmthErrand
extends Errand


func id() -> String:
	return "warmth"


func in_summary() -> bool:
	return false


func job(d: Drone) -> Dictionary:
	return _w.logistics.supply.warmth_job(d)


func still_valid(d: Drone, job_: Dictionary) -> bool:
	var t = job_.target
	if t is BarrelFire:
		return t.shelter.has_room()
	if t is Machine and t.shelter != null:
		return t.working and t.shelter.has_room()
	return super(d, job_)


func stand(d: Drone, job_: Dictionary, rank: int) -> Vector2:
	var t = job_.target
	if t is BarrelFire:
		return t.shelter.berth_pos(t.pos, t.shelter.berths.size() + rank)
	if t is Machine and t.uid == d.bed:
		return _w.lodging.bed_of(t, d)  # (to sleep, in their own tent: any other errand to a tent city ends at its front)
	return super(d, job_, rank)


func complete(d: Drone, job_: Dictionary) -> void:
	var t = job_.target
	if t is BarrelFire:
		t.shelter.admit(d)
		d.pos = t.shelter.berth_pos(t.pos, t.shelter.berths.size() - 1)
	elif t is Machine and t.shelter != null:  # into their own bed (free: see Lodging)
		if t.working and t.shelter.has_room():
			t.shelter.admit(d)
			d.pos = _w.lodging.bed_of(t, d)
