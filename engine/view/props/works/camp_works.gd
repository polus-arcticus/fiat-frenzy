## VIEW PART. The scrap camp at work (StandWorks): a hammer coming down on what is
## clamped in the vice, sparks off each blow, and what it has built stood on the right: boards, or bikes when it makes bikes.
class_name CampWorks
extends StandWorks

const TABLE := 0.85  # the pallet's top (Stands)
const IRON := Color(0.3, 0.31, 0.35)
const BLOW := 0.55   # seconds a hammer blow takes

var _arm: Node3D
var _sparks_off: GPUParticles3D


func _build() -> void:
	Look.box(self, Vector3(0.16, 0.16, 0.18), Vector3(0.1, TABLE + 0.08, -0.1), IRON)  # the vice
	Look.box(self, Vector3(0.5, 0.05, 0.16), Vector3(0.1, TABLE + 0.19, -0.1), Color(0.62, 0.47, 0.3))  # and the deck in it
	_arm = Node3D.new()  # (the hammer swings about its grip)
	_arm.position = Vector3(-0.28, TABLE + 0.25, -0.1)
	add_child(_arm)
	Look.box(_arm, Vector3(0.36, 0.045, 0.045), Vector3(0.18, 0, 0), Color(0.5, 0.36, 0.22))
	Look.box(_arm, Vector3(0.1, 0.18, 0.11), Vector3(0.37, 0, 0), IRON)
	_sparks_off = _sparks(Vector3(0.1, TABLE + 0.25, -0.1), Color(1.0, 0.8, 0.3, 1.0))
	if machine.item == "old_bike":
		for k in 3:
			var bike := Node3D.new()
			add_child(bike)
			BinsView.old_bike(bike, Vector3(-3.2 - k * 0.38, 0.33, -0.05), Vector3(PI / 2.0, PI / 2.0, 0.08))
			goods.append(bike)
	else:
		for k in 3:  # boards stood on their tails
			var board := Node3D.new()
			board.position = Vector3(-0.58 - k * 0.2, TABLE + 0.36, -0.15)
			board.rotation.x = 0.16
			add_child(board)
			Look.box(board, Vector3(0.16, 0.7, 0.03), Vector3.ZERO, [Color(0.74, 0.52, 0.46), Color(0.5, 0.62, 0.7), Color(0.8, 0.72, 0.52)][k])
			for y in [-0.22, 0.22]:
				for x in [-0.07, 0.07]:
					Look.blob(board, Vector3(0.07, 0.07, 0.07), Vector3(x, y, -0.05), Color(0.93, 0.9, 0.8))
			goods.append(board)


func _work(on: bool) -> void:
	var t := fposmod(_time, BLOW) / BLOW
	_arm.rotation.z = (1.1 * sin(minf(t / 0.8, 1.0) * PI * 0.5) if t < 0.8 else 1.1 * (1.0 - (t - 0.8) / 0.2)) if on else 0.0  # (up slowly, down fast)
	_sparks_off.emitting = on
