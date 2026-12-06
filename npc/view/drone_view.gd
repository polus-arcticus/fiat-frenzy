## VIEW. Draws one Drone: a humanoid from the Blender pipeline that follows the model's position and
## plays an animation that fits what the drone is doing. It only reads the model.
class_name DroneView
extends Node3D

const MODELS := {
	"person": preload("res://assets/models/builder.glb"),
	"vendor": preload("res://assets/models/builder.glb"),
	"banker": preload("res://assets/models/banker.glb"),
	"commuter": preload("res://assets/models/banker.glb"),  # (passersby: someone in a suit, someone in work clothes)
	"walker": preload("res://assets/models/builder.glb"),
	"sage": preload("res://assets/models/banker.glb"),
	"clerk": preload("res://assets/models/banker.glb"),
	"guard": preload("res://assets/models/builder.glb"),  # (a hi-vis vest, like the one at the bank's gate)
	"runner": preload("res://assets/models/builder.glb"),
	"keeper": preload("res://assets/models/builder.glb"),
}
const LAYER_NPC := 4
const GAIT_OF := {"commuter": "Brisk", "walker": "Stroll", "tourist": "Wander"}  # how each kind of passerby walks

var drone: Drone
var world: World
var _model: Node3D
var _outfit := ""   # what they are dressed in (Outfits; "" as their model comes)
var _pose: Node3D   # lies the whole body down; the model hangs under it, turned round to face -z
var _anim: AnimationPlayer
var _label: Label3D
var _bars: BarsRig
var _bare := false  # no bars or level shown (go_bare)
var _cart: Node3D = null  # what a runner hauls with (CartView, or BikeTrailerView), for the rig they had when it was made...
var _rig := ""            # ...the rig it was made for (Runner.rig's name)
var _tractor: TractorView  # a farmer's tractor, while they work the land with one
var _bubble: Bubble
var _aura: AuraView
var _last_level := 1
var _playing := ""
var _hold_clip := ""
var _hold_until := 0.0
var _last := Vector3.ZERO
var _speed := 0.0
var _stood_at := Vector2.INF  # where the drone was when its place on the ground was last asked...
var _target := Vector3.ZERO   # ...and that place (Ground.at: asked again only when the drone has moved)
var _label_clock := 0.0
var _tent_shelters: Array = []


func setup(d: Drone, w: World) -> DroneView:
	drone = d
	world = w
	name = ("Drone_" + d.uid).validate_node_name()
	_outfit = Outfits.of(d, w)
	_model = Outfits.model(_outfit, d.uid) if _outfit != "" else Look.model(MODELS[d.look if MODELS.has(d.look) else (d.kind if MODELS.has(d.kind) else "person")])
	# The models are made facing +z (the glTF way), but this view turns -z toward where the drone is going
	# (and puts a runner's cart at -z), so the model is spun half a turn to face the way it walks.
	_pose = Node3D.new()
	_pose.name = "Pose"
	add_child(_pose)
	var flip := Node3D.new()
	flip.name = "Facing"
	flip.rotation.y = PI
	_pose.add_child(flip)
	flip.add_child(_model)
	_anim = _model.find_child("AnimationPlayer", true, false)
	if _anim:
		for clip in ["Idle", "Walk", "Shamble", "Dazed", "Search", "Hammer"]:
			_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		Gaits.add_to(_anim, _model.find_child("Skeleton3D", true, false))
		_anim.seek(randf() * 2.0, true)
	_label = Look.label3d(self, "", Vector3(0, 2.85, 0), 40, 14.0)
	_bars = BarsRig.new()
	add_child(_bars)
	_bubble = Bubble.new()
	add_child(_bubble)
	_aura = AuraView.new()
	add_child(_aura)
	_rig_up()
	Look.pick_area(self, _capsule(), Vector3(0, 0.9, 0), LAYER_NPC, "drone", d)
	position = Ground.at(d.pos)
	_last = position
	_last_level = w.levels.shown(d)
	for m in w.machines:
		if m.shelter != null:
			_tent_shelters.append(m.shelter)
	return self


## A runner's cart or bike, made again when they have traded up; a rider sits up over the pedals.
func _rig_up() -> void:
	if drone.runner == null or str(drone.runner.rig().name) == _rig:
		return
	_rig = str(drone.runner.rig().name)
	if _cart != null:
		_cart.queue_free()
		_cart = null
	var look := str(drone.runner.rig().look)
	var bike := look == "bike" or look == Runner.BUGGY
	if look != Runner.BUGGY:  # (a buggy is its own thing, drawn as a vehicle the hero gets into: BuggyView)
		_cart = BikeTrailerView.new() if bike else CartView.new()
		add_child(_cart)
	_model.position = Vector3(0, BikeTrailerView.SADDLE, -0.2) if bike else Vector3.ZERO  # (the model faces +Z here)
	_model.rotation.x = BikeTrailerView.LEAN if bike else 0.0


## A farmer's tractor, once their farm has one (level 2): under them while they work the land, fitted for the work in hand.
func _farm_rig() -> void:
	var m := world.machine_of(drone)
	if m == null or m.crop == null:
		return
	var tool: String = m.crop.now(m).get("tool", "") if m.level > 1 and drone.job.get("for", "") == "field" and drone.care == "" else ""
	if tool == (_tractor.tool if _tractor != null else ""):
		return
	if _tractor != null:
		_tractor.queue_free()
		_tractor = null
	if tool != "":
		_tractor = TractorView.new(tool)
		add_child(_tractor)
	_model.position = Vector3(0, TractorView.SEAT, 0.35) if tool != "" else Vector3.ZERO


func _capsule() -> CapsuleShape3D:
	var c := CapsuleShape3D.new()
	c.radius = 0.5
	c.height = 1.9
	return c


func _process(delta: float) -> void:
	if drone.kind == "passerby" and not world.visitors.has(drone):
		queue_free()  # (they have gone)
		return
	if drone.pos != _stood_at:  # (up onto the pavement and down off it, up the hill and down: the sim walks flat)
		_stood_at = drone.pos
		_target = Ground.at(drone.pos)
	var target := _target
	global_position = global_position.lerp(target, 1.0 - exp(-14.0 * delta))
	var moved := global_position - _last
	_speed = lerpf(_speed, moved.length() / maxf(delta, 0.0001), 1.0 - exp(-8.0 * delta))
	_last = global_position
	if moved.length() > 0.002:
		rotation.y = lerp_angle(rotation.y, atan2(-moved.x, -moved.z), 1.0 - exp(-10.0 * delta))
	elif drone.face_to.is_finite() and drone.pos.distance_to(drone.face_to) > 0.1:  # standing still, looking at something
		var to := drone.face_to - drone.pos
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.y), 1.0 - exp(-6.0 * delta))
	if world.levels.shown(drone) > _last_level:
		_celebrate()
	_model.visible = (drone.sheltered_in == null or not (drone.sheltered_in in _tent_shelters)) and drone.care != "carried"
	_bars.refresh(drone, _model.visible and not _bare, get_viewport().get_camera_3d(), world.levels.money_bar(drone), world.levels.share_of(drone))
	_aura.visible = drone.aura and _model.visible and drone.care == ""
	_lie_down(delta)
	_play(_pick_animation())
	if _anim:
		_anim.speed_scale = Gaits.rate(_playing, _speed)
	_label_clock -= delta
	if _label_clock <= 0.0:
		_label_clock = 0.5
		_label.text = _caption()
		_label.visible = _model.visible
		_rig_up()
		_farm_rig()
		if _cart != null:
			_cart.refresh(drone)


## Someone who has collapsed lies on the ground, or in their cot, with the bars and name lowered to match.
func _lie_down(delta: float) -> void:
	var lying := drone.care == "down" or drone.care == "patient"
	var k := 1.0 - exp(-6.0 * delta)
	# Lying on their back, head toward +z (the body faces -z, so tipping it back puts the face up).
	_pose.rotation.x = lerp_angle(_pose.rotation.x, PI / 2.0 if lying else 0.0, k)
	_pose.position.y = lerpf(_pose.position.y, (0.6 if drone.care == "patient" else 0.12) if lying else 0.0, k)
	_pose.position.z = lerpf(_pose.position.z, -0.85 if lying else 0.0, k)
	_bars.lower(lying, k)
	_bubble.refresh(drone, world.chatter.of(drone), lying, k, delta)
	_label.position.y = lerpf(_label.position.y, 1.5 if lying else 2.78, k)
	if drone.care == "patient" and not world.hospitals.is_empty():
		var front := world.hospitals[0].front
		rotation.y = lerp_angle(rotation.y, atan2(-front.x, -front.y) + PI, k)  # head toward the street end


## They reached a level: a burst of gold and "LEVEL UP!" floating up over their head.
func _celebrate() -> void:
	_last_level = world.levels.shown(drone)
	var root_node := get_parent()
	var l := Look.label3d(root_node, "LEVEL UP!  Lv %d" % _last_level, global_position + Vector3(0, 3.2, 0), 44, 80.0)
	l.modulate = Color(1.0, 0.9, 0.4)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 1.4, 1.6)
	tw.tween_property(l, "modulate:a", 0.0, 1.6)
	tw.chain().tween_callback(l.queue_free)
	Effects.burst(root_node, global_position + Vector3(0, 1.5, 0), [Color(1.0, 0.9, 0.4), Color(1.0, 0.7, 0.2, 0.0)], 36, 5.0, 0.07, 1.0)


## Someone who is not a thing with bars and a level (the story's sage): neither is shown.
func go_bare() -> void:
	_bare = true
	_bars.visible = false


## Pins `thing` on them, at `at` on their body (it goes where the body goes, lying down included).
func wear(thing: Node3D, at: Vector3) -> void:
	thing.position = at
	_pose.add_child(thing)


## Plays `clip` for a while whatever the drone is doing (the bankers sitting dazed after the crash).
func hold_animation(clip: String, seconds: float) -> void:
	_hold_clip = clip
	_hold_until = Time.get_ticks_msec() / 1000.0 + seconds


func _pick_animation() -> String:
	if Time.get_ticks_msec() / 1000.0 < _hold_until:
		return _hold_clip
	if drone.unconscious():
		return "Idle"
	var walking := _speed > 0.3
	if drone.kind == "passerby":  # (people with somewhere to be, or something to see)
		return "gait/%s" % GAIT_OF.get(_outfit, "Stroll") if walking else "Idle"
	if drone.kind == "runner":
		return "Walk" if _speed > 0.3 else "Idle"
	if drone.kind == "vendor":
		var m := world.machine_of(drone)
		if _tractor != null:
			return "Idle"  # (driving)
		if walking:
			return "Walk"
		if drone.job.get("for", "") == "field":
			return "Search"  # (bent to the ground)
		return "Hammer" if m != null and m.working and m.stock() < m.capacity() / 2 else ("Search" if m != null and not m.working else "Idle")
	if walking:
		return "Shamble"
	return "Dazed" if drone.neediest() < 0.3 else "Idle"


func _play(clip: String) -> void:
	if _anim and clip != _playing and _anim.has_animation(clip):
		_playing = clip
		_anim.play(clip, 0.2)


func _caption() -> String:
	var wants: Array = world.needs.demands(drone) if drone.kind != "passerby" else \
		Passersby.NEEDS.filter(func(bar): return drone.bars[bar] < Passersby.WANTS_BELOW).map(func(bar): return Drone.BARS[bar].cls)
	if drone.bars.hunger >= Needs.NEED_BELOW:
		wants = wants.filter(func(cls): return cls != "food")  # (after better food, if there is any: not what anyone calls hungry)
	var line := ""
	if drone.care != "":
		line = {"down": "collapsed, waiting for the ambulance", "patient": "resting in the medical tent"}.get(drone.care, "")
	elif drone.sheltered_in != null:
		line = "warming up"
	elif not wants.is_empty():
		line = {"food": "hungry", "drink": "thirsty", "warmth": "cold", "repair": "wants to fix the stand", "rig": "off to buy a better rig", "haul": "making deliveries", "field": "working the land", "read": "reading", "swap": "off to swap a book", "buy_book": "off to buy a book"}.get(wants[0], "")
	var head := drone.shown_name()
	if not _bare and world.levels.shown(drone) > 0:
		head += "  ·  Lv %d" % world.levels.shown(drone)
	var job := world.profession_of(drone)  # (what they do, under their name)
	if job != "":
		head += "\n" + job
	return head if line == "" else "%s\n%s" % [head, line]
