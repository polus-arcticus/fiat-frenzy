## CONTROLLER. The upgrade rooms (Banks): draws the branches' doors and their room, and offers what E does at a door, at the
## way back down, and at a bench, where the gun that has been earned is fitted (GunTree.fit).
class_name BankController
extends Node

var world: World
var player: PlayerController
var hud: Hud
var room_view: UpgradeRoomView  # the branches' room, or null if the world has no branch


func setup(w: World, p: PlayerController, h: Hud, parent: Node, interaction: InteractionController) -> BankController:
	world = w
	player = p
	hud = h
	name = "BankController"
	for door in w.banks.doors:
		parent.add_child(BranchDoorView.new().setup(door))
	if not w.banks.room.is_empty():
		room_view = UpgradeRoomView.new().setup(w.banks.room, w.gun_tree, "PRIVATE CLIENT SERVICES\nInstruments by appointment.")
		parent.add_child(room_view)
	interaction.add_verb("interact", _door_prompt, _go_in)
	interaction.add_verb("interact", _exit_prompt, _go_out)
	interaction.add_verb("interact", _bench_prompt, _use_bench)
	return self


func _on_foot() -> bool:
	return world.hero.is_on_foot() and world.player.care == ""


func _door_prompt() -> String:
	var door := world.banks.door_near(world.player.pos)
	if door.is_empty() or world.banks.inside() or not _on_foot():
		return ""
	return "E   take the lift up (%s)" % ("bank" if door.name == "bank" else "bank offices")


func _go_in() -> void:
	var to := world.banks.enter(world.banks.door_near(world.player.pos))
	_move(to, 0.0)  # (facing into the room)


func _exit_prompt() -> String:
	return "E   take the lift down" if _on_foot() and world.banks.exit_near(world.player.pos) else ""


func _go_out() -> void:
	var yaw := world.banks.came_yaw
	_move(world.banks.leave(), yaw)


func _move(to: Vector2, yaw: float) -> void:
	player.teleport(Ground.at(to, 0.1), yaw)
	player.level_gaze()
	hud.notify("The lift hums, and the doors open somewhere else.")


func _bench_prompt() -> String:
	if not _on_foot() or not world.gun_owned or not world.banks.bench_near(world.player.pos):
		return ""
	if world.gun_tree.to_fit() != "":
		return "E   lay your gun in the cradle"
	var next := world.gun_tree.next_gun()
	if next.is_empty():
		return "The cradle has nothing for you."
	return "The cradle waits: you have given %s of %s" % [Wealth.text(floorf(world.ledger.given)), Wealth.text(next.earn)]


func _use_bench() -> void:
	var id := world.gun_tree.fit()
	if id != "":
		hud.show_caption("The cradle closes, hums and opens. You take back a %s. Nobody looked." % str(GunTree.node(id).name).to_lower(), 5.0)
