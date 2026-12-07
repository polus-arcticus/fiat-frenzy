## VIEW PART. The compost toilet's works (StandWorks): a tumbler drum beside the hut turning
## them over and steaming, and a pipe along the ground to the cabinet of compost (Lockers).
class_name CompostWorks
extends StandWorks

const FRAME := Color(0.45, 0.33, 0.24)
const FRONT := -0.85  # out in front of the planters, where it is seen

var _drum: Node3D
var _warm: GPUParticles3D


func _build() -> void:
	for x in [1.2, 2.05]:  # the drum's frame
		for lean in [-0.35, 0.35]:
			Look.box(self, Vector3(0.07, 0.9, 0.07), Vector3(x, 0.4, FRONT + lean * 0.6), FRAME, Vector3(-lean, 0, 0))
	_drum = Node3D.new()
	_drum.position = Vector3(1.625, 0.78, FRONT)
	add_child(_drum)
	Look.cylinder(_drum, 0.36, 0.72, Vector3.ZERO, Color(0.3, 0.45, 0.3), Vector3(0, 0, PI / 2.0))
	for k in 6:  # (ribs, so it is seen to turn)
		var a := TAU * k / 6.0
		Look.box(_drum, Vector3(0.74, 0.05, 0.05), Vector3(0, cos(a) * 0.36, sin(a) * 0.36), Color(0.2, 0.3, 0.2), Vector3(a, 0, 0))
	_warm = _puffs(Vector3(1.625, 1.2, FRONT), Color(0.9, 0.95, 0.85, 0.4), 0.3, 14)


func _work(on: bool) -> void:
	_drum.rotation.x = _time * 1.4 if on else 0.0
	_warm.emitting = on
