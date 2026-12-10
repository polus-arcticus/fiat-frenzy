## A runner's stall: where they wait between loads, put down as they come to a town (Lodging). The haulage trade's Premises, and
## the start of a depot (not built: no stock of its own yet, and nothing to buy).
class_name HaulerStall
extends Premises


func _init(at := Vector2.ZERO, toward := Vector2(0, 1)) -> void:
	kind = "hauler_stall"
	trade = "haulage"
	pos = at
	front = toward
