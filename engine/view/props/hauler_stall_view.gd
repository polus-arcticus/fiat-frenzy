## VIEW. A runner's stall: a mustard canopy on two posts over a pallet of parcels and a loading ramp, a "HAULING" placard at its
## front corner. In the stall's own frame, the street is -z. It only reads the model.
class_name HaulerStallView
extends Node3D

const LAYER_MACHINE := 8
const POST := Color(0.25, 0.27, 0.32)
const CANVAS := Color(0.95, 0.72, 0.18)
const PALLET := Color(0.6, 0.46, 0.3)
const PARCELS: Array[Color] = [Color(0.8, 0.62, 0.42), Color(0.35, 0.62, 0.66), Color(0.86, 0.42, 0.36)]

var stall: HaulerStall


func setup(s: HaulerStall) -> HaulerStallView:
	stall = s
	name = "HaulerStall"
	position = Ground.at(s.pos)
	rotation.y = atan2(-s.front.x, -s.front.y)
	var k := Kit.new(self)
	for x in [-0.95, 0.95]:
		k.cylinder(0.05, 2.1, Vector3(x, 1.05, 0.35), POST)
	k.box(Vector3(2.3, 0.1, 1.2), Vector3(0, 2.12, 0.15), CANVAS, Vector3(-0.12, 0, 0))
	k.box(Vector3(1.4, 0.14, 0.8), Vector3(-0.3, 0.07, 0.1), PALLET)
	for i in 5:
		var at := Vector3(-0.72 + (i % 3) * 0.42, 0.33 + (i / 3) * 0.36, 0.1 + (i % 2) * 0.08)
		k.box(Vector3(0.38, 0.34, 0.4), at, PARCELS[i % PARCELS.size()])
		k.box(Vector3(0.06, 0.02, 0.41), at + Vector3(0, 0.175, 0), Color(0.95, 0.92, 0.8))  # (its tape)
	k.box(Vector3(0.55, 0.05, 0.9), Vector3(0.72, 0.16, 0.05), POST, Vector3(0.3, 0, 0))  # the ramp
	# the board: a placard on its own leg at the front corner, low, clear of the runner's name over their head
	k.box(Vector3(0.07, 0.8, 0.07), Vector3(-0.62, 0.4, -0.45), POST)
	k.box(Vector3(0.92, 0.34, 0.05), Vector3(-0.62, 0.92, -0.45), Color(0.2, 0.24, 0.34))
	k.bake()
	var sign := Look.label3d(self, "HAULING", Vector3(-0.62, 0.92, -0.48), 40, 0.0)
	sign.modulate = Color(0.98, 0.93, 0.78)
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED  # (painted on the board: it turns with the stall, and walls hide it)
	sign.fixed_size = false
	sign.no_depth_test = false
	sign.pixel_size = 0.005
	sign.outline_size = 0
	sign.rotation.y = PI  # (a label reads from +z: the street is -z)
	var box := BoxShape3D.new()
	box.size = Vector3(2.3, 2.2, 1.2)
	Look.pick_area(self, box, Vector3(0, 1.1, 0.15), LAYER_MACHINE, "drone_uid", s.owner)  # (aiming at it is aiming at its runner)
	return self
