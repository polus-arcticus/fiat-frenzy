## Where a farm's crop is (`Machine.crop`, null on anything but a farm): which stage of its year (Crops), how long it has been
## in it, and how much of its work is done. It grows with time; a stage with work waits for someone to do it (the farmer: see
## Fieldwork); and as the harvest stage ends the whole crop comes onto the stand's shelf at once. Saved with its machine.
class_name Crop
extends RefCounted

var stage := 0
var time := 0.0     # seconds in this stage
var work := 0.0     # seconds of this stage's work done
var extra := 0      # units compost has added to the harvest to come
var harvests := 0   # how many it has brought in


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


## What one harvest of `m`'s brings in, before compost: its rate over a round of the crop, so a farm yields what it always has.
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


## A spell of `seconds` of the farmer's work.
func do_work(m: Machine, seconds: float) -> void:
	work = minf(work + seconds, work_needed(m))


## Time passes on a working farm.
func step(m: Machine, dt: float) -> void:
	time += dt
	if time < duration(m) or work_left(m) > 0.0:
		return
	var done := now(m)
	if done.get("compost", false):
		_compost(m)
	if done.get("harvest", false):
		var in_all := yield_of(m) + extra
		m.harvested(m.output.add(m.item, in_all))
		extra = 0
		harvests += 1
	stage = (stage + 1) % (Crops.of(m.item).stages as Array).size()
	time = 0.0
	work = 0.0


# The compost in the store goes onto the land: so many more of the crop at harvest for each load (MachineDef.boost).
func _compost(m: Machine) -> void:
	var boost := m.def().boost
	for raw in boost:
		var loads := m.input.take(raw, m.input.count(raw))
		extra += loads * int(boost[raw])
