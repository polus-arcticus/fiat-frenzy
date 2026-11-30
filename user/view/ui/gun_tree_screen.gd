## VIEW. The money gun's upgrade tree (U): its four branches side by side, each a ladder of nodes from the bottom up. What the
## hero owns is lit; the rest is greyed, to be unlocked through the story. It only displays (the rules are GunTree's).
class_name GunTreeScreen
extends CanvasLayer

signal opened
signal closed

const LIT := Color(0.35, 0.65, 0.35)

var world: World
var _columns: HBoxContainer


func _ready() -> void:
	layer = 20
	visible = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	Ui.dim(root, 0.4)
	var v := Ui.centred(root, Ui.sheet(0.97, 2, 18), 10)
	Ui.label(v, "The money gun", 26)
	var sub := Ui.label(v, "What it can do. The story unlocks the rest, one step at a time up each branch.", 15)
	sub.modulate.a = 0.75
	_columns = HBoxContainer.new()
	_columns.add_theme_constant_override("separation", 14)
	v.add_child(_columns)
	var hint := Ui.label(v, "U or Esc to close.", 13)
	hint.modulate.a = 0.6


func open(w: World) -> void:
	world = w
	visible = true
	refresh()
	opened.emit()


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func refresh() -> void:
	Ui.clear(_columns)
	var tree := world.gun_tree
	for branch in GunTree.BRANCHES:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		col.custom_minimum_size.x = 200
		_columns.add_child(col)
		Ui.label(col, GunTree.BRANCH_NAMES[branch], 19)
		var ladder := GunTree.in_branch(branch)
		ladder.reverse()  # (the top of the ladder at the top)
		for n in ladder:
			col.add_child(_card(n, tree.owns(n.id)))


func _card(n: Dictionary, owned: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.box(Color(1, 0.99, 0.94) if owned else Color(Ui.INK, 0.06), 6, 8, LIT if owned else Color(Ui.INK, 0.25), 2))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	card.add_child(v)
	Ui.label(v, n.name, 16)
	var effect := Ui.label(v, n.effect, 13)
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var status := "Yours" if owned and n.live else ("Yours (does nothing yet)" if owned else "Locked: unlocked through the story (to come)")
	var s := Ui.label(v, status, 12)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.add_theme_color_override("font_color", LIT.darkened(0.2) if owned else Color(Ui.INK, 0.7))
	if not owned:
		card.modulate.a = 0.5  # greyed
	return card
