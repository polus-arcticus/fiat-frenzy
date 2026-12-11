## Quests: who has which quest and how far it has got. The quests themselves are data (the world's QuestShelf, which says
## how they are written), and this is what reads them: it answers their conditions, runs their effects, and says what to do
## next. `state` maps a quest id to "offered", "active" or "done" (a guide has none: it is on from the start), and `flags`
## are things that happened that a quest cares about (the tram ride; a guide's objectives done). It names no quest. It watches
## the world and changes it only as a quest's effects say (the letter handed over).
class_name Quests
extends RefCounted

const DERIVED := ["book", "_news", "_at", "_words"]  # what a save leaves out: the shelf, and caches (Snapshot)

const FED := 0.8     # someone is "well fed" with hunger at least this high...
const HUNGRY := 0.5  # ...after having been hungry (below this): it counts the first time one has had a proper meal

var state := {}
var flags := {}
var giver: Drone = null  # who offered the quest now waiting
var fed := {}            # uid -> true once they have been hungry and then eaten
var _was_hungry := {}
var book := QuestShelf.new()  # the quests there are (not saved: built again with the world)

var _w: World
var _news: Array[String] = []  # what the player has just done, waiting to be said (take_news)
var _at := Vector2.ZERO        # where the hero stands (watch)
var _words := RegEx.create_from_string("\\{([a-z]+)(?: ([a-z_0-9]+))?\\}")


func _init(world: World) -> void:
	_w = world


## The people of group `name`: everyone with that look.
func group(name: String) -> Array[Drone]:
	var out: Array[Drone] = []
	for d in _w.drones:
		if d.look == name:
			out.append(d)
	return out


## The group whose meals are counted (the shelf's `guests`).
func guests() -> Array[Drone]:
	return group(book.guests) if book.guests != "" else ([] as Array[Drone])


## Is `d` one of them?
func is_guest(d: Drone) -> bool:
	return d != null and book.guests != "" and d.look == book.guests


## How many of them have had a meal since they were hungry.
func fed_count() -> int:
	return fed.size()


# --- conditions and effects -------------------------------------------------------------------------------------------

## Does `cond` hold? (The words are listed in QuestShelf.) `id` is the quest asking, for the words about its town.
func holds(cond: String, id := "") -> bool:
	if " | " in cond:
		return Array(cond.split(" | ")).any(func(c): return holds(c, id))
	if cond.begins_with("!"):
		return not holds(cond.substr(1), id)
	var verb := cond.get_slice(" ", 0)
	var arg := cond.substr(verb.length() + 1)
	var role := arg.get_slice(" ", 0)
	var amount := arg.get_slice(" ", 1).to_float()
	match verb:
		"offered", "active":
			return state.get(arg, "") == verb
		"finished":
			return state.get(arg, "") == "done"
		"known":
			return state.has(arg)
		"done":
			return done(arg)
		"has":
			return _w.player != null and _w.player.carry.count(arg) > 0
		"zone":
			return _w.player != null and _w.player.zone == arg
		"running":
			var these := group(arg)
			return not these.is_empty() and _w.zones.machines_in(these[0].zone).all(func(m): return m.working)  # (their own town's)
		"fed":
			var them := group(arg)
			return not them.is_empty() and them.all(func(d): return fed.has(d.uid))
		"gun":
			return _w.gun_owned
		"income":
			return _w.ledger.stake_income >= arg.to_float()
		"who":
			return _who(id, role) != null
		"near":
			var near := _who(id, role)
			return near != null and _at.distance_to(near.pos) <= amount
		"grown":
			return _city(id) != null and _w.lodging.housed(_city(id)).size() > 1
		"covered":
			return _city(id) != null and not arg in _w.lodging.missing(_city(id))
		"arrived":
			return _city(id) != null and _city(id).residence.queue.is_empty()
		"working":
			return _stand(id, role) != null and _stand(id, role).working
		"stake":
			return _stake(id, role) > amount
		"level":
			return _stand(id, role) != null and _stand(id, role).level >= int(amount)
		"full":
			return _stand(id, role) != null and _stand(id, role).investable() <= 0.0
		"sold":
			return _sold(id) >= int(arg)
	if book.words.has(verb):
		return book.words[verb].call(arg)
	push_error("a quest asks something unknown: %s" % cond)
	return false


func all(conditions: Array, id := "") -> bool:
	return conditions.all(func(c): return holds(c, id))


## Runs a quest's effects, in order. (The words are listed in QuestShelf.)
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
	if _w.player != null:
		watch(_w.player.pos)  # (the objectives the hero's whereabouts finish are the model's to note, with no screen drawing them)
	for d in guests():
		if d.bars.hunger < HUNGRY:
			_was_hungry[d.uid] = true
		elif d.bars.hunger >= FED and _was_hungry.has(d.uid) and not fed.has(d.uid):
			fed[d.uid] = true
			_w.events.append("%s has had a proper meal (%d of %d %ss fed)." % [d.label if d.label != "" else "A " + book.guests, fed.size(), guests().size(), book.guests])
	for row in book.rows("watch"):
		if state.get(row.quest, "") == "active" and all(row.when, row.quest):
			run(row.do)
	for id in book.ids():
		var offer: Dictionary = book.quest(id).get("offer", {})
		if not offer.is_empty() and not state.has(id) and all(offer.when, id):
			_offer(id, offer)


## Notes the objectives with `done` conditions that now hold, in the guides and the quests on. `at` is where the hero stands.
## For whoever plays, each frame: it is what they are shown, and nothing in the world goes by it.
func watch(at: Vector2) -> void:
	_at = at
	for id in book.ids():
		var quest := book.quest(id)
		if not (quest.get("guide", false) or state.get(id, "") == "active"):
			continue
		var changed := true
		while changed:
			changed = false
			for o in open(id):
				if o.has("done") and all(o.done, id):
					flags[_flag(id, o)] = true
					changed = true
					if o.get("note", "") != "":
						_news.append("Done: %s. %s" % [o.title, o.note])


## What the player has just done, in words, once each.
func take_news() -> Array[String]:
	var out := _news.duplicate()
	_news.clear()
	return out


## The objectives of `id` that can be worked on now: in a guide, every one not done with nothing in its way; in a quest, the
## first not done.
func open(id: String) -> Array:
	var quest := book.quest(id)
	var objectives: Array = quest.get("objectives", [])
	if not quest.get("guide", false):
		for o in objectives:
			if not _is_done(id, o):
				return [o]
		return []
	var out: Array = []
	for i in objectives.size():
		var o: Dictionary = objectives[i]
		if _is_done(id, o):
			continue
		var after: Array = o.get("after", [] if i == 0 else [objectives[i - 1].key])
		var waiting := after.any(func(key): return not _is_done(id, objectives.filter(func(p): return p.key == key)[0]))
		if not waiting and all(o.get("ready", []), id):
			out.append(o)
	return out


## How many objectives of `id` are done.
func finished(id: String) -> int:
	return book.quest(id).get("objectives", []).filter(func(o): return _is_done(id, o)).size()


# The flag that says an objective is done.
func _flag(id: String, o: Dictionary) -> String:
	return "%s/%s" % [id, o.key] if o.has("done") else str(o.key)


func _is_done(id: String, o: Dictionary) -> bool:
	return done(_flag(id, o))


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
	run(book.quest(id).get("on_accept", []))
	return true


func _start(id: String) -> void:
	state[id] = "active"
	_w.events.append("Quest: %s" % book.quest(id).title)


## Finishes an active quest, and starts the one that follows it, if the town has what that needs.
func finish(id: String) -> void:
	if state.get(id, "") != "active":
		return
	state[id] = "done"
	_w.events.append("Quest complete: %s" % book.quest(id).title)
	var next: Dictionary = book.quest(id).get("next", {})
	if not next.is_empty() and all(next.when, id):
		_start(next.quest)


## Something happened that a quest may be waiting for ("farewell sage"). Returns whether one was.
func happened(event: String) -> bool:
	for row in book.rows("on"):
		if row.event == event and all(row.when, row.quest):
			run(row.do)
			return true
	return false


# --- talking ----------------------------------------------------------------------------------------------------------

## Which of the shelf's speakers `d` is, or "".
func speaker_of(d: Drone) -> String:
	if d == null:
		return ""
	for who in book.speakers:
		if (d.look == who) if book.speakers[who].get("group", false) else (book.people.call(who) == d):
			return who
	return ""


## What `who` (a speaker) has to say now: the first talk rule that holds, or {} if nothing.
func talk_rule(who: String) -> Dictionary:
	for row in book.rows("talks"):
		if row.who == who and all(row.when, row.quest):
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
	return holds(book.derived[key]) if book.derived.has(key) else flags.get(key, false)


## The quest being followed, or "".
func active() -> String:
	for id in state:
		if state[id] == "active":
			return id
	return ""


## The checkpoint the story is at (a save slot), or "".
func chapter() -> String:
	for id in book.ids():
		var chapters: Dictionary = book.quest(id).get("chapters", {})
		for slot in chapters:
			if all(chapters[slot], id):
				return slot
	return ""


## What to do now: {text, at: Vector2 or null}, or {} if there is nothing on. An offer waiting to be taken up comes first (go
## and talk to whoever has it), then the quest on, then a guide: its first open objective in full, the others open beside it
## by name, and the beacon on the nearest of them.
func objective() -> Dictionary:
	for id in state:
		if state[id] == "offered" and giver != null:
			var offer: Dictionary = book.quest(id).offer
			return {"text": offer.objective, "at": _nearest(offer.giver).pos}
	var id := active()
	if id != "":
		for o in open(id):
			return {"text": _line(id, o), "at": _place(id, o.get("at", ""))}
	for guide in _guides():
		var these := open(guide)
		if these.is_empty():
			continue
		var text := "%d/%d  %s" % [finished(guide) + 1, book.quest(guide).objectives.size(), _line(guide, these[0])]
		if these.size() > 1:
			text += "\n\nAlso open: " + "  ·  ".join(these.slice(1).map(func(o): return o.title))
		var best: Variant = null
		for o in these:
			var m: Variant = _place(guide, o.get("at", ""))
			if m != null and (best == null or _at.distance_to(m) < _at.distance_to(best)):
				best = m
		return {"text": text, "at": best}
	return {}


## The quests the hero knows of, for the log: [{title, status ("active", "offered" or "done"), steps: [{text, done}], guide}],
## what is on now first, the guides last. A quest shows the steps done and the one in hand, not what comes after; a guide the
## ones done, by name, and those open now, in full (never its closing line).
func journal() -> Array:
	var out: Array = []
	for status in ["active", "offered", "done"]:
		for id in state:
			if state[id] != status:
				continue
			var quest := book.quest(id)
			var steps: Array = []
			if status == "offered":
				steps.append({"text": quest.offer.objective, "done": false})
			else:
				for o in quest.objectives:
					var met: bool = status == "done" or _is_done(id, o)
					steps.append({"text": _line(id, o), "done": met})
					if not met:
						break
			out.append({"title": quest.title, "status": status, "steps": steps, "guide": false})
	for id in _guides():
		var quest := book.quest(id)
		var steps: Array = []
		for o in quest.objectives:
			if _is_done(id, o):
				steps.append({"text": o.title, "done": true})
		for o in open(id):
			if not o.get("closing", false):
				steps.append({"text": "%s. %s" % [o.title, _line(id, o)], "done": false})
		var over: bool = quest.objectives.all(func(o): return o.get("closing", false) or _is_done(id, o))
		out.append({"title": quest.title, "status": "done" if over else "active", "steps": steps, "guide": true})
	return out


func _guides() -> Array:
	return book.ids().filter(func(id): return book.quest(id).get("guide", false))


# --- what a quest says ------------------------------------------------------------------------------------------------

# An objective's line as things stand: the first of its texts that holds, its {words} filled.
func _line(id: String, o: Dictionary) -> String:
	var text: Variant = o.text
	if text is Array:
		var which: Array = text.filter(func(t): return all(t.get("when", []), id))
		text = which[0].text if not which.is_empty() else ""
	return fill(id, text)


## `text` with its {words} said as things stand in the town of the quest `id`:
##   {price}       what a tent costs
##   {short}       what to do if the hero hasn't that much
##   {next}        what the town still can't do without (the quest's `essentials`), and whom to choose next
##   {sold N}      the sales to the town's own people, at most N
##   {fed}         how many of the guests have had a meal, of {guests}
##   {room R}      what can still be put into R's business
##   {step R}      what R's business's next level is waiting on
func fill(id: String, text: String) -> String:
	var out := ""
	var from := 0
	for m in _words.search_all(text):
		out += text.substr(from, m.get_start() - from) + _word(id, m.get_string(1), m.get_string(2))
		from = m.get_end()
	return out + text.substr(from)


func _word(id: String, word: String, arg: String) -> String:
	match word:
		"price":
			return str(int(_w.lodging.next_tent_cost(_city(id))))
		"short":
			return " Short of cash: spray bills at the ground and walk over them." if _w.ledger.player_cash < int(_w.lodging.next_tent_cost(_city(id))) else ""
		"next":
			var city := _city(id)
			var next := _w.lodging.next_default(city) if city != null else ""
			if next == "":
				return ""
			var essentials: Array = book.quest(id).get("essentials", Workers.NEEDS)
			var unmet := _w.lodging.missing(city).filter(func(need): return need in essentials)
			var row := Workers.row(next)
			return " It can't do without %s. Try the %s next: %s." % [", ".join(unmet), str(row.title).to_lower(), row.brings]
		"sold":
			return str(mini(_sold(id), int(arg)))
		"fed":
			return str(fed_count())
		"guests":
			return str(guests().size())
		"room":
			return str(int(_stand(id, arg).investable()) if _stand(id, arg) != null else 0)
		"step":
			var owner := _who(id, arg)
			return LevelText.next_step(_w, owner) if owner != null else ""
	push_error("a quest says something unknown: {%s}" % word)
	return ""


# --- a quest's town ---------------------------------------------------------------------------------------------------

# Who in the town of the quest `id` follows `role`, or null.
func _who(id: String, role: String) -> Drone:
	var town: Variant = book.quest(id).get("town")
	return town.call(role) if town != null else null


# The business `role` runs there, or null.
func _stand(id: String, role: String) -> Machine:
	var d := _who(id, role)
	return _w.machine_of(d) if d != null else null


# The town's tent city: its keeper's.
func _city(id: String) -> Machine:
	return _stand(id, "tent")


# The hero's share of `role`'s business (0 with none).
func _stake(id: String, role: String) -> float:
	var m := _stand(id, role)
	return m.equity.share(_w.ledger.local) if m != null else 0.0


# Sales of food and drink (at whatever level) in the town to its own people: what a passerby buys on the way through feeds
# nobody here.
func _sold(id: String) -> int:
	var city := _city(id)
	if city == null:
		return 0
	var n := 0
	for m in _w.zones.machines_in(city.zone):
		if Catalog.class_of(m.item) in ["food", "drink"]:
			n += m.sold_total
	return n - int(_w.passersby.sales_by_zone.get(city.zone, 0))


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


# Where an objective points (QuestShelf: "at"), or null.
func _place(id: String, at: String) -> Variant:
	var kind := at.get_slice(" ", 0)
	var name := at.substr(kind.length() + 1)
	match kind:
		"cast":
			var thing: Variant = book.people.call(name)
			return thing.pos if thing != null else null
		"role":
			var d := _who(id, name)
			return d.pos if d != null else null
		"player":
			return _w.player.pos
		"needy":  # whoever of the town is shortest of money: someone to gift so they can buy
			var city := _city(id)
			var short: Drone = null
			for d in (_w.lodging.housed(city) if city != null else []):
				if d.wallet < Drone.RESERVE and (short == null or d.wallet < short.wallet):
					short = d
			return short.pos if short != null else null
		"unfed":  # the guest nearest the hero who has not had a meal
			var best: Variant = null
			for d in guests():
				if not fed.has(d.uid) and (best == null or _at.distance_to(d.pos) < _at.distance_to(best)):
					best = d.pos
			return best
	var v: Vehicle = _w.transit.vehicle(name) if _w.transit != null and name != "" else null
	if v == null:
		return null
	return v.home if kind == "home" else v.pos
