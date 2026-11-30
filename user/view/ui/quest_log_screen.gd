## VIEW. The quest log (J, or from the pause menu): the quests the hero knows of with what is done and what is next
## (as the story's quests list them), the goals beneath them (Goals.journal), and down the side, in the story, the ways about it: back to a
## chapter's checkpoint, and, in a debug build, forward to a stage. It shows and asks; whoever built it acts.
class_name QuestLogScreen
extends CanvasLayer

signal opened
signal closed
## The player picked a chapter checkpoint (a SaveStore slot) to go back to.
signal chapter_requested(slot)
## Developer tool (debug builds): play the story forward to a stage.
signal stage_requested(id)

const INK := Color(0.16, 0.14, 0.2)
const PAPER := Color(0.97, 0.94, 0.86, 0.98)
const LIT := Color(0.2, 0.5, 0.22)
const STATUS := {"active": "in hand", "offered": "waiting for you", "done": "done"}
const WIDTH := 620.0
const HEIGHT := 560.0

var quests: Callable  # () -> the quests' entries, [{title, status, steps}] (the story's: none elsewhere)
var tutorial: Goals
var chapters := {}  # save slot -> what its checkpoint is called (the story's: none elsewhere)
var stages: Array = []  # the developer's jumps ahead, as [id, label] pairs
var _entries: VBoxContainer
var _side: VBoxContainer
var _chapters: VBoxContainer
var _stages: VBoxContainer


func setup(entries: Callable, t: Goals, jumps: Array = [], checkpoints := {}) -> QuestLogScreen:
	quests = entries
	tutorial = t
	chapters = checkpoints
	stages = jumps if OS.is_debug_build() else []
	name = "QuestLogScreen"
	return self


func _ready() -> void:
	layer = 20
	visible = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.07, 0.12, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = PAPER
	box.border_color = INK
	box.set_border_width_all(3)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", box)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	_label(v, "Quest log", 28)
	var across := HBoxContainer.new()
	across.add_theme_constant_override("separation", 22)
	v.add_child(across)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH, HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	across.add_child(scroll)
	_entries = _column(scroll, 8)
	_entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side = _column(across, 14)
	_chapters = _column(_side, 6)
	_stages = _column(_side, 4)
	var hint := _label(v, "J or Esc to close.", 13)
	hint.modulate.a = 0.6


func open() -> void:
	if visible:
		return
	visible = true
	refresh()
	opened.emit()


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func refresh() -> void:
	_clear(_entries)
	var open: Array = quests.call()
	for entry in open:
		_entry(entry)
	if not open.is_empty():
		_entries.add_child(HSeparator.new())
	_entry(tutorial.journal())
	_clear(_chapters)
	var reached: Array = chapters.keys().filter(func(slot): return FileAccess.file_exists(SaveStore.path(slot)))
	if not reached.is_empty():
		_label(_chapters, "Go back to a chapter", 17)
		for slot in reached:
			_button(_chapters, "Restart  ·  " + chapters[slot], func(): chapter_requested.emit(slot))
	_clear(_stages)
	if not stages.is_empty():
		_label(_stages, "Dev: jump forward to", 17)
		for st in stages:
			var id: String = st[0]
			_button(_stages, st[1], func(): stage_requested.emit(id))
	_side.visible = not reached.is_empty() or not stages.is_empty()


## One quest (or the tutorial): its title and where it stands, then its steps, a tick by each that is done.
func _entry(entry: Dictionary) -> void:
	var head := _label(_entries, "%s   (%s)" % [entry.title, STATUS[entry.status]], 20)
	head.modulate.a = 0.6 if entry.status == "done" else 1.0
	for step in entry.steps:
		var line := _label(_entries, ("✓  " if step.done else "▶  ") + step.text, 15)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = WIDTH - 24.0
		line.add_theme_color_override("font_color", LIT if step.done else INK)


func _column(parent: Node, gap: int) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", gap)
	parent.add_child(c)
	return c


func _label(parent: Node, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 34)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(action)
	parent.add_child(b)


func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
