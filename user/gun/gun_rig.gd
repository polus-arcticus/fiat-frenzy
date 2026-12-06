## VIEW. The money gun in the player's hands. The model is a skinned mesh with five bones (gun, trigger,
## drum, bill, panel) and three clips (Idle, Fire, Jam). Here the bones are also driven from code, after the
## clips have played, for the things the clips don't have:
##   charging  the drum spins up faster and faster, the trigger is held back, the whole gun starts to shake
##   switching the gun rolls over once, the panel tilts to show the mode, and the drum clicks round
## While a Fire or Jam clip is playing it is left alone. Each gun past the pistol is the same one with bigger parts bolted on
## (a longer, wider barrel, a magazine, a second barrel). It only reads what the controller tells it.
class_name GunRig
extends Node3D

const GUN := preload("res://assets/models/money_gun.glb")
const PANEL_ANGLE := {"gift": 90.0, "invest": 48.0}  # degrees: the panel's flat (gift) or tipped up (invest)
const ROLL_TIME := 0.34

var model: Node3D
var muzzle: Marker3D
var mode := "gift"
var gun_id := "gun_pistol"
var parts: Node3D  # what is bolted on for the gun in hand

var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _bones := {}
var _rest := {}     # bone -> its rest transform
var _roll := -1.0   # seconds into a roll, or -1
var _drum := 0.0    # the drum's extra spin, radians
var _panel := 90.0  # degrees now


func setup() -> GunRig:
	name = "GunRig"
	process_priority = 10  # after the animation player, so the code wins where it means to
	model = Look.model(GUN)
	add_child(model)
	_anim = model.find_child("AnimationPlayer", true, false)
	if _anim:
		_anim.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		_anim.play("Idle")
		_anim.animation_finished.connect(func(_n): _anim.play("Idle", 0.15))
	_skeleton = model.find_child("Skeleton3D", true, false)
	if _skeleton:
		for i in _skeleton.get_bone_count():
			_bones[_skeleton.get_bone_name(i)] = i
			_rest[_skeleton.get_bone_name(i)] = _skeleton.get_bone_rest(i)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	muzzle = Marker3D.new()
	muzzle.position = Vector3(0, 0.02, -0.3)
	model.add_child(muzzle)
	return self


func play_fire() -> void:
	if _anim:
		_anim.play("Fire")


## Tips the panel for `new_mode`: up while a contract goes.
func set_mode(new_mode: String) -> void:
	mode = new_mode


## Becomes the gun `gun` (a GunTree node), rolling over as it does.
func set_gun(gun: Dictionary) -> void:
	if gun.id == gun_id:
		return
	gun_id = gun.id
	_roll = 0.0
	if parts != null:
		parts.queue_free()
	parts = Node3D.new()
	model.add_child(parts)
	var steel := Color(0.22, 0.24, 0.28)
	var brass := Color(0.85, 0.7, 0.3)
	muzzle.position = Vector3(0, 0.02, -0.3)
	match gun_id:
		"gun_smg":
			Look.box(parts, Vector3(0.05, 0.05, 0.22), Vector3(0, 0.02, -0.36), steel)        # a longer barrel
			Look.box(parts, Vector3(0.045, 0.17, 0.06), Vector3(0, -0.13, -0.14), brass)      # and a magazine
			muzzle.position.z = -0.47
		"gun_shotgun":
			for x in [-0.04, 0.04]:
				Look.box(parts, Vector3(0.07, 0.07, 0.34), Vector3(x, 0.02, -0.42), steel)    # two wide barrels
				Look.box(parts, Vector3(0.085, 0.085, 0.04), Vector3(x, 0.02, -0.59), brass)  # with brass mouths
			Look.box(parts, Vector3(0.17, 0.06, 0.12), Vector3(0, -0.05, -0.4), Color(0.4, 0.27, 0.18))  # the pump
			muzzle.position.z = -0.61
	for mi in parts.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Is it in the middle of switching?
func rolling() -> bool:
	return _roll >= 0.0


## The clips that are in charge of the bones while they play.
func _clip_playing() -> bool:
	return _anim != null and _anim.is_playing() and _anim.current_animation in ["Fire"]


func _process(delta: float) -> void:
	if _roll >= 0.0:
		_roll += delta
		var t := clampf(_roll / ROLL_TIME, 0.0, 1.0)
		model.rotation.z = TAU * (t * t * (3.0 - 2.0 * t))  # one full turn about the barrel, eased
		if t >= 1.0:
			_roll = -1.0
			model.rotation.z = 0.0
			_drum += PI * 0.5  # the drum clicks a quarter round as it lands
	_panel = move_toward(_panel, PANEL_ANGLE[mode], 420.0 * delta)
	if _skeleton == null or _clip_playing():
		return
	_pose("panel", Basis.from_euler(Vector3(deg_to_rad(_panel), 0, 0)))
	_drum = lerp_angle(_drum, roundf(_drum / TAU) * TAU, 1.0 - exp(-7.0 * delta))  # settles to rest
	_pose("drum", Basis.from_euler(Vector3(_drum, 0, -PI / 2.0)))
	_pose("trigger", Basis.from_euler(Vector3(-PI / 2.0, 0, 0)))
	_skeleton.set_bone_pose_position(_bones.gun, (_rest.gun as Transform3D).origin)


func _pose(bone: String, basis: Basis) -> void:
	if _bones.has(bone):
		_skeleton.set_bone_pose_rotation(_bones[bone], basis.get_rotation_quaternion())
