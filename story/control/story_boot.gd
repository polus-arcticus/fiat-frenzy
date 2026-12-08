## CONTROLLER (construction). What the story adds to the game, step by step as the game controller builds it: its tutorial, its set
## pieces, its talks and rides and opening crash, its checkpoints and the developer's jumps. `game` is the game controller,
## which keeps what is made here; a tile with no story runs none of it.
class_name StoryBoot
extends RefCounted


## The story's tutorial (QuestBook). With no gun in hand yet, it starts with picking it up.
static func tutorial(game: Node, scenario: Scenario) -> void:
	var who := func(role: String) -> Drone: return scenario.cast.get(role)
	if scenario.from_nothing():  # (chapter 1: nobody has a gun to pick up yet, the hero begins from nothing)
		game.world.quests.book.words.merge(ChapterGettingBy.words(game.world))
		game.world.quests.book.add(QuestBook.TUTORIAL, ChapterGettingBy.entry(who))
		return
	game.world.quests.book.add(QuestBook.TUTORIAL, QuestBook.tutorial(who, not game.skip_intro))


## The conversations, the story's rides and shuttle, the farmers' talk and the opening crash, once the screens are built.
static func talks_and_rides(game: Node, scenario: Scenario) -> void:
	var world: World = game.world
	game.sage_controller = SageController.new().setup(world, game.player, game.hud, game.dialogue, game)
	game.add_child(game.sage_controller)
	var cart := world.transit.vehicle("shuttle")
	if cart != null:
		game.shuttle = ShuttleView.new().setup(cart.pos, VehicleView._yaw_of(cart.heading))
		game.shuttle.follow(cart, game.sim)
		game.add_child(game.shuttle)
	game.quest_controller = QuestController.new().setup(world, game.player, game.hud, game.dialogue, game, game.rides)
	game.add_child(game.quest_controller)
	game.farmer_talk = FarmerTalk.new().setup(world, game.player, game.hud, game.dialogue, game.interaction)
	game.add_child(game.farmer_talk)
	game.interaction.talk_requested.connect(func(who: Drone):
		if who == world.cast.sage:
			game.sage_controller.talk()
		else:
			game.quest_controller.talk(who))
	if scenario.from_nothing():  # (chapter 1 ends in the crash)
		game.handoff = ChapterHandoff.new().setup(game)
		game.add_child(game.handoff)
	game.intro = IntroController.new().setup(world, game.player, game.hud, scenario, game, game.add_drone_view)
	game.add_child(game.intro)
	game.intro.pickup_spawned.connect(_hand_over_the_gun.bind(game))
	game.intro.finished.connect(func(): game.sim.hold("intro", false))
	if not game.skip_intro and not scenario.from_nothing():  # (chapter 1 comes first: the crash is its end and chapter 2 is its beginning)
		game.sim.hold("intro")
		game.intro.start()


## Once the game is built: the story's rides go first at a door, chapters are checkpointed as they are reached, and the
## developer's jumps are ready (`--stage=<id>` in `args` plays forward to one). A `fresh` game with no opening cinematic still
## has had its crash (Crash: a loaded one has it in the save).
static func ready_to_play(game: Node, args: PackedStringArray, fresh: bool) -> void:
	if fresh and game.skip_intro and not game.scenario.from_nothing():
		for d in Crash.happen(game.world, game.scenario):
			game.add_drone_view(d)
	game.dev_stages = DevStageController.new().setup(game)
	game.add_child(game.dev_stages)
	for a in args:
		if a.begins_with("--stage="):
			_jump_when_free(game, a.trim_prefix("--stage="))


static func _hand_over_the_gun(pickup: GunPickupView, game: Node) -> void:
	pickup.taken.connect(func():
		game.gun.set_enabled(true)
		game.world.gun_owned = true
		game.hud.show_caption("Hold left mouse to print money from a few steps back; up close, a click uses things. Try it on the locals.", 4.0))


# Once the hero is free to move (the intro, if there is one, is over), plays the story forward to the stage `id`.
static func _jump_when_free(game: Node, id: String) -> void:
	while not game.player.controls_enabled:
		await game.get_tree().process_frame
	game.dev_stages.go(id)
