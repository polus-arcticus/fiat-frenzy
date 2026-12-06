## Windowed screenshots of an upgrade: the first market's lemonade stand and bakery at level 2, glowing; the upgrade screen for
## each (UpgradeScreen); then the lemonade stand's own screen with its switch.
##   godot --path . --script tools/capture_upgrade.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	var bakery: Machine = w.machine_of(game.scenario.cast.bakery)
	var lemonade: Machine = w.machine_of(game.scenario.cast.lemonade)
	for m in [bakery, lemonade]:
		m.working = true
		m.rank.level = 2
		m.rank.ordered_to = 2
		m.refit()
	_stand(lemonade.pos + lemonade.front * 7.0, lemonade.pos, 1.2)
	await _shot("0_glowing", 60)
	game.upgrades.talk(game.scenario.cast.lemonade)
	await _shot("1_first_choice", 20)
	(game.upgrades.screen.find_child("Take_leaner_%s" % lemonade.item, true, false) as Button).pressed.emit()
	game.upgrades.talk(game.scenario.cast.bakery)
	await _shot("2_second_choice", 20)
	(game.upgrades.screen.find_child("Take_open_grain_bread", true, false) as Button).pressed.emit()
	await _frames(5)
	_stand(lemonade.pos + lemonade.front * 2.5, lemonade.pos, 1.0)
	game.interaction.open(lemonade)
	await _shot("3_the_shop_after", 20)
	quit(0)
