## VIEW PART. Ways of walking besides the model's own (its Walk, a labourer's heavy tread), made here as clips on the same
## rig, from one table: how far the legs and arms swing, how the knees and elbows bend, the bounce in the hips, the lean, and
## where the head goes.
##   Stroll   light and cheery: a bounce, a free arm swing, a little tilt of the head
##   Brisk    a commuter's: quick, leaning in, elbows bent
##   Wander   a visitor's: slow, looking about them
class_name Gaits
extends RefCounted

const LIBRARY := "gait"
const KEYS := 16  # a stride
## seconds a stride (two steps); strides a clip; radians: leg, knee, arm, elbow, lean, twist (chest), tilt and look (head);
## metres of bounce; metres a second its feet cover.
const TABLE := {
	"Stroll": {"stride": 0.92, "strides": 2, "leg": 0.52, "knee": 0.8, "arm": 0.62, "elbow": 0.3, "lean": -0.02, "twist": 0.12, "tilt": 0.09, "look": 0.0, "bounce": 0.05, "pace": 1.4},
	"Brisk": {"stride": 0.74, "strides": 1, "leg": 0.56, "knee": 0.75, "arm": 0.42, "elbow": 0.85, "lean": 0.13, "twist": 0.07, "tilt": 0.0, "look": 0.0, "bounce": 0.022, "pace": 1.8},
	"Wander": {"stride": 1.3, "strides": 3, "leg": 0.34, "knee": 0.5, "arm": 0.22, "elbow": 0.18, "lean": -0.05, "twist": 0.05, "tilt": 0.05, "look": 0.75, "bounce": 0.02, "pace": 0.9},
}

static var _library: AnimationLibrary = null


## Gives `player` (a rigged model's) the clips, as "gait/Stroll" and so on.
static func add_to(player: AnimationPlayer, skeleton: Skeleton3D) -> void:
	if _library == null:
		_library = AnimationLibrary.new()
		for clip in TABLE:
			_library.add_animation(clip, _make(skeleton, TABLE[clip]))
	if not player.has_animation_library(LIBRARY):
		player.add_animation_library(LIBRARY, _library)


## How fast to play `clip` for someone covering `speed` metres a second, so their feet roughly keep to the ground.
static func rate(clip: String, speed: float) -> float:
	var named := clip.trim_prefix(LIBRARY + "/")
	return clampf(speed / float(TABLE[named].pace), 0.75, 1.35) if TABLE.has(named) else 1.0


static func _make(skeleton: Skeleton3D, g: Dictionary) -> Animation:
	var a := Animation.new()
	var strides: int = g.strides
	a.length = float(g.stride) * strides
	a.loop_mode = Animation.LOOP_LINEAR
	var side := Vector3.RIGHT    # (swinging fore and aft turns about the model's x; it faces +z, so forward is a negative turn)
	var up := Vector3.UP
	var front := Vector3.BACK
	var left := 1.0 if skeleton.get_bone_global_rest(skeleton.find_bone("thigh.L")).origin.x > 0.0 else -1.0
	var tracks := {}
	for bone in ["hips", "spine", "chest", "head", "thigh.L", "thigh.R", "shin.L", "shin.R", "upper_arm.L", "upper_arm.R", "forearm.L", "forearm.R"]:
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, NodePath("Rig/Skeleton3D:%s" % bone))
		tracks[bone] = t
	var bob := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(bob, NodePath("Rig/Skeleton3D:hips"))
	var hips_rest := skeleton.get_bone_rest(skeleton.find_bone("hips")).origin
	for k in KEYS * strides:
		var time := a.length * k / (KEYS * strides)
		var phase := TAU * time / float(g.stride)
		var swing := sin(phase)
		var turns := {
			"hips": Quaternion(front, 0.04 * swing * left),
			"spine": Quaternion(side, float(g.lean)),
			"chest": Quaternion(up, float(g.twist) * swing),
			"head": Quaternion(up, float(g.look) * sin(TAU * time / a.length) - float(g.twist) * swing * 0.6) * Quaternion(front, float(g.tilt) * sin(phase * 0.5 if strides % 2 == 0 else phase)),
		}
		for leg in [["L", 1.0], ["R", -1.0]]:
			var s: float = swing * leg[1]
			# (the knee bends as the leg comes through, and a touch as it takes the weight)
			var knee: float = float(g.knee) * maxf(0.0, cos(phase) * leg[1]) + 0.08
			turns["thigh." + leg[0]] = Quaternion(side, -float(g.leg) * s)
			turns["shin." + leg[0]] = Quaternion(side, knee)
			turns["upper_arm." + leg[0]] = Quaternion(side, float(g.arm) * s) * Quaternion(front, 0.07 * left * leg[1])
			turns["forearm." + leg[0]] = Quaternion(side, -float(g.elbow) - 0.25 * maxf(0.0, -s))
		for bone in tracks:
			a.rotation_track_insert_key(tracks[bone], time, _local(skeleton, bone, turns[bone]))
		a.position_track_insert_key(bob, time, hips_rest + Vector3(0, float(g.bounce) * (absf(cos(phase)) - 0.5), 0))
	return a


# A turn about the model's own axes, as the bone's pose rotation.
static func _local(skeleton: Skeleton3D, bone: String, turn: Quaternion) -> Quaternion:
	var i := skeleton.find_bone(bone)
	var rest := skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
	var at := skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
	return (rest * (at.inverse() * turn * at)).normalized()
