## CONTROLLER. Everything on this map the hero can get on, behind one prompt and one way to board: any rides the landing has of
## its own, which come first (`add_first`), then the vehicles that run on a line (each drawn, with the hero's way on and off:
## LineRideController), then the taxi. The ride itself is RideController's.
class_name RideHub
extends Node

var world: World
var rides: RideController
var line_views: Array[VehicleView] = []  # the vehicles that run on a line (a tile's train, a tram), drawn
var line_riders: Array[LineRideController] = []  # and the hero's way on and off each
var taxi: TaxiController   # the hero's way with the taxi (null if the map has none)

var _player: PlayerController
var _hud: Hud
var _host: Node  # what the views and riders are added to
var _loop: SimLoop
var _landing: TileLanding
var _line_nodes: Array[Node] = []  # everything drawn or made for the lines (made again when they change)
var _first: Array = []  # [{prompt: Callable, board: Callable}]


func setup(w: World, p: PlayerController, h: Hud, host: Node, loop: SimLoop, landing: TileLanding, r: RideController) -> RideHub:
	world = w
	_player = p
	_hud = h
	_host = host
	_loop = loop
	_landing = landing
	rides = r
	name = "RideHub"
	return self


## A way of boarding that comes before the lines' and the taxi's: `prompt` says what it offers ("" for nothing), `board` takes
## it and returns when the ride is over.
func add_first(prompt: Callable, board: Callable) -> void:
	_first.append({"prompt": prompt, "board": board})


## The lines' vehicles and the taxi, drawn, with the hero's ways on them.
func build() -> void:
	_build_lines()
	_build_taxi()


## The lines' views made again, for a world whose lines have changed.
func rebuild_lines() -> void:
	for n in _line_nodes:
		_host.remove_child(n)
		n.queue_free()
	_line_nodes.clear()
	line_views.clear()
	line_riders.clear()
	_build_lines()


## What the interaction prompt says about getting on anything here ("" when there is nothing to get on).
func prompt() -> String:
	for way in _first:
		if way.prompt.call() != "":
			return way.prompt.call()
	for r in line_riders:
		if r.prompt() != "":
			return r.prompt()
	return taxi.prompt() if taxi != null else ""


## Gets on whatever the prompt offers, and returns when the ride is over.
func board() -> void:
	for way in _first:
		if way.prompt.call() != "":
			await way.board.call()
			return
	for r in line_riders:
		if r.prompt() != "":
			await r.board()
			return
	if taxi != null:
		await taxi.use()


# Every vehicle that runs on a line (Transit.add_on: a tile's train, the story's trams), but for the landing's own: its car,
# signed with its line's name, the hero's way on and off, and a tram's line's stop signs.
func _build_lines() -> void:
	for model in world.vehicles:
		if model.line == null or model.name in _landing.own_rides():
			continue
		var livery := {"sign": model.line.name, "colour": model.line.colour}
		var view: VehicleView = TramView.new() if model.kind in ["tram", "train"] else BusView.new()
		view.on_ground = true  # (set before it follows: it stands on the land of a tile's hills)
		view.call("setup", model.pos, VehicleView._yaw_of(model.heading), livery)
		if model.kind == "tram":
			for k in model.line.stops.size():
				_keep(TramStopView.new().setup(model.line, k))
		view.follow(model, _loop)
		_keep(view)
		line_views.append(view)
		var rider := LineRideController.new().setup(world, _player, rides, view, model)
		rider.held = _landing.held.bind(world, model.name)
		_keep(rider)
		line_riders.append(rider)


# Adds a node made for the lines.
func _keep(node: Node) -> void:
	_host.add_child(node)
	_line_nodes.append(node)


# The taxi, where the map has one (Taxis): its car, its stands' signs, and the hero's way with it.
func _build_taxi() -> void:
	var model := world.taxis.cab()
	if model == null:
		return
	var view := TaxiView.new()
	view.on_ground = true
	view.setup(model.pos, VehicleView._yaw_of(model.heading))
	view.follow(model, _loop)
	_host.add_child(view)
	for stand in world.taxis.stands:
		_host.add_child(TaxiStandView.new().setup(stand))
	taxi = TaxiController.new().setup(world, _player, _hud, rides, view)
	_host.add_child(taxi)
