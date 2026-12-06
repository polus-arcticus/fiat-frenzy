## VIEW. An instrument room upstairs at a bank: a long low office with no window, got up like a spy's workshop. A big workbench
## with a padded, hand-shaped cradle under a hard white spot (where the gun earned is fitted: Banks), a lit rack on the wall with
## a case for each gun (the owned ones shown), a firing lane with money-bag targets, a blue drawing board, a rack of drawers,
## a pneumatic tube, a wall clock that has stopped, and a sign that says what the room is for in the way a form would. It
## stands far off the map, entered only by its lift. The ECB's (the story's) and the branches' are the same room. The people in
## it are the model's.
class_name UpgradeRoomView
extends Node3D

const FLOOR := Color(0.42, 0.36, 0.3)
const WALL := Color(0.74, 0.7, 0.62)
const PANEL := Color(0.36, 0.28, 0.22)
const BRASS := Color(0.85, 0.7, 0.3)
const HEIGHT := 3.4


var _cases: Node3D
var _tree: GunTree
var _shown: Array = []


## `room` is {centre, half, exit (the branches' way out, if it has one of its own)}; `sign_text` what its board says.
func setup(room: Dictionary, tree: GunTree, sign_text := "DEPARTMENT OF INSTRUMENT MAINTENANCE\nPlease do not ask whose.") -> UpgradeRoomView:
	name = "UpgradeRoom"
	_tree = tree
	var c: Vector2 = room.centre
	var h: Vector2 = room.half
	position = Ground.at(c)
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_solid(body, Vector3(h.x * 2.0 + 2.0, 0.4, h.y * 2.0 + 2.0), Vector3(0, -0.2, 0), FLOOR)  # floor
	_solid(body, Vector3(h.x * 2.0 + 1.0, 0.3, h.y * 2.0 + 1.0), Vector3(0, HEIGHT + 0.15, 0), WALL.darkened(0.1))  # ceiling
	_solid(body, Vector3(0.4, HEIGHT, h.y * 2.0 + 0.8), Vector3(-h.x - 0.2, HEIGHT * 0.5, 0), WALL)
	_solid(body, Vector3(0.4, HEIGHT, h.y * 2.0 + 0.8), Vector3(h.x + 0.2, HEIGHT * 0.5, 0), WALL)
	_solid(body, Vector3(h.x * 2.0 + 0.8, HEIGHT, 0.4), Vector3(0, HEIGHT * 0.5, -h.y - 0.2), WALL)
	_solid(body, Vector3(h.x * 2.0 + 0.8, HEIGHT, 0.4), Vector3(0, HEIGHT * 0.5, h.y + 0.2), WALL)
	Look.box(self, Vector3(h.x * 2.0, 1.1, 0.06), Vector3(0, 0.55, -h.y + 0.04), PANEL)  # wainscot on the back wall
	Look.box(self, Vector3(h.x * 2.0, 0.08, 4.0), Vector3(0, 0.05, -h.y + 4.0), Color(0.5, 0.18, 0.2))  # a long runner rug
	_bench(Vector3(1.8, 0.0, -h.y + 3.4))
	_drawers(Vector3(-h.x + 0.5, 0.0, 0.0))
	_drawers(Vector3(-h.x + 0.5, 0.0, -3.4))
	_tube(Vector3(h.x - 1.0, 0.0, -2.0))
	_clock(Vector3(0, 2.6, -h.y + 0.12))
	_sign(Vector3(0, 2.0, -h.y + 0.1), sign_text)
	_rack(Vector3(-h.x * 0.55, 0.0, -h.y + 0.1))
	_range(h)
	_board(Vector3(h.x * 0.62, 1.9, -h.y + 0.12))
	var spot_light := SpotLight3D.new()  # (hard and white on the cradle)
	spot_light.position = Vector3(1.8, HEIGHT - 0.05, -h.y + 3.4)
	spot_light.rotation.x = -PI / 2.0
	spot_light.spot_range = 5.0
	spot_light.spot_angle = 28.0
	spot_light.light_energy = 3.0
	add_child(spot_light)
	if room.has("exit"):
		_way_out(Vector3(0, 0, h.y - 0.06))
	for spot in [Vector3(-4, 3.0, -2), Vector3(3, 3.0, -2), Vector3(0, 3.0, 3)]:
		var l := OmniLight3D.new()
		l.position = spot
		l.omni_range = 11.0
		l.light_energy = 1.0
		l.light_color = Color(1.0, 0.9, 0.7)
		add_child(l)
	return self


func _solid(body: StaticBody3D, size: Vector3, at: Vector3, color: Color) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = at
	body.add_child(cs)
	Look.box(self, size, at, color)


## The workbench: a long top on trestles, with a padded cradle in the shape of something held in a hand (never named), a lamp over
## it, and rows of small tools.
func _bench(at: Vector3) -> void:
	var b := Node3D.new()
	b.position = at
	add_child(b)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	b.add_child(body)
	_solid_local(body, Vector3(3.6, 0.95, 1.3), Vector3(0, 0.475, 0))
	Look.box(b, Vector3(3.8, 0.1, 1.5), Vector3(0, 0.98, 0), PANEL)
	Look.box(b, Vector3(1.4, 0.06, 0.6), Vector3(0, 1.06, 0), Color(0.18, 0.2, 0.34))   # the cradle's pad
	Look.box(b, Vector3(0.5, 0.05, 0.22), Vector3(-0.2, 1.1, 0), Color(0.3, 0.32, 0.5))
	Look.box(b, Vector3(0.18, 0.05, 0.42), Vector3(0.35, 1.1, 0), Color(0.3, 0.32, 0.5))
	for i in 6:  # small tools, laid out in a row
		Look.box(b, Vector3(0.05, 0.03, 0.3), Vector3(-1.6 + i * 0.22, 1.05, 0.5), Color(0.7, 0.72, 0.76))
	Look.box(b, Vector3(0.05, 1.2, 0.05), Vector3(0, 2.0, 0.55), Color(0.2, 0.2, 0.24))
	var shade := Look.box(b, Vector3(0.6, 0.14, 0.4), Vector3(0, 2.65, 0.4), Color(0.2, 0.3, 0.24))
	shade.rotation.x = 0.3
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.4, 0.2)
	lamp.omni_range = 6.0
	lamp.light_energy = 1.4
	lamp.light_color = Color(1.0, 0.85, 0.55)
	b.add_child(lamp)
	Look.label3d(b, "Cradle", Vector3(0, 1.45, 0.9), 22, 8.0)


func _solid_local(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = at
	body.add_child(cs)


func _drawers(at: Vector3) -> void:
	var d := Node3D.new()
	d.position = at
	add_child(d)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	d.add_child(body)
	_solid_local(body, Vector3(0.9, 2.0, 2.8), Vector3(0, 1.0, 0))
	Look.box(d, Vector3(0.9, 2.0, 2.8), Vector3(0, 1.0, 0), PANEL.lightened(0.05))
	for row in 6:
		for col in 3:
			Look.box(d, Vector3(0.04, 0.26, 0.8), Vector3(0.46, 0.2 + row * 0.32, -0.9 + col * 0.9), PANEL.darkened(0.2))
			Look.box(d, Vector3(0.05, 0.05, 0.14), Vector3(0.49, 0.2 + row * 0.32, -0.9 + col * 0.9), BRASS)


func _tube(at: Vector3) -> void:
	var t := Node3D.new()
	t.position = at
	add_child(t)
	var cyl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.14
	cm.bottom_radius = 0.14
	cm.height = HEIGHT
	cyl.mesh = cm
	cyl.material_override = Look.tinted(BRASS.darkened(0.15))
	cyl.position.y = HEIGHT * 0.5
	t.add_child(cyl)
	Look.box(t, Vector3(0.5, 0.4, 0.5), Vector3(0, 1.4, 0), BRASS.darkened(0.3))  # the hatch where the canisters land


func _clock(at: Vector3) -> void:
	var c := Node3D.new()
	c.position = at
	add_child(c)
	Look.box(c, Vector3(0.7, 0.7, 0.06), Vector3.ZERO, Color(0.95, 0.93, 0.86))
	Look.box(c, Vector3(0.05, 0.28, 0.02), Vector3(0, 0.12, 0.04), Color(0.1, 0.1, 0.12))
	Look.box(c, Vector3(0.2, 0.05, 0.02), Vector3(0.08, 0.0, 0.04), Color(0.1, 0.1, 0.12), Vector3(0, 0, 0.4))


## The rack: a lit case for each gun there is, two rows of four; the hero's stand in theirs (redone when they gain one).
func _rack(at: Vector3) -> void:
	var r := Node3D.new()
	r.position = at
	add_child(r)
	Look.box(r, Vector3(4.4, 1.7, 0.08), Vector3(0, 2.0, 0), Color(0.1, 0.11, 0.14))
	_cases = Node3D.new()
	r.add_child(_cases)
	_fill_rack()


func _fill_rack() -> void:
	_shown = _tree.guns().map(func(n): return n.id)
	for child in _cases.get_children():
		child.queue_free()
	var guns := GunTree.in_branch("guns")
	for i in guns.size():
		var at := Vector3(-1.62 + (i % 4) * 1.08, 2.42 - int(i / 4.0) * 0.8, 0.07)
		var mine: bool = guns[i].id in _shown
		Look.box(_cases, Vector3(0.96, 0.68, 0.04), at, Color(0.2, 0.42, 0.5) if mine else Color(0.17, 0.18, 0.22))
		if mine:
			var long: float = 0.22 * float(guns[i].size)
			var steel := Color(0.72, 0.74, 0.78)
			Look.box(_cases, Vector3(long * 1.6, 0.1, 0.05), at + Vector3(0, 0.05, 0.04), steel)             # the barrel and body
			Look.box(_cases, Vector3(0.09, 0.2, 0.05), at + Vector3(long * 0.5, -0.08, 0.04), BRASS)         # the grip
		Look.label3d(_cases, guns[i].name if mine else "?", at + Vector3(0, -0.24, 0.05), 20, 9.0)


func _process(_delta: float) -> void:
	if _cases != null and _tree.guns().size() != _shown.size():
		_fill_rack()


## The firing lane down the right-hand wall: a line on the floor and three money bags on posts, ringed to be shot at.
func _range(h: Vector2) -> void:
	Look.box(self, Vector3(0.08, 0.03, h.y * 1.5), Vector3(h.x - 3.0, 0.06, 0), Color(0.95, 0.8, 0.2))
	for k in 3:
		var at := Vector3(h.x - 1.2 - k * 0.5, 0.0, -h.y + 1.2 + k * 1.1)
		Look.box(self, Vector3(0.08, 1.1, 0.08), at + Vector3(0, 0.55, 0), Color(0.25, 0.26, 0.3))
		for ring in 3:  # (rings, then the bag in the middle)
			var across := 0.9 - ring * 0.28
			Look.box(self, Vector3(across, across, 0.04), at + Vector3(0, 1.45, 0.02 * ring), Color(0.8, 0.22, 0.2) if ring % 2 == 0 else Color(0.94, 0.92, 0.86))
		Look.box(self, Vector3(0.22, 0.24, 0.16), at + Vector3(0, 1.45, 0.12), Color(0.35, 0.65, 0.35))


## The drawing board: the instrument in white lines on blue, none of them labelled.
func _board(at: Vector3) -> void:
	Look.box(self, Vector3(2.6, 1.5, 0.05), at, Color(0.12, 0.25, 0.5))
	var line := Color(0.8, 0.9, 1.0)
	for seg in [[1.5, 0.03, 0.0, 0.2], [1.5, 0.03, 0.0, -0.05], [0.03, 0.28, -0.75, 0.07], [0.03, 0.28, 0.75, 0.07], [0.03, 0.5, 0.45, -0.28], [0.3, 0.03, 0.55, -0.52], [0.7, 0.02, -0.55, 0.45], [0.02, 0.22, -0.9, 0.34]]:
		Look.box(self, Vector3(seg[0], seg[1], 0.02), at + Vector3(seg[2], seg[3], 0.035), line)


## The way out of a branch's room: a brushed steel lift door in the near wall.
func _way_out(at: Vector3) -> void:
	for x in [-0.55, 0.55]:
		Look.box(self, Vector3(1.05, 2.5, 0.06), at + Vector3(x, 1.25, 0), Color(0.62, 0.64, 0.68))
	Look.box(self, Vector3(2.5, 0.2, 0.1), at + Vector3(0, 2.62, 0), BRASS)
	Look.label3d(self, "LIFT DOWN", at + Vector3(0, 2.9, -0.1), 28, 12.0)


func _sign(at: Vector3, text: String) -> void:
	Look.box(self, Vector3(3.6, 0.5, 0.05), at, Color(0.14, 0.17, 0.26))
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.pixel_size = 0.0036
	l.modulate = Color(0.95, 0.9, 0.7)
	l.position = at + Vector3(0, 0, 0.04)
	add_child(l)
