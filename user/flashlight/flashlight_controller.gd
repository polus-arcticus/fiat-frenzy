## CONTROLLER. The hero's flashlight (an electronics bench's level 2): gear, switched on and off with L, a beam that goes where
## the camera looks. In third person it shines from the hero's chest. (A first try, for the dark night: no battery yet.)
class_name FlashlightController
extends Node

const ITEM := "flashlight"

var on := false
var beam: SpotLight3D

var _w: World
var _player: PlayerController
var _hud: Hud


func setup(w: World, player: PlayerController, hud: Hud, parent: Node) -> FlashlightController:
	_w = w
	_player = player
	_hud = hud
	name = "FlashlightController"
	beam = SpotLight3D.new()
	beam.spot_range = 28.0
	beam.spot_angle = 27.0
	beam.spot_angle_attenuation = 1.8  # (a soft edge)
	beam.light_energy = 3.2
	beam.light_color = Color(1.0, 0.95, 0.84)
	beam.shadow_enabled = true
	beam.visible = false
	parent.add_child(beam)
	return self


func owned() -> bool:
	return _w.player != null and _w.player.gear.count(ITEM) > 0


func switch(to: bool) -> void:
	on = to and owned()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("flashlight"):
		return
	if not owned():
		_hud.notify("You have no flashlight in your loadout (an electronics bench sells one at level 2).")
		return
	switch(not on)


func _process(_delta: float) -> void:
	beam.visible = on and owned() and _w.player.care == ""
	if not beam.visible:
		return
	var look := _player.camera.global_transform
	if _player.third_person:
		look.origin = _player.global_position + Vector3(0, 1.3, 0) - look.basis.z * 0.6  # (clear of their own body)
	else:  # (held low in the left hand, so what it lights throws a shadow you can see)
		look.origin += look.basis * Vector3(-0.3, -0.28, 0.0)
	beam.global_transform = look
