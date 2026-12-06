## A runner buying a part their next level waits on (Hauling says which, and where).
class_name RigErrand
extends BuyErrand


func id() -> String:
	return "rig"


func wants(d: Drone) -> bool:
	return d.kind == "runner" and _w.logistics.hauling.part_wanted(d) != ""


func job(d: Drone) -> Dictionary:
	return _w.logistics.hauling.rig_job(d)


func _use(d: Drone, item: String) -> void:
	d.runner.parts.add(item, 1)  # (toward their next level: Levels takes it from there)
