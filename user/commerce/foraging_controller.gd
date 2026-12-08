## CONTROLLER. The hero's hands in the town's waste: a click at a bin or a tap opens it like a chest (take what is in it, put
## back what it keeps; a tap's screen has its Drink button), a click at the bottle depot hands the bottles in. (Hauling a stand
## its goods is on its screen: click them in the bag. The rules are Foraging and Commerce; this offers them as verbs.)
class_name ForagingController
extends RefCounted

var world: World
var hud: Hud
var _ic: InteractionController


func setup(w: World, h: Hud, interaction: InteractionController) -> ForagingController:
	world = w
	hud = h
	_ic = interaction
	interaction.add_verb("interact", _depot_prompt, _hand_in, true)
	interaction.add_verb("interact", _bin_prompt, _open_bin)
	return self


func _on_foot() -> bool:
	var f := -_ic.player.camera.global_transform.basis.z  # (where the hero is looking: only what they face is the bin, tap or depot)
	world.foraging.look = Vector2(f.x, f.z).normalized() if Vector2(f.x, f.z).length() > 0.05 else Vector2.ZERO
	return world.hero.is_on_foot() and world.player.care == ""


func _depot_prompt() -> String:
	var n := world.player.carry.count(Foraging.BOTTLE)
	if not _on_foot() or n <= 0 or world.foraging.depot_near() == null:
		return ""
	return "hand in %d bottle%s ($%d)" % [n, "" if n == 1 else "s", roundi(Deposit.DEPOSIT * n)]


func _hand_in() -> void:
	hud.notify(world.foraging.hand_in(world.foraging.depot_near()).text)


func _bin_prompt() -> String:
	var bin := world.foraging.bin_near() if _on_foot() else null
	if bin == null:
		return ""
	if bin.is_skip():
		return "search the %s" % WasteBin.label_of(bin.kind)
	return "open the tap" if bin.kind == "fountain" else "search the %s bin" % WasteBin.label_of(bin.kind)


func _open_bin() -> void:
	_ic.open_bin(world.foraging.bin_near())


