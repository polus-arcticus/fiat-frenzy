## The story as most tests need it: the same tiles, towns and cast, but bins littered over its four towns' tiles only (the
## other tiles' six thousand are most of what building the story, and ticking it, costs). For what is about the whole map,
## Fixtures.full_story.
class_name LeanStory
extends Scenario


func _litter(w: World, place: Dictionary, taken: Array) -> void:
	if place.key in [StoryGround.HOME_TILE, ECB_ZONE, FARM_ZONE, HARBOUR_ZONE]:
		super(w, place, taken)
