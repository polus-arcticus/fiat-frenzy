## VIEW. The hero's hand and phone, held in front of the first-person camera: raised out of the pocket (low, to the right) into
## view, and put back. Where its glass is on the window (`glass`) is where PhoneScreen lays what is on it.
class_name PhoneView
extends Node3D

const WIDTH := 0.2
const HEIGHT := 0.4
const DISTANCE := 0.36                       # in front of the camera
const UP := Vector3(0.02, -0.005, -DISTANCE)  # held to be looked at...
const DOWN := Vector3(0.22, -0.55, -0.3)     # ...and away in the pocket
const DOWN_TILT := Vector3(-0.7, -0.4, -0.35)
const TAKE := 0.35                           # seconds to get it out or away
const CASE := Color(0.14, 0.15, 0.2)
const SKIN := Color(0.86, 0.64, 0.5)
const SLEEVE := Color(0.24, 0.32, 0.42)

var raised := false
var _tween: Tween


func _init() -> void:
	name = "Phone"
	visible = false
	position = DOWN
	rotation = DOWN_TILT
	Look.box(self, Vector3(WIDTH + 0.016, HEIGHT + 0.036, 0.012), Vector3(0, 0, -0.007), CASE)
	# the hand under and behind it: the palm, four fingers round the left edge, the thumb up the right, and the arm
	Look.box(self, Vector3(0.15, 0.13, 0.035), Vector3(0.015, -0.17, -0.032), SKIN)
	for k in 4:
		Look.box(self, Vector3(0.05, 0.028, 0.045), Vector3(-WIDTH * 0.5 - 0.016, -0.04 - k * 0.04, -0.01), SKIN.darkened(0.04 * (k % 2)))
	Look.box(self, Vector3(0.036, 0.12, 0.036), Vector3(WIDTH * 0.5 + 0.022, -0.13, -0.004), SKIN, Vector3(0, 0, 0.18))
	Look.box(self, Vector3(0.12, 0.28, 0.07), Vector3(0.07, -0.34, -0.05), SKIN, Vector3(0, 0, 0.35))
	Look.box(self, Vector3(0.145, 0.2, 0.09), Vector3(0.13, -0.48, -0.052), SLEEVE, Vector3(0, 0, 0.35))


func take_out() -> void:
	raised = true
	visible = true
	_move(UP, Vector3.ZERO)


func put_away() -> void:
	if not raised:
		return
	raised = false
	_move(DOWN, DOWN_TILT).finished.connect(func(): visible = raised)


## Is it up where it can be read?
func up() -> bool:
	return raised and position.distance_to(UP) < 0.005


## The phone's glass on the window, as it is when held up.
func glass(camera: Camera3D) -> Rect2:
	var a := camera.unproject_position(camera.global_transform * (UP + Vector3(-WIDTH * 0.5, HEIGHT * 0.5, 0)))
	var b := camera.unproject_position(camera.global_transform * (UP + Vector3(WIDTH * 0.5, -HEIGHT * 0.5, 0)))
	return Rect2(a, b - a).abs()


func _move(to: Vector3, tilt: Vector3) -> Tween:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position", to, TAKE)
	_tween.tween_property(self, "rotation", tilt, TAKE)
	return _tween
