## VIEW. The Planet Crafter-style inventory screen. Your inventory on the left, the stand's on the right
## (or just yours, when opened with no stand).
## Right-click an item in the stand's stock to buy one; right-click an item in your own to use it. The
## stand's *input* inventory is shown too: what it is waiting for, and how short it is. This view only
## displays and asks (it emits `buy_requested`, `use_requested` and `unequip_requested`); the rules live in Commerce, Loadout
## and Placing, and what using an item means is the item's own (ItemDef.use). Above the bag is the loadout: what the hero rides and wears.
##
## A tent city opens here too, like any stand (its keeper's tents and barrel fires for sale, the scrap it wants), with a third
## panel (TentPanel): a slot for every tent it may have, who lives in each or is on the way, and its two things to do: put up
## a tent for a worker chosen from a table (`add_tent_requested`), and sit by the barrels (`warm_requested`). The rules for
## those live in Lodging, Workers and Commerce.
class_name InventoryScreen
extends CanvasLayer

signal buy_requested(machine: Machine, item: String)
signal make_requested(machine: Machine, item: String)  # switch a shop that can make more than one thing over
signal use_requested(item: String)      # right-click in the bag: what that does is the item's to say (ItemDef.use)
signal unequip_requested(item: String)  # right-click in the loadout: back into the bag
signal add_tent_requested(city: Machine, role: String)
signal warm_requested(city: Machine)
signal opened
signal closed

const INK := Color(0.16, 0.14, 0.2)
const PAPER := Color(0.97, 0.94, 0.86, 0.97)
const COLUMNS := 5      # slots across in a stand's stock
const BAG_COLUMNS := 4  # and in your bag

var world: World
var machine: Machine

var _root: Control
var _right: PanelContainer
var _left_bars := {}
var _wallet: Label
var _bag: GridContainer
var _loadout: GridContainer
var _title: Label
var _status: Label
var _sale: GridContainer
var _makes: VBoxContainer  # which of its products a shop makes (empty for a shop with only one)
var _makes_shown := ""
var _wants: VBoxContainer
var _message: Label
var _residents: TentPanel  # a tent city's third panel
var _crop: CropPanel    # a farm's third panel


func _ready() -> void:
	layer = 20
	visible = false
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.07, 0.12, 0.4)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)  # also swallows clicks, so they don't re-capture the mouse
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BOTH
	row.add_theme_constant_override("separation", 36)
	_root.add_child(row)
	row.add_child(_build_left())
	_right = _build_right()
	row.add_child(_right)
	_residents = TentPanel.new().setup(PAPER, INK)
	_residents.add_requested.connect(func(role: String): add_tent_requested.emit(machine, role))
	_residents.warm_requested.connect(func(): warm_requested.emit(machine))
	row.add_child(_residents)
	_crop = CropPanel.new().setup(PAPER, INK)
	row.add_child(_crop)
	_root.add_child(_residents.picker)  # (over everything on the screen)
	_message = _label(_root, "", 20)
	_message.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.offset_top = -110
	_message.offset_bottom = -70
	_message.add_theme_color_override("font_color", Color(1, 0.98, 0.9))
	_message.add_theme_color_override("font_outline_color", INK)
	_message.add_theme_constant_override("outline_size", 8)


func _build_left() -> PanelContainer:
	var panel := _panel()
	var v: VBoxContainer = panel.get_child(0)
	_label(v, "Your inventory", 24)
	_wallet = _label(v, "", 17)
	for k in Drone.NEEDS:
		_left_bars[k] = _bar(v, k)
	_label(v, "Loadout", 18)
	_loadout = _grid(v, Loadout.SLOTS)
	_label(v, "Bag", 18)
	_bag = _grid(v, BAG_COLUMNS)
	var hint := _label(v, "Right-click to eat, drink, equip or put down; right-click the loadout to take off.", 14)
	hint.modulate.a = 0.7
	return panel


func _build_right() -> PanelContainer:
	var panel := _panel()
	var v: VBoxContainer = panel.get_child(0)
	_title = _label(v, "", 24)
	_status = _label(v, "", 15)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.x = 340
	_makes = VBoxContainer.new()
	v.add_child(_makes)
	_label(v, "For sale", 18)
	_sale = _grid(v)
	var hint := _label(v, "Right-click to buy one.", 14)
	hint.modulate.a = 0.7
	_label(v, "Wants (its input inventory)", 18)
	_wants = VBoxContainer.new()
	_wants.add_theme_constant_override("separation", 6)
	v.add_child(_wants)
	return panel


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(16)
	sb.border_color = INK
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(380, 480)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	return p


func _label(parent: Node, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	parent.add_child(l)
	return l


func _grid(parent: Node, columns := COLUMNS) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	parent.add_child(g)
	return g


func _bar(parent: Node, key: String) -> ProgressBar:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var l := _label(h, key, 14)
	l.custom_minimum_size.x = 60
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(220, 14)
	b.show_percentage = false
	b.max_value = 100.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(INK, 0.15)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Ui.bar_color(key)
	fill.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fill)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	return b


## `m` null opens just your own inventory.
func open(w: World, m: Machine = null) -> void:
	world = w
	machine = m
	_right.visible = m != null
	_residents.visible = m != null and m.shelter != null
	_crop.visible = m != null and m.crop != null
	_residents.reset()
	visible = true
	refresh("")
	opened.emit()


func close() -> void:
	if visible:
		visible = false
		_residents.picker.close()
		closed.emit()


## Esc puts the table of workers away before it closes the screen.
func _input(e: InputEvent) -> void:
	if visible and _residents.picker.visible and e.is_action_pressed("release"):
		_residents.picker.close()
		get_viewport().set_input_as_handled()


## Redraws both panels from the model. `message` replaces the line at the bottom if given.
func refresh(message := "") -> void:
	if not visible:
		return
	if message != "":
		_message.text = message
	_refresh_player()
	_refresh_machine()
	if machine != null and machine.shelter != null:
		_residents.refresh(world, machine)
	if machine != null and machine.crop != null:
		_crop.refresh(machine)


func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _refresh_player() -> void:
	var p := world.player
	_wallet.text = "cash  $%.2f   (stakes paid you $%.2f)" % [world.ledger.player_cash, world.ledger.stake_income]
	for k in _left_bars:
		_left_bars[k].value = p.bars[k] * 100.0
	_clear(_loadout)
	var worn := world.loadout.items()
	for i in Loadout.SLOTS:
		if i < worn.size():
			var item: String = worn[i]
			var slot := SlotView.new().setup(item, 0, "", "%s: right-click to put it in your bag" % item.replace("_", " "), "good")
			slot.right_clicked.connect(func(): unequip_requested.emit(item))
			_loadout.add_child(slot)
		else:
			_loadout.add_child(SlotView.new().setup("", 0, "", "an empty slot: a bike, a board or clothes go here"))
	_clear(_bag)
	var stacks := Stacks.layout(p.carry)
	for i in Commerce.CARRY_SLOTS:
		if i < stacks.size():
			var item: String = stacks[i].item
			var use: String = Catalog.item(item).use()
			var hint: String = {"equip": "Right-click to equip", "consume": "Right-click to eat or drink", "place": "Right-click to put it down in the street"}.get(use, "can't be used")
			var slot := SlotView.new().setup(item, stacks[i].count, "", hint, "good" if use != "" else "")
			slot.right_clicked.connect(func(): use_requested.emit(item))
			_bag.add_child(slot)
		else:
			_bag.add_child(SlotView.new().setup("", 0))


func _refresh_machine() -> void:
	if machine == null:
		return
	var m := machine
	var owner_d := world.drone(m.owner)
	_title.text = m.display_name()
	var more := "the most you can at this level" if m.investable() <= 0.0 else "$%.0f more can be invested" % m.investable()
	var stake := "Level %d, worth $%.0f. You own %d%% (%s)." % [m.level, m.value(), Equity.percent(m.equity.share(world.ledger.local)), more]
	if not m.working:
		_status.text = "Wrecked. %s needs $%d to repair it, and nothing is for sale." % [owner_d.label, int(m.repair_cost + Needs.RESERVE)]
	elif m.shelter != null:
		_status.text = "Kept by %s, who makes tents and barrel fires from scrap. %s" % [owner_d.label, stake]
	else:
		var each := "$%.2f each. " % m.price if m.for_sale().size() <= 1 else ""  # (several things: each slot says its price)
		_status.text = "Run by %s. %s%s" % [owner_d.label, each, stake]
	var step := LevelText.next_step(world, owner_d) if m.working else ""
	if step != "":
		_status.text += "\n" + step
	_refresh_makes()
	_clear(_sale)
	# A stand with one thing to sell shows its shelf, stack by stack; one with several (a tent city, a shop at level 2) a slot
	# for each, there even when sold out.
	var one := m.shelter == null and m.for_sale().size() == 1
	var stacks: Array = []
	if one:
		stacks = Stacks.layout(m.output).filter(func(s): return s.item == m.item)
	else:
		stacks = m.for_sale().map(func(thing): return {"item": thing, "count": m.output.count(thing)})
	var slots := maxi(Stacks.slots_for(m.capacity()), stacks.size()) if one else stacks.size()
	for i in slots:
		if i >= stacks.size() or not m.working:
			_sale.add_child(SlotView.new().setup("", 0))
			continue
		var item: String = stacks[i].item
		var price := "$%.2f" % m.price_of(item)
		if stacks[i].count <= 0:
			var why := "made from scrap the runners bring" if item == m.item or m.wares.has(item) else "switch the shop over to make more"
			_sale.add_child(SlotView.new().setup(item, 0, price, "Sold out of %ss: %s" % [item.replace("_", " "), why], "bad"))
			continue
		var affordable := world.ledger.player_cash >= m.price_of(item)
		var slot := SlotView.new().setup(item, stacks[i].count, price, "Right-click to buy one for %s" % price, "good" if affordable else "bad")
		slot.right_clicked.connect(func(): buy_requested.emit(m, item))
		_sale.add_child(slot)
	_clear(_wants)
	var ordered := m.materials_wanted()
	for raw in m.input.caps:  # (its recipe's inputs, and what its next level waits on)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_wants.add_child(row)
		var have: int = m.input.count(raw)
		var cap: int = m.input.caps[raw]
		var per_craft: int = m.recipe.get(raw, 0)
		var low: bool = have < per_craft * Needs.RESTOCK_BELOW
		row.add_child(SlotView.new().setup(raw, have, "%d / %d" % [have, cap], "%s: %d of %d" % [raw.replace("_", " "), have, cap], "warn" if low else ""))
		var text := _source_note(raw, cap - have, have, m.fetched_by(raw))
		var extra: int = m.def().boost.get(raw, 0)
		if extra > 0:
			text = "compost (%s): room for %d. Not needed, but it goes on as the crop is fed, and each load adds %d to the harvest. Runners bring it when a bin has plenty." % [raw, cap - have, extra]
		if ordered.has(raw):
			text += " Level %d waits on %d of it." % [m.level + 1, int(ordered[raw])]
		var note := _label(row, text, 14)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size.x = 250


## The switch for a shop that can make more than one thing (MachineDef.products): a button a product, the one it is making
## held down; one it can't be set to is greyed, and says why (Levels.why_not_make). Rebuilt only when it changes, so a click
## isn't lost to the screen's refreshing.
func _refresh_makes() -> void:
	var m := machine
	var d := m.def()
	var why := {}  # product -> why it can't be switched to ("" if it can)
	for p in d.all_products():
		why[p] = "" if p == m.item else world.levels.why_not_make(m, p)
	var shown := "%s|%s|%s|%s" % [m.uid, m.item, why.values(), m.working]
	if shown == _makes_shown:
		return
	_makes_shown = shown
	_clear(_makes)
	if d.products.is_empty() or not m.working:
		return
	_label(_makes, "Makes", 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_makes.add_child(row)
	for p in why:
		var named: String = str(p).replace("_", " ")
		var button := Button.new()
		button.name = "Make_%s" % p
		button.text = ("✓ " if p == m.item else "") + named.capitalize()
		button.toggle_mode = true
		button.button_pressed = p == m.item
		button.add_theme_color_override("font_pressed_color", Color(0.6, 1.0, 0.55))
		button.add_theme_color_override("font_hover_pressed_color", Color(0.6, 1.0, 0.55))
		button.disabled = why[p] != ""
		button.tooltip_text = why[p]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func():
			button.button_pressed = p == machine.item  # (the model decides what is held down)
			make_requested.emit(machine, p))
		row.add_child(button)
	for p in why:
		if why[p] != "":
			var note := _label(_makes, "%s: %s" % [str(p).replace("_", " ").capitalize(), why[p]], 14)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note.custom_minimum_size.x = 340


func _source_note(raw: String, short: int, have: int, by := "owner") -> String:
	var name := raw.replace("_", " ")
	if raw in Catalog.scavenged_goods():
		return "%s: wants %d more. Runners salvage it from the bins." % [name, short] if short > 0 else "%s: full." % name
	if by == "runner":
		return "%s: wants %d more. Runners bring it from another stand." % [name, short] if short > 0 else "%s: full." % name
	return "%s: wants %d more. Bought from another stand." % [name, short] if short > 0 else "%s: full." % name
