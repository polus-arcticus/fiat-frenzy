## CONTROLLER (a query). What the hero's crosshair is on, close enough to use: a stand, someone to talk to, or something
## lying about to pick up. It only looks; it changes nothing.
class_name Aim
extends RefCounted

const STAND_RANGE := 5.0
const TALK_RANGE := 5.0
const PICKUP_RANGE := 3.5
## Melee range: with the gun in hand, a stand or someone is only the one at hand this close; further off a click is the gun's.
const MELEE_RANGE := 3.0

var _player: PlayerController
var _world: World


func _init(p: PlayerController, w: World) -> void:
	_player = p
	_world = w


## The stand the crosshair is on, if it is close enough to trade with.
func machine() -> Machine:
	var hit := _ray(_reach(STAND_RANGE), GunController.LAYER_MACHINE)
	if hit.is_empty() or not hit.collider.has_meta("machine"):
		return null
	var m: Machine = hit.collider.get_meta("machine")
	return m if _world.commerce.can_reach(m) else null


## The locker (Lockers) the crosshair is on, close enough to use: {machine, item, out}, or {}.
func locker() -> Dictionary:
	var hit := _ray(_reach(STAND_RANGE), GunController.LAYER_MACHINE)
	if hit.is_empty() or not hit.collider.has_meta("locker"):
		return {}
	var m: Machine = hit.collider.get_meta("locker")
	if not _world.commerce.can_reach(m) or Lockers.of(m).is_empty():
		return {}
	return {"machine": m, "item": hit.collider.get_meta("locker_item"), "out": hit.collider.get_meta("locker_out")}


## Whoever the crosshair is on, within talking distance (anyone: the caller decides who is worth talking to).
func person() -> Drone:
	var hit := _ray(_reach(TALK_RANGE), GunController.LAYER_NPC)
	return hit.collider.get_meta("drone") if not hit.is_empty() and hit.collider.has_meta("drone") else null


## Something lying about to pick up (the gun), if the crosshair is on it and it's close.
func pickup() -> GunPickupView:
	var hit := _ray(PICKUP_RANGE, GunController.LAYER_MACHINE)
	if hit.is_empty() or not hit.collider.has_meta("pickup"):
		return null
	return hit.collider.get_meta("pickup")


# How far a thing is within reach: melee range once the hero has the gun (it sprays at anything further), else as given.
func _reach(base: float) -> float:
	return minf(base, MELEE_RANGE) if _world.gun_owned else base


func _ray(reach: float, layer: int) -> Dictionary:
	var cam := _player.camera
	var from := cam.global_position
	# (in third person the camera is behind the hero: the reach is measured from them, not from the camera)
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * (reach + _player.view_back()), layer)
	q.collide_with_areas = true
	return _player.get_world_3d().direct_space_state.intersect_ray(q)
