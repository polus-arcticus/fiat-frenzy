## CONTROLLER. Walking into the lift. The rule and the crossing are the model's (Portals, Hero.step puts the hero out of the
## other end in the tick); this moves the player's body there and says so. Called every frame by GameController.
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
	var out := world.hero.take_crossing()
	if out == null:
		return false
	player.teleport(Ground.at(out.exit_point(), 0.1), out.exit_yaw())
	player.level_gaze()
	hud.notify("The lift hums, and the doors open somewhere else.")
	return true
