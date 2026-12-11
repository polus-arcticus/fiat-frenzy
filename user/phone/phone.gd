## (Solar charge banks in the loadout, crafted of batteries and a solar panel, give it more: banks().)
## The hero's cellphone: gear in a loadout slot, sold by an electronics bench at its fourth level. It has a charge that runs
## down, slowly in the pocket and fast while looked at, and is filled by standing at a power outlet plugged in: on some
## lampposts and a gas station's walls (the map's: `mains`), at a working electronics bench's charging post, and by day at a
## solar panel the hero has put down (SolarPanel). Charging is free and runs on the world's time, so turning time up fills it
## sooner.
class_name Phone
extends RefCounted

const DERIVED := ["mains", "screen_on"]  # what a save leaves out: the map's outlets, and whether it is looked at (Snapshot)

const ITEM := "cellphone"
const BANK := "charge_bank"
const SUN_SECONDS := 900.0         # a bank in daylight fills an empty phone in this long (the phone's own, a bank adds one more each)
const NEW_CHARGE := 0.6            # as bought
const STANDBY_SECONDS := 1800.0    # a full battery lasts so long in the pocket (three days)...
const SCREEN_SECONDS := 300.0      # ...and so long looked at
const CHARGE_SECONDS := 200.0      # empty to full at an outlet
const BOOKING_COST := 0.03         # what a call takes
const REACH := 2.0                 # metres from an outlet it can be plugged in
const CORD := 2.8                  # walk further than this from the outlet and the cable comes out
const PEDAL_SECONDS := 60.0        # empty to full on the pedal machine (an outlet takes CHARGE_SECONDS)
const PEDAL_HUNGER := 2.0          # what it costs: hunger runs down this many times faster again while pedalling (Drone.BARS)
const TIRED := 0.25                # too hungry to pedal below this (of a hunger bar)

var charge := NEW_CHARGE
var screen_on := false             # being looked at (set by whoever shows it)
var plugged := false
var pedalling := false             # on the electronics bench's pedal machine, charging it by leg: faster, and hungry work
var pedal_at := Vector2.ZERO       # the pedal machine they are on
var plug := Vector2.ZERO           # the outlet it is plugged into

## Set by whoever lays out the map: (pos) -> the positions of the map's outlets round there. Not saved.
var mains := Callable()

var _w: World


func _init(world: World) -> void:
	_w = world


## The solar charge banks in the loadout (Crafting): each makes a full battery last as long again, charge as fast again at an
## outlet, and charges it itself by day (SUN_SECONDS), each taking a slot.
func banks() -> int:
	return 0 if _w.player == null else _w.player.gear.count(BANK)


func owned() -> bool:
	return _w.player != null and _w.player.gear.count(ITEM) > 0


func dead() -> bool:
	return charge <= 0.0


## The outlet within reach of `at`, or Vector2(INF, INF).
func outlet_near(at: Vector2) -> Vector2:
	var best := Vector2(INF, INF)
	var best_d := REACH
	var spots: Array = mains.call(at) if mains.is_valid() else []
	for m in _w.machines:
		if m.working and m.def().port != Vector2.ZERO:
			spots = spots + [m.port_pos()]
	for p in _w.zones.panels_in(_w.player.zone):  # (the hero's solar panels, while the sun is up)
		if p.live(_w.clock):
			spots = spots + [p.port_pos()]
	for s: Vector2 in spots:
		if s.distance_to(at) <= best_d:
			best_d = s.distance_to(at)
			best = s
	return best


## Plugs in at the outlet within reach. Returns {ok, text}.
func plug_in() -> Dictionary:
	if not owned():
		return {"ok": false, "text": "You have no phone to charge."}
	var at := outlet_near(_w.player.pos)
	if not at.is_finite():
		return {"ok": false, "text": "No outlet within reach."}
	plug = at
	plugged = true
	pedalling = false
	return {"ok": true, "text": "Plugged in. Stay close (T speeds up time)."}


func unplug() -> void:
	plugged = false


## Is it being charged, by the mains or by leg?
func charging() -> bool:
	return plugged or pedalling


## The pedal machine within reach of `at`, or Vector2(INF, INF).
func pedal_near(at: Vector2) -> Vector2:
	var best := Vector2(INF, INF)
	var best_d := REACH
	for m in _w.machines:
		if m.working and m.def().pedal != Vector2.ZERO and m.zone == _w.player.zone and m.pedal_pos().distance_to(at) <= best_d:
			best_d = m.pedal_pos().distance_to(at)
			best = m.pedal_pos()
	return best


## Does the hero have a bike (any, in the loadout) to put on the machine?
func has_bike() -> bool:
	return _w.loadout.ride("vehicle") != ""


## Why they can't pedal just now, or "".
func why_not_pedal() -> String:
	if not owned():
		return "You have no phone to charge."
	if not pedal_near(_w.player.pos).is_finite():
		return "No pedal machine within reach."
	if not has_bike():
		return "The pedal machine takes a bike: put one in your loadout."
	if _w.player.bars.hunger < TIRED:
		return "You are too hungry to pedal."
	if charge >= 1.0:
		return "Your phone is full."
	return ""


## Gets on the pedal machine. Returns {ok, text}.
func start_pedalling() -> Dictionary:
	var why := why_not_pedal()
	if why != "":
		return {"ok": false, "text": why}
	plugged = false
	pedalling = true
	pedal_at = pedal_near(_w.player.pos)
	return {"ok": true, "text": "Pedalling: the phone charges, and you get hungry."}


func stop_pedalling() -> void:
	pedalling = false


## A booking made on it.
func use_for_booking() -> void:
	charge = maxf(0.0, charge - BOOKING_COST)


func step(dt: float) -> void:
	if not owned():
		plugged = false
		pedalling = false
		screen_on = false
		return
	if pedalling and (_w.player.pos.distance_to(pedal_at) > CORD or not _w.hero.is_on_foot() or _w.player.unconscious() \
			or not has_bike() or not pedal_near(pedal_at).is_finite() or _w.player.bars.hunger < TIRED):
		pedalling = false  # (off the machine, tired out, or it broke)
	if pedalling:
		var was := charge
		charge = minf(1.0, charge + dt * (1.0 + banks()) / PEDAL_SECONDS)
		if not _w.player.needless:
			_w.player.bars.hunger = maxf(0.0, _w.player.bars.hunger - dt * PEDAL_HUNGER / float(Drone.BARS.hunger.seconds))
		if charge >= 1.0:
			pedalling = false
			if was < 1.0:
				_w.events.append("t=%d your phone is fully charged" % _w.clock.time)
		return
	if plugged and (_w.player.pos.distance_to(plug) > CORD or not _w.hero.is_on_foot() or _w.player.unconscious()):
		plugged = false
	if plugged and _w.zones.panels_in(_w.player.zone).any(func(p): return p.port_pos() == plug and not p.live(_w.clock)):
		plugged = false  # (it was a solar panel's, and the sun has gone)
		_w.events.append("t=%d the sun has gone: your phone is unplugged" % _w.clock.time)
	var more := 1.0 + banks()
	if plugged:
		var was := charge
		charge = minf(1.0, charge + dt * more / CHARGE_SECONDS)
		if was < 1.0 and charge >= 1.0:
			_w.events.append("t=%d your phone is fully charged" % _w.clock.time)
		return
	var was := charge
	charge = maxf(0.0, charge - dt / ((SCREEN_SECONDS if screen_on else STANDBY_SECONDS) * more))
	if banks() > 0 and not _w.clock.is_night():  # (the banks' panels charge it a little, in the sun)
		charge = minf(1.0, charge + dt * banks() / SUN_SECONDS)
	if was > 0.15 and charge <= 0.15:
		_w.events.append("t=%d your phone is low: find an outlet" % _w.clock.time)


## For a developer (--phone): a phone in the loadout, and the first courier given the buggy.
func dev_grant() -> void:
	if not owned():
		_w.loadout.receive(ITEM)
	for d in _w.drones:
		if d.runner != null:
			d.runner.rank.level = maxi(d.runner.rank.level, Runner.CHOICE_AT)
			d.runner.rank.ordered_to = d.runner.rank.level
			_w.levels.choose_rig(d, Runner.BUGGY)
			return
