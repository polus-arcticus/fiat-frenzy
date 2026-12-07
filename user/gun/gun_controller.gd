## CONTROLLER. The money gun in the player's hands. Hold fire to print money: each shot is a real Bill in the
## model (a note, or a wad of them), and a paper projectile in the world. One that hits someone is theirs, and one
## that misses lands in the street for anyone to pick up (the player by walking over it, NPCs by fetching
## it). Which gun it is, and so the note, the wad and the rate of fire, is the hero's gun tree's (GunTree); the scroll
## wheel flips between the guns owned.
##   left click   hold to spray: money for nothing
##   right click  one contract a click: it buys all that can still be bought of the business it hits (Equity), and is void
##                anywhere else. It is never left on the ground.
##
## Hits are reported in bursts, so a stream of bills on one person reads as one line, not dozens.
class_name GunController
extends Node3D

signal applied(text: String)

const LAYER_WORLD := 1
const LAYER_NPC := 4
const LAYER_MACHINE := 8
const RANGE := 30.0
const MUZZLE_SPEED := 17.0
const CONTRACT_COOL := 0.5  # seconds between one contract and the next
const TILT := 0.7  # seconds the panel stays tipped up after a contract
var world: World
var camera: Camera3D
var _was_invest := false  # (a contract goes with each click, not for as long as the button is held)
var _tilt := 0.0
## Off until the player has the gun in their hands (the intro drops it at their feet).
var enabled := true
## Put away without being switched off (riding a bike): invisible, and it won't fire.
var suppressed := false
## Is the hero's hand busy with something up close (the pointer: a stand, a bin, someone in melee range)? Then a click is that,
## and the gun does not spray. The interaction controller's `pointing`, set by the game controller.
var hand: Callable
## Where floating text and flying bills are added; the game controller sets this.
var fx_root: Node

var rig: GunRig
var _cool := 0.0
var _report := {}  # Drone -> {gift, invest, void, stake}: what hit them since the last report
var _report_in := 0.0


func setup(w: World, cam: Camera3D) -> GunController:
	world = w
	camera = cam
	name = "MoneyGun"
	rig = GunRig.new().setup()
	add_child(rig)
	return self


func set_enabled(on: bool) -> void:
	enabled = on
	visible = enabled and not suppressed
	_was_invest = true  # (a right click that put something away is not a contract too: it must be let go first)


func set_suppressed(on: bool) -> void:
	suppressed = on
	visible = enabled and not suppressed
	_was_invest = true


## Flips to the next (+1) or last (-1) of the guns owned (the scroll wheel).
func cycle_gun(step: int) -> void:
	if enabled and not suppressed and world.gun_tree.cycle(step):
		rig.set_gun(world.gun_tree.gun())


## Who the crosshair is on: {drone, point}, with drone null if it's on nothing the gun can pay.
func aim() -> Dictionary:
	var from := camera.global_position
	var to := from - camera.global_basis.z * RANGE
	var q := PhysicsRayQueryParameters3D.create(from, to, LAYER_WORLD | LAYER_NPC | LAYER_MACHINE)
	q.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return {"drone": null, "point": to}
	var d: Drone = null
	var c: Object = hit.collider
	if c.has_meta("drone"):
		d = c.get_meta("drone")
	elif c.has_meta("drone_uid"):
		d = world.drone(c.get_meta("drone_uid"))
	return {"drone": d, "point": hit.position}


func _hand_busy() -> bool:
	return hand.is_valid() and hand.call()


func _process(delta: float) -> void:
	var live := enabled and not suppressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	step(live and Input.is_action_pressed("fire") and not _hand_busy(), delta, Input.is_action_pressed("invest"), live)
	_report_in -= delta
	if _report_in <= 0.0:
		_report_in = 0.4
		flush()


## Moves the gun on by `delta`: the trigger `held` or not (money sprays while it is), and the contract button `invest` down
## or not (one contract as it goes down, if the gun is `live`: out, and the mouse the game's).
func step(held: bool, delta: float, invest := false, live := true) -> void:
	_cool = maxf(0.0, _cool - delta)
	_tilt = maxf(0.0, _tilt - delta)
	rig.set_gun(world.gun_tree.gun())  # (a bench may have fitted a new one)
	if invest and not _was_invest and live and _cool <= 0.0 and world.gun_tree.invests():
		_cool = CONTRACT_COOL
		_tilt = TILT
		shoot_contract()
	elif held and _cool <= 0.0:
		_cool = 1.0 / world.gun_tree.shots_per_second()
		shoot()
	_was_invest = invest
	rig.set_mode("invest" if _tilt > 0.0 else "gift")


## Prints one shot and throws it toward whatever the crosshair is on: a note, or a wad, split among the gun's pellets. Returns
## the first.
func shoot() -> Bill:
	var a := aim()
	rig.play_fire()
	var from := rig.muzzle.global_position
	var gun := world.gun_tree.gun()
	var aimed: Vector3 = ((a.point as Vector3) - from).normalized()
	var spread: float = gun.spread
	var first: Bill = null
	for k in int(gun.pellets):
		var dir := aimed.rotated(camera.global_basis.y, randf_range(-spread, spread)).rotated(camera.global_basis.x, randf_range(-spread * 0.7, spread * 1.3))
		var bill := world.gun.fire(world.gun_tree.shot_value() / int(gun.pellets), "gift")
		var p := BillProjectile.new().launch(bill, world, from + dir * 0.5, dir * MUZZLE_SPEED * randf_range(0.92, 1.05), _on_hit, gun.size)
		_fx().add_child(p)
		if first == null:
			first = bill
	return first


## Spits a contract toward whatever the crosshair is on.
func shoot_contract() -> Contract:
	var a := aim()
	rig.play_fire()
	var from := rig.muzzle.global_position
	var dir: Vector3 = (a.point - from).normalized()
	dir = dir.rotated(camera.global_basis.y, randf_range(-0.01, 0.01)).rotated(camera.global_basis.x, randf_range(-0.005, 0.015))
	var c := world.gun.fire_contract()
	var p := ContractProjectile.new().launch(c, world, from + dir * 0.5, dir * MUZZLE_SPEED * 1.15, _on_hit)
	_fx().add_child(p)
	return c


## A bill or contract reached someone: note it for the next report.
func _on_hit(d: Drone, result: Dictionary) -> void:
	var r: Dictionary = _report.get(d, {"gift": 0.0, "invest": 0.0, "void": false, "stake": 0.0})
	match result.result:
		"gift":
			r.gift += result.amount
		"invest":
			r.invest += result.amount
			r.stake = result.stake
		"void":
			r.void = true
			r.stake = result.stake
	_report[d] = r


## Says what the last burst did, once per person.
func flush() -> void:
	for d in _report:
		var r: Dictionary = _report[d]
		var parts: Array[String] = []
		if r.gift > 0.0:
			parts.append("gift $%d" % roundi(r.gift))
		if r.invest > 0.0:
			parts.append("invested $%d: you own %d%%" % [roundi(r.invest), Equity.percent(r.stake)])
		if r.void and r.invest <= 0.0:
			parts.append("nothing to invest in" if r.stake < 0.0 else _full(r.stake))
		var text := ", ".join(parts)
		_float_text(d, text, r.invest > 0.0 or r.void)
		applied.emit("%s: %s" % [d.shown_name(), text])
	_report.clear()


## Hands someone a gift or an investment of up to `amount` straight away, with no flying bills. For scripted
## use (tests and the capture tool); returns a line describing what happened.
func apply(d: Drone, amount: float, invest := false) -> String:
	var text := ""
	if not invest:
		world.gun.gift(d, amount)
		text = "gift $%d" % roundi(amount)
	else:
		var r: Dictionary = world.gun.invest_ex(d, amount)
		if r.stake < 0.0:
			text = "nothing to invest in"
		elif r.accepted <= 0.0:
			text = _full(r.stake)
		else:
			text = "invested $%d: you own %d%%" % [roundi(r.accepted), Equity.percent(r.stake)]
	_float_text(d, text, invest)
	applied.emit("%s: %s" % [d.shown_name(), text])
	return text


func _full(stake: float) -> String:
	return "you own the most you can for now (%d%%)" % Equity.percent(stake)


func _fx() -> Node:
	return fx_root if fx_root != null else get_tree().root


func _float_text(d: Drone, text: String, investing: bool) -> void:
	var l := Look.label3d(_fx(), text, Vector3(d.pos.x, 2.4, d.pos.y), 44, 120.0)
	l.modulate = Color(0.55, 0.9, 0.6) if investing else Color(0.95, 0.88, 0.4)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", 3.6, 1.2)
	tw.tween_property(l, "modulate:a", 0.0, 1.2)
	tw.chain().tween_callback(l.queue_free)
