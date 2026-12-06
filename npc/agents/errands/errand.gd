## One kind of thing a drone goes and does, and everything the planner needs to know about it. Logistics plans and carries
## out every errand through these hooks alone, Needs asks them who wants what, and a dormant tile (TileSummary) whether it
## carries them out. A new errand is a class like this and a place in Logistics' lists.
## A job is a Dictionary: {"for": id(), "target": what they walk to, "item": ..., "stand": where they stand}, and whatever
## else the errand keeps in it.
## (Its traits are methods, not fields: a save reads every field of the errands that are systems too.)
class_name Errand
extends RefCounted

var _w: World


func _init(world: World = null) -> void:
	_w = world


## What its jobs say they are for.
func id() -> String:
	return ""


## Does it wait its turn in a stand's line (Queueing)?
func queued() -> bool:
	return false


## Does a dormant tile carry it out, on the spot?
func in_summary() -> bool:
	return true


## Would `d` set about it now? (A vocation: Needs.demands. A survival errand is asked for by its bar instead.)
func wants(_d: Drone) -> bool:
	return false


## The job for `d`, or {} if there is none to be had. (The planner adds "stand".)
func job(_d: Drone) -> Dictionary:
	return {}


## Is the job still there to be done?
func still_valid(_d: Drone, job_: Dictionary) -> bool:
	return job_.target.offers(job_.item)


## Is this job one that joins a line: a queued errand, at a stand that serves over a counter (a tent seats its own)?
func lines_up(job_: Dictionary) -> bool:
	var t = job_.get("target")
	return queued() and t is Machine and t.shelter == null


## Where `d` stands to do it, `rank` others already heading for the same target.
func stand(_d: Drone, job_: Dictionary, rank: int) -> Vector2:
	var t = job_.target
	if lines_up(job_):
		return Queueing.spot(t, rank)  # the back of the line
	return t.pos + t.front * Logistics.SLOT_RADIUS


## `dt` seconds of it, where they stand. Whether that is the job finished with.
func work(d: Drone, job_: Dictionary, _dt: float) -> bool:
	_w.logistics.complete(d, job_)
	return true


## What it does, all at once. (It may leave a follow-on job in `d.job`.)
func complete(_d: Drone, _job: Dictionary) -> void:
	pass
