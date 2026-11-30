## Windowed screenshots of the skate shop beside the bike shop: from the street, in the doorway and at the counter.
##   godot --path . --script tools/capture_skate_shop.gd -- <output dir>
extends CaptureTool


func _configure() -> void:
	window = Vector2i(1200, 700)
	grown = false


## From `from`, looking at `at`.
func _view(name: String, from: Vector2, at: Vector2, eye: float) -> void:
	_stand(from, at, eye)
	await _shot(name, 4)


func _run() -> void:
	await _frames(20)
	game.sim_paused = true
	game.gun.set_enabled(false)
	var sc: Scenario = game.scenario
	var bike: Dictionary = sc.bike_shop
	var skate: Dictionary = sc.skate_shop
	var out: Vector2 = skate.out
	var mid: Vector2 = ((bike.door as Vector2) + (skate.door as Vector2)) * 0.5
	await _view("1_the_two_shops", mid + out * 14.0, mid, 2.2)
	await _view("2_the_skate_shop_door", (skate.door as Vector2) + out * 6.0, skate.door, 2.4)
	var inward: Vector2 = skate.inward
	await _view("3_inside", (skate.door as Vector2) + inward * 1.5, (skate.door as Vector2) + inward * 10.0, 1.7)
	var owner: Drone = sc.cast.skate_shop
	await _view("4_the_counter", (skate.door as Vector2) + inward * 3.0, owner.pos, 1.4)
	quit(0)
