## VIEW. A solar panel: a tilted slab of blue cells in a frame on legs, facing the way it was put down, with a charging post
## at its front whose lamps are green by day and red after dark.
class_name SolarPanelView
extends Node3D

var panel: SolarPanel
var _clock: Clock
var _lamps: Array[MeshInstance3D] = []
var _was := true


func setup(p: SolarPanel, clock: Clock) -> SolarPanelView:
	panel = p
	_clock = clock
	name = "SolarPanel"
	position = Ground.at(p.pos)
	rotation.y = atan2(-p.front.x, -p.front.y)
	var frame := Color(0.72, 0.74, 0.78)
	var slab := Node3D.new()  # (tilted up toward the sun, the high edge at the back)
	slab.position = Vector3(0, 0.75, 0)
	slab.rotation.x = 0.5
	add_child(slab)
	Look.box(slab, Vector3(2.0, 0.06, 0.95), Vector3.ZERO, frame)
	for i in 6:
		for j in 3:
			var cell := Color(0.12, 0.2, 0.42).lerp(Color(0.2, 0.34, 0.6), float((i + j) % 2))
			Look.box(slab, Vector3(0.3, 0.02, 0.27), Vector3(-0.83 + i * 0.332, 0.035, -0.31 + j * 0.31), cell)
	for x in [-0.8, 0.8]:
		Look.box(self, Vector3(0.07, 0.8, 0.07), Vector3(x, 0.4, 0.2), Color(0.3, 0.32, 0.36))
	Look.solid_body(self, p.solid(), 1.0)
	var off := p.port_pos() - p.pos
	_lamps = PowerPost.build(self, Vector3(off.x, 0.0, off.y).rotated(Vector3.UP, -rotation.y))
	return self


func _process(_delta: float) -> void:
	var live := panel.live(_clock)
	if live != _was:
		_was = live
		PowerPost.show(_lamps, live)
