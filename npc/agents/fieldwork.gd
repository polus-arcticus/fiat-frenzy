## The farmer's work: while a stage of their crop waits on it (Crop.work_left), they walk to one spot of their land after
## another and work there a spell at a time, between eating, drinking and mending the stand (Needs.demands). A spell at a time,
## so whatever they need comes first as soon as the spell is over.
class_name Fieldwork
extends RefCounted

const SPELL := 10.0   # seconds of work at one spot
const ROW := 4.0      # metres between the rows of spots, back from the stand
const STEP := 3.5     # ...and between the spots of a row
const ROWS := 4
const ACROSS := 5

var _w: World


func _init(world: World) -> void:
	_w = world


## The errand: a spell's work on the next spot of `d`'s land, or {} if there is none to do.
func job(d: Drone) -> Dictionary:
	var m := _w.machine_of(d)
	if m == null or m.crop == null or not m.working or not m.crop.wants_work(m):
		return {}
	return {"for": "field", "target": m, "item": "", "left": SPELL}


## Where the spell is spent: a spot of the land behind the stand, a new one each spell, up one row and down the next. (A spot off
## the farm's ground, or in a hut, is passed over for the stand's own back.)
func spot(m: Machine) -> Vector2:
	var small: bool = m.def().garden  # (a victory garden: its few rows are close, in the bed behind the stand)
	var rows := 2 if small else ROWS
	var k := int(m.crop.work / SPELL) % (rows * ACROSS)
	var row := k / ACROSS
	var across := k % ACROSS if row % 2 == 0 else ACROSS - 1 - k % ACROSS
	var back: Vector2 = -m.front
	var at: Vector2 = m.pos + back * ((2.5 if small else ROW) * (row + 1)) + back.orthogonal() * (1.2 if small else STEP) * (across - ACROSS / 2)
	var land := _land_of(m)
	if (not land.is_empty() and not Geometry2D.is_point_in_polygon(at, land)) or _w.nav.blocked(m.zone, at):
		return m.pos + back * 2.0
	return at


## `seconds` more of the spell in `job` spent at it. Whether the spell is over.
func work(job: Dictionary, seconds: float) -> bool:
	var m: Machine = job.target
	var spent := minf(seconds, float(job.left))
	m.crop.do_work(m, spent)
	job.left = float(job.left) - spent
	return job.left <= 0.0 or m.crop.work_left(m) <= 0.0


# The ground of the farm whose stand `m` is (World.farms), or empty.
func _land_of(m: Machine) -> PackedVector2Array:
	for f in _w.farms:
		if (f.post as Vector2).distance_to(m.pos) < 1.0 and f.has("poly"):
			return f.poly
	return PackedVector2Array()
