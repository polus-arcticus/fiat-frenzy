## VIEW. Real light from the street lamps at night. The lamps' glowing glass and painted pools light
## nothing that stands in them, so a handful of spotlights go to whichever lamp heads (group "lamp_heads": StreetThingsBuilder)
## are nearest the camera, and light the street, its walls and its people.
class_name LampLights
extends Node3D

const COUNT := 24        # lamps lit for real at once
const SHADOWED := 6      # of them, the nearest cast shadows
const EVERY := 0.4       # seconds between choosing again

var _lights: Array[SpotLight3D] = []
var _wait := 0.0
var _heads := {}  # a "lamp_heads" node's id -> where its lamps' heads are (read once: lamps don't move)


func _ready() -> void:
	name = "LampLights3D"
	for i in COUNT:
		var l := SpotLight3D.new()
		l.rotation.x = -PI / 2.0
		l.spot_range = 9.5
		l.spot_angle = 62.0
		l.spot_angle_attenuation = 0.6
		l.light_energy = 2.0
		l.light_color = Color(1.0, 0.8, 0.45)
		l.shadow_enabled = i < SHADOWED
		l.visible = false
		add_child(l)
		_lights.append(l)


## Switched on while it is night (DayNight).
func set_lit(lit: bool) -> void:
	visible = lit


func _process(delta: float) -> void:
	_wait -= delta
	var camera := get_viewport().get_camera_3d()
	if not visible or camera == null or _wait > 0.0:
		return
	_wait = EVERY
	var eye := camera.global_position
	var heads: Array[Vector3] = []
	for node in get_tree().get_nodes_in_group("lamp_heads"):
		for at in _heads_of(node as MultiMeshInstance3D):
			if at.distance_squared_to(eye) < 70.0 * 70.0:
				heads.append(at)
	heads.sort_custom(func(a, b): return a.distance_squared_to(eye) < b.distance_squared_to(eye))
	for i in COUNT:
		_lights[i].visible = i < heads.size()
		if i < heads.size():
			_lights[i].global_position = heads[i] - Vector3(0, 0.1, 0)


func _heads_of(many: MultiMeshInstance3D) -> PackedVector3Array:
	var id := many.get_instance_id()
	if not _heads.has(id):
		var out := PackedVector3Array()
		for i in many.multimesh.instance_count:
			out.append(many.global_transform * (many.multimesh.get_instance_transform(i) * StreetThingsBuilder.LAMP_HEAD))
		_heads[id] = out
	return _heads[id]
