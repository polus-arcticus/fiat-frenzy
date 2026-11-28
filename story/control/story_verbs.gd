## CONTROLLER. What the hero can say to the story's people (Q): Mr. Nobody, and whoever the quests give something to say
## (QuestBook.SPEAKERS). Each is a verb added to the hero's InteractionController (its prompt is empty when it does not
## apply), and saying it asks the game to start that conversation (`talk_requested`).
class_name StoryVerbs
extends RefCounted

var world: World
var ic: InteractionController


## Adds the story's talks to `interaction`.
func setup(w: World, interaction: InteractionController) -> StoryVerbs:
	world = w
	ic = interaction
	ic.add_verb("chat",
		func() -> String: return "Q   talk to Mr. Nobody" if aimed_sage() else "",
		func(): ic.talk_requested.emit(world.cast.sage))
	for who in QuestBook.SPEAKERS:
		ic.add_verb("chat", prompt_for.bind(who), func(): ic.talk_requested.emit(aimed(who)))
	return self


func _near(d: Drone) -> bool:
	return ic.player.ground_pos().distance_to(d.pos) <= Sage.TALK_RANGE


## Is the crosshair on Mr. Nobody, and is the hero near enough to talk to him?
func aimed_sage() -> bool:
	return world.cast.sage != null and world.sage.met and world.sage.in_talking_range() and ic.aim.person() == world.cast.sage


## Speaker `who` ("banker", "doorman", ...), if the crosshair is on one, close by, and they have something to say.
func aimed(who: String) -> Drone:
	var d := ic.aim.person()
	if d == null or world.quests.speaker_of(d) != who or not _near(d) or world.quests.talk_rule(who).is_empty():
		return null
	return d


## What Q offers at them, or "".
func prompt_for(who: String) -> String:
	if aimed(who) == null:
		return ""
	return world.quests.talk_rule(who).get("prompt", "Q   talk to %s" % QuestBook.SPEAKERS[who].called)
