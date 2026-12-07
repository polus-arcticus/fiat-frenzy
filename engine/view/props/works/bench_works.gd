## VIEW PART. The electronics bench at work (StandWorks): a soldering iron going over a
## circuit board with a wisp of smoke and sparks, a screen tracing a signal, and the finished cells in rows on the right.
class_name BenchWorks
extends StandWorks

const BOARD := Color(0.2, 0.46, 0.32)
const GLOW := Color(0.55, 0.9, 0.95)

var _iron: Node3D
var _tip: MeshInstance3D
var _wisp: GPUParticles3D
var _flash: GPUParticles3D
var _trace: Array[MeshInstance3D] = []
var _screen: MeshInstance3D


func _build() -> void:
	Look.box(self, Vector3(0.42, 0.03, 0.3), Vector3(0.18, TOP + 0.015, -0.18), BOARD)
	for k in 4:
		Look.box(self, Vector3(0.07, 0.035, 0.07), Vector3(0.05 + (k % 2) * 0.2, TOP + 0.045, -0.25 + (k / 2) * 0.14), Color(0.12, 0.13, 0.16))
	_iron = Node3D.new()
	add_child(_iron)
	Look.box(_iron, Vector3(0.025, 0.2, 0.025), Vector3(-0.05, 0.1, 0), Color(0.82, 0.84, 0.88), Vector3(0, 0, 0.5))
	Look.box(_iron, Vector3(0.06, 0.18, 0.06), Vector3(-0.14, 0.26, 0), Color(0.85, 0.62, 0.18), Vector3(0, 0, 0.5))
	_tip = _glow(Vector3(0.05, 0.05, 0.05), Vector3.ZERO, Color(1.0, 0.75, 0.35), _iron)
	_wisp = _puffs(Vector3.ZERO, Color(0.85, 0.85, 0.9, 0.45), 0.13, 12)
	_flash = _sparks(Vector3.ZERO, GLOW)
	# the screen, behind the board
	Look.box(self, Vector3(0.5, 0.4, 0.14), Vector3(0.2, TOP + 0.34, 0.18), Color(0.7, 0.68, 0.62))
	_screen = _lamp(Vector3(0.4, 0.28, 0.02), Vector3(0.2, TOP + 0.35, 0.1), Color(0.06, 0.16, 0.2))
	for k in 12:
		_trace.append(_lamp(Vector3(0.026, 0.026, 0.01), Vector3(0.365 - k * 0.03, TOP + 0.35, 0.085), GLOW))
	for k in 10:  # cells, two rows on the right
		var cell := Node3D.new()
		cell.position = Vector3(-0.38 - (k % 5) * 0.15, TOP, -0.22 if k < 5 else -0.02)
		add_child(cell)
		Look.cylinder(cell, 0.055, 0.18, Vector3(0, 0.09, 0), Color(0.3, 0.7, 0.4))
		Look.cylinder(cell, 0.022, 0.04, Vector3(0, 0.2, 0), Color(0.85, 0.87, 0.9))
		goods.append(cell)


func _work(on: bool) -> void:
	var joint := Vector3(0.06 + 0.12 * float(int(_time / 0.9) % 3), TOP + 0.05, -0.18)  # (one joint after another)
	var dab := absf(sin(_time * PI / 0.9)) if on else 0.0
	_iron.position = joint + Vector3(0, 0.12 * (1.0 - dab), 0) if on else Vector3(-0.1, TOP + 0.03, -0.36)
	_tip.visible = on
	_wisp.position = joint
	_flash.position = joint
	_wisp.emitting = on
	_flash.emitting = on and dab > 0.8
	for k in _trace.size():
		_trace[k].visible = on
		_trace[k].position.y = TOP + 0.35 + 0.09 * sin(_time * 6.0 + k * 0.8)
