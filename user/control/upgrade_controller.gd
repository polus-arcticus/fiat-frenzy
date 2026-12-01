## CONTROLLER. A business whose new level waits on the player's choice (Levels) glows, and so does its owner (Attention): Q at
## the owner opens the upgrade screen. The world holds still while it is up.
class_name UpgradeController
extends Node

var screen: UpgradeScreen

var _w: World
var _hud: Hud
var _ic: InteractionController


func setup(world: World, interaction: InteractionController, screens: ScreenStack, hud: Hud, sim: SimLoop) -> UpgradeController:
	_w = world
	_ic = interaction
	_hud = hud
	screen = UpgradeScreen.new()
	add_child(screen)
	screens.register(screen)
	screen.opened.connect(func():
		sim.hold("upgrade")
		_hud.show_prompt(""))
	screen.closed.connect(func(): sim.hold("upgrade", false))
	screen.chosen.connect(_on_chosen)
	_ic.add_verb("chat", _prompt, func(): talk(_ic.aim.person()))
	return self


## Hears `owner` out, if their business waits on a choice.
func talk(owner: Drone) -> void:
	var m := _waiting(owner)
	if m != null:
		screen.open(_w, m)


# `d`'s business, if it waits on a choice and they are fit to talk about it, or null.
func _waiting(d: Drone) -> Machine:
	if d == null or d.care != "":
		return null
	var m := _w.machine_of(d)
	return m if m != null and m.working and _w.levels.choice_due(m) > 0 else null


func _prompt() -> String:
	var d := _ic.aim.person()
	var m := _waiting(d)
	return "Q   talk to %s about the %s's upgrade" % [d.shown_name(), m.display_name().to_lower()] if m != null else ""


func _on_chosen(kind: String, product: String) -> void:
	var m := screen.machine
	var why := _w.levels.choose(m, kind, product)
	screen.done()
	if why != "":
		_hud.notify(why)
		return
	var named := product.replace("_", " ")
	_hud.notify({"open": "The %s can make %s now.", "faster": "The %s makes %s faster now.", "leaner": "The %s makes %s on less now."}[kind] % [m.display_name().to_lower(), named])
