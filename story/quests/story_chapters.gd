## The story's chapters, in order. Each is a part of the story with its own way of beginning (what the hero has, where they wake),
## its own guide (QuestShelf's format, written in a file of its own) and its own end, which is the next chapter's beginning. A
## story world records the chapter it begins at (WorldStore): "Begin story" in the menu starts the first.
##
##   1 Getting by           a hauler from nothing, up Kaiserstraße: the economy through the hands (ChapterGettingBy)
##   2 Settling the station district   the helicopter crash, the money gun, the tent city funded (QuestBook.tutorial)
##   3 A letter for the bank           (QuestBook, checkpoint "chapter-letter")
##   4 The bank's gate                 (QuestBook, checkpoint "chapter-bank")
class_name StoryChapters
extends RefCounted

const GETTING_BY := 1
const SETTLING := 2
const FIRST := GETTING_BY

const TITLES := {
	GETTING_BY: "Getting by",
	SETTLING: "Settling the station district",
}


## Is the hero with nothing in this chapter (no money, no gun, a heel of bread)?
static func from_nothing(chapter: int) -> bool:
	return chapter == GETTING_BY


## What the hero starts the chapter with: {cash, kit, gun}.
static func hero(chapter: int) -> Dictionary:
	if chapter == GETTING_BY:
		return {"cash": ChapterGettingBy.CASH, "kit": ChapterGettingBy.KIT, "gun": false}
	return {"cash": 25.0, "kit": Commerce.START_KIT, "gun": true}  # (the gun itself comes by the crash's pickup, unless skipped)


## Does the chapter open with the helicopter crash (the story's intro, IntroController)?
static func opens_with_the_crash(chapter: int) -> bool:
	return chapter >= SETTLING
