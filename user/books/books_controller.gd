## CONTROLLER. Books (Books): E at a recycling bin with one thrown out, E at a street box to leave the one in hand or else
## take one, and Q at somebody to give them one.
class_name BooksController
extends RefCounted

var world: World
var hud: Hud
var _ic: InteractionController


func setup(w: World, h: Hud, interaction: InteractionController) -> BooksController:
	world = w
	hud = h
	_ic = interaction
	interaction.add_verb("interact", _box_prompt, _use_box)
	interaction.add_verb("interact", _bin_prompt, _search_bin)
	interaction.add_verb("chat", _give_prompt, _give)
	return self


func _on_foot() -> bool:
	return world.hero.is_on_foot() and world.player.care == ""


func _box_prompt() -> String:
	var box := world.books.box_near() if _on_foot() else null
	if box == null:
		return ""
	if world.books.held() > 0 and box.room() > 0:
		return "E   leave a book (%d in the box)" % box.held.size()
	return "E   take a book (%d in the box)" % box.held.size() if not box.held.is_empty() else ""


func _use_box() -> void:
	var box := world.books.box_near()
	var leaving := world.books.held() > 0 and box.room() > 0
	hud.notify((world.books.leave_in_box(box) if leaving else world.books.take_from_box(box)).text)


func _bin_prompt() -> String:
	return "E   take a book out of the recycling" if _on_foot() and world.books.bin_near() != null else ""


func _search_bin() -> void:
	hud.notify(world.books.take_from_bin(world.books.bin_near()).text)


func _give_prompt() -> String:
	var d := _ic.aim.person()
	return "Q   give %s a book" % d.shown_name() if world.books.can_give(d) else ""


func _give() -> void:
	hud.notify(world.books.give(_ic.aim.person()).text)
