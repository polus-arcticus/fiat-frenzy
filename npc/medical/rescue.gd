## Unconsciousness, and who comes for you. Anyone (the player included) whose survival bar runs out
## collapses where they stand. An idle ambulance drives to the nearest of the collapsed, loads them, takes
## them to the hospital and puts them in a bed, where they are looked after until they are fit again.
## The ambulance only goes when there is a bed to take them to. It keeps to its own zone, but for the hero where there is
## nobody to look after them (a town with no medic yet): it drives out for them.
class_name Rescue
extends RefCounted

const DERIVED := ["on_admitted"]  # what a save leaves out (Snapshot)

## Called with each patient as the medical tent takes them in (the hero's own system uses it: see Hero). Not saved.
var on_admitted := Callable()

const LOAD_RANGE := 3.0  # how close the ambulance gets to someone lying in the street
const LOAD_TIME := 2.0   # seconds to lift them in, and to lift them out
const HURRY_TRIP := 25.0
const HERO_BED_AFTER := 3.0  # seconds out before the hero is in a bed kept for them: long enough for the screen to go dark
var _hero_out := 0.0  # (not saved: a load starts the count again)

var _w: World


func _init(world: World) -> void:
	_w = world


func step(dt: float) -> void:
	_collapse()
	_to_the_heros_bed(dt)
	for a in _w.ambulances:
		if _w.is_active(a.hospital.zone) or _out_for_the_hero(a):
			_drive(a, dt)
	for h in _w.hospitals:
		if not _w.is_active(h.zone) and not (h.for_hero and not h.patients.is_empty()):
			continue
		if not _w.ambulances.any(func(a): return a.hospital == h):
			_tend(h)
		for d in h.step(dt):
			_w.events.append("t=%d %s up again" % [_w.clock.time, _who(d, "are", "is")])


# The hero is far off (their tile in full detail, the ambulance's not), down where there is nobody to look after them, or
# aboard: the ambulance goes about it all the same.
func _out_for_the_hero(a: Ambulance) -> bool:
	var p := _w.player
	return p != null and (a.patient == p or (p.care == "down" and not _kept(p) and _w.zones.hospitals_in(p.zone).is_empty()))


# Down with a bed kept for them (Hospital.for_hero), the hero comes round in it wherever they fell, with nothing taken from
# their pockets: nobody else fetches them.
func _to_the_heros_bed(dt: float) -> void:
	var p := _w.player
	if p == null or p.care != "down":
		_hero_out = 0.0
		return
	for h in _w.hospitals:
		if h.for_hero and h.free_beds() > 0:
			_hero_out += dt
			if _hero_out >= HERO_BED_AFTER:
				h.admit(p)
				p.zone = h.zone
				_w.events.append("t=%d you are now in the %s" % [_w.clock.time, h.display_name().to_lower()])
			return


# Is `d` the hero, with a bed kept for them?
func _kept(d: Drone) -> bool:
	return d == _w.player and _w.hospitals.any(func(h): return h.for_hero)


## Everyone whose bar has run out goes down.
func _collapse() -> void:
	for d in _everyone():
		if d.care == "" and d.neediest() <= 0.0 and _w.is_active(d.zone):
			go_down(d)


func go_down(d: Drone) -> void:
	if d.sheltered_in != null:
		d.sheltered_in.release(d)
	d.care = "down"
	d.job = {}
	d.route = PackedVector2Array()
	_w.events.append("t=%d %s collapsed" % [_w.clock.time, "you" if d == _w.player else d.shown_name()])


## "you are" or "Edda is": how the town's news names someone.
func _who(d: Drone, you_verb: String, verb: String) -> String:
	return "you %s" % you_verb if d == _w.player else "%s %s" % [d.shown_name(), verb]


func _everyone() -> Array:
	var all: Array = []
	for z in _w.zones.running():
		all.append_array(_w.zones.drones_in(z))
	if _w.player != null:
		all.append(_w.player)
	return all


func _drive(a: Ambulance, dt: float) -> void:
	match a.job:
		Ambulance.Job.IDLE:
			var p := _next_patient(a)
			if p != null:
				a.patient = p
				_hurry(a, p.pos)
				a.job = Ambulance.Job.TO_PATIENT
			elif a.pos.distance_to(a.hospital.bay()) > 0.5:
				a.speed = Ambulance.SPEED
				_w.walking.step(a, a.hospital.bay(), dt)  # back to the bay to wait
		Ambulance.Job.TO_PATIENT:
			if a.patient.care != "down":  # (someone else got to them first: a medic's first aid post nearby. Back to the bay)
				a.patient = null
				a.route = PackedVector2Array()
				a.job = Ambulance.Job.IDLE
			elif a.pos.distance_to(a.patient.pos) > LOAD_RANGE:
				_w.walking.step(a, a.patient.pos, dt)
			else:
				a.route = PackedVector2Array()
				a.job = Ambulance.Job.LOADING
				a.wait = LOAD_TIME
		Ambulance.Job.LOADING:
			a.wait -= dt
			if a.wait <= 0.0:
				a.patient.care = "carried"
				_hurry(a, a.hospital.bay())
				a.job = Ambulance.Job.TO_HOSPITAL
		Ambulance.Job.TO_HOSPITAL:
			a.patient.pos = a.pos
			if a.pos.distance_to(a.hospital.bay()) > 0.5:
				_w.walking.step(a, a.hospital.bay(), dt)
			else:
				a.route = PackedVector2Array()
				a.job = Ambulance.Job.UNLOADING
				a.wait = LOAD_TIME
		Ambulance.Job.UNLOADING:
			a.wait -= dt
			if a.wait <= 0.0:
				a.hospital.admit(a.patient)
				if on_admitted.is_valid():
					on_admitted.call(a.patient)
				a.rescues += 1
				_w.events.append("t=%d %s in the medical tent" % [_w.clock.time, _who(a.patient, "are now", "is now")])
				a.patient = null
				a.job = Ambulance.Job.IDLE


## The nearest collapsed person nobody is coming for, if there will be a bed for them.
## A first aid post has no ambulance: its medic tends whoever is down in the zone, into its bed while it has one (the nearest
## first). Without a medic fit to do it, nobody is fetched.
func _tend(h: Hospital) -> void:
	var medic := _w.drone(h.owner)
	if medic == null or medic.care != "":
		return
	while h.free_beds() > 0:
		var best: Drone = null
		var best_d := INF
		for d in _everyone():
			if d.care == "down" and d.zone == h.zone and d.pos.distance_squared_to(h.pos) < best_d and not _fetching(d) and not _kept(d):
				best_d = d.pos.distance_squared_to(h.pos)
				best = d
		if best == null:
			return
		h.admit(best)
		if on_admitted.is_valid():
			on_admitted.call(best)
		_w.events.append("t=%d %s in the %s" % [_w.clock.time, _who(best, "are now", "is now"), h.display_name().to_lower()])


## A dormant zone's care, in one coarse step (TileSummary): each hospital looks after its patients, and takes in whoever is down
## in the zone while it has beds, as in full detail but at once (the ambulance's drive is skipped). A first aid post still
## needs its medic fit, as `_tend` does.
func step_summary(zone: String, dt: float) -> void:
	for h in _w.zones.hospitals_in(zone):
		h.step(dt)
		var medic := _w.drone(h.owner)
		if not _w.ambulances.any(func(a): return a.hospital == h) and (medic == null or medic.care != ""):
			continue
		for d in _w.zones.drones_in(zone):
			if h.free_beds() <= 0:
				break
			if d.care == "down" and not _kept(d):
				h.admit(d)


## Is an ambulance already on its way for `d` (a medic nearby leaves them to it)?
func _fetching(d: Drone) -> bool:
	return _w.ambulances.any(func(a): return a.patient == d)


func _next_patient(a: Ambulance) -> Drone:
	var coming := 0
	for o in _w.ambulances:
		if o.patient != null:
			coming += 1
	if a.hospital.free_beds() - coming <= 0:
		return null
	var best: Drone = null
	var best_d := INF
	for d in _everyone():
		var elsewhere: bool = d.zone != a.hospital.zone and not (d == _w.player and _w.zones.hospitals_in(d.zone).is_empty())
		if d.care != "down" or elsewhere or _claimed(d) or _kept(d):
			continue
		var dist := a.pos.distance_squared_to(d.pos)
		if dist < best_d:
			best_d = dist
			best = d
	return best


## Sirens: a trip is at the ambulance's usual pace in the market, but a long way off it goes fast enough to
## take about HURRY_TRIP seconds (the hero is in the dark the whole time). Set once, as the trip begins.
func _hurry(a: Ambulance, goal: Vector2) -> void:
	a.speed = clampf(a.pos.distance_to(goal) / HURRY_TRIP, Ambulance.SPEED, 150.0)


func _claimed(d: Drone) -> bool:
	for a in _w.ambulances:
		if a.patient == d:
			return true
	return false
