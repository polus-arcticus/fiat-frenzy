## VIEW. The map (M): a flat 2D picture of the whole district drawn from the same data as the city. North is up
## (the world's -z), so what is higher on the map is further north. It shows streets and buildings, the street
## names, a few places you know of, where the tutorial wants you to go, an arrow for you, and the compass:
## N, E, S and W round the edge and a rose in the corner. Scroll to zoom, drag to pan, C to come back to you,
## M or Esc to close. It only reads the model; nothing in it changes the world.
class_name MapScreen
extends CanvasLayer

signal opened
signal closed

const INK := Look.INK
const PAPER := MapPicture.PAPER
## The colour a marked place (TileLanding.landmarks) gets, by its kind.
const MARKS := {"market": Color(0.9, 0.7, 0.25), "tents": Color(0.45, 0.35, 0.6), "aid": Color(0.9, 0.25, 0.25), "bins": Color(0.35, 0.7, 0.4),
	"stall": Color(0.45, 0.6, 0.35), "farm": Color(0.7, 0.55, 0.2), "stop": Color(0.25, 0.45, 0.75), "bike_shop": Color(0.3, 0.5, 0.85),
	"skate_shop": Color(0.9, 0.5, 0.2), "taxi": Color(1.0, 0.8, 0.15), "bank": Color(0.2, 0.45, 0.35)}
const MIN_SCALE := 0.12  # pixels per metre
const MAX_SCALE := 5.0
const START_SCALE := 1.6
const WINDS: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

var world: World
var player: PlayerController
var objective: Callable  # () -> Vector2 or null: where the tutorial wants you to go
var landmarks: Array = []  # TileLanding.landmarks
var title := ""  # what the place is called (TileLanding.title)

var _district: Dictionary
var _picture: MapPicture
var _root: Control
var _scale := START_SCALE
var _center := Vector2.ZERO
var _follow := true   # the map stays centred on the hero as they move (until you drag or zoom away; C or right-click comes back)
var _dragging := false
var _font: Font


func setup(district: Dictionary, w: World, p: PlayerController, objective_callable: Callable, marks: Array, place := "") -> MapScreen:
	title = place
	_district = district
	world = w
	player = p
	objective = objective_callable
	landmarks = marks
	return self


func _ready() -> void:
	layer = 22
	visible = false
	_font = ThemeDB.fallback_font
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_gui_input)
	_root.draw.connect(_draw_map)
	add_child(_root)


func open() -> void:
	if visible:
		return
	if _picture == null:
		_picture = MapPicture.new(_district)
	_center = player.ground_pos()
	_follow = true
	_scale = START_SCALE
	visible = true
	_root.queue_redraw()
	opened.emit()


func close() -> void:
	if visible:
		visible = false
		_dragging = false
		closed.emit()


## Where a point in the world falls on the screen.
func to_screen(pos: Vector2) -> Vector2:
	return (pos - _center) * _scale + _root.size * 0.5


## Which of the eight winds a world direction points to (north is -y, east is +x).
static func compass_name(dir: Vector2) -> String:
	if dir.length() < 0.0001:
		return "N"
	var angle := atan2(dir.x, -dir.y)  # 0 north, clockwise
	return WINDS[posmod(roundi(angle / (TAU / 8.0)), 8)]


## The direction the player faces in the world (x east, y south).
func facing() -> Vector2:
	return Vector2(-sin(player.rotation.y), -cos(player.rotation.y))


func _process(_delta: float) -> void:
	if visible:
		if _follow:
			_center = player.ground_pos()  # (so you can watch yourself ride)
		_root.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed("map"):
		close()
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_C:
			_center = player.ground_pos()
			_follow = true
		elif e.physical_keycode == KEY_EQUAL or e.physical_keycode == KEY_KP_ADD:
			_zoom(1.25, _root.size * 0.5)
		elif e.physical_keycode == KEY_MINUS or e.physical_keycode == KEY_KP_SUBTRACT:
			_zoom(0.8, _root.size * 0.5)


func _on_gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			_follow = false  # (zooming at the cursor moves the map under it: it stays where you put it)
			_zoom(1.15, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			_follow = false
			_zoom(1.0 / 1.15, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			_dragging = e.pressed
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			_center = player.ground_pos()
			_follow = true
	elif e is InputEventMouseMotion and _dragging:
		_follow = false
		_center -= e.relative / _scale


## Zooms by `factor` keeping the point under `at` (a screen position) where it is.
func _zoom(factor: float, at: Vector2) -> void:
	var before := (at - _root.size * 0.5) / _scale + _center
	_scale = clampf(_scale * factor, MIN_SCALE, MAX_SCALE)
	_center = before - (at - _root.size * 0.5) / _scale


# ---------------------------------------------------------------- drawing

func _draw_map() -> void:
	var size := _root.size
	_picture.draw(_root, size, _center, _scale)
	for zone in world.passersby.streets:
		MapPicture.draw_traffic(_root, world.passersby.streets[zone], to_screen, _scale, Rect2(Vector2.ZERO, size).grow(40.0))
	_draw_street_names(size)
	_draw_skips()
	for m in landmarks:
		_draw_landmark(m)
	_draw_freight()
	_draw_objective(size)
	_draw_vehicles()
	_draw_player()
	_draw_frame(size)


func _draw_street_names(size: Vector2) -> void:
	var rect := Rect2(Vector2.ZERO, size).grow(-30)
	for n in _picture.names:
		if not (n.major and _scale > 0.3) and _scale < 1.0:
			continue
		var at := to_screen(n.pos)
		if rect.has_point(at):
			var w := _font.get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			_root.draw_string(_font, at - Vector2(w * 0.5, -4), n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(INK, 0.75))


# The alleys' skips: small squares, once zoomed in far enough to tell them apart.
func _draw_skips() -> void:
	if _scale < 0.6:
		return
	var view := Rect2(Vector2.ZERO, _root.size)
	for b in world.bins:
		if b.is_skip() and view.has_point(to_screen(b.pos)):
			_root.draw_rect(Rect2(to_screen(b.pos) - Vector2(4, 4), Vector2(8, 8)), INK)
			_root.draw_rect(Rect2(to_screen(b.pos) - Vector2(3, 3), Vector2(6, 6)), MARKS.bins)


const BAY := Color(0.05, 0.45, 0.72)     # logistics bays and their links: a blue, unlike the water's pale one
const PARCEL := Color(0.98, 0.76, 0.1)   # and what is on its way between them


# The logistics (Freight): each bay with how far its runner carries, the links between those in reach of each other (an arrow
# where only one way), and every shipment's route with its goods where they are now.
func _draw_freight() -> void:
	var freight := world.freight
	for bay in world.hauler_stalls:
		_root.draw_arc(to_screen(bay.pos), freight.reach(bay) * _scale, 0.0, TAU, 96, Color(BAY, 0.3), 1.5, true)
	for link in freight.links():
		var a := to_screen(link.from.pos)
		var b := to_screen(link.to.pos)
		_root.draw_line(a, b, BAY, 3.0, true)
		if not link.both:
			var dir := (b - a).normalized()
			var tip := a.lerp(b, 0.6)
			_root.draw_colored_polygon(PackedVector2Array([tip + dir * 12.0, tip + dir.orthogonal() * 7.0, tip - dir.orthogonal() * 7.0]), BAY)
	for s in freight.shipments:
		var points := PackedVector2Array(freight.route(s).map(func(p): return to_screen(p)))
		if points.size() > 1:
			_root.draw_polyline(points, INK, 7.0, true)
			_root.draw_polyline(points, PARCEL, 4.0, true)
		var at := to_screen(freight.where(s))
		_root.draw_rect(Rect2(at - Vector2(8, 8), Vector2(16, 16)), INK)
		_root.draw_rect(Rect2(at - Vector2(6, 6), Vector2(12, 12)), PARCEL)
		var says := "%d %s" % [int(s.qty), str(s.item).replace("_", " ")]
		var w := _font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_root.draw_rect(Rect2(at + Vector2(12, -24), Vector2(w + 8, 19)), Color(PAPER, 0.92))
		_root.draw_string(_font, at + Vector2(16, -9), says, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
	for bay in world.hauler_stalls:
		var at := to_screen(bay.pos)
		_root.draw_rect(Rect2(at - Vector2(7, 7), Vector2(14, 14)), INK)
		_root.draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), BAY)
	if not world.hauler_stalls.is_empty():
		var key := "blue: logistics bays, their reach and links    ·    gold: a shipment on its way"
		var width := _font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		_root.draw_rect(Rect2(Vector2(14, 62), Vector2(width + 24, 30)), Color(PAPER, 0.92))
		_root.draw_string(_font, Vector2(26, 83), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)


func _draw_landmark(m: Dictionary) -> void:
	var at := to_screen(m.pos)
	if not Rect2(Vector2.ZERO, _root.size).grow(20).has_point(at):
		return
	_root.draw_circle(at, 6.0, INK)
	_root.draw_circle(at, 4.5, m.get("color", MARKS[m.kind]))
	if _scale >= 1.2:  # zoomed out, the market's places would sit on top of each other: dots only
		var w := _font.get_string_size(m.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		_root.draw_rect(Rect2(at + Vector2(9, -10), Vector2(w + 6, 20)), Color(PAPER, 0.85))
		_root.draw_string(_font, at + Vector2(12, 5), m.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)


const UNNUMBERED := Color(0.96, 0.78, 0.2)  # a vehicle whose line has no colour of its own


## Everything that runs on a line, a small rectangle in its line's colour pointing the way it is going, wherever it is: you can
## watch it cross town. (The golf cart is part of the bank's grounds, not of the town's transport.)
func _draw_vehicles() -> void:
	for v in world.vehicles:
		if v.line == null or v.kind == "cart":
			continue
		var at := to_screen(v.pos)
		if not Rect2(Vector2.ZERO, _root.size).grow(40).has_point(at):
			continue
		var fwd := Vector2.from_angle(v.heading)
		var side := fwd.rotated(PI * 0.5)
		var length := clampf(float(v.spec().length) * _scale, 16.0, 60.0)
		var half_l := fwd * length * 0.5
		var half_w := side * clampf(length * 0.16, 3.0, 8.0)
		var hull := PackedVector2Array([at - half_l - half_w, at + half_l - half_w, at + half_l + half_w, at - half_l + half_w])
		_root.draw_colored_polygon(hull, v.line.colour if v.line.colour.a > 0.0 else UNNUMBERED)
		var outline := hull.duplicate()
		outline.append(hull[0])
		_root.draw_polyline(outline, INK, 2.0)
		_root.draw_circle(at + half_l * 0.8, 2.5, INK)  # (the front)
		if _scale >= 1.2:
			var label: String = v.line.number if v.line.number != "" else v.kind.to_upper()
			_root.draw_string(_font, at + Vector2(length * 0.5 + 6.0, 5.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK)


## A gold diamond where the tutorial wants you to go; if it is off the map, an arrow at the edge pointing to it.
func _draw_objective(size: Vector2) -> void:
	var target: Variant = objective.call() if objective.is_valid() else null
	if target == null:
		return
	var at := to_screen(target)
	var dist := int(player.ground_pos().distance_to(target))
	var inner := Rect2(Vector2.ZERO, size).grow(-36)
	var gold := Color(0.95, 0.72, 0.15)
	if inner.has_point(at):
		var d := PackedVector2Array([at + Vector2(0, -11), at + Vector2(9, 0), at + Vector2(0, 11), at + Vector2(-9, 0)])
		_root.draw_colored_polygon(d, gold)
		_root.draw_polyline(PackedVector2Array([d[0], d[1], d[2], d[3], d[0]]), INK, 2.0)
		_root.draw_string(_font, at + Vector2(14, 5), "%d m" % dist, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
	else:
		var from := size * 0.5
		var dir := (at - from).normalized()
		var edge := from + dir * minf(size.x, size.y) * 0.42
		var tip := edge + dir * 14.0
		var side := dir.orthogonal() * 9.0
		_root.draw_colored_polygon(PackedVector2Array([tip, edge + side, edge - side]), gold)
		_root.draw_polyline(PackedVector2Array([tip, edge + side, edge - side, tip]), INK, 2.0)
		_root.draw_string(_font, edge - dir * 6.0 - Vector2(24, -18), "%d m" % dist, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)


## You: a red arrow pointing the way you face, with a white ring.
func _draw_player() -> void:
	var at := to_screen(player.ground_pos())
	var f := facing()
	var side := f.orthogonal()
	var pts := PackedVector2Array([at + f * 15.0, at - f * 9.0 + side * 9.0, at - f * 4.0, at - f * 9.0 - side * 9.0])
	_root.draw_circle(at, 13.0, Color(1, 1, 1, 0.55))
	_root.draw_colored_polygon(pts, Color(0.82, 0.16, 0.14))
	_root.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), INK, 2.0)


func _draw_frame(size: Vector2) -> void:
	_root.draw_rect(Rect2(Vector2(6, 6), size - Vector2(12, 12)), INK, false, 3.0)
	# N, E, S, W round the edge
	for pair in [["N", Vector2(size.x * 0.5, 30)], ["S", Vector2(size.x * 0.5, size.y - 14)], ["W", Vector2(22, size.y * 0.5 + 8)], ["E", Vector2(size.x - 30, size.y * 0.5 + 8)]]:
		var tint := Color(0.75, 0.12, 0.12) if pair[0] == "N" else INK
		_root.draw_string(_font, pair[1] - Vector2(8, 0), pair[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, tint)
	# the rose, top right: eight ticks and a north arrow
	var c := Vector2(size.x - 90, 100)
	_root.draw_circle(c, 52.0, Color(PAPER, 0.9))
	_root.draw_arc(c, 52.0, 0, TAU, 48, INK, 2.0)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector2(sin(a), -cos(a))
		_root.draw_line(c + d * (38.0 if i % 2 == 0 else 44.0), c + d * 52.0, INK, 2.0)
	_root.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -40), c + Vector2(7, 0), c + Vector2(-7, 0)]), Color(0.75, 0.12, 0.12))
	_root.draw_colored_polygon(PackedVector2Array([c + Vector2(0, 40), c + Vector2(7, 0), c + Vector2(-7, 0)]), INK)
	_root.draw_string(_font, c + Vector2(-6, -57), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.75, 0.12, 0.12))
	# the title, the way you face, the scale and the keys
	_root.draw_rect(Rect2(Vector2(14, 14), Vector2(640, 42)), Color(PAPER, 0.92))
	_root.draw_string(_font, Vector2(26, 44), "%syou are facing %s" % [title + "    ·    " if title != "" else "", compass_name(facing())], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
	var metres := 100.0
	for m in [20.0, 50.0, 100.0, 200.0, 500.0, 1000.0]:
		metres = m
		if m * _scale >= 90.0:
			break
	var y := size.y - 44.0
	_root.draw_line(Vector2(30, y), Vector2(30 + metres * _scale, y), INK, 3.0)
	_root.draw_string(_font, Vector2(30, y - 8), "%d m" % int(metres), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
	_root.draw_rect(Rect2(Vector2(size.x - 580, size.y - 54), Vector2(560, 36)), Color(PAPER, 0.92))
	_root.draw_string(_font, Vector2(size.x - 560, size.y - 30), "scroll: zoom    drag: pan    C: back to you    M or Esc: close", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, 0.75))
