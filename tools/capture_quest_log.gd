## Windowed screenshots of the quest log (J) and the pause menu: the log with only the tutorial, with the letter quest part
## way through (and a chapter to go back to), and the pause menu that leads to it.
##   godot --path . --script tools/capture_quest_log.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	w.player.make_needless()
	game.quest_log.open()
	await _shot("1_before_any_quest", 20)
	game.quest_log.close()
	w.quests.state[QuestBook.LETTER] = "active"
	w.player.carry.add("letter", 1)
	for flag in ["rode_tram", "repaired"]:
		w.quests.set_flag(flag)
	w.sage.tell(Stories.FIRST)
	game.quest_log.open()
	await _shot("2_the_letter", 20)
	game.quest_log.close()
	game.pause.open()
	await _shot("3_pause_menu", 20)
	quit()
