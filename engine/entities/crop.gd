## Where a farm's crop is (`Machine.crop`, null on anything but a farm): which stage of its year (Crops), how long it has been
## in it, and how much of its work is done. It grows with time; a stage with work waits for someone to do it (the farmer: see
## Fieldwork); and as the harvest stage ends the whole crop comes onto the stand's shelf at once. Saved with its machine.
class_name Crop
extends RefCounted

var stage := 0
var time := 0.0     # seconds in this stage
var work := 0.0     # seconds of this stage's work done
var harvests := 0   # how many it has brought in
var standing := 0   # units of the harvest cut but still out in the field, waiting for room on the shelf


## The row of Crops it is in, for the crop `m` grows.
func now(m: Machine) -> Dictionary:
	return Crops.of(m.item).stages[stage]


## Seconds this stage lasts at the least.
func duration(m: Machine) -> float:
	return float(now(m).share) * Crops.seconds(m.item)


## Seconds of work this stage takes on `m`'s land, with what it has to do it with.
func work_needed(m: Machine) -> float:
	return float(now(m).get("work", 0.0)) * m.plots / float(m.def().ladder.stat(m.level, "work", 1.0))


func work_left(m: Machine) -> float:
	return maxf(0.0, work_needed(m) - work)


## What one harvest of `m`'s brings in: its rate over a round of the crop. (Compost makes more of it as it arrives, not at the
## harvest: Machine.step.)
func yield_of(m: Machine) -> int:
	return roundi(m.rate_per_min * Crops.seconds(m.item) / 60.0)


## Seconds until the next harvest is in, if its work is done as it comes.
func until_harvest(m: Machine) -> float:
	var stages: Array = Crops.of(m.item).stages
	var left := maxf(duration(m) - time, work_left(m))
	var k := stage
	while not stages[k].get("harvest", false):
		k = (k + 1) % stages.size()
		left += float(stages[k].share) * Crops.seconds(m.item)
	return left


## Is the crop ripe with nowhere for it to go? Then it stands as it is until the stand sells some.
func held(m: Machine) -> bool:
	return now(m).get("harvest", false) and (standing > 0 or time >= duration(m)) and m.stock() >= m.capacity()


## Is there work to be done on it now? (None cutting a crop the stand has no room for.)
func wants_work(m: Machine) -> bool:
	return work_left(m) > 0.0 and not (now(m).get("harvest", false) and m.stock() >= m.capacity())


## A spell of `seconds` of the farmer's work.
func do_work(m: Machine, seconds: float) -> void:
	work = minf(work + seconds, work_needed(m))


## Time passes on a working farm. Nothing is grown to be thrown away: what the shelf has no room for stays in the field, and
## the next sowing waits until it is all in.
## Any `dt` gives what many small ones would: a stage's time over its length carries into the next, so a dormant town stepped
## by a long jump (TileSummary) grows as it would have in full detail. (A stage with work still waits for it; and the loop is
## bounded, so a step of years drops what is left rather than spin.)
func step(m: Machine, dt: float) -> void:
	time += dt
	for _round in MAX_STAGES_A_STEP:
		if time < duration(m):
			return
		if work_left(m) > 0.0:
			time = duration(m)  # (waiting for the work is not banked: the next stage starts its own clock when it is done)
			return
		var done := now(m)
		if done.get("harvest", false):
			if standing == 0:
				standing = yield_of(m)
			var carried := m.output.add(m.item, standing)
			standing -= carried
			m.harvested(carried)
			if standing > 0:
				return
			harvests += 1
		time = snappedf(maxf(0.0, time - duration(m)), 0.000001)  # (snapped: a carried remainder must not save as float dust)
		stage = (stage + 1) % (Crops.of(m.item).stages as Array).size()
		work = 0.0
	time = 0.0


const MAX_STAGES_A_STEP := 64
