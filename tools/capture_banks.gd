## Windowed screenshots of the upgrade rooms (see Banks): a branch's door on a real tile (one of the story's Frankfurt maps,
## landed on as an ordinary tile), the room it leads to, the cradle with a gun to fit and after fitting it, and the map's mark.
## With `story=1`, the ECB's room of the story instead.
##   godot --path . --script tools/capture_banks.gd -- <output dir> [story=1]
extends CaptureTool

const MAPS := "res://data/story_tiles"


func _configure() -> void:
	if _arg("story") != "":
		return
	var best := ""
	var most := 0
	for key in StoryGround.keys():
		var found := BankBranches.of(TileSource.district(key, MAPS), key)
		var banks := found.filter(func(d): return d.name == "bank").size()
		print(key, ": ", banks, " banks, ", found.size() - banks, " office doors")
		if banks > most:
			most = banks
			best = key
	if best == "":
		best = StoryGround.keys()[0]
	var middle: Array = TileKey.middle(best)
	game.landing = TileLanding.new(best, TileSource.district(best, MAPS), middle[0], middle[1])
	grown = false


func _run() -> void:
	await _frames(30)
	var w: World = game.world
	game.sim_paused = true
	w.gun_owned = true
	game.gun.set_enabled(true)
	game.hud.visible = true
	if _arg("story") != "":
		var lift: Dictionary = (game.landing as Scenario).lift
		var c: Vector2 = lift.centre
		w.player.zone = Scenario.LIFT_ZONE
		w.player.pos = c + Vector2(0, 3.0)
		_stand(c + Vector2(0, 3.5), c + Vector2(0, -lift.half.y), 1.8)
		await _shot("8_the_ecb_room", 60)
		quit()
		return
	var door: Dictionary = w.banks.doors[0]
	var at: Vector2 = door.at
	var out: Vector2 = door.facing
	_stand(at + out * 7.0 + out.orthogonal() * 2.0, at, 1.8)
	await _shot("1_branch_door", 60)
	_stand(at + out * 1.2, at, 1.6)
	await _shot("2_at_the_door", 20)
	game.bank_controller._go_in()
	game.player.look_toward(Ground.at(w.banks.room.centre + Vector2(0, -w.banks.room.half.y), 1.8))
	await _shot("3_the_room", 40)
	w.ledger.given = 260.0
	var bench: Vector2 = w.banks.benches[0]
	_stand(bench + Vector2(-1.0, 2.4), bench, 1.1)
	await _shot("4_the_cradle", 30)
	game.bank_controller._use_bench()
	await _shot("5_fitted", 60)
	_stand(w.banks.room.centre + Vector2(2.0, 1.0), w.banks.room.centre + Vector2(-5.0, -7.0), 1.9)
	await _shot("6_the_rack", 30)
	_stand(w.banks.room.centre + Vector2(-2.0, -2.0), w.banks.room.centre + Vector2(1.0, 7.0), 1.8)
	await _shot("7_the_way_out", 30)
	var yaw := w.banks.came_yaw
	game.player.teleport(Ground.at(w.banks.leave(), 0.1), yaw)
	await _frames(10)
	game.map_screen.open()
	await _shot("9_the_map", 30)
	quit()
