## Scene suite section: The bars over heads and in the HUD.
## Runs in order with the others (tests/smoke_scene.gd), on the same game, so it starts from where the last left off.
extends SceneSection


func run() -> void:
	var w: World = game.world
	# bars above heads and in the HUD
	var drone_views := game.get_children().filter(func(c): return c is DroneView)
	var dv: DroneView = drone_views[4]
	check(dv.get_node("Bars").get_child_count() == 21 and dv._bars._fills.size() == 5, "each NPC has bars floating over its head: money, the share of their business you own, hunger, thirst, warmth, a dark strip over the money for its marks and a red one over hunger for its levels, each with a pale border and a backing")
	var drifter0: Drone = w.drones[4]
	drifter0.bars.hunger = 0.4
	for i in 3:
		await tree.process_frame
	check(absf(dv._bars._fills.hunger.scale.x - 0.4) < 0.02, "and they show the level (hunger about 40%)")
	check(absf(game.hud.player_panel.bars.hunger.value - w.player.bars.hunger * 100.0) < 1.0, "the HUD shows the player's own bars")
	drifter0.bars.hunger = 1.25
	for i in 3:
		await tree.process_frame
	check(absf(dv._bars._fills.hunger.scale.x - 0.25) < 0.02 and is_equal_approx(dv._bars._stacks.hunger.scale.x, 1.0 / 3.0), "past the first level the bar starts again and the red strip is a third full")
	check(is_equal_approx(dv._bars._fills.money.scale.x, maxf(0.001, Wealth.progress(drifter0.wallet))), "the green bar shows how much money they have")
	var their_money: float = drifter0.wallet
	drifter0.wallet = 0.0
	for i in 2:
		await tree.process_frame
	check(dv._bars._fills.money.scale.x <= 0.0011 and dv._bars._tier.scale.x <= 0.0011, "someone who is broke has an empty money bar and no dark notches: you can see it from across the street")
	drifter0.wallet = 250.0
	for i in 2:
		await tree.process_frame
	var money := w.levels.money_bar(drifter0)
	check(is_equal_approx(dv._bars._tier.scale.x, maxf(0.001, float(money.tier) / float(Wealth.MAX_TIER))) and is_equal_approx(dv._bars._fills.money.scale.x, maxf(0.001, float(money.progress))), "and at $250 the bar and its strip are what the model says")
	drifter0.wallet = their_money  # (put back: money is conserved, and later checks count it)
	check(absf(game.hud.player_panel.bars.money.value - Wealth.progress(w.ledger.player_cash) * 100.0) < 1.0, "and the HUD has a money bar for the player too")
	var someone: Drone = w.drones.filter(func(d): return w.levels.business_of(d).is_empty())[0]
	var theirs := drone_views.filter(func(v): return v.drone == someone)
	check(theirs.size() == 1 and not theirs[0]._bars._share_parts[0].visible, "someone who runs no business has no ownership bar over them")
	game.hud.card.show_target(someone, w)
	check(game.hud.card.title.text == someone.shown_name() and game.hud.card.info.text.contains("holds $") and not game.hud.card.bars.yours.get_parent().visible, "their card: no level, what they hold, and nothing to own")

	var vendor: Drone = w.drones.filter(func(d): return w.machine_of(d) != null and not d.needless and w.levels.savings_needed(d) > 0.0)[0]
	game.hud.card.show_target(vendor, w)
	check(game.hud.card.title.text.ends_with("level 1") and game.hud.card.bars.yours.get_parent().visible, "a shop owner's card says their business's level and has the ownership bar")
	game.hud.card.show_target(null, w)
