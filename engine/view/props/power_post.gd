## VIEW. A charging post for the hero's phone: a yellow socket on a short pole, a bolt over it. Beside an electronics bench
## (Machine.port_pos) and on a solar panel (SolarPanel.port_pos) it is the same post.
class_name PowerPost
extends RefCounted

const LIVE := Color(0.2, 0.75, 0.35)
const DEAD := Color(0.8, 0.22, 0.2)


## Builds it at `at` (in `parent`'s own frame). Returns the lamps over its sockets, to show whether it is live (`show`).
static func build(parent: Node3D, at: Vector3) -> Array[MeshInstance3D]:
	var post := Node3D.new()
	post.position = at
	parent.add_child(post)
	Look.box(post, Vector3(0.09, 1.2, 0.09), Vector3(0, 0.6, 0), Color(0.3, 0.32, 0.36))
	Look.box(post, Vector3(0.32, 0.38, 0.14), Vector3(0, 1.28, 0), Color(0.98, 0.8, 0.12))
	var lamps: Array[MeshInstance3D] = []
	for z in [-0.08, 0.08]:  # two sockets a face, and the light
		for x in [-0.06, 0.06]:
			Look.box(post, Vector3(0.05, 0.08, 0.02), Vector3(x, 1.25, z), Color(0.15, 0.15, 0.18))
		lamps.append(Look.box(post, Vector3(0.06, 0.06, 0.02), Vector3(0, 1.4, z), LIVE))
	Look.label3d(post, "CHARGE", Vector3(0, 1.75, 0), 24, 10.0)
	return lamps


## The lamps green while it gives power, red while it doesn't.
static func show(lamps: Array[MeshInstance3D], live: bool) -> void:
	for l in lamps:
		l.material_override = Look.tinted(LIVE if live else DEAD)
