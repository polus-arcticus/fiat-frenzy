## The upgrade rooms: where the gun that has been earned is fitted (GunTree.fit), at a bench with a cradle in it. An ordinary
## world's branch doors (BankBranches) all lead to one room of its own, in a zone of its own far off the map, and the way back
## is to the door the hero came in by. The story has its own room upstairs at the ECB (Scenario), reached by its lift: its
## bench is listed here with the rest. Doors, benches and room are laid out by the landing on every build; only where the hero
## came in from is saved.
class_name Banks
extends RefCounted

const DERIVED := ["doors", "benches", "room"]  # what a save leaves out: laid out by the landing (Snapshot)

const ZONE := "bank.room"
const HALF := Vector2(8.0, 7.0)  # half the room's width (x) and depth (y)
const AWAY := 3000.0             # metres off the world's first corner that the room stands
const DOOR_REACH := 2.4
const BENCH_REACH := 2.8
const BENCH := Vector2(1.8, 3.4)  # the bench in a room: x from its middle, y from its back wall (UpgradeRoomView)

var doors: Array = []            # [{at, facing, name, building}]
var benches: Array[Vector2] = []
var room := {}                   # {centre, half, enter, exit}: the branches' room, or {} if the world has no branch
var came_at := Vector2.ZERO      # where the hero stood going in (saved)
var came_yaw := 0.0              # and which way they will face coming out (saved)

var _w: World


func _init(world: World) -> void:
	_w = world


## Where the bench stands in a room of `half` size round `centre`.
static func bench_in(centre: Vector2, half: Vector2) -> Vector2:
	return centre + Vector2(BENCH.x, BENCH.y - half.y)


## Lays out `branch_doors` and, if there are any, the room they lead to, off the corner of `bounds` (all the world's tiles).
func build(branch_doors: Array, bounds: Rect2) -> void:
	doors = branch_doors
	if doors.is_empty():
		return
	var c := bounds.position - Vector2.ONE * AWAY
	room = {"centre": c, "half": HALF, "enter": c + Vector2(0.0, HALF.y - 3.6), "exit": c + Vector2(0.0, HALF.y - 0.6)}
	benches.append(bench_in(c, HALF))
	_w.zones.regions[ZONE] = Rect2(c - HALF - Vector2(12, 12), (HALF + Vector2(12, 12)) * 2.0)
	_w.heating.add_building(PackedVector2Array([c - HALF, c + Vector2(HALF.x, -HALF.y), c + HALF, c + Vector2(-HALF.x, HALF.y)]))


## Is the hero up in the branches' room?
func inside() -> bool:
	return _w.player != null and _w.player.zone == ZONE


## The branch door the hero is at, or {}.
func door_near(at: Vector2) -> Dictionary:
	for d in doors:
		if at.distance_to(d.at) <= DOOR_REACH:
			return d
	return {}


func exit_near(at: Vector2) -> bool:
	return not room.is_empty() and inside() and at.distance_to(room.exit) <= DOOR_REACH


func bench_near(at: Vector2) -> bool:
	return benches.any(func(b): return at.distance_to(b) <= BENCH_REACH)


## The hero goes in by `door`. Returns where they now stand.
func enter(door: Dictionary) -> Vector2:
	var out: Vector2 = door.facing
	came_at = _w.player.pos
	came_yaw = atan2(-out.x, -out.y)  # (facing the street)
	return _put(room.enter, ZONE)


## And out again, to where they came from. Returns it.
func leave() -> Vector2:
	return _put(came_at, _w.zones.zone_for(came_at, ZONE))


## After a save is loaded: a hero saved up in the room stands in it, wherever this build has put it.
func settle() -> void:
	if inside() and not room.is_empty() and not (_w.zones.regions[ZONE] as Rect2).has_point(_w.player.pos):
		_put(room.enter, ZONE)


func _put(at: Vector2, zone: String) -> Vector2:
	_w.player.pos = at
	_w.player.zone = zone
	return at
