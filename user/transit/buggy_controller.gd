## CONTROLLER. The buggies drawn (a BuggyView for each, made as couriers take them up), and the hero's way into the one they
## called from the phone: where it waits, E gets in (the fare is paid then) and it takes them where they picked. What it
## offers is the interaction prompt's (RideHub); the rules are Buggies'.
class_name BuggyController
extends Node

const BOARD_REACH := 3.5  # metres from the buggy the hero may get in from

var world: World
var player: PlayerController
var hud: Hud
var rides: RideController
var views := {}  # vehicle uid -> BuggyView

var _loop: SimLoop
var _host: Node


func setup(w: World, p: PlayerController, h: Hud, r: RideController, host: Node, loop: SimLoop) -> BuggyController:
	world = w
	player = p
	hud = h
	rides = r
	_host = host
	_loop = loop
	name = "BuggyController"
	return self


func _process(_delta: float) -> void:
	for v in world.vehicles:
		if v.kind == "buggy" and not views.has(v.uid):
			var view := BuggyView.new()
			view.on_ground = true
			view.setup(v.pos, VehicleView._yaw_of(v.heading))
			view.follow(v, _loop)
			_host.add_child(view)
			views[v.uid] = view


# The view of the buggy waiting for the hero within reach, or null.
func _waiting_here() -> BuggyView:
	var b := world.buggies
	if not b.waiting() or not rides.can_board():
		return null
	var v := b.cab(b.booked())
	if v == null or not views.has(v.uid) or player.ground_pos().distance_to(v.pos) > BOARD_REACH:
		return null
	return views[v.uid]


func prompt() -> String:
	if _waiting_here() == null:
		return ""
	return "E   get in %s's buggy ($%.2f)" % [world.buggies.booked().shown_name(), world.buggies.booked_fare()]


## Gets in; returns when the ride is over.
func board() -> void:
	var view := _waiting_here()
	if view == null:
		return
	var b := world.buggies
	if world.ledger.player_cash < b.booked_fare():
		hud.notify("The fare is $%.2f and you have $%.2f." % [b.booked_fare(), world.ledger.player_cash])
		return
	var d := b.booked()
	await rides.ride(view, b.cab(d), b.ride, "%s stands on the pedals." % d.shown_name(), "Here you are.", 2.0, 1.6)
