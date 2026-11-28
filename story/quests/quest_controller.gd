## CONTROLLER. The player's side of quests: talking to the story's people (Q) and taking the story's rides (E). What is
## said, what it does, which rides there are and when are the book's (QuestBook), read through the model (Quests); this opens
## the dialogue, takes and gives back the controls, plays the rides, and smokes a broken-down vehicle.
class_name QuestController
extends Node

var world: World
var player: PlayerController
var hud: Hud
var dialogue: DialogueScreen
var game: Node  # has `sim` (a SimLoop)
var fade: FadeScreen
var rides: RideController  # (the ride itself: the door, the walk, the seat)
## Skip the waiting in the fades and captions (tests and tools).
var fast := false:
	set(v):
		fast = v
		if rides != null:
			rides.fast = v
var riding: bool:
	get:
		return rides != null and rides.riding

const BOARD_REACH := 6.0
const SMOKE_AT := Vector3(0.0, 3.4, 0.0)  # where a broken-down vehicle smokes from: a tram's roof, at the pantograph

var _smoke := {}   # vehicle's name -> its smoke
var _reading := ""  # whose piece is being read (a speaker): heard out, it does what their rule says


func setup(w: World, p: PlayerController, h: Hud, d: DialogueScreen, g: Node, f: FadeScreen, r: RideController = null) -> QuestController:
	world = w
	player = p
	hud = h
	dialogue = d
	game = g
	fade = f
	rides = r
	name = "QuestController"
	return self


## The view of the vehicle called `called` (null before it is drawn).
func view_of(called: String) -> VehicleView:
	return get_tree().get_first_node_in_group(VehicleView.CABIN + "_" + called) as VehicleView


## Q at one of the story's people: what their rule has them say, read through or said in passing.
func talk(who: Drone) -> void:
	var speaker := world.quests.speaker_of(who)
	if speaker == "" or dialogue.visible or not player.controls_enabled:
		return
	var rule := world.quests.talk_rule(speaker)
	if rule.is_empty():
		return
	var quest := QuestBook.quest(rule.quest)
	if rule.has("read"):
		_reading = speaker
		_start_reading(who, quest[rule.read])
	else:
		world.chatter.say_line(who, quest[rule.say])


func _start_reading(d: Drone, lines: Array) -> void:
	dialogue.handler = self
	game.sim.hold("quest")
	hud.show_prompt("")
	player.look_toward(Vector3(d.pos.x, 1.55, d.pos.y))
	dialogue.read(_speaker(d), lines)


## Who is talking, for the dialogue's heading: their name and what they do.
func _speaker(d: Drone) -> String:
	var job := world.profession_of(d)
	return d.label if job == "" else "%s  ·  %s" % [d.label, job]


## The piece has been read through.
func dialogue_finished() -> void:
	world.quests.hear(_reading)
	dialogue.close()


func dialogue_closed() -> void:
	_reading = ""
	game.sim.hold("quest", false)


## Can the hero get on something of the story's now?
func can_board() -> bool:
	return boardable() != ""


## The ride the hero could take now (a ride's id), or "": one whose conditions hold, its vehicle standing, at its door. Not
## while out cold or on the bike.
func boardable() -> String:
	if riding or not world.hero.is_on_foot() or world.player.unconscious() or not player.controls_enabled:
		return ""
	for row in QuestBook.rows("rides"):
		if not world.quests.all(row.when):
			continue
		var model := world.transit.vehicle(row.vehicle)
		var view := view_of(row.vehicle)
		if model == null or view == null or model.state == Vehicle.State.DRIVING:
			continue
		view.door_toward(player.global_position)
		if player.global_position.distance_to(view.kerb_point()) <= BOARD_REACH:
			return row.id
	return ""


## What the interaction prompt says about getting on.
func board_prompt() -> String:
	var row := _row(boardable())
	return row.get("prompt", "")


## Gets on what the prompt offers; returns when the ride is over.
func board() -> void:
	await ride(boardable())


## The ride `id`, along its vehicle's line to the stop it names (the next, unless it does). RideController plays it: the door,
## the walk, the seat, the walk off. Arriving sets the ride's flag.
func ride(id: String) -> void:
	var row := _row(id)
	if row.is_empty():
		return
	var model := world.transit.vehicle(row.vehicle)
	var view := view_of(row.vehicle)
	if view == null or model == null or model.line == null:
		return
	var to := model.line.stop_called(row.to) if row.has("to") else -1
	if row.has("to") and to < 0:
		return
	var says: Array = row.says if row.has("says") else row.says_by_stop.get(str(model.line.stops[model.next_stop()].name), ["", ""])
	var go := func() -> bool: return world.transit.ride(model, row.get("flag", ""), to)
	await rides.ride(view, model, go, says[0], says[1], row.walk, row.off)


func _row(id: String) -> Dictionary:
	for row in QuestBook.rows("rides"):
		if row.id == id:
			return row
	return {}


## A broken-down vehicle smokes for as long as the book says.
func _process(_delta: float) -> void:
	for id in QuestBook.ids():
		var smoke: Dictionary = QuestBook.quest(id).get("smoke", {})
		if smoke.is_empty():
			continue
		var broken := world.quests.all(smoke.when)
		var view := view_of(smoke.vehicle)
		if broken and not _smoke.has(smoke.vehicle) and view != null:
			_smoke[smoke.vehicle] = Effects.smoke(view, SMOKE_AT)
		elif not broken and _smoke.has(smoke.vehicle):
			_smoke[smoke.vehicle].queue_free()
			_smoke.erase(smoke.vehicle)


## Is anything smoking (tests and tools)?
func smoking() -> bool:
	return not _smoke.is_empty()
