## CONTROLLER. The hero's way of using the taxi (Taxis): at the taxi, or at the stand it waits at, E takes them to the other
## stand, or where there is more than one to go to, the number keys pick it from the list in the prompt; at a stand it is away
## from, E calls it over. The ride itself is RideController's. What it offers is the interaction prompt's (`prompt`), and doing
## it is `use`.
class_name TaxiController
extends Node

const BOARD_REACH := 3.6   # metres from the door's kerb point the hero may get in from
const STAND_REACH := 5.0   # metres from a stand's sign the hero may use it from

var world: World
var player: PlayerController
var hud: Hud
var rides: RideController
var view: TaxiView


func setup(w: World, p: PlayerController, h: Hud, r: RideController, v: TaxiView) -> TaxiController:
	world = w
	player = p
	hud = h
	rides = r
	view = v
	name = "TaxiController"
	return self


## What the hero can do about the taxi here: {ride: the stands it can take them to} or {call: the stand to fetch it to}, or {}.
func _offer() -> Dictionary:
	var taxis := world.taxis
	if not taxis.open or taxis.cab() == null or rides.riding or not world.hero.is_on_foot() or world.player.unconscious() or not player.controls_enabled:
		return {}
	var at := player.ground_pos()
	var near := taxis.stands.filter(func(s): return at.distance_to(s.sign) <= STAND_REACH)
	var cab := taxis.cab()
	if cab.state != Vehicle.State.DRIVING:
		view.door_toward(player.global_position)
		var door := view.kerb_point()
		if at.distance_to(Vector2(door.x, door.z)) <= BOARD_REACH or near.any(func(s): return taxis.here(s.at)):
			var to := taxis.destinations(cab.pos)
			return {"ride": to} if not to.is_empty() else {}
	return {"call": near[0]} if not near.is_empty() else {}


## What the interaction prompt says ("" when there is nothing to do).
func prompt() -> String:
	var offer := _offer()
	if offer.has("ride"):
		var to: Array = offer.ride
		if to.size() == 1:
			return "E   take the taxi to %s" % to[0].name
		var picks := range(to.size()).map(func(i): return "%d   %s" % [i + 1, to[i].name])
		return "Taxi to:   %s" % "      ".join(PackedStringArray(picks))
	if not offer.has("call"):
		return ""
	if world.taxis.cab().state == Vehicle.State.DRIVING:
		return "A taxi is on its way (about %d s)" % world.taxis.seconds_left()
	return "E   call a taxi"


## The number keys pick from the list.
func _unhandled_key_input(e: InputEvent) -> void:
	var key := e as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var offer := _offer()
	var pick := key.physical_keycode - KEY_1
	if offer.has("ride") and offer.ride.size() > 1 and pick >= 0 and pick < offer.ride.size():
		get_viewport().set_input_as_handled()
		use(pick)


## Does what the prompt offers (`pick`: which of the places it lists); a ride returns when it is over.
func use(pick := -1) -> void:
	var offer := _offer()
	if offer.has("call"):
		var why := world.taxis.call_to(offer.call.at)
		view.kerb_toward = Ground.at(offer.call.sign)
		hud.notify(why if why != "" else "You call a taxi: about %d s." % world.taxis.seconds_left())
		return
	if not offer.has("ride"):
		return
	if pick < 0 and offer.ride.size() > 1:
		hud.notify("Press the number of the place you want.")
		return
	var to: Dictionary = offer.ride[maxi(pick, 0)]
	view.kerb_toward = Ground.at(to.sign)
	await rides.ride(view, world.taxis.cab(), func() -> bool: return world.taxis.ride_to(to.at),
		"The taxi pulls out for %s." % to.name, "%s. Mind the road." % _sentence(to.name), 2.6, 2.0)


func _sentence(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)
