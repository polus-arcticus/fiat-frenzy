## VIEW. The Planet Crafter-style inventory screen. Your inventory on the left, the stand's on the right
## (or just yours, when opened with no stand).
## Click an item in the stand's stock to buy one, or in a bin's to take it; click one in your own to move it across to what is
## open (a bin keeps it, a stand that wants it is hauled it); right-click an item in your own to use it. The
## stand's *input* inventory is shown too: what it is waiting for, and how short it is. This view only
## displays and asks (it emits `buy_requested`, `use_requested` and `unequip_requested`); the rules live in Commerce, Loadout
## and Placing, and what using an item means is the item's own (ItemDef.use). Above the bag is the loadout: what the hero rides and wears.
## A stand with lockers (Lockers) is filled at the ones for its materials, each opened by itself, and sells from the one for its
## goods as well as over the counter.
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
signal craft_requested(item: String)    # a recipe's button: put the parts together (Crafting)
signal add_tent_requested(city: Machine, role: String)
signal warm_requested(city: Machine)
signal take_requested(bin: WasteBin, item: String)  # a click on what is in an open container (a bin): into the bag
signal move_requested(item: String)     # a click in the bag while a container or stand is open: across to it
signal drink_requested(tap: WasteBin)  # the tap's Drink button: thirst filled, free
signal opened
signal closed

const COLUMNS := 5      # slots across in a stand's stock
const BAG_COLUMNS := 4  # and in your bag

var world: World
var machine: Machine
var container: WasteBin  # a bin or tap opened like a chest: what is in it on the right, the bag on the left
var intake: Machine  # a stand one of whose input lockers is open (Lockers); `machine` is null then
var intake_raw := ""  # and what that one takes
var outlet: Machine  # a stand whose output locker is open; `machine` is null then too

var _root: Control
var _right: PanelContainer
var _left_bars := {}
var _wallet: Label
var _bag: GridContainer
var _loadout: GridContainer
var _craft: VBoxContainer  # what the bag's contents can be put together into (Crafting)
var _title: Label
var _status: Label
var _sale: GridContainer
var _makes: VBoxContainer  # which of its products a shop makes (empty for a shop with only one)
var _makes_shown := ""
var _wants: VBoxContainer
var _sale_label: Label
var _hint: Label
var _drink: Button  # (an open tap only)
var _offers: VBoxContainer  # what else can be done where this screen was opened from (offer)
var _wants_label: Label
var _message: Label
var _residents: TentPanel  # a tent city's third panel
var _crop: CropPanel    # a farm's third panel


func _ready() -> void:
	layer = 20
	visible = false
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	Ui.dim(_root, 0.4)  # (also swallows clicks, so they don't re-capture the mouse)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BOTH
	row.add_theme_constant_override("separation", 36)
	_root.add_child(row)
	row.add_child(_build_left())
	_right = _build_right()
	row.add_child(_right)
	_residents = TentPanel.new().setup()
	_residents.add_requested.connect(func(role: String): add_tent_requested.emit(machine, role))
	_residents.warm_requested.connect(func(): warm_requested.emit(machine))
	row.add_child(_residents)
	_crop = CropPanel.new().setup()
	row.add_child(_crop)
	_root.add_child(_residents.picker)  # (over everything on the screen)
	_message = Ui.label(_root, "", 20)
	_message.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.offset_top = -110
	_message.offset_bottom = -70
	_message.add_theme_color_override("font_color", Color(1, 0.98, 0.9))
	_message.add_theme_color_override("font_outline_color", Ui.INK)
	_message.add_theme_constant_override("outline_size", 8)


func _build_left() -> PanelContainer:
	var panel := _panel()
	var v: VBoxContainer = panel.get_child(0)
	Ui.label(v, "Your inventory", 24)
	_wallet = Ui.label(v, "", 17)
	for k in Drone.NEEDS:
		_left_bars[k] = Ui.need_bar(v, k, 220.0, 60.0)
	Ui.label(v, "Loadout", 18)
	_loadout = _grid(v, Loadout.SLOTS)
	Ui.label(v, "Bag", 18)
	_bag = _grid(v, BAG_COLUMNS)
	var hint := Ui.label(v, "Right-click to eat, drink, equip or put down; right-click the loadout to take off.", 14)
	hint.modulate.a = 0.7
	_craft = VBoxContainer.new()
	_craft.add_theme_constant_override("separation", 4)
	v.add_child(_craft)
	return panel


func _build_right() -> PanelContainer:
	var panel := _panel()
	var v: VBoxContainer = panel.get_child(0)
	_title = Ui.label(v, "", 24)
	_status = Ui.label(v, "", 15)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.x = 340
	_makes = VBoxContainer.new()
	v.add_child(_makes)
	_sale_label = Ui.label(v, "For sale", 18)
	_sale = _grid(v)
	_hint = Ui.label(v, "Click to buy one.", 14)
	_hint.modulate.a = 0.7
	_drink = Button.new()
	_drink.text = "Drink"
	_drink.tooltip_text = "Drink from the tap: free, and it fills your thirst bar"
	_drink.pressed.connect(func(): drink_requested.emit(container))
	v.add_child(_drink)
	_wants_label = Ui.label(v, "Wants (its input inventory)", 18)
	_wants = VBoxContainer.new()
	_wants.add_theme_constant_override("separation", 6)
	v.add_child(_wants)
	_offers = VBoxContainer.new()
	v.add_child(_offers)
	return panel


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.sheet())
	p.custom_minimum_size = Vector2(380, 480)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	return p


func _grid(parent: Node, columns := COLUMNS) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	parent.add_child(g)
	return g


## `m` null opens just your own inventory.
func open(w: World, m: Machine = null, bin: WasteBin = null, fill: Machine = null, raw := "", sell: Machine = null) -> void:
	world = w
	machine = m
	container = bin
	intake = fill
	intake_raw = raw
	outlet = sell
	_right.visible = m != null or bin != null or fill != null or sell != null
	_sale_label.text = "For sale" if bin == null and fill == null else "Inside"
	_hint.text = "Click to buy one. Click goods in your bag that it wants to deliver them." if bin == null else "Click to take a handful. Click something in your bag to put it in."
	if fill != null:
		_hint.text = "Click it in your bag to put it in: you are paid the runner's fee for it."
	if sell != null:
		_hint.text = "Click to buy one."
	_wants_label.visible = bin == null and fill == null and sell == null
	_drink.visible = bin != null and bin.kind == "fountain"
	offer([])
	_wants.visible = bin == null and fill == null and sell == null
	_makes.visible = bin == null and fill == null and sell == null
	_residents.visible = m != null and m.shelter != null
	_crop.visible = m != null and m.crop != null
	_residents.reset()
	visible = true
	refresh("")
	opened.emit()


## The stand this screen is on, at its counter or at one of its lockers; null for a bin, or the bag alone.
func stand() -> Machine:
	return machine if machine != null else (intake if intake != null else outlet)


## Buttons for what else applied where the stand was clicked ([{text, act}]: talk to the owner). Pressing one
## closes the screen and does it.
func offer(options: Array) -> void:
	Ui.clear(_offers)
	for o in options:
		var b := Button.new()
		b.text = str(o.text).left(1).to_upper() + str(o.text).substr(1)
		var act: Callable = o.act
		b.pressed.connect(func():
			close()
			act.call())
		_offers.add_child(b)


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
	_refresh_container()
	_refresh_intake()
	_refresh_outlet()
	if machine != null and machine.shelter != null:
		_residents.refresh(world, machine)
	if machine != null and machine.crop != null:
		_crop.refresh(machine)


func _refresh_player() -> void:
	var p := world.player
	_wallet.text = "cash  %s   (stakes paid you %s)" % [Wealth.text(world.ledger.player_cash), Wealth.text(world.ledger.stake_income)]
	for k in _left_bars:
		Ui.show_need(_left_bars[k], p.bars[k])
	Ui.clear(_loadout)
	var worn := world.loadout.items()
	for i in Loadout.SLOTS:
		if i < worn.size():
			var item: String = worn[i]
			var slot := SlotView.new().setup(item, 0, "", "%s: right-click to put it in your bag" % item.replace("_", " "), "good")
			slot.right_clicked.connect(func(): unequip_requested.emit(item))
			_loadout.add_child(slot)
		else:
			_loadout.add_child(SlotView.new().setup("", 0, "", "an empty slot: a bike, a board or clothes go here"))
	_refresh_craft()
	Ui.clear(_bag)
	var stacks := Stacks.layout(p.carry)
	for i in Commerce.CARRY_SLOTS:
		if i < stacks.size():
			var item: String = stacks[i].item
			var use: String = Catalog.item(item).use()
			var hint: String = {"equip": "Right-click to equip", "consume": "Right-click to eat or drink", "place": "Right-click to put it down in the street"}.get(use, "can't be used")
			var into := false
			if container != null and item == container.item and container.kind != "fountain":
				hint = "Click to put up to %d in the bin" % Commerce.HANDFUL
				into = true
			elif intake != null and item == intake_raw:
				hint = "Click to put it in: you are paid the runner's fee"
				into = true
			elif machine != null and machine.input.caps.has(item) and Lockers.for_raw(machine, item).is_empty():
				hint = "Click to deliver it to the %s: you are paid the runner's fee" % machine.display_name().to_lower()
				into = true
			var slot := SlotView.new().setup(item, stacks[i].count, "", hint, "good" if use != "" or into else "")
			slot.right_clicked.connect(func(): use_requested.emit(item))
			slot.clicked.connect(func(): move_requested.emit(item))
			_bag.add_child(slot)
		else:
			_bag.add_child(SlotView.new().setup("", 0))


# A row to a recipe: its parts (have / need), then what they make, and a button.
func _refresh_craft() -> void:
	Ui.clear(_craft)
	Ui.label(_craft, "Craft", 18)
	for item in Crafting.RECIPES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_craft.add_child(row)
		for part in Crafting.RECIPES[item]:
			row.add_child(ItemIcon.new(part, 34.0))
			var have := world.player.carry.count(part)
			var need: int = Crafting.RECIPES[item][part]
			var n := Ui.label(row, "%d/%d" % [have, need], 15)
			n.modulate = Color.WHITE if have >= need else Color(0.85, 0.35, 0.3)
		Ui.label(row, "→", 20)
		row.add_child(ItemIcon.new(item, 40.0))
		var make := Button.new()
		make.text = "Make"
		make.tooltip_text = "A %s: %s." % [item.replace("_", " "), world.crafting.parts_text(item)]
		make.disabled = not world.crafting.can_craft(item)
		make.pressed.connect(func(): craft_requested.emit(item))
		row.add_child(make)


# A bin or tap opened like a chest: its stock, stack by stack, to take from.
func _refresh_container() -> void:
	if container == null:
		return
	var bin := container
	_title.text = "A %s bin" % WasteBin.label_of(bin.kind) if bin.kind != "fountain" else "A tap"
	if bin.is_skip():
		_title.text = "A %s" % WasteBin.label_of(bin.kind)
	_status.text = "Free to anyone: what it holds fills again, as the town throws things out." if bin.kind != "fountain" \
		else "Water for the stands. Click it to take a handful and carry it to the water seller, or drink from the tap here."
	Ui.clear(_sale)
	var stacks := Stacks.layout(bin.output)
	for i in maxi(Stacks.slots_for(int(bin.output.caps.get(bin.item, 10))), stacks.size()):
		if i < stacks.size():
			var item: String = stacks[i].item
			var slot := SlotView.new().setup(item, stacks[i].count, "", "Click to take up to %d" % Commerce.HANDFUL, "good")
			slot.right_clicked.connect(func(): take_requested.emit(bin, item))
			slot.clicked.connect(func(): take_requested.emit(bin, item))
			_sale.add_child(slot)
		else:
			_sale.add_child(SlotView.new().setup("", 0))


# One of a stand's containers: what waits in it, stack by stack, and when the next craft is done. What is in it is paid for.
func _refresh_intake() -> void:
	if intake == null:
		return
	var m := intake
	_title.text = str(Lockers.for_raw(m, intake_raw).get("name", intake_raw)).capitalize()
	var lacking := m.recipe.keys().filter(func(r): return m.input.count(r) < int(m.recipe[r]))
	var next := "Not enough here yet to make a %s." % m.item.replace("_", " ")
	if not intake_raw in lacking and not lacking.is_empty():
		next = "It waits for %s." % " and ".join(lacking).replace("_", " ")
	if not m.working:
		next = "The stand is wrecked."
	elif m.making():
		next = "Next %s in %d s." % [m.item.replace("_", " "), _seconds_to_next(m)]
	elif m.stock() >= m.capacity():
		next = "The shelf is full: it waits for a sale."
	_status.text = "%s's. %s" % [world.drone(m.owner).label, next]
	Ui.clear(_sale)
	var stacks := Stacks.layout(m.input).filter(func(s): return s.item == intake_raw)
	for i in maxi(Stacks.slots_for(int(m.input.caps.get(intake_raw, 0))), stacks.size()):
		if i < stacks.size():
			_sale.add_child(SlotView.new().setup(intake_raw, stacks[i].count, "", "%s, waiting to be used" % intake_raw.replace("_", " ")))
		else:
			_sale.add_child(SlotView.new().setup("", 0))


# A stand's output locker: the shelf it sells from.
func _refresh_outlet() -> void:
	if outlet == null:
		return
	var m := outlet
	_title.text = "Sorted scrap" if not m.def().sorts.is_empty() else str(Lockers.output_of(m).get("name", m.item)).capitalize()
	var next := "It waits for materials."
	if not m.working:
		next = "The stand is wrecked: nothing is for sale."
	elif m.making():
		next = "Next %s in %d s." % [m.item.replace("_", " "), _seconds_to_next(m)]
	elif m.stock() >= m.capacity():
		next = "The shelf is full."
	_status.text = "%s's, $%.2f each. %s" % [world.drone(m.owner).label, m.price, next]
	_fill_sale(m)


func _seconds_to_next(m: Machine) -> int:
	return ceili((1.0 - m.craft_progress) * 60.0 * m.makes() / m.rate_per_min)


func _refresh_machine() -> void:
	if machine == null:
		return
	var m := machine
	var owner_d := world.drone(m.owner)
	_title.text = m.display_name()
	var more := "the most you can at this level" if m.investable() <= 0.0 else "%s more can be invested" % Wealth.text(m.investable())
	var stake := "Level %d, worth %s. You own %d%% (%s)." % [m.level, Wealth.text(m.value()), Equity.percent(m.equity.share(world.ledger.local)), more]
	if not m.working:
		_status.text = "Wrecked. %s needs $%d to repair it, and nothing is for sale." % [owner_d.label, int(m.repair_needs())]
	elif m.shelter != null:
		_status.text = "Kept by %s, who makes tents and barrel fires from scrap. %s" % [owner_d.label, stake]
	else:
		var each := "$%.2f each. " % m.price if m.for_sale().size() <= 1 else ""  # (several things: each slot says its price)
		_status.text = "Run by %s. %s%s" % [owner_d.label, each, stake]
	var step := LevelText.next_step(world, owner_d) if m.working else ""
	if step != "":
		_status.text += "\n" + step
	_refresh_makes()
	_fill_sale(m)
	Ui.clear(_wants)
	var ordered := m.materials_wanted()
	for raw in m.input.caps:  # (its recipe's inputs, and what its next level waits on)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_wants.add_child(row)
		var have: int = m.input.count(raw)
		var cap: int = m.input.caps[raw]
		row.add_child(SlotView.new().setup(raw, have, "%d / %d" % [have, cap], "%s: %d of %d" % [raw.replace("_", " "), have, cap], "warn" if m.low_on(raw) else ""))
		var text := _source_note(raw, cap - have)
		var extra: int = m.def().boost.get(raw, 0)
		if extra > 0:
			var gives := int(m.def().boost_makes.get(raw, 1))
			text = "%s: room for %d. Not needed, but every %d of it makes %d more %s. Runners bring it when there is plenty." % [raw.replace("_", " "), cap - have, extra, gives, m.item.replace("_", " ")]
		if ordered.has(raw):
			text += " Level %d waits on %d of it." % [m.level + 1, int(ordered[raw])]
		elif m.ordering(raw):
			text += " Level %d takes it for scrap: each counts as %d." % [m.level + 1, MachineDef.SCRAP_WORTH]
		var note := Ui.label(row, text, 14)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size.x = 250


# What it has for sale, to click and buy.
func _fill_sale(m: Machine) -> void:
	Ui.clear(_sale)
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
		var slot := SlotView.new().setup(item, stacks[i].count, price, "Click to buy one for %s" % price, "good" if affordable else "bad")
		slot.right_clicked.connect(func(): buy_requested.emit(m, item))
		slot.clicked.connect(func(): buy_requested.emit(m, item))
		_sale.add_child(slot)


## The switch for a shop that can make more than one thing (MachineDef.products): a button a product, the one it is making
## held down; one it can't be set to is greyed, and says why (Levels.why_not_make). Rebuilt only when it changes, so a click
## isn't lost to the screen's refreshing.
func _refresh_makes() -> void:
	var m := machine
	var d := m.def()
	var why := {}  # product -> why it can't be switched to ("" if it can)
	for p in d.all_products():
		why[p] = "" if p == m.item else world.levels.why_not_make(m, p)
	var shown := "%s|%s|%s|%s|%s" % [m.uid, m.item, why.values(), m.working, m.rank.picks]
	if shown == _makes_shown:
		return
	_makes_shown = shown
	Ui.clear(_makes)
	if d.products.is_empty() or not m.working:
		return
	Ui.label(_makes, "Makes", 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_makes.add_child(row)
	for p in why:
		var named: String = str(p).replace("_", " ")
		var button := Button.new()
		button.name = "Make_%s" % p
		var perks := ["faster", "leaner"].filter(func(kind): return m.rank.took(kind, p))
		button.text = ("✓ " if p == m.item else "") + named.capitalize() + ("" if perks.is_empty() else " (%s)" % ", ".join(perks))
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
			var note := Ui.label(_makes, "%s: %s" % [str(p).replace("_", " ").capitalize(), why[p]], 14)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note.custom_minimum_size.x = 340


func _source_note(raw: String, short: int) -> String:
	var name := raw.replace("_", " ")
	if short <= 0:
		return "%s: full." % name
	var from := "salvage it from the bins" if raw in Catalog.scavenged_goods() else "bring it from another stand"
	return "%s: wants %d more. Runners %s." % [name, short, from]
