## A dormant zone, in summary. Nobody in it walks, queues or talks, but the town still lives: its businesses and bins
## produce, its people get hungry and thirsty and buy what answers it, vendors repair, runners haul, and whoever
## is short of cash takes the bottles to the depot. Each
## errand is planned and carried out by the same rules as in full detail (Logistics.plan and Logistics.complete), only
## without the walk: so prices, takings, stakes and the books move exactly as they would, a little sooner.
##
## Warmth is the one thing summarised coarsely: in a zone with a barrel fire, or with a tent of their own in a standing tent
## city, people are taken to be warm (they do not cool); otherwise they cool as usual. Whoever collapses goes down, as in full detail, and the zone's medical tent takes
## them in without the ambulance's drive. Nobody walks, so when the hero arrives everyone is where they were left (or in a
## bed), and plans afresh.
class_name TileSummary
extends RefCounted

const MAX_ERRANDS := 6  # the most one person does in one coarse step

var _w: World


func _init(world: World) -> void:
	_w = world


## Runs `zone` forward by `dt` seconds, in one step.
func step(zone: String, dt: float) -> void:
	for m in _w.zones.machines_in(zone):
		m.step(dt)
	var heads := _w.zones.heads_in(zone)
	for b in _w.zones.bins_in(zone):
		b.step(dt, heads)
	_w.passersby.step_summary(zone, dt)  # (the crowd that crosses it, which only walks near the hero)
	_w.needs.wake_sleepers([zone])
	var by_a_fire := not _w.zones.fires_in(zone).is_empty()
	var here: Array = _w.zones.drones_in(zone).duplicate()
	_w.shuffle(here)  # no one always gets first pick of a thin shelf
	for d in here:
		_drain(d, dt, by_a_fire)  # (a tile nobody has visited too: its people tire, and buy what answers it)
		_errands(d, dt)
	_rescue(zone, dt)


## The medical tent, in summary: it looks after its patients as usual, and takes in whoever has collapsed while it has beds
## (the ambulance's drive is skipped: they are simply in a bed).
func _rescue(zone: String, dt: float) -> void:
	for h in _w.zones.hospitals_in(zone):
		h.step(dt)
		for d in _w.zones.drones_in(zone):
			if h.free_beds() <= 0:
				break
			if d.care == "down":
				h.admit(d)


## Does `d` have a tent in a tent city that is standing (whose barrels keep them warm)?
func _home_stands(d: Drone) -> bool:
	return _w.lodging.is_housed(d)


func _drain(d: Drone, dt: float, by_a_fire: bool) -> void:
	if d.unconscious() or d.needless:
		return
	if by_a_fire or d.sheltered_in != null or _home_stands(d):
		var warmth: float = d.bars.warmth
		_w.needs.decay(d, dt)
		d.bars.warmth = maxf(warmth, d.bars.warmth)  # by the fire: they keep what warmth they had
	else:
		_w.needs.decay(d, dt)
	if d.neediest() <= 0.0:
		_w.rescue.go_down(d)  # as in full detail; the ambulance waits for the hero's arrival, so they stay down till then


## Whatever this drone would go and do, done on the spot, while it has the time (or until it has done MAX_ERRANDS). Nobody
## walks, but each errand is charged the walk it would take (`_walk_seconds`: the legs from where they are, by the streets and
## over the hills, at their pace) to `busy`, and they stand where it ended: so the next is measured from there, and a far
## delivery is slower than a near one as it is in full detail. (An errand is done when it is begun, so what it brings is up to
## one trip early.)
func _errands(d: Drone, dt: float) -> void:
	if d.unconscious() or d.aloof or d.sheltered_in != null:
		d.busy = 0.0
		return
	d.route = PackedVector2Array()
	d.busy -= dt
	var did := false
	for i in MAX_ERRANDS:
		if d.busy > 0.0:
			break
		d.job = {}
		var job := _w.logistics.plan(d)
		if job.is_empty() or not _w.logistics.errand(job["for"]).in_summary():  # (each errand says: Errand.in_summary)
			break
		var before := _state(d)
		var pace := _w.needs.pace(d, job)
		var legs: Array = [d.pos, job.stand]
		_w.logistics.complete(d, job)
		if not d.job.is_empty():
			legs.append(d.job.stand)
			_w.logistics.complete(d, d.job)  # the pickup set up the drop: take it straight over
		if _state(d) == before:
			break  # it could not be done after all (it could not pay, the shelf was bare)
		did = true
		d.busy += _walk_seconds(d, legs, pace)
		d.pos = legs[-1]
	if not did:
		d.busy = maxf(d.busy, 0.0) if d.busy > 0.0 else 0.0  # (time with nothing to do is not banked toward the next errand)
	d.job = {}


## Seconds to walk the points in turn: the walkers' effort over the streets (Walking.walk) at `d`'s speed and `pace`.
func _walk_seconds(d: Drone, points: Array, pace: float) -> float:
	var effort := 0.0
	for k in points.size() - 1:
		effort += _w.walking.walk(points[k], points[k + 1])
	return effort / maxf(d.speed * pace, 0.01)


## Enough of a drone's state to tell whether an errand did anything.
func _state(d: Drone) -> Array:
	return [d.wallet, d.bars.hunger, d.bars.thirst, d.carry.counts.duplicate(), d.runner.cart.counts.duplicate() if d.runner != null else {}]
