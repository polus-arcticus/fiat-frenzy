## Quests: who has which quest and how far it has got. The quests themselves are data (QuestBook), and this is what reads
## them: it answers their conditions, runs their effects, and says what to do next. `state` maps a quest id to "offered",
## "active" or "done", and `flags` are things that happened that a quest cares about (the tram ride). It names no quest. It
## watches the world and changes it only as a quest's effects say (the letter handed over).
class_name Quests
extends RefCounted

## The room the bank's lift goes up to: a zone of its own, far off the map.
const LIFT_ZONE := "cast.lift"
const FED := 0.8     # someone is "well fed" with hunger at least this high...
const HUNGRY := 0.5  # ...after having been hungry (below this): it counts the first time one has had a proper meal
## The group whose meals are counted (the helicopter's bankers), and what the feed calls one of them.
const GUESTS := "banker"
## What a banker says (Chatter).
const GUEST_VOICE := {
	"near": ["Do you know who I am?", "Is this a hostile takeover?", "My helicopter..."],
	"cash": ["Mine. Obviously."],
	"gift": ["Acceptable."],
	"invest": ["Pleasure doing business."],
}

var state := {}
var flags := {}
var giver: Drone = null  # who offered the quest now waiting
var fed := {}            # uid -> true once they have been hungry and then eaten
var _was_hungry := {}

var _w: World


func _init(world: World) -> void:
	_w = world
	world.chatter.voices[GUESTS] = GUEST_VOICE


## The people of group `name`: everyone with that look.
func group(name: String) -> Array[Drone]:
	var out: Array[Drone] = []
	for d in _w.drones:
		if d.look == name:
			out.append(d)
	return out


## The bankers about: the ones from the helicopter.
func bankers() -> Array[Drone]:
	return group(GUESTS)


## Is this one of the bankers?
func is_banker(d: Drone) -> bool:
	return d != null and d.look == GUESTS


## How many bankers have had a meal since they were hungry.
func fed_count() -> int:
	return fed.size()


# --- conditions and effects -------------------------------------------------------------------------------------------

## Does `cond` hold? (The words are listed in QuestBook.)
func holds(cond: String) -> bool:
	if cond.begins_with("!"):
		return not holds(cond.substr(1))
	var verb := cond.get_slice(" ", 0)
	var arg := cond.substr(verb.length() + 1)
	match verb:
		"offered", "active":
			return state.get(arg, "") == verb
		"finished":
			return state.get(arg, "") == "done"
		"done":
			return done(arg)
		"has":
			return _w.player != null and _w.player.carry.count(arg) > 0
		"zone":
			return _w.player != null and _w.player.zone == arg
		"cast":
			return _w.cast.get(arg) != null
		"sage":
			return _w.sage != null and _w.sage.met
		"running":
			var these := group(arg)
			return not these.is_empty() and _w.zones.machines_in(these[0].zone).all(func(m): return m.working)  # (their own town's)
		"fed":
			var them := group(arg)
			return not them.is_empty() and them.all(func(d): return fed.has(d.uid))
	push_error("a quest asks something unknown: %s" % cond)
	return false


func all(conditions: Array) -> bool:
	return conditions.all(holds)


## Runs a quest's effects, in order. (The words are listed in QuestBook.)
func run(effects: Array) -> void:
	for effect in effects:
		var verb: String = effect.get_slice(" ", 0)
		var arg: String = effect.substr(verb.length() + 1)
		match verb:
			"accept":
				accept(arg)
			"finish":
				finish(arg)
			"set":
				set_flag(arg)
			"take":
				_w.player.carry.take(arg, 1)
			"give":
				_w.player.carry.add(arg, 1)
			"open":
				if arg == "taxi":
					_w.taxis.open = true
				else:
					push_error("a quest opens something unknown: %s" % effect)
			"news":
				_w.events.append(arg)
			_:
				push_error("a quest does something unknown: %s" % effect)


# --- the quests -------------------------------------------------------------------------------------------------------

func step(_dt := 0.0) -> void:
	for d in bankers():
		if d.bars.hunger < HUNGRY:
			_was_hungry[d.uid] = true
		elif d.bars.hunger >= FED and _was_hungry.has(d.uid) and not fed.has(d.uid):
			fed[d.uid] = true
			_w.events.append("%s has had a proper meal (%d of %d bankers fed)." % [d.label if d.label != "" else "A banker", fed.size(), bankers().size()])
	for row in QuestBook.rows("watch"):
		if state.get(row.quest, "") == "active" and all(row.when):
			run(row.do)
	for id in QuestBook.ids():
		var offer: Dictionary = QuestBook.quest(id).get("offer", {})
		if not offer.is_empty() and not state.has(id) and all(offer.when):
			_offer(id, offer)


func _offer(id: String, offer: Dictionary) -> void:
	state[id] = "offered"
	var these := group(offer.giver)
	giver = these[0] if not these.is_empty() else null
	for d in these:
		d.profession = offer.titled  # (any of them will do: they are all in the same boat)
	_w.events.append(offer.news)


## Accepts an offered quest. Returns false if it wasn't on offer.
func accept(id: String) -> bool:
	if state.get(id, "") != "offered":
		return false
	_start(id)
	run(QuestBook.quest(id).get("on_accept", []))
	return true


func _start(id: String) -> void:
	state[id] = "active"
	_w.events.append("Quest: %s" % QuestBook.quest(id).title)


## Finishes an active quest, and starts the one that follows it, if the town has what that needs.
func finish(id: String) -> void:
	if state.get(id, "") != "active":
		return
	state[id] = "done"
	_w.events.append("Quest complete: %s" % QuestBook.quest(id).title)
	var next: Dictionary = QuestBook.quest(id).get("next", {})
	if not next.is_empty() and all(next.when):
		_start(next.quest)


## Something happened that a quest may be waiting for ("farewell sage"). Returns whether one was.
func happened(event: String) -> bool:
	for row in QuestBook.rows("on"):
		if row.event == event and all(row.when):
			run(row.do)
			return true
	return false


# --- talking ----------------------------------------------------------------------------------------------------------

## Which of the book's speakers `d` is ("banker", "doorman", ...), or "".
func speaker_of(d: Drone) -> String:
	if d == null:
		return ""
	for who in QuestBook.SPEAKERS:
		if (d.look == who) if QuestBook.SPEAKERS[who].get("group", false) else (_w.cast.get(who) == d):
			return who
	return ""


## What `who` (a speaker) has to say now: the first talk rule that holds, or {} if nothing.
func talk_rule(who: String) -> Dictionary:
	for row in QuestBook.rows("talks"):
		if row.who == who and all(row.when):
			return row
	return {}


## The hero has heard `who` out: what their rule does is done. False if it does nothing (a line said in passing).
func hear(who: String) -> bool:
	var rule := talk_rule(who)
	if not rule.has("do"):
		return false
	run(rule.do)
	return true


# --- where things stand -----------------------------------------------------------------------------------------------

func set_flag(key: String) -> void:
	flags[key] = true


func done(key: String) -> bool:
	return holds(QuestBook.DERIVED[key]) if QuestBook.DERIVED.has(key) else flags.get(key, false)


## The quest being followed, or "".
func active() -> String:
	for id in state:
		if state[id] == "active":
			return id
	return ""


## The checkpoint the story is at (a save slot), or "".
func chapter() -> String:
	for id in QuestBook.ids():
		var chapters: Dictionary = QuestBook.quest(id).get("chapters", {})
		for slot in chapters:
			if all(chapters[slot]):
				return slot
	return ""


## What to do now: {text, at: Vector2 or null}, or {} if there is nothing on. An offer waiting to be taken up is
## an objective too (go and talk to whoever has it).
func objective() -> Dictionary:
	for id in state:
		if state[id] == "offered" and giver != null:
			var offer: Dictionary = QuestBook.quest(id).offer
			return {"text": offer.objective, "at": _nearest(offer.giver).pos}
	var id := active()
	if id == "":
		return {}
	for o in QuestBook.quest(id).objectives:
		if not done(o.key):
			return {"text": o.text, "at": _place(o.get("at", ""))}
	return {}


## The quests the hero knows of, for the log: [{title, status ("active", "offered" or "done"), steps: [{text, done}]}], what
## is on now first. A quest shows the steps done and the one in hand, not what comes after.
func journal() -> Array:
	var out: Array = []
	for status in ["active", "offered", "done"]:
		for id in state:
			if state[id] != status:
				continue
			var quest := QuestBook.quest(id)
			var steps: Array = []
			if status == "offered":
				steps.append({"text": quest.offer.objective, "done": false})
			else:
				for o in quest.objectives:
					var met: bool = status == "done" or done(o.key)
					steps.append({"text": o.text, "done": met})
					if not met:
						break
			out.append({"title": quest.title, "status": status, "steps": steps})
	return out


## Of group `name`, whoever is nearest the hero (the giver if there is no hero).
func _nearest(name: String) -> Drone:
	var best: Drone = giver
	var bd := INF
	for d in group(name):
		var dist := d.pos.distance_to(_w.player.pos) if _w.player != null else 0.0
		if dist < bd:
			bd = dist
			best = d
	return best


## Where an objective points ("cast R", "home V", "vehicle V"), or null.
func _place(at: String) -> Variant:
	var kind := at.get_slice(" ", 0)
	var name := at.substr(kind.length() + 1)
	if kind == "cast":
		var thing = _w.cast.get(name)
		return thing.pos if thing != null else null
	var v: Vehicle = _w.transit.vehicle(name) if _w.transit != null and name != "" else null
	if v == null:
		return null
	return v.home if kind == "home" else v.pos
