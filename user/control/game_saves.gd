## CONTROLLER. The running game's saves: writing it down when the moment allows (on asking, now and then and at each dawn, and
## once at each chapter the story reaches), and laying a save back over the freshly built town.
class_name GameSaves
extends Node

const AUTOSAVE_EVERY := 240.0  # real seconds between autosaves

## The game controller: its world, hero, HUD, gun, goals, sky and landing.
var game: Node
var dir := SaveStore.DIR  # the world's own saves folder (WorldStore.saves_dir)
## () -> the chapter the story has reached (a save slot of `chapters`, or ""). Unset off the story: no checkpoints.
var chapter := Callable()
var chapters := {}  # save slot -> what its checkpoint is called (the story's)

var _since_autosave := 0.0
var _last_day := -1
var _chapters_written := {}  # the checkpoints this run has already written


func setup(g: Node) -> GameSaves:
	game = g
	name = "GameSaves"
	return self


## The game is built (and any save is in): days are counted from now.
func begin() -> void:
	_last_day = game.world.clock.day()


## Whether the world is at rest enough to be written down: not mid-intro, not on a ride, not passed out.
func can_save() -> bool:
	var on_a_ride: bool = game.rides != null and game.rides.riding
	return not game._intro_running() and not on_a_ride and game.world.player.care == "" and not game.world.hero.mode == Hero.Mode.SEATED


## What the model cannot say: where the hero looks.
func hero_state() -> Dictionary:
	return {"yaw": game.player.rotation.y, "pitch": game.player.camera.rotation.x, "third_person": game.player.wanted_third_person,
		"gun_mode": game.gun.mode}


## Writes the game to `slot`. False if it could not be (or is not at a point where it can be).
func save(slot: String) -> bool:
	if not can_save():
		game.hud.notify("Not now.")
		return false
	var ok := SaveStore.write(slot, game.world, hero_state(), dir, game.landing.spec())
	if ok and slot != SaveStore.AUTOSAVE:
		game.hud.notify("Game saved.")
	return ok


## Lays a save over the freshly built town. The scenario made everything that is always there; the save says what has changed
## (see Snapshot), and the views that were made from the fresh world are brought up to date.
func load_slot(slot: String) -> bool:
	var doc := SaveStore.read(slot, dir)
	if doc.is_empty():
		return false
	var world: World = game.world
	var player: PlayerController = game.player
	Snapshot.new(world).apply(doc.world)
	game._views_for_arrivals()  # (what the save had that the fresh town did not: latecomers, towns grown since)
	var h: Dictionary = doc.hero
	world.hero.mode = Hero.Mode.ON_FOOT  # back on their feet: the bike and board wait where they were left
	world.skating.speed = 0.0
	player.teleport(Ground.at(world.player.pos, 0.1), float(h.get("yaw", 0.0)))
	player.camera.rotation.x = float(h.get("pitch", 0.0))
	player.set_third_person(h.get("third_person", false))
	game.gun.mode = h.get("gun_mode", "gift")
	game.gun.set_enabled(world.gun_owned)
	game.tutorial.update(world.player.pos)
	game.tutorial.take_news()  # (what was done before the save is not news)
	game.sky.update(world.clock.fraction())
	return true


## Each frame: an autosave now and then, and at each dawn; and the first time the story reaches a chapter's start, its
## checkpoint. Only where the game can be saved and the hero is in control.
func tick(delta: float) -> void:
	_since_autosave += delta
	var day: int = game.world.clock.day()
	var dawn := day != _last_day
	_last_day = day
	if (_since_autosave >= AUTOSAVE_EVERY or dawn) and can_save() and game.player.controls_enabled:
		_since_autosave = 0.0
		save(SaveStore.AUTOSAVE)
	if not chapter.is_valid() or not (can_save() and game.player.controls_enabled):
		return
	var reached: String = chapter.call()
	if reached != "" and not _chapters_written.has(reached):
		_chapters_written[reached] = true
		SaveStore.write(reached, game.world, hero_state(), dir, game.landing.spec(), chapters[reached])
		game.hud.notify("Checkpoint: %s" % chapters[reached])
