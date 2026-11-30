## CONTROLLER. The root of the game. Owns the model (a World), builds the views that draw it, steps the
## simulation from real time, and wires the player, the gun, the HUD and the tutorial together. The model
## knows nothing of any of this; the views only read it.
extends Node3D

const DISTRICT_PATH := Scenario.DISTRICT
const SIM_STEP := SimLoop.STEP
## What the loading picture counts through while the game is built from the title (Launch.loading); built anywhere else
## (tests, tools) it is built all at once, as before.
const STEPS := ["READING THE MAP", "RAISING THE BUILDINGS", "SEEDING THE TOWN", "HANDING YOU THE GUN", "HANGING THE SIGNS",
	"SETTING THE STREET", "WARMING UP"]

## The game is built (from the title, it is built over several frames: see STEPS).
signal built
var is_built := false
var _stepwise := false
var _step_at := 0
var dressing: DressingController  # the green and its trees (a tile's, or the story's), coming in the background
var kerbs: Kerbs  # the raised pavements and their kerb lines (drawn, stood on, ground by a skateboard)

var world: World
## Where the game begins (see Landing). Set before the scene is added (tests, tools) or chosen on the title screen (Launch);
## the story's Frankfurt otherwise.
var landing: Landing
var scenario: Scenario  # the landing, when it is the story's (else null: no cast, quests, bus or opening crash)
var city: Node3D
var sky: DayNight
var player: PlayerController
var gun: GunController
var hud: Hud
var marker: MarkerView
var tutorial: Objectives  # (Goals: the story's Tutorial, or a tile's LandingObjectives)
var inventory: InventoryScreen
var interaction: InteractionController
var story_verbs: StoryVerbs
var screens: ScreenStack
var intro: IntroController
var collapse: CollapseController
var map_screen: MapScreen
var gun_tree_screen: GunTreeScreen  # U: the money gun's upgrades
var quest_log: QuestLogScreen = null  # J: the quests and the goals
var dialogue: DialogueScreen
var sage_controller: SageController
var bike_controller: BikeController
var placement: PlacementController  # putting a tent or a barrel fire down (see Placing)
var skate_controller: SkateController
var inspector: InspectorController
var portal_controller: PortalController
var quest_controller: QuestController
var rides: RideController  # every ride the hero takes, on anything (the door, the walk, the seat)
var line_views: Array[VehicleView] = []  # the vehicles that run on a line (a tile's train, a tram), drawn
var line_riders: Array[LineRideController] = []  # and the hero's way on and off each
var _line_nodes: Array[Node] = []  # everything drawn or made for the lines (made again when they change)
var taxi: TaxiController   # the hero's way with the taxi (null if the map has none)
var farmer_talk: FarmerTalk  # asking a farmer about their crop (the story's)
var shuttle: ShuttleView   # the golf cart at the European Central Bank's gate (null if the map has no gate)
var fade: FadeScreen
## Set before the scene is added, or pass --skip-intro: starts the game at once, with the gun in hand.
var skip_intro := false
## Start the story's town grown through all its default workers, as if the hero had put up every tent (`--grown`; the capture tools'
## default: CaptureTool). Its stands are as wrecked as ever.
var grown_at_start := false
var sim: SimLoop
## Whether anything is holding the sim still. Setting it is a plain manual hold, for tests and tools.
var sim_paused: bool:
	get:
		return sim.paused()
	set(on):
		sim.hold("manual", on)
var bills_view: BillsView

var presenter: HudPresenter
var pause: PauseScreen
var dev_stages: DevStageController
var _since_autosave := 0.0
var _last_day := -1
var _chapters_written := {}  # the checkpoints this run has already written

const AUTOSAVE_EVERY := 240.0  # real seconds between autosaves



func _ready() -> void:
	process_physics_priority = -10  # the sim steps first each physics frame, then the views that follow it, then the player
	Controls.register()
	_stepwise = Launch.loading != null
	if _stepwise:
		process_mode = Node.PROCESS_MODE_DISABLED  # (nothing ticks half-built: the build gives it back at the end)
	await _step()
	var args := OS.get_cmdline_user_args()
	var load_slot := Launch.take_slot()
	skip_intro = skip_intro or "--skip-intro" in args or load_slot != "" or Launch.skip_intro
	var adding := ""
	for a in args:  # (until the menu has them: a saved game by name, a tile to add to it, or a new world of several tiles,
		if a.begins_with("--load="):  # all from the cache: tools/make_tile.gd)
			load_slot = a.trim_prefix("--load=")
			skip_intro = true
		elif a.begins_with("--add="):
			adding = a.trim_prefix("--add=")
		elif a.begins_with("--tiles=") and landing == null:
			landing = TileLanding.of_keys(Array(a.trim_prefix("--tiles=").split(",")))
			if landing == null:
				push_warning("not every one of those tiles is in the cache: landing in the story's town")
	if landing == null:
		var spec: Dictionary = Launch.take_landing()
		if load_slot != "":
			spec = SaveStore.read(load_slot).get("landing", {"kind": "story"})  # (a save is built again on its own landing)
		landing = _landing_of(spec)
	if adding != "" and load_slot != "" and landing is TileLanding:
		var at: Array = TileKey.middle(adding)
		if not (landing as TileLanding).add_cached(adding, at[0], at[1], true):
			push_warning("tile %s can't be added: it isn't in the cache, is outside this world's grid square, or is in it already" % adding)
	scenario = landing as Scenario
	if scenario == null:
		skip_intro = true  # (no opening crash off the story: the gun is in hand)
	await _step()
	await _build_city()
	await _step()
	_build_town()
	await _step()
	_build_player()
	world.begin_play()  # the town is built: whatever turns up from now on is named after this game (see World.mint)
	await _step()
	_build_screens()
	await _step()
	rides = RideController.new().setup(world, player, hud, self)
	add_child(rides)
	_build_story()
	_build_lines()
	_build_taxi()
	interaction.board_prompt = _board_prompt
	interaction.board_requested.connect(_board)
	presenter = HudPresenter.new(world, hud, player, gun, inventory, tutorial, marker)
	hud.notify("Click to capture the mouse.")
	if load_slot != "":
		if not load_game(load_slot):
			hud.notify("That save could not be read: starting fresh.")
		elif landing is TileLanding and (landing as TileLanding).settle(world):  # (a tile added to it: seeded now, and the hero there)
			_views_for_arrivals()
			_rebuild_lines()  # (longer lines, and maybe new ones)
			player.teleport(Ground.at(landing.start, 0.1), landing.start_yaw)
			world.player.pos = landing.start
			hud.notify("A new tile has joined your world.")
	_last_day = world.clock.day()
	if scenario != null and load_slot == "" and (grown_at_start or "--grown" in args):
		grow_town()
	if scenario != null:
		dev_stages = DevStageController.new().setup(self)
		add_child(dev_stages)
		for a in args:
			if a.begins_with("--stage="):
				_jump_when_free(a.trim_prefix("--stage="))
	var greens: Array = (landing as TileLanding).tiles() if landing is TileLanding else [{"key": Scenario.LAND_KEY, "district": landing.district}]
	for t in greens:  # (a tile's greenery, each tile's own, or the story's: Scenario.load_district)
		if not t.district.get("green", {}).is_empty():
			var dresser := DressingController.new().setup(t.key, t.district, city)
			add_child(dresser)
			if dressing == null:
				dressing = dresser
	await _step()
	if _stepwise:  # (the first frames compile the shaders: let them happen behind the picture)
		for i in 3:
			await get_tree().process_frame
		process_mode = Node.PROCESS_MODE_INHERIT
	is_built = true
	built.emit()


## The next step of the build: tells the loading picture, and lets a frame be drawn. Nothing, built all at once.
func _step() -> void:
	if not _stepwise:
		return
	if Launch.loading != null and _step_at < STEPS.size():
		Launch.loading.step(_step_at, STEPS.size(), STEPS[_step_at])
	_step_at += 1
	await get_tree().process_frame


## The city's meshes: its geometry baked on a worker thread while the picture keeps moving (from the title), then made into
## nodes here.
func _build_city() -> void:
	Landmarks.use(LandmarkStyles.all(), LandmarkStyles.PROPS)  # (the story's landmarks: Frankfurt's, by building, on any map of it)
	if landing is TileLanding:
		await _build_tiles(landing as TileLanding)
		return
	var district := landing.district
	var openings := landing.openings()
	var land := Landform.new()  # (the story's Frankfurt is flat)
	var make := func():
		var kerbs := Kerbs.of(district, openings)
		Ground.landform = land
		Ground.datum = 0.0
		Ground.kerbs = kerbs  # (the street things stand on the pavements: set before they're baked)
		var things := StreetThingsBuilder.bake(StreetThings.of(district, kerbs))
		var rails := RailBuilder.bake(district.get("rail", {}), land, 0.0, district.get("routes", []))
		return {"kerbs": kerbs, "city": CityBuilder.bake(district, openings, kerbs, land), "things": things, "rails": rails}
	var baked: Dictionary = await _baked(make)
	kerbs = baked.kerbs
	Ground.landform = land  # (the views stand things on the land...)
	Ground.datum = 0.0
	Ground.kerbs = kerbs  # (...and on the pavements)
	city = CityBuilder.assemble(baked.city)
	city.add_child(StreetThingsBuilder.assemble(baked.things))  # (lamps, stops, signs, benches, hedges: StreetThings)
	city.add_child(RailBuilder.assemble(baked.rails))           # (the tracks: OsmRail)


## A world of tiles: each baked on its own and cut at its edges (TileBake), with its floating origin at the first tile's
## market.
func _build_tiles(tiled: TileLanding) -> void:
	var baked: Dictionary = await _baked(func(): return TileBake.bake(tiled.tiles(), tiled.datum()))
	kerbs = baked.kerbs
	Ground.landform = baked.land
	Ground.datum = tiled.datum()
	Ground.kerbs = kerbs
	city = TileBake.assemble(baked)


# What `make` makes: on a worker thread while the picture keeps moving, or at once.
func _baked(make: Callable) -> Dictionary:
	if _stepwise:
		return await OffThread.run(self, make)
	return make.call()


# The lines' views made again, for a world whose lines have changed.
func _rebuild_lines() -> void:
	for n in _line_nodes:
		remove_child(n)
		n.queue_free()
	_line_nodes.clear()
	line_views.clear()
	line_riders.clear()
	_build_lines()


## Every vehicle that runs on a line (Transit.add_on: a tile's train, the story's trams): its car, signed with its line's name,
## the hero's way on and off (LineRideController), and a tram's line's stop signs.
func _build_lines() -> void:
	for model in world.vehicles:
		if model.line == null or model.name in landing.own_rides():
			continue
		var livery := {"sign": model.line.name, "colour": model.line.colour}
		var view: VehicleView = TramView.new() if model.kind in ["tram", "train"] else BusView.new()
		view.on_ground = true  # (set before it follows: it stands on the land of a tile's hills)
		view.call("setup", model.pos, VehicleView._yaw_of(model.heading), livery)
		if model.kind == "tram":
			for k in model.line.stops.size():
				var sign := TramStopView.new().setup(model.line, k)
				add_child(sign)
				_line_nodes.append(sign)
		view.follow(model, sim)
		add_child(view)
		_line_nodes.append(view)
		line_views.append(view)
		var rider := LineRideController.new().setup(world, player, rides, view, model)
		rider.held = landing.held.bind(world, model.name)
		add_child(rider)
		_line_nodes.append(rider)
		line_riders.append(rider)


## The taxi, where the map has one (Taxis): its car, its stands' signs, and the hero's way with it.
func _build_taxi() -> void:
	var model := world.taxis.cab()
	if model == null:
		return
	var view := TaxiView.new()
	view.on_ground = true
	view.setup(model.pos, VehicleView._yaw_of(model.heading))
	view.follow(model, sim)
	add_child(view)
	for stand in world.taxis.stands:
		add_child(TaxiStandView.new().setup(stand))
	taxi = TaxiController.new().setup(world, player, hud, rides, view)
	add_child(taxi)


## What the interaction prompt says about getting on anything here: the story's own rides first, then the lines', then the taxi.
func _board_prompt() -> String:
	if quest_controller != null and quest_controller.board_prompt() != "":
		return quest_controller.board_prompt()
	for r in line_riders:
		if r.prompt() != "":
			return r.prompt()
	return taxi.prompt() if taxi != null else ""


## The story's first market grown through all its default workers at once (Atom.grow: a tent put up for each, at no cost), with their
## views.
func grow_town() -> void:
	if scenario == null:
		return
	Atom.grow(world, scenario.market)
	_views_for_arrivals()


## Gets on whatever the prompt offers, and returns when the ride is over.
func _board() -> void:
	if quest_controller != null and quest_controller.board_prompt() != "":
		await quest_controller.board()
		return
	for r in line_riders:
		if r.prompt() != "":
			await r.board()
			return
	if taxi != null:
		await taxi.use()


## The landing a spec names ({kind: "story"}, or {kind: "tile", key, lat, lon}: its map must be in the tile cache, see
## TileSource).
func _landing_of(spec: Dictionary) -> Landing:
	if spec.get("kind", "story") in ["tile", "world"]:
		var tiled := TileLanding.of_spec(spec)
		if tiled != null:
			return tiled
		push_warning("not every tile of %s is in the cache: landing in the story's town" % [spec])
	return Scenario.new(_load_district())


## `--stage=<id>`: once the hero is free to move (the intro, if there is one, is over), play the story forward to there.
func _jump_when_free(id: String) -> void:
	while not player.controls_enabled:
		await get_tree().process_frame
	dev_stages.go(id)


## The map, the sky and the model, and the views that draw what the model starts with.
func _build_town() -> void:
	add_child(city)
	sky = DayNight.new()
	add_child(sky)
	sky.lit_windows = city.get_node("LitWindows")
	world = landing.build()
	sim = SimLoop.new(world)
	WorldViews.spawn(self, world, landing.facing)
	world.arrivals.clear()  # (everything there is has its view now: what the build grew, say an atom, came with it)
	if scenario != null:
		StoryViews.spawn(self, world, scenario)
	bills_view = BillsView.new().setup(world)
	add_child(bills_view)


## The hero: the HUD, the body, the gun in their hand, the beacon, and what they can interact with.
func _build_player() -> void:
	hud = Hud.new()
	add_child(hud)
	player = PlayerController.new()
	add_child(player)
	player.teleport(Ground.at(landing.start, 0.1), landing.start_yaw)
	world.add_player(landing.start)
	gun = GunController.new()
	player.camera.add_child(gun)
	gun.position = Vector3(0.2, -0.22, -0.4)
	gun.scale = Vector3.ONE * 0.75
	gun.setup(world, player.camera)
	gun.fx_root = self
	gun.applied.connect(hud.notify)
	marker = MarkerView.new()
	add_child(marker)
	gun.set_enabled(skip_intro)
	world.gun_owned = skip_intro
	if scenario != null:
		tutorial = Tutorial.new(world, func() -> Dictionary: return scenario.cast, not skip_intro)
	else:
		tutorial = LandingObjectives.new(world, landing)
		for item in TileLanding.KIT:
			world.player.carry.add(item, TileLanding.KIT[item])
	inventory = InventoryScreen.new()  # added last, so it sees input first
	add_child(inventory)
	interaction = InteractionController.new().setup(world, player, hud, inventory)
	if scenario != null:
		story_verbs = StoryVerbs.new().setup(world, interaction)  # (the story's talks: Q at its people)
	add_child(interaction)
	bike_controller = BikeController.new().setup(world, player, gun, hud)
	add_child(bike_controller)
	skate_controller = SkateController.new().setup(world, player, gun, hud)
	world.skating.kerbs = kerbs  # (what a board grinds)
	add_child(skate_controller)
	placement = PlacementController.new().setup(world, player, gun, hud)
	add_child(placement)
	interaction.place_requested.connect(placement.begin)
	player.view_changed.connect(_on_view_changed)
	portal_controller = PortalController.new().setup(world, player, hud)
	add_child(portal_controller)


## The full-screen screens, all registered with the stack (which owns Esc and the player's controls while one is open).
func _build_screens() -> void:
	screens = ScreenStack.new()
	screens.player = player
	add_child(screens)
	screens.register(inventory)
	dialogue = DialogueScreen.new()  # after the inventory, so it sees input first
	add_child(dialogue)
	screens.register(dialogue)
	map_screen = MapScreen.new().setup(landing.map_district(), world, player, func(): return presenter.current_marker(), landing.landmarks(world), landing.title())
	add_child(map_screen)
	screens.register(map_screen)
	map_screen.opened.connect(func(): hud.show_prompt(""))
	# On the bus the hero's controls are off for the ride: the stack gives them back whenever a screen closes, so take them
	# off again (it is connected after the stack's own handler, so it runs after it).
	map_screen.closed.connect(func():
		if player.is_seated():
			player.controls_enabled = false)
	inventory.closed.connect(func():  # (and so the bag, which can be opened from a seat)
		if player.is_seated():
			player.controls_enabled = false)
	gun_tree_screen = GunTreeScreen.new()
	add_child(gun_tree_screen)
	screens.register(gun_tree_screen)
	fade = FadeScreen.new()
	add_child(fade)
	_build_quest_log()
	pause = PauseScreen.new()
	pause.has_log = true
	add_child(pause)
	screens.register(pause)
	pause.save_requested.connect(func(): pause.say("Saved." if save_game("manual") else "Could not save."))
	pause.title_requested.connect(_to_title)
	pause.log_requested.connect(func():
		pause.close()
		quest_log.open())
	pause.opened.connect(func(): sim.hold("pause"))
	pause.closed.connect(func(): sim.hold("pause", false))
	screens.mouse_freed.connect(func(): if not _intro_running(): pause.open())


## The quest log (J): the sim waits while it is read. In the story it is also where the chapters and the developer's jumps are.
func _build_quest_log() -> void:
	var story := scenario != null
	quest_log = QuestLogScreen.new().setup(func() -> Array: return world.quests.journal() if story else [], tutorial as Goals, DevStageController.STAGES if story else [], SaveStore.CHAPTERS if story else {})
	add_child(quest_log)
	screens.register(quest_log)
	quest_log.opened.connect(func():
		sim.hold("log")
		hud.show_prompt(""))
	quest_log.closed.connect(func():
		sim.hold("log", false)
		if player.is_seated():
			player.controls_enabled = false)
	quest_log.chapter_requested.connect(func(slot: String):
		quest_log.close()
		_to_chapter(slot))
	quest_log.stage_requested.connect(func(id: String):
		quest_log.close()
		dev_stages.go(id))


## Whether the story's opening crash is playing (never, off the story).
func _intro_running() -> bool:
	return intro != null and intro.running


## What happens to the hero: the conversations, the story's rides, passing out, and the opening crash.
func _build_story() -> void:
	collapse = CollapseController.new().setup(world, player, hud, screens, gun)
	add_child(collapse)
	inspector = InspectorController.new().setup(world, player, gun, screens, self)
	add_child(inspector)
	if scenario == null:
		return  # (a tile with no story: passing out and the inspector are all of this there is)
	sage_controller = SageController.new().setup(world, player, hud, dialogue, self)
	add_child(sage_controller)
	var cart := world.transit.vehicle("shuttle")
	if cart != null:
		shuttle = ShuttleView.new().setup(cart.pos, VehicleView._yaw_of(cart.heading))
		shuttle.follow(cart, sim)
		add_child(shuttle)
	quest_controller = QuestController.new().setup(world, player, hud, dialogue, self, fade, rides)
	add_child(quest_controller)
	farmer_talk = FarmerTalk.new().setup(world, player, hud, dialogue, interaction)
	add_child(farmer_talk)
	interaction.talk_requested.connect(func(who: Drone):
		if who == world.cast.sage:
			sage_controller.talk()
		else:
			quest_controller.talk(who))
	intro = IntroController.new().setup(world, player, hud, scenario, self, add_drone_view)
	add_child(intro)
	intro.pickup_spawned.connect(_on_pickup_spawned)
	intro.finished.connect(func(): sim.hold("intro", false))
	if not skip_intro:
		sim.hold("intro")
		intro.start()


func _load_district() -> Dictionary:
	assert(FileAccess.file_exists(DISTRICT_PATH), "missing %s: run tools/story_district.gd" % DISTRICT_PATH)
	return Scenario.load_district(DISTRICT_PATH)


## Makes the view for a drone, including one that turns up later (the bankers).
func add_drone_view(d: Drone) -> DroneView:
	return WorldViews.drone_view(self, world, d)


func _physics_process(delta: float) -> void:
	sim.update(delta)


## Runs `sim_seconds` of game time at once, the way the real loop would (the player is kept in step with the
## model each tick), without waiting for frames. For tests and tools.
func advance(sim_seconds: float) -> void:
	for i in ceili(sim_seconds / SIM_STEP):
		_sync_player()
		world.tick(SIM_STEP)
	_sync_player()


## Views for what has turned up in the model since the last look (see World.arrivals).
func _views_for_arrivals() -> void:
	for thing in world.arrivals:
		WorldViews.add(self, world, thing)
	world.arrivals.clear()


## Keeps the player's body and the model in step: reacts to passing out, and otherwise the body is the
## truth for where the player is. While out cold, the model says where they are.
func _sync_player() -> void:
	collapse.update()
	if world.player.care == "":
		world.player.pos = player.ground_pos()
		presenter.picked_up(world.commerce.pick_up_cash())
	bike_controller.sync()
	portal_controller.update()


func _process(delta: float) -> void:
	_views_for_arrivals()
	_autosave(delta)
	_checkpoint()
	_sync_player()
	sky.update(world.clock.fraction())
	presenter.update(delta, sim.speed)


## First or third person: the gun is held up in front of the camera in first person, and in front of the hero's head in
## third; the bicycle's handlebars are only for the saddle's own view.
func _on_view_changed(third_person: bool) -> void:
	gun.reparent(player.head if third_person else player.camera, false)
	gun.position = Vector3(0.42, -0.5, -0.6) if third_person else Vector3(0.2, -0.22, -0.4)
	gun.scale = Vector3.ONE * (0.9 if third_person else 0.75)
	bike_controller.refresh_view()


func _on_pickup_spawned(pickup: GunPickupView) -> void:
	pickup.taken.connect(func():
		gun.set_enabled(true)
		world.gun_owned = true
		hud.show_caption("Hold left mouse to print money. Try it on the locals.", 4.0))


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and player.controls_enabled:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			gun.cycle_mode(-1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			gun.cycle_mode(1)
	elif e.is_action_pressed("map"):
		var may_look := player.controls_enabled or player.is_seated()  # (the map can be watched from a seat on the bus)
		if may_look and world.player.care == "" and not inventory.visible and not dialogue.visible and not map_screen.visible:
			map_screen.open()
			get_viewport().set_input_as_handled()
	elif e.is_action_pressed("quest_log") and quest_log != null:
		if quest_log.visible:
			quest_log.close()
		elif (player.controls_enabled or player.is_seated()) and world.player.care == "" and screens.depth() == 0:
			quest_log.open()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("gun_tree"):
		if gun_tree_screen.visible:
			gun_tree_screen.close()
		elif player.controls_enabled and world.gun_owned:
			gun_tree_screen.open(world)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F5:
		save_game("quicksave")
	elif e.is_action_pressed("speed"):
		sim.cycle_speed()


# ---------------------------------------------------------------- saving and loading

## Whether the world is at rest enough to be written down: not mid-intro, not on a ride, not passed out.
func can_save() -> bool:
	var on_a_ride := rides != null and rides.riding
	return not _intro_running() and not on_a_ride and world.player.care == "" and not world.hero.mode == Hero.Mode.SEATED


## What the model cannot say: where the hero looks.
func _hero_state() -> Dictionary:
	return {"yaw": player.rotation.y, "pitch": player.camera.rotation.x, "third_person": player.wanted_third_person,
		"gun_mode": gun.mode}


## Writes the game to `slot`. False if it could not be (or is not at a point where it can be).
func save_game(slot: String) -> bool:
	if not can_save():
		hud.notify("Not now.")
		return false
	var ok := SaveStore.write(slot, world, _hero_state(), SaveStore.DIR, landing.spec())
	if ok and slot != SaveStore.AUTOSAVE:
		hud.notify("Game saved.")
	return ok


## Lays a save over the freshly built town. The scenario made everything that is always there; the save says what has
## changed (see Snapshot), and the views that were made from the fresh world are brought up to date.
func load_game(slot: String) -> bool:
	var doc := SaveStore.read(slot)
	if doc.is_empty():
		return false
	Snapshot.new(world).apply(doc.world)
	_views_for_arrivals()  # (what the save had that the fresh town did not: latecomers, found clusters)
	var h: Dictionary = doc.hero
	world.hero.mode = Hero.Mode.ON_FOOT  # back on their feet: the bike and board wait where they were left
	world.skating.speed = 0.0
	player.teleport(Ground.at(world.player.pos, 0.1), float(h.get("yaw", 0.0)))
	player.camera.rotation.x = float(h.get("pitch", 0.0))
	player.set_third_person(h.get("third_person", false))
	gun.mode = h.get("gun_mode", "gift")
	gun.set_enabled(world.gun_owned)
	tutorial.update(world.player.pos)
	tutorial.take_news()  # (what was done before the save is not news)
	sky.update(world.clock.fraction())
	return true


## An autosave now and then, and at each dawn, whenever the moment allows it.
func _autosave(delta: float) -> void:
	_since_autosave += delta
	var day := world.clock.day()
	var dawn := day != _last_day
	_last_day = day
	if (_since_autosave >= AUTOSAVE_EVERY or dawn) and can_save() and player.controls_enabled:
		_since_autosave = 0.0
		save_game(SaveStore.AUTOSAVE)


## The first time the story reaches a chapter's start, and the hero is somewhere that can be saved, the game writes its checkpoint.
func _checkpoint() -> void:
	if scenario == null or not (can_save() and player.controls_enabled):
		return
	var reached := world.quests.chapter()
	if reached != "" and not _chapters_written.has(reached):
		_chapters_written[reached] = true
		SaveStore.write(reached, world, _hero_state())
		hud.notify("Checkpoint: %s" % SaveStore.CHAPTERS[reached])


## Back to a checkpoint: the whole scene is built again (a save is laid over a fresh town), through the loading screen.
func _to_chapter(slot: String) -> void:
	sim.hold("pause", false)
	Launch.skip_intro = false
	Launch.begin(get_tree(), slot)


func _to_title() -> void:
	sim.hold("pause", false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://title.tscn")
