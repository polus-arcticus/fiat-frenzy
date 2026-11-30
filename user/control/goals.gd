## Objectives as a list of goals checked against the model: the story's tutorial (Tutorial) and a tile's (LandingObjectives)
## are each one. A goal has a title, the line to show, an optional place to point the beacon at, a test that says it's done, a
## note saying what the player just did, the goals that must be done before it opens (`after`), and what must be there for it
## to open at all (`ready`: a stand whose keeper has not come yet has nothing to fund). Goals with nothing in the way are open
## together. A goal called "loop" closes a list: it is shown once reached, and never done. Nothing here changes the world: it
## only watches, so it needs no nodes and is tested headless like any other system.
class_name Goals
extends Objectives

var goals: Array[Dictionary] = []
## How many goals are done.
var index := 0
## What the player has just done, in words, waiting for the HUD to show it (see take_news).
var news: Array[String] = []
## What the quest log calls the list.
var title := ""

var _player := Vector2.ZERO


## Adds a goal and returns its number. `after` lists the numbers of the goals that must be done first (-1: none); `ready`, if
## given, must say true as well. `text` is a line, or a Callable that gives one as things stand now; `done` may take the
## player's position.
func _goal(id: String, called: String, text: Variant, marker: Callable, done: Callable, note := "", after := [], ready := Callable()) -> int:
	var needs: Array[int] = []
	for a in after:
		if int(a) >= 0:
			needs.append(int(a))
	goals.append({"id": id, "title": called, "text": text, "marker": marker, "done": done, "note": note, "after": needs, "finished": false, "ready": ready})
	return goals.size() - 1


## The goals that can be worked on now: not done, and everything they wait for is.
func open_goals() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for g in goals:
		if g.finished:
			continue
		var ready: bool = not g.ready.is_valid() or g.ready.call()
		for a in g.after:
			if not goals[a].finished:
				ready = false
		if ready:
			out.append(g)
	return out


func _line(g: Dictionary) -> String:
	var t: Variant = g.text
	return t.call() if t is Callable else t  # some goals show live numbers


## What to show: the main goal in full, and the others open beside it by name.
func text() -> String:
	var open := open_goals()
	if open.is_empty():
		return ""
	var out := "%d/%d  %s" % [index + 1, goals.size(), _line(open[0])]
	if open.size() > 1:
		var also: Array[String] = []
		for g in open.slice(1):
			also.append(g.title)
		out += "\n\nAlso open: " + "  ·  ".join(also)
	return out


## The list for the quest log, in the shape of a quest's entry (Quests.journal): the goals done, by name, and those open now,
## in full. The closing goal is never done, and doesn't count.
func journal() -> Dictionary:
	var steps: Array = []
	for g in goals:
		if g.finished:
			steps.append({"text": g.title, "done": true})
	for g in open_goals():
		if g.id != "loop":
			steps.append({"text": "%s. %s" % [g.title, _line(g)], "done": false})
	var over := goals.all(func(g): return g.finished or g.id == "loop")
	return {"title": title, "status": "done" if over else "active", "steps": steps}


## The place to point the beacon at: of the open goals that have one, the nearest to the player. Or null.
func marker() -> Variant:
	var best: Variant = null
	var bd := INF
	for g in open_goals():
		var m: Variant = g.marker.call()
		if m == null:
			continue
		var dist: float = _player.distance_to(m)
		if dist < bd:
			bd = dist
			best = m
	return best


## Notes any goals that are now done. `player` is the player's position on the ground plane.
func update(player: Vector2) -> void:
	_player = player
	var changed := true
	while changed:
		changed = false
		for g in open_goals():
			if g.id == "loop":
				continue
			var done: bool = g.done.call(player) if g.done.get_argument_count() > 0 else g.done.call()
			if done:
				g.finished = true
				index += 1
				changed = true
				if g.note != "":
					news.append("Done: %s. %s" % [g.title, g.note])


## What the player has just done, for the HUD to say; empties the list.
func take_news() -> Array[String]:
	var out := news.duplicate()
	news.clear()
	return out
