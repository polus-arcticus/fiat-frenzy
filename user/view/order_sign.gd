## VIEW. A business that has the money for its next level but not yet the materials (Levels.waiting_on): a silver glow round its
## owner, and over their head a card picturing what is still to come, and how many of each. Hung on the owner's view.
class_name OrderSign
extends Node3D

const SLOT_PX := 112
const Y := 4.0        # over the name, the bars and a stall's board
const PIXEL := 0.001  # (of a fixed-size sprite: the card is about this many times its pixels across)
const REACH := 40.0   # how far the card is seen from
const CHECK := 0.5    # seconds between looks at what is still wanted

var _world: World
var _drone: Drone
var _aura: AuraView
var _card: Sprite3D
var _page: SubViewport
var _shown := {}      # the wanted materials the card pictures now
var _clock := 0.0


func setup(d: Drone, w: World) -> OrderSign:
	name = "OrderSign"
	_drone = d
	_world = w
	_aura = AuraView.new(AuraView.SILVER)
	_aura.scale = Vector3(1.15, 1.05, 1.15)  # (round the gold one, when there is both)
	add_child(_aura)
	return self


## The materials pictured now: item -> how many more.
func showing() -> Dictionary:
	return _shown


func _process(delta: float) -> void:
	_clock -= delta
	if _clock > 0.0:
		return
	_clock = CHECK
	var wanted: Dictionary = _world.levels.waiting_on(_drone) if _drone.care == "" else {}
	if wanted == _shown:
		return
	_shown = wanted
	_aura.visible = not wanted.is_empty()
	if wanted.is_empty():
		if _card != null:
			_card.visible = false
		return
	_draw_card(wanted)


func _draw_card(wanted: Dictionary) -> void:
	if _card == null:
		_page = SubViewport.new()
		_page.transparent_bg = true
		add_child(_page)
		_card = Sprite3D.new()
		_card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_card.no_depth_test = true
		_card.fixed_size = true
		_card.pixel_size = PIXEL
		_card.render_priority = 5
		_card.position.y = Y
		_card.visibility_range_end = REACH
		add_child(_card)
	Ui.clear(_page)
	var back := PanelContainer.new()
	back.add_theme_stylebox_override("panel", Ui.box(Color(0.9, 0.93, 0.98, 0.95), 14, 8, Ui.INK, 3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	back.add_child(row)
	for item in wanted:
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", 0)
		row.add_child(slot)
		slot.add_child(ItemIcon.new(item, SLOT_PX))
		var count := Ui.label(slot, "%d %s" % [wanted[item], str(item).replace("_", " ")], 20)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page.add_child(back)
	var n := wanted.size()
	_page.size = Vector2i(n * (SLOT_PX + 36) + 22, SLOT_PX + 52)
	back.size = _page.size
	_page.render_target_update_mode = SubViewport.UPDATE_ONCE
	_card.texture = _page.get_texture()
	_card.visible = true
