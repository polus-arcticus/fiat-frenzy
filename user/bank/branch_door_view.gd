## VIEW. A branch's way up: a steel lift door against the building's wall under a green and brass board. Only drawn (the wall
## behind is the building's own); E in front of it takes the hero up (BankController).
class_name BranchDoorView
extends Node3D

const STEEL := Color(0.62, 0.64, 0.68)
const BRASS := Color(0.85, 0.7, 0.3)
const GREEN := Color(0.14, 0.32, 0.24)


func setup(door: Dictionary) -> BranchDoorView:
	name = "BranchDoor"
	var out: Vector2 = door.facing
	position = Ground.at(door.at)
	rotation.y = atan2(out.x, out.y)  # (local +Z out of the wall)
	for x in [-0.46, 0.46]:
		Look.box(self, Vector3(0.88, 2.4, 0.08), Vector3(x, 1.2, 0.1), STEEL)
	for x in [-1.02, 1.02]:
		Look.box(self, Vector3(0.14, 2.55, 0.18), Vector3(x, 1.27, 0.1), BRASS)
	Look.box(self, Vector3(2.4, 0.55, 0.16), Vector3(0, 2.82, 0.12), GREEN)
	Look.label3d(self, "BANK" if door.name == "bank" else "BANK OFFICES", Vector3(0, 2.82, 0.28), 40, 18.0)  # (labels show through walls: only close by)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.4, 0.7)
	lamp.omni_range = 4.0
	lamp.light_energy = 0.8
	lamp.light_color = Color(1.0, 0.88, 0.6)
	add_child(lamp)
	return self
