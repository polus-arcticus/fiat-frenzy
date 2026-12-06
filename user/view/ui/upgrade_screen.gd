## VIEW. The screen for a business's new level, opened by talking to its owner: congratulations, and a card for each thing it could build next (a product the
## level opens, or what it makes now made faster or leaner: Levels.choices). It stays until one is taken: closing it does
## nothing. It displays and asks (`chosen`); the rules are Levels'.
class_name UpgradeScreen
extends CanvasLayer

signal opened
signal closed
signal chosen(kind: String, product: String)

const CARD := Vector2(270, 330)

var machine: Machine
var courier: Drone = null  # set instead of `machine` when it is a hauler's choice
var _heading: Label
var _line: Label
var _cards: HBoxContainer


func _ready() -> void:
	layer = 30
	visible = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	Ui.dim(root, 0.6)
	var v := Ui.centred(root, Ui.sheet(0.98, 3, 24), 12)
	_heading = Ui.label(v, "", 32)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line = Ui.label(v, "", 18)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ask := Ui.label(v, "What should it build next?", 22)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 16)
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_cards)


## A hauler's level 3 (Levels.choose_rig): a passenger buggy, or the trailer made faster.
func open_courier(w: World, d: Drone) -> void:
	machine = null
	courier = d
	_heading.text = "Congratulations!"
	_line.text = "%s has the money and the parts for level %d." % [d.shown_name(), d.runner.rank.level]
	Ui.clear(_cards)
	var rig := d.runner.rig()
	_cards.add_child(_frame("Pedal buggy", "buggy", "Carries you for a fare, called from your phone, within %d m of their home.\n\nThey stop hauling for good: put up another cart runner, or the town's shops run out." % int(Runner.LADDER.stat(Runner.CHOICE_AT, "range")), Runner.BUGGY, ""))
	_cards.add_child(_frame("Faster trailer", "old_bike", "%.1f m a second, up from %.1f.\n\nStill hauls %d a load for the town. No taxi." % [rig.speed * Runner.FASTER_BY, rig.speed, rig.load], Runner.FASTER, ""))
	visible = true
	opened.emit()


func open(w: World, m: Machine) -> void:
	courier = null
	machine = m
	_heading.text = "Congratulations!"
	_line.text = "%s's business is now a %s, level %d: it makes more and holds more." % [
		w.drone(m.owner).shown_name(), m.display_name().to_lower(), m.level]
	Ui.clear(_cards)
	for c in w.levels.choices(m):
		_cards.add_child(_card(w, m, c.kind, c.product))
	visible = true
	opened.emit()


## Esc and the like leave it up: only a choice puts it away (`done`).
func close() -> void:
	pass


func done() -> void:
	if visible:
		visible = false
		closed.emit()


# One choice: its picture, what it is, what it does in numbers, and the button that takes it.
func _card(w: World, m: Machine, kind: String, product: String) -> PanelContainer:
	return _frame({"open": "New: %s", "faster": "Faster %s", "leaner": "Leaner %s"}[kind] % _name(product), product, _effect(w, m, kind, product), kind, product)


func _frame(heading: String, picture: String, words: String, kind: String, product: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.box(Color(1, 0.99, 0.94), 8, 14, Ui.INK, 2))
	card.custom_minimum_size = CARD
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var title := Ui.label(v, heading, 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var icon := ItemIcon.new(picture, 96.0)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(icon)
	var text := Ui.label(v, words, 16)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var button := Button.new()
	button.name = "Take_%s_%s" % [kind, product]
	button.text = "Build this"
	button.focus_mode = Control.FOCUS_NONE
	for state in [["normal", Color(0.24, 0.52, 0.27)], ["hover", Color(0.3, 0.65, 0.34)], ["pressed", Color(0.18, 0.4, 0.21)]]:
		button.add_theme_stylebox_override(state[0], Ui.box(state[1], 6, 8))
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(func(): chosen.emit(kind, product))
	v.add_child(button)
	return card


func _effect(w: World, m: Machine, kind: String, product: String) -> String:
	var recipe: Dictionary = m.def().recipe_of(product)
	var rate := m.rate_of(product)
	match kind:
		"faster":
			var uses := "" if recipe.inputs.is_empty() else "\nUses %s each, as now." % _uses(recipe.inputs, 1.0 - m.saving(product))
			return "%.1f a minute, up from %.1f.%s" % [rate * Machine.FASTER, rate, uses]
		"leaner":
			return "Uses %s each on average, down from %s.\n%.1f a minute, as now." % [
				_uses(recipe.inputs, 1.0 - Machine.LEANER), _uses(recipe.inputs, 1.0), rate]
	var lines: Array = ["%.1f a minute, from %s%s." % [rate, _uses(recipe.inputs, 1.0), " for %d" % int(recipe.get("makes", 1)) if int(recipe.get("makes", 1)) > 1 else " each"]]
	var item := Catalog.item(product)
	if item.cls == "food" and item.tier > 1:
		lines.append("More filling: it takes people past the first level of hunger.")
	var short := w.levels.short_supply(m, product)
	if short != "":
		lines.append("Not enough %s is grown near yet: it goes on with %s until there is." % [_name(short), _name(m.item)])
	lines.append("You can switch between it and %s." % _name(m.item))
	return "\n".join(lines)


# "1.3 leftovers + 0.7 water"
func _uses(inputs: Dictionary, share: float) -> String:
	return " + ".join(inputs.keys().map(func(raw): return "%s %s" % [String.num(snappedf(inputs[raw] * share, 0.1)).trim_suffix(".0"), _name(raw)]))


func _name(item: String) -> String:
	return item.replace("_", " ")
