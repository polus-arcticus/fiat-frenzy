## CONTROLLER. Talking to a farmer (Q): what is happening to their crop now, in their words, and what it will take, read
## through on the dialogue screen. The words are the crop's own (Crops), so any farmer, anywhere, tells it as it is.
class_name FarmerTalk
extends Node

var world: World
var player: PlayerController
var hud: Hud
var dialogue: DialogueScreen
var ic: InteractionController


## Adds the verb to `interaction`.
func setup(w: World, p: PlayerController, h: Hud, d: DialogueScreen, interaction: InteractionController) -> FarmerTalk:
	world = w
	player = p
	hud = h
	dialogue = d
	ic = interaction
	name = "FarmerTalk"
	ic.add_verb("chat",
		func() -> String:
			var m := farm_of(ic.aim.person())
			return "Q   ask about the %s" % _crop_word(m) if m != null else "",
		func(): talk(ic.aim.person()))
	return self


## The farm `d` keeps, if they are a farmer on their feet within talking distance, else null.
func farm_of(d: Drone) -> Machine:
	if d == null or d.unconscious() or player.ground_pos().distance_to(d.pos) > Sage.TALK_RANGE:
		return null
	var m := world.machine_of(d)
	return m if m != null and m.crop != null else null


## What a farmer of `m` has to say now: the stage, a thing worth knowing about it, and where the crop stands.
func pages(m: Machine) -> Array:
	var crop := m.crop
	var stage := crop.now(m)
	var out: Array = [stage.says, stage.fact]
	if not m.working:
		out.append("None of it happens while my stand is in pieces.")
	elif crop.held(m) or crop.standing > 0:
		out.append("It's fully grown, but my stall is full. It can stand out there until something sells.")
	elif crop.wants_work(m):
		out.append("It's waiting on me to %s. I get to it between eating and drinking." % stage.job)
	else:
		out.append("Nothing to do but let it grow. Harvest in about %d minutes of yours. %s" % [ceili(crop.until_harvest(m) / 60.0), Crops.of(m.item).note])
	return out


func talk(d: Drone) -> void:
	var m := farm_of(d)
	if m == null or dialogue.visible or not player.controls_enabled:
		return
	dialogue.handler = self
	hud.show_prompt("")
	player.look_toward(Vector3(d.pos.x, 1.55, d.pos.y))
	dialogue.read("%s  ·  %s, %s" % [d.label, world.profession_of(d), str(m.crop.now(m).name).to_lower()], pages(m))


## The piece has been read through.
func dialogue_finished() -> void:
	dialogue.close()


func _crop_word(m: Machine) -> String:
	return "wheat" if m.item == "grain" else str(m.item)
