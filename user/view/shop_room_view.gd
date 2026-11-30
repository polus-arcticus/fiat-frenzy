## VIEW. What a shop's room is dressed with, whatever it sells: a sign over the door, a doormat and a rug, and warm lights, so
## the inside reads in daylight and at night; and the room's own frame to put things in. The building, door and floor come
## from CityBuilder, and the counter from MachineView.
class_name ShopRoomView
extends Node3D

var shop: Machine
var _door := Vector2.ZERO
var _along := Vector2.RIGHT
var _inward := Vector2.DOWN


## Opens the room of `m` at `layout` (MapSites.plan_door), signed `sign` on a board of `board_colour` trimmed in `trim`.
func _open(layout: Dictionary, m: Machine, sign: String, board_colour: Color, trim: Color) -> void:
	shop = m
	_door = layout.door
	_along = layout.along
	_inward = layout.inward
	var out: Vector2 = layout.out
	# the sign, on the wall over the door, facing the street
	var sign_pos := _at(0.0, -0.12)
	var board := Node3D.new()
	board.position = Vector3(sign_pos.x, 3.5, sign_pos.z)
	board.rotation.y = atan2(out.x, out.y)
	add_child(board)
	Look.box(board, Vector3(3.6, 0.6, 0.12), Vector3.ZERO, board_colour)
	Look.box(board, Vector3(3.7, 0.05, 0.14), Vector3(0, 0.32, 0), trim)
	Look.label3d(board, sign, Vector3(0, 0, 0.1), 46, 70.0)


## A doormat inside the door and a rug in the middle of the floor, `lift` off the ground.
func _carpets(mat: Color, rug: Color, lift := 0.0) -> void:
	_box(Vector3(2.6, 0.03, 1.2), 0.0, 0.7, mat, lift)
	_box(Vector3(5.0, 0.02, 4.0), 0.0, 6.0, rug, lift)


func _lights() -> void:
	for spot in [Vector2(0, 3.5), Vector2(-5, 8), Vector2(5, 8), Vector2(0, 12)]:
		var l := OmniLight3D.new()
		var p := _at(spot.x, spot.y)
		l.position = Vector3(p.x, 3.4, p.z)
		l.omni_range = 11.0
		l.light_energy = 1.1
		l.light_color = Color(1.0, 0.86, 0.62)
		add_child(l)


## How far in from the door the counter stands (as Scenario puts it).
func _counter_depth() -> float:
	return (shop.pos - _door).dot(_inward)


## The world position `across` along the door's wall and `deep` metres in from it.
func _at(across: float, deep: float) -> Vector3:
	var p := _door + _along * across + _inward * deep
	return Vector3(p.x, 0.0, p.y)


## A box standing `lift` off the floor, square to the room.
func _box(size: Vector3, across: float, deep: float, color: Color, lift := 0.0) -> void:
	var at := _at(across, deep)
	var mi := Look.box(self, size, Vector3(at.x, size.y * 0.5 + lift, at.z), color)
	mi.rotation.y = atan2(_along.x, _along.y)
