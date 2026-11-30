## CONTROLLER. The money gun in the player's hands. Hold fire to print bills: each is a real Bill in the
## model, and a paper projectile in the world. A bill that hits someone is delivered by its mode, and one
## that misses lands in the street for anyone to pick up (the player by walking over it, NPCs by fetching
## it). The bill's size, the rate of fire and the modes it has are the hero's gun tree's (GunTree). Two modes for now,
## changed with the scroll wheel:
##   GIFT    hold to spray bills: money for nothing, earns rep
##   INVEST  one contract a click: it buys all that can still be bought of the business it hits (Equity), and is void
##           anywhere else. It is never left on the ground.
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
var mode := "gift"
var world: World
var camera: Camera3D
var _was_held := false  # (a contract goes with each pull of the trigger, not for as long as it is held)
## Off until the player has the gun in their hands (the intro drops it at their feet).
var enabled := true
## Put away without being switched off (riding a bike): invisible, and it won't fire.
var suppressed := false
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


func toggle_mode() -> void:
	cycle_mode(1)


func set_enabled(on: bool) -> void:
	enabled = on
	visible = enabled and not suppressed


func set_suppressed(on: bool) -> void:
	suppressed = on
	visible = enabled and not suppressed


## Steps through the modes (the scroll wheel): +1 next, -1 previous.
func cycle_mode(step: int) -> void:
	if not enabled:
		return
	var modes := world.gun_tree.modes()  # (the finance modes the hero has: see GunTree)
	mode = modes[posmod(modes.find(mode) + step, modes.size())]
	rig.set_mode(mode)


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


func _process(delta: float) -> void:
	step(enabled and not suppressed and Input.is_action_pressed("fire") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, delta)
	_report_in -= delta
	if _report_in <= 0.0:
		_report_in = 0.4
		flush()


## Moves the gun on by `delta` with the trigger `held` or not. Gift mode sprays bills while held. Invest mode spits one
## contract at each pull.
func step(held: bool, delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	rig.set_mode(mode)  # keeps the rig in step if the mode was set directly
	if mode == "invest":
		if held and not _was_held and _cool <= 0.0:
			_cool = CONTRACT_COOL
			shoot_contract()
	elif held and _cool <= 0.0:
		_cool = 1.0 / world.gun_tree.shots_per_second()
		shoot()
	_was_held = held


## Prints one bill and sends it toward whatever the crosshair is on.
func shoot() -> Bill:
	var a := aim()
	rig.play_fire()
	var from := rig.muzzle.global_position
	var target: Vector3 = a.point
	var dir := (target - from).normalized()
	dir = dir.rotated(camera.global_basis.y, randf_range(-0.03, 0.03)).rotated(camera.global_basis.x, randf_range(-0.02, 0.04))
	var bill := world.gun.fire(world.gun_tree.bill_value(), mode)
	var p := BillProjectile.new().launch(bill, world, from + dir * 0.5, dir * MUZZLE_SPEED * randf_range(0.92, 1.05), _on_hit)
	_fx().add_child(p)
	return bill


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
		applied.emit("%s: %s" % [d.label if d.label != "" else d.kind, text])
	_report.clear()


## Hands someone a gift or an investment of up to `amount` straight away, with no flying bills. For scripted
## use (tests and the capture tool); returns a line describing what happened.
func apply(d: Drone, amount: float) -> String:
	var text := ""
	if mode == "gift":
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
	_float_text(d, text, mode == "invest")
	applied.emit("%s: %s" % [d.label if d.label != "" else d.kind, text])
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
