## Drives the menu as a player does, headlessly, through the real scenes: create a world on two tiles, play it, save, add a
## tile to it, load a save, start the story as a world of its own, and delete. It makes worlds and tiles in user://, which
## tools/test.sh gives it as a folder of its own.
##   godot --headless --path . --script tests/smoke_menu.gd
extends SceneTree

var failures := 0
var checks := 0
var _founded := 0  # the times a spot for a market was asked for (SiteScreen)
## The number of checks a clean run makes; fewer means a script error stopped a test early. Raise it when
## tests are added.
const EXPECTED_CHECKS := 22


func check(ok: bool, what: String) -> void:
	checks += 1
	print("  [%s] %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	if not OS.get_environment("XDG_DATA_HOME").begins_with(OS.get_temp_dir()):
		print("1 FAILED: this test deletes worlds: run it with tools/test.sh, or with XDG_DATA_HOME in the temp folder")
		quit(1)
		return
	for e in WorldStore.list():
		WorldStore.delete(e.world.id)
	Fixtures.cache_tiles(Fixtures.CACHED)
	change_scene_to_file("res://title.tscn")
	await _frames(3)
	await _a_world_of_tiles()
	await _the_story_and_deleting()
	if checks < EXPECTED_CHECKS:
		print("only %d of %d checks ran" % [checks, EXPECTED_CHECKS])
		failures += 1
	print("\n%s (%d checks)" % ["ALL PASSED" if failures == 0 else "%d FAILED" % failures, checks])
	quit(failures)


func _a_world_of_tiles() -> void:
	var title: TitleScreen = current_scene
	check(_texts(title) == ["Create new world", "Quit"], "with no worlds, the title offers to create one (%s)" % [_texts(title)])
	_button(title, "Create new world").pressed.emit()
	var picker := await _picker(title)
	check(picker._go.disabled and picker.picks.is_empty(), "the map opens with nothing chosen, and nothing to create yet")
	_choose(picker, 0)
	_choose(picker, 1)
	_choose(picker, 1)
	check(picker.picks.size() == 1, "a tile clicked twice is taken off again")
	_choose(picker, 1)
	picker._name.text = "Two tiles"
	picker._on_go()
	var game := await _built()
	var id: String = game.record.id
	check(game.record.name == "Two tiles" and game.landing.places.size() == 2 and game.scenario == null, "creating it plays a world of the two tiles")
	check(WorldStore.read(id).tiles.size() == 2, "and the world is written down")
	check(_founded == 2, "each of its tiles asked where its market should go, on the way (%d)" % _founded)
	game.world.ledger.player_cash = 123.0
	check(game.saves.save("manual") and FileAccess.file_exists(SaveStore.path("manual", WorldStore.saves_dir(id))) and SaveStore.list().is_empty(), "its save goes in its own folder")

	title = await _to_title(game)
	var row: String = _texts(title)[0]
	check(row.begins_with("Two tiles") and row.contains("2 tiles") and row.contains("$123.00"), "the title lists it with how far it got (%s)" % row)
	_button(title, "Tiles").pressed.emit()
	picker = await _picker(title)
	_choose(picker, 0)
	check(picker.picks.is_empty() and picker._error.visible, "its own tiles can't be chosen again")
	_choose(picker, 2)
	check(picker._go.text == "Add 1 and play", "a new one can (%s)" % picker._go.text)
	picker._on_go()
	game = await _built()
	var added: String = Fixtures.CACHED[2]
	check(game.record.id == id and game.landing.places.size() == 3 and WorldStore.read(id).tiles.size() == 3, "the world has three tiles now")
	check(is_equal_approx(game.world.ledger.player_cash, 123.0), "loaded from its save")
	check(game.world.zones.machines_in(added).size() == 1 and game.player.ground_pos().distance_to(game.landing.places[2].spawn) < 1.0, "the new tile seeded, and the hero there")

	title = await _to_title(game)
	_button(title, "Saves").pressed.emit()
	await process_frame
	check(_texts(title)[0].begins_with("Saved game") and _texts(title).has("Back"), "its saves are listed (%s)" % [_texts(title)])
	_button(title, _texts(title)[0]).pressed.emit()
	game = await _built()
	check(game.landing.places.size() == 3 and game.world.zones.machines_in(added).size() == 1, "a save from before the tile has it join again")
	await _to_title(game)


func _the_story_and_deleting() -> void:
	var title: TitleScreen = current_scene
	_button(title, "Create new world").pressed.emit()
	var picker := await _picker(title)
	picker.toggle_story()
	check(picker._story_keys.size() == StoryGround.keys().size() and not picker._go.disabled, "starting the story shows its %d tiles" % picker._story_keys.size())
	picker._on_go()
	var game := await _built()
	check(game.scenario != null and game.record.story and game.scenario.chapter == StoryChapters.FIRST and not game._intro_running(), "creating it begins the story at chapter 1: the hero from nothing, no crash yet")
	title = await _to_title(game)
	var rows := _texts(title)
	check(rows.filter(func(t): return t.contains("  ·  ")).size() == 2 and rows[0].begins_with("The story") and rows[0].contains("not saved yet"), "both worlds are listed, the story first (%s)" % [rows])
	check(_button(title, "Tiles").disabled, "the story's tiles are not for adding to")
	_button(title, "Delete").pressed.emit()
	await process_frame
	check(_button(title, "Sure?") != null and WorldStore.list().size() == 2, "Delete asks first")
	_button(title, "Sure?").pressed.emit()
	await process_frame
	check(WorldStore.list().size() == 1 and WorldStore.list()[0].world.name == "Two tiles", "then deletes that world and no other")
	check(_texts(title).has("Create new world"), "and the list is shown again")


func _choose(picker: LandingScreen, i: int) -> void:
	var at: Array = TileKey.middle(Fixtures.CACHED[i])
	picker.choose(Vector2(at[0], at[1]))


# The buttons on the title's menu, top to bottom and left to right.
func _buttons(title: TitleScreen) -> Array:
	return title._menu.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion())


func _texts(title: TitleScreen) -> Array:
	return _buttons(title).map(func(b): return b.text)


## The first button saying `text`.
func _button(title: TitleScreen, text: String) -> Button:
	var found := _buttons(title).filter(func(b): return b.text == text)
	return found[0] if not found.is_empty() else null


func _picker(title: TitleScreen) -> LandingScreen:
	await process_frame
	var picker: LandingScreen = title.get_children().filter(func(c): return c is LandingScreen and not c.is_queued_for_deletion())[0]
	picker.fetcher.online = false
	return picker


## The game, once it is built and the loading picture is done with it.
func _built() -> Node:
	var from := Time.get_ticks_msec()
	await process_frame
	while Time.get_ticks_msec() - from < 60000:
		if current_scene != null and current_scene.get("is_built") == true and Launch.loading == null:
			break
		for picker in root.get_children().filter(func(c): return c is SiteScreen and not c.is_queued_for_deletion()):
			_founded += 1  # (a new tile asks where its market goes: take the spot the globe was clicked)
			picker.confirm()
		await process_frame
	await _frames(3)
	return current_scene


func _to_title(game: Node) -> TitleScreen:
	game._to_title()
	var from := Time.get_ticks_msec()
	while not current_scene is TitleScreen and Time.get_ticks_msec() - from < 10000:
		await process_frame
	await _frames(3)
	return current_scene


func _frames(n: int) -> void:
	for i in n:
		await process_frame
