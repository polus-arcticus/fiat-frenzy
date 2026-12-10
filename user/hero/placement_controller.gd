## CONTROLLER. Putting things down, as in Planet Crafter: a see-through ghost stands on the ground where the crosshair points
## (no further than Placing.REACH), green where it can go and red where it can't. Left click puts it down; right click or Esc
## cancels. The gun is held while placing. Two sorts of thing:
##   from the bag    a tent, a barrel fire, a camp kit, a solar panel (the rules are Placing's)
##   a new worker    their stall, with what stands with it (their tent, a camp's pile: Lodging.stall_plan), picked at the tent
##                   screen; paid for as it goes down (Commerce.put_up_tent)
## Where a worker is still on the way to a spot picked, a sign stands there. This only shows and asks.
class_name PlacementController
extends Node

const OK := Color(0.3, 0.9, 0.4, 0.45)
const NO := Color(0.95, 0.3, 0.25, 0.45)
const SIGN := Color(0.95, 0.75, 0.2)

var world: World
var player: PlayerController
var gun: GunController
var hud: Hud
var item := ""  # what is being placed from the bag, or ""
var city: Machine  # whose new worker is being placed, or null...
var role := ""     # ...and which

var _ghost: Node3D
var _mat: StandardMaterial3D
var _parts := {}  # a worker's ghost: "at", "tent", "pile" -> its mesh
var _at := Vector2.ZERO
var _front := Vector2(0, 1)
var _signs := Node3D.new()
var _signed := ""  # the spots the signs stand at, to know when to move them


func setup(w: World, p: PlayerController, g: GunController, h: Hud) -> PlacementController:
	world = w
	player = p
	gun = g
	hud = h
	name = "Placement"
	add_child(_signs)
	return self


func placing() -> bool:
	return item != "" or city != null


## Starts placing one `item` from the bag.
func begin(what: String) -> void:
	cancel()
	item = what
	_start_ghost()
	if item == "tent":
		_tent_mesh(_ghost)
	elif item == "camp_kit":  # (the camp's stall, its footprint)
		_box(_ghost, Vector3(2.4, 1.6, 1.8))
	elif item == "solar_panel":
		_box(_ghost, Vector3(2.0, 0.9, 0.9))
	else:
		var barrel := CylinderMesh.new()
		barrel.top_radius = 0.33
		barrel.bottom_radius = 0.33
		barrel.height = 0.9
		_mesh(_ghost, barrel, 0.45)
	_update()


## Starts placing the stall of a new worker of `what` for the tent city `tents`.
func begin_worker(tents: Machine, what: String) -> void:
	cancel()
	city = tents
	role = what
	_start_ghost()
	for part in world.lodging.stall_plan(city, role, Vector2.ZERO, Vector2(0, 1)):
		if part == "front":
			continue
		var node := Node3D.new()
		if part == "at":
			_box(node, Vector3(2.4, 1.6, 1.8))
		elif part == "tent":
			_tent_mesh(node)
		else:
			_box(node, Vector3(1.2, 0.6, 1.2))
		_ghost.add_child(node)
		_parts[part] = node
	_update()


## Stops placing: an item stays in the bag, and nothing is paid for a worker.
func cancel() -> void:
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	_parts = {}
	if placing():
		item = ""
		city = null
		role = ""
		gun.set_suppressed(false)
		hud.show_prompt("")


## Puts it down where the ghost stands, if it can go there. Returns {ok, text}.
func confirm() -> Dictionary:
	_update()
	var r: Dictionary
	if city != null:
		r = world.commerce.put_up_tent(city, role, world.lodging.stall_plan(city, role, _at, _front))
	else:
		r = world.placing.place(item, _at, _front)
	hud.notify(r.text)
	if r.ok:
		cancel()
	return r


## Where the crosshair meets the ground, no further than the reach: where the ghost stands.
func target() -> Vector2:
	var cam := player.camera
	var from := cam.global_position
	var dir := -cam.global_basis.z
	var here := world.player.pos
	var spot := here + Vector2(dir.x, dir.z).normalized() * 3.0
	if dir.y < -0.02:
		var hit := from + dir * (-from.y / dir.y)
		spot = Vector2(hit.x, hit.z)
	var reach := Placing.REACH - 0.3
	if spot.distance_to(here) > reach:
		spot = here + (spot - here).normalized() * reach
	return spot


func _start_ghost() -> void:
	gun.set_suppressed(true)
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ghost = Node3D.new()
	add_child(_ghost)


func _mesh(on: Node3D, mesh: Mesh, height: float) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position.y = height
	part.material_override = _mat
	on.add_child(part)


func _box(on: Node3D, size: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = size
	_mesh(on, box, size.y * 0.5)


func _tent_mesh(on: Node3D) -> void:
	var prism := PrismMesh.new()
	prism.size = Vector3(1.84, 1.25, 2.6)
	_mesh(on, prism, 0.625)


func _update() -> void:
	_at = target()
	var to_hero := world.player.pos - _at
	_front = to_hero.normalized() if to_hero.length() > 0.01 else Vector2(0, 1)  # (a tent opens toward the hero, a stall serves them)
	var turn := atan2(-_front.x, -_front.y)
	var why: String
	var thing: String
	if city != null:
		var plan := world.lodging.stall_plan(city, role, _at, _front)
		for part in _parts:
			_parts[part].position = Ground.at(plan[part], 0.02)
			_parts[part].rotation.y = turn
		why = world.commerce.why_no_tent(city, role, plan)
		thing = "%s's stall" % str(Workers.row(role).title).to_lower()
	else:
		_ghost.position = Ground.at(_at, 0.02)
		_ghost.rotation.y = turn
		why = world.placing.why_not(item, _at)
		thing = item.replace("_", " ")
	_mat.albedo_color = OK if why == "" else NO
	hud.show_prompt(("LMB  put the %s down   ·   RMB  cancel" % thing) if why == "" else ("%s   ·   RMB  cancel" % why))


# A sign at every spot picked whose worker has not come yet.
func _sign_claims() -> void:
	var spots: Array = []
	for m in world.machines:
		if m.residence == null:
			continue
		for who in m.residence.chosen:
			for place in m.residence.chosen[who]:
				spots.append([who, place.at])
	var now := str(spots)
	if now == _signed:
		return
	_signed = now
	for old in _signs.get_children():
		old.queue_free()
	for spot in spots:
		var node := Node3D.new()
		node.position = Ground.at(spot[1], 0.0)
		var post := MeshInstance3D.new()
		var stick := BoxMesh.new()
		stick.size = Vector3(0.08, 1.2, 0.08)
		post.mesh = stick
		post.position.y = 0.6
		var paint := StandardMaterial3D.new()
		paint.albedo_color = SIGN
		post.material_override = paint
		node.add_child(post)
		var says := Label3D.new()
		says.text = "%s\non the way" % Workers.row(spot[0]).title
		says.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		says.pixel_size = 0.005
		says.font_size = 48
		says.outline_size = 12
		says.modulate = SIGN
		says.position.y = 1.6
		node.add_child(says)
		_signs.add_child(node)


func _process(_delta: float) -> void:
	_sign_claims()
	if not placing():
		return
	if not player.controls_enabled or (item != "" and world.player.carry.count(item) < 1):  # (a screen opened, or it's gone from the bag)
		cancel()
		return
	_update()


func _input(e: InputEvent) -> void:  # (before the screen stack, which would take Esc to free the mouse)
	if not placing() or not player.controls_enabled:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		confirm()
		get_viewport().set_input_as_handled()
	elif (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT) or e.is_action_pressed("release"):
		cancel()
		get_viewport().set_input_as_handled()
