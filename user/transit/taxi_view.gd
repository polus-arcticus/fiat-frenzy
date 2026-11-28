## VIEW. A taxi you can get into, built from boxes: an ivory estate car, tall enough to sit upright in, with a lit sign on its
## roof, a driver's seat with nobody in it (it drives itself), a bench behind, and a door in each side. Long along its local Z
## (the front is +Z). Which door opens is whoever rides it (door_toward; getting off, the one toward `kerb_toward`).
class_name TaxiView
extends VehicleView

const LENGTH := Vehicle.SPECS.taxi.length
const WIDTH := Vehicle.SPECS.taxi.width
const FLOOR := 0.35
const SILL := 0.55          # the side below the windows, from the floor
const CEILING := 1.9
const DOOR_Z := -0.45       # the back doors' middle, along the car
const DOOR_WIDTH := 1.0
const BODY := Color(0.94, 0.9, 0.76)
const TRIM := Color(0.18, 0.18, 0.2)
const SEAT := Color(0.26, 0.24, 0.3)
const SIGN_COLOR := Color(1.0, 0.8, 0.15)
const SIDES := [-1.0, 1.0]  # local x: -1 is the right, facing the front

var door_open := false
var side := -1.0
var kerb_toward := Vector3.INF  # where the hero is let out toward (a stand's sign): set by whoever drives the ride

var _solid: StaticBody3D
var _doors := {}  # side -> its panel
var _tween: Tween


func setup(at: Vector2, yaw: float) -> TaxiView:
	name = "Taxi"
	place(at, yaw)
	_solid = StaticBody3D.new()  # you cannot walk through it, and a bill fired at it stops
	_solid.name = "Solid"
	_solid.set_meta(CABIN, self)
	_solid.collision_layer = 1
	_solid.collision_mask = 0
	add_child(_solid)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(WIDTH, 0.8, LENGTH)
	shape.shape = box
	shape.position = Vector3(0, 0.55, 0)
	_solid.add_child(shape)
	_body()
	_seats()
	_roof()
	_wheels()
	return self


func _body() -> void:
	Look.box(self, Vector3(WIDTH, 0.12, LENGTH - 0.2), Vector3(0, FLOOR - 0.06, 0), TRIM)                      # the floor
	Look.box(self, Vector3(WIDTH, 0.5, 1.15), Vector3(0, FLOOR + 0.25, LENGTH * 0.5 - 0.58), BODY)             # the bonnet
	Look.box(self, Vector3(WIDTH, SILL, 0.5), Vector3(0, FLOOR + SILL * 0.5, -LENGTH * 0.5 + 0.25), BODY)      # the back
	for s in SIDES:
		var x: float = s * (WIDTH * 0.5 - 0.04)
		for span in [[DOOR_Z + DOOR_WIDTH * 0.5, LENGTH * 0.5 - 1.15], [-LENGTH * 0.5 + 0.5, DOOR_Z - DOOR_WIDTH * 0.5]]:  # either side of the door
			Look.box(self, Vector3(0.08, SILL, span[1] - span[0]), Vector3(x, FLOOR + SILL * 0.5, (span[0] + span[1]) * 0.5), BODY)
		var door := Node3D.new()
		door.position = Vector3(s * WIDTH * 0.5, 0.0, DOOR_Z)
		add_child(door)
		Look.box(door, Vector3(0.06, SILL, DOOR_WIDTH - 0.03), Vector3(0, FLOOR + SILL * 0.5, 0), BODY)
		Look.box(door, Vector3(0.065, 0.08, DOOR_WIDTH - 0.03), Vector3(0, FLOOR + SILL - 0.1, 0), TRIM)
		_doors[s] = door
	for x in [-0.6, 0.6]:  # lamps, front and back
		Look.box(self, Vector3(0.26, 0.12, 0.05), Vector3(x, FLOOR + 0.3, LENGTH * 0.5 + 0.01), Color(1.0, 0.95, 0.7))
		Look.box(self, Vector3(0.22, 0.12, 0.05), Vector3(x, FLOOR + 0.35, -LENGTH * 0.5 - 0.01), Color(0.8, 0.15, 0.1))


func _seats() -> void:
	Look.box(self, Vector3(WIDTH - 0.2, 0.14, 0.5), Vector3(0, FLOOR + 0.32, -1.1), SEAT)       # the bench
	Look.box(self, Vector3(WIDTH - 0.2, 0.55, 0.12), Vector3(0, FLOOR + 0.7, -1.4), SEAT)
	Look.box(self, Vector3(0.5, 0.14, 0.45), Vector3(0.45, FLOOR + 0.32, 0.3), SEAT)           # the driver's seat
	Look.box(self, Vector3(0.5, 0.55, 0.1), Vector3(0.45, FLOOR + 0.7, 0.05), SEAT)
	Look.box(self, Vector3(0.34, 0.03, 0.34), Vector3(0.45, FLOOR + 0.75, 0.85), TRIM, Vector3(0.6, 0, 0))  # and the wheel


func _roof() -> void:
	for x in [-WIDTH * 0.5 + 0.05, WIDTH * 0.5 - 0.05]:
		for z in [-LENGTH * 0.5 + 0.12, DOOR_Z - DOOR_WIDTH * 0.5, DOOR_Z + DOOR_WIDTH * 0.5, LENGTH * 0.5 - 1.2]:
			Look.box(self, Vector3(0.07, CEILING - FLOOR - SILL, 0.07), Vector3(x, (FLOOR + SILL + CEILING) * 0.5, z), TRIM)
	Look.box(self, Vector3(WIDTH, 0.1, LENGTH - 1.3), Vector3(0, CEILING + 0.05, -0.55), BODY)
	Look.box(self, Vector3(0.7, 0.22, 0.3), Vector3(0, CEILING + 0.21, -0.3), SIGN_COLOR)
	for face in [-1.0, 1.0]:
		var l := Look.label3d(self, "TAXI", Vector3(0, CEILING + 0.21, -0.3 + face * 0.16), 40, 60.0)
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.fixed_size = false
		l.pixel_size = 0.004
		l.no_depth_test = false
		l.modulate = TRIM
		l.rotation.y = 0.0 if face > 0.0 else PI


func _wheels() -> void:
	for x in [-WIDTH * 0.5, WIDTH * 0.5]:
		for z in [1.45, -1.55]:
			Look.box(self, Vector3(0.2, 0.62, 0.62), Vector3(x, 0.31, z), TRIM)


func floor_height() -> float:
	return FLOOR


func ceiling_height() -> float:
	return CEILING


func seat_local() -> Vector3:
	return Vector3(side * 0.35, FLOOR, -0.95)


func kerb_point() -> Vector3:
	return to_global(Vector3(side * (WIDTH * 0.5 + 0.9), 0.0, DOOR_Z))


func doorway_point() -> Vector3:
	return to_global(Vector3(side * (WIDTH * 0.5 - 0.2), FLOOR, DOOR_Z))


func door_toward(from: Vector3) -> void:
	var right := 1.0 if to_local(from).x >= 0.0 else -1.0
	if right != side:
		if door_open:
			close_door()
		side = right


func door_to_alight() -> void:
	if kerb_toward.is_finite():
		door_toward(kerb_toward)


func open_door() -> Tween:
	door_open = true
	return _slide(DOOR_Z - DOOR_WIDTH)


func close_door() -> Tween:
	door_open = false
	return _slide(DOOR_Z)


# The door on `side` slides back along the car (or home again); the other stays shut.
func _slide(to: float) -> Tween:
	if _tween != null:
		_tween.kill()
	for s in SIDES:
		if s != side:
			(_doors[s] as Node3D).position.z = DOOR_Z
	if not is_inside_tree():
		(_doors[side] as Node3D).position.z = to
		return null
	_tween = create_tween()
	_tween.tween_property(_doors[side], "position:z", to, 0.6)
	return _tween
