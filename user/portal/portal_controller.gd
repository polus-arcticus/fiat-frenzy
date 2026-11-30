## CONTROLLER. Walking into the lift. The rule is the model's (Portals, Portal); this moves the player's body out of the other
## end and says so. Called every frame by GameController.
class_name PortalController
extends Node

var world: World
var player: PlayerController
var hud: Hud


func setup(w: World, p: PlayerController, h: Hud) -> PortalController:
	world = w
	player = p
	hud = h
	return self


## Sends the player through if they are standing in a doorway. Returns true if they went.
func update() -> bool:
	if world.player.care != "" or not player.controls_enabled:
		return false
	var ring := world.portals.at(player.ground_pos())
	if ring == null or ring.twin == null:
		return false
	var out := ring.twin.exit_point()
	player.teleport(Ground.at(out, 0.1), ring.twin.exit_yaw())
	player.level_gaze()
	world.portals.cross(world.player, ring)
	world.commerce.pick_up_cash()
	hud.notify("The lift hums, and the doors open somewhere else.")
	return true
