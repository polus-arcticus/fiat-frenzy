## Windowed screenshots of the story market's bottle depot: the kiosk with its PFAND board, and later, once someone short of
## cash has walked bottles over, its tally.
##   godot --path . --script tools/capture_depot.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	w.player.make_needless()
	w.clock.time = 0.3 * Clock.DAY_SECONDS  # (by day)
	var depot: BottleDepot = w.deposit.depot_in(StoryGround.HOME_TILE)
	var side := Vector2(-depot.front.y, depot.front.x)
	var spot := depot.pos + depot.front * 5.5 + side * 2.5
	_stand(spot, depot.pos)
	game.advance(0.3)
	await _shot("1_the_depot")
	var waited := 0.0
	while depot.taken_in == 0 and waited < 600.0:
		game.advance(5.0)
		waited += 5.0
	_stand(spot, depot.pos)
	game.advance(0.3)
	print("after %.0f s: %d bottles taken in, $%.2f paid out, $%.2f new" % [waited, depot.taken_in, depot.paid_out, w.ledger.issued])
	await create_timer(0.7).timeout  # (the board's tally is read twice a second)
	await _shot("2_bottles_taken_in")
	quit()
