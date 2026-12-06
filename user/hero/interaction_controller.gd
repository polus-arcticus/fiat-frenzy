## CONTROLLER. What the hero can do to what they are looking at, as a short list of verbs. Each verb has a key (E uses a
## thing, Q talks), a prompt that is empty when the verb doesn't apply right now, and an action. Every frame the first
## verb that applies shows its prompt; pressing its key does it. Adding something to do (a door, a lever) is adding a verb.
##
## E at a stand opens the trading screen (Tab opens just your own bag). While a screen is open the town carries on;
## the screen stack has the controls and the mouse. Walk away from the stand, or press E again, to close it. This turns
## what the screen asks for into calls on the model (World.commerce) and hands the answer back to show.
class_name InteractionController
extends Node

## Q at someone who will talk to you (Mr. Nobody, or the banker with the letter), close enough.
signal talk_requested(who: Drone)
## E at a vehicle's door, when the game says the hero may get on.
signal board_requested
signal place_requested(item: String)  # a tent or a barrel fire from the bag: to put down (see PlacementController)
## Set by the game: what the prompt says about getting on something right now ("E   board tram 11"), or "" if nothing can be
## boarded.
var board_prompt := func() -> String: return ""

const CLOSE_AT := 7.0  # walk this far from the stand and the screen closes itself

## One thing the hero can do. `action` is the input action that does it ("interact" or "chat").
class Verb:
	var action: String
	var prompt: Callable  # () -> String: what to show, or "" if this doesn't apply now
	var act: Callable     # () -> void

	func _init(a: String, p: Callable, d: Callable) -> void:
		action = a
		prompt = p
		act = d


var world: World
var player: PlayerController
var hud: Hud
var screen: InventoryScreen  # (a stand's, a tent city's, or just the hero's own)
var aim: Aim

var _verbs: Array[Verb] = []
var _refresh_in := 0.0


func setup(w: World, p: PlayerController, h: Hud, s: InventoryScreen) -> InteractionController:
	world = w
	player = p
	hud = h
	screen = s
	aim = Aim.new(p, w)
	name = "Interaction"
	screen.buy_requested.connect(_on_buy)
	screen.make_requested.connect(func(m: Machine, item: String):
		var why := world.levels.switch_to(m, item)
		screen.refresh("The %s is making %s now." % [m.display_name().to_lower(), item.replace("_", " ")] if why == "" else why))
	screen.use_requested.connect(_on_use)
	screen.unequip_requested.connect(func(item: String): screen.refresh(world.loadout.unequip(item).text))
	screen.craft_requested.connect(func(item: String): screen.refresh(world.crafting.craft(item).text))
	screen.add_tent_requested.connect(func(tent: Machine, role: String): screen.refresh(world.commerce.put_up_tent(tent, role).text))
	screen.warm_requested.connect(func(tent: Machine): screen.refresh(world.commerce.warm_at(tent)))
	_build_verbs()
	return self


## The verbs, most specific first.
func _build_verbs() -> void:
	_verbs = [
		Verb.new("interact",
			func() -> String:
				var m := aim.machine()
				return "E   open the %s" % m.display_name().to_lower() if m != null else "",
			func(): open(aim.machine())),
		Verb.new("interact",
			func() -> String:
				var pickup := aim.pickup()
				return pickup.prompt if pickup != null else "",
			func(): aim.pickup().take()),
		Verb.new("interact",
			func() -> String: return board_prompt.call(),
			func(): board_requested.emit()),
	]


## The stand the crosshair is on, if it is close enough to use.
func aimed_machine() -> Machine:
	return aim.machine()


## Adds a verb after the ones there are (a feature's own: the story's talks are added this way, see StoryVerbs).
func add_verb(action: String, prompt: Callable, act: Callable) -> void:
	_verbs.append(Verb.new(action, prompt, act))


func aimed_pickup() -> GunPickupView:
	return aim.pickup()


func open(m: Machine) -> void:
	screen.open(world, m)
	hud.show_prompt("")  # (the screen stack takes the controls and the mouse)


## Opens just your own inventory (Tab).
func open_player() -> void:
	open(null)


func _process(delta: float) -> void:
	if screen.visible:
		var m := screen.machine
		var reach := CLOSE_AT + (m.residence.row_length() if m != null and m.residence != null else 0.0)  # (a tent city's whole row)
		if m != null and player.ground_pos().distance_to(m.pos) > reach:
			screen.close()
			return
		_refresh_in -= delta
		if _refresh_in <= 0.0:
			_refresh_in = 0.25
			screen.refresh()
		return
	var shown := {}  # action -> the prompt of the first verb for it that applies: each key says what it would do
	if player.controls_enabled:
		for v in _verbs:
			if not shown.has(v.action):
				var text: String = v.prompt.call()
				if text != "":
					shown[v.action] = text
	hud.show_prompt("      ".join(shown.values()))


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("inventory"):
		if screen.visible:
			screen.close()
		elif player.controls_enabled or player.is_seated():  # (the bag can be opened from a seat in a vehicle too: to eat and drink on the way)
			open_player()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("interact") and screen.visible:
		screen.close()
		get_viewport().set_input_as_handled()
	elif player.controls_enabled and not screen.visible:
		for action in ["interact", "chat"]:
			if e.is_action_pressed(action) and _do(action):
				get_viewport().set_input_as_handled()
				return


## Does the first verb for `action` that applies. Returns whether there was one.
func _do(action: String) -> bool:
	for v in _verbs:
		if v.action == action and v.prompt.call() != "":
			v.act.call()
			return true
	return false


func _on_buy(m: Machine, item: String) -> void:
	screen.refresh(world.commerce.buy(m, item).text)


## Right-click in the bag: what it does is the item's to say (ItemDef.use). Putting something down closes the bag and hands over
## to the ghost (PlacementController, through `place_requested`).
func _on_use(item: String) -> void:
	match Catalog.item(item).use():
		"equip":
			screen.refresh(world.loadout.equip(item).text)
		"consume":
			screen.refresh(world.commerce.consume(item).text)
		"place":
			screen.close()
			place_requested.emit(item)
		_:
			screen.refresh("You can't use that.")
