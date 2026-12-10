## The hero: how they are moving about right now. One mode at a time (on foot, on the bike, on the board, in a seat), so
## "can I get on this?" is answered in one place and nothing can be riding and skating at once. The rules of each mode
## (the bike's reach, the board's tricks) stay with that mode's own feature; this only says which one the hero is in, and
## whether they are allowed to change.
##
## It also takes the hero's turn in the tick (first of the end-of-tick systems): their bars drain like anyone's, their zone
## follows where they are, and a zone asleep wakes when they walk into it. And when the medical tent takes them in, someone has
## been through their pockets (`last_mugged`). Down where nobody would ever come for them (no ambulance in the world, no medical
## tent in their zone), they come round by a fire. The engine knows none of this.
class_name Hero
extends RefCounted

enum Mode { ON_FOOT, RIDING, SKATING, SEATED }

const COLD_WARNING := 0.4  # the feed warns as the hero's warmth falls past this
## With nobody to come, the hero comes round by the nearest fire after this long, with this much in each bar.
const COME_ROUND_AFTER := 20.0
const COME_ROUND_WITH := 0.5

var waiting := 0.0   # seconds the hero has lain with nobody to come
var mode: Mode = Mode.ON_FOOT
var last_mugged := 0.0  # what was taken from the hero's pockets the last time they were carried to the medical tent
var _in_park_at_night := false  # (so the feed says it once, as they come into the park)
## The end of a portal the hero has just come out of, until the body has been moved there (`take_crossing`): the model puts
## them there in the tick, the controller only follows with the body.
var came_out_of: Portal = null
var picked_up := 0.0  # loose money the hero has walked over since the feed last said (`take_picked_up`)

var _w: World


func _init(world: World) -> void:
	_w = world
	world.rescue.on_admitted = func(d: Drone): if d == _w.player: _mug()


func step(dt: float) -> void:
	var p := _w.player
	if p == null:
		return
	_come_round(p, dt)
	var was: float = p.bars.warmth
	var parked := _w.in_park(p.pos)
	if p.cold_spans != Vector2.ZERO:  # (zero: hardened to it, like the street's people, as a test may have them)
		p.cold_spans = Cold.spans(parked)  # (the night wind in a park: see Cold.PARK_NIGHT)
	if parked and _w.clock.is_night() and not _in_park_at_night:
		_w.events.append("t=%d the wind comes across the park: you'll get cold faster here" % _w.clock.time)
	_in_park_at_night = parked and _w.clock.is_night()
	_w.needs.decay(p, dt)
	if was >= COLD_WARNING and p.bars.warmth < COLD_WARNING:  # (the cold bites fast out here: see Cold)
		_w.events.append("t=%d you're getting cold: get to a barrel fire, or find a coat (the thrift stall)" % _w.clock.time)
	if p.care == "":  # what standing where they are does, by the model: a doorway takes them through, loose money is theirs
		var ring := _w.portals.at(p.pos)
		if ring != null and ring.twin != null:
			_w.portals.cross(p, ring)
			came_out_of = ring.twin
		picked_up += _w.commerce.pick_up_cash()
	p.zone = _w.zones.zone_for(p.pos, p.zone)
	_w.zones.wake(p.zone)
	_w.zones.focus(p.zone)  # (a world of tiles: the ones round the hero in full, the rest in summary)


## The portal end the hero has come out of since last asked (once), or null: the controller moves the body there.
func take_crossing() -> Portal:
	var out := came_out_of
	came_out_of = null
	return out


## Money picked up since last asked (once), for the feed.
func take_picked_up() -> float:
	var got := picked_up
	picked_up = 0.0
	return got


# Nobody to come: the hero comes round by a fire (their zone's, where it has one), robbed like anyone found lying.
func _come_round(p: Drone, dt: float) -> void:
	if p.care != "down" or not _w.ambulances.is_empty() or not _w.zones.hospitals_in(p.zone).is_empty():
		waiting = 0.0
		return
	waiting += dt
	if waiting < COME_ROUND_AFTER:
		return
	waiting = 0.0
	var near: BarrelFire = null
	for f in _w.fires:
		if near == null or (f.zone == p.zone and near.zone != p.zone) or (f.zone == near.zone and p.pos.distance_squared_to(f.pos) < p.pos.distance_squared_to(near.pos)):
			near = f
	if near != null:
		p.pos = near.pos + Vector2(1.6, 0.0)
		p.zone = near.zone
	for bar in p.bars:
		p.bars[bar] = maxf(float(p.bars[bar]), COME_ROUND_WITH)
	p.care = ""
	_mug()
	_w.events.append("t=%d you came round by a fire" % _w.clock.time)


## Someone goes through the hero's pockets while they are out: the cash they carry is gone, out of the town (`sunk`, so the
## books still add up).
func _mug() -> void:
	last_mugged = _w.ledger.player_cash
	if last_mugged <= 0.0:
		return
	_w.ledger.player_cash = 0.0
	_w.ledger.sunk += last_mugged
	_w.events.append("t=%d you were mugged while you were out: $%.2f gone" % [_w.clock.time, last_mugged])


func is_on_foot() -> bool:
	return mode == Mode.ON_FOOT


## Why the hero can't switch to `to` right now, or "". (Going back on foot is always allowed.)
func why_not(to: Mode) -> String:
	if to == Mode.ON_FOOT:
		return ""
	if mode == to:
		return "You're already on it."
	if _w.player != null and _w.player.unconscious():
		return "You're out cold."
	match mode:
		Mode.RIDING:
			return "Get off the bike first."
		Mode.SKATING:
			return "Get off the skateboard first."
		Mode.SEATED:
			return "Stand up first."
	return ""


## Switches mode if allowed. Returns "" on success, else the reason.
func enter(to: Mode) -> String:
	var why := why_not(to)
	if why == "":
		mode = to
	return why


## Back on their own two feet, whatever they were doing.
func stand() -> void:
	mode = Mode.ON_FOOT
