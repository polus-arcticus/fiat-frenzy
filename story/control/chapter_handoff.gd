## CONTROLLER. Chapter 1's end, and chapter 2's beginning. Once its last lesson is done the hero has a moment to read it, hears
## rotors over the station, and the screen goes dark; the world's record moves on to chapter 2 and the game is built again from
## it: the town wrecked and broke as that chapter finds it, and its opening, the
## helicopter coming down (IntroController). The hero goes on as they were, with all they had (StoryChapters.pack); what they
## had is saved first, so quitting during the crash loses nothing. A save made in chapter 1 still loads as one
## (StoryChapters.of), and plays this again.
class_name ChapterHandoff
extends Node

signal turned  # chapter 1 is over: the game is about to be built again

const LAST := "walk"     # the lesson that ends the chapter
const READ := 5.0        # seconds to read what it said
const ROTORS := 3.0      # the rotors, before the screen goes
const DARK := 1.5        # and the fade

var game: Node  # the game controller
## Build the next chapter when this one is over (false for what makes the game itself and would be left with two of it: tests).
var leaves := true

var _begun := false


func setup(g: Node) -> ChapterHandoff:
	game = g
	name = "ChapterHandoff"
	return self


func _process(_delta: float) -> void:
	if _begun or not game.world.quests.done(QuestBook.TUTORIAL + "/" + LAST):
		return
	if game.saves.can_save() and game.player.controls_enabled and game.screens.depth() == 0:  # (not mid-ride, passed out or reading)
		_begun = true
		_turn()


func _turn() -> void:
	await get_tree().create_timer(READ).timeout
	game.hud.show_caption("Rotors. Something is coming in over the station, and it is coming in wrong.", ROTORS + DARK)
	game.player.shake(0.3)
	await get_tree().create_timer(ROTORS).timeout
	if game.saves.can_save():
		game.saves.save(SaveStore.AUTOSAVE)  # (loaded again, it plays this again, with the same things)
	game.player.controls_enabled = false
	var layer := CanvasLayer.new()
	layer.layer = 50
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	add_child(layer)
	var fade := create_tween()
	fade.tween_property(black, "color:a", 1.0, DARK)
	await fade.finished
	if not game.record.is_empty():
		game.record["chapter"] = StoryChapters.SETTLING
	Launch.carried = StoryChapters.pack(game.world)
	Launch.handed_on = true
	turned.emit()
	if leaves:
		Launch.skip_intro = false
		Launch.begin(get_tree(), game.record, "")  # (which writes the record)
