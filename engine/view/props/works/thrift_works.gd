## VIEW PART. The thrift stall at work (StandWorks): a sewing machine stitching rags (the wheel
## turning, the needle going, the cloth drawn under it), and the finished coats hung along the right of the front rail.
class_name ThriftWorks
extends StandWorks

const CLOTHS := [Color(0.76, 0.58, 0.6), Color(0.56, 0.66, 0.72), Color(0.82, 0.75, 0.58), Color(0.66, 0.6, 0.73), Color(0.6, 0.7, 0.6)]
const IRON := Color(0.16, 0.16, 0.19)
const TABLE := 0.95  # the trestle's top (Stands)

var _wheel: Node3D
var _needle: MeshInstance3D
var _cloth: MeshInstance3D


func _build() -> void:
	# the sewing machine: bed, upright, arm, needle, and the wheel at its end
	Look.box(self, Vector3(0.6, 0.07, 0.3), Vector3(0.3, TABLE + 0.035, -0.1), IRON)
	Look.box(self, Vector3(0.12, 0.28, 0.14), Vector3(0.52, TABLE + 0.2, -0.1), IRON)
	Look.box(self, Vector3(0.5, 0.11, 0.12), Vector3(0.33, TABLE + 0.35, -0.1), IRON)
	Look.box(self, Vector3(0.1, 0.12, 0.1), Vector3(0.12, TABLE + 0.26, -0.1), IRON)
	_needle = Look.box(self, Vector3(0.02, 0.14, 0.02), Vector3(0.12, TABLE + 0.16, -0.1), Color(0.85, 0.87, 0.9))
	_wheel = Node3D.new()
	_wheel.position = Vector3(0.62, TABLE + 0.35, -0.1)
	add_child(_wheel)
	Look.cylinder(_wheel, 0.14, 0.04, Vector3.ZERO, Color(0.8, 0.65, 0.25), Vector3(0, 0, PI / 2.0))
	for k in 2:  # (spokes, so it is seen to turn)
		Look.box(_wheel, Vector3(0.05, 0.3, 0.035), Vector3.ZERO, IRON, Vector3(k * PI / 2.0, 0, 0))
	_cloth = Look.box(self, Vector3(0.34, 0.025, 0.4), Vector3(0.08, TABLE + 0.085, -0.12), CLOTHS[3])
	for k in 4:  # coats on the rail, filling from the right
		var coat := Node3D.new()
		coat.position = Vector3(-0.92 + k * 0.28, 1.82, -0.5)
		add_child(coat)
		Look.box(coat, Vector3(0.24, 0.6, 0.09), Vector3(0, -0.34, 0), CLOTHS[(k * 2 + 1) % 5])
		Look.box(coat, Vector3(0.34, 0.12, 0.09), Vector3(0, -0.1, 0), CLOTHS[(k * 2 + 1) % 5].darkened(0.1))
		goods.append(coat)


func _work(on: bool) -> void:
	_wheel.rotation.x = -_time * 7.0 if on else 0.0
	_needle.position.y = TABLE + 0.16 + (0.04 * sin(_time * 28.0) if on else 0.04)
	_cloth.visible = on
	_cloth.position.x = 0.2 - 0.24 * fposmod(_time * 0.35, 1.0)
