## The quests a world has, as data, and what whoever wrote them adds to the words quests are written in. Each world has its
## own (Quests.book), filled as it is built: a tile with its town's guide (TownQuest), the story with its book (QuestBook).
## Not saved: built again with the world.
##
## **A quest** is an entry; all its parts are optional but the title and the objectives:
##   offer       {when, giver (a group), titled (what its people are then called), news, objective (the line while it waits)}
##   on_accept   effects
##   objectives  in order: [{key, text, at}], and more (below)
##   talks       [{who (speakers), when, read: a key of lines the hero reads through, then `do` runs; or say: a key of one line
##                said aloud; prompt: instead of "Q   talk to ..."}]: for a speaker, the first rule that holds, over all quests
##   rides       [{id, when, vehicle, prompt, to (a stop's name; else its next), flag (set on arrival), walk, off,
##                says: [setting off, arriving], or says_by_stop: {stop: [setting off, arriving]}}]
##   watch       [{when, do}]: run each tick while the quest is active
##   on          [{event, when, do}]: run when something happens (Quests.happened)
##   next        {quest, when}: started when this one is finished
##   smoke       {vehicle, when}: it smokes while these hold
##   chapters    {save slot: when}: where a checkpoint is written
##   guide       true: on from the start and never offered or finished (the tutorial; a town's way up). What a story quest
##               says takes the objective line first.
##   town        (role) -> who in the quest's town follows it, or null: what the words about a town ask ("tent" is the keeper
##               of its tent city)
##   essentials  the needs a town is told it can't do without ({next})
##
## **An objective** is done when the flag `key` is (a ride's, a talk's effect), or, with `done` conditions, once those hold (it
## is then flagged "quest/key" and stays done). In a quest one is in hand at a time, the first not done. A guide's are open
## together wherever nothing is in the way: not done, those of `after` done (keys; without it, the one before), and `ready`
## conditions holding.
##   title   what it is called, where it is listed by name; `note` is then said when it is done
##   text    the line to show: a String, or [{when, text}] of which the first that holds. It may hold {words} (Quests.fill)
##   at      where the beacon points: "cast R", "home V" (a vehicle's own stop), "vehicle V", "role R", "player", "needy",
##           "unfed", or ""
##   closing true: the last line of a guide, shown once reached and never done
##
## **Conditions** are strings, all of a list must hold; "!" turns one round, " | " between two means either (Quests.holds):
##   offered Q / active Q / finished Q    a quest's state; known Q: it has one
##   done F          flag F is set (or what `derived` says it stands for)
##   has I           the hero carries item I
##   zone Z          the hero is in zone Z
##   running G       every business in the town of group G (people by their look) is working
##   fed G           everyone of group G has had a meal since they were hungry
##   gun             the hero has the money gun
##   income N        the hero's stakes have paid N dollars
## and, of the quest's town:
##   who R           somebody follows the role R
##   near R N        the hero is within N metres of them
##   grown           somebody has come besides the keeper
##   covered NEED    somebody sees to NEED, or is on the way to (Workers.NEEDS)
##   arrived         nobody is still on the way to a tent
##   working R       R's business is open
##   stake R F       the hero owns more than the fraction F of it
##   level R N       it has reached level N
##   full R          there is nothing left of it to buy
##   sold N          the town has bought food or drink N times
## **Effects** are strings too (Quests.run): accept Q, finish Q, set F, take I, give I, open taxi (the service starts: Taxis),
## news TEXT (a line in the feed).
class_name QuestShelf
extends RefCounted

var entries := {}  # id -> entry, in the order their rules are tried
var speakers := {}  # who a talk rule can name -> {called (what the prompt says), group (anyone with that look)}
var derived := {}  # flags that are not set by anything: flag -> the condition it stands for
var guests := ""  # the group (people by their look) whose meals are counted
## A condition's verb the shelf adds to the ones above -> (the rest of it) -> whether it holds.
var words := {}
## (name) -> the person or thing so called ("cast R", and a speaker who isn't a group), or null.
var people := func(_name: String) -> Variant: return null


func add(id: String, entry: Dictionary) -> void:
	entries[id] = entry


func remove(id: String) -> void:
	entries.erase(id)


func quest(id: String) -> Dictionary:
	return entries.get(id, {})


## Every quest's id, in the order their rules are tried.
func ids() -> Array:
	return entries.keys()


## Every row of `part` ("talks", "rides", ...) over all quests, each with its quest's id as "quest".
func rows(part: String) -> Array:
	var out: Array = []
	for id in entries:
		for r in entries[id].get(part, []):
			var row: Dictionary = r.duplicate()
			row["quest"] = id
			out.append(row)
	return out
