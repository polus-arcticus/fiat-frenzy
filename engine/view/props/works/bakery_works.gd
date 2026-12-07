## VIEW PART. The bakery at work (StandWorks): dough kneaded in a trough, a
## peel sliding a loaf in and out of the glowing oven, smoke up the chimney, and the loaves along the counter.
class_name BakeryWorks
extends StandWorks

const DOUGH := Color(0.93, 0.84, 0.62)
const CRUST := Color(0.84, 0.6, 0.3)
const WOOD := Color(0.62, 0.47, 0.3)
const MOUTH := Vector3(0.7, 1.3, 0.52)  # the oven's (Stands)

var _fire: MeshInstance3D
var _dough: MeshInstance3D
var _hands: Array[MeshInstance3D] = []
var _peel: Node3D
var _smoke: GPUParticles3D


func _build() -> void:
	_fire = _lamp(Vector3(0.44, 0.32, 0.05), MOUTH, Color(1.0, 0.62, 0.2))
	Look.box(self, Vector3(0.62, 0.14, 0.4), Vector3(0.42, TOP + 0.07, -0.2), WOOD.darkened(0.15))  # the trough
	_dough = Look.blob(self, Vector3(0.36, 0.2, 0.26), Vector3(0.42, TOP + 0.2, -0.2), DOUGH)
	for side in [-1.0, 1.0]:
		_hands.append(Look.box(self, Vector3(0.09, 0.07, 0.16), Vector3(0.42 + side * 0.13, TOP + 0.34, -0.2), Color(0.9, 0.68, 0.52)))
	_peel = Node3D.new()
	add_child(_peel)
	Look.box(_peel, Vector3(0.26, 0.025, 0.28), Vector3.ZERO, WOOD)
	Look.box(_peel, Vector3(0.05, 0.025, 0.5), Vector3(0, 0, -0.36), WOOD.darkened(0.2))
	Look.blob(_peel, Vector3(0.24, 0.14, 0.2), Vector3(0, 0.08, 0), CRUST)
	for k in 10:  # loaves, two rows on the right of the counter
		goods.append(Look.blob(self, Vector3(0.2, 0.15, 0.3), Vector3(-0.98 + (k % 5) * 0.23, TOP + 0.075, -0.18 if k < 5 else 0.18), CRUST.darkened(0.05 * (k % 3))))
	_smoke = _puffs(Vector3(0.95, 3.3, 0.9), Color(0.55, 0.52, 0.5, 0.6), 0.42, 18)


func _work(on: bool) -> void:
	var flicker := 0.85 + 0.15 * sin(_time * 9.0) * sin(_time * 13.0)
	(_fire.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.62, 0.2) * flicker if on else Color(0.16, 0.12, 0.1)
	var press := absf(sin(_time * 4.0)) if on else 0.0
	_dough.scale = Vector3(0.36 + 0.1 * press, 0.2 - 0.08 * press, 0.26 + 0.05 * press)
	for k in _hands.size():
		_hands[k].visible = on
		_hands[k].position.y = TOP + 0.36 - 0.1 * absf(sin(_time * 4.0 + k * 0.9))
	var slide := clampf(0.5 - cos(_time * 1.6) * 0.8, 0.0, 1.0)  # (it waits at either end)
	_peel.visible = on
	_peel.position = MOUTH + Vector3(0, -0.1, 0.05 - 0.55 * slide)
	_smoke.emitting = on
