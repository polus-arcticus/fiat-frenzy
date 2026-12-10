## A runner's hop of a long-distance shipment (Freight says which, and moves the goods and the money).
class_name RelayErrand
extends Errand


func id() -> String:
	return "relay"


func wants(d: Drone) -> bool:
	return d.kind == "runner" and not _w.freight.shipments.is_empty()


func job(d: Drone) -> Dictionary:
	return _w.freight.leg_job(d)


func still_valid(_d: Drone, job_: Dictionary) -> bool:
	return _w.freight.live(job_)


func complete(d: Drone, job_: Dictionary) -> void:
	_w.freight.complete(d, job_)
