## Windowed screenshots of a business with the money for its next level but not the materials: the silver glow and the card of
## what is wanted over the owner, their money and ownership bars, and the target card. Then the same once the materials are in.
##   godot --path . --script tools/capture_order_sign.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	var cast: Dictionary = game.scenario.cast
	game.sim_paused = true
	game.gun.set_enabled(false)
	game.hud.visible = true
	var baker: Drone = cast.bakery
	var shop: Machine = w.machine_of(baker)
	var seller: Drone = cast.lemonade
	var stand: Machine = w.machine_of(seller)
	for m in [shop, stand]:
		m.working = true
	w.gun.invest(baker)
	w.gun.gift(baker, 26.0)
	w.gun.gift(seller, 30.0)
	w.levels.step(1.0)
	var out: Vector2 = shop.front
	_stand(baker.pos + out * 6.0, baker.pos, 2.4)
	await _shot("1_waiting_on_materials", 60)
	_stand(baker.pos + out * 2.6, baker.pos, 1.6)
	game.hud.card.show_target(baker, w)
	await _shot("2_the_card", 2)
	shop.input.add("scrap", 10)
	game.hud.card.show_target(null, w)
	var side := Vector2(-out.y, out.x)
	_stand(baker.pos + side * 3.2 + out * 0.4, baker.pos, 2.2)
	await _shot("2b_from_the_side", 40)
	_stand(baker.pos + out * 4.0, baker.pos, 2.4)
	await _shot("3_scrap_still_wanted", 60)
	shop.input.add("scrap", 30)
	w.levels.step(1.0)
	await _shot("4_level_2", 40)
	quit(0)
