## The taxi service. A taxi has no line: it is told to drive from wherever it is to a point, along the streets (Transit), either
## empty, to fetch someone, or with the hero aboard. A taxi stand is only a named point where it waits to be asked, laid out by
## whoever lays out the map; so calling one from anywhere to anywhere (the phone, to come) is the same two calls with other
## points. For now there is one taxi, and rides are free. It runs once the service is opened (the story: Quests).
class_name Taxis
extends RefCounted

const DERIVED := ["stands"]  # what a save leaves out: laid out with the map (Snapshot)

const CAB := "taxi"      # the taxi's name (Vehicle.name)
const AT_STAND := 8.0    # the taxi is at a place when it stands this near it
const PACE := 0.7        # of its top speed it averages, corners and all: what an arrival is reckoned by

var open := false        # is the service running?
## [{name: String, at: Vector2 (where the taxi stands, at the kerb), sign: Vector2 (where its sign does)}]. The map's: made
## again on every build, so not saved (DERIVED).
var stands: Array = []

var _w: World


func _init(world: World) -> void:
	_w = world


func add_stand(called: String, at: Vector2, sign: Vector2) -> void:
	stands.append({"name": called, "at": at, "sign": sign})


func cab() -> Vehicle:
	return _w.transit.vehicle(CAB)


## Is the taxi standing at `point`?
func here(point: Vector2) -> bool:
	var v := cab()
	return v != null and v.state != Vehicle.State.DRIVING and v.pos.distance_to(point) <= AT_STAND


## The stands it can take someone to from `from`: every one but where they are.
func destinations(from: Vector2) -> Array:
	return stands.filter(func(s): return (s.at as Vector2).distance_to(from) > AT_STAND)


## Why the taxi can't be had for `point` ("" if it can be sent or taken there).
func why_not(point: Vector2) -> String:
	if not open or cab() == null:
		return "No taxi runs yet."
	if cab().state == Vehicle.State.DRIVING:
		return "The taxi is on its way."
	if here(point):
		return "The taxi is here already."
	return ""


## The empty taxi drives to `point`. Returns why not, or "" if it set off.
func call_to(point: Vector2) -> String:
	var why := why_not(point)
	if why == "" and not _w.transit.send(cab(), point, cab().spec().uturn):
		why = "The taxi can't get there."
	return why


## The hero gets in and it takes them to `point`. Whether it set off.
func ride_to(point: Vector2) -> bool:
	return why_not(point) == "" and _w.transit.board(cab(), point, [], false, cab().spec().uturn)


## About how long until the taxi, on its way, gets there.
func seconds_left() -> int:
	var v := cab()
	if v == null or v.state != Vehicle.State.DRIVING or v.path == null:
		return 0
	return ceili((v.path.length - v.s) / (float(v.spec().top) * PACE))
