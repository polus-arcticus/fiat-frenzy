## MODEL. What the opening crash leaves in the world: the helicopter's bankers, round the wreck with a little cash on them, and
## the cash that went flying. A new game begun without the cinematic has it happen at once (`happen`: StoryBoot); the intro
## (IntroController) plays the same out, throwing the bills itself.
class_name Crash
extends RefCounted

## Where the bankers land, as (along the street, across it) from the wreck.
const BANKER_SPOTS := [Vector2(-2.5, -1.5), Vector2(3.0, 1.2), Vector2(-1.0, 2.2)]
const BANKER_CASH := 12.0
const CASH_BILLS := 10
const CASH_VALUE := 5.0
const STREWN := Vector2(1.5, 6.0)  # metres from the wreck the cash comes down, with nobody watching it fly


## The bankers arrive. Returns them (their views are the caller's to make).
static func bankers(w: World, sc: Scenario) -> Array[Drone]:
	var out: Array[Drone] = []
	for spot in BANKER_SPOTS:
		var d := w.add_person(sc.offset_on_street(sc.wreck_pos, spot.x, spot.y), BANKER_CASH)
		d.profession = "Banker"
		d.look = QuestBook.GUESTS
		out.append(d)
	return out


## Their cash, printed and in the air: the caller lands each bill (Gun.land).
static func cash(w: World) -> Array[Bill]:
	var out: Array[Bill] = []
	for i in CASH_BILLS:
		out.append(w.gun.fire(CASH_VALUE, "gift"))
	return out


## All of it at once: the bankers there and the bills lying round the wreck. Returns the bankers.
static func happen(w: World, sc: Scenario) -> Array[Drone]:
	var out := bankers(w, sc)
	var dice := w.random()
	for bill in cash(w):
		w.gun.land(bill, sc.wreck_pos + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(STREWN.x, STREWN.y))
	return out
