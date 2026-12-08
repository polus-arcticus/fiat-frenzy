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
const LEAST_LEFT := 0.3

const TITLES := {
	GETTING_BY: "Getting by",
	SETTLING: "Settling the station district",
}


## Is the hero with nothing in this chapter (no money, no gun, a heel of bread)?
static func from_nothing(chapter: int) -> bool:
	return chapter == GETTING_BY


## The chapter a story world is built at: a save's own, where one is being loaded (a chapter 1 save stays one after the world has
## moved on), else the world's record's. A world with neither began at the crash, as they all did.
static func of(spec: Dictionary, saved: Dictionary) -> int:
	return int(saved.get("chapter", spec.get("chapter", SETTLING)))


## All the hero takes with them from one chapter into the next: their money, bag, what they wear and ride, how fed, watered and
## warm they are, and what they have hauled and bought.
static func pack(w: World) -> Dictionary:
	var p := w.player
	return {"cash": w.ledger.player_cash, "bag": p.carry.counts.duplicate(), "gear": p.gear.counts.duplicate(), "bars": p.bars.duplicate(),
		"hauled": p.hauled.duplicate(), "bought": p.bought.duplicate(), "supplied": p.supplied.duplicate()}


## The rest of a pack, for a hero just made with its cash and bag (World.add_player, which accounts for the money). Nobody
## steps out of the crash about to drop: a need all but empty is brought up to LEAST_LEFT.
static func unpack(w: World, packed: Dictionary) -> void:
	var p := w.player
	for item in packed.gear:
		p.gear.add(item, packed.gear[item])
	for need in packed.bars:
		p.bars[need] = maxf(packed.bars[need], LEAST_LEFT)
	p.hauled = packed.hauled.duplicate()
	p.bought = packed.bought.duplicate()
	p.supplied = packed.supplied.duplicate()


## What the hero starts the chapter with: {cash, kit, gun}.
static func hero(chapter: int) -> Dictionary:
	if chapter == GETTING_BY:
		return {"cash": ChapterGettingBy.CASH, "kit": ChapterGettingBy.KIT, "gun": false}
	return {"cash": 25.0, "kit": Commerce.START_KIT, "gun": true}  # (the gun itself comes by the crash's pickup, unless skipped)


## Does the chapter open with the helicopter crash (the story's intro, IntroController)?
static func opens_with_the_crash(chapter: int) -> bool:
	return chapter >= SETTLING
