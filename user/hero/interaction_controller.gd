## CONTROLLER. What the hero can do to what they are looking at, as a short list of verbs, all done with the left click. Each
## verb has a prompt that is empty when it doesn't apply right now, and an action; those that use a thing ("interact") come
## before those said or given ("chat"). Every frame the first that applies shows its prompt. Adding something to do (a door,
## a lever) is adding a verb.
##
## A click at a stand opens the trading screen (Tab opens just your own bag). While a screen is open the town carries on;
## the screen stack has the controls and the mouse. Walk away from the stand, or press Tab or Esc, to close it. This turns
## what the screen asks for into calls on the model (World.commerce) and hands the answer back to show.
class_name InteractionController
extends Node

## A click on someone who will talk to you (Mr. Nobody, or the banker with the letter), close enough.
signal talk_requested(who: Drone)
## A click at a vehicle's door, when the game says the hero may get on.
signal board_requested
signal place_requested(item: String)  # a tent or a barrel fire from the bag: to put down (see PlacementController)
signal place_worker_requested(city: Machine, role: String)  # and a new worker's stall (the same ghost)
## Set by the game: what the prompt says about getting on something right now ("board tram 11"), or "" if nothing can be
## boarded.
var board_prompt := func() -> String: return ""

const CLOSE_AT := 7.0  # walk this far from the stand and the screen closes itself

## One thing the hero can do. `action` says which comes first: "interact" (use a thing) before "chat" (say, give).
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
	screen.move_requested.connect(_on_move)
	screen.take_requested.connect(func(bin: WasteBin, item: String): screen.refresh(world.commerce.take_from(bin, item).text))
	screen.drink_requested.connect(func(tap: WasteBin): screen.refresh(world.foraging.drink(tap).text))
	screen.unequip_requested.connect(func(item: String): screen.refresh(world.loadout.unequip(item).text))
	screen.craft_requested.connect(func(item: String): screen.refresh(world.crafting.craft(item).text))
	screen.add_tent_requested.connect(_on_add_tent)
	screen.warm_requested.connect(func(tent: Machine): screen.refresh(world.commerce.warm_at(tent)))
	_build_verbs()
	return self


## A worker chosen at the tent screen: someone with a stall is placed by hand (the screen closes for the ghost:
## PlacementController), anyone else just gets their tent.
func _on_add_tent(tent: Machine, role: String) -> void:
	if not Lodging.by_hand(role):
		screen.refresh(world.commerce.put_up_tent(tent, role).text)
		return
	var why := world.commerce.why_no_money(tent)
	if why != "":
		screen.refresh(why)
		return
	screen.close()
	place_worker_requested.emit(tent, role)


## The verbs, most specific first.
func _build_verbs() -> void:
	_verbs = [
		Verb.new("interact",
			func() -> String:
				var on := aim.locker()
				if on.is_empty():
					return ""
				var c := Lockers.output_of(on.machine, on.item) if on.out else Lockers.for_raw(on.machine, on.item)
				return "" if c.is_empty() else ("buy from the %s %s" if on.out else "fill the %s %s") % [c.name, c.vessel],
			func(): open_locker(aim.locker())),
		Verb.new("interact",
			func() -> String:
				var m := aim.machine()
				return "open the %s" % m.display_name().to_lower() if m != null else "",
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


## Adds a verb after the ones there are (a feature's own: the story's talks are added this way, see StoryVerbs); `first`, ahead of them:
## for one that must win over the stand it is done at (bottles at a depot, whose kiosk is a sorting line to open too).
func add_verb(action: String, prompt: Callable, act: Callable, first := false) -> void:
	if first:
		_verbs.push_front(Verb.new(action, prompt, act))
	else:
		_verbs.append(Verb.new(action, prompt, act))


func aimed_pickup() -> GunPickupView:
	return aim.pickup()


func open(m: Machine) -> void:
	screen.open(world, m)
	hud.show_prompt("")  # (the screen stack takes the controls and the mouse)


## Opens a bin or a tap like a chest: its stock on the right, to take from.
func open_bin(bin: WasteBin) -> void:
	screen.open(world, null, bin)
	hud.show_prompt("")


## Opens one of a stand's lockers (Aim.locker): what is in it on the right, the bag on the left, to fill it from or to buy.
func open_locker(on: Dictionary) -> void:
	if on.out:
		screen.open(world, null, null, null, "", on.machine)
	else:
		screen.open(world, null, null, on.machine, on.item)


## Opens just your own inventory (Tab).
func open_player() -> void:
	open(null)


func _process(delta: float) -> void:
	if screen.visible:
		var m := screen.stand()
		var reach := CLOSE_AT + (m.residence.row_length() if m != null and m.residence != null else 0.0)  # (a tent city's whole row)
		if m != null and player.ground_pos().distance_to(m.pos) > reach:
			screen.close()
			return
		if screen.container != null and player.ground_pos().distance_to(screen.container.pos) > Foraging.REACH + 2.0:
			screen.close()
			return
		_refresh_in -= delta
		if _refresh_in <= 0.0:
			_refresh_in = 0.25
			screen.refresh()
		return
	var shown := ""
	if player.controls_enabled:
		var found := _applying()
		if not found.is_empty():
			shown = "Click   " + str(found[0].text)
	hud.show_prompt(shown)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("inventory"):
		if screen.visible:
			screen.close()
		elif player.controls_enabled or player.is_seated():  # (the bag can be opened from a seat in a vehicle too: to eat and drink on the way)
			open_player()
		get_viewport().set_input_as_handled()
	elif player.controls_enabled and not screen.visible:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and click():
			get_viewport().set_input_as_handled()  # (the left button is the hand up close: the gun does not spray then)


# The verbs that apply right now, as [{text, act}]: what uses a thing first ("interact"), then what is said or given ("chat").
func _applying() -> Array:
	var out: Array = []
	for action in ["interact", "chat"]:
		for v in _verbs:
			if v.action == action:
				var text: String = v.prompt.call()
				if text != "":
					out.append({"text": text, "act": v.act})
	return out


## The left click: does the first thing that applies to what is faced and close, and says whether there was one. Where that
## opened a stand, whatever else applied there (talk to the owner) is offered as buttons on its screen.
func click() -> bool:
	var found := _applying()
	if found.is_empty():
		return false
	found[0].act.call()
	if screen.visible and screen.machine != null:
		screen.offer(found.slice(1))
	return true


## Does the first verb for `action` that applies. Returns whether there was one.
func _do(action: String) -> bool:
	for v in _verbs:
		if v.action == action and v.prompt.call() != "":
			v.act.call()
			return true
	return false


func _on_buy(m: Machine, item: String) -> void:
	screen.refresh(world.commerce.buy(m, item).text)


# A click on something in the bag while a container or a stand is open: it goes across, if that side takes it. Returns whether
# it was taken as a move (there was somewhere for it to go).
func _move(item: String) -> bool:
	if screen.container != null and item == screen.container.item and screen.container.kind != "fountain":  # (a bin open: put it in)
		screen.refresh(world.commerce.put_in(screen.container, item).text)
		return true
	if screen.intake != null and item == screen.intake_raw:  # (a stand's container open: fill it)
		screen.refresh(world.commerce.deliver(screen.intake, item).text)
		return true
	var stand: Machine = screen.stand()
	var home := Lockers.for_raw(stand, item) if stand != null else {}
	if not home.is_empty():
		screen.refresh("That goes in the %s %s, beside the stand." % [home.name, home.vessel])
		return true
	if screen.machine != null and screen.machine.input.caps.has(item):  # (a stand open that wants it: haul it in)
		screen.refresh(world.commerce.deliver(screen.machine, item).text)
		return true
	return false


# A left click in the bag: across if it can go, else the screen says it has nowhere to go (a click is never a use: that is the
# right button's).
func _on_move(item: String) -> void:
	if not _move(item) and (screen.container != null or screen.machine != null or screen.intake != null or screen.outlet != null):
		screen.refresh("Nothing here takes %s." % item.replace("_", " "))


## Right-click in the bag: what it does is the item's to say (ItemDef.use). Putting something down closes the bag and hands over
## to the ghost (PlacementController, through `place_requested`).
func _on_use(item: String) -> void:
	if _move(item):
		return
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


## Is the hero's hand busy: is there something faced and in reach that a click would use (a stand, a bin, a tap, the depot,
## someone in melee range)? Then the click is that, and the gun does not spray (GunController.hand).
func pointing() -> bool:
	if not player.controls_enabled or screen.visible:
		return false
	for v in _verbs:
		if (v.action == "interact" or v.action == "chat") and v.prompt.call() != "":
			return true
	return false
