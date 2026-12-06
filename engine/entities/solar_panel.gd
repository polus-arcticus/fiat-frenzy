## A solar panel standing in the street, put down by the hero (Placing). It gives a socket on its front while the sun is up,
## which the hero's phone plugs into (Phone.outlet_near). It has no keeper and no stock: it is a fixture, like a barrel fire.
class_name SolarPanel
extends RefCounted

const SOCKET := 0.9  # metres out from its middle, on its front, where the socket stands

var uid := ""  # see World.mint
var zone := "district"
var pos := Vector2.ZERO
var front := Vector2(0, 1)  # (the way the panel and its socket face)
var _solid: Footprint = null


func _init(at := Vector2.ZERO, toward := Vector2(0, 1)) -> void:
	pos = at
	front = toward


## Where its socket stands.
func port_pos() -> Vector2:
	return pos + front * SOCKET


## Does the sun give it power now? (By day only: Clock.)
func live(clock: Clock) -> bool:
	return not clock.is_night()


func solid() -> Footprint:
	if _solid == null:
		_solid = Footprint.of("solar_panel", pos, front)
	return _solid
