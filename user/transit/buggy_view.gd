## VIEW. A pedal buggy: the driver's bike in front (the driver themselves is drawn by their own view, on its saddle, at the
## buggy's position) and behind it a two-wheeled passenger bench under a canopy, open at the sides. The front is +Z.
class_name BuggyView
extends VehicleView

const FLOOR := 0.34
const SEAT_Z := -2.1
const FRAME := Color(0.72, 0.2, 0.18)
const TYRE := Color(0.12, 0.12, 0.14)
const BENCH := Color(0.55, 0.40, 0.28)
const CANOPY := Color(0.98, 0.8, 0.12)
const SPOKE := Color(0.7, 0.72, 0.76)

var side := -1.0


func setup(at: Vector2, yaw: float) -> BuggyView:
	name = "Buggy"
	place(at, yaw)
	# the bike: wheels fore and aft of the driver
	_wheel(Vector3(0, 0.32, 0.62), 0.32)
	_wheel(Vector3(0, 0.32, -0.45), 0.32)
	Look.box(self, Vector3(0.05, 0.05, 1.0), Vector3(0, 0.45, 0.05), FRAME)
	Look.box(self, Vector3(0.05, 0.6, 0.05), Vector3(0, 0.64, -0.22), FRAME, Vector3(-0.2, 0, 0))   # the seat post
	Look.box(self, Vector3(0.2, 0.05, 0.28), Vector3(0, 0.94, -0.3), TYRE)                           # the saddle
	Look.box(self, Vector3(0.05, 0.75, 0.05), Vector3(0, 0.68, 0.5), FRAME, Vector3(0.2, 0, 0))     # the fork
	Look.box(self, Vector3(0.55, 0.04, 0.04), Vector3(0, 1.05, 0.4), TYRE)                           # the handlebars
	# the carriage behind
	Look.box(self, Vector3(0.05, 0.05, 1.2), Vector3(0, FLOOR + 0.05, -1.05), FRAME)                  # the draw bar
	Look.box(self, Vector3(1.1, 0.07, 1.05), Vector3(0, FLOOR, SEAT_Z + 0.1), BENCH)                  # the floor
	Look.box(self, Vector3(1.0, 0.12, 0.45), Vector3(0, FLOOR + 0.42, SEAT_Z - 0.1), BENCH)           # the seat...
	Look.box(self, Vector3(1.0, 0.6, 0.08), Vector3(0, FLOOR + 0.78, SEAT_Z - 0.38), BENCH.darkened(0.1))  # ...and its back
	for x in [-0.56, 0.56]:
		Look.box(self, Vector3(0.06, 0.34, 1.05), Vector3(x, FLOOR + 0.2, SEAT_Z + 0.1), FRAME)
		_wheel(Vector3(x * 1.18, 0.36, SEAT_Z), 0.36)
		Look.box(self, Vector3(0.035, 1.75, 0.035), Vector3(x * 0.96, FLOOR + 0.88, SEAT_Z - 0.4), TYRE)  # the canopy's posts, behind
	Look.box(self, Vector3(1.2, 0.07, 0.8), Vector3(0, FLOOR + 1.78, SEAT_Z - 0.15), CANOPY)
	Look.label3d(self, "TAXI", Vector3(0, FLOOR + 2.05, SEAT_Z), 22, 40.0)
	return self


func _wheel(at: Vector3, radius: float) -> void:
	for k in 12:
		var turn := TAU * k / 12.0
		Look.box(self, Vector3(0.06, 0.07, TAU * radius / 12.0 * 1.1), at + Vector3(0, cos(turn), sin(turn)) * radius, TYRE, Vector3(turn, 0, 0))
	for turn in [0.4, 0.4 + PI * 0.5]:
		Look.box(self, Vector3(0.02, radius * 1.9, 0.02), at, SPOKE, Vector3(turn, 0, 0))


func floor_height() -> float:
	return FLOOR


func ceiling_height() -> float:
	return FLOOR + 1.75


func seat_local() -> Vector3:
	return Vector3(0.3, FLOOR - 0.2, SEAT_Z)  # (sat low, to one side of the bench: looking past the driver)


func kerb_point() -> Vector3:
	return to_global(Vector3(side * 1.4, 0.0, SEAT_Z + 0.2))


func doorway_point() -> Vector3:
	return to_global(Vector3(side * 0.5, FLOOR, SEAT_Z + 0.2))


func door_toward(from: Vector3) -> void:
	side = 1.0 if to_local(from).x >= 0.0 else -1.0
